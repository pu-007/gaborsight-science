"""Render docs/images/likelihood-diagnostics.svg from likelihood output."""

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

WIDTH, HEIGHT = 1180, 440
CHI2_95 = 3.841458820694124


def weibull(x, threshold, slope, guess, lapse):
    return guess + (1.0 - guess - lapse) * (
        1.0 - math.exp(-((x / threshold) ** slope))
    )


def main():
    lines = read_lines()
    level_table = []
    profile = []
    bootstrap = []
    fit = {}
    profile95 = {}
    gof = {}
    for line in lines:
        if line.startswith("level_table "):
            _, data = fields(line)
            level_table.append(data)
        elif line.startswith("profile parameter=threshold "):
            _, data = fields(line)
            profile.append((float(data["value"]), float(data["deviance"])))
        elif line.startswith("bootstrap_sample "):
            _, data = fields(line)
            bootstrap.append(float(data["threshold"]))
        elif line.startswith("fit "):
            _, fit = fields(line)
        elif line.startswith("profile95 parameter=threshold "):
            _, profile95 = fields(line)
        elif line.startswith("gof "):
            _, gof = fields(line)
    if not level_table or not profile or not fit:
        raise SystemExit("missing diagnostic rows")
    threshold = float(fit["threshold"])
    slope = float(fit["slope"])
    guess = float(fit["guess_rate"])
    lapse = float(fit["lapse_rate"])
    out = [svg_open(
        WIDTH, HEIGHT,
        "Fit diagnostics: fitted curve, profile likelihood and bootstrap",
        "Synthetic Weibull dataset from examples/likelihood_diagnostics. "
        "Panel A shows binned proportions and the fitted curve. Panel B shows "
        "the profile deviance for threshold with the 95% chi-square cut and "
        "MLE. Panel C shows the parametric bootstrap distribution of fitted "
        "thresholds against the true and fitted values.",
    )]
    out.append('<text x="24" y="30" class="title">Likelihood diagnostics: curve fit, profile interval and bootstrap spread</text>\n')
    out.append(
        '<text x="24" y="49" class="subtitle">'
        f'Synthetic data: 8 levels × 20 trials, seed 4242 · fitted T={threshold:.3f}, '
        f'β={slope:.3f}, logL={float(fit["log_likelihood"]):.3f} · '
        f'GoF deviance={float(gof["deviance"]):.3f} (df={gof["df"]})</text>\n'
    )
    # Panel A
    out.append(panel(20, 66, 360, 338))
    out.append('<text x="36" y="92" class="section">A · Fitted curve</text>\n')
    x0, y0, pw, ph = 70, 112, 286, 230
    def sx(x):
        return x0 + pw * x
    def sy(p):
        return y0 + ph * (1.0 - p)
    out.append(f'<line x1="{x0}" y1="{y0+ph}" x2="{x0+pw}" y2="{y0+ph}" stroke="{INK}"/>\n')
    out.append(f'<line x1="{x0}" y1="{y0}" x2="{x0}" y2="{y0+ph}" stroke="{INK}"/>\n')
    for tick in [0.0, 0.5, 1.0]:
        out.append(f'<line x1="{sx(tick):.1f}" y1="{y0}" x2="{sx(tick):.1f}" y2="{y0+ph}" stroke="{GRID}"/>\n')
        out.append(f'<text x="{sx(tick):.1f}" y="{y0+ph+15}" text-anchor="middle" class="tick">{tick:.1f}</text>\n')
    for tick in [0.5, 0.75, 1.0]:
        out.append(f'<line x1="{x0}" y1="{sy(tick):.1f}" x2="{x0+pw}" y2="{sy(tick):.1f}" stroke="{GRID}"/>\n')
        out.append(f'<text x="{x0-6}" y="{sy(tick)+3:.1f}" text-anchor="end" class="tick">{tick:.2f}</text>\n')
    pts = " ".join(
        f"{sx(i/100):.1f},{sy(weibull(i/100, threshold, slope, guess, lapse)):.1f}"
        for i in range(101)
    )
    out.append(f'<polyline fill="none" stroke="{BLUE}" stroke-width="2.3" points="{pts}"/>\n')
    for row in level_table:
        level = float(row["level"])
        p = float(row["proportion"])
        n = int(row["trials"])
        se = math.sqrt(max(p * (1 - p), 1e-9) / n)
        out.append(f'<line x1="{sx(level):.1f}" y1="{sy(max(0,p-se)):.1f}" x2="{sx(level):.1f}" y2="{sy(min(1,p+se)):.1f}" stroke="{TEAL}"/>\n')
        out.append(f'<circle cx="{sx(level):.1f}" cy="{sy(p):.1f}" r="3.5" fill="{ORANGE}" stroke="{INK}" stroke-width="0.6"/>\n')
    out.append(f'<text x="{x0+pw/2}" y="{y0+ph+32}" text-anchor="middle" class="label">contrast level</text>\n')
    out.append(f'<text x="30" y="{y0+ph/2}" transform="rotate(-90 30 {y0+ph/2})" text-anchor="middle" class="label">P(correct)</text>\n')
    # Panel B profile
    out.append(panel(392, 66, 420, 338))
    out.append('<text x="408" y="92" class="section">B · Profile likelihood for threshold</text>\n')
    bx0, by0, bw, bh = 458, 112, 336, 230
    max_dev = max(max(d for _, d in profile), CHI2_95 * 1.4)
    max_dev = math.ceil(max_dev * 2.0) / 2.0
    def bx(x):
        return bx0 + bw * (x - 0.15) / 0.5
    def by(d):
        return by0 + bh * min(d / max_dev, 1.0)
    out.append(f'<line x1="{bx0}" y1="{by0+bh}" x2="{bx0+bw}" y2="{by0+bh}" stroke="{INK}"/>\n')
    out.append(f'<line x1="{bx0}" y1="{by0}" x2="{bx0}" y2="{by0+bh}" stroke="{INK}"/>\n')
    for tick in [0.15, 0.25, 0.35, 0.45, 0.55, 0.65]:
        out.append(f'<line x1="{bx(tick):.1f}" y1="{by0}" x2="{bx(tick):.1f}" y2="{by0+bh}" stroke="{GRID}"/>\n')
        out.append(f'<text x="{bx(tick):.1f}" y="{by0+bh+15}" text-anchor="middle" class="tick">{tick:.2f}</text>\n')
    for tick in [0.0, 1.0, 2.0, 3.0, 4.0, 5.0]:
        if tick > max_dev + 0.2:
            continue
        out.append(f'<line x1="{bx0}" y1="{by(tick):.1f}" x2="{bx0+bw}" y2="{by(tick):.1f}" stroke="{GRID}"/>\n')
        out.append(f'<text x="{bx0-6}" y="{by(tick)+3:.1f}" text-anchor="end" class="tick">{tick:.1f}</text>\n')
    # 95% cutoff line
    out.append(f'<line x1="{bx0}" y1="{by(CHI2_95):.1f}" x2="{bx0+bw}" y2="{by(CHI2_95):.1f}" stroke="{ORANGE}" stroke-dasharray="5,3"/>\n')
    out.append(f'<text x="{bx0+bw-4}" y="{by(CHI2_95)-5:.1f}" text-anchor="end" class="small" fill="{ORANGE}">χ²₁,0.95 = 3.841</text>\n')
    # shade interval
    low = float(profile95["low"])
    high = float(profile95["high"])
    out.append(f'<rect x="{bx(low):.1f}" y="{by0}" width="{bx(high)-bx(low):.1f}" height="{bh}" fill="{BLUE}" opacity="0.09"/>\n')
    coords = " ".join(f"{bx(x):.1f},{by(d):.1f}" for x, d in profile)
    out.append(f'<polyline fill="none" stroke="{BLUE}" stroke-width="2.2" points="{coords}"/>\n')
    # MLE and true threshold
    out.append(f'<line x1="{bx(threshold):.1f}" y1="{by0}" x2="{bx(threshold):.1f}" y2="{by0+bh}" stroke="{BLUE}" stroke-dasharray="3,3"/>\n')
    out.append(f'<text x="{bx(threshold)+4:.1f}" y="{by0+14}" class="small" fill="{BLUE}">MLE {threshold:.3f}</text>\n')
    out.append(f'<line x1="{bx(0.4):.1f}" y1="{by0}" x2="{bx(0.4):.1f}" y2="{by0+bh}" stroke="{TEAL}" stroke-dasharray="2,4"/>\n')
    out.append(f'<text x="{bx(0.4)+4:.1f}" y="{by0+bh-8}" class="small" fill="{TEAL}">true 0.4</text>\n')
    out.append(f'<text x="{bx0+bw/2}" y="{by0+bh+32}" text-anchor="middle" class="label">threshold T</text>\n')
    out.append(f'<text x="412" y="{by0+bh/2}" transform="rotate(-90 412 {by0+bh/2})" text-anchor="middle" class="label">deviance 2ΔlogL</text>\n')
    out.append(
        f'<text x="{bx0}" y="{by0+bh+45}" class="small">'
        f'grid 95% cutoff: [{low:.3f}, {high:.3f}]</text>\n'
    )
    # Panel C bootstrap
    out.append(panel(824, 66, 336, 338))
    out.append('<text x="840" y="92" class="section">C · Parametric bootstrap threshold</text>\n')
    cx0, cy0, cw, ch = 862, 138, 274, 190
    lo = min(min(bootstrap), 0.15) if bootstrap else 0.15
    hi = max(max(bootstrap), 0.5) if bootstrap else 0.5
    lo = math.floor(lo * 20) / 20
    hi = math.ceil(hi * 20) / 20
    def cx(x):
        return cx0 + cw * (x - lo) / (hi - lo)
    out.append(f'<line x1="{cx0}" y1="{cy0+ch}" x2="{cx0+cw}" y2="{cy0+ch}" stroke="{INK}"/>\n')
    out.append(f'<line x1="{cx0}" y1="{cy0}" x2="{cx0}" y2="{cy0+ch}" stroke="{INK}"/>\n')
    for tick in [lo, (lo+hi)/2, hi]:
        out.append(f'<line x1="{cx(tick):.1f}" y1="{cy0}" x2="{cx(tick):.1f}" y2="{cy0+ch}" stroke="{GRID}"/>\n')
        out.append(f'<text x="{cx(tick):.1f}" y="{cy0+ch+15}" text-anchor="middle" class="tick">{tick:.2f}</text>\n')
    for i, value in enumerate(sorted(bootstrap)):
        yy = cy0 + ch - 10 - (i % 12) * 14
        out.append(f'<circle cx="{cx(value):.1f}" cy="{yy:.1f}" r="3.2" fill="{BLUE}" opacity="0.72"/>\n')
    mean_boot = sum(bootstrap) / len(bootstrap) if bootstrap else 0.0
    out.append(f'<line x1="{cx(0.4):.1f}" y1="{cy0}" x2="{cx(0.4):.1f}" y2="{cy0+ch}" stroke="{TEAL}" stroke-dasharray="3,3"/>\n')
    out.append(f'<text x="{cx(0.4)+4:.1f}" y="{cy0+12}" class="small" fill="{TEAL}">true 0.4</text>\n')
    out.append(f'<line x1="{cx(threshold):.1f}" y1="{cy0}" x2="{cx(threshold):.1f}" y2="{cy0+ch}" stroke="{BLUE}" stroke-dasharray="2,4"/>\n')
    out.append(f'<text x="{cx(threshold)+4:.1f}" y="{cy0+ch-8}" class="small" fill="{BLUE}">MLE {threshold:.3f}</text>\n')
    out.append(f'<text x="{cx0+cw/2}" y="{cy0+ch+32}" text-anchor="middle" class="label">bootstrap fitted threshold</text>\n')
    out.append(
        f'<text x="{cx0}" y="{cy0+ch+49}" class="small">'
        f'B={len(bootstrap)} · mean {mean_boot:.3f} · points are individual refits</text>\n'
    )
    out.append(
        '<text x="24" y="424" class="small">'
        'Diagnostics computed in the teaching example with public observer/fit APIs; the fit package returns a point estimate only. '
        'Source: examples/likelihood_diagnostics.</text>\n'
    )
    out.append("</svg>\n")
    write_svg("".join(out))


if __name__ == "__main__":
    main()
