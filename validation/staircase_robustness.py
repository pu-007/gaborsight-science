"""Independent recombination of examples/staircase_robustness.

Recomputes the Weibull curve, deterministic observer, staircase sessions,
ensemble statistics and baseline convergence trajectories in standard Python
without importing MoonBit code.
"""
import math
import sys

OBSERVER_VERSION = 'observer-weibull-minstd-v1'
STAIRCASE_VERSION = 'staircase-session-v1'
HEADER = f'staircase-robustness-v1 {OBSERVER_VERSION} {STAIRCASE_VERSION}'
MOD = 2147483647
SEEDS = 200
ACCURACY = 0.7937005259840998

CURVES = [
    ('baseline', 0.4, 2.0, 0.5, 0.02),
    ('threshold-low', 0.25, 2.0, 0.5, 0.02),
    ('threshold-high', 0.65, 2.0, 0.5, 0.02),
    ('threshold-extreme', 0.95, 2.0, 0.5, 0.02),
    ('guess-4afc', 0.4, 2.0, 0.25, 0.02),
    ('lapse-high', 0.4, 2.0, 0.5, 0.1),
    ('slope-shallow', 0.4, 1.2, 0.5, 0.02),
    ('slope-steep', 0.4, 4.0, 0.5, 0.02),
]

CONFIGS = [
    ('lab-short-linear', dict(
        start=0.4, min=0.1, max=0.9, domain='linear',
        decrease=0.1, increase=0.1, target_reversals=2,
        max_valid_trials=12, discard_initial_reversals=0,
        min_used_reversals=2)),
    ('lab-short-geometric', dict(
        start=0.4, min=0.1, max=0.9, domain='geometric',
        decrease=0.5, increase=2.0, target_reversals=2,
        max_valid_trials=12, discard_initial_reversals=0,
        min_used_reversals=2)),
    ('research-linear-30', dict(
        start=0.4, min=0.1, max=0.9, domain='linear',
        decrease=0.05, increase=0.05, target_reversals=4,
        max_valid_trials=30, discard_initial_reversals=1,
        min_used_reversals=3)),
    ('research-linear-60', dict(
        start=0.4, min=0.1, max=0.9, domain='linear',
        decrease=0.025, increase=0.025, target_reversals=6,
        max_valid_trials=60, discard_initial_reversals=1,
        min_used_reversals=5)),
]


def probability(level, curve):
    threshold, slope, guess, lapse = curve
    ratio = level / threshold
    z = ratio ** slope
    return guess + (1.0 - guess - lapse) * (1.0 - math.exp(-z))


def level_for_accuracy(accuracy, curve):
    threshold, slope, guess, lapse = curve
    span = 1.0 - guess - lapse
    fraction = (accuracy - guess) / span
    base = -math.log1p(-fraction)
    return threshold * (base ** (1.0 / slope))


def next_state(state):
    return (48271 * state) % MOD


def observe(state, level, curve):
    p = probability(level, curve)
    after = next_state(state)
    uniform = (after - 1) / 2147483646.0
    correct = uniform < p
    return after, dict(
        level=level, probability=p, uniform=uniform, correct=correct,
        state_before=state, state_after=after,
    )


def simulate_config(config, curve, seed):
    state = seed
    level = config['start']
    streak = 0
    direction = None
    valid = bound_hits = 0
    reversals = []
    stop = None
    rows = []
    index = 1
    while stop is None:
        before = level
        state, response = observe(state, before, curve)
        valid += 1
        if response['correct']:
            if streak < 2:
                step, streak = 'Hold', streak + 1
            else:
                step, streak = 'Decrease', 0
        else:
            step, streak = 'Increase', 0
        after, moved, reversal = before, False, False
        if step != 'Hold':
            if config['domain'] == 'geometric':
                raw = before * (
                    config['decrease'] if step == 'Decrease'
                    else config['increase'])
            else:
                raw = before - (
                    config['decrease'] if step == 'Decrease'
                    else -config['increase'])
            hits_bound = raw <= config['min'] or raw >= config['max']
            if raw <= config['min']:
                after = config['min']
            elif raw >= config['max']:
                after = config['max']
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
        if len(reversals) >= config['target_reversals']:
            stop = 'ReversalTarget'
        elif valid >= config['max_valid_trials']:
            stop = 'ValidTrialLimit'
        rows.append(dict(
            index=index, level_before=before,
            probability=response['probability'], uniform=response['uniform'],
            correct=response['correct'], step=step, level_after=after,
            moved=moved, reversal=reversal,
            state_before=response['state_before'],
            state_after=response['state_after'],
        ))
        index += 1
        level = after
    discarded = config['discard_initial_reversals']
    used = max(0, len(reversals) - discarded)
    threshold = spread = None
    if valid == 0:
        reason = 'NoValidResponses'
    elif stop is None:
        reason = 'NotStopped'
    elif bound_hits >= valid - valid // 2:
        reason = 'BoundDominated'
    elif used < config['min_used_reversals']:
        reason = 'InsufficientReversals'
    else:
        logs = [math.log10(value) for value in reversals[discarded:]]
        mean = sum(logs) / len(logs)
        threshold = 10 ** mean
        if len(logs) >= 2:
            spread = math.sqrt(
                sum((value - mean) ** 2 for value in logs) / (len(logs) - 1))
        reason = 'Estimated'
    return rows, dict(
        reason=reason, threshold=threshold, log10_sd=spread, valid=valid,
        reversals=len(reversals), used=used, bound_hits=bound_hits, stop=stop,
    )


