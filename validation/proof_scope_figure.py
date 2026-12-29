"""Render docs/images/proof-scope.svg, a schematic of verified vs unverified scope.

The counts and package names match docs/proof.md at Science ddcf32b (default
mathematical-integer model: frame 18, staircase 2, two_interval 2 goals).
"""

from xml.sax.saxutils import escape

from figures import (
    BLUE,
    GRID,
    INK,
    MUTED,
    ORANGE,
    PANEL,
    TEAL,
    YELLOW,
    svg_header,
)


def box(x, y, w, h, stroke, fill, title, lines):
    parts = [
        f'<rect x="{x}" y="{y}" width="{w}" height="{h}" rx="8" fill="{fill}" stroke="{stroke}" stroke-width="2"/>',
        f'<text x="{x+14}" y="{y+26}" class="sec" fill="{stroke}">{escape(title)}</text>',
    ]
    for i, line in enumerate(lines):
        parts.append(f'<text x="{x+14}" y="{y+48+i*17}" class="small">{escape(line)}</text>')
    return parts


def main():
    w, h = 1000, 500
    parts = [svg_header(
        w, h,
        "What formal proofs cover and do not cover in GaborSight Science",
        "Schematic comparing verified integer contracts (frame pixel indexing, staircase streak transitions, one two-interval plan) with unverified floating-point rendering, statistical estimation, host scheduling and physical or clinical claims. Counts refer to docs/proof.md at baseline ddcf32b.",
    )]
    parts.append('<text x="28" y="34" class="title">Formal verification covers small integer contracts, not the whole measurement claim</text>')
    parts.append('<text x="28" y="54" class="subtitle">Schematic based on docs/proof.md · default mathematical-integer model at baseline ddcf32b: 22 goals passed (not re-run on Windows)</text>')
    # Left column: verified
    parts.append(f'<rect x="24" y="72" width="440" height="380" rx="10" fill="#F0FDF4" stroke="{TEAL}" stroke-width="2"/>')
    parts.append(f'<text x="42" y="98" class="sec" fill="{TEAL}">Checked by moon prove (Z3) · 22 goals</text>')
    verified = [
        ("frame · 18 goals", [
            "pixel_at splits an in-range linear index into row/column",
            "row × width + column reconstructs the original index",
            "pixel_in_buffer bounds: rectangle area ≤ 4,194,304 pixels",
            "does not include allocation or outer render call chain",
        ]),
        ("staircase · 2 goals", [
            "Streak transition table matches response_post",
            "six-hit trace always yields Hold, Hold, Decrease ×2",
            "does not prove bias, stopping reliability or human accuracy",
        ]),
        ("two_interval · 2 goals", [
            "one valid state transition keeps state in domain",
            "exactly one of the two target flags is true",
            "does not prove randomness quality or host execution",
        ]),
    ]
    y = 116
    for title, lines in verified:
        parts.extend(box(44, y, 396, 106, BLUE, "#EFF6FF", title, lines))
        y += 112
    # Right column: outside
    parts.append(f'<rect x="492" y="72" width="484" height="380" rx="10" fill="#FFF7ED" stroke="{ORANGE}" stroke-width="2"/>')
    parts.append(f'<text x="510" y="98" class="sec" fill="{ORANGE}">Outside current proof contracts</text>')
    outside = [
        ("Floating-point & rendering", [
            "sRGB transfer, rounding, Bayer phase and composite linear light",
            "checked by independent Python references, not Z3",
        ]),
        ("Statistics & estimation", [
            "Weibull likelihood, confidence intervals, staircase RMSE/bias",
            "reversal-level estimate has no coverage proof",
        ]),
        ("Host & software environment", [
            "trial validation, deduplication, persistence and export",
            "browser timing, compositor scaling, ICC profiles",
        ]),
        ("Physical & clinical claims", [
            "display luminance needs a photometer",
            "optical onset latency needs a photodiode",
            "code correctness is not clinical efficacy",
        ]),
    ]
    y = 114
    for title, lines in outside:
        parts.extend(box(512, y, 448, 74, ORANGE, "#FFFBEB", title, lines))
        y += 82
    parts.append(
        f'<text x="28" y="476" class="small">'
        'Machine-integer model at baseline: frame 19 and two_interval 9 goals pass; 5 timeouts in docs/proof.md belong to historical baseline 1f2ce7c. '
        'Reproduce on Linux/WSL with moonx validation/prove.mbtx.</text>'
    )
    parts.append('</svg>\n')
    svg = "\n".join(parts)
    import sys
    if len(sys.argv) >= 2:
        with open(sys.argv[1], "w", encoding="utf-8") as handle:
            handle.write(svg)
    else:
        sys.stdout.write(svg)


if __name__ == "__main__":
    main()
