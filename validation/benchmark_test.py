"""Structured positive and negative tests for validation/benchmark.py."""
import copy
import json
import math
import unittest

from benchmark import (
    EXPECTED,
    EXPECTED_EXTENDED,
    EXTENDED_RENDERS_PER_CALL,
    RUNS,
    ValidationError,
    parse_rows,
    validate_rows,
)


def percentile(sorted_values, pct):
    if len(sorted_values) == 1:
        return sorted_values[0]
    if pct == 100.0:
        return sorted_values[-1]
    rank = pct / 100.0 * (len(sorted_values) - 1)
    lower = math.floor(rank)
    fraction = rank - lower
    return (
        sorted_values[lower]
        + (sorted_values[lower + 1] - sorted_values[lower]) * fraction
    )


def make_summary(name, values, batch_size=1):
    values = sorted(values)
    total = sum(values)
    mean = total / len(values)
    minimum = values[0]
    maximum = values[-1]
    median = percentile(values, 50.0)
    variance = (
        0.0 if len(values) < 2 else
        sum((value - mean) ** 2 for value in values) / (len(values) - 1)
    )
    std_dev = math.sqrt(variance)
    q1 = percentile(values, 25.0)
    q2 = percentile(values, 50.0)
    q3 = percentile(values, 75.0)
    mad = percentile(
        sorted(abs(median - value) for value in values), 50.0,
    ) * 1.4826
    return {
        'name': name,
        'sum': total,
        'min': minimum,
        'max': maximum,
        'mean': mean,
        'median': median,
        'variance': variance,
        'std_dev': std_dev,
        'std_dev_pct': 0.0 if mean == 0 else std_dev / mean * 100.0,
        'median_abs_dev': mad,
        'median_abs_dev_pct': 0.0 if median == 0 else mad / median * 100.0,
        'quartiles': [q1, q2, q3],
        'iqr': q3 - q1,
        'batch_size': batch_size,
        'runs': len(values),
    }


def make_rows(backend='js', expected=None, renders=None, runs=RUNS):
    if expected is None:
        expected = EXPECTED
    rows = []
    for index, name in enumerate(expected):
        base = 100.0 + index * 25.0
        values = [base + step * 7.0 for step in range(runs)]
        row = {
            'name': name,
            'backend': backend,
            'count': runs,
            'probe': expected[name],
            'summary': make_summary(name, values, batch_size=1 + index % 2),
        }
        if renders is not None:
            row['renders_per_call'] = renders[name]
        rows.append(row)
    return rows


