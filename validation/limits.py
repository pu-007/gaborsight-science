"""Emit temporary black-box inverse fixtures. See docs/geometry.md for usage."""
from math import inf, isfinite, nextafter
import sys

from geometry import D, offset

MIN_NORMAL = sys.float_info.min
LOW = D(2)**-1022 - D(2)**-1075
HIGH = D(2)**1024 - D(2)**970


def cases():
    for full in [*range(1, 180), nextafter(90, 0), nextafter(90, inf),
                 nextafter(180, 0), 0.000001]:
        angle = D(full) / 2
        tangent = D(1) if angle == 45 else offset(angle, scale=D(1))
        for factor in (1, 2):
            multiplier = tangent * factor
            for edge in (LOW, HIGH):
                centre = float(edge / multiplier)
                if not isfinite(centre) or centre < MIN_NORMAL:
                    continue
                for scale in (nextafter(centre, 0), centre, nextafter(centre, inf)):
                    if not isfinite(scale) or scale < MIN_NORMAL:
                        continue
                    expected = float(D(scale) * multiplier)
                    if not isfinite(expected) or expected < MIN_NORMAL:
                        expected = 0.0
                    yield scale, float(angle * factor), factor == 2, expected


def emit():
    rows = list(cases())
    for start in range(0, len(rows), 32):
        print('///|')
        print(f'test "Decimal inverse cases starting at {start}" {{')
        for scale, angle, width, expected in rows[start:start+32]:
            print(f'  check_inverse({scale:.16e}, {angle:.16e}, {str(width).lower()}, {expected:.16e})')
        print('}')
    rejected = sum(expected == 0 for _, _, _, expected in rows)
    print(f'{len(rows)} cases, {len(rows)-rejected} normal, {rejected} rejected',
          file=sys.stderr)


if __name__ == '__main__':
    emit()
