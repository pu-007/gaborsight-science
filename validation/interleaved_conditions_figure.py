"""Render docs/images/interleaved-design.svg from interleaved example output."""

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

WIDTH, HEIGHT = 1120, 520
COND_COLORS = {"A": BLUE, "B": ORANGE, "C": TEAL}
STEP_ORDER = ["Hold", "Decrease", "Increase"]


def lcg_marker(step, x, y, color):
    if step == "Hold":
        return f'<circle cx="{x:.1f}" cy="{y:.1f}" r="2.8" fill="{MUTED}" opacity="0.75"/>\n'
    if step == "Decrease":
        return f'<path d="M {x:.1f} {y+4:.1f} L {x-4:.1f} {y-4:.1f} L {x+4:.1f} {y-4:.1f} z" fill="{color}"/>\n'
    return f'<path d="M {x:.1f} {y-4:.1f} L {x-4:.1f} {y+4:.1f} L {x+4:.1f} {y+4:.1f} z" fill="{color}"/>\n'


def main():
    lines = read_lines()
    conditions = {}
    trials = []
    summaries = {}
    for line in lines:
        if line.startswith("condition "):
            _, data = fields(line)
            conditions[data["label"]] = data
        elif line.startswith("trial "):
            _, data = fields(line)
            trials.append(data)
        elif line.startswith("summary "):
            _, data = fields(line)
            summaries[data["condition"]] = data
    if not trials:
        raise SystemExit("no trial rows")
    labels = list(conditions.keys())
    max_trial = max(int(row["index"]) for row in trials)
    out = [svg_open(
        WIDTH, HEIGHT,
        "Interleaved conditions: schedule strip and separate staircases",
        "Synthetic three-condition interleaved run from "
        "examples/interleaved_conditions. Panel A marks every scheduled trial "
        "by condition and step type. Panel B traces each condition's independent "
        "staircase level over global trial index against its 79.37% target.",
    )]
    out.append('<text x="24" y="30" class="title">Interleaved conditions: one host schedule, independent state per condition</text>\n')
    out.append(
        '<text x="24" y="49" class="subtitle">'
        'Synthetic teaching run · round-robin A,B,C · separate staircase, observer and 2IFC state per condition · '
        f'{len(trials)} global trials</text>\n'
    )
    # Panel A schedule strip
    out.append(panel(24, 66, 1072, 178))
    out.append('<text x="40" y="92" class="section">A · Global schedule: which condition ran at each trial</text>\n')
    ax0, ay0, aw = 110, 118, 946
    def tx(index):
        return ax0 + aw * (index - 1) / max(1, max_trial - 1)
    row_y = {label: ay0 + 28 + i * 34 for i, label in enumerate(labels)}
    for label in labels:
        out.append(f'<text x="{ax0-16}" y="{row_y[label]+4}" text-anchor="end" class="label" font-weight="700">condition {label}</text>\n')
        out.append(f'<line x1="{ax0}" y1="{row_y[label]}" x2="{ax0+aw}" y2="{row_y[label]}" stroke="{GRID}"/>\n')
    for row in trials:
        x = tx(int(row["index"]))
        y = row_y[row["condition"]]
        color = COND_COLORS.get(row["condition"], INK)
        out.append(lcg_marker(row["step"], x, y, color))
    for tick in range(1, max_trial + 1, 5):
        x = tx(tick)
        out.append(f'<text x="{x:.1f}" y="{ay0+116}" text-anchor="middle" class="tick">{tick}</text>\n')
    out.append(f'<text x="{ax0+aw/2}" y="{ay0+134}" text-anchor="middle" class="label">global trial index (round-robin, stopped conditions skipped)</text>\n')
    out.append('<text x="720" y="90" class="small">● Hold   ▼ Decrease   ▲ Increase (step requested at that trial)</text>\n')
    # Panel B trajectories
    out.append(panel(24, 258, 1072, 232))
    out.append('<text x="40" y="284" class="section">B · Independent staircase levels vs global trial</text>\n')
    bx0, by0, bw, bh = 84, 302, 972, 140
    def bx(index):
        return bx0 + bw * (index - 1) / max(1, max_trial - 1)
    def by(level):
        return by0 + bh * (0.9 - level) / 0.8
    out.append(f'<line x1="{bx0}" y1="{by0+bh}" x2="{bx0+bw}" y2="{by0+bh}" stroke="{INK}"/>\n')
    out.append(f'<line x1="{bx0}" y1="{by0}" x2="{bx0}" y2="{by0+bh}" stroke="{INK}"/>\n')
    for level in [0.1, 0.3, 0.5, 0.7, 0.9]:
        out.append(f'<line x1="{bx0}" y1="{by(level):.1f}" x2="{bx0+bw}" y2="{by(level):.1f}" stroke="{GRID}"/>\n')
        out.append(f'<text x="{bx0-7}" y="{by(level)+3:.1f}" text-anchor="end" class="tick">{level:.1f}</text>\n')
    for tick in range(1, max_trial + 1, 5):
        x = bx(tick)
        out.append(f'<line x1="{x:.1f}" y1="{by0}" x2="{x:.1f}" y2="{by0+bh}" stroke="{GRID}"/>\n')
        out.append(f'<text x="{x:.1f}" y="{by0+bh+15}" text-anchor="middle" class="tick">{tick}</text>\n')
    out.append(f'<text x="{bx0+bw/2}" y="{by0+bh+31}" text-anchor="middle" class="label">global trial index</text>\n')
    out.append(f'<text x="38" y="{by0+bh/2}" transform="rotate(-90 38 {by0+bh/2})" text-anchor="middle" class="label">current contrast level</text>\n')
    # legends + step-like trajectories
    lx = 760
    for i, label in enumerate(labels):
        color = COND_COLORS.get(label, INK)
        events = [row for row in trials if row["condition"] == label]
        if not events:
            continue
        level = float(events[0]["level_before"])
        last_x = int(events[0]["index"])
        points = [(last_x, level)]
        for row in events:
            x = int(row["index"])
            points.append((x, level))
            level = float(row["level_after"])
            points.append((x, level))
            last_x = x
        points.append((max_trial, level))
        coords = " ".join(f"{bx(x):.1f},{by(v):.1f}" for x, v in points)
        out.append(f'<polyline fill="none" stroke="{color}" stroke-width="2.1" points="{coords}"/>\n')
        target = float(conditions[label]["target_79"])
        out.append(f'<line x1="{bx0}" y1="{by(target):.1f}" x2="{bx0+bw}" y2="{by(target):.1f}" stroke="{color}" stroke-dasharray="4,5" opacity="0.55"/>\n')
        summary = summaries.get(label, {})
        est_text = summary.get("threshold", "none")
        est = "none" if est_text == "none" else f"{float(est_text):.4f}"
        out.append(f'<text x="{lx}" y="{by0+18+i*38}" class="small" fill="{color}" font-weight="700">condition {label}: target {target:.3f}, estimate {est}</text>\n')
        out.append(f'<text x="{lx}" y="{by0+32+i*38}" class="small">curve T={float(conditions[label]["threshold"]):.2f} · stop {summary.get("stop","?")} · valid {summary.get("valid","?")}</text>\n')
    out.append(
        '<text x="24" y="507" class="small">'
        'Dashed lines: each condition\'s 79.37% target. Host composition with public staircase/observer/two_interval APIs; '
        'scheduling and storage stay host-owned. Source: examples/interleaved_conditions.</text>\n'
    )
    out.append("</svg>\n")
    write_svg("".join(out))


if __name__ == "__main__":
    main()
