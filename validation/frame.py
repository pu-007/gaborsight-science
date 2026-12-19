"""Independent reference for examples/generate_stimulus; see frame/README.mbt.md."""

import argparse
import cmath
import math
import sys
from fractions import Fraction
from pathlib import Path
from typing import NamedTuple


class Scene(NamedTuple):
    name: str
    width: int = 5
    height: int = 5
    scale: int = 5100
    left: int = 0
    top: int = 0
    span_x: int = 5
    span_y: int = 5
    background: float = 0.5
    contrast: float = 0.4
    frequency: float = 2
    direction: float = 0
    phase: float = 0
    sigma_u: float = 0.25
    sigma_v: float = 0.5
    mode: str = 'nearest'


SCENES = (
    Scene('center'),
    Scene('flat', contrast=0),
    Scene('dither', contrast=0, mode='bayer4'),
    Scene('near_half', background=1 / 510 / 12.92, contrast=0),
    Scene('rank_tie', background=1 / 32 / 12.92, contrast=0, mode='bayer4'),
    Scene('small', 12, 8, 5100, 3, 1, 8, 6, 0.5, 0.4, 2, 33, 57, 0.25, 0.5, 'bayer4'),
    Scene('oblique', 240, 176, 5100, 69, 11, 162, 140, 0.5, 0.82, 4.5, 33, 57, 0.24, 0.33, 'bayer4'),
)
TOLERANCE = 1e-12


def reference(scene, row, column, fault=None):
    if not (scene.left <= column < scene.left + scene.span_x and
            scene.top <= row < scene.top + scene.span_y):
        return scene.background
    shift = 0 if fault == 'corner' else 0.5
    point = complex(column + shift - scene.width / 2, scene.height / 2 - row - shift)
    center = complex(scene.left + (scene.span_x - scene.width) / 2,
                     (scene.height - scene.span_y) / 2 - scene.top)

    def angle(pixel, origin):
        if fault == 'central':
            return math.degrees(math.atan((pixel - origin) / scene.scale))
        return math.degrees(math.atan2(pixel, scene.scale) - math.atan2(origin, scene.scale))

    delta = complex(angle(point.real, center.real), angle(point.imag, center.imag))
    if fault == 'down':
        delta = delta.conjugate()
    if fault == 'transpose':
        delta = complex(delta.imag, delta.real)
    rotated = delta * cmath.rect(1, -math.radians(scene.direction))
    radius = abs(complex(rotated.real / scene.sigma_u, rotated.imag / scene.sigma_v))
    phase = math.tau * scene.frequency * rotated.real + math.radians(scene.phase)
    wave = cmath.exp(complex(-radius**2 / 2, phase)).real
    return scene.background + scene.background * scene.contrast * wave


def encode(light):
    if light <= 0.0031308:
        return light * 12.92
    return (211 * light ** (5 / 12) - 11) / 200


