#!/usr/bin/env python3
"""Run the memory/stability probe across all four targets and summarise it.

Each run invokes validation/memory_monitor.py around the built
examples/memory_probe artifact, keeping the raw monitor JSON in
--results-dir and writing one combined summary JSON for charts/docs.
Process RSS/working set, OS peak, theoretical payload and JS V8 heap
statistics remain separate fields; they are not equated.

Usage:
  python validation/memory_suite.py --build \
      --results-dir validation/results/memory \
      --summary validation/results/memory_p2_windows.json
"""
from __future__ import annotations

import argparse
import json
import os
import subprocess
import sys
from pathlib import Path

REPO_ROOT = Path(__file__).resolve().parent.parent
TARGETS = ('native', 'js', 'wasm', 'wasm-gc')
SCENARIOS = (
    # key, probe scenario, iterations, retain, label, detail
    (
        'local_512_1080p', 'local_512_1080p', 50, 0,
        'Local 512 @1080p (50 iters)',
        '262,144 px window · payload 4.45 MB',
    ),
    (
        'full_1080p', 'full_1080p', 10, 0,
        'Full 1080p frame (10 iters)',
        '2,073,600 px canvas · payload 35.25 MB',
    ),
    (
        'local_1024_1080p', 'local_1024_1080p', 5, 0,
        'Local 1024 @1080p (5 iters)',
        '1,048,576 px window · payload 17.83 MB',
    ),
    (
        'multi_target_local_4k', 'multi_target_local_4k', 20, 0,
        '3 targets local @4K (20 iters)',
        '323,584 px output · payload 5.50 MB',
    ),
    (
        'local_512_1080p_varying', 'local_512_1080p_varying', 30, 0,
        'Local 512 varying parameters (30 iters)',
        '8 parameter sets cycled · payload 4.45 MB',
    ),
    (
        'local_512_1080p_retain4', 'local_512_1080p', 20, 4,
        'Local 512 retained 4 frames (20 iters)',
        '4 frames retained · theoretical retained payload 4×4.25 MB',
    ),
)


