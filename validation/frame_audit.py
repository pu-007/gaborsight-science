#!/usr/bin/env python3
"""Full-frame / local-window correctness audit against independent NumPy.

This script is separate from the performance benchmark. It renders
representative scenes with examples/frame_audit and compares every output pixel
(linear light, sRGB code and gray8 byte) with validation/numpy_gabor.py:
independent NumPy analytic formulas on the documented coordinate system.

Checks include:
* full-frame scans at 1080p (Nearest and Bayer4, axis-aligned and oblique);
* local window versus full-frame crop equality (samples and gray8);
* multi-target overlays with overlapping supports;
* phase / direction / contrast / zero-contrast and image-boundary cases;
* 4K local-window pixel indexing and absolute Bayer phase;
* optional negative controls (a one-pixel reference mutation and a reset
  Bayer-phase control) proving mismatches are detected.

Reference arrays are written to a temporary directory and removed; only the
small JSON summary is kept. Usage:
  python validation/frame_audit.py --target native --output result.json
"""
from __future__ import annotations

import argparse
import json
import math
import os
import platform
import subprocess
import sys
import tempfile
from pathlib import Path

import numpy as np

from numpy_gabor import (
    TOLERANCE,
    build_reference_arrays,
    display_scale,
    position_deg,
    write_reference_file,
)

REPO_ROOT = Path(__file__).resolve().parent.parent
SCALE = display_scale(85.6, 802.0, 500.0)
BASE_TARGET = {
    'frequency_cpd': 6.0,
    'sigma_u_deg': 0.2,
    'sigma_v_deg': 0.2,
    'direction_deg': 0.0,
    'phase_deg': 0.0,
    'contrast': 0.4,
}


def placed(x_deg, y_deg, left_px, top_px, width_px, height_px, target):
    return {
        'x_deg': x_deg,
        'y_deg': y_deg,
        'window': {
            'left_px': left_px,
            'top_px': top_px,
            'width_px': width_px,
            'height_px': height_px,
        },
        'target': target,
    }


