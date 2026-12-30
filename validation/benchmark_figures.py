#!/usr/bin/env python3
"""Generate deterministic SVG charts from recorded GaborSight benchmark data.

Uses only the Python standard library. Every figure plots values from the
JSONL / JSON result files given on the command line; no illustrative or
fabricated points are drawn. Colours from the Okabe-Ito palette are paired
with distinct markers and line styles so series never rely on colour alone.

Usage:
  python validation/benchmark_figures.py \
      --results-dir validation/results --prefix benchmark_p2_windows --stage after \
      --memory-summary validation/results/memory_p2_windows.json \
      --images-dir docs/images
"""
from __future__ import annotations

import argparse
import json
import math
from pathlib import Path
from xml.sax.saxutils import escape

TARGETS = ('native', 'js', 'wasm', 'wasm-gc')
STYLE = {
    'native': {'color': '#0072B2', 'marker': 'circle', 'label': 'native'},
    'js': {'color': '#D55E00', 'marker': 'square', 'label': 'js'},
    'wasm': {'color': '#009E73', 'marker': 'triangle', 'label': 'wasm'},
    'wasm-gc': {'color': '#E69F00', 'marker': 'diamond', 'label': 'wasm-gc'},
}
INK = '#111827'
MUTED = '#4B5563'
GRID = '#E5E7EB'
BG = '#FFFFFF'
PANEL = '#F8FAFC'
FONT = 'DejaVu Sans, Liberation Sans, Arial, Helvetica, sans-serif'
MONO = 'DejaVu Sans Mono, Liberation Mono, monospace'

CORE_SCENARIOS = (
    ('full_1080p', 'Full frame 1080p'),
    ('full_1440p', 'Full frame 1440p'),
    ('local_512_1080p', 'Local 512 @ 1080p'),
    ('local_512_1440p', 'Local 512 @ 1440p'),
    ('local_512_4k', 'Local 512 @ 4K'),
    ('multi_target_local_4k', '3 targets local @ 4K'),
)


def svg_open(width, height, title, desc):
    return f'''<?xml version="1.0" encoding="UTF-8"?>
<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {width} {height}" width="{width}" height="{height}" role="img" aria-labelledby="title desc">
  <title id="title">{escape(title)}</title>
  <desc id="desc">{escape(desc)}</desc>
  <style>
    text {{ font-family: {FONT}; fill: {INK}; }}
    .title {{ font-size: 17px; font-weight: 700; }}
    .subtitle {{ font-size: 11.5px; fill: {MUTED}; }}
    .label {{ font-size: 11.5px; }}
    .small {{ font-size: 10px; fill: {MUTED}; }}
    .mono {{ font-family: {MONO}; font-size: 10.5px; }}
    .tick {{ font-size: 10px; fill: {MUTED}; }}
  </style>
  <rect x="0" y="0" width="{width}" height="{height}" fill="{BG}"/>
'''


def marker(shape, x, y, color, size=5.5):
    if shape == 'circle':
        return f'<circle cx="{x:.1f}" cy="{y:.1f}" r="{size:.1f}" fill="{color}"/>'
    if shape == 'square':
        half = size * 0.9
        return (
            f'<rect x="{x - half:.1f}" y="{y - half:.1f}" '
            f'width="{2 * half:.1f}" height="{2 * half:.1f}" fill="{color}"/>'
        )
    if shape == 'triangle':
        half = size * 1.15
        return (
            f'<path d="M {x:.1f} {y - half:.1f} L {x + half:.1f} {y + half:.1f} '
            f'L {x - half:.1f} {y + half:.1f} Z" fill="{color}"/>'
        )
    half = size * 1.05
    return (
        f'<path d="M {x:.1f} {y - half:.1f} L {x + half:.1f} {y:.1f} '
        f'L {x:.1f} {y + half:.1f} L {x - half:.1f} {y:.1f} Z" fill="{color}"/>'
    )