def artifact_command(target: str) -> list[str]:
    if target == 'native':
        folder = Path('_build/native/debug/build/examples/memory_probe')
        # Recent MoonBit Linux toolchains append `.exe` to native artifacts;
        # older ones do not. Select the artifact `moon build --target all`
        # actually produced instead of guessing from the host platform.
        for name in ('memory_probe.exe', 'memory_probe'):
            relative = folder / name
            if (REPO_ROOT / relative).exists():
                return [relative.as_posix()]
        fallback = folder / (
            'memory_probe.exe' if os.name == 'nt' else 'memory_probe'
        )
        return [fallback.as_posix()]
    if target == 'js':
        return [
            'node',
            '_build/js/debug/build/examples/memory_probe/memory_probe.js',
        ]
    return [
        'moonrun',
        f'_build/{target}/debug/build/examples/memory_probe/memory_probe.wasm',
    ]


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--build', action='store_true')
    parser.add_argument('--targets', nargs='+', default=list(TARGETS))
    parser.add_argument('--scenarios', nargs='+', default=[row[0] for row in SCENARIOS])
    parser.add_argument('--results-dir', type=Path, default=REPO_ROOT / 'validation/results/memory')
    parser.add_argument('--summary', type=Path, default=REPO_ROOT / 'validation/results/memory_p2_windows.json')
    parser.add_argument('--interval', type=float, default=0.02)
    args = parser.parse_args()
    if args.build:
        completed = subprocess.run(
            ['moon', 'build', 'examples/memory_probe', '--target', 'all'],
            cwd=REPO_ROOT,
            check=False,
        )
        if completed.returncode != 0:
            raise SystemExit('moon build examples/memory_probe failed')
    args.results_dir = args.results_dir.resolve()
    args.summary = args.summary.resolve()
    args.results_dir.mkdir(parents=True, exist_ok=True)
    monitor = Path(__file__).with_name('memory_monitor.py')
    selected = [row for row in SCENARIOS if row[0] in args.scenarios]
    if len(selected) != len(args.scenarios):
        raise SystemExit('unknown scenario key in --scenarios')
    groups = []
    for key, probe_scenario, iterations, retain, label, detail in selected:
        runs = []
        payload = None
        output_pixels = None
        for target in args.targets:
            raw_path = args.results_dir / f'{key}_{target}.json'
            command = artifact_command(target)
            command += [
                '--scenario', probe_scenario,
                '--backend', target,
                '--iterations', str(iterations),
            ]
            if retain:
                command += ['--retain', str(retain)]
            monitor_cmd = [
                sys.executable,
                str(monitor),
                '--label', f'{target} {key}',
                '--backend', target,
                '--scenario', probe_scenario,
                '--output', str(raw_path),
                '--interval', str(args.interval),
            ]
            if target == 'js':
                monitor_cmd.append('--node-hook')
            monitor_cmd += ['--', *command]
            completed = subprocess.run(
                monitor_cmd,
                cwd=REPO_ROOT,
                capture_output=True,
                text=True,
                check=False,
            )
            if completed.returncode != 0:
                raise SystemExit(
                    f'memory probe failed for {target} {key}: '
                    f'{completed.stderr[-2000:]}\n{completed.stdout[-1000:]}'
                )
            raw = json.loads(raw_path.read_text(encoding='utf-8'))
            child_records = [
                record for record in raw.get('child_records', [])
                if record.get('kind') == 'memory_probe'
            ]
            if not child_records:
                raise SystemExit(f'no memory_probe record in {raw_path}')
            child = child_records[-1]
            payload = child['buffer_payload_bytes']
            output_pixels = child['output_pixels']
            node = raw.get('node_runtime') or {}
            memory_usage = node.get('memory_usage') or {}
            heap = node.get('heap_statistics') or {}
            runs.append({
                'backend': target,
                'os_peak_bytes': raw.get('os_peak_bytes'),
                'os_peak_source': raw.get('os_peak_source'),
                'rss_max_sampled_bytes': raw.get('rss_bytes', {}).get('max_sampled'),
                'rss_first_half_mean_bytes': raw.get('rss_bytes', {}).get('first_half_mean'),
                'rss_second_half_mean_bytes': raw.get('rss_bytes', {}).get('second_half_mean'),
                'rss_slope_bytes_per_s': raw.get('rss_bytes', {}).get('slope_bytes_per_s'),
                'private_peak_bytes': raw.get('private_peak_bytes'),
                'wall_s': raw.get('wall_s'),
                'sample_count': raw.get('sample_count'),
                'node_rss_bytes': memory_usage.get('rss'),
                'node_heap_total_bytes': memory_usage.get('heapTotal'),
                'node_heap_used_bytes': memory_usage.get('heapUsed'),
                'node_external_bytes': memory_usage.get('external'),
                'node_array_buffers_bytes': memory_usage.get('arrayBuffers'),
                'node_total_allocated_bytes': heap.get('total_allocated_bytes'),
                'node_peak_malloced_memory_bytes': heap.get('peak_malloced_memory'),
                'probe': child,
                'raw_file': (
                    str(raw_path.resolve().relative_to(REPO_ROOT))
                    if raw_path.resolve().is_relative_to(REPO_ROOT)
                    else str(raw_path)
                ).replace('\\', '/'),
            })
            print(
                f'{key} {target}: peak={raw.get("os_peak_bytes")} '
                f'rss_max={raw.get("rss_bytes", {}).get("max_sampled")} '
                f'payload={payload} wall={raw.get("wall_s"):.2f}s'
            )
        held_frames = min(iterations, retain) if retain > 0 else 1
        groups.append({
            'key': key,
            'label': label,
            'detail': detail,
            'buffer_payload_bytes': payload * held_frames,
            'per_frame_payload_bytes': payload,
            'output_pixels': output_pixels,
            'iterations': iterations,
            'retain': retain,
            'held_frames': held_frames,
            'runs': runs,
        })
    summary = {
        'kind': 'memory_suite_summary',
        'note': (
            'Process peak/RSS is process-level (Windows peak_wset / sampled '
            'working set); payload is theoretical 17 bytes per output pixel '
            '(16-byte Sample + 1-byte gray8, excluding headers/objects); '
            'Node heap fields are V8 runtime statistics only for js, not RSS '
            'and not available for native/wasm host processes.'
        ),
        'targets': list(args.targets),
        'scenarios': groups,
    }
    args.summary.parent.mkdir(parents=True, exist_ok=True)
    args.summary.write_text(
        json.dumps(summary, indent=2) + '\n', encoding='utf-8'
    )
    print(f'wrote {args.summary}')


if __name__ == '__main__':
    main()