CASES = {
    'full_1080p_nearest': {
        'kind': 'full',
        'canvas_width': 1920,
        'canvas_height': 1080,
        'window': {'left_px': 704, 'top_px': 284, 'width_px': 512, 'height_px': 512},
        'target': BASE_TARGET,
        'mode': 'nearest',
    },
    'full_1080p_oblique_bayer': {
        'kind': 'full',
        'canvas_width': 1920,
        'canvas_height': 1080,
        'window': {'left_px': 500, 'top_px': 200, 'width_px': 512, 'height_px': 512},
        'target': {
            'frequency_cpd': 4.5,
            'sigma_u_deg': 0.24,
            'sigma_v_deg': 0.33,
            'direction_deg': 33.0,
            'phase_deg': 57.0,
            'contrast': 0.62,
        },
        'mode': 'bayer4',
    },
    'full_local_1080p_bayer': {
        'kind': 'full_local',
        'canvas_width': 1920,
        'canvas_height': 1080,
        'window': {'left_px': 704, 'top_px': 284, 'width_px': 512, 'height_px': 512},
        'target': {
            'frequency_cpd': 6.0,
            'sigma_u_deg': 0.3,
            'sigma_v_deg': 0.35,
            'direction_deg': 33.0,
            'phase_deg': 57.0,
            'contrast': 0.4,
        },
        'mode': 'bayer4',
    },
    'small_phase0_dir0_nearest': {
        'kind': 'full',
        'canvas_width': 129,
        'canvas_height': 97,
        'window': {'left_px': 0, 'top_px': 0, 'width_px': 64, 'height_px': 64},
        'target': {
            'frequency_cpd': 3.0,
            'sigma_u_deg': 0.3,
            'sigma_v_deg': 0.4,
            'direction_deg': 0.0,
            'phase_deg': 0.0,
            'contrast': 0.5,
        },
        'mode': 'nearest',
    },
    'small_phase45_dir33_bayer': {
        'kind': 'full',
        'canvas_width': 129,
        'canvas_height': 97,
        'window': {'left_px': 30, 'top_px': 20, 'width_px': 64, 'height_px': 48},
        'target': {
            'frequency_cpd': 4.5,
            'sigma_u_deg': 0.24,
            'sigma_v_deg': 0.33,
            'direction_deg': 33.0,
            'phase_deg': 45.0,
            'contrast': 0.62,
        },
        'mode': 'bayer4',
    },
    'small_phase180_dir90_bayer': {
        'kind': 'full',
        'canvas_width': 129,
        'canvas_height': 97,
        'window': {'left_px': 65, 'top_px': 49, 'width_px': 64, 'height_px': 48},
        'target': {
            'frequency_cpd': 5.0,
            'sigma_u_deg': 0.25,
            'sigma_v_deg': 0.35,
            'direction_deg': 90.0,
            'phase_deg': 180.0,
            'contrast': 0.3,
        },
        'mode': 'bayer4',
    },
    'small_phase270_dir135_nearest': {
        'kind': 'full',
        'canvas_width': 129,
        'canvas_height': 97,
        'window': {'left_px': 32, 'top_px': 24, 'width_px': 65, 'height_px': 49},
        'target': {
            'frequency_cpd': 3.5,
            'sigma_u_deg': 0.25,
            'sigma_v_deg': 0.4,
            'direction_deg': 135.0,
            'phase_deg': 270.0,
            'contrast': 0.2,
        },
        'mode': 'nearest',
    },
    'small_zero_contrast_bayer': {
        'kind': 'full',
        'canvas_width': 64,
        'canvas_height': 48,
        'window': {'left_px': 8, 'top_px': 4, 'width_px': 32, 'height_px': 32},
        'target': {
            'frequency_cpd': 3.0,
            'sigma_u_deg': 0.3,
            'sigma_v_deg': 0.4,
            'direction_deg': 45.0,
            'phase_deg': 123.0,
            'contrast': 0.0,
        },
        'mode': 'bayer4',
    },
    'layout_full_local_640x480_bayer': {
        'kind': 'layout_full_local',
        'canvas_width': 640,
        'canvas_height': 480,
        'output': {'left_px': 140, 'top_px': 120, 'width_px': 360, 'height_px': 240},
        'targets': [
            placed(
                position_deg(-60.0, SCALE), 0.0, 170, 150, 180, 180,
                {
                    'frequency_cpd': 5.0,
                    'sigma_u_deg': 0.28,
                    'sigma_v_deg': 0.36,
                    'direction_deg': 33.0,
                    'phase_deg': 57.0,
                    'contrast': 0.25,
                },
            ),
            placed(
                0.0, 0.0, 230, 150, 180, 180,
                {
                    'frequency_cpd': 4.0,
                    'sigma_u_deg': 0.3,
                    'sigma_v_deg': 0.4,
                    'direction_deg': 0.0,
                    'phase_deg': 0.0,
                    'contrast': 0.2,
                },
            ),
            placed(
                position_deg(60.0, SCALE), 0.0, 290, 150, 180, 180,
                {
                    'frequency_cpd': 3.5,
                    'sigma_u_deg': 0.32,
                    'sigma_v_deg': 0.28,
                    'direction_deg': 90.0,
                    'phase_deg': 180.0,
                    'contrast': 0.25,
                },
            ),
        ],
        'mode': 'bayer4',
    },
    'local_4k_center_nearest': {
        'kind': 'local',
        'canvas_width': 3840,
        'canvas_height': 2160,
        'window': {'left_px': 1664, 'top_px': 824, 'width_px': 512, 'height_px': 512},
        'target': BASE_TARGET,
        'mode': 'nearest',
    },
    'local_4k_edge_bayer': {
        'kind': 'local',
        'canvas_width': 3840,
        'canvas_height': 2160,
        # Deliberately not multiples of 4 so absolute Bayer phase is exercised.
        'window': {'left_px': 3326, 'top_px': 1646, 'width_px': 512, 'height_px': 512},
        'target': {
            'frequency_cpd': 6.0,
            'sigma_u_deg': 0.25,
            'sigma_v_deg': 0.3,
            'direction_deg': 33.0,
            'phase_deg': 57.0,
            'contrast': 0.4,
        },
        'mode': 'bayer4',
    },
}


def expected_output_shape(case: dict) -> tuple[int, int]:
    if case['kind'] == 'local':
        return case['window']['width_px'], case['window']['height_px']
    return case['canvas_width'], case['canvas_height']


def expected_local_pixels(case: dict) -> int:
    if case['kind'] == 'full_local':
        window = case['window']
        return window['width_px'] * window['height_px']
    if case['kind'] == 'layout_full_local':
        output = case['output']
        return output['width_px'] * output['height_px']
    return 0


def moon_version(repo_root: Path) -> str:
    try:
        result = subprocess.run(
            ['moon', 'version', '--all'],
            cwd=repo_root,
            capture_output=True,
            text=True,
            encoding='utf-8',
            errors='replace',
            check=False,
        )
    except OSError as error:
        return f'unavailable: {error}'
    return result.stdout.strip()


