"""Check examples/quantization on stdin. Python 3.10+, Pillow only for --images."""

import argparse
import math
import sys
from decimal import Decimal as D, getcontext
from fractions import Fraction as F
from pathlib import Path

WIDTH, HEIGHT = 129, 24
ZOOM = 8
getcontext().prec = 80
LIGHT_HALF = (211 * D('0.5') ** (D(5) / 12) - 11) / 200


def tiles():
    yield 'L=0.5', None
    for i in range(256):
        yield 'level', F(i, 255)
    for i in range(255):
        for t in [16, *range(1, 32, 2)]:
            boundary = F(32 * i + t, 32 * 255)
            s = float(boundary)
            name = 'half' if t == 16 else 'bayer'
            yield name, F(math.nextafter(s, 0))
            yield name, boundary
            yield name, F(math.nextafter(s, 1))


def threshold(x, y):
    # Expand the 2x2 seed by quadrant. The low coordinate bits select
    # the coarse rank, the high bits break the four remaining ties.
    seed = ((0, 2), (3, 1))
    rank = 4 * seed[y % 2][x % 2] + seed[y // 2 % 2][x // 2 % 2]
    return 2 * rank + 1


def classify(code, t):
    """Exact floor(code + 1 - t/32) via integer division."""
    return (32 * code.numerator + (32 - t) * code.denominator) // (32 * code.denominator)


class Errors:
    def __init__(self, name, limit):
        self.name, self.limit = name, limit
        self.count = self.rounded_diff = self.ratio_diff = 0
        self.worst = -1

    def record(self, actual, code, where):
        error = abs(actual - code)
        if error > self.limit:
            sys.exit(f'{self.name} {where} error={error} exceeds {self.limit}')
        if error > self.worst:
            self.worst, self.where = error, where
        self.count += 1

    def point(self, actual, s, code, ratio, t, where):
        expected = classify(code, t)
        # Also audit each declared binary64 step separately from the oracle.
        lower = int(255 * s)
        stepped = lower + (256 * s - (lower + t / 32) >= s)
        if actual != expected or actual != stepped:
            sys.exit(f'{self.name} {where} expected={expected} steps={stepped} got={actual}')
        self.rounded_diff += classify(F(255 * s), t) != expected
        self.ratio_diff += classify(ratio, t) != expected
        self.record(actual, code, where)

    def report(self):
        print(f'{self.name} n={self.count} max_abs={float(self.worst):.16g} code levels '
              f'at {self.where}')
        if self.name != 'tile mean':
            print(f'  integer mismatches=0 rounded-product differences={self.rounded_diff} '
                  f'ideal-input differences={self.ratio_diff}')


def check(text, inject):
    lines = iter(text.splitlines())
    nearest = Errors('nearest', F(1, 2))
    bayer = Errors('Bayer4', F(31, 32))
    mean = Errors('tile mean', F(1, 32))
    for row, (name, ideal) in enumerate(tiles(), 1):
        fields = next(lines, '').split()
        if len(fields) != 20 or fields[0] != name:
            sys.exit(f'row {row} expected {name} tile')
        s, scaled = map(float, fields[1:3])
        if ideal is None:
            if not math.isfinite(s) or abs(D(s) - LIGHT_HALF) > D('1e-15'):
                sys.exit(f'linear half encoded incorrectly: {s}')
            print(f'L=0.5 s={s} abs_error={abs(D(s) - LIGHT_HALF):.5g} nearest={fields[3]}')
            ideal = F(LIGHT_HALF)
        elif s != float(ideal):
            sys.exit(f'row {row} expected s={float(ideal)} got {s}')
        if scaled != s * 255:
            sys.exit(f'row {row} invalid pre-quantization code {scaled}')
        code, ratio = F(s) * 255, ideal * 255
        where = f'{name} s={s} row={row}'
        nearest.point(int(fields[3]), s, code, ratio, 16, where)
        block = list(map(int, fields[4:]))
        for index, value in enumerate(block):
            y, x = divmod(index, 4)
            bayer.point(value, s, code, ratio, threshold(x, y), f'{where} ({x},{y})')
        mean.record(F(sum(block), 16), code, where)

    frames = {}
    for name in ('gray', 'ramp'):
        pixels = []
        for y in range(HEIGHT):
            for x in range(WIDTH):
                fields = next(lines, '').split()
                where = f'{name} ({x},{y})'
                s = 7 / 16 if name == 'gray' else x / (WIDTH - 1)
                if (len(fields) != 7 or fields[:3] != [name, str(x), str(y)]
                        or list(map(float, fields[3:5])) != [s, 255 * s]):
                    sys.exit(f'invalid input at {where}')
                plain, ordered = map(int, fields[5:])
                pixels.append((s, plain, ordered))
        for i, (s, plain, ordered) in enumerate(pixels):
            y, x = divmod(i, WIDTH)
            where = f'{name} s={s} ({x},{y})'
            # Deliberately corrupt only the constant field for negative controls.
            if name == 'gray' and inject == 'transpose':
                ordered = pixels[(x % 4) * WIDTH + y % 4][2]
            if name == 'gray' and inject == 'shift':
                ordered = pixels[y * WIDTH + (x + 1) % 4][2]
            code = F(s) * 255
            nearest.point(plain, s, code, code, 16, where)
            bayer.point(ordered, s, code, code, threshold(x, y), where)
        frames[name] = pixels
    if next(lines, None) is not None:
        sys.exit('unexpected trailing data')
    if inject:
        sys.exit('fault went undetected')
    for stats in (nearest, bayer, mean):
        stats.report()
    return frames


def color(error):
    # Blue (-1) through white (0) to red (+1), in encoded code levels.
    fade = round(255 * (1 - abs(error)))
    return (fade, fade, 255) if error < 0 else (255, fade, fade)


def save_images(directory, frames, text):
    from PIL import Image, ImageDraw, ImageFont, __version__

    directory.mkdir()
    (directory / 'samples.txt').write_text(text, encoding='ascii')
    print(f'{directory} Python {sys.version.split()[0]} Pillow {__version__} '
          f'{WIDTH}x{HEIGHT} nearest zoom={ZOOM}x')
    w, h = WIDTH * ZOOM, HEIGHT * ZOOM
    font = ImageFont.load_default(size=16)
    for name, pixels in frames.items():
        chart = Image.new('RGB', (w + 48, h * 2 + 192), 'white')
        draw = ImageDraw.Draw(chart)
        for channel, mode in enumerate(('nearest', 'Bayer4'), 1):
            raw = bytes(p[channel] for p in pixels)
            image = Image.frombytes('L', (WIDTH, HEIGHT), raw)
            image.save(directory / f'{name}-{mode}.png')
            zoom = image.resize((w, h), Image.Resampling.NEAREST)
            zoom.save(directory / f'{name}-{mode}-{ZOOM}x.png')
            errors = Image.new('RGB', image.size)
            errors.putdata([color(p[channel] - 255 * p[0]) for p in pixels])
            top = 44 + (channel - 1) * (h + 48)
            draw.text((24, top - 30), f'{name} / {mode}     output - 255s (sRGB code levels)',
                      fill='black', font=font)
            chart.paste(errors.resize((w, h), Image.Resampling.NEAREST), (24, top))
        bottom = 2 * h + 120
        for i in range(w + 1):
            draw.line((24 + i, bottom, 24 + i, bottom + 16), fill=color(2 * i / w - 1))
        for i, label in enumerate(('-1', '-0.5', '0', '+0.5', '+1')):
            draw.text((24 + i * w // 4, bottom + 24), label, fill='black',
                      anchor='mt', font=font)
        chart.save(directory / f'{name}-errors.png')


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--images', type=Path, help='new directory, needs Pillow >= 10.1')
    parser.add_argument('--inject', choices=('shift', 'transpose'),
                        help='negative control, expect failure at the first changed pixel')
    args = parser.parse_args()
    source = sys.stdin.read()
    frames = check(source, args.inject)
    if args.images:
        save_images(args.images, frames, source)
