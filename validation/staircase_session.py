"""Check examples/staircase_session on stdin. Python 3.10+, standard library only."""

import math
import sys

VERSION = 'staircase-session-v1'
CONFIG = {
    'start': 0.5,
    'min': 0.125,
    'max': 1.0,
    'domain': 'geometric',
    'decrease_ratio': 0.5,
    'increase_ratio': 2.0,
    'target_reversals': 3,
    'max_valid_trials': 30,
    'discard_initial_reversals': 1,
    'min_used_reversals': 2,
}
INT_KEYS = {
    'target_reversals',
    'max_valid_trials',
    'discard_initial_reversals',
    'min_used_reversals',
}
RESPONSES = [True, True, True, False, True, True, True, False]
TOLERANCE = 1e-12
COLUMNS = [
    'trial', 'correct', 'step', 'before', 'after', 'moved', 'reversal',
    'valid', 'reversals', 'bound_hits', 'stop',
]


def simulate():
    """Recompute the session and estimator independently from RESPONSES."""
    level = CONFIG['start']
    streak = 0
    direction = None
    valid = bound_hits = 0
    reversals = []
    stop = None
    rows = []
    for index, correct in enumerate(RESPONSES, 1):
        before = level
        if stop is not None:
            step, after, moved, reversal = 'Hold', before, False, False
        else:
            valid += 1
            if correct:
                if streak < 2:
                    step, streak = 'Hold', streak + 1
                else:
                    step, streak = 'Decrease', 0
            else:
                step, streak = 'Increase', 0
            after, moved, reversal = before, False, False
            if step != 'Hold':
                ratio = (CONFIG['decrease_ratio'] if step == 'Decrease'
                         else CONFIG['increase_ratio'])
                raw = before * ratio
                hits_bound = raw <= CONFIG['min'] or raw >= CONFIG['max']
                if raw <= CONFIG['min']:
                    after = CONFIG['min']
                elif raw >= CONFIG['max']:
                    after = CONFIG['max']
                else:
                    after = raw
                moved = after != before
                if hits_bound:
                    bound_hits += 1
                if moved:
                    if direction is not None and direction != step:
                        reversal = True
                        reversals.append(before)
                    direction = step
            if len(reversals) >= CONFIG['target_reversals']:
                stop = 'ReversalTarget'
            elif valid >= CONFIG['max_valid_trials']:
                stop = 'ValidTrialLimit'
        rows.append({
            'trial': index,
            'correct': correct,
            'step': step,
            'before': before,
            'after': after,
            'moved': moved,
            'reversal': reversal,
            'valid': valid,
            'reversals': len(reversals),
            'bound_hits': bound_hits,
            'stop': stop if stop is not None else 'none',
        })
        level = after
    discarded = CONFIG['discard_initial_reversals']
    used = max(0, len(reversals) - discarded)
    threshold = spread = None
    if valid == 0:
        reason = 'NoValidResponses'
    elif stop is None:
        reason = 'NotStopped'
    elif bound_hits >= valid - valid // 2:
        reason = 'BoundDominated'
    elif used < CONFIG['min_used_reversals']:
        reason = 'InsufficientReversals'
    else:
        logs = [math.log10(value) for value in reversals[discarded:]]
        mean = sum(logs) / len(logs)
        threshold = 10 ** mean
        if len(logs) >= 2:
            variance = sum((value - mean) ** 2 for value in logs) / (len(logs) - 1)
            spread = math.sqrt(variance)
        reason = 'Estimated'
    estimate = {
        'reason': reason,
        'threshold': threshold,
        'log10_sd': spread,
        'valid': valid,
        'reversals': len(reversals),
        'used': used,
        'bound_hits': bound_hits,
    }
    return rows, estimate


def bool_text(value):
    return 'true' if value else 'false'


def check_close(actual, expected, where):
    if not math.isfinite(actual) or abs(actual - expected) > TOLERANCE:
        sys.exit(f'{where}: expected {expected!r}, got {actual!r}')
    return abs(actual - expected)


