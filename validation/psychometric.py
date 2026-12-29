"""Independent reference for examples/psychometric.

Recomputes the Weibull curve, deterministic observer PRNG, linear staircase
simulation, estimate, synthetic observations and the deterministic grid/pattern
maximum-likelihood fit without importing MoonBit code.
"""

import math
import sys

OBSERVER_VERSION = 'observer-weibull-minstd-v1'
FIT_VERSION = 'weibull-fit-grid-v1'
MOD = 2147483647
CURVE = dict(threshold=0.4, slope=2.0, guess_rate=0.5, lapse_rate=0.02)
LEVELS = [0.0, 0.1, 0.2, 0.4, 0.6, 0.8, 1.0]
ACCURACIES = [0.6, 0.75, 0.9, 0.95]
CONFIG = dict(
    start=0.5, min=0.1, max=0.9, domain='linear', decrease_step=0.1,
    increase_step=0.1, target_reversals=2, max_valid_trials=12,
    discard_initial_reversals=0, min_used_reversals=2,
)
FIT_LEVELS = [0.1, 0.2, 0.3, 0.4, 0.5, 0.6, 0.8, 1.0]
FIT_CONFIG = dict(
    guess_rate=0.5, lapse_rate=0.02, threshold_min=0.1, threshold_max=1.0,
    slope_min=0.5, slope_max=4.0,
)
ENSEMBLE_SEEDS = 200
ENSEMBLES = [
    ('linear-base', CONFIG),
    ('linear-fine', dict(
        start=0.5, min=0.1, max=0.9, domain='linear', decrease_step=0.05,
        increase_step=0.05, target_reversals=2, max_valid_trials=24,
        discard_initial_reversals=0, min_used_reversals=2)),
    ('linear-start03-rev3', dict(
        start=0.3, min=0.1, max=0.9, domain='linear', decrease_step=0.1,
        increase_step=0.1, target_reversals=3, max_valid_trials=18,
        discard_initial_reversals=0, min_used_reversals=3)),
    ('geometric', dict(
        start=0.5, min=0.1, max=0.9, domain='geometric',
        decrease_ratio=0.8, increase_ratio=1.25, target_reversals=2,
        max_valid_trials=24, discard_initial_reversals=0,
        min_used_reversals=2)),
]
TOLERANCE = 1e-12
FIT_TOLERANCE = 1e-7
ENSEMBLE_TOLERANCE = 1e-9


def probability(level, curve=CURVE):
    ratio = level / curve['threshold']
    z = ratio ** curve['slope']
    return curve['guess_rate'] + (
        1.0 - curve['guess_rate'] - curve['lapse_rate']) * (1.0 - math.exp(-z))


def level_for_accuracy(accuracy, curve=CURVE):
    span = 1.0 - curve['guess_rate'] - curve['lapse_rate']
    fraction = (accuracy - curve['guess_rate']) / span
    base = -math.log1p(-fraction)
    return curve['threshold'] * (base ** (1.0 / curve['slope']))


def next_state(state):
    return (48271 * state) % MOD


def observe(state, level):
    p = probability(level)
    after = next_state(state)
    uniform = (after - 1) / 2147483646.0
    return after, dict(
        level=level, probability=p, uniform=uniform, correct=uniform < p,
        state_before=state, state_after=after,
    )


def simulate_config(config, seed):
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
        state, response = observe(state, before)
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
                ratio = (config['decrease_ratio'] if step == 'Decrease'
                         else config['increase_ratio'])
                raw = before * ratio
            else:
                delta = (config['decrease_step'] if step == 'Decrease'
                         else config['increase_step'])
                raw = before - delta if step == 'Decrease' else before + delta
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
            spread = math.sqrt(sum((v - mean) ** 2 for v in logs) / (len(logs) - 1))
        reason = 'Estimated'
    return rows, dict(
        reason=reason, threshold=threshold, log10_sd=spread, valid=valid,
        reversals=len(reversals), used=used, bound_hits=bound_hits, stop=stop,
    )


def simulate():
    return simulate_config(CONFIG, 12345)


