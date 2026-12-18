"""Check `moon run examples/photometry` against docs/methods.md (Python 3.10+).

Use exact binary64 inputs, decimal transfer constants and rational exponents.
The branch boundary is the nearest binary64 literal, including equality.
The unit interval allows absolute budgets of 1e-15 for powers and 3e-16
for elementary arithmetic. Require exact black, white and rejection cases.
"""

import math
import sys
from decimal import Decimal as D, getcontext
from fractions import Fraction as F
from itertools import zip_longest

getcontext().prec = 80


def transfer(op, x):
    v = D(x)
    if op == "decode":
        if x <= 0.04045:
            return v * 25 / 323
        return ((200 * v + 11) / 211) ** (D(12) / 5)
    if x <= 0.0031308:
        return v * 323 / 25
    return (211 * v ** (D(5) / 12) - 11) / 200


def cases():
    for op, knee in [("decode", 0.04045), ("encode", 0.0031308)]:
        for x in [0.5, math.nextafter(knee, 0), knee, math.nextafter(knee, 1)]:
            yield op, (x,), transfer(op, x)
        for i in range(257):
            if i != 128:
                yield op, (i / 256,), transfer(op, i / 256)

    for b, c, g in modulation_inputs():
        result = F(b) + F(b) * F(c) * F(g)
        yield "modulate", (b, c, g), result if result <= 1 else None

    for high in range(1, 17):
        for low in range(high + 1):
            yield "michelson", (low / 16, high / 16), F(high - low, high + low)


def modulation_inputs():
    for b in [0, 0.25, 0.5, 0.75, 1]:
        for c in [0, 0.3, 1]:
            for g in [-1, -0.7, 0, 0.7, 1]:
                yield b, c, g
    # Exact cutoff for b=3/4 is C*g=1/3. Probe both sides with two scales.
    for g in [1, 0.5]:
        below = float(F(1, 3) / F(g))
        yield 0.75, below, g
        yield 0.75, math.nextafter(below, 1), g
    yield 1, 1e-300, 1e-300


def parse_float(field, row):
    try:
        return float(field)
    except ValueError:
        sys.exit(f"row {row}: invalid number {field!r}")


def check(lines):
    counts, worst = {}, {}
    for number, (case, line) in enumerate(zip_longest(cases(), lines), 1):
        if case is None or line is None:
            sys.exit(f"row {number}: extra or missing sample")
        op, inputs, expected = case
        label = f"{op}{inputs}"
        fields = line.split()
        if (len(fields) != len(inputs) + 2 or fields[0] != op
                or tuple(parse_float(x, number) for x in fields[1:-1]) != inputs):
            sys.exit(f"row {number}: expected {label}, got {line.strip()}")
        value = fields[-1]
        key = op if expected is not None else "out-of-range"
        counts[key] = counts.get(key, 0) + 1
        if expected is None:
            if value != "rejected":
                sys.exit(f"{label}: expected rejection, got {value}")
            continue
        actual = parse_float(value, number)
        if not 0 <= actual <= 1:
            sys.exit(f"{label}: invalid output {value}")
        limit = D("1e-15") if isinstance(expected, D) else D("3e-16")
        if expected in (0, 1):
            limit = D(0)
        error = abs(F(actual) - F(expected))
        if error > limit:
            sys.exit(f"{label}: got {value}, expected {expected}, "
                     f"abs error {float(error):.6g} > {limit}")
        if op not in worst or error > worst[op][0]:
            worst[op] = error, label
    for key, count in counts.items():
        if key in worst:
            error, label = worst[key]
            print(f"{key} n={count} max_abs={float(error):.6g} at {label}")
        else:
            print(f"{key} n={count} all rejected")


if __name__ == "__main__":
    check(sys.stdin)
