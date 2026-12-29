"""Shared visual language for deterministic tutorial SVG figures.

Uses the same Okabe-Ito colorblind-safe palette and typography as
validation/figures.py. Differences are always encoded by line style, marker
shape or direct labels in addition to color.
"""

from html import escape
import sys

FONT = "DejaVu Sans, Liberation Sans, Arial, Helvetica, sans-serif"
MONO = "DejaVu Sans Mono, Liberation Mono, monospace"
INK = "#111827"
MUTED = "#4B5563"
GRID = "#E5E7EB"
BG = "#FFFFFF"
PANEL = "#F8FAFC"
BLUE = "#0072B2"
ORANGE = "#D55E00"
TEAL = "#009E73"
YELLOW = "#E69F00"
SKY = "#56B4E9"
PINK = "#CC79A7"
VIOLET = "#7C3AED"


def svg_open(width, height, title, desc):
    return (
        '<?xml version="1.0" encoding="UTF-8"?>\n'
        f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {width} {height}" '
        f'width="{width}" height="{height}" role="img" '
        'aria-labelledby="fig-title fig-desc">\n'
        f'  <title id="fig-title">{escape(title)}</title>\n'
        f'  <desc id="fig-desc">{escape(desc)}</desc>\n'
        '  <defs>\n'
        '    <style>\n'
        f'      text {{ font-family: {FONT}; fill: {INK}; }}\n'
        '      .title { font-size: 17px; font-weight: 700; }\n'
        f'      .subtitle {{ font-size: 11.5px; fill: {MUTED}; }}\n'
        '      .section { font-size: 13px; font-weight: 700; }\n'
        '      .label { font-size: 11px; }\n'
        f'      .small {{ font-size: 10px; fill: {MUTED}; }}\n'
        f'      .tick {{ font-size: 9.5px; fill: {MUTED}; }}\n'
        f'      .mono {{ font-family: {MONO}; font-size: 10px; }}\n'
        '    </style>\n'
        '  </defs>\n'
        f'  <rect width="{width}" height="{height}" fill="{BG}"/>\n'
    )


def panel(x, y, w, h):
    return (
        f'  <rect x="{x}" y="{y}" width="{w}" height="{h}" rx="8" '
        f'fill="{PANEL}" stroke="{GRID}"/>\n'
    )


def read_lines():
    if len(sys.argv) >= 2:
        with open(sys.argv[1], encoding="utf-8") as handle:
            return handle.read().splitlines()
    return sys.stdin.read().splitlines()


def write_svg(svg):
    if len(sys.argv) >= 3:
        with open(sys.argv[2], "w", encoding="utf-8") as handle:
            handle.write(svg)
    else:
        sys.stdout.write(svg)


def fields(line):
    kind, *tokens = line.split()
    return kind, dict(token.split("=", 1) for token in tokens)
