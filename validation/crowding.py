"""Independent layout, mask and byte checks for examples/crowding_array."""

import math
import sys

from frame import encode, quantize


SCALE = 2500.0
LETTER = 0.75
GAP_RATIO = 1.7
GRID_N = 5
BACKGROUND = 0.5
CANVAS = 321
TOLERANCE = 1e-12

REFERENCE = {
    "Right": ("11111", "10000", "11111", "10000", "11111"),
    "Down": ("11111", "10101", "10101", "10101", "10101"),
    "Left": ("11111", "00001", "11111", "00001", "11111"),
    "Up": ("10101", "10101", "10101", "10101", "11111"),
}
CASES = {
    "right_05": ("right", 0.5),
    "down_01": ("down", 0.1),
    "left_09": ("left", 0.9),
}


def round_half_up(value):
    return math.floor(value + 0.5)


def window_for(extent, width, height):
    radius = SCALE * math.tan(math.radians(extent))
    left = math.floor(width / 2 - radius)
    right = math.ceil(width / 2 + radius)
    top = math.floor(height / 2 - radius)
    bottom = math.ceil(height / 2 + radius)
    return left, top, right - left, bottom - top


def foreground_light(background, contrast):
    value = background * (1 - contrast) / (1 + contrast)
    if not (0 <= value <= 1):
        raise ValueError("foreground light outside [0, 1]")
    return value


def expected_masks(opening, left, top, width, height, span_x, span_y,
                   bg_byte, fg_byte):
    spacing = LETTER * GAP_RATIO
    offset = (GRID_N - 1) // 2
    absent = bytearray([bg_byte]) * (span_x * span_y)
    present = bytearray([bg_byte]) * (span_x * span_y)
    center_fg = 0
    outer_fg = 0
    for index in range(span_x * span_y):
        row = top + index // span_x
        column = left + index % span_x
        x_deg = math.degrees(math.atan((column + 0.5 - width / 2) / SCALE))
        y_deg = math.degrees(math.atan((height / 2 - (row + 0.5)) / SCALE))
        ix = round_half_up(x_deg / spacing)
        iy = round_half_up(y_deg / spacing)
        cell_col = ix + offset
        cell_row = offset - iy
        if not (0 <= cell_col < GRID_N and 0 <= cell_row < GRID_N):
            absent[index] = bg_byte
            present[index] = bg_byte
            continue
        local_x = x_deg - ix * spacing
        local_y = y_deg - iy * spacing
        half = LETTER / 2
        if abs(local_x) > half or abs(local_y) > half:
            absent[index] = bg_byte
            present[index] = bg_byte
            continue
        raw_col = math.floor((local_x / LETTER + 0.5) * 5)
        raw_row = math.floor((0.5 - local_y / LETTER) * 5)
        col5 = min(4, max(0, raw_col))
        row5 = min(4, max(0, raw_row))
        mask = REFERENCE[opening.capitalize()][row5][col5] == "1"
        is_center = cell_row == offset and cell_col == offset
        if mask:
            present[index] = fg_byte
            if is_center:
                center_fg += 1
            else:
                absent[index] = fg_byte
                outer_fg += 1
        else:
            absent[index] = bg_byte
            present[index] = bg_byte
    return bytes(absent), bytes(present), center_fg, outer_fg


def main():
    try:
        cases = 0
        summaries = []
        while True:
            line = sys.stdin.readline()
            if not line:
                break
            fields = line.split()
            if len(fields) != 15:
                raise ValueError(f"unexpected header: {line!r}")
            name = fields[0]
            opening = fields[1]
            contrast = float(fields[2])
            letter = float(fields[3])
            ratio = float(fields[4])
            grid_n = int(fields[5])
            background = float(fields[6])
            width, height, left, top, span_x, span_y, bg_gray, fg_gray = map(
                int, fields[7:15]
            )
            if name not in CASES or (opening, contrast) != CASES[name]:
                raise ValueError(f"{name} unexpected case definition")
            if (letter, ratio, grid_n, background) != (
                LETTER, GAP_RATIO, GRID_N, BACKGROUND
            ):
                raise ValueError(f"{name} unexpected geometry")
            if width != CANVAS or height != CANVAS:
                raise ValueError(f"{name} unexpected canvas")
            spacing = LETTER * ratio
            extent = (GRID_N - 1) / 2 * spacing + LETTER / 2
            expected_window = window_for(extent, width, height)
            if (left, top, span_x, span_y) != expected_window:
                raise ValueError(
                    f"{name} window {(left, top, span_x, span_y)} "
                    f"expected {expected_window}"
                )
            absent_text = sys.stdin.readline().strip()
            present_text = sys.stdin.readline().strip()
            expected_len = 2 * span_x * span_y
            if len(absent_text) != expected_len or len(present_text) != expected_len:
                raise ValueError(f"{name} hex length mismatch")
            absent = bytes.fromhex(absent_text)
            present = bytes.fromhex(present_text)
            fg_light = foreground_light(background, contrast)
            measured = (background - fg_light) / (background + fg_light)
            if abs(measured - contrast) > TOLERANCE:
                raise ValueError(f"{name} Michelson contrast {measured}")
            bg_byte = quantize(encode(background), 0, 0, "nearest")
            fg_byte = quantize(encode(fg_light), 0, 0, "nearest")
            if bg_gray != bg_byte or fg_gray != fg_byte:
                raise ValueError(
                    f"{name} levels {(bg_gray, fg_gray)} expected {(bg_byte, fg_byte)}"
                )
            want_absent, want_present, center_fg, outer_fg = expected_masks(
                opening, left, top, width, height, span_x, span_y, bg_byte, fg_byte
            )
            if absent != want_absent:
                mismatch = next(
                    i for i, (a, b) in enumerate(zip(absent, want_absent)) if a != b
                )
                raise ValueError(
                    f"{name} absent byte {absent[mismatch]} "
                    f"expected {want_absent[mismatch]} at {mismatch}"
                )
            if present != want_present:
                mismatch = next(
                    i for i, (a, b) in enumerate(zip(present, want_present)) if a != b
                )
                raise ValueError(
                    f"{name} present byte {present[mismatch]} "
                    f"expected {want_present[mismatch]} at {mismatch}"
                )
            if center_fg <= 0 or outer_fg <= 0:
                raise ValueError(f"{name} empty center or outer letters")
            if present == absent:
                raise ValueError(f"{name} center presence changed no byte")
            print(
                f"{name}: {len(present)} exact gray8, {outer_fg} outer and "
                f"{center_fg} center foreground pixels, bg={bg_byte} fg={fg_byte}"
            )
            summaries.append((name, bytes(present), bg_byte, fg_byte))
            cases += 1
        if cases != len(CASES):
            raise ValueError(f"expected {len(CASES)} cases, got {cases}")
        if len({summary[1] for summary in summaries}) != len(summaries):
            raise ValueError("distinct openings produced identical patterns")
        print(
            f"{cases} crowding arrays matched, maximum absolute byte/contrast "
            "error 0"
        )
    except (ValueError, StopIteration) as error:
        sys.exit(str(error))


if __name__ == "__main__":
    main()