def ensemble_expected(config, seeds):
    target = level_for_accuracy(0.75)
    thresholds = []
    log10_sds = []
    estimated = bound_hits = valid = reversal_stops = valid_limit_stops = 0
    for seed in range(1, seeds + 1):
        _, summary = simulate_config(config, seed)
        valid += summary['valid']
        bound_hits += summary['bound_hits']
        if summary['stop'] == 'ReversalTarget':
            reversal_stops += 1
        elif summary['stop'] == 'ValidTrialLimit':
            valid_limit_stops += 1
        if summary['reason'] == 'Estimated':
            estimated += 1
            thresholds.append(summary['threshold'])
            if summary['log10_sd'] is not None:
                log10_sds.append(summary['log10_sd'])
    count = len(thresholds)
    mean = sum(thresholds) / count if count else 0.0
    if count > 1:
        sd = math.sqrt(sum((v - mean) ** 2 for v in thresholds) / (count - 1))
    else:
        sd = 0.0
    return dict(
        seeds=seeds, target=target, estimated=estimated,
        mean_threshold=mean, bias=mean - target, sd_threshold=sd,
        mean_log10_sd=sum(log10_sds) / len(log10_sds) if log10_sds else 0.0,
        bound_hit_rate=bound_hits / valid if valid else 0.0,
        mean_valid=valid / seeds, reversal_stops=reversal_stops,
        valid_limit_stops=valid_limit_stops,
    )


def observations():
    state = 12345
    rows = []
    for level in FIT_LEVELS:
        for _ in range(24):
            state, response = observe(state, level)
            rows.append(response)
    return rows


def log_likelihood(rows, threshold, slope):
    if threshold <= 0 or slope <= 0:
        return None
    curve = dict(threshold=threshold, slope=slope, **{
        k: FIT_CONFIG[k] for k in ('guess_rate', 'lapse_rate')})
    total = 0.0
    for row in rows:
        p = probability(row['level'], curve)
        q = p if row['correct'] else 1.0 - p
        safe = min(max(q, 1e-15), 1.0 - 1e-15)
        total += math.log(safe)
        if not math.isfinite(total):
            return None
    return total


def fit(rows):
    low_t = math.log10(FIT_CONFIG['threshold_min'])
    high_t = math.log10(FIT_CONFIG['threshold_max'])
    low_s = math.log10(FIT_CONFIG['slope_min'])
    high_s = math.log10(FIT_CONFIG['slope_max'])
    t_points, s_points = 33, 17
    best = None
    evaluations = 0
    for ti in range(t_points):
        t = low_t + (high_t - low_t) * ti / (t_points - 1)
        for si in range(s_points):
            s = low_s + (high_s - low_s) * si / (s_points - 1)
            value = log_likelihood(rows, 10 ** t, 10 ** s)
            evaluations += 1
            if value is not None and (best is None or value > best[2]):
                best = (t, s, value)
    if best is None:
        raise ValueError('no finite likelihood')
    t, s, value = best
    step_t = (high_t - low_t) / ((t_points - 1) * 2.0)
    step_s = (high_s - low_s) / ((s_points - 1) * 2.0)
    rounds = 0
    while rounds < 256 and (step_t > 1e-10 or step_s > 1e-10):
        rounds += 1
        improved = False
        for ct, cs in (
            (t - step_t, s), (t + step_t, s), (t, s - step_s), (t, s + step_s),
            (t - step_t, s - step_s), (t - step_t, s + step_s),
            (t + step_t, s - step_s), (t + step_t, s + step_s),
        ):
            ct = min(max(ct, low_t), high_t)
            cs = min(max(cs, low_s), high_s)
            candidate = log_likelihood(rows, 10 ** ct, 10 ** cs)
            evaluations += 1
            if candidate is not None and candidate > value:
                t, s, value = ct, cs, candidate
                improved = True
        if not improved:
            step_t *= 0.5
            step_s *= 0.5
    at_boundary = (
        abs(t - low_t) <= 1e-9 or abs(t - high_t) <= 1e-9 or
        abs(s - low_s) <= 1e-9 or abs(s - high_s) <= 1e-9)
    return 10 ** t, 10 ** s, value, evaluations, at_boundary


