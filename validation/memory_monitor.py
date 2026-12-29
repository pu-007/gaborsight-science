#!/usr/bin/env python3
"""Measure process memory of a command while separating metric kinds.

The monitor samples process RSS (working set on Windows) through psutil, or
through /proc on Linux when psutil is unavailable.  On Windows it also keeps
the OS cumulative PeakWorkingSetSize returned by psutil.  On Linux it reads
VmHWM from /proc.  These are process-level metrics.  They include runtime,
allocator and (for JS) V8 heap overhead, and must not be equated with the
theoretical frame buffer payload or with a backend heap statistic.

When --node-hook is passed, NODE_OPTIONS preloads validation/node_memory_hook.cjs
which writes one "MEMJS {json}" line to stderr at process exit with Node
process.memoryUsage() and v8.getHeapStatistics() values.  That is a
runtime-level statistic for the JS backend, not a process RSS substitute.

Usage:
  python validation/memory_monitor.py --label native-local --backend native \
      --scenario local_512_1080p --output result.json -- \
      path/to/memory_probe --scenario local_512_1080p --backend native
"""
from __future__ import annotations

import argparse
import json
import math
import os
import platform
import subprocess
import sys
import time
from pathlib import Path

try:
    import psutil
except ImportError:  # pragma: no cover - optional dependency
    psutil = None


def linux_status(pid: int) -> dict:
    values = {}
    try:
        with open(f'/proc/{pid}/status', 'r', encoding='ascii', errors='replace') as handle:
            for line in handle:
                key, _, rest = line.partition(':')
                fields = rest.split()
                if not fields:
                    continue
                if key in ('VmRSS', 'VmHWM', 'VmSize'):
                    values[key] = int(fields[0]) * 1024
    except OSError:
        pass
    return values


def sample_process(process, pid: int) -> dict:
    sample = {}
    if psutil is not None:
        try:
            info = process.memory_info()
            for field in (
                'rss', 'vms', 'wset', 'private', 'pagefile',
                'peak_wset', 'peak_pagefile',
            ):
                value = getattr(info, field, None)
                if isinstance(value, (int, float)) and not isinstance(value, bool):
                    sample[field] = int(value)
            if 'rss' not in sample and 'wset' in sample:
                sample['rss'] = sample['wset']
        except Exception:
            pass
        if sys.platform.startswith('linux'):
            status = linux_status(pid)
            if 'VmHWM' in status:
                sample['hwm'] = status['VmHWM']
    elif sys.platform.startswith('linux'):
        status = linux_status(pid)
        if 'VmRSS' in status:
            sample['rss'] = status['VmRSS']
        if 'VmSize' in status:
            sample['vms'] = status['VmSize']
        if 'VmHWM' in status:
            sample['hwm'] = status['VmHWM']
    return sample


def linear_slope(xs: list, ys: list):
    if len(xs) < 2:
        return None
    mean_x = sum(xs) / len(xs)
    mean_y = sum(ys) / len(ys)
    denominator = sum((x - mean_x) ** 2 for x in xs)
    if denominator == 0:
        return None
    numerator = sum((x - mean_x) * (y - mean_y) for x, y in zip(xs, ys))
    return numerator / denominator


def mean_or_none(values):
    return sum(values) / len(values) if values else None


def parse_node_runtime(stderr_text: str):
    node_runtime = None
    other_lines = []
    for line in stderr_text.splitlines():
        if line.startswith('MEMJS '):
            try:
                node_runtime = json.loads(line[len('MEMJS '):])
            except json.JSONDecodeError:
                other_lines.append(line)
        elif line.strip():
            other_lines.append(line)
    return node_runtime, '\n'.join(other_lines)


