"""Validate benchmark JSONL schema, probes and summary statistics from stdin.

This validator checks:
  * the declared scenario set, backend names and record uniqueness;
  * the sampled probe byte per scenario;
  * JSON field types, finite numbers and statistical consistency of each
    `moonbitlang/core/bench` Summary record.

It cannot check whole-frame pixel equality, timing quality or another
implementation's speed. Those require separate pixel tests and controlled
performance measurements.
"""
import argparse
import json
import math
import sys

EXPECTED = {
    'full_1080p': 217,
    'full_1440p': 217,
    'local_512_1080p': 217,
    'local_512_1440p': 217,
    'local_512_4k': 217,
    'multi_target_local_4k': 203,
}
RUNS = 5
BACKENDS = ('native', 'js', 'wasm', 'wasm-gc')
ROW_FIELDS = ('name', 'backend', 'count', 'probe', 'summary')
SUMMARY_FIELDS = (
    'name', 'sum', 'min', 'max', 'mean', 'median', 'variance', 'std_dev',
    'std_dev_pct', 'median_abs_dev', 'median_abs_dev_pct', 'quartiles',
    'iqr', 'batch_size', 'runs',
)
DOUBLE_FIELDS = (
    'sum', 'min', 'max', 'mean', 'median', 'variance', 'std_dev',
    'std_dev_pct', 'median_abs_dev', 'median_abs_dev_pct', 'iqr',
)
POSITIVE_FIELDS = ('sum', 'min', 'max', 'mean', 'median')


class ValidationError(ValueError):
    pass


def fail(message):
    raise ValidationError(message)


def _reject_constant(token):
    fail(f'non-finite JSON number {token!r}')


def parse_rows(text):
    rows = []
    for line_number, line in enumerate(text.splitlines(), 1):
        if not line.strip():
            continue
        try:
            row = json.loads(line, parse_constant=_reject_constant)
        except ValidationError as error:
            fail(f'line {line_number}: {error}')
        except json.JSONDecodeError as error:
            fail(f'line {line_number}: invalid JSON: {error}')
        if not isinstance(row, dict):
            fail(f'line {line_number}: benchmark record must be a JSON object')
        rows.append(row)
    return rows


def is_integer(value):
    return isinstance(value, int) and not isinstance(value, bool)


def is_finite_number(value):
    return (
        isinstance(value, (int, float))
        and not isinstance(value, bool)
        and math.isfinite(value)
    )


def require_close(actual, expected, label):
    scale = max(1.0, abs(expected), abs(actual))
    if abs(actual - expected) > 1.0e-9 * scale:
        fail(f'{label}: {actual!r} is inconsistent with {expected!r}')


