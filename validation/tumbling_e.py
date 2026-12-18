"""Check the four MoonBit masks on stdin, optionally preserving them as PNG."""

import argparse
from pathlib import Path
import sys

# The three full arms are separated by one empty band. Close both gaps
# opposite the named opening. No rotation or MoonBit output sets these bits.
REFERENCE = {
    "Right": ("11111", "10000", "11111", "10000", "11111"),
    "Down": ("11111", "10101", "10101", "10101", "10101"),
    "Left": ("11111", "00001", "11111", "00001", "11111"),
    "Up": ("10101", "10101", "10101", "10101", "11111"),
}
ZOOM = 64


def check(text):
    masks = {}
    for line in text.splitlines():
        fields = line.split()
        if len(fields) != 6 or fields[0] not in REFERENCE or fields[0] in masks:
            sys.exit(f"invalid or duplicate mask: {line!r}")
        name, *rows = fields
        for r, (row, expected) in enumerate(zip(rows, REFERENCE[name], strict=True)):
            if len(row) != 5:
                sys.exit(f"{name} row={r} expected width 5, got {len(row)}")
            for c, (bit, target) in enumerate(zip(row, expected, strict=True)):
                if bit != target:
                    sys.exit(f"{name} row={r} column={c} expected {target}, got {bit}")
        masks[name] = rows
        print(f"{name} 25/25 foreground={''.join(rows).count('1')}")
    if missing := REFERENCE.keys() - masks.keys():
        sys.exit(f"missing masks: {sorted(missing)}")
    print("100/100 cells matched, maximum absolute bit error=0")
    return masks


def save_images(directory, masks, text):
    from PIL import Image

    directory.mkdir()
    (directory / "masks.txt").write_text(text, encoding="ascii")
    for name, rows in masks.items():
        pixels = bytes(0 if bit == "1" else 255 for row in rows for bit in row)
        original = Image.frombytes("L", (5, 5), pixels)
        original.save(directory / f"{name}.png")
        zoom = original.resize((5 * ZOOM, 5 * ZOOM), Image.Resampling.NEAREST)
        zoom.save(directory / f"{name}-{ZOOM}x.png")
    print(f"{directory} 5x5 grayscale foreground=0 background=255 nearest={ZOOM}x")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--images", type=Path, help="new output directory (needs Pillow)")
    args = parser.parse_args()
    source = sys.stdin.read()
    masks = check(source)
    if args.images:
        save_images(args.images, masks, source)
