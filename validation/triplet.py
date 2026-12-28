"""Independent pixel, interval and crop checks for examples/triplet."""

import argparse
import cmath
import math
import sys
from pathlib import Path
from typing import NamedTuple

from frame import encode, quantize


WIDTH, HEIGHT, SCALE = 181, 81, 2500
FULL, CROP = (0, 0, WIDTH, HEIGHT), (39, 1, 103, 79)
TOLERANCE = 1e-12


class Patch(NamedTuple):
    x: float
    left: int
    contrast: float = 0.4
    y: float = 0
    top: int = 1
    height: int = 79
    direction: float = 0
    phase: float = 0


def wave(patch, row, col):
    if not (patch.left <= col < patch.left + 41 and
            patch.top <= row < patch.top + patch.height):
        return 0.0
    x = math.degrees(math.atan2(col + 0.5 - WIDTH / 2, SCALE)) - patch.x
    y = math.degrees(math.atan2(HEIGHT / 2 - row - 0.5, SCALE)) - patch.y
    rotated = complex(x, y) * cmath.rect(1, -math.radians(patch.direction))
    gaussian = -0.5 * ((rotated.real / 0.2)**2 + (rotated.imag / 0.5)**2)
    phase = math.tau * 6 * rotated.real + math.radians(patch.phase)
    return patch.contrast * cmath.exp(complex(gaussian, phase)).real


def reference(patches, row, col):
    return 0.5 + 0.5 * math.fsum(wave(patch, row, col) for patch in patches)


def check_frame(name, rectangle, targets, mode, full=None):
    left, top, width, height = rectangle
    if input().split() != [name, *map(str, rectangle)]:
        raise ValueError(f'{name} unexpected frame header')
    samples = []
    errors = [0.0, 0.0]
    for i in range(width * height):
        row, col = top + i // width, left + i % width
        source_row, source_col, linear, srgb, byte = input().split()
        if (int(source_row), int(source_col)) != (row, col):
            raise ValueError(f'{name} coordinates at output index {i}')
        sample = float(linear), float(srgb), int(byte)
        want = reference(targets, row, col)
        encoded = encode(want)
        delta = abs(sample[0] - want), abs(sample[1] - encoded)
        if not all(error <= TOLERANCE for error in delta):
            raise ValueError(f'{name} ({row},{col}) absolute errors {delta}')
        if sample[2] != quantize(encoded, row, col, mode):
            raise ValueError(f'{name} ({row},{col}) incorrect gray8 {sample[2]}')
        if full is not None and sample != full[row * WIDTH + col]:
            raise ValueError(f'{name} ({row},{col}) crop differs from full')
        errors = [max(previous, error) for previous, error in zip(errors, delta)]
        samples.append(sample)
    print(f'{name}: {len(samples)} exact gray8, max abs linear/sRGB '
          f'{errors[0]:.3g}/{errors[1]:.3g}')
    return samples, errors