class ValidatorTest(unittest.TestCase):
    def assert_rejected(self, rows, expected_backend=None):
        with self.assertRaises(ValidationError):
            validate_rows(rows, expected_backend)

    def test_valid_rows_and_expected_backend(self):
        rows = make_rows('js')
        validate_rows(rows, 'js')
        self.assertEqual(len(rows), len(EXPECTED))

    def test_missing_row_field(self):
        rows = make_rows()
        del rows[0]['backend']
        self.assert_rejected(rows)

    def test_missing_summary_field(self):
        rows = make_rows()
        del rows[0]['summary']['variance']
        self.assert_rejected(rows)

    def test_string_variance_is_rejected(self):
        rows = make_rows()
        rows[0]['summary']['variance'] = '123.0'
        self.assert_rejected(rows)

    def test_bool_variance_and_counts_are_rejected(self):
        rows = make_rows()
        rows[0]['summary']['variance'] = True
        self.assert_rejected(rows)
        rows = make_rows()
        rows[0]['count'] = True
        self.assert_rejected(rows)
        rows = make_rows()
        rows[0]['summary']['runs'] = True
        self.assert_rejected(rows)
        rows = make_rows()
        rows[0]['summary']['batch_size'] = True
        self.assert_rejected(rows)

    def test_non_finite_numbers_are_rejected(self):
        for field in ('variance', 'std_dev', 'mean', 'quartiles'):
            rows = make_rows()
            if field == 'quartiles':
                rows[0]['summary']['quartiles'][0] = float('nan')
            else:
                rows[0]['summary'][field] = float('inf')
            self.assert_rejected(rows)

    def test_nan_json_token_is_rejected(self):
        with self.assertRaises(ValidationError):
            parse_rows('{"value": NaN}\n')

    def test_negative_variance_is_rejected(self):
        rows = make_rows()
        rows[0]['summary']['variance'] = -1.0
        self.assert_rejected(rows)

    def test_inconsistent_variance_and_std_dev(self):
        rows = make_rows()
        rows[0]['summary']['variance'] += 1.0
        self.assert_rejected(rows)

    def test_inconsistent_sum_and_mean(self):
        rows = make_rows()
        rows[0]['summary']['sum'] += 1.0
        self.assert_rejected(rows)

    def test_inconsistent_percentages(self):
        rows = make_rows()
        rows[0]['summary']['std_dev_pct'] += 1.0
        self.assert_rejected(rows)
        rows = make_rows()
        rows[0]['summary']['median_abs_dev_pct'] += 1.0
        self.assert_rejected(rows)

    def test_bad_quartiles_and_iqr(self):
        rows = make_rows()
        q1, q2, q3 = rows[0]['summary']['quartiles']
        rows[0]['summary']['quartiles'] = [q2, q1, q3]
        self.assert_rejected(rows)
        rows = make_rows()
        rows[0]['summary']['iqr'] += 1.0
        self.assert_rejected(rows)
        rows = make_rows()
        rows[0]['summary']['quartiles'] = [q1, q2]
        self.assert_rejected(rows)
        rows = make_rows()
        rows[0]['summary']['quartiles'][0] = -1.0
        self.assert_rejected(rows)

    def test_invalid_counts_and_batch_size(self):
        rows = make_rows()
        rows[0]['count'] = 4
        self.assert_rejected(rows)
        rows = make_rows()
        rows[0]['summary']['runs'] = 4
        self.assert_rejected(rows)
        rows = make_rows()
        rows[0]['summary']['batch_size'] = 0
        self.assert_rejected(rows)

    def test_duplicate_and_missing_and_unknown_scenarios(self):
        rows = make_rows()
        rows[1] = copy.deepcopy(rows[0])
        self.assert_rejected(rows)
        rows = make_rows()
        rows.pop()
        self.assert_rejected(rows)
        rows = make_rows()
        rows[0]['name'] = 'unknown_scenario'
        self.assert_rejected(rows)

    def test_wrong_probe_and_probe_type(self):
        rows = make_rows()
        rows[0]['probe'] += 1
        self.assert_rejected(rows)
        rows = make_rows()
        rows[0]['probe'] = True
        self.assert_rejected(rows)

    def test_backend_mismatch_and_mixed_backends(self):
        rows = make_rows('js')
        self.assert_rejected(rows, 'native')
        rows[0]['backend'] = 'python'
        self.assert_rejected(rows)
        rows = make_rows('js')
        rows[0]['backend'] = 'wasm'
        self.assert_rejected(rows)

    def test_summary_name_type_and_match(self):
        rows = make_rows()
        rows[0]['summary']['name'] = 7
        self.assert_rejected(rows)
        rows = make_rows()
        rows[0]['summary']['name'] = 'other'
        self.assert_rejected(rows)

    def test_positive_fields_must_be_positive(self):
        rows = make_rows()
        rows[0]['summary']['min'] = 0
        self.assert_rejected(rows)

    def test_valid_json_text_round_trip(self):
        rows = make_rows('wasm')
        text = '\n'.join(json.dumps(row) for row in rows) + '\n'
        parsed = parse_rows(text)
        validate_rows(parsed, 'wasm')

    def test_extended_suite_valid_and_runs_override(self):
        rows = make_rows(
            'native',
            expected=EXPECTED_EXTENDED,
            renders=EXTENDED_RENDERS_PER_CALL,
            runs=3,
        )
        validate_rows(rows, 'native', suite='extended', runs=3)
        self.assertEqual(len(rows), len(EXPECTED_EXTENDED))

    def test_extended_suite_requires_matching_renders_per_call(self):
        rows = make_rows(
            'js',
            expected=EXPECTED_EXTENDED,
            renders=EXTENDED_RENDERS_PER_CALL,
            runs=3,
        )
        del rows[0]['renders_per_call']
        with self.assertRaises(ValidationError):
            validate_rows(rows, 'js', suite='extended', runs=3)
        rows = make_rows(
            'js',
            expected=EXPECTED_EXTENDED,
            renders=EXTENDED_RENDERS_PER_CALL,
            runs=3,
        )
        batch = next(
            row for row in rows
            if row['name'] == 'local_512_1080p_batch4'
        )
        batch['renders_per_call'] = 1
        with self.assertRaises(ValidationError):
            validate_rows(rows, 'js', suite='extended', runs=3)

    def test_extended_suite_rejects_missing_scenario_and_wrong_runs(self):
        rows = make_rows(
            'native',
            expected=EXPECTED_EXTENDED,
            renders=EXTENDED_RENDERS_PER_CALL,
            runs=3,
        )
        rows.pop()
        with self.assertRaises(ValidationError):
            validate_rows(rows, 'native', suite='extended', runs=3)
        rows = make_rows(
            'native',
            expected=EXPECTED_EXTENDED,
            renders=EXTENDED_RENDERS_PER_CALL,
            runs=3,
        )
        rows[0]['count'] = 4
        with self.assertRaises(ValidationError):
            validate_rows(rows, 'native', suite='extended', runs=3)

    def test_core_suite_rejects_extended_scenarios(self):
        rows = make_rows(
            'native',
            expected=EXPECTED_EXTENDED,
            renders=EXTENDED_RENDERS_PER_CALL,
            runs=3,
        )
        with self.assertRaises(ValidationError):
            validate_rows(rows, 'native', runs=3)


if __name__ == '__main__':
    unittest.main()
