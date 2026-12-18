"""Independent rational reference for the public spacing example. Run at module root."""
from fractions import Fraction
from math import isfinite, ulp
import re
import sys

# The example prints shortest round-tripping doubles. For these four small
# positive inputs, allow at most one unit in the last place of the reference.
rows = sys.stdin.read().splitlines()
if len(rows) != 4:
    raise ValueError(f"expected four spacing results, got {len(rows)}")
errors = []
for n, row in zip((2, 3, 4, 8), rows, strict=True):
    match = re.fullmatch(rf"{n} wavelengths at 6 cpd = (\S+) deg", row)
    if not match:
        raise ValueError(row)
    value = float(match[1])
    reference = Fraction(n, 6)
    if not isfinite(value):
        raise ValueError(row)
    error = abs(Fraction.from_float(value) - reference)
    if error > ulp(float(reference)):
        raise ValueError(f"{n} wavelengths: {float(error)} deg error")
    errors.append(error)
print(f"{len(rows)} samples, max absolute error {float(max(errors)):.3g} deg")
