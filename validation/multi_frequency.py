"""Independent reference for examples/multi_frequency."""

import math
import sys

TOLERANCE = 1e-12


def close(actual, expected, where, tolerance=TOLERANCE):
    if not math.isfinite(actual) or abs(actual - expected) > tolerance:
        sys.exit(f"{where}: expected {expected!r}, got {actual!r}")
    return abs(actual - expected)


def parse_fields(line):
    return line.split()[0], dict(
        field.split("=", 1) for field in line.split()[1:]
    )


def main():
    lines = sys.stdin.read().strip().splitlines()
    if not lines or lines[0] != "multi-frequency-v1 synthetic_teaching_data=true":
        sys.exit("header mismatch")
    scale = 428.0 / 85.60 * 500.0
    nyquist = math.pi * scale / 360.0
    index = 1
    kind, display = parse_fields(lines[index])
    index += 1
    if kind != "display":
        sys.exit("display line mismatch")
    close(float(display["nyquist_cpd"]), nyquist, "nyquist")
    frequencies = [1.0, 2.0, 4.0, 8.0, 16.0, 24.0]
    thresholds = [0.018, 0.008, 0.005, 0.009, 0.022, 0.06]
    max_error = 0.0
    for frequency, threshold in zip(frequencies, thresholds):
        kind, observed = parse_fields(lines[index])
        index += 1
        if kind != "frequency":
            sys.exit("frequency line mismatch")
        close(float(observed["value"]), frequency, "frequency input")
        expected_ok = frequency < nyquist
        expected_period = 2.0 * nyquist / frequency
        if (observed["sampling_ok"] == "true") != expected_ok:
            sys.exit(f"sampling mismatch at {frequency}")
        max_error = max(
            max_error,
            close(
                float(observed["pixels_per_cycle"]),
                expected_period,
                "pixels_per_cycle",
            ),
        )
        close(float(observed["threshold"]), threshold, "threshold input")
        max_error = max(
            max_error,
            close(
                float(observed["sensitivity"]),
                1.0 / threshold,
                "sensitivity",
            ),
        )
    if index != len(lines):
        sys.exit("trailing output")
    print(
        f"6 synthetic frequency rows; contrast sensitivity = 1/threshold; "
        f"max abs err={max_error:.3g}"
    )


if __name__ == "__main__":
    main()
