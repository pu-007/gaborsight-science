#!/usr/bin/env python3
"""External independent reference baseline: NumPy analytic Gabor frames.

This compares GaborSight Science frames against a separate NumPy float64
implementation of the documented analytic model (see validation/numpy_gabor.py)
for representative scenes, and records the comparison method, versions, pixel
errors and separate timing/memory scopes. It is a formula-level and
NumPy-array-level comparison, not a PsychoPy or Psychtoolbox software-level
comparison; those packages are not installed or run here.

Usage:
  python validation/external_numpy_gabor.py --target native --output result.json
  python validation/external_numpy_gabor.py --worker full_1080p_nearest
"""
from __future__ import annotations

import argparse
import importlib.util
import json
import math
import os
import platform
import subprocess
import sys
import tempfile
import time
from pathlib import Path

import numpy as np

import frame_audit
from frame_audit import CASES, REPO_ROOT
from numpy_gabor import TOLERANCE, build_reference_arrays

SELECTED_CASES = (
    'full_1080p_nearest',
    'local_4k_edge_bayer',
    'layout_full_local_640x480_bayer',
)

METHOD = {
    'reference_kind': (
        'Independent NumPy vectorized analytic implementation of the '
        'documented stimulus equations (validation/numpy_gabor.py). '
        'Formula-level / NumPy-array-level comparison only; not PsychoPy or '
        'Psychtoolbox software-level comparison.'
    ),
    'coordinate_system': (
        'Flat display, square buffer pixels; image centre origin, +x right, '
        '+y up. Angular coordinate is atan(offset_px/scale) in degrees, '
        'scale = (reference_px/reference_mm)*distance_mm. Display: '
        'reference_mm=85.6, reference_px=802, distance_mm=500.'
    ),
    'sampling_positions': (
        'Pixel centres (column+0.5, row+0.5); single-target centre is the '
        'window centre in canvas coordinates; multi-target placement centre '
        'is offset_px(position_deg(x_deg/y_deg)) and must lie in its window.'
    ),
    'spatial_frequency': (
        'Cycles per degree along the carrier direction u = x*cos(theta) + '
        'y*sin(theta); v = y*cos(theta) - x*sin(theta); phase uses u.'
    ),
    'phase': (
        'Additive cosine phase in degrees mod 360: '
        'cos(2*pi*frequency_cpd*u + radians(phase_deg)).'
    ),
    'contrast': (
        'Linear modulation background*(1 + contrast*envelope*cos(...)), '
        'background linear light 0.5, no clipping. Multiple placed targets '
        'sum contrast*carrier terms in placement order for covered pixels.'
    ),
    'envelope': 'exp(-0.5*((u/sigma_u_deg)**2 + (v/sigma_v_deg)**2)).',
    'photometry': (
        'Linear light encoded with piecewise sRGB transfer: 12.92*L for '
        'L <= 0.0031308, otherwise 1.055*L**(1/2.4) - 0.055; white preserved.'
    ),
    'quantization': (
        'Nearest round half up or 4x4 Bayer threshold (rank+0.5)/16 using '
        'absolute canvas pixel coordinates: floor(255*sRGB + 1 - threshold).'
    ),
    'boundaries': (
        'Single-target window mask returns background outside; local windows '
        'use canvas coordinates; layout cover masks are clipped to output; '
        'window-edge and 4K absolute-index cases are checked.'
    ),
    'timing_included': (
        'NumPy worker time is the median of repeated build_reference_arrays '
        'calls in a warm process: includes float64 array allocation, analytic '
        'evaluation, sRGB encoding, quantization and temporary arrays; '
        'excludes process startup and file/reference I/O. MoonBit times are '
        '@bench per-render summaries (exclude process startup and file I/O). '
        'Different runtimes, implementations and work packaging; not a '
        'controlled cross-language speed comparison.'
    ),
    'memory_included': (
        'NumPy worker process peak/RSS is measured by validation/memory_monitor.py '
        'over a fresh worker process including Python+NumPy import and arrays. '
        'MoonBit memory is process working set over the render probe, plus '
        'theoretical sample/gray8 payload formulas; JS V8 heap statistics and '
        'Wasm host-process metrics are kept separate and not equated.'
    ),
    'not_run': (
        'PsychoPy and Psychtoolbox are not installed and were not run. No '
        'software-level comparison with those packages is claimed, and no '
        'superiority claim is made.'
    ),
}


def package_presence(name: str) -> dict:
    spec = importlib.util.find_spec(name)
    if spec is None:
        return {'installed': False}
    version = None
    try:
        module = __import__(name)
        version = getattr(module, '__version__', None)
    except Exception:
        version = None
    return {'installed': True, 'version': version}


