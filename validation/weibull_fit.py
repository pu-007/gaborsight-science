"""Shared independent Python reference for the Weibull observer and fit.

This module mirrors the documented formulas (observer/README.md and
fit/README.md) using only the Python standard library. It never imports
MoonBit code and is reused by the tutorial validators.
"""

import math

MOD = 2147483647
MIN_PROB = 1e-15


def probability(level, threshold, slope, guess_rate, lapse_rate):
    ratio = level / threshold
    z = ratio ** slope
    return guess_rate + (1.0 - guess_rate - lapse_rate) * (
        1.0 - math.exp(-z)
    )


def level_for_accuracy(accuracy, threshold, slope, guess_rate, lapse_rate):
    if not (guess_rate < accuracy < 1.0 - lapse_rate):
        return None
    span = 1.0 - guess_rate - lapse_rate
    fraction = (accuracy - guess_rate) / span
    base = -math.log1p(-fraction)
    return threshold * (base ** (1.0 / slope))


def next_state(state):
    return (48271 * state) % MOD


def observe(state, level, threshold, slope, guess_rate, lapse_rate):
    p = probability(level, threshold, slope, guess_rate, lapse_rate)
    after = next_state(state)
    uniform = (after - 1) / 2147483646.0
    return after, {
        "level": level,
        "probability": p,
        "uniform": uniform,
        "correct": uniform < p,
        "state_before": state,
        "state_after": after,
    }


def log_likelihood(observations, threshold, slope, guess_rate, lapse_rate):
    if threshold <= 0 or slope <= 0:
        return None
    total = 0.0
    for level, correct in observations:
        p = probability(level, threshold, slope, guess_rate, lapse_rate)
        q = p if correct else 1.0 - p
        safe = min(max(q, MIN_PROB), 1.0 - MIN_PROB)
        total += math.log(safe)
        if not math.isfinite(total):
            return None
    return total


def fit_weibull(observations, config):
    """Return (threshold, slope, log_likelihood, evaluations, at_boundary)."""
    guess = config["guess_rate"]
    lapse = config["lapse_rate"]
    low_t = math.log10(config["threshold_min"])
    high_t = math.log10(config["threshold_max"])
    low_s = math.log10(config["slope_min"])
    high_s = math.log10(config["slope_max"])
    t_points, s_points = 33, 17
    best = None
    evaluations = 0
    for ti in range(t_points):
        t = low_t + (high_t - low_t) * ti / (t_points - 1)
        for si in range(s_points):
            s = low_s + (high_s - low_s) * si / (s_points - 1)
            value = log_likelihood(
                observations, 10 ** t, 10 ** s, guess, lapse
            )
            evaluations += 1
            if value is not None and (best is None or value > best[2]):
                best = (t, s, value)
    if best is None:
        raise ValueError("no finite likelihood")
    t, s, value = best
    step_t = (high_t - low_t) / ((t_points - 1) * 2.0)
    step_s = (high_s - low_s) / ((s_points - 1) * 2.0)
    rounds = 0
    while rounds < 256 and (step_t > 1e-10 or step_s > 1e-10):
        rounds += 1
        improved = False
        for ct, cs in (
            (t - step_t, s),
            (t + step_t, s),
            (t, s - step_s),
            (t, s + step_s),
            (t - step_t, s - step_s),
            (t - step_t, s + step_s),
            (t + step_t, s - step_s),
            (t + step_t, s + step_s),
        ):
            ct = min(max(ct, low_t), high_t)
            cs = min(max(cs, low_s), high_s)
            candidate = log_likelihood(
                observations, 10 ** ct, 10 ** cs, guess, lapse
            )
            evaluations += 1
            if candidate is not None and candidate > value:
                t, s, value = ct, cs, candidate
                improved = True
        if not improved:
            step_t *= 0.5
            step_s *= 0.5
    at_boundary = (
        abs(t - low_t) <= 1e-9
        or abs(t - high_t) <= 1e-9
        or abs(s - low_s) <= 1e-9
        or abs(s - high_s) <= 1e-9
    )
    return 10 ** t, 10 ** s, value, evaluations, at_boundary