def validate_summary(name, row, summary):
    if not isinstance(summary, dict):
        fail(f'{name}: summary must be an object')
    missing = [field for field in SUMMARY_FIELDS if field not in summary]
    if missing:
        fail(f'{name}: missing summary fields {missing}')

    summary_name = summary['name']
    if summary_name is not None:
        if not isinstance(summary_name, str):
            fail(f'{name}: summary.name must be a string or null')
        if summary_name != name:
            fail(f'{name}: summary.name={summary_name!r} does not match row name')

    runs = summary['runs']
    if not is_integer(runs) or runs != RUNS or runs != row['count']:
        fail(f'{name}: invalid runs={runs!r} (expected {RUNS})')
    batch_size = summary['batch_size']
    if not is_integer(batch_size) or batch_size < 1:
        fail(f'{name}: invalid batch_size={batch_size!r}')

    for field in DOUBLE_FIELDS:
        value = summary[field]
        if not is_finite_number(value):
            fail(f'{name}: summary.{field} must be a finite number')
        if value < 0:
            fail(f'{name}: summary.{field} must be non-negative')
    for field in POSITIVE_FIELDS:
        if summary[field] <= 0:
            fail(f'{name}: summary.{field} must be positive')

    quartiles = summary['quartiles']
    if not isinstance(quartiles, list) or len(quartiles) != 3:
        fail(f'{name}: summary.quartiles must be a three-number array')
    if not all(is_finite_number(value) for value in quartiles):
        fail(f'{name}: summary.quartiles must contain finite numbers')
    q1, q2, q3 = quartiles
    if any(value < 0 for value in quartiles):
        fail(f'{name}: summary.quartiles must be non-negative')
    if not (q1 <= q2 <= q3):
        fail(f'{name}: summary.quartiles are not ordered: {quartiles}')

    minimum = summary['min']
    maximum = summary['max']
    mean = summary['mean']
    median = summary['median']
    variance = summary['variance']
    std_dev = summary['std_dev']
    mad = summary['median_abs_dev']
    if not (minimum <= median <= maximum):
        fail(f'{name}: min/median/max are not ordered')
    if not (minimum <= q1 and q3 <= maximum):
        fail(f'{name}: quartiles lie outside min/max')
    require_close(median, q2, f'{name}: median vs quartiles[1]')
    require_close(summary['iqr'], q3 - q1, f'{name}: iqr vs quartile span')
    require_close(summary['sum'], mean * runs, f'{name}: sum vs mean*runs')
    require_close(std_dev, math.sqrt(variance), f'{name}: std_dev vs sqrt(variance)')
    expected_sd_pct = 0.0 if mean == 0 else std_dev / mean * 100.0
    require_close(summary['std_dev_pct'], expected_sd_pct, f'{name}: std_dev_pct')
    expected_mad_pct = 0.0 if median == 0 else mad / median * 100.0
    require_close(
        summary['median_abs_dev_pct'], expected_mad_pct,
        f'{name}: median_abs_dev_pct',
    )


def validate_rows(rows, expected_backend=None):
    if not isinstance(rows, list) or not rows:
        fail('no benchmark records were provided')
    if expected_backend is not None and expected_backend not in BACKENDS:
        fail(f'unsupported expected backend {expected_backend!r}')

    names = []
    backends = set()
    for index, row in enumerate(rows, 1):
        if not isinstance(row, dict):
            fail(f'record {index}: must be a JSON object')
        missing = [field for field in ROW_FIELDS if field not in row]
        if missing:
            fail(f'record {index}: missing fields {missing}')
        name = row['name']
        if not isinstance(name, str) or not name:
            fail(f'record {index}: name must be a non-empty string')
        if name in names:
            fail(f'record {index}: duplicate scenario {name!r}')
        if name not in EXPECTED:
            fail(f'record {index}: unknown scenario {name!r}')
        names.append(name)

        backend = row['backend']
        if not isinstance(backend, str) or backend not in BACKENDS:
            fail(f'{name}: invalid backend {backend!r}')
        backends.add(backend)

        count = row['count']
        if not is_integer(count) or count != RUNS:
            fail(f'{name}: count must be integer {RUNS}, got {count!r}')
        probe = row['probe']
        if not is_integer(probe):
            fail(f'{name}: probe must be an integer')
        if probe != EXPECTED[name]:
            fail(f'{name}: probe={probe} expected {EXPECTED[name]}')
        validate_summary(name, row, row['summary'])

    missing = sorted(set(EXPECTED) - set(names))
    if missing:
        fail(f'missing scenarios: {missing}')
    if len(backends) != 1:
        fail(f'mixed backends in one benchmark run: {sorted(backends)}')
    declared = next(iter(backends))
    if expected_backend is not None and declared != expected_backend:
        fail(f'declared backend {declared!r} does not match --backend {expected_backend!r}')


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--backend', choices=BACKENDS)
    args = parser.parse_args()
    try:
        rows = parse_rows(sys.stdin.read())
        validate_rows(rows, args.backend)
    except ValidationError as error:
        raise SystemExit(f'benchmark validation failed: {error}')

    for row in rows:
        summary = row['summary']
        print(
            f"{row['name']}: backend={row['backend']} probe={row['probe']} "
            f"mean={summary['mean']:.1f}us median={summary['median']:.1f}us "
            f"sd={summary['std_dev_pct']:.1f}% runs={summary['runs']} "
            f"batch={summary['batch_size']}"
        )
    backend = rows[0]['backend']
    print(f'benchmark schema, probes and statistics ok ({len(rows)} scenarios, {backend})')


if __name__ == '__main__':
    main()
