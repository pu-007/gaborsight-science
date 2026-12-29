"""Render docs/images/weibull-curves.svg from examples/weibull_curves output."""

from figure_style import (
    BG,
    BLUE,
    GRID,
    INK,
    MUTED,
    ORANGE,
    PANEL,
    PINK,
    SKY,
    TEAL,
    YELLOW,
    fields,
    panel,
    read_lines,
    svg_open,
    write_svg,
)

WIDTH, HEIGHT = 1080, 480
STYLE = {
    "baseline": (BLUE, "", "o", "baseline (T=0.4, β=2)"),
    "shallow": (ORANGE, "7,4", "s", "shallow (β=1.2)"),
    "steep": (TEAL, "2,3", "^", "steep (β=4)"),
    "guess4afc": (YELLOW, "9,3,2,3", "D", "guess 0.25 (4AFC)"),
    "lapsehigh": (PINK, "1,4", "v", "lapse 0.10"),
}


def main():
    lines = read_lines()
    curves = {}
    accuracy = {}
    probabilities = {}
    for line in lines:
        if line.startswith("curve_probability "):
            _, data = fields(line)
            probabilities.setdefault(data["label"], []).append(
                (float(data["level"]), float(data["probability"]))
            )
        elif line.startswith("accuracy ") and "InvalidAccuracy" not in line:
            _, data = fields(line)
            key = (data["label"], data["accuracy"])
            accuracy[key] = data.get("level", "InvalidAccuracy")
    if not probabilities:
        raise SystemExit("no curve_probability rows")
    out = [svg_open(
        WIDTH,
        HEIGHT,
        "Weibull psychometric functions and target-accuracy levels",
        "Five synthetic Weibull curves with threshold T=0.4 and different "
        "slopes, guess rates and lapse rates. Panel A plots probability vs "
        "stimulus level and shows that T is not the 75% threshold. Panel B "
        "shows the level required for 75% accuracy for each curve.",
    )]
    out.append(
        '<text x="24" y="30" class="title">Weibull model: threshold T, slope, '
        'guess and lapse change the curve</text>\n'
    )
    out.append(
        '<text x="24" y="49" class="subtitle">'
        'Synthetic observer curves from examples/weibull_curves · '
        'p(x) = γ + (1 − γ − δ)(1 − exp(−(x/T)^β))</text>\n'
    )
    # Panel A
    out.append(panel(24, 66, 610, 372))
    out.append(
        '<text x="42" y="92" class="section">A · Probability of a correct response</text>\n'
    )
    x0, y0, pw, ph = 84, 112, 520, 270
    def sx(level):
        return x0 + pw * level
    def sy(p):
        return y0 + ph * (1.0 - p)
    out.append(f'<line x1="{x0}" y1="{y0+ph}" x2="{x0+pw}" y2="{y0+ph}" stroke="{INK}"/>\n')
    out.append(f'<line x1="{x0}" y1="{y0}" x2="{x0}" y2="{y0+ph}" stroke="{INK}"/>\n')
    for tick in [0.0, 0.2, 0.4, 0.6, 0.8, 1.0]:
        x = sx(tick)
        out.append(f'<line x1="{x:.1f}" y1="{y0}" x2="{x:.1f}" y2="{y0+ph}" stroke="{GRID}"/>\n')
        out.append(f'<text x="{x:.1f}" y="{y0+ph+16}" text-anchor="middle" class="tick">{tick:.1f}</text>\n')
    for tick in [0.0, 0.25, 0.5, 0.75, 1.0]:
        y = sy(tick)
        out.append(f'<line x1="{x0}" y1="{y:.1f}" x2="{x0+pw}" y2="{y:.1f}" stroke="{GRID}"/>\n')
        out.append(f'<text x="{x0-8}" y="{y+3:.1f}" text-anchor="end" class="tick">{tick:.2f}</text>\n')
    out.append(f'<text x="{x0+pw/2}" y="{y0+ph+36}" text-anchor="middle" class="label">nominal contrast level x (same unit as T)</text>\n')
    out.append(f'<text x="{x0-48}" y="{y0+ph/2}" transform="rotate(-90 {x0-48} {y0+ph/2})" text-anchor="middle" class="label">P(correct)</text>\n')
    # 75% guide
    y75 = sy(0.75)
    out.append(f'<line x1="{x0}" y1="{y75:.1f}" x2="{x0+pw}" y2="{y75:.1f}" stroke="{MUTED}" stroke-dasharray="5,4"/>\n')
    out.append(f'<text x="{x0+8}" y="{y75-5:.1f}" class="small">75% accuracy</text>\n')
    # T = 0.4 guide
    xT = sx(0.4)
    out.append(f'<line x1="{xT:.1f}" y1="{y0}" x2="{xT:.1f}" y2="{y0+ph}" stroke="{MUTED}" stroke-dasharray="2,4"/>\n')
    out.append(f'<text x="{xT+4:.1f}" y="{y0+12}" class="small">T = 0.4</text>\n')
    for label, points in probabilities.items():
        color, dash, _, _ = STYLE.get(label, (INK, "", "o", label))
        coords = " ".join(f"{sx(x):.1f},{sy(p):.1f}" for x, p in points)
        dash_attr = f' stroke-dasharray="{dash}"' if dash else ""
        out.append(
            f'<polyline fill="none" stroke="{color}" stroke-width="2.2"{dash_attr} points="{coords}"/>\n'
        )
    # legend
    lx, ly = 420, 128
    out.append(
        f'<rect x="{lx-8}" y="{ly-12}" width="196" height="106" rx="5" '
        f'fill="{BG}" opacity="0.88" stroke="{GRID}"/>\n'
    )
    for i, (label, (color, dash, _, title)) in enumerate(STYLE.items()):
        yy = ly + i * 20
        dash_attr = f' stroke-dasharray="{dash}"' if dash else ""
        out.append(f'<line x1="{lx}" y1="{yy}" x2="{lx+26}" y2="{yy}" stroke="{color}" stroke-width="2.4"{dash_attr}/>\n')
        out.append(f'<text x="{lx+34}" y="{yy+4}" class="small">{title}</text>\n')
    # Panel B: 75% level
    out.append(panel(650, 66, 406, 372))
    out.append('<text x="668" y="92" class="section">B · Level at 75% accuracy differs from T</text>\n')
    bx0, by0 = 800, 128
    max_level = 0.5
    # T guide at 0.4 on Panel B (drawn behind the bars)
    tx = bx0 + 200 * 0.4 / max_level
    out.append(f'<line x1="{tx:.1f}" y1="{by0-10}" x2="{tx:.1f}" y2="{by0+5*54-8}" stroke="{INK}" stroke-dasharray="4,3"/>\n')
    for i, (label, (color, dash, _, title)) in enumerate(STYLE.items()):
        yy = by0 + i * 54
        out.append(f'<text x="666" y="{yy+19}" class="small">{title}</text>\n')
        value = accuracy.get((label, "0.75"), "InvalidAccuracy")
        if value == "InvalidAccuracy":
            out.append(f'<text x="{bx0}" y="{yy+19}" class="small" fill="{ORANGE}">unreachable</text>\n')
            continue
        level = float(value)
        w = 200 * level / max_level
        out.append(f'<rect x="{bx0}" y="{yy+4}" width="{w:.1f}" height="22" fill="{color}" opacity="0.82"/>\n')
        out.append(f'<text x="{bx0+w+6:.1f}" y="{yy+19}" class="mono">{level:.3f}</text>\n')
    out.append(f'<text x="{tx+5:.1f}" y="{by0+5*54+6}" class="small">T = 0.4</text>\n')
    out.append(
        '<text x="24" y="462" class="small">'
        'All curves share T = 0.4. The 75% crossing also depends on β, γ and δ; '
        'use level_for_accuracy instead of substituting T. Source: examples/weibull_curves.</text>\n'
    )
    out.append("</svg>\n")
    write_svg("".join(out))


if __name__ == "__main__":
    main()
