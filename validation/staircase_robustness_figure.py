"""Render an SVG summary of examples/staircase_robustness output.

Reads the deterministic text output from stdin (or a file argument) and writes
an SVG to stdout or the optional second argument. No plotting library is
required; every value comes from the simulated-observer run.
"""
import math
import sys

WIDTH = 980
HEIGHT = 460
COLORS = {
    'lab-short-linear': '#0072b2',
    'lab-short-geometric': '#d55e00',
    'research-linear-30': '#009e73',
    'research-linear-60': '#cc79a7',
}


def read_lines():
    if len(sys.argv) >= 2:
        with open(sys.argv[1], encoding='utf-8') as handle:
            return handle.read().splitlines()
    return sys.stdin.read().splitlines()


def fields(line):
    kind, *tokens = line.split()
    return kind, dict(token.split('=', 1) for token in tokens)


def trial_x(trial, bx0, bw, max_trial):
    if max_trial <= 1:
        return bx0
    if trial < 1 or trial > max_trial:
        raise ValueError(f'trial {trial} outside 1..{max_trial}')
    return bx0 + bw * (trial - 1) / (max_trial - 1)


def trial_ticks(max_trial):
    if max_trial < 1:
        raise ValueError('max_trial must be positive')
    stride = max(1, max_trial // 6)
    ticks = {1, max_trial}
    ticks.update(range(stride, max_trial + 1, stride))
    return sorted(ticks)


def main():
    lines = read_lines()
    ensembles = []
    trajectories = {}
    labels = []
    for line in lines:
        if line.startswith('ensemble ') or line.startswith('trajectory '):
            kind, data = fields(line)
            if kind == 'ensemble':
                ensembles.append(data)
                if data['config'] not in labels:
                    labels.append(data['config'])
            else:
                if data['curve'] == 'baseline':
                    trajectories.setdefault(data['config'], []).append(data)
    baseline = [row for row in ensembles if row['curve'] == 'baseline']
    by_config = {row['config']: row for row in baseline}
    ordered = [label for label in labels if label in by_config]

    out = []
    out.append(
        f'<svg xmlns="http://www.w3.org/2000/svg" width="{WIDTH}" '
        f'height="{HEIGHT}" viewBox="0 0 {WIDTH} {HEIGHT}" '
        'font-family="system-ui, sans-serif">')
    out.append('<rect width="100%" height="100%" fill="#ffffff"/>')
    out.append(
        '<text x="24" y="28" font-size="18" font-weight="700" '
        'fill="#111827">Staircase robustness: baseline Weibull observer '
        '(200 deterministic seeds)</text>')
    out.append(
        '<text x="24" y="48" font-size="12" fill="#4b5563">'
        'target = 0.389 at 79.37% correct; bars show estimate rate (%), '
        'labels show RMSE / mean valid trials</text>')

    # Panel A: estimate rate and RMSE for the baseline curve.
    x0, y0, plot_w, plot_h = 70, 96, 400, 256
    out.append(
        f'<line x1="{x0}" y1="{y0 + plot_h}" x2="{x0 + plot_w}" '
        f'y2="{y0 + plot_h}" stroke="#374151"/>')
    out.append(
        f'<line x1="{x0}" y1="{y0}" x2="{x0}" y2="{y0 + plot_h}" '
        'stroke="#374151"/>')
    for tick in range(0, 101, 20):
        y = y0 + plot_h * (1 - tick / 100.0)
        out.append(
            f'<line x1="{x0 - 4}" y1="{y:.1f}" x2="{x0 + plot_w}" '
            f'y2="{y:.1f}" stroke="#e5e7eb"/>')
        out.append(
            f'<text x="{x0 - 8}" y="{y + 4:.1f}" text-anchor="end" '
            f'font-size="10" fill="#374151">{tick}%</text>')
    bar_w = plot_w / max(1, len(ordered)) * 0.62
    step = plot_w / max(1, len(ordered))
    for index, label in enumerate(ordered):
        row = by_config[label]
        rate = float(row['estimated_rate']) * 100.0
        x = x0 + index * step + (step - bar_w) / 2
        h = plot_h * rate / 100.0
        y = y0 + plot_h - h
        color = COLORS.get(label, '#6b7280')
        out.append(
            f'<rect x="{x:.1f}" y="{y:.1f}" width="{bar_w:.1f}" '
            f'height="{h:.1f}" fill="{color}" opacity="0.85"/>')
        out.append(
            f'<text x="{x + bar_w / 2:.1f}" y="{y - 6:.1f}" '
            f'text-anchor="middle" font-size="11" fill="#111827">'
            f"{rate:.0f}% ({row['estimated']}/{row['seeds']})</text>")
        out.append(
            f'<text x="{x + bar_w / 2:.1f}" y="{y0 + plot_h + 16:.1f}" '
            f'text-anchor="middle" font-size="9" fill="#374151">'
            f'{label}</text>')
        out.append(
            f'<text x="{x + bar_w / 2:.1f}" y="{y0 + plot_h + 29:.1f}" '
            f'text-anchor="middle" font-size="9" fill="#374151">'
            f"trials {float(row['mean_valid_trials']):.1f}</text>")
        out.append(
            f'<text x="{x + bar_w / 2:.1f}" y="{y0 + plot_h + 42:.1f}" '
            f'text-anchor="middle" font-size="9" fill="#374151">'
            f"RMSE {float(row['rmse']):.3f}</text>")
    out.append(
        f'<text x="24" y="{y0 - 20}" font-size="13" font-weight="700" '
        'fill="#111827">A · Estimated rate and error</text>')

    # Panel B: convergence trajectory on the baseline curve.
    bx0, by0, bw, bh = 560, 96, 380, 256
    max_trial = max(
        int(row['trial'])
        for rows in trajectories.values() for row in rows
    ) if trajectories else 1
    max_error = max(
        float(row['mean_abs_log10_error'])
        for rows in trajectories.values() for row in rows
    ) if trajectories else 1.0
    max_error = max(0.05, math.ceil(max_error * 20) / 20)
    out.append(
        f'<line x1="{bx0}" y1="{by0 + bh}" x2="{bx0 + bw}" '
        f'y2="{by0 + bh}" stroke="#374151"/>')
    out.append(
        f'<line x1="{bx0}" y1="{by0}" x2="{bx0}" y2="{by0 + bh}" '
        'stroke="#374151"/>')
    for tick in range(0, 6):
        value = max_error * tick / 5
        y = by0 + bh * (1 - value / max_error)
        out.append(
            f'<line x1="{bx0 - 4}" y1="{y:.1f}" x2="{bx0 + bw}" '
            f'y2="{y:.1f}" stroke="#e5e7eb"/>')
        out.append(
            f'<text x="{bx0 - 8}" y="{y + 4:.1f}" text-anchor="end" '
            f'font-size="10" fill="#374151">{value:.2f}</text>')
    for label, rows in trajectories.items():
        color = COLORS.get(label, '#6b7280')
        points = []
        for row in rows:
            trial = int(row['trial'])
            error = float(row['mean_abs_log10_error'])
            x = trial_x(trial, bx0, bw, max_trial)
            y = by0 + bh * (1 - error / max_error)
            points.append(f'{x:.1f},{y:.1f}')
        if len(points) > 1:
            out.append(
                f'<polyline fill="none" stroke="{color}" stroke-width="2" '
                f'points="{" ".join(points)}"/>')
        else:
            x, y = points[0].split(',')
            out.append(f'<circle cx="{x}" cy="{y}" r="3" fill="{color}"/>')
    for tick in trial_ticks(max_trial):
        x = trial_x(tick, bx0, bw, max_trial)
        out.append(
            f'<text x="{x:.1f}" y="{by0 + bh + 16:.1f}" '
            f'text-anchor="middle" font-size="10" fill="#374151">{tick}</text>')
    out.append(
        f'<text x="{bx0 + bw / 2:.1f}" y="{by0 + bh + 32:.1f}" '
        'text-anchor="middle" font-size="10" fill="#374151">'
        'valid trial (remaining sessions)</text>')
    out.append(
        f'<text x="{bx0 - 38}" y="{by0 + bh / 2:.1f}" text-anchor="middle" '
        f'transform="rotate(-90 {bx0 - 38} {by0 + bh / 2:.1f})" font-size="10" '
        'fill="#374151">mean |log10(level / target)|</text>')
    out.append(
        f'<text x="{bx0}" y="{by0 - 20}" font-size="13" font-weight="700" '
        'fill="#111827">B · Baseline convergence trajectory</text>')
    for index, label in enumerate(ordered):
        color = COLORS.get(label, '#6b7280')
        x_cursor = 24 + (index % 2) * 260
        legend_y = 424 + (index // 2) * 16
        out.append(
            f'<rect x="{x_cursor}" y="{legend_y - 9}" width="12" '
            f'height="12" fill="{color}"/>')
        out.append(
            f'<text x="{x_cursor + 17}" y="{legend_y + 1}" font-size="10" '
            f'fill="#374151">{label}</text>')
    out.append('</svg>')
    svg = '\n'.join(out) + '\n'
    if len(sys.argv) >= 3:
        with open(sys.argv[2], 'w', encoding='utf-8', newline='\n') as handle:
            handle.write(svg)
    else:
        sys.stdout.buffer.write(svg.encode('utf-8'))


if __name__ == '__main__':
    main()