def main():
    lines = sys.stdin.read().strip().splitlines()
    rows, estimate = simulate()
    if len(lines) != 4 + len(rows):
        sys.exit(f'expected {4 + len(rows)} lines, got {len(lines)}')
    if lines[0] != VERSION:
        sys.exit(f'unexpected algorithm version: {lines[0]!r}')
    config_fields = lines[1].split()
    if not config_fields or config_fields[0] != 'config' or len(config_fields) != 11:
        sys.exit(f'invalid config line: {lines[1]!r}')
    config = dict(field.split('=', 1) for field in config_fields[1:])
    if set(config) != set(CONFIG):
        sys.exit(f'config keys differ: {sorted(config)}')
    for key, expected in CONFIG.items():
        if key == 'domain':
            if config[key] != expected:
                sys.exit(f'config domain: expected {expected}, got {config[key]!r}')
        elif key in INT_KEYS:
            if not config[key].isdigit() or int(config[key]) != expected:
                sys.exit(f'config {key}: expected {expected}, got {config[key]!r}')
        elif abs(float(config[key]) - expected) > TOLERANCE:
            sys.exit(f'config {key}: expected {expected}, got {config[key]!r}')
    if lines[2].split('\t') != COLUMNS:
        sys.exit(f'unexpected table header: {lines[2]!r}')

    max_error = 0.0
    for expected, line in zip(rows, lines[3:3 + len(rows)]):
        trial = expected['trial']
        fields = line.split('\t')
        if len(fields) != len(COLUMNS):
            sys.exit(f'trial {trial}: wrong column count')
        if int(fields[0]) != trial:
            sys.exit(f'trial {trial}: wrong trial number')
        if fields[1] != bool_text(expected['correct']):
            sys.exit(f'trial {trial}: wrong correct flag')
        if fields[2] != expected['step']:
            sys.exit(f'trial {trial}: expected {expected["step"]}, got {fields[2]}')
        max_error = max(max_error, check_close(
            float(fields[3]), expected['before'], f'trial {trial} before'))
        max_error = max(max_error, check_close(
            float(fields[4]), expected['after'], f'trial {trial} after'))
        if fields[5] != bool_text(expected['moved']):
            sys.exit(f'trial {trial}: wrong moved flag')
        if fields[6] != bool_text(expected['reversal']):
            sys.exit(f'trial {trial}: wrong reversal flag')
        for column, key in ((7, 'valid'), (8, 'reversals'), (9, 'bound_hits')):
            if not fields[column].isdigit() or int(fields[column]) != expected[key]:
                sys.exit(f'trial {trial}: wrong {key}')
        if fields[10] != expected['stop']:
            sys.exit(f'trial {trial}: expected stop {expected["stop"]}, got {fields[10]}')

    estimate_fields = lines[3 + len(rows)].split()
    if not estimate_fields or estimate_fields[0] != 'estimate' or len(estimate_fields) != 8:
        sys.exit(f'invalid estimate line: {lines[3 + len(rows)]!r}')
    observed = dict(field.split('=', 1) for field in estimate_fields[1:])
    if set(observed) != set(estimate):
        sys.exit(f'estimate keys differ: {sorted(observed)}')
    if observed['reason'] != estimate['reason']:
        sys.exit(f"expected reason {estimate['reason']}, got {observed['reason']}")
    for key in ('threshold', 'log10_sd'):
        if estimate[key] is None:
            if observed[key] != 'none':
                sys.exit(f'{key}: expected none, got {observed[key]!r}')
        elif observed[key] == 'none':
            sys.exit(f'{key}: unexpected missing value')
        else:
            max_error = max(max_error, check_close(
                float(observed[key]), estimate[key], key))
    for key in ('valid', 'reversals', 'used', 'bound_hits'):
        if not observed[key].isdigit() or int(observed[key]) != estimate[key]:
            sys.exit(f'estimate {key}: expected {estimate[key]}, got {observed[key]!r}')

    print(f'{VERSION}: {len(rows)} trials, {estimate["reversals"]} reversals, '
          f'{estimate["used"]} used; threshold={estimate["threshold"]!r} '
          f'log10_sd={estimate["log10_sd"]!r}; max abs err={max_error:.3g}')


if __name__ == '__main__':
    main()