def parse_child_json(stdout_text: str):
    records = []
    non_json_lines = 0
    for line in stdout_text.splitlines():
        line = line.strip()
        if not line:
            continue
        try:
            value = json.loads(line)
        except json.JSONDecodeError:
            non_json_lines += 1
            continue
        if isinstance(value, dict):
            records.append(value)
        else:
            non_json_lines += 1
    return records, non_json_lines


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--label', required=True)
    parser.add_argument('--backend')
    parser.add_argument('--scenario')
    parser.add_argument('--output', type=Path)
    parser.add_argument('--timeseries', type=Path)
    parser.add_argument('--interval', type=float, default=0.02)
    parser.add_argument('--node-hook', action='store_true')
    parser.add_argument('--cwd')
    parser.add_argument('command', nargs=argparse.REMAINDER)
    args = parser.parse_args()
    command = args.command
    if command and command[0] == '--':
        command = command[1:]
    if not command:
        parser.error('missing command after --')
    if args.interval <= 0:
        parser.error('--interval must be positive')

    env = os.environ.copy()
    if args.node_hook:
        hook = Path(__file__).with_name('node_memory_hook.cjs').resolve()
        hook_arg = str(hook).replace('\\', '/')
        existing = env.get('NODE_OPTIONS', '').strip()
        env['NODE_OPTIONS'] = (
            f'{existing} --require {hook_arg}'.strip()
        )

    start = time.perf_counter()
    child = subprocess.Popen(
        command,
        cwd=args.cwd,
        env=env,
        stdout=subprocess.PIPE,
        stderr=subprocess.PIPE,
    )
    process = None
    if psutil is not None:
        try:
            process = psutil.Process(child.pid)
        except Exception:
            process = None
    samples = []
    while True:
        elapsed = time.perf_counter() - start
        sample = sample_process(process, child.pid) if process is not None else sample_process(None, child.pid)
        if sample:
            sample['t_s'] = elapsed
            samples.append(sample)
        if child.poll() is not None:
            break
        time.sleep(args.interval)
    stdout_bytes, stderr_bytes = child.communicate()
    wall_s = time.perf_counter() - start
    stdout_text = stdout_bytes.decode('utf-8', errors='replace')
    stderr_text = stderr_bytes.decode('utf-8', errors='replace')
    records, non_json_lines = parse_child_json(stdout_text)
    node_runtime, stderr_other = parse_node_runtime(stderr_text)

    rss_series = [
        (sample['t_s'], sample['rss'])
        for sample in samples
        if 'rss' in sample
    ]
    rss_values = [value for _, value in rss_series]
    midpoint = len(rss_values) // 2
    first_half = rss_values[:midpoint] if midpoint else rss_values
    second_half = rss_values[midpoint:] if midpoint else rss_values
    peak_wset = max(
        (sample.get('peak_wset', 0) for sample in samples), default=0
    ) or None
    hwm = max((sample.get('hwm', 0) for sample in samples), default=0) or None
    if peak_wset is not None:
        os_peak, os_peak_source = peak_wset, 'peak_wset (psutil/Windows)'
    elif hwm is not None:
        os_peak, os_peak_source = hwm, 'VmHWM (/proc/status)'
    else:
        os_peak, os_peak_source = (max(rss_values) if rss_values else None), 'sampled_max_rss'
    private_values = [
        sample['private'] for sample in samples if 'private' in sample
    ]
    pagefile_values = [
        sample['pagefile'] for sample in samples if 'pagefile' in sample
    ]

    summary = {
        'kind': 'memory_monitor',
        'label': args.label,
        'backend': args.backend,
        'scenario': args.scenario,
        'command': command,
        'cwd': args.cwd,
        'platform': {
            'system': platform.system(),
            'release': platform.release(),
            'machine': platform.machine(),
            'python': platform.python_version(),
        },
        'psutil_version': getattr(psutil, '__version__', None),
        'interval_s': args.interval,
        'node_hook': args.node_hook,
        'child_exit_code': child.returncode,
        'wall_s': wall_s,
        'sample_count': len(samples),
        'rss_bytes': {
            'metric': 'process RSS / Windows working set (psutil rss)',
            'first': rss_values[0] if rss_values else None,
            'min': min(rss_values) if rss_values else None,
            'median': sorted(rss_values)[len(rss_values) // 2] if rss_values else None,
            'max_sampled': max(rss_values) if rss_values else None,
            'last': rss_values[-1] if rss_values else None,
            'first_half_mean': mean_or_none(first_half),
            'second_half_mean': mean_or_none(second_half),
            'slope_bytes_per_s': linear_slope(
                [t for t, _ in rss_series], rss_values
            ),
        },
        'os_peak_bytes': os_peak,
        'os_peak_source': os_peak_source,
        'private_peak_bytes': max(private_values) if private_values else None,
        'pagefile_peak_bytes': max(pagefile_values) if pagefile_values else None,
        'child_records': records,
        'child_non_json_lines': non_json_lines,
        'node_runtime': node_runtime,
        'stderr_other_tail': stderr_other[-2000:] if stderr_other else '',
    }

    if args.timeseries:
        args.timeseries.parent.mkdir(parents=True, exist_ok=True)
        columns = ['t_s', 'rss', 'peak_wset', 'hwm', 'private', 'pagefile', 'vms']
        with args.timeseries.open('w', encoding='utf-8', newline='') as handle:
            handle.write(','.join(columns) + '\n')
            for sample in samples:
                handle.write(
                    ','.join(
                        f'{sample[column]:.6f}'
                        if column == 't_s' and column in sample
                        else str(sample.get(column, ''))
                        for column in columns
                    )
                    + '\n'
                )

    if args.output:
        args.output.parent.mkdir(parents=True, exist_ok=True)
        args.output.write_text(
            json.dumps(summary, indent=2, sort_keys=False) + '\n',
            encoding='utf-8',
        )

    print(
        f"{args.label}: exit={child.returncode} samples={len(samples)} "
        f"rss_max={summary['rss_bytes']['max_sampled']} "
        f"os_peak={os_peak} ({os_peak_source})"
    )
    if node_runtime:
        usage = node_runtime.get('memory_usage', {})
        heap = node_runtime.get('heap_statistics', {})
        print(
            '  node: rss={} heapUsed={} heapTotal={} arrayBuffers={} '
            'total_allocated_bytes={}'.format(
                usage.get('rss'), usage.get('heapUsed'),
                usage.get('heapTotal'), usage.get('arrayBuffers'),
                heap.get('total_allocated_bytes'),
            )
        )
    if child.returncode != 0:
        sys.exit(
            f'monitored command failed with exit code {child.returncode}: '
            f'{stderr_text[-1000:]}'
        )


if __name__ == '__main__':
    main()