def load_benchmarks(results_dir: Path, prefix: str, stage: str):
    data = {}
    for target in TARGETS:
        path = results_dir / f'{prefix}_{target}_{stage}.jsonl'
        rows = {}
        with path.open(encoding='utf-8') as handle:
            for line in handle:
                line = line.strip()
                if not line:
                    continue
                row = json.loads(line)
                if row.get('backend') != target:
                    raise SystemExit(
                        f'{path}: backend {row.get("backend")!r} != {target!r}'
                    )
                rows[row['name']] = row
        data[target] = rows
    return data


def value_us(row, field='median'):
    summary = row['summary']
    renders = row.get('renders_per_call', 1)
    if renders != 1:
        raise SystemExit(
            f'{row["name"]}: renders_per_call={renders} needs explicit handling'
        )
    return float(summary[field])


def make_backend_comparison(data, output: Path, note: str):
    width, height = 1040, 620
    left, right, top, bottom = 195, 48, 106, 68
    plot_w = width - left - right
    plot_h = height - top - bottom
    values = [
        value_us(data[target][name])
        for target in TARGETS
        for name, _ in CORE_SCENARIOS
        if name in data[target]
    ]
    lo = math.floor(math.log10(min(values)) - 0.15)
    hi = math.ceil(math.log10(max(values)) + 0.15)
    def sx(value):
        return left + (math.log10(value) - lo) / (hi - lo) * plot_w
    row_h = plot_h / len(CORE_SCENARIOS)
    parts = [
        svg_open(
            width, height,
            'GaborSight Science render time by backend and scenario',
            'Median microseconds per single render for the six core scenarios on '
            'native, js, wasm and wasm-gc; horizontal whiskers show recorded '
            'min to max run values on a logarithmic axis. Values come from '
            'recorded validation/results JSONL files.',
        ),
        '<text x="24" y="32" class="title">Render time by backend and scenario</text>',
        f'<text x="24" y="51" class="subtitle">{escape(note)}</text>',
        f'<text x="24" y="67" class="subtitle">Median µs per single render (log scale); whisker = recorded min..max of runs. Development build, non-CI host.</text>',
    ]
    # grid decades
    for decade in range(lo, hi + 1):
        x = sx(10.0 ** decade)
        parts.append(
            f'<line x1="{x:.1f}" y1="{top:.1f}" x2="{x:.1f}" '
            f'y2="{top + plot_h:.1f}" stroke="{GRID}" stroke-width="1"/>'
        )
        label = f'10^{decade}' if decade >= 0 else f'10^{decade}'
        parts.append(
            f'<text x="{x:.1f}" y="{top + plot_h + 18:.1f}" '
            f'text-anchor="middle" class="tick">{escape(label)}</text>'
        )
    parts.append(
        f'<text x="{left + plot_w / 2:.1f}" y="{height - 22:.1f}" '
        f'text-anchor="middle" class="label">Microseconds per render (log₁₀ axis)</text>'
    )
    for index, (name, label) in enumerate(CORE_SCENARIOS):
        y0 = top + index * row_h
        parts.append(
            f'<text x="{left - 12:.1f}" y="{y0 + row_h / 2 + 4:.1f}" '
            f'text-anchor="end" class="label">{escape(label)}</text>'
        )
        if index:
            parts.append(
                f'<line x1="24" y1="{y0:.1f}" x2="{width - 24}" y2="{y0:.1f}" '
                f'stroke="{GRID}" stroke-width="1"/>'
            )
        for sub, target in enumerate(TARGETS):
            if name not in data[target]:
                continue
            row = data[target][name]
            summary = row['summary']
            median = float(summary['median'])
            low = float(summary['min'])
            high = float(summary['max'])
            y = y0 + (sub + 0.5) * row_h / len(TARGETS)
            x = sx(median)
            x_lo, x_hi = sx(low), sx(high)
            style = STYLE[target]
            parts.append(
                f'<line x1="{x_lo:.1f}" y1="{y:.1f}" x2="{x_hi:.1f}" y2="{y:.1f}" '
                f'stroke="{style["color"]}" stroke-width="1.6" opacity="0.55"/>'
            )
            parts.append(marker(style['marker'], x, y, style['color']))
    # legend
    legend_x = 24
    legend_y = 88
    for target in TARGETS:
        style = STYLE[target]
        parts.append(marker(style['marker'], legend_x + 8, legend_y - 4, style['color']))
        parts.append(
            f'<text x="{legend_x + 22}" y="{legend_y}" class="label">{escape(target)}</text>'
        )
        legend_x += 105
    parts.append('</svg>\n')
    output.write_text('\n'.join(parts), encoding='utf-8')