def save_evidence(output, frames, targets):
    from PIL import Image
    import matplotlib
    matplotlib.use('Agg')
    import matplotlib.pyplot as plt

    output.mkdir(parents=True, exist_ok=True)
    for name, samples in frames.items():
        codes = bytes(item[2] for item in samples)
        (output / f'{name}.gray8').write_bytes(codes)
        Image.frombytes('L', (WIDTH, HEIGHT), codes).save(output / f'{name}.png')
    figure, axes = plt.subplots(2, 2, figsize=(10, 5), layout='constrained')
    for col, name in enumerate(('wide_second_1_full', 'wide_second_2_full')):
        values = frames[name]
        axes[0, col].imshow(Image.open(output / f'{name}.png'), cmap='gray',
                            vmin=0, vmax=255, interpolation='nearest')
        axes[0, col].axhline(40, color='tab:orange', linewidth=0.7)
        axes[0, col].set_title(('Interval 1 · flankers', 'Interval 2 · flankers + target')[col])
        actual = [item[0] for item in values[40 * WIDTH:41 * WIDTH]]
        expected = [reference(targets[name], 40, x) for x in range(WIDTH)]
        axes[1, col].plot(actual, label='Science')
        axes[1, col].plot(expected, '--', label='Reference')
        axes[1, col].set(xlabel='Column (buffer px)', ylabel='Row 40 · linear light',
                         xlim=(0, WIDTH - 1), ylim=(0.20, 0.80))
    axes[1, 1].legend()
    figure.savefig(output / 'triplet-diagnostics.png', dpi=120)
    plt.close(figure)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--images', type=Path)
    options = parser.parse_args()
    wide = [Patch(-0.6, 44), Patch(0.6, 96)]
    close = [Patch(-0.5, 48), Patch(0.5, 92)]
    center = Patch(0, 70)
    cases = (
        ('wide_first', wide, center, 1),
        ('wide_second', wide, center, 2),
        ('strong_first', wide, center._replace(contrast=0.6), 1),
        ('close_first', close, center, 1),
    )
    frames, targets_by_name = {}, {}
    maxima = [0.0, 0.0]
    count = 0
    for condition, flankers, target, present in cases:
        for interval in (1, 2):
            name = f'{condition}_{interval}'
            targets = flankers + ([target] if interval == present else [])
            full, errors = check_frame(f'{name}_full', FULL, targets, 'bayer4')
            count += len(full)
            maxima = [max(a, b) for a, b in zip(maxima, errors)]
            crop, errors = check_frame(f'{name}_crop', CROP, targets, 'bayer4', full)
            count += len(crop)
            maxima = [max(a, b) for a, b in zip(maxima, errors)]
            frames[f'{name}_full'] = full
            targets_by_name[f'{name}_full'] = targets

    for name, targets, mode in (
        ('single', [center], 'nearest'),
        ('blank', [], 'nearest'),
        ('oblique', [Patch(-0.28, 58, 0.3, 0.2, 12, 37, 33, 57), center], 'bayer4'),
    ):
        frames[name], errors = check_frame(name, FULL, targets, mode)
        count += len(frames[name])
        maxima = [max(a, b) for a, b in zip(maxima, errors)]
    if sys.stdin.read().strip():
        raise ValueError('unexpected trailing frame data')
    if frames['wide_first_1_full'] != frames['wide_second_2_full'] or        frames['wide_first_2_full'] != frames['wide_second_1_full']:
        raise ValueError('swapping intervals changed a frame')
    if frames['strong_first_2_full'] != frames['wide_first_2_full']:
        raise ValueError('changing centre contrast changed the flankers-only control')
    idx = 40 * WIDTH + 90
    center_codes = tuple(frames[name][idx][2] for name in
                         ('wide_first_2_full', 'wide_first_1_full', 'strong_first_1_full', 'single', 'blank'))
    if center_codes != (188, 218, 231, 218, 188):
        raise ValueError(f'incorrect centre markers {center_codes}')
    # Both negative controls must change bytes in this very crop.
    reset, shift = 0, 0
    left, top, width, height = CROP
    for row in range(top, top + height):
        for col in range(left, left + width):
            _, srgb, byte = frames['wide_first_1_full'][row * WIDTH + col]
            reset += byte != quantize(srgb, row - top, col - left, 'bayer4')
            shift += byte != quantize(srgb, row, col + 1, 'bayer4')
    if reset == 0 or shift == 0:
        raise ValueError('insensitive crop phase controls')
    print(f'Swap exact; centre codes {center_codes}; crop reset/shift differences {reset}/{shift}')
    print(f'Exact gray8 matches: {count}; max abs linear/sRGB {maxima[0]:.3g}/{maxima[1]:.3g}')
    if options.images:
        save_evidence(options.images, frames, targets_by_name)


if __name__ == '__main__':
    main()
