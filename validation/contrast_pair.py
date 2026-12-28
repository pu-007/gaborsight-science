"""Check the contrast pair, both interval orders and every output pixel."""

import argparse
import math
import sys
from fractions import Fraction
from pathlib import Path

from frame import encode, quantize


LEFT, TOP, WIDTH, HEIGHT = 70, 45, 181, 151
CENTER_ROW, CENTER_COL = 120, 160
LOW, HIGH = Fraction(1, 4), Fraction(16, 25)
BACKGROUND = ((160 / 255 + 0.055) / 1.055) ** 2.4
CONTRAST_TOLERANCE = 2e-16
SAMPLE_TOLERANCE = 1e-12


def light_at(contrast, row, col):
    # With an odd centred canvas the central pixel lies on the normal ray.
    # For u pointing clockwise 45°, u=(x-y)/sqrt(2) with y increasing up.
    x = math.degrees(math.atan2(col - CENTER_COL, 2500))
    y = math.degrees(math.atan2(CENTER_ROW - row, 2500))
    envelope = math.exp(-(x * x + y * y) / (2 * 0.7**2))
    carrier = math.cos(math.tau * 6 * (x - y) / math.sqrt(2))
    return BACKGROUND + BACKGROUND * float(contrast) * envelope * carrier


def check_interval(contrast):
    if tuple(map(int, input().split())) != (LEFT, TOP, WIDTH, HEIGHT):
        raise ValueError('unexpected window')
    samples = []
    max_linear = max_srgb = 0.0
    for i in range(WIDTH * HEIGHT):
        row, col = TOP + i // WIDTH, LEFT + i % WIDTH
        r, c, linear_text, srgb_text, gray_text = input().split()
        if (int(r), int(c)) != (row, col):
            raise ValueError(f'incorrect row-major position at {i}')
        linear, srgb, gray = float(linear_text), float(srgb_text), int(gray_text)
        expected = light_at(contrast, row, col)
        encoded = encode(expected)
        linear_error, srgb_error = abs(linear - expected), abs(srgb - encoded)
        if not (linear_error <= SAMPLE_TOLERANCE and srgb_error <= SAMPLE_TOLERANCE):
            raise ValueError(f'contrast {contrast} at ({row},{col}): '
                             f'linear/sRGB errors {linear_error}/{srgb_error}')
        if gray != quantize(encoded, row, col, 'nearest'):
            raise ValueError(f'contrast {contrast} at ({row},{col}): gray8 {gray}')
        max_linear = max(max_linear, linear_error)
        max_srgb = max(max_srgb, srgb_error)
        samples.append((linear, srgb, gray))
    return samples, max_linear, max_srgb


def save_evidence(directory, intervals):
    from PIL import Image
    import matplotlib
    matplotlib.use('Agg')
    import matplotlib.pyplot as plt

    directory.mkdir(parents=True, exist_ok=True)
    figure, panels = plt.subplots(2, 2, figsize=(9, 6), layout='constrained')
    mid = (CENTER_ROW - TOP) * WIDTH
    columns = range(LEFT, LEFT + WIDTH)
    for i, (label, contrast, samples) in enumerate(
            zip(('high', 'low'), (HIGH, LOW), intervals)):
        raw = bytes(sample[2] for sample in samples)
        (directory / f'{label}.gray8').write_bytes(raw)
        image = Image.frombytes('L', (WIDTH, HEIGHT), raw)
        image.save(directory / f'{label}.png')
        axes = panels[0, i]
        axes.imshow(image, cmap='gray', vmin=0, vmax=255, interpolation='nearest',
                    extent=(LEFT - 0.5, LEFT + WIDTH - 0.5, TOP + HEIGHT - 0.5, TOP - 0.5))
        axes.axhline(CENTER_ROW, color='tab:orange', linewidth=0.7)
        axes.set(title=f'Nominal contrast {float(contrast):.2f}',
                 xlabel='Buffer column', ylabel='Buffer row')
        axes = panels[1, i]
        axes.plot(columns, [item[0] for item in samples[mid:mid + WIDTH]], label='Science')
        axes.plot(columns, [light_at(contrast, CENTER_ROW, col) for col in columns],
                  '--', label='Reference')
        axes.set(xlabel='Buffer column', ylabel=f'Row {CENTER_ROW} · linear light',
                 xlim=(LEFT, LEFT + WIDTH - 1), ylim=(0.10, 0.60))
    panels[1, 0].legend()
    plot = directory / 'contrast-pair.png'
    figure.savefig(plot, dpi=120)
    plt.close(figure)
    with Image.open(plot) as image:
        image.save(directory / 'contrast-pair.webp', lossless=True)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--images', type=Path)
    options = parser.parse_args()
    pair = tuple(map(float, input().split()))
    if len(pair) != 2 or not all(abs(a - b) <= CONTRAST_TOLERANCE
                                 for a, b in zip(pair, (LOW, HIGH))):
        raise ValueError(f'incorrect contrast pair {pair}')
    intervals = []
    max_linear = max_srgb = 0.0
    for header, order in ((['1', 'true', 'false'], (HIGH, LOW)),
                          (['2147483646', 'false', 'true'], (LOW, HIGH))):
        if input().split() != header:
            raise ValueError(f'incorrect high interval for seed {header[0]}')
        for contrast in order:
            samples, linear_error, srgb_error = check_interval(contrast)
            max_linear = max(max_linear, linear_error)
            max_srgb = max(max_srgb, srgb_error)
            intervals.append(samples)
    if sys.stdin.read().strip():
        raise ValueError('unexpected trailing data')
    if intervals[0] != intervals[3] or intervals[1] != intervals[2]:
        raise ValueError('swapped frames differ')
    center = (CENTER_ROW - TOP) * WIDTH + CENTER_COL - LEFT
    first, second = intervals[:2]
    if not first[center][2] > second[center][2] > 160:
        raise ValueError('the two centre peaks must differ from each other and background')
    differences = sum(a[2] != b[2] for a, b in zip(first, second))
    print(f'Pair low/high: {pair}; exact swap for both interval orders')
    print(f'Center row {CENTER_ROW}, column {CENTER_COL}: '
          f'high/low gray8 {first[center][2]}/{second[center][2]}; '
          f'{differences}/{WIDTH * HEIGHT} pixels differ')
    print(f'Exact gray8 matches: {sum(map(len, intervals))}; '
          f'max abs linear/sRGB {max_linear:.3g}/{max_srgb:.3g}')
    if options.images:
        save_evidence(options.images, intervals[:2])


if __name__ == '__main__':
    main()