def run_moonbit_audit(
    case_name: str,
    reference_path: Path,
    target: str = 'native',
    repo_root: Path = REPO_ROOT,
) -> dict:
    command = [
        'moon', 'run', 'examples/frame_audit',
        '--target', target,
        '--case', case_name,
        '--reference', str(reference_path),
    ]
    result = subprocess.run(
        command,
        cwd=repo_root,
        capture_output=True,
        text=True,
        encoding='utf-8',
        errors='replace',
        check=False,
    )
    if result.returncode != 0:
        raise RuntimeError(
            f'moon run failed for {case_name} (exit {result.returncode}): '
            f'{result.stderr[-2000:]}\n{result.stdout[-1000:]}'
        )
    for line in result.stdout.splitlines():
        line = line.strip()
        if not line.startswith('{'):
            continue
        try:
            record = json.loads(line)
        except json.JSONDecodeError:
            continue
        if isinstance(record, dict) and record.get('kind') == 'frame_audit':
            return record
    raise RuntimeError(
        f'frame_audit produced no JSON record for {case_name}: '
        f'{result.stdout[-2000:]}'
    )


def audit_case(
    case_name: str,
    target: str = 'native',
    case_override: dict | None = None,
    repo_root: Path = REPO_ROOT,
) -> tuple[dict, dict]:
    case = dict(CASES[case_name])
    if case_override:
        case.update(case_override)
    arrays = build_reference_arrays(case)
    width, height = expected_output_shape(CASES[case_name])
    if arrays['width'] != width or arrays['height'] != height:
        raise AssertionError(
            f'{case_name}: reference shape {arrays["width"]}x{arrays["height"]} '
            f'!= expected {width}x{height}'
        )
    with tempfile.TemporaryDirectory(prefix='gs-audit-') as directory:
        reference_path = Path(directory) / f'{case_name}.ref'
        write_reference_file(reference_path, arrays)
        record = run_moonbit_audit(case_name, reference_path, target, repo_root)
    meta = {
        'reference_shape': [arrays['width'], arrays['height']],
        'min_quantizer_boundary_distance': arrays['min_quantizer_boundary_distance'],
        'reference_bytes': 24 + 17 * width * height,
    }
    return record, meta


def validate_record(case_name: str, record: dict, meta: dict) -> list[str]:
    failures = []
    case = CASES[case_name]
    expected_w, expected_h = expected_output_shape(case)
    expected_pixels = expected_w * expected_h
    if record.get('pixels') != expected_pixels:
        failures.append(
            f'pixels={record.get("pixels")} expected {expected_pixels}'
        )
    for field in ('max_linear_error', 'max_srgb_error'):
        value = record.get(field)
        if not isinstance(value, (int, float)) or not math.isfinite(value):
            failures.append(f'{field} is not finite: {value!r}')
        elif value > TOLERANCE:
            failures.append(f'{field}={value:.3g} exceeds {TOLERANCE:g}')
    if record.get('gray8_mismatches') != 0:
        failures.append(
            f'gray8_mismatches={record.get("gray8_mismatches")} '
            f'first at ({record.get("first_mismatch_row")},'
            f'{record.get("first_mismatch_col")}) '
            f'actual={record.get("first_mismatch_actual")} '
            f'expected={record.get("first_mismatch_expected")}'
        )
    if meta.get('min_quantizer_boundary_distance', 1.0) < 1e-12:
        failures.append(
            'reference quantizer boundary distance '
            f'{meta["min_quantizer_boundary_distance"]:.3g} is too small '
            'for an exact byte comparison'
        )
    if case['kind'] in ('full_local', 'layout_full_local'):
        expected_local = expected_local_pixels(case)
        if record.get('local_pixels') != expected_local:
            failures.append(
                f'local_pixels={record.get("local_pixels")} '
                f'expected {expected_local}'
            )
        for field in ('local_max_linear_error', 'local_max_srgb_error'):
            value = record.get(field)
            if not isinstance(value, (int, float)) or not math.isfinite(value):
                failures.append(f'{field} is not finite: {value!r}')
            elif value > TOLERANCE:
                failures.append(f'{field}={value:.3g} exceeds {TOLERANCE:g}')
        if record.get('local_gray8_mismatches') != 0:
            failures.append(
                f'local_gray8_mismatches={record.get("local_gray8_mismatches")}'
            )
        if record.get('crop_sample_mismatches') != 0:
            failures.append(
                f'crop_sample_mismatches={record.get("crop_sample_mismatches")} '
                f'first=({record.get("crop_first_row")},'
                f'{record.get("crop_first_col")})'
            )
        if record.get('crop_gray8_mismatches') != 0:
            failures.append(
                f'crop_gray8_mismatches={record.get("crop_gray8_mismatches")} '
                f'first=({record.get("crop_first_row")},'
                f'{record.get("crop_first_col")})'
            )
    return failures


