"""Independent reference for examples/weibull_curves."""

import math
import sys

from weibull_fit import level_for_accuracy, probability

HEADER = "weibull-curves-v1 observer-weibull-minstd-v1"
CURVES = [
    ("baseline", 0.4, 2.0, 0.5, 0.02),
    ("shallow", 0.4, 1.2, 0.5, 0.02),
    ("steep", 0.4, 4.0, 0.5, 0.02),
    ("guess4afc", 0.4, 2.0, 0.25, 0.02),
    ("lapsehigh", 0.4, 2.0, 0.5, 0.1),
]
ACCURACIES = [0.6, 0.75, 0.9, 0.95]
TOLERANCE = 1e-12


def close(actual, expected, where, tolerance=TOLERANCE):
    if not math.isfinite(actual) or abs(actual - expected) > tolerance:
        sys.exit(f"{where}: expected {expected!r}, got {actual!r}")
    return abs(actual - expected)


def main():
    lines = sys.stdin.read().strip().splitlines()
    if not lines or lines[0] != HEADER:
        sys.exit("header mismatch")
    index = 1
    max_error = 0.0
    for label, threshold, slope, guess, lapse in CURVES:
        fields = lines[index].split()
        index += 1
        if fields[0] != "curve" or len(fields) != 6:
            sys.exit(f"invalid curve line: {fields}")
        observed = dict(field.split("=", 1) for field in fields[1:])
        if observed["label"] != label:
            sys.exit("curve label mismatch")
        for key, expected in (
            ("threshold", threshold),
            ("slope", slope),
            ("guess_rate", guess),
            ("lapse_rate", lapse),
        ):
            close(float(observed[key]), expected, f"{label} {key}")
    for label, threshold, slope, guess, lapse in CURVES:
        for accuracy in ACCURACIES:
            fields = lines[index].split()
            index += 1
            if fields[0] != "accuracy" or len(fields) != 4:
                sys.exit(f"invalid accuracy line: {fields}")
            observed = dict(field.split("=", 1) for field in fields[1:3])
            if observed["label"] != label:
                sys.exit("accuracy label mismatch")
            close(float(observed["accuracy"]), accuracy, "accuracy input")
            expected = level_for_accuracy(
                accuracy, threshold, slope, guess, lapse
            )
            tail = fields[3:]
            if expected is None:
                if tail != ["InvalidAccuracy"]:
                    sys.exit("expected InvalidAccuracy")
            else:
                if len(tail) != 1 or not tail[0].startswith("level="):
                    sys.exit("missing accuracy level")
                max_error = max(
                    max_error,
                    close(float(tail[0].split("=", 1)[1]), expected, "accuracy level"),
                )
    for label, threshold, slope, guess, lapse in CURVES:
        for step in range(101):
            level = step / 100.0
            fields = lines[index].split()
            index += 1
            if fields[0] != "curve_probability" or len(fields) != 4:
                sys.exit(f"invalid probability line: {fields}")
            observed = dict(field.split("=", 1) for field in fields[1:])
            if observed["label"] != label:
                sys.exit("probability label mismatch")
            close(float(observed["level"]), level, "probability level")
            expected = probability(level, threshold, slope, guess, lapse)
            max_error = max(
                max_error,
                close(
                    float(observed["probability"]),
                    expected,
                    f"{label} probability {level}",
                ),
            )
    if index != len(lines):
        sys.exit("trailing output")
    print(
        f"{len(CURVES)} curves x 101 levels, {len(CURVES) * len(ACCURACIES)} "
        f"inverse checks; max abs err={max_error:.3g}"
    )


if __name__ == "__main__":
    main()