def quantize(encoded, row, column, mode):
    threshold = Fraction(1, 2)
    if mode == 'bayer4':
        seed = ((0, 2), (3, 1))
        rank = 4 * seed[row % 2][column % 2] + seed[row // 2 % 2][column // 2 % 2]
        threshold = Fraction(2 * rank + 1, 32)
    return math.floor(255 * Fraction(encoded) + 1 - threshold)


def check_scene(scene, images):
    name, *numbers, mode = input().split()
    if (name, *map(float, numbers), mode) != scene:
        sys.exit(f'unexpected scene: {name} {numbers} {mode}')
    errors = []
    values = []
    codes = bytearray()
    faults = dict.fromkeys(('corner', 'down', 'transpose', 'central', 'reset'), 0)
    for index in range(scene.width * scene.height):
        row, column = divmod(index, scene.width)
        where = f'{name}[{row},{column}]'
        actual_row, actual_column, linear, srgb, byte = input().split()
        if (int(actual_row), int(actual_column)) != (row, column):
            sys.exit(f'{where} out of order')
        linear, srgb, byte = float(linear), float(srgb), int(byte)
        if not (0 <= linear <= 1 and 0 <= srgb <= 1 and 0 <= byte <= 255):
            sys.exit(f'{where} invalid sample')
        expected = reference(scene, row, column)
        encoded = encode(expected)
        error = abs(linear - expected), abs(srgb - encoded)
        if max(error) > TOLERANCE:
            sys.exit(f'{where} absolute errors {error}')
        if scene.contrast == 0 and linear != scene.background:
            sys.exit(f'{where} flat background changed')
        if byte != quantize(srgb, row, column, mode):
            sys.exit(f'{where} byte {byte} inconsistent with actual sRGB {srgb}')
        if name not in ('near_half', 'rank_tie') and byte != quantize(encoded, row, column, mode):
            sys.exit(f'{where} byte {byte} inconsistent with independent sRGB {encoded}')
        if name == 'small' and expected != scene.background:
            for fault in ('corner', 'down', 'transpose', 'central'):
                faults[fault] += abs(reference(scene, row, column, fault) - linear) > TOLERANCE
            faults['reset'] += byte != quantize(srgb, row - scene.top, column - scene.left, mode)
        errors.append(error)
        values.append(linear)
        codes.append(byte)
    if name == 'small':
        print('Injected negative controls, mismatching pixels:', faults)
        if not all(faults.values()):
            sys.exit('insensitive negative control')
    for field, column_errors in zip(('linear', 'srgb'), zip(*errors)):
        worst = max(column_errors)
        position = divmod(column_errors.index(worst), scene.width)
        print(f'{name} n={len(codes)} {field} max_abs={worst:.17g} at (row,column)={position}')
    if images:
        save_images(images, scene, codes, values, [error[0] for error in errors])


def save_images(directory, scene, codes, values, errors):
    from PIL import Image

    directory.mkdir(parents=True, exist_ok=True)
    (directory / f'{scene.name}.gray8').write_bytes(codes)
    image = Image.frombytes('L', (scene.width, scene.height), bytes(codes))
    image.save(directory / f'{scene.name}.png')
    if scene.name != 'oblique':
        return
    import matplotlib
    matplotlib.use('Agg')
    import matplotlib.pyplot as plt
    import numpy as np

    linear = np.reshape(values, (scene.height, scene.width))
    row = scene.top + scene.span_y // 2
    spectrum = np.fft.fftshift(np.fft.fft2(linear - scene.background))
    figure, axes = plt.subplots(2, 2, figsize=(10, 7), layout='constrained')
    original, profile, residual, frequency = axes.flat
    original.imshow(image, cmap='gray', vmin=0, vmax=255, interpolation='nearest')
    original.set_title('Gray8 (Bayer), upper-left origin')
    original.axhline(row, color='tab:orange', linewidth=0.8)
    profile.plot(linear[row], label='sample')
    profile.plot([reference(scene, row, col) for col in range(scene.width)],
                 '--', label='reference')
    profile.set(title=f'Row {row}', ylabel='Relative linear light', ylim=(0, 1))
    profile.legend()
    error_map = residual.imshow(np.reshape(errors, linear.shape), cmap='magma',
                                interpolation='nearest', vmin=0, vmax=max(errors) or TOLERANCE)
    residual.set_title('Absolute error vs. reference')
    figure.colorbar(error_map, ax=residual, label='Relative linear light')
    for axis in (original, residual):
        axis.set_ylabel('Row (px)')
    for axis in (original, profile, residual):
        axis.set_xlabel('Column (px)')
    right = np.fft.fftshift(np.fft.fftfreq(scene.width))
    up = -np.fft.fftshift(np.fft.fftfreq(scene.height))
    amplitude = frequency.pcolormesh(right, up, abs(spectrum) / linear.size,
                                    shading='nearest', cmap='viridis')
    frequency.set_aspect('equal')
    frequency.set(title='DFT of linear modulation', xlabel='Right (cycles/px)',
                  ylabel='Up (cycles/px)', xlim=(-0.1, 0.1), ylim=(-0.1, 0.1))
    figure.colorbar(amplitude, ax=frequency, label='Relative amplitude')
    figure.savefig(directory / 'diagnostics.png', dpi=120)
    plt.close(figure)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--images', type=Path)
    options = parser.parse_args()
    if input() != ('name width_px height_px scale_px left_px top_px span_x_px span_y_px '
                   'background contrast frequency_cpd direction_deg phase_deg sigma_u_deg sigma_v_deg mode'):
        sys.exit('invalid scene header')
    if input() != 'row column linear srgb gray8':
        sys.exit('invalid sample header')
    for scene in SCENES:
        check_scene(scene, options.images)
    if sys.stdin.read().strip():
        sys.exit('unexpected trailing data')
    print('Exact gray8 matches:', sum(scene.width * scene.height for scene in SCENES))


if __name__ == '__main__':
    main()