def negative_controls(target: str, repo_root: Path) -> dict:
    results = {}
    # 1. A one-pixel mutation must trigger both linear and byte detection.
    base_name = 'small_phase45_dir33_bayer'
    case = dict(CASES[base_name])
    arrays = build_reference_arrays(case)
    row, column = 20, 25
    arrays['linear'] = arrays['linear'].copy()
    arrays['srgb'] = arrays['srgb'].copy()
    arrays['gray8'] = arrays['gray8'].copy()
    arrays['linear'][row, column] += 1.0e-6
    arrays['gray8'][row, column] ^= 1
    with tempfile.TemporaryDirectory(prefix='gs-audit-neg-') as directory:
        reference_path = Path(directory) / 'mutated.ref'
        write_reference_file(reference_path, arrays)
        record = run_moonbit_audit(
            base_name, reference_path, target, repo_root
        )
    detected = (
        record.get('max_linear_error', 0.0) > TOLERANCE
        and record.get('gray8_mismatches', 0) >= 1
    )
    results['single_pixel_mutation'] = {
        'case': base_name,
        'pixel': [row, column],
        'detected': detected,
        'observed_max_linear_error': record.get('max_linear_error'),
        'observed_gray8_mismatches': record.get('gray8_mismatches'),
        'first_mismatch': [
            record.get('first_mismatch_row'),
            record.get('first_mismatch_col'),
        ],
    }
    # 2. Resetting the Bayer phase on a 4K local window must change bytes.
    phase_name = 'local_4k_edge_bayer'
    phase_case = dict(CASES[phase_name])
    phase_case['bayer_reset_negative_control'] = True
    arrays = build_reference_arrays(phase_case)
    with tempfile.TemporaryDirectory(prefix='gs-audit-phase-') as directory:
        reference_path = Path(directory) / 'reset_phase.ref'
        write_reference_file(reference_path, arrays)
        record = run_moonbit_audit(
            phase_name, reference_path, target, repo_root
        )
    detected = record.get('gray8_mismatches', 0) > 0
    results['bayer_phase_reset'] = {
        'case': phase_name,
        'detected': detected,
        'observed_gray8_mismatches': record.get('gray8_mismatches'),
        'observed_max_linear_error': record.get('max_linear_error'),
        'first_mismatch': [
            record.get('first_mismatch_row'),
            record.get('first_mismatch_col'),
        ],
    }
    return results


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument(
        '--target', default='native', choices=('native', 'wasm'),
        help='reference-file audit target (core async/fs supports native and wasm)',
    )
    parser.add_argument(
        '--case', action='append', dest='cases',
        help='limit to named cases (repeatable)',
    )
    parser.add_argument('--output', type=Path)
    parser.add_argument('--negative-controls', action='store_true')
    parser.add_argument('--repo-root', type=Path, default=REPO_ROOT)
    args = parser.parse_args()
    case_names = args.cases or list(CASES)
    for name in case_names:
        if name not in CASES:
            parser.error(f'unknown case {name!r}')

    results = {}
    all_passed = True
    for name in case_names:
        record, meta = audit_case(
            name, args.target, repo_root=args.repo_root
        )
        failures = validate_record(name, record, meta)
        all_passed = all_passed and not failures
        results[name] = {
            'passed': not failures,
            'failures': failures,
            'metrics': record,
            'reference': meta,
        }
        status = 'ok' if not failures else 'FAIL'
        print(
            f'{name}: {status} pixels={record["pixels"]} '
            f'max_linear={record["max_linear_error"]:.3g} '
            f'max_srgb={record["max_srgb_error"]:.3g} '
            f'gray8_mismatches={record["gray8_mismatches"]}'
            + (
                f' local_max_linear={record["local_max_linear_error"]:.3g}'
                f' crop_sample_mismatches={record["crop_sample_mismatches"]}'
                if CASES[name]['kind'] in ('full_local', 'layout_full_local')
                else ''
            )
        )
        for failure in failures:
            print(f'  failure: {failure}')

    controls = None
    if args.negative_controls:
        controls = negative_controls(args.target, args.repo_root)
        for name, control in controls.items():
            print(
                f'negative control {name}: detected={control["detected"]} '
                f'{control}'
            )
            all_passed = all_passed and bool(control['detected'])

    summary = {
        'kind': 'frame_audit_summary',
        'target': args.target,
        'tolerance': TOLERANCE,
        'platform': {
            'system': platform.system(),
            'release': platform.release(),
            'machine': platform.machine(),
            'python': platform.python_version(),
            'numpy': np.__version__,
        },
        'moon_version': moon_version(args.repo_root),
        'all_passed': all_passed,
        'cases': results,
        'negative_controls': controls,
    }
    if args.output:
        args.output.parent.mkdir(parents=True, exist_ok=True)
        args.output.write_text(
            json.dumps(summary, indent=2) + '\n', encoding='utf-8'
        )
    if not all_passed:
        sys.exit('frame audit failed')
    print(
        f'frame audit ok: {len(results)} cases matched independent NumPy '
        f'reference within {TOLERANCE:g} (exact gray8 bytes)'
    )


if __name__ == '__main__':
    main()
