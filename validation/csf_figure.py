"""Render docs/images/csf-synthetic.svg from examples/multi_frequency."""

import math

from figure_style import (
    BLUE,
    GRID,
    INK,
    MUTED,
    ORANGE,
    PANEL,
    TEAL,
    fields,
    panel,
    read_lines,
    svg_open,
    write_svg,
)

WIDTH, HEIGHT = 840, 520


def main():
    lines = read_lines()
    rows = []
    nyquist = None
    for line in lines:
        if line.startswith("frequency "):
            _, data = fields(line)
            rows.append(data)
        elif line.startswith("display "):
            _, data = fields(line)
            nyquist = float(data["nyquist_cpd"])
    if not rows:
        raise SystemExit("no frequency rows")
    out = [svg_open(
        WIDTH, HEIGHT,
        "Synthetic contrast sensitivity function across spatial frequencies",
        "Illustrative synthetic detection thresholds at 1-24 cpd converted to "
        "contrast sensitivity S=1/C. These are teaching data, not human "
        "measurements. The 24 cpd point exceeds the local axial Nyquist limit "
        "of the example display and is marked as not renderable there.",
    )]
    out.append('<text x="24" y="30" class="title">From per-frequency thresholds to a contrast sensitivity function</text>\n')
    out.append(
        '<text x="24" y="49" class="subtitle">'
        'Synthetic teaching data from examples/multi_frequency (not human measurements) · '
        'S(f) = 1 / C(f) · log–log axes</text>\n'
    )
    out.append(panel(24, 66, 792, 392))
    x0, y0, pw, ph = 96, 108, 670, 290
    f_lo, f_hi = 0.8, 30.0
    s_lo, s_hi = 10.0, 250.0
    def sx(f):
        return x0 + pw * (math.log10(f) - math.log10(f_lo)) / (
            math.log10(f_hi) - math.log10(f_lo)
        )
    def sy(s):
        return y0 + ph * (1.0 - (math.log10(s) - math.log10(s_lo)) / (
            math.log10(s_hi) - math.log10(s_lo)
        ))
    out.append(f'<line x1="{x0}" y1="{y0+ph}" x2="{x0+pw}" y2="{y0+ph}" stroke="{INK}"/>\n')
    out.append(f'<line x1="{x0}" y1="{y0}" x2="{x0}" y2="{y0+ph}" stroke="{INK}"/>\n')
    for tick in [1, 2, 4, 8, 16, 24]:
        x = sx(tick)
        out.append(f'<line x1="{x:.1f}" y1="{y0}" x2="{x:.1f}" y2="{y0+ph}" stroke="{GRID}"/>\n')
        out.append(f'<text x="{x:.1f}" y="{y0+ph+17}" text-anchor="middle" class="tick">{tick}</text>\n')
    for tick in [10, 20, 50, 100, 200]:
        y = sy(tick)
        out.append(f'<line x1="{x0}" y1="{y:.1f}" x2="{x0+pw}" y2="{y:.1f}" stroke="{GRID}"/>\n')
        out.append(f'<text x="{x0-8}" y="{y+3:.1f}" text-anchor="end" class="tick">{tick}</text>\n')
    out.append(f'<text x="{x0+pw/2}" y="{y0+ph+37}" text-anchor="middle" class="label">spatial frequency (cpd, log scale)</text>\n')
    out.append(f'<text x="44" y="{y0+ph/2}" transform="rotate(-90 44 {y0+ph/2})" text-anchor="middle" class="label">contrast sensitivity S = 1/C (log scale)</text>\n')
    accepted = [row for row in rows if row["sampling_ok"] == "true"]
    rejected = [row for row in rows if row["sampling_ok"] != "true"]
    pts = " ".join(f"{sx(float(row['value'])):.1f},{sy(float(row['sensitivity'])):.1f}" for row in accepted)
    if len(accepted) > 1:
        out.append(f'<polyline fill="none" stroke="{BLUE}" stroke-width="2.4" points="{pts}"/>\n')
    for row in accepted:
        f = float(row["value"])
        s = float(row["sensitivity"])
        x, y = sx(f), sy(s)
        out.append(f'<circle cx="{x:.1f}" cy="{y:.1f}" r="5" fill="{BLUE}" stroke="{INK}" stroke-width="0.8"/>\n')
        out.append(f'<text x="{x:.1f}" y="{y-12:.1f}" text-anchor="middle" class="mono">S={s:.1f}</text>\n')
        out.append(f'<text x="{x:.1f}" y="{y+20:.1f}" text-anchor="middle" class="small">C={float(row["threshold"]):g}</text>\n')
    for row in rejected:
        f = float(row["value"])
        s = float(row["sensitivity"])
        x, y = sx(f), sy(s)
        out.append(f'<circle cx="{x:.1f}" cy="{y:.1f}" r="6" fill="{PANEL}" stroke="{ORANGE}" stroke-width="2.2" stroke-dasharray="3,2"/>\n')
        out.append(f'<text x="{x-8:.1f}" y="{y-10:.1f}" text-anchor="end" class="small" fill="{ORANGE}">not renderable here (24 cpd)</text>\n')
    if nyquist is not None:
        x = sx(nyquist)
        out.append(f'<line x1="{x:.1f}" y1="{y0}" x2="{x:.1f}" y2="{y0+ph}" stroke="{TEAL}" stroke-dasharray="5,4"/>\n')
        out.append(f'<text x="{x-4:.1f}" y="{y0+12}" text-anchor="end" class="small" fill="{TEAL}">axial Nyquist {nyquist:.2f} cpd</text>\n')
    out.append(
        '<text x="24" y="482" class="small">'
        'Five renderable frequencies pass centered sampling; 24 cpd fails and is shown only as a display limit. '
        'Source: examples/multi_frequency.</text>\n'
    )
    out.append("</svg>\n")
    write_svg("".join(out))


if __name__ == "__main__":
    main()
