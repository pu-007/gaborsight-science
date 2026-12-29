"""Render docs/images/staircase-config-matrix.svg from staircase_robustness.

Reuses the existing deterministic 32 ensembles x 200 seeds output; computes no
new measurements.
"""

import math

from figure_style import (
    BLUE,
    GRID,
    INK,
    MUTED,
    ORANGE,
    PANEL,
    PINK,
    TEAL,
    fields,
    panel,
    read_lines,
    svg_open,
    write_svg,
)

WIDTH, HEIGHT = 1120, 560
CONFIG_STYLE = {
    "lab-short-linear": (BLUE, "o", "short linear (12 trials, 2 rev)"),
    "lab-short-geometric": (ORANGE, "s", "short geometric (12 trials, 2 rev)"),
    "research-linear-30": (TEAL, "^", "research linear 30"),
    "research-linear-60": (PINK, "D", "research linear 60"),
}
CURVE_LABELS = {
    "baseline": "baseline T=0.40 β=2 γ=.50 δ=.02",
    "threshold-low": "low T=0.25",
    "threshold-high": "high T=0.65",
    "threshold-extreme": "extreme T=0.95 (outside bounds)",
    "guess-4afc": "4AFC guess=0.25",
    "lapse-high": "high lapse δ=0.10",
    "slope-shallow": "shallow β=1.2",
    "slope-steep": "steep β=4.0",
}


def marker(shape, x, y, color):
    if shape == "o":
        return f'<circle cx="{x:.1f}" cy="{y:.1f}" r="4.2" fill="{color}"/>\n'
    if shape == "s":
        return f'<rect x="{x-4:.1f}" y="{y-4:.1f}" width="8" height="8" fill="{color}"/>\n'
    if shape == "^":
        return f'<path d="M {x:.1f} {y-5:.1f} L {x-5:.1f} {y+4:.1f} L {x+5:.1f} {y+4:.1f} z" fill="{color}"/>\n'
    return f'<path d="M {x:.1f} {y-5:.1f} L {x+5:.1f} {y:.1f} L {x:.1f} {y+5:.1f} L {x-5:.1f} {y:.1f} z" fill="{color}"/>\n'


def main():
    lines = read_lines()
    ensembles = []
    curves_order = []
    configs_order = []
    for line in lines:
        if line.startswith("ensemble "):
            _, data = fields(line)
            ensembles.append(data)
            if data["curve"] not in curves_order:
                curves_order.append(data["curve"])
            if data["config"] not in configs_order:
                configs_order.append(data["config"])
    if not ensembles:
        raise SystemExit("no ensemble rows")
    by_pair = {(row["curve"], row["config"]): row for row in ensembles}
    out = [svg_open(
        WIDTH, HEIGHT,
        "Staircase RMSE and completion across observer curves and configs",
        "Reuses the deterministic 32 ensembles x 200 seeds from "
        "examples/staircase_robustness. Each row is one simulated Weibull "
        "observer curve; panel A plots RMSE against the 79.37% target and "
        "panel B plots the fraction of seeds yielding a threshold estimate.",
    )]
    out.append('<text x="24" y="30" class="title">Staircase reliability depends on both the config and the observer curve</text>\n')
    out.append(
        '<text x="24" y="49" class="subtitle">'
        'Reused deterministic data: 8 Weibull observer curves × 4 configs × 200 seeds '
        'from examples/staircase_robustness · no new measurements</text>\n'
    )
    n = len(curves_order)
    plot_top = 104
    row_h = 45
    row_y = {curve: plot_top + 22 + i * row_h for i, curve in enumerate(curves_order)}
    # Panel A RMSE
    out.append(panel(24, 66, 1040, 440))
    ax0, aw = 238, 360
    def ax(v):
        return ax0 + aw * min(v, 0.45) / 0.45
    out.append('<text x="238" y="92" class="section">A · RMSE vs 79.37% target</text>\n')
    out.append(f'<line x1="{ax0}" y1="{plot_top+4}" x2="{ax0}" y2="{plot_top+4+n*row_h}" stroke="{INK}"/>\n')
    for tick in [0.0, 0.1, 0.2, 0.3, 0.4]:
        x = ax(tick)
        out.append(f'<line x1="{x:.1f}" y1="{plot_top+4}" x2="{x:.1f}" y2="{plot_top+4+n*row_h}" stroke="{GRID}"/>\n')
        out.append(f'<text x="{x:.1f}" y="{plot_top+n*row_h+18}" text-anchor="middle" class="tick">{tick:.1f}</text>\n')
    # Panel B estimate rate
    bx0, bw = 700, 320
    def bx(v):
        return bx0 + bw * v / 100.0
    out.append('<text x="700" y="92" class="section">B · Estimate rate (%)</text>\n')
    out.append(f'<line x1="{bx0}" y1="{plot_top+4}" x2="{bx0}" y2="{plot_top+4+n*row_h}" stroke="{INK}"/>\n')
    for tick in [0, 25, 50, 75, 100]:
        x = bx(tick)
        out.append(f'<line x1="{x:.1f}" y1="{plot_top+4}" x2="{x:.1f}" y2="{plot_top+4+n*row_h}" stroke="{GRID}"/>\n')
        out.append(f'<text x="{x:.1f}" y="{plot_top+n*row_h+18}" text-anchor="middle" class="tick">{tick}%</text>\n')
    # rows
    for curve in curves_order:
        y = row_y[curve]
        out.append(f'<line x1="34" y1="{y:.1f}" x2="1048" y2="{y:.1f}" stroke="{GRID}"/>\n')
        label = CURVE_LABELS.get(curve, curve)
        out.append(f'<text x="228" y="{y+3:.1f}" text-anchor="end" class="small">{label}</text>\n')
    for config in configs_order:
        color, shape, _title = CONFIG_STYLE.get(config, (INK, "o", config))
        for curve in curves_order:
            row = by_pair.get((curve, config))
            if not row:
                continue
            y = row_y[curve]
            rmse = float(row["rmse"])
            rate = float(row["estimated_rate"]) * 100.0
            out.append(marker(shape, ax(rmse), y, color))
            out.append(marker(shape, bx(rate), y, color))
            out.append(f'<rect x="{ax(rmse)-6:.1f}" y="{y-8:.1f}" width="12" height="16" fill="none"/>\n')
    # legend
    for i, config in enumerate(configs_order):
        color, shape, title = CONFIG_STYLE.get(config, (INK, "o", config))
        x = 40 + (i % 2) * 250
        y = 492 + (i // 2) * 18
        out.append(marker(shape, x, y, color))
        out.append(f'<text x="{x+10}" y="{y+3}" class="small">{title}</text>\n')
    out.append(
        '<text x="620" y="510" class="small">'
        'RMSE points are clipped at 0.45; T=0.95 is outside the 0.1–0.9 bounds.</text>\n'
    )
    out.append(
        '<text x="24" y="548" class="small">'
        'All values come from examples/staircase_robustness and are independently replayed by '
        'validation/staircase_robustness.py. Synthetic observers only; not human reliability evidence.</text>\n'
    )
    out.append("</svg>\n")
    write_svg("".join(out))


if __name__ == "__main__":
    main()