def make_scaling_chart(data, output: Path, note: str):
    width, height = 1040, 600
    parts = [
        svg_open(
            width, height,
            'GaborSight Science local window size and target count scaling',
            'Left: median microseconds per single local render versus window '
            'side at 1080p (128, 256, 512, 1024 px) for four backends. Right: '
            'median microseconds versus grid target count (1, 3, 5, 9) in a '
            'constant 768x768 local output on a 3840x2160 canvas. Both panels '
            'use logarithmic y axes; values come from recorded JSONL files.',
        ),
        '<text x="24" y="32" class="title">Scaling with local window size and target count</text>',
        f'<text x="24" y="51" class="subtitle">{escape(note)}</text>',
    ]
    panels = [
        (
            'A. Window side at 1080p (local_*_1080p)',
            [(128, 'local_128_1080p'), (256, 'local_256_1080p'),
             (512, 'local_512_1080p'), (1024, 'local_1024_1080p')],
            'Window side (buffer px)',
            'Note: the 1024 px scene uses sigma = 0.4° so the Gaussian tail stays representable.',
            24, 96, 492, 440,
        ),
        (
            'B. Target count in 768x768 local output @ 4K',
            [(1, 'multi_target_1_local_4k'), (3, 'multi_target_3_local_4k'),
             (5, 'multi_target_5_local_4k'), (9, 'multi_target_9_local_4k')],
            'Targets in layout',
            'All four scenes use the same 768x768 output window and 192x192 target windows.',
            524, 96, 492, 440,
        ),
    ]
    for title, xs, xlabel, subtitle, px, py, pw, ph in panels:
        # compute y range
        ys = []
        for target in TARGETS:
            for _, name in xs:
                if name in data[target]:
                    ys.append(value_us(data[target][name]))
        if not ys:
            raise SystemExit(f'no data for panel {title}')
        lo = math.floor(math.log10(min(ys)) - 0.1)
        hi = math.ceil(math.log10(max(ys)) + 0.1)
        plot_top, plot_bottom = py + 54, py + ph - 54
        plot_left, plot_right = px + 62, px + pw - 18
        def sy(value):
            return plot_bottom - (math.log10(value) - lo) / (hi - lo) * (plot_bottom - plot_top)
        def sx_pos(index):
            if len(xs) == 1:
                return (plot_left + plot_right) / 2
            return plot_left + index / (len(xs) - 1) * (plot_right - plot_left)
        parts.extend([
            f'<rect x="{px}" y="{py}" width="{pw}" height="{ph}" rx="8" fill="{PANEL}" stroke="{GRID}"/>',
            f'<text x="{px + 14}" y="{py + 20}" class="label" font-weight="700">{escape(title)}</text>',
            f'<text x="{px + 14}" y="{py + 35}" class="small">{escape(subtitle)}</text>',
        ])
        for decade in range(lo, hi + 1):
            y = sy(10.0 ** decade)
            parts.append(
                f'<line x1="{plot_left:.1f}" y1="{y:.1f}" x2="{plot_right:.1f}" '
                f'y2="{y:.1f}" stroke="{GRID}" stroke-width="1"/>'
            )
            label = f'10^{decade}'
            parts.append(
                f'<text x="{plot_left - 8:.1f}" y="{y + 3:.1f}" '
                f'text-anchor="end" class="tick">{escape(label)}</text>'
            )
        parts.append(
            f'<text x="{plot_left - 8:.1f}" y="{plot_top - 12:.1f}" '
            f'text-anchor="end" class="small">µs (log)</text>'
        )
        for index, (xval, _) in enumerate(xs):
            x = sx_pos(index)
            parts.append(
                f'<line x1="{x:.1f}" y1="{plot_bottom:.1f}" x2="{x:.1f}" '
                f'y2="{plot_top:.1f}" stroke="{GRID}" stroke-width="1" opacity="0.6"/>'
            )
            parts.append(
                f'<text x="{x:.1f}" y="{plot_bottom + 18:.1f}" '
                f'text-anchor="middle" class="tick">{xval}</text>'
            )
        parts.append(
            f'<text x="{(plot_left + plot_right) / 2:.1f}" y="{py + ph - 12:.1f}" '
            f'text-anchor="middle" class="small">{escape(xlabel)}</text>'
        )
        # lines and markers per backend
        for target in TARGETS:
            style = STYLE[target]
            points = []
            for index, (_, name) in enumerate(xs):
                if name not in data[target]:
                    continue
                value = value_us(data[target][name])
                points.append((sx_pos(index), sy(value), value))
            if len(points) > 1:
                path = ' '.join(f'{x:.1f},{y:.1f}' for x, y, _ in points)
                dash = '' if target in ('native', 'wasm') else 'stroke-dasharray="6,4"'
                parts.append(
                    f'<polyline points="{path}" fill="none" stroke="{style["color"]}" '
                    f'stroke-width="2" {dash}/>'
                )
            for x, y, _ in points:
                parts.append(marker(style['marker'], x, y, style['color'], 5.0))
    # legend bottom right
    legend_x = 24
    legend_y = height - 16
    for target in TARGETS:
        style = STYLE[target]
        parts.append(marker(style['marker'], legend_x + 8, legend_y - 4, style['color'], 5.0))
        parts.append(
            f'<text x="{legend_x + 22}" y="{legend_y}" class="label">{escape(target)}</text>'
        )
        legend_x += 105
    parts.append('</svg>\n')
    output.write_text('\n'.join(parts), encoding='utf-8')


