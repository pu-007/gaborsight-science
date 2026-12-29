"""Independent reference for examples/sampling_limits."""

import math
import sys

TOLERANCE = 1e-9


def close(actual, expected, where, tolerance=TOLERANCE):
    if not math.isfinite(actual) or abs(actual - expected) > tolerance:
        sys.exit(f"{where}: expected {expected!r}, got {actual!r}")
    return abs(actual - expected)


def nyquist(scale, x):
    return math.pi * (scale * scale + x * x) / (360.0 * scale)


def region_limit(scale, low, high):
    if low <= 0.0 <= high:
        x = 0.0
    elif abs(low) < abs(high):
        x = low
    else:
        x = high
    return nyquist(scale, x)


def parse_fields(line):
    return line.split()[0], dict(
        field.split("=", 1) for field in line.split()[1:]
    )


def main():
    lines = sys.stdin.read().strip().splitlines()
    if not lines or lines[0] != "sampling-limits-v1":
        sys.exit("header mismatch")
    scale = 428.0 / 85.60 * 500.0
    index = 1
    kind, display = parse_fields(lines[index])
    index += 1
    if kind != "display" or abs(float(display["px_per_mm"]) - 5.0) > 1e-12:
        sys.exit("display line mismatch")
    max_error = 0.0
    for x in [
        0.0, 250.0, 500.0, 750.0, 1000.0, 1250.0, 1500.0, 1750.0, 2000.0,
    ]:
        kind, observed = parse_fields(lines[index])
        index += 1
        if kind != "nyquist" or float(observed["x_px"]) != x:
            sys.exit("nyquist line mismatch")
        max_error = max(
            max_error,
            close(
                float(observed["frequency_cpd"]),
                nyquist(scale, x),
                f"nyquist {x}",
            ),
        )
    regions = {
        "centered": (-256.0, 256.0),
        "offaxis": (1000.0, 1256.0),
    }
    limits = {}
    for name in ("centered", "offaxis"):
        kind, observed = parse_fields(lines[index])
        index += 1
        low, high = regions[name]
        if kind != "region" or observed["region"] != name:
            sys.exit("region line mismatch")
        limits[name] = region_limit(scale, low, high)
        max_error = max(
            max_error,
            close(
                float(observed["nyquist_cpd"]),
                limits[name],
                f"region {name}",
            ),
        )
    for frequency in [4.0, 8.0, 12.0, 16.0, 20.0, 24.0, 28.0]:
        for name in ("centered", "offaxis"):
            kind, observed = parse_fields(lines[index])
            index += 1
            if kind != "check" or observed["region"] != name:
                sys.exit("check line mismatch")
            close(float(observed["frequency_cpd"]), frequency, "check frequency")
            limit = limits[name]
            expected_pass = frequency < limit
            expected_period = 2.0 * limit / frequency
            if (observed["result"] == "pass") != expected_pass:
                sys.exit(f"sampling classification mismatch at {frequency} {name}")
            max_error = max(
                max_error,
                close(
                    float(observed["pixels_per_cycle"]),
                    expected_period,
                    "pixels_per_cycle",
                ),
            )
    limit = limits["centered"]
    bits = int.from_bytes(
        __import__("struct").pack(">d", limit), "big"
    )
    for delta in (-1, 0, 1):
        frequency = __import__("struct").unpack(
            ">d", int(bits + delta).to_bytes(8, "big")
        )[0]
        kind, observed = parse_fields(lines[index])
        index += 1
        if kind != "check" or observed["region"] != "boundary":
            sys.exit("boundary line mismatch")
        close(float(observed["frequency_cpd"]), frequency, "boundary frequency")
        expected_pass = frequency < limit
        if (observed["result"] == "pass") != expected_pass:
            sys.exit(f"boundary classification mismatch at delta {delta}")
        max_error = max(
            max_error,
            close(
                float(observed["pixels_per_cycle"]),
                2.0 * limit / frequency,
                "boundary pixels_per_cycle",
            ),
        )
    if index != len(lines):
        sys.exit("trailing output")
    print(
        f"7 frequencies x 2 regions + 3 boundary probes; "
        f"max abs err={max_error:.3g}"
    )


if __name__ == "__main__":
    main()
