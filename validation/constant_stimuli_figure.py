"""Render docs/images/constant-stimuli.svg from examples/constant_stimuli."""

import math

from figure_style import (
    BG,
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

WIDTH, HEIGHT = 1040, 520
Z95 = 1.959963984540054


def wilson(k, n):
    p = k / n
    denom = 1.0 + Z95 * Z95 / n
    center = (p + Z95 * Z95 / (2.0 * n)) / denom
    half = Z95 * math.sqrt(
        p * (1.0 - p) / n + Z95 * Z95 / (4.0 * n * n)
    ) / denom
    return max(0.0, center - half), min(1.0, center + half)


def weibull(x, threshold, slope, guess, lapse):
    return guess + (1.0 - guess - lapse) * (
        1.0 - math.exp(-((x / threshold) ** slope))
    )


def main():
    lines = read_lines()
    levels = []
    fit = {}
    for line in lines:
        if line.startswith("level "):
            _, data = fields(line)
            levels.append(data)
        elif line.startswith("fit "):
            _, fit = fields(line)
    if not levels or not fit:
        raise SystemExit("missing level/fit rows")
    threshold = float(fit["threshold"])
    slope = float(fit["slope"])
    guess = float(fit["guess_rate"])
    lapse = float(fit["lapse_rate"])
    out = [svg_open(
        WIDTH, HEIGHT,
        "Constant stimuli: observed proportions and fitted Weibull curve",
        "Eight fixed contrast levels, 20 synthetic trials per level from a "
        "Weibull observer (true T=0.4, slope=2, guess=0.5, lapse=0.02). "
        "Points show observed proportions with Wilson 95% intervals; curves "
        "show the fitted and true Weibull functions.",
    )]
    out.append('<text x="24" y="30" class="title">Method of constant stimuli: fixed levels, then a likelihood fit</text>\n')
    out.append(
        '<text x="24" y="49" class="subtitle">'
        'Synthetic data from examples/constant_stimuli (seed 2025, 8 levels × 20 trials, fixed order) · '
        'no adaptive stepping during collection</text>\n'
    )
    out.append(panel(24, 66, 992, 398))
    x0, y0, pw, ph = 96, 108, 850, 286
    def sx(x):
        return x0 + pw * x
    def sy(p):
        return y0 + ph * (1.0 - p)
    out.append(f'<line x1="{x0}" y1="{y0+ph}" x2="{x0+pw}" y2="{y0+ph}" stroke="{INK}"/>\n')
    out.append(f'<line x1="{x0}" y1="{y0}" x2="{x0}" y2="{y0+ph}" stroke="{INK}"/>\n')
    for tick in [0.0, 0.2, 0.4, 0.6, 0.8, 1.0]:
        out.append(f'<line x1="{sx(tick):.1f}" y1="{y0}" x2="{sx(tick):.1f}" y2="{y0+ph}" stroke="{GRID}"/>\n')
        out.append(f'<text x="{sx(tick):.1f}" y="{y0+ph+17}" text-anchor="middle" class="tick">{tick:.1f}</text>\n')
    for tick in [0.0, 0.25, 0.5, 0.75, 1.0]:
        out.append(f'<line x1="{x0}" y1="{sy(tick):.1f}" x2="{x0+pw}" y2="{sy(tick):.1f}" stroke="{GRID}"/>\n')
        out.append(f'<text x="{x0-8}" y="{sy(tick)+3:.1f}" text-anchor="end" class="tick">{tick:.2f}</text>\n')
    out.append(f'<text x="{x0+pw/2}" y="{y0+ph+36}" text-anchor="middle" class="label">nominal contrast level</text>\n')
    out.append(f'<text x="44" y="{y0+ph/2}" transform="rotate(-90 44 {y0+ph/2})" text-anchor="middle" class="label">P(correct)</text>\n')
    out.append(f'<rect x="{x0+552}" y="118" width="376" height="58" fill="{BG}" opacity="0.9"/>\n')
    # true and fitted curves
    for (fn, color, dash, width, title, ly) in [
        (lambda x: weibull(x, 0.4, 2.0, 0.5, 0.02), MUTED, "5,4", 1.8, "true curve (T=0.4, β=2)", 130),
        (lambda x: weibull(x, threshold, slope, guess, lapse), BLUE, "", 2.5, f"fitted (T={threshold:.3f}, β={slope:.2f})", 148),
    ]:
        pts = []
        for i in range(201):
            x = i / 200.0
            pts.append(f"{sx(x):.1f},{sy(fn(x)):.1f}")
        dash_attr = f' stroke-dasharray="{dash}"' if dash else ""
        out.append(f'<polyline fill="none" stroke="{color}" stroke-width="{width}"{dash_attr} points="{" ".join(pts)}"/>\n')
        out.append(f'<line x1="{x0+560}" y1="{ly}" x2="{x0+588}" y2="{ly}" stroke="{color}" stroke-width="2.2"{dash_attr}/>\n')
        out.append(f'<text x="{x0+596}" y="{ly+4}" class="small">{title}</text>\n')
    # observed points + Wilson intervals
    for row in levels:
        level = float(row["value"])
        trials = int(row["trials"])
        correct = int(row["correct"])
        p = correct / trials
        lo, hi = wilson(correct, trials)
        out.append(f'<line x1="{sx(level):.1f}" y1="{sy(lo):.1f}" x2="{sx(level):.1f}" y2="{sy(hi):.1f}" stroke="{TEAL}" stroke-width="1.6"/>\n')
        out.append(f'<line x1="{sx(level)-4:.1f}" y1="{sy(lo):.1f}" x2="{sx(level)+4:.1f}" y2="{sy(lo):.1f}" stroke="{TEAL}" stroke-width="1.6"/>\n')
        out.append(f'<line x1="{sx(level)-4:.1f}" y1="{sy(hi):.1f}" x2="{sx(level)+4:.1f}" y2="{sy(hi):.1f}" stroke="{TEAL}" stroke-width="1.6"/>\n')
        out.append(f'<circle cx="{sx(level):.1f}" cy="{sy(p):.1f}" r="4.5" fill="{ORANGE}" stroke="{INK}" stroke-width="0.8"/>\n')
    out.append(f'<circle cx="{x0+568}" cy="{y0+ph-20}" r="4.5" fill="{ORANGE}" stroke="{INK}" stroke-width="0.8"/>\n')
    out.append(f'<text x="{x0+596}" y="{y0+ph-16}" class="small">observed proportion ± Wilson 95% interval</text>\n')
    # threshold75 annotations
    y75 = sy(0.75)
    out.append(f'<line x1="{x0}" y1="{y75:.1f}" x2="{x0+pw}" y2="{y75:.1f}" stroke="{MUTED}" stroke-dasharray="2,4"/>\n')
    out.append(f'<text x="{x0+pw-4}" y="{y75-5:.1f}" text-anchor="end" class="small">75% accuracy</text>\n')
    out.append(
        f'<text x="24" y="490" class="small">'
        f'Fixed guess={guess:g}, lapse={lapse:g}. True 75% level = 0.3431, '
        f'fitted 75% level = {float(fit_guess_level(fit)):.4f}. '
        'Source: examples/constant_stimuli; independent check: validation/constant_stimuli.py.</text>\n'
    )
    out.append("</svg>\n")
    write_svg("".join(out))


def fit_guess_level(fit):
    # Recover the 75% level from the fitted parameters via the inverse curve.
    threshold = float(fit["threshold"])
    slope = float(fit["slope"])
    guess = float(fit["guess_rate"])
    lapse = float(fit["lapse_rate"])
    accuracy = 0.75
    fraction = (accuracy - guess) / (1.0 - guess - lapse)
    base = -math.log1p(-fraction)
    return threshold * (base ** (1.0 / slope))


if __name__ == "__main__":
    main()
