"""Render docs/images/sampling-aliasing.svg from examples/sampling_limits.

Panel A plots the local axial Nyquist limit returned by Display::nyquist_cpd
for single-point probes. Panel B is an explicitly labelled analytical sampling
illustration computed in this script (the frame API rejects undersampled
frequencies instead of rendering them).
"""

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

WIDTH, HEIGHT = 1120, 470


def main():
    lines = read_lines()
    nyquist_rows = []
    regions = {}
    checks = []
    for line in lines:
        if line.startswith("nyquist "):
            _, data = fields(line)
            nyquist_rows.append((float(data["x_px"]), float(data["frequency_cpd"])))
        elif line.startswith("region "):
            _, data = fields(line)
            regions[data["region"]] = float(data["nyquist_cpd"])
        elif line.startswith("check ") and "region=boundary" not in line:
            _, data = fields(line)
            checks.append(data)
    if not nyquist_rows:
        raise SystemExit("no nyquist rows")
    out = [svg_open(
        WIDTH, HEIGHT,
        "Display sampling limits and visual aliasing",
        "Panel A plots the strict axial Nyquist rejection limit in cycles per "
        "degree against buffer-pixel eccentricity for the calibrated display "
        "(85.60 mm = 428 px at 500 mm). Panel B is an analytic illustration of "
        "aliasing when a 0.8 cycle/sample sinusoid is sampled at 1 sample/px; "
        "the frame API rejects such undersampled frequencies instead of drawing them.",
    )]
    out.append('<text x="24" y="30" class="title">Sampling limits depend on screen position; below 2 px/cycle the carrier aliases</text>\n')
    out.append(
        '<text x="24" y="49" class="subtitle">'
        'Calibration 85.60 mm = 428 buffer px, viewing distance 500 mm (S = 2500 px) · '
        'Panel A: actual Display::nyquist_cpd output; Panel B: analytical illustration</text>\n'
    )
    # Panel A
    out.append(panel(24, 66, 620, 374))
    out.append('<text x="42" y="92" class="section">A · Local axial Nyquist limit (strict rejection threshold)</text>\n')
    ax0, ay0, aw, ah = 78, 118, 530, 248
    def ax(x):
        return ax0 + aw * x / 2000.0
    def ay(f):
        return ay0 + ah * (37.0 - f) / 20.0
    out.append(f'<line x1="{ax0}" y1="{ay0+ah}" x2="{ax0+aw}" y2="{ay0+ah}" stroke="{INK}"/>\n')
    out.append(f'<line x1="{ax0}" y1="{ay0}" x2="{ax0}" y2="{ay0+ah}" stroke="{INK}"/>\n')
    for x in [0, 500, 1000, 1500, 2000]:
        out.append(f'<line x1="{ax(x):.1f}" y1="{ay0}" x2="{ax(x):.1f}" y2="{ay0+ah}" stroke="{GRID}"/>\n')
        out.append(f'<text x="{ax(x):.1f}" y="{ay0+ah+16}" text-anchor="middle" class="tick">{x}</text>\n')
    for f in [20, 25, 30, 35]:
        out.append(f'<line x1="{ax0}" y1="{ay(f):.1f}" x2="{ax0+aw}" y2="{ay(f):.1f}" stroke="{GRID}"/>\n')
        out.append(f'<text x="{ax0-7}" y="{ay(f)+3:.1f}" text-anchor="end" class="tick">{f}</text>\n')
    coords = " ".join(f"{ax(x):.1f},{ay(f):.1f}" for x, f in nyquist_rows)
    out.append(f'<polyline fill="none" stroke="{BLUE}" stroke-width="2.4" points="{coords}"/>\n')
    for x, f in nyquist_rows:
        out.append(f'<circle cx="{ax(x):.1f}" cy="{ay(f):.1f}" r="3" fill="{BLUE}"/>\n')
    for f, dash, color in [(20.0, "1,4", MUTED), (24.0, "5,4", ORANGE), (28.0, "2,3", ORANGE)]:
        out.append(f'<line x1="{ax0}" y1="{ay(f):.1f}" x2="{ax0+aw}" y2="{ay(f):.1f}" stroke="{color}" stroke-dasharray="{dash}" opacity="0.8"/>\n')
        out.append(f'<text x="{ax0+aw-2}" y="{ay(f)-4:.1f}" text-anchor="end" class="small" fill="{color}">{f:g} cpd</text>\n')
    # annotate 24 cpd centered vs off-axis
    out.append(f'<line x1="{ax(0):.1f}" y1="{ay0}" x2="{ax(0):.1f}" y2="{ay0+ah}" stroke="{TEAL}" stroke-dasharray="3,3"/>\n')
    out.append(f'<text x="{ax(0)+5}" y="{ay(regions["centered"])+14:.1f}" class="small" fill="{TEAL}">centered limit {regions["centered"]:.2f} cpd</text>\n')
    out.append(f'<line x1="{ax(1000):.1f}" y1="{ay0}" x2="{ax(1000):.1f}" y2="{ay0+ah}" stroke="{TEAL}" stroke-dasharray="3,3"/>\n')
    out.append(f'<text x="{ax(1000)+5}" y="{ay(regions["offaxis"])+14:.1f}" class="small" fill="{TEAL}">off-axis limit {regions["offaxis"]:.2f} cpd</text>\n')
    out.append(f'<text x="{ax0+aw/2}" y="{ay0+ah+34}" text-anchor="middle" class="label">buffer-pixel offset from screen centre |x| (px)</text>\n')
    out.append(f'<text x="38" y="{ay0+ah/2}" transform="rotate(-90 38 {ay0+ah/2})" text-anchor="middle" class="label">Nyquist limit (cpd)</text>\n')
    # Panel B analytic aliasing
    out.append(panel(664, 66, 432, 374))
    out.append('<text x="682" y="92" class="section">B · Aliasing when f &gt; f_s/2 (analytic illustration)</text>\n')
    bx0, by0, bw, bh = 710, 136, 360, 190
    samples = 20
    true_f = 0.8
    alias_f = 1.0 - true_f
    def bx(i):
        return bx0 + bw * i / samples
    def by(v):
        return by0 + bh * (1.0 - v) / 2.0
    out.append(f'<line x1="{bx0}" y1="{by0+bh/2:.1f}" x2="{bx0+bw}" y2="{by0+bh/2:.1f}" stroke="{GRID}"/>\n')
    out.append(f'<line x1="{bx0}" y1="{by0+bh}" x2="{bx0+bw}" y2="{by0+bh}" stroke="{INK}"/>\n')
    out.append(f'<line x1="{bx0}" y1="{by0}" x2="{bx0}" y2="{by0+bh}" stroke="{INK}"/>\n')
    dense = []
    for i in range(401):
        x = samples * i / 400.0
        v = math.cos(2.0 * math.pi * true_f * x)
        dense.append(f"{bx(x):.1f},{by(v):.1f}")
    out.append(f'<polyline fill="none" stroke="{MUTED}" stroke-width="1.4" opacity="0.65" points="{" ".join(dense)}"/>\n')
    apparent = []
    for i in range(2 * samples + 1):
        x = i / 2.0
        v = math.cos(2.0 * math.pi * alias_f * x)
        apparent.append(f"{bx(x):.1f},{by(v):.1f}")
    out.append(f'<polyline fill="none" stroke="{BLUE}" stroke-width="2.0" stroke-dasharray="6,4" points="{" ".join(apparent)}"/>\n')
    for i in range(samples + 1):
        v = math.cos(2.0 * math.pi * true_f * i)
        out.append(f'<circle cx="{bx(i):.1f}" cy="{by(v):.1f}" r="4" fill="{ORANGE}" stroke="{INK}" stroke-width="0.7"/>\n')
        out.append(f'<text x="{bx(i):.1f}" y="{by0+bh+15}" text-anchor="middle" class="tick">{i}</text>\n')
    out.append(f'<text x="{bx0+bw/2}" y="{by0+bh+32}" text-anchor="middle" class="label">sample index (1 sample per pixel)</text>\n')
    out.append(f'<text x="684" y="{by0+bh/2}" transform="rotate(-90 684 {by0+bh/2})" text-anchor="middle" class="label">amplitude</text>\n')
    out.append(f'<line x1="{bx0}" y1="{by0-16}" x2="{bx0+22}" y2="{by0-16}" stroke="{MUTED}" stroke-width="1.6"/>\n')
    out.append(f'<text x="{bx0+28}" y="{by0-12}" class="small">true cos(2π·0.8·i)</text>\n')
    out.append(f'<line x1="{bx0}" y1="{by0-2}" x2="{bx0+22}" y2="{by0-2}" stroke="{BLUE}" stroke-width="2" stroke-dasharray="6,4"/>\n')
    out.append(f'<text x="{bx0+28}" y="{by0+2}" class="small">apparent cos(2π·0.2·i)</text>\n')
    out.append(
        '<text x="684" y="382" class="small">Display example: 24 cpd at the centre has 1.818 px/cycle</text>\n'
        '<text x="684" y="396" class="small">and is rejected; off-axis at x≈1000 px it has 2.109 px/cycle</text>\n'
        '<text x="684" y="410" class="small">and passes the strict axial check. Panel B is not a frame output.</text>\n'
    )
    out.append(
        '<text x="24" y="460" class="small">'
        'Panel A data: examples/sampling_limits (check validation/sampling_limits.py). '
        'Panel B is an analytic sampling-theorem illustration, not a rendered stimulus.</text>\n'
    )
    out.append("</svg>\n")
    write_svg("".join(out))


if __name__ == "__main__":
    main()
