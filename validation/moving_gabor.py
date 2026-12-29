"""Independent pixel and layout checks for examples/moving."""

import math
import sys

from frame import encode, quantize


SCALE = 2500.0
GAP = 0.6
RADIUS = 0.75
FREQUENCY = 6.0
SIGMA_U = 0.2
SIGMA_V = 0.2
CONTRAST = 0.4
PHASE = 0.0
BACKGROUND = 0.5
TOLERANCE = 1e-12

CASES = {
    "left_08": ("left", 0.8),
    "right_15": ("right", 1.5),
    "up_10": ("up", 1.0),
    "down_12": ("down", 1.2),
}


def offset_px(deg):
    return SCALE * math.tan(math.radians(deg))


def positions(direction, shift):
    if direction in ("left", "right"):
        x = -shift if direction == "left" else shift
        return [(0.0, GAP), (0.0, -GAP), (x, 0.0)]
    y = -shift if direction == "down" else shift
    return [(-GAP, 0.0), (GAP, 0.0), (0.0, y)]


def support(center_x, center_y, width, height, radius=RADIUS):
    left = math.floor(width / 2 + offset_px(center_x - radius))
    right = math.ceil(width / 2 + offset_px(center_x + radius))
    top = math.floor(height / 2 - offset_px(center_y + radius))
    bottom = math.ceil(height / 2 - offset_px(center_y - radius))
    return left, top, right - left, bottom - top


def union(a, b):
    left = min(a[0], b[0])
    top = min(a[1], b[1])
    right = max(a[0] + a[2], b[0] + b[2])
    bottom = max(a[1] + a[3], b[1] + b[3])
    return left, top, right - left, bottom - top


def angle(x_px):
    return math.degrees(math.atan(x_px / SCALE))


def carrier(x_deg, y_deg, direction_deg):
    theta = math.radians(direction_deg)
    u = x_deg * math.cos(theta) + y_deg * math.sin(theta)
    v = -x_deg * math.sin(theta) + y_deg * math.cos(theta)
    envelope = math.exp(-0.5 * ((u / SIGMA_U) ** 2 + (v / SIGMA_V) ** 2))
    phase = math.tau * FREQUENCY * u + math.radians(PHASE)
    return CONTRAST * envelope * math.cos(phase)


def check_header(name, header):
    (
        direction, shift, gap, radius, frequency, sigma_u, sigma_v, contrast,
        phase, direction_deg, background,
    ) = header
    if name not in CASES or direction != CASES[name][0]:
        raise ValueError(f"{name} unexpected name or direction {direction!r}")
    if float(shift) != CASES[name][1]:
        raise ValueError(f"{name} unexpected shift {shift}")
    for key, actual, expected in (
        ("gap", float(gap), GAP),
        ("radius", float(radius), RADIUS),
        ("frequency", float(frequency), FREQUENCY),
        ("sigma_u", float(sigma_u), SIGMA_U),
        ("sigma_v", float(sigma_v), SIGMA_V),
        ("contrast", float(contrast), CONTRAST),
        ("phase", float(phase), PHASE),
        ("background", float(background), BACKGROUND),
    ):
        if actual != expected:
            raise ValueError(f"{name} {key}={actual} expected {expected}")
    expected_direction_deg = 90.0 if direction in ("up", "down") else 0.0
    if float(direction_deg) != expected_direction_deg:
        raise ValueError(f"{name} carrier direction {direction_deg}")
    return float(direction_deg)


def parse_header(line):
    fields = line.split()
    if len(fields) != 18:
        raise ValueError(f"unexpected header field count {len(fields)}: {line!r}")
    name = fields[0]
    width, height, left, top, span_x, span_y = map(int, fields[1:7])
    return name, width, height, (left, top, span_x, span_y), fields[7:]


def main():
    try:
        global_maxima = [0.0, 0.0]
        cases = []
        line = sys.stdin.readline()
        if not line:
            raise ValueError("empty input")
        while line:
            name, width, height, window, header = parse_header(line)
            direction_deg = check_header(name, header)
            if width != 201 or height != 201:
                raise ValueError(f"{name} unexpected canvas {width}x{height}")
            shift = CASES[name][1]
            supports = [
                support(x, y, width, height)
                for x, y in positions(CASES[name][0], shift)
            ]
            expected_window = union(union(supports[0], supports[1]), supports[2])
            if window != expected_window:
                raise ValueError(f"{name} window {window} expected {expected_window}")
            left, top, span_x, span_y = window
            pixels = []
            maxima = [0.0, 0.0]
            for index in range(span_x * span_y):
                row = top + index // span_x
                column = left + index % span_x
                fields = sys.stdin.readline().split()
                if len(fields) != 5:
                    raise ValueError(f"{name} malformed pixel line at {index}")
                actual_row, actual_column = int(fields[0]), int(fields[1])
                if (actual_row, actual_column) != (row, column):
                    raise ValueError(f"{name} pixel order at {index}")
                linear = float(fields[2])
                srgb = float(fields[3])
                byte = int(fields[4])
                x_px = column + 0.5 - width / 2
                y_px = height / 2 - (row + 0.5)
                terms = []
                for target_index, (target_x, target_y) in enumerate(
                    positions(CASES[name][0], shift)
                ):
                    tleft, ttop, twidth, theight = supports[target_index]
                    if not (tleft <= column < tleft + twidth and
                            ttop <= row < ttop + theight):
                        continue
                    center_x = offset_px(target_x)
                    center_y = offset_px(target_y)
                    x_deg = angle(x_px) - angle(center_x)
                    y_deg = angle(y_px) - angle(center_y)
                    terms.append(carrier(x_deg, y_deg, direction_deg))
                want_linear = BACKGROUND + BACKGROUND * math.fsum(terms)
                want_srgb = encode(want_linear)
                linear_error = abs(linear - want_linear)
                srgb_error = abs(srgb - want_srgb)
                if linear_error > TOLERANCE or srgb_error > TOLERANCE:
                    raise ValueError(
                        f"{name} ({row},{column}) errors "
                        f"{linear_error} {srgb_error}"
                    )
                want_byte = quantize(want_srgb, row, column, "nearest")
                if byte != want_byte:
                    raise ValueError(
                        f"{name} ({row},{column}) byte {byte} expected {want_byte}"
                    )
                maxima = [max(maxima[0], linear_error), max(maxima[1], srgb_error)]
                global_maxima = [
                    max(global_maxima[0], maxima[0]),
                    max(global_maxima[1], maxima[1]),
                ]
                pixels.append((linear, srgb, byte))
            print(
                f"{name}: {len(pixels)} exact gray8, max abs linear/sRGB "
                f"{maxima[0]:.3g}/{maxima[1]:.3g}"
            )
            cases.append((name, pixels))
            line = sys.stdin.readline()
        if len(cases) != len(CASES):
            raise ValueError(f"expected {len(CASES)} cases, got {len(cases)}")
        by_name = {name: pixels for name, pixels in cases}
        for a, b in (("left_08", "right_15"), ("up_10", "down_12")):
            if by_name[a] == by_name[b]:
                raise ValueError(f"{a} and {b} produced identical bytes")
        print(
            f"{len(cases)} moving-Gabor cases matched, maximum absolute "
            f"linear/sRGB error {max(global_maxima):.3g}"
        )
    except (ValueError, IndexError) as error:
        sys.exit(str(error))


if __name__ == "__main__":
    main()