def ensemble_expected(curve, config):
    target = level_for_accuracy(ACCURACY, curve)
    thresholds = []
    log10_sds = []
    estimated = valid_total = reversal_total = bound_total = 0
    reasons = {
        'NoValidResponses': 0, 'NotStopped': 0,
        'InsufficientReversals': 0, 'BoundDominated': 0,
        'UnrepresentableThreshold': 0,
    }
    reversal_stops = valid_limit_stops = 0
    for seed in range(1, SEEDS + 1):
        _, summary = simulate_config(config, curve, seed)
        valid_total += summary['valid']
        reversal_total += summary['reversals']
        bound_total += summary['bound_hits']
        if summary['stop'] == 'ReversalTarget':
            reversal_stops += 1
        elif summary['stop'] == 'ValidTrialLimit':
            valid_limit_stops += 1
        if summary['reason'] == 'Estimated':
            estimated += 1
            thresholds.append(summary['threshold'])
            if summary['log10_sd'] is not None:
                log10_sds.append(summary['log10_sd'])
        else:
            reasons[summary['reason']] += 1
    count = len(thresholds)
    mean = sum(thresholds) / count if count else 0.0
    variance = (
        sum((value - mean) ** 2 for value in thresholds) / (count - 1)
        if count > 1 else 0.0
    )
    rmse = (
        math.sqrt(sum((value - target) ** 2 for value in thresholds) / count)
        if count else 0.0
    )
    return dict(
        seeds=SEEDS, target=target, estimated=estimated,
        estimated_rate=estimated / SEEDS,
        no_valid_responses=reasons['NoValidResponses'],
        not_stopped=reasons['NotStopped'],
        insufficient_reversals=reasons['InsufficientReversals'],
        bound_dominated=reasons['BoundDominated'],
        unrepresentable_threshold=reasons['UnrepresentableThreshold'],
        mean_threshold=mean, bias=mean - target, variance=variance, rmse=rmse,
        mean_log10_sd=sum(log10_sds) / len(log10_sds) if log10_sds else 0.0,
        mean_valid_trials=valid_total / SEEDS,
        mean_reversals=reversal_total / SEEDS,
        bound_hit_rate=bound_total / valid_total if valid_total else 0.0,
        reversal_stops=reversal_stops,
        valid_limit_stops=valid_limit_stops,
    )


def trajectory_expected(curve, config):
    target = level_for_accuracy(ACCURACY, curve)
    max_trials = config['max_valid_trials']
    levels = [[] for _ in range(max_trials)]
    for seed in range(1, SEEDS + 1):
        rows, _ = simulate_config(config, curve, seed)
        for index, row in enumerate(rows):
            if index < max_trials:
                levels[index].append(row['level_after'])
    output = []
    for index, values in enumerate(levels):
        if not values:
            continue
        output.append(dict(
            trial=index + 1, n=len(values),
            mean_level=sum(values) / len(values),
            mean_abs_log10_error=sum(
                abs(math.log10(value / target)) for value in values
            ) / len(values),
        ))
    return output


def parse_fields(line, kind, expected_count):
    tokens = line.split()
    if len(tokens) != expected_count or tokens[0] != kind:
        raise SystemExit(f'invalid {kind} line: {line[:200]}')
    return dict(token.split('=', 1) for token in tokens[1:])


def close(actual, expected, label):
    if not math.isfinite(actual) or abs(actual - expected) > 1.0e-9 * max(
            1.0, abs(expected)):
        raise SystemExit(f'{label}: expected {expected!r}, got {actual!r}')


def curve_fields(name, threshold, slope, guess, lapse):
    curve = (threshold, slope, guess, lapse)
    return {
        'label': name, 'threshold': threshold, 'slope': slope,
        'guess': guess, 'lapse': lapse,
        'target': level_for_accuracy(ACCURACY, curve),
    }


def config_fields(name, config):
    fields = {
        'label': name, 'start': config['start'], 'min': config['min'],
        'max': config['max'], 'domain': config['domain'],
        'target_reversals': config['target_reversals'],
        'max_valid_trials': config['max_valid_trials'],
        'discard_initial_reversals': config['discard_initial_reversals'],
        'min_used_reversals': config['min_used_reversals'],
    }
    if config['domain'] == 'linear':
        fields['decrease_step'] = config['decrease']
        fields['increase_step'] = config['increase']
    else:
        fields['decrease_ratio'] = config['decrease']
        fields['increase_ratio'] = config['increase']
    return fields


