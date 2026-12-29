"""Independent Python reference for examples/contrast_sensitivity.

Recomputes 1/C and every rejection boundary in binary64 from the Python
standard library, independently of the MoonBit implementation.
"""
import math
import sys

CASES = [
    ('one', 1.0, 'value'),
    ('half', 0.5, 'value'),
    ('eighth', 0.125, 'value'),
    ('tenth', 0.1, 'value'),
    ('below_one', math.nextafter(1.0, 0.0), 'value'),
    ('min_normal', 2.2250738585072014e-308, 'value'),
    ('small_finite', 1.0e-308, 'value'),
    ('overflow_1e-309', 1.0e-309, 'OutOfRange'),
    ('min_subnormal', 5.0e-324, 'OutOfRange'),
    ('zero', 0.0, 'InvalidContrast'),
    ('negative', -0.1, 'InvalidContrast'),
    ('above_one', math.nextafter(1.0, 2.0), 'InvalidContrast'),
    ('nan', float('nan'), 'InvalidContrast'),
    ('infinity', float('inf'), 'InvalidContrast'),
    ('negative_infinity', float('-inf'), 'InvalidContrast'),
]


def expected(threshold):
    if not math.isfinite(threshold) or threshold <= 0.0 or threshold > 1.0:
        return 'InvalidContrast', None
    value = 1.0 / threshold
    if not math.isfinite(value):
        return 'OutOfRange', None
    return 'value', value


def main():
    lines = sys.stdin.read().splitlines()
    if not lines or lines[0] != 'contrast-sensitivity-v1':
        raise SystemExit('missing contrast-sensitivity-v1 header')
    if len(lines) != len(CASES) + 1:
        raise SystemExit(f'expected {len(CASES)} case lines, got {len(lines) - 1}')
    max_error = 0.0
    for line, (label, threshold, _) in zip(lines[1:], CASES):
        tokens = line.split()
        if len(tokens) != 4 or tokens[0] != 'sensitivity' or tokens[1] != label:
            raise SystemExit(f'invalid line for {label}: {line}')
        try:
            actual_input = float(tokens[2])
        except ValueError:
            raise SystemExit(f'{label}: invalid input token {tokens[2]!r}')
        if label in ('nan', 'infinity', 'negative_infinity'):
            if not (math.isnan(actual_input) or math.isinf(actual_input)):
                raise SystemExit(f'{label}: input is not non-finite')
            if math.isnan(threshold):
                assert math.isnan(actual_input)
            else:
                assert actual_input == threshold
        elif actual_input != threshold:
            raise SystemExit(f'{label}: input {actual_input!r} != {threshold!r}')
        kind, value = expected(threshold)
        if kind != 'value':
            if tokens[3] != kind:
                raise SystemExit(f'{label}: expected {kind}, got {tokens[3]}')
            continue
        try:
            actual = float(tokens[3])
        except ValueError:
            raise SystemExit(f'{label}: expected finite sensitivity, got {tokens[3]}')
        error = abs(actual - value) / max(1.0, abs(value))
        if not math.isfinite(actual) or error > 1.0e-15:
            raise SystemExit(f'{label}: {actual!r} != {value!r}')
        max_error = max(max_error, error)
    print(f'contrast sensitivity reference ok: {len(CASES)} cases, max rel error={max_error:.3g}')


if __name__ == '__main__':
    main()