def make_memory_chart(summary_path: Path, output: Path, note: str):
    summary = json.loads(summary_path.read_text(encoding='utf-8'))
    width, height = 1040, 620
    parts = [
        svg_open(
            width, height,
            'GaborSight Science process and runtime memory by backend',
            'Horizontal bars compare peak process working set/RSS by backend '
            'for each recorded memory scenario, with the theoretical buffer '
            'payload bar (17 bytes per output pixel) on the same MB scale; JS '
            'V8 heap total is annotated separately and is not equated with '
            'process RSS. Values come from recorded memory monitor JSON.',
        ),
        '<text x="24" y="32" class="title">Process memory by backend and scenario (different metric scopes)</text>',
        f'<text x="24" y="51" class="subtitle">{escape(note)}</text>',
        '<text x="24" y="67" class="subtitle">Horizontal bars: peak process working set/RSS and theoretical sample+gray8 payload (16N + N bytes). The JS bar also shows V8 heap total, a runtime statistic rather than process RSS.</text>',
    ]
    # Left column holds the longest scenario label and detail; the right
    # margin holds value labels including the JS heap annotation.
    left, right, top, bottom = 300, 170, 100, 86
    plot_w, plot_h = width - left - right, height - top - bottom
    scenarios = summary['scenarios']
    max_value = max(
        max(run['os_peak_bytes'] for run in scenario['runs'])
        for scenario in scenarios
    )
    # round up to next 100 MB
    limit = math.ceil(max_value / (100 * 1024 * 1024)) * 100 * 1024 * 1024
    def sx(value):
        return left + value / limit * plot_w
    group_h = plot_h / len(scenarios)
    for tick in range(0, int(limit // (100 * 1024 * 1024)) + 1):
        x = sx(tick * 100 * 1024 * 1024)
        parts.append(
            f'<line x1="{x:.1f}" y1="{top}" x2="{x:.1f}" '
            f'y2="{top + plot_h:.1f}" stroke="{GRID}" stroke-width="1"/>'
        )
        parts.append(
            f'<text x="{x:.1f}" y="{top + plot_h + 18:.1f}" '
            f'text-anchor="middle" class="tick">{tick * 100}</text>'
        )
    parts.append(
        f'<text x="{left + plot_w / 2:.1f}" y="{top + plot_h + 40:.1f}" '
        f'text-anchor="middle" class="label">MB (linear scale)</text>'
    )
    for index, scenario in enumerate(scenarios):
        y0 = top + index * group_h
        if index:
            parts.append(
                f'<line x1="24" y1="{y0:.1f}" x2="{width - 24}" y2="{y0:.1f}" '
                f'stroke="{GRID}" stroke-width="1"/>'
            )
        parts.append(
            f'<text x="24" y="{y0 + group_h / 2 - 4:.1f}" '
            f'class="label" font-weight="700">{escape(scenario["label"])}</text>'
        )
        parts.append(
            f'<text x="24" y="{y0 + group_h / 2 + 11:.1f}" '
            f'class="small">{escape(scenario["detail"])}</text>'
        )
        rows = []
        for target in TARGETS:
            run = next(
                (item for item in scenario['runs'] if item['backend'] == target),
                None,
            )
            if run is not None:
                rows.append((target, run['os_peak_bytes'], run))
        rows.append(('payload', scenario['buffer_payload_bytes'], None))
        row_h = 11
        gap = 2
        total_h = len(rows) * row_h + (len(rows) - 1) * gap
        row_y = y0 + (group_h - total_h) / 2
        for target, value, run in rows:
            is_payload = target == 'payload'
            style = STYLE.get(target, {'color': '#111827'})
            bar_w = max(sx(value) - left, 1.2)
            fill = style['color']
            opacity = '0.35' if is_payload else '0.82'
            parts.append(
                f'<rect x="{left}" y="{row_y:.1f}" width="{bar_w:.1f}" '
                f'height="{row_h}" fill="{fill}" opacity="{opacity}">'
                f'<title>{escape(target)}: {value / (1024*1024):.1f} MB</title></rect>'
            )
            label = f'{value / (1024*1024):.1f} MB'
            if run is not None and run.get('node_heap_total_bytes'):
                heap = run['node_heap_total_bytes'] / (1024 * 1024)
                label += f' · V8 heap {heap:.0f} MB'
            if is_payload:
                label += ' payload'
            parts.append(
                f'<text x="{left + bar_w + 5:.1f}" y="{row_y + 8.4:.1f}" '
                f'class="small">{escape(label)}</text>'
            )
            row_y += row_h + gap
    legend_x = 24
    legend_y = height - 16
    for target in TARGETS:
        style = STYLE[target]
        parts.append(marker(style['marker'], legend_x + 8, legend_y - 4, style['color'], 5.0))
        parts.append(
            f'<text x="{legend_x + 22}" y="{legend_y}" class="label">{escape(target)} process peak</text>'
        )
        legend_x += 190
    parts.append(
        f'<rect x="{legend_x}" y="{legend_y - 10}" width="14" height="9" '
        f'fill="#111827" opacity="0.35"/>'
    )
    parts.append(
        f'<text x="{legend_x + 21}" y="{legend_y}" class="label">theoretical payload</text>'
    )
    parts.append('</svg>\n')
    output.write_text('\n'.join(parts), encoding='utf-8')


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--results-dir', type=Path, default=Path('validation/results'))
    parser.add_argument('--prefix', default='benchmark_p2_windows')
    parser.add_argument('--stage', default='after')
    parser.add_argument('--images-dir', type=Path, default=Path('docs/images'))
    parser.add_argument('--memory-summary', type=Path)
    parser.add_argument('--note', default='Recorded host measurements; see docs/benchmarks.md for CPU, toolchain, build and run conditions.')
    args = parser.parse_args()
    data = load_benchmarks(args.results_dir, args.prefix, args.stage)
    args.images_dir.mkdir(parents=True, exist_ok=True)
    make_backend_comparison(
        data, args.images_dir / 'benchmark-backends.svg', args.note
    )
    make_scaling_chart(
        data, args.images_dir / 'benchmark-scaling.svg', args.note
    )
    print('wrote benchmark-backends.svg and benchmark-scaling.svg')
    if args.memory_summary:
        make_memory_chart(
            args.memory_summary,
            args.images_dir / 'benchmark-memory.svg',
            args.note,
        )
        print('wrote benchmark-memory.svg')


if __name__ == '__main__':
    main()