def main():
    lines = sys.stdin.read().splitlines()
    if not lines or lines[0] != HEADER:
        raise SystemExit('header mismatch')
    index = 1

    def take():
        nonlocal index
        if index >= len(lines):
            raise SystemExit('missing output line')
        line = lines[index]
        index += 1
        return line

    for name, threshold, slope, guess, lapse in CURVES:
        observed = parse_fields(take(), 'curve', 7)
        expected = curve_fields(name, threshold, slope, guess, lapse)
        if set(observed) != set(expected):
            raise SystemExit(f'curve keys mismatch: {name}')
        if observed['label'] != name:
            raise SystemExit(f'curve label mismatch: {observed["label"]}')
        for key in ('threshold', 'slope', 'guess', 'lapse', 'target'):
            close(float(observed[key]), float(expected[key]),
                  f'curve {name}.{key}')

    for name, config in CONFIGS:
        observed = parse_fields(take(), 'config', 12)
        expected = config_fields(name, config)
        if set(observed) != set(expected):
            raise SystemExit(f'config keys mismatch: {name}: {observed}')
        if observed['label'] != name or observed['domain'] != config['domain']:
            raise SystemExit(f'config label/domain mismatch: {name}')
        for key in expected:
            if key in ('label', 'domain'):
                continue
            if key in ('target_reversals', 'max_valid_trials',
                       'discard_initial_reversals', 'min_used_reversals'):
                if int(observed[key]) != int(expected[key]):
                    raise SystemExit(f'config {name}.{key} mismatch')
            else:
                close(float(observed[key]), float(expected[key]),
                      f'config {name}.{key}')

    for curve_name, threshold, slope, guess, lapse in CURVES:
        curve = (threshold, slope, guess, lapse)
        for config_name, config in CONFIGS:
            observed = parse_fields(take(), 'ensemble', 22)
            expected = ensemble_expected(curve, config)
            expected_keys = {
                'curve', 'config', 'seeds', 'target', 'estimated',
                'estimated_rate', 'no_valid_responses', 'not_stopped',
                'insufficient_reversals', 'bound_dominated',
                'unrepresentable_threshold', 'mean_threshold', 'bias',
                'variance', 'rmse', 'mean_log10_sd', 'mean_valid_trials',
                'mean_reversals', 'bound_hit_rate', 'reversal_stops',
                'valid_limit_stops',
            }
            if set(observed) != expected_keys:
                raise SystemExit(f'ensemble keys mismatch: {curve_name}/{config_name}')
            if observed['curve'] != curve_name or observed['config'] != config_name:
                raise SystemExit('ensemble label mismatch')
            for key in ('seeds', 'estimated', 'no_valid_responses',
                        'not_stopped', 'insufficient_reversals',
                        'bound_dominated', 'unrepresentable_threshold',
                        'reversal_stops', 'valid_limit_stops'):
                if int(observed[key]) != expected[key]:
                    raise SystemExit(
                        f'ensemble {curve_name}/{config_name} {key} mismatch')
            for key in ('target', 'estimated_rate', 'mean_threshold', 'bias',
                        'variance', 'rmse', 'mean_log10_sd',
                        'mean_valid_trials', 'mean_reversals',
                        'bound_hit_rate'):
                close(float(observed[key]), expected[key],
                      f'ensemble {curve_name}/{config_name}.{key}')

    baseline = (CURVES[0][1], CURVES[0][2], CURVES[0][3], CURVES[0][4])
    trajectory_count = 0
    for config_name, config in CONFIGS:
        expected_rows = trajectory_expected(baseline, config)
        for expected in expected_rows:
            observed = parse_fields(take(), 'trajectory', 7)
            if observed['curve'] != 'baseline' or observed['config'] != config_name:
                raise SystemExit('trajectory label mismatch')
            if int(observed['trial']) != expected['trial']:
                raise SystemExit('trajectory trial mismatch')
            if int(observed['n']) != expected['n']:
                raise SystemExit('trajectory count mismatch')
            close(float(observed['mean_level']), expected['mean_level'],
                  f'trajectory {config_name} trial {expected["trial"]} mean_level')
            close(float(observed['mean_abs_log10_error']),
                  expected['mean_abs_log10_error'],
                  f'trajectory {config_name} trial {expected["trial"]} error')
            trajectory_count += 1
    if index != len(lines):
        raise SystemExit('trailing output')
    print(
        f'{len(CURVES) * len(CONFIGS)} ensembles ({SEEDS} seeds each) and '
        f'{trajectory_count} trajectory rows match independent Python replay'
    )


if __name__ == '__main__':
    main()