def close(actual, expected, where, tolerance=TOLERANCE):
    if not math.isfinite(actual) or abs(actual - expected) > tolerance:
        sys.exit(f'{where}: expected {expected!r}, got {actual!r}')
    return abs(actual - expected)


def main():
    lines = sys.stdin.read().strip().splitlines()
    expected_rows, expected_estimate = simulate()
    index = 0

    def take():
        nonlocal index
        if index >= len(lines):
            sys.exit('missing output line')
        line = lines[index]
        index += 1
        return line

    if take() != f'{OBSERVER_VERSION} {FIT_VERSION}':
        sys.exit('version mismatch')
    header = take().split()
    if header[0] != 'curve' or len(header) != 5:
        sys.exit('invalid curve line')
    curve = dict(field.split('=', 1) for field in header[1:])
    for key, value in CURVE.items():
        close(float(curve[key]), value, f'curve {key}')

    max_error = 0.0
    for level in LEVELS:
        fields = take().split()
        if fields[0] != 'probability' or len(fields) != 3:
            sys.exit('invalid probability line')
        close(float(fields[1]), level, 'probability level')
        max_error = max(max_error, close(
            float(fields[2]), probability(level), f'probability {level}'))
    for accuracy in ACCURACIES:
        fields = take().split()
        if fields[0] != 'accuracy' or len(fields) != 3:
            sys.exit('invalid accuracy line')
        close(float(fields[1]), accuracy, 'accuracy input')
        max_error = max(max_error, close(
            float(fields[2]), level_for_accuracy(accuracy),
            f'level_for_accuracy {accuracy}'))
    sim_fields = take().split()
    if sim_fields[0] != 'sim' or len(sim_fields) != 12:
        sys.exit(f'invalid sim line: {sim_fields}')
    sim = dict(field.split('=', 1) for field in sim_fields[1:])
    if (int(sim['seed']), sim['domain'], float(sim['start']), float(sim['min']),
            float(sim['max']), float(sim['decrease_step']),
            float(sim['increase_step']), int(sim['target_reversals']),
            int(sim['max_valid_trials']), int(sim['discard_initial_reversals']),
            int(sim['min_used_reversals'])) != (
            12345, 'linear', CONFIG['start'], CONFIG['min'], CONFIG['max'],
            CONFIG['decrease_step'], CONFIG['increase_step'],
            CONFIG['target_reversals'], CONFIG['max_valid_trials'],
            CONFIG['discard_initial_reversals'], CONFIG['min_used_reversals']):
        sys.exit(f'sim config differs: {sim}')
    if take() != ('trial\tindex\tlevel_before\tprobability\tuniform\tcorrect\t'
                  'step\tlevel_after\tmoved\treversal\tstate_before\tstate_after'):
        sys.exit('invalid trial table header')
    for expected in expected_rows:
        fields = take().split('\t')
        if len(fields) != 11:
            sys.exit(f'invalid trial line: {fields}')
        values = dict(zip(
            ('index', 'level_before', 'probability', 'uniform', 'correct',
             'step', 'level_after', 'moved', 'reversal', 'state_before',
             'state_after'), fields, strict=True))
        if int(values['index']) != expected['index']:
            sys.exit('trial index mismatch')
        if values['step'] != expected['step']:
            sys.exit('trial step mismatch')
        if (values['correct'] == 'true') != expected['correct']:
            sys.exit('trial correct mismatch')
        if (values['moved'] == 'true') != expected['moved']:
            sys.exit('trial moved mismatch')
        if (values['reversal'] == 'true') != expected['reversal']:
            sys.exit('trial reversal mismatch')
        for key in ('level_before', 'probability', 'uniform', 'level_after'):
            max_error = max(max_error, close(
                float(values[key]), expected[key], f'trial {key}'))
        for key in ('state_before', 'state_after'):
            if int(values[key]) != expected[key]:
                sys.exit(f'trial {key} mismatch')
    estimate_fields = take().split()
    if estimate_fields[0] != 'estimate' or len(estimate_fields) != 9:
        sys.exit(f'invalid estimate line: {estimate_fields}')
    estimate = dict(field.split('=', 1) for field in estimate_fields[1:])
    if estimate['reason'] != expected_estimate['reason']:
        sys.exit('estimate reason mismatch')
    if estimate['stop'] != expected_estimate['stop']:
        sys.exit('estimate stop mismatch')
    for key in ('threshold', 'log10_sd'):
        if expected_estimate[key] is None:
            if estimate[key] != 'none':
                sys.exit(f'{key} should be none')
        else:
            max_error = max(max_error, close(
                float(estimate[key]), expected_estimate[key], key))
    for key in ('valid', 'reversals', 'used', 'bound_hits'):
        if int(estimate[key]) != expected_estimate[key]:
            sys.exit(f'estimate {key} mismatch')
    expected_obs = observations()
    if take() != 'obs level correct probability uniform':
        sys.exit('invalid obs header')
    for expected in expected_obs:
        fields = take().split()
        if fields[0] != 'obs' or len(fields) != 5:
            sys.exit('invalid obs line')
        close(float(fields[1]), expected['level'], 'obs level')
        if (fields[2] == 'true') != expected['correct']:
            sys.exit('obs correct mismatch')
        max_error = max(max_error, close(
            float(fields[3]), expected['probability'], 'obs probability'))
        max_error = max(max_error, close(
            float(fields[4]), expected['uniform'], 'obs uniform'))
    fit_fields = take().split()
    if fit_fields[0] != 'fit' or len(fit_fields) != 8:
        sys.exit(f'invalid fit line: {fit_fields}')
    observed_fit = dict(field.split('=', 1) for field in fit_fields[1:])
    threshold, slope, log_like, evaluations, at_boundary = fit(expected_obs)
    close(float(observed_fit['threshold']), threshold, 'fit threshold', FIT_TOLERANCE)
    close(float(observed_fit['slope']), slope, 'fit slope', FIT_TOLERANCE)
    close(float(observed_fit['log_likelihood']), log_like, 'fit log likelihood', FIT_TOLERANCE)
    close(float(observed_fit['guess_rate']), FIT_CONFIG['guess_rate'], 'fit guess')
    close(float(observed_fit['lapse_rate']), FIT_CONFIG['lapse_rate'], 'fit lapse')
    if int(observed_fit['evaluations']) != evaluations:
        sys.exit(f"fit evaluations {observed_fit['evaluations']} != {evaluations}")
    if (observed_fit['at_boundary'] == 'true') != at_boundary:
        sys.exit('fit boundary flag mismatch')
    for label, config in ENSEMBLES:
        fields = take().split()
        if fields[0] != 'ensemble' or len(fields) != 13:
            sys.exit(f'invalid ensemble line: {fields}')
        observed = dict(field.split('=', 1) for field in fields[1:])
        if observed['label'] != label:
            sys.exit(f'ensemble label mismatch: {observed["label"]}')
        expected = ensemble_expected(config, ENSEMBLE_SEEDS)
        for key in ('seeds', 'estimated', 'reversal_stops', 'valid_limit_stops'):
            if int(observed[key]) != expected[key]:
                sys.exit(f'ensemble {label} {key} mismatch')
        for key in ('target', 'mean_threshold', 'bias', 'sd_threshold',
                    'mean_log10_sd', 'bound_hit_rate', 'mean_valid'):
            max_error = max(max_error, close(
                float(observed[key]), expected[key],
                f'ensemble {label} {key}', ENSEMBLE_TOLERANCE))
    if index != len(lines):
        sys.exit('trailing output')
    print(
        f'{len(expected_rows)} simulated trials, {len(expected_obs)} observations; '
        f'estimate={expected_estimate["reason"]} threshold={expected_estimate["threshold"]!r}; '
        f'fit threshold={threshold:.12g} slope={slope:.12g} evaluations={evaluations}; '
        f'max abs err={max_error:.3g}')


if __name__ == '__main__':
    main()
