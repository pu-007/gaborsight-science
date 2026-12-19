"""Generate public width_deg tests from exact rational half-width ratios."""
from fractions import Fraction
from math import inf, ldexp, nextafter
import sys

MIN = sys.float_info.min
MAX = sys.float_info.max
MIDPOINT = Fraction(MIN) - Fraction(1, 2**1075)


def cases():
    # Sweep the significand, including both low-bit parities, across the
    # smallest reachable boundary and the largest possible scale.
    scales = {MIN, MAX, nextafter(2.0**1023, 0)}
    for exponent in (-1, 0, 1, 32, 511, 1022, 1023):
        for index in range(32):
            scale = ldexp(1 + index / 32, exponent)
            scales.update((scale, nextafter(scale, inf)))
    for scale in sorted(scales):
        # The smallest scale tests a valid ratio even with a subnormal half.
        centre = max(MIN, float(2 * Fraction(scale) * Fraction(MIN)))
        widths = {centre}
        for _ in range(2):
            widths.update((nextafter(min(widths), 0), nextafter(max(widths), inf)))
        for width in sorted(widths):
            if width < MIN:
                continue
            exact = Fraction(width) / (2 * Fraction(scale))
            rounded = float(exact)
            if (exact >= MIDPOINT) != (rounded >= MIN):
                raise ValueError((scale, width, exact))
            yield scale, width, rounded, exact == MIDPOINT


def emit():
    rows = list(cases())
    for start in range(0, len(rows), 32):
        print('///|')
        print(f'test "Fraction half-width cases starting at {start}" {{')
        for scale, width, ratio, _ in rows[start:start+32]:
            print(f'  check_half({scale.hex()}, {width.hex()}, {ratio.hex()})')
        print('}')
    rejected = sum(ratio < MIN for _, _, ratio, _ in rows)
    ties = sum(tie for _, _, _, tie in rows)
    inexact = sum(width / 2 * 2 != width for _, width, _, _ in rows)
    comparable = sum(width >= 2 * MIN for _, width, _, _ in rows)
    print(f'{len(rows)} cases, {len(rows)-rejected} normal, {rejected} rejected, '
          f'{ties} at the midpoint, {inexact} inexact halves, '
          f'{comparable} comparable rays', file=sys.stderr)


if __name__ == '__main__':
    emit()
