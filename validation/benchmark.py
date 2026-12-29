"""Validate benchmark JSONL schema, probes and summary fields from stdin."""
import json
import sys

EXPECTED = {
    'full_1080p': 217,
    'full_1440p': 217,
    'local_512_1080p': 217,
    'local_512_1440p': 217,
    'local_512_4k': 217,
    'multi_target_local_4k': 203,
}
SUMMARY_FIELDS = (
    'name', 'sum', 'min', 'max', 'mean', 'median', 'variance', 'std_dev',
    'std_dev_pct', 'median_abs_dev', 'median_abs_dev_pct', 'quartiles',
    'iqr', 'batch_size', 'runs',
)


def main():
    rows = [json.loads(line) for line in sys.stdin if line.strip()]
    names = [row['name'] for row in rows]
    if sorted(names) != sorted(EXPECTED):
        raise SystemExit(f'unexpected scenario set: {names}')
    for row in rows:
        name = row['name']
        if row['count'] != 5:
            raise SystemExit(f'{name}: count={row["count"]}')
        if row['probe'] != EXPECTED[name]:
            raise SystemExit(f'{name}: probe={row["probe"]} expected {EXPECTED[name]}')
        summary = row['summary']
        missing = [field for field in SUMMARY_FIELDS if field not in summary]
        if missing:
            raise SystemExit(f'{name}: missing summary fields {missing}')
        if summary['runs'] != 5 or summary['batch_size'] < 1:
            raise SystemExit(f'{name}: invalid runs/batch_size')
        for field in ('sum', 'min', 'max', 'mean', 'median',
                      'std_dev', 'median_abs_dev', 'iqr'):
            if not isinstance(summary[field], (int, float)) or summary[field] < 0:
                raise SystemExit(f'{name}: invalid {field}')
        if not summary['min'] <= summary['median'] <= summary['max']:
            raise SystemExit(f'{name}: unordered quartile summary')
    for row in rows:
        s = row['summary']
        print(f"{row['name']}: probe={row['probe']} mean={s['mean']:.1f}us "
              f"median={s['median']:.1f}us sd={s['std_dev_pct']:.1f}% "
              f"runs={s['runs']} batch={s['batch_size']}")
    print(f'benchmark schema and probes ok ({len(rows)} scenarios)')


if __name__ == '__main__':
    main()
