"""Render docs/images/crowding-array.webp from examples/crowding_array output.

Usage:
  moon run examples/crowding_array --target js | python validation/crowding_figure.py --output docs/images/crowding-array.webp
  python validation/crowding_figure.py --input output.txt --output docs/images/crowding-array.webp

Needs Pillow and Matplotlib. The two displayed panels are the exact 257x257
8-bit gray8 buffers produced by the MoonBit example (right opening, contrast
0.5), shown with nearest-neighbour interpolation.
"""

import argparse
import io
import sys

import matplotlib

matplotlib.use("Agg")
import matplotlib.pyplot as plt
import numpy as np
from PIL import Image

CASE = "right_05"


def read_lines(path):
    if path:
        with open(path, encoding="utf-8") as handle:
            return handle.read().splitlines()
    return sys.stdin.read().splitlines()


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--input", default=None)
    parser.add_argument("--output", required=True)
    parser.add_argument("--case", default=CASE)
    args = parser.parse_args()
    lines = read_lines(args.input)
    cases = {}
    index = 0
    while index < len(lines):
        fields = lines[index].split()
        if len(fields) == 15 and fields[0] in ("right_05", "down_01", "left_09"):
            header = fields
            absent = lines[index + 1].strip()
            present = lines[index + 2].strip()
            cases[fields[0]] = (header, absent, present)
            index += 3
        else:
            index += 1
    if args.case not in cases:
        raise SystemExit(f"case {args.case} not found in crowding output")
    header, absent_hex, present_hex = cases[args.case]
    name, opening, contrast, letter, gap_ratio, grid_n, background = header[:7]
    width, height = int(header[7]), int(header[8])
    left, top, span_x, span_y = map(int, header[9:13])
    bg_gray, fg_gray = int(header[13]), int(header[14])
    absent = np.frombuffer(bytes.fromhex(absent_hex), dtype=np.uint8).reshape(span_y, span_x)
    present = np.frombuffer(bytes.fromhex(present_hex), dtype=np.uint8).reshape(span_y, span_x)
    if absent.size != span_x * span_y or present.size != span_x * span_y:
        raise SystemExit("unexpected buffer length")
    fig, axes = plt.subplots(1, 2, figsize=(9.2, 5.0), dpi=160)
    fig.patch.set_facecolor("white")
    panels = [
        (absent, "Absent: center letter hidden, outer flankers visible"),
        (present, "Present: center letter shown"),
    ]
    for ax, (buffer, title) in zip(axes, panels):
        ax.imshow(buffer, cmap="gray", vmin=0, vmax=255, interpolation="nearest")
        ax.set_title(title, fontsize=10)
        ax.set_xticks([])
        ax.set_yticks([])
        for spine in ax.spines.values():
            spine.set_color("#9ca3af")
    fig.suptitle(
        "Crowding array: actual gray8 output of examples/crowding_array",
        fontsize=12,
        fontweight="bold",
        y=0.97,
    )
    fig.text(
        0.5,
        0.035,
        f"opening={opening}, contrast={contrast}, letter={letter} deg, gap_ratio={gap_ratio}, "
        f"grid={grid_n}x{grid_n}, window={span_x}x{span_y} at ({left},{top}); "
        f"background gray8={bg_gray}, foreground gray8={fg_gray}",
        ha="center",
        fontsize=8.5,
        color="#374151",
    )
    fig.text(
        0.5,
        0.012,
        "Nearest-neighbour display of exact buffers; synthetic data, not human measurement.",
        ha="center",
        fontsize=8,
        color="#4b5563",
    )
    fig.subplots_adjust(left=0.03, right=0.97, top=0.84, bottom=0.12, wspace=0.08)
    buffer = io.BytesIO()
    fig.savefig(buffer, format="png")
    plt.close(fig)
    buffer.seek(0)
    image = Image.open(buffer).convert("RGB")
    image.save(args.output, format="WEBP", lossless=True, method=6)
    print(
        f"wrote {args.output}: {image.width}x{image.height}, "
        f"{span_x}x{span_y} source buffers, lossless WebP"
    )


if __name__ == "__main__":
    main()