def worker_main(args) -> None:
    case_name = args.worker
    if case_name not in CASES:
        raise SystemExit(f'unknown case {case_name!r}')
    case = CASES[case_name]
    build_reference_arrays(case)  # warm-up
    timings = []
    arrays = None
    for _ in range(args.repeats):
        start = time.perf_counter()
        arrays = build_reference_arrays(case)
        timings.append(time.perf_counter() - start)
    ordered = sorted(timings)
    median = ordered[len(ordered) // 2]
    pixel_count = int(arrays['width']) * int(arrays['height'])
    record = {
        'kind': 'numpy_reference_worker',
        'case': case_name,
        'repeats': args.repeats,
        'timings_s': timings,
        'median_s': median,
        'min_s': ordered[0],
        'max_s': ordered[-1],
        'width': int(arrays['width']),
        'height': int(arrays['height']),
        'pixels': pixel_count,
        'linear_array_bytes': pixel_count * 8,
        'srgb_array_bytes': pixel_count * 8,
        'gray8_bytes': pixel_count,
        'payload_bytes': pixel_count * 17,
        'min_quantizer_boundary_distance': arrays[
            'min_quantizer_boundary_distance'
        ],
        'numpy_version': np.__version__,
        'python_version': platform.python_version(),
    }
    print(json.dumps(record))


def parent_main(args) -> None:
    case_names = tuple(args.cases) if args.cases else SELECTED_CASES
    for name in case_names:
        if name not in CASES:
            raise SystemExit(f'unknown case {name!r}')
    results = {}
    all_passed = True
    monitor_script = Path(__file__).with_name('memory_monitor.py')
    for case_name in case_names:
        with tempfile.TemporaryDirectory(prefix='gs-ext-') as directory:
            monitor_path = Path(directory) / 'monitor.json'
            worker_cmd = [
                sys.executable,
                str(Path(__file__).resolve()),
                '--worker',
                case_name,
                '--repeats',
                str(args.repeats),
            ]
            monitor_cmd = [
                sys.executable,
                str(monitor_script),
                '--label', f'numpy-{case_name}',
                '--backend', 'numpy',
                '--scenario', case_name,
                '--output', str(monitor_path),
                '--',
                *worker_cmd,
            ]
            completed = subprocess.run(
                monitor_cmd,
                cwd=REPO_ROOT,
                capture_output=True,
                text=True,
                check=False,
            )
            if completed.returncode != 0:
                raise SystemExit(
                    f'NumPy worker monitor failed for {case_name}: '
                    f'{completed.stderr[-2000:]}\n{completed.stdout[-1000:]}'
                )
            monitor = json.loads(monitor_path.read_text(encoding='utf-8'))
        worker_records = [
            record for record in monitor.get('child_records', [])
            if record.get('kind') == 'numpy_reference_worker'
        ]
        if not worker_records:
            raise SystemExit(f'no NumPy worker record for {case_name}')
        worker_record = worker_records[-1]
        audit_record, meta = frame_audit.audit_case(
            case_name, args.target, repo_root=REPO_ROOT
        )
        failures = frame_audit.validate_record(case_name, audit_record, meta)
        all_passed = all_passed and not failures
        results[case_name] = {
            'passed': not failures,
            'failures': failures,
            'numpy_worker': worker_record,
            'numpy_process': {
                'os_peak_bytes': monitor.get('os_peak_bytes'),
                'os_peak_source': monitor.get('os_peak_source'),
                'rss_max_sampled_bytes': monitor.get('rss_bytes', {}).get(
                    'max_sampled'
                ),
                'wall_s': monitor.get('wall_s'),
                'scope': (
                    'fresh Python process including NumPy import and '
                    'reference array construction'
                ),
            },
            'moonbit_frame_audit': audit_record,
            'reference': meta,
        }
        print(
            f'{case_name}: numpy_median={worker_record["median_s"]*1000:.3f}ms '
            f'numpy_peak_rss={monitor.get("os_peak_bytes")} '
            f'numpy_process_bytes={worker_record["payload_bytes"]} '
            f'moonbit_max_linear={audit_record["max_linear_error"]:.3g} '
            f'gray8_mismatches={audit_record["gray8_mismatches"]} '
            f'passed={not failures}'
        )
        for failure in failures:
            print(f'  failure: {failure}')

    summary = {
        'kind': 'external_numpy_gabor',
        'reference_kind': METHOD['reference_kind'],
        'tolerance': TOLERANCE,
        'platform': {
            'system': platform.system(),
            'release': platform.release(),
            'machine': platform.machine(),
            'processor': platform.processor(),
            'python': platform.python_version(),
            'numpy': np.__version__,
        },
        'moon_version': frame_audit.moon_version(REPO_ROOT),
        'tool_availability': {
            'numpy': {'installed': True, 'version': np.__version__},
            'psychopy': package_presence('psychopy'),
            'psychtoolbox': {
                'installed': False,
                'note': 'MATLAB toolbox not installed/run in this environment',
            },
        },
        'method': METHOD,
        'results': results,
        'all_passed': all_passed,
    }
    if args.output:
        args.output.parent.mkdir(parents=True, exist_ok=True)
        args.output.write_text(
            json.dumps(summary, indent=2) + '\n', encoding='utf-8'
        )
    if not all_passed:
        raise SystemExit('external NumPy comparison failed')
    print(
        f'external NumPy reference ok: {len(results)} case(s) matched '
        f'within {TOLERANCE:g} with exact gray8 bytes'
    )


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--worker')
    parser.add_argument('--repeats', type=int, default=5)
    parser.add_argument(
        '--target', default='native', choices=('native', 'wasm'),
        help='reference-file audit target (core async/fs supports native and wasm)',
    )
    parser.add_argument('--case', action='append', dest='cases')
    parser.add_argument('--output', type=Path)
    args = parser.parse_args()
    if args.repeats < 1:
        parser.error('--repeats must be positive')
    if args.worker:
        worker_main(args)
    else:
        parent_main(args)


if __name__ == '__main__':
    main()
