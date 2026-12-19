"""Independent decimal reference for examples/geometry. Python 3.10+, no packages."""
from decimal import Decimal as D, getcontext
from math import factorial, inf, nextafter
import sys

getcontext().prec = 80


def atan(x):
    # Twice the half-angle, repeated four times. For |x| <= 2 the
    # resulting |t| < 0.07, so 40 alternating terms suffice for 80 digits.
    t = D(x)
    for _ in range(4):
        t /= 1 + (1 + t * t).sqrt()
    return 16 * sum((-1)**k * t**(2*k+1) / (2*k+1) for k in range(40))


PI = 16 * atan(D(1) / 5) - 4 * atan(D(1) / 239)  # Machin identity
S = D(856) * 500 / D('85.60')


def ray(x, scale=S):
    return atan(D(x) / scale) * 180 / PI


def offset(angle, scale=S):
    # Use the complementary angle and separate sine/cosine series.
    t = (90 - abs(angle)) * PI / 180
    sine = sum((-1)**k * t**(2*k+1) / factorial(2*k+1) for k in range(40))
    cosine = sum((-1)**k * t**(2*k) / factorial(2*k) for k in range(40))
    return (scale * cosine / sine).copy_sign(angle)


def cases():
    for width in (1920, 3840):
        scale = D(width) * 428 / 1920 * 500 / D('85.60')
        yield f'desktop {width} px', 'deg', ray(width//2, scale) - ray(-width//2, scale)
    for p in (1, 856, 5000, 10000):
        yield f'width {p} px', 'deg', ray(D(p)/2) - ray(-D(p)/2)
    for x in (-10000, -5000, -1500, 0, 1500, 5000, 10000):
        yield f'position {x} px', 'deg', ray(x)
    for a, b in ((-5000, 5000), (5000, 10000), (-1750, -1500)):
        yield f'gap {a} {b} px', 'deg', abs(ray(b) - ray(a))
    for angle in (1, 90, 150, 180 - 2**-20, 180 - 2**-45):
        yield f'width {angle} deg', 'px', 2 * offset(D(angle) / 2)
    for angle in (-75, -45, 1, 45, 75):
        yield f'position {angle} deg', 'px', offset(D(angle))
    for a, b in ((0, 0), (1500, 1500), (-1920, -1500), (-1800, 1600)):
        # Central difference on ray angles instead of the analytic derivative.
        h = D('1e-15')
        points = [a, b] + ([0] if a <= 0 <= b else [])
        slope = max((ray(x+h) - ray(x-h)) / (2*h) for x in points)
        period = 1 / (45 * slope)
        decision = 'pass' if period > 2 else 'reject'
        yield f'{decision} {a} {b} px 45 cpd', 'px/cycle', period
    # Independent bracketing of two accumulated-rounding counterexamples.
    # Labels include the exact binary64 test frequency in round-trip form.
    for scale, x in ((5100, 1805), (500, 1096)):
        limit = PI * (scale**2 + x**2) / (360 * scale)
        cutoff = float(limit)
        if D(cutoff) < limit:
            cutoff = nextafter(cutoff, inf)
        for f in (nextafter(cutoff, 0), cutoff, nextafter(cutoff, inf)):
            decision = 'pass' if D(f) < limit else 'reject'
            label = f'{decision} {x} {x+1} px {f} cpd'
            yield label, 'px/cycle', 2 * limit / D(f)


def verify(rows):
    if int(PI * 2**160) != 4591442807048218921384805199743311128454155024418:
        raise ValueError('unexpected lower bound for pi')
    limits = {'deg': D('1e-10'), 'px': D('1e-12'), 'px/cycle': D('1e-9')}
    errors = {unit: [] for unit in limits}
    for row, (label, unit, reference) in zip(rows, cases(), strict=True):
        prefix, value = row.split(' = ')
        number, suffix = value.split()
        actual = D(float(number))  # reconstruct the binary64 sample exactly
        if prefix != label or suffix != unit or not actual.is_finite():
            raise ValueError(row)
        error = abs(actual - reference)
        if unit == 'px':
            error /= abs(reference)
        if error > limits[unit] or (not reference and actual):
            raise ValueError(f'{row}, reference {reference}, error {error}')
        if unit == 'px/cycle' and (actual > 2) != (reference > 2):
            raise ValueError(f'wrong side of Nyquist: {row}')
        errors[unit].append((error, label))
    for unit, group in errors.items():
        error, label = max(group)
        kind = 'relative' if unit == 'px' else 'absolute'
        print(f'{len(group)} {unit} samples, max {kind} error {error:.4g} at {label}')


if __name__ == '__main__':
    verify(sys.stdin.read().splitlines())
