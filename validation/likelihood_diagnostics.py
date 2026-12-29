"""Independent reference for examples/likelihood_diagnostics.

Recomputes the fixed synthetic dataset, deterministic Weibull fit, profile
likelihood grids, goodness-of-fit statistics and parametric bootstrap.
"""

import math
import sys

from weibull_fit import fit_weibull, log_likelihood, observe, probability

HEADER = (
    "likelihood-diagnostics-v1 observer-weibull-minstd-v1 weibull-fit-grid-v1"
)
LEVELS = [0.1, 0.2, 0.25, 0.3, 0.4, 0.5, 0.65, 0.8]
TRIALS = 20
SEED = 4242
BOOTSTRAP = 24
BOOTSTRAP_BASE = 5000
TRUTH = (0.4, 2.0, 0.5, 0.02)
FIT_CONFIG = {
    "guess_rate": 0.5,
    "lapse_rate": 0.02,
    "threshold_min": 0.05,
    "threshold_max": 2.0,
    "slope_min": 0.25,
    "slope_max": 8.0,
}
CHI2_95 = 3.841458820694124
THRESHOLD_GRID = [0.15 + i * 0.005 for i in range(101)]
SLOPE_GRID = [0.4 + i * 0.05 for i in range(53)]
TOLERANCE = 1e-9
FIT_TOLERANCE = 1e-7


def close(actual, expected, where, tolerance=TOLERANCE):
    if not math.isfinite(actual) or abs(actual - expected) > tolerance:
        sys.exit(f"{where}: expected {expected!r}, got {actual!r}")
    return abs(actual - expected)


def sample(state_seed, curve):
    state = state_seed
    observations = []
    for level in LEVELS:
        for _ in range(TRIALS):
            state, row = observe(state, level, *curve)
            observations.append((level, row["correct"]))
    return observations, state


def parse_line(line, kind, count):
    fields = line.split()
    if not fields or fields[0] != kind or len(fields) != count:
        sys.exit(f"invalid {kind} line: {line!r}")
    return dict(field.split("=", 1) for field in fields[1:])


def main():
    lines = sys.stdin.read().strip().splitlines()
    if not lines or lines[0] != HEADER:
        sys.exit("header mismatch")
    index = 1
    config_line = parse_line(lines[index], "config", 10)
    index += 1
    if int(config_line["seed"]) != SEED:
        sys.exit("seed mismatch")
    observations, final_state = sample(SEED, TRUTH)
    obs_line = parse_line(lines[index], "observations", 3)
    index += 1
    if int(obs_line["count"]) != len(observations):
        sys.exit("observation count mismatch")
    if int(obs_line["final_state"]) != final_state:
        sys.exit("final state mismatch")
    fit_fields = parse_line(lines[index], "fit", 8)
    index += 1
    threshold, slope, log_like, evaluations, at_boundary = fit_weibull(
        observations, FIT_CONFIG
    )
    max_error = 0.0
    max_error = max(
        max_error,
        close(float(fit_fields["threshold"]), threshold, "fit threshold", FIT_TOLERANCE),
        close(float(fit_fields["slope"]), slope, "fit slope", FIT_TOLERANCE),
        close(float(fit_fields["log_likelihood"]), log_like, "fit logL", FIT_TOLERANCE),
    )
    if int(fit_fields["evaluations"]) != evaluations:
        sys.exit("fit evaluations mismatch")
    if (fit_fields["at_boundary"] == "true") != at_boundary:
        sys.exit("fit boundary mismatch")
    check_line = parse_line(lines[index], "check", 4)
    index += 1
    recomputed = log_likelihood(
        observations, threshold, slope, FIT_CONFIG["guess_rate"], FIT_CONFIG["lapse_rate"]
    )
    max_error = max(
        max_error,
        close(float(check_line["log_likelihood_mle"]), recomputed, "recomputed logL"),
        close(float(check_line["fit_log_likelihood"]), log_like, "fit logL copy"),
    )
    close(float(check_line["abs_delta"]), abs(recomputed - log_like), "abs delta", FIT_TOLERANCE)
    for i, level in enumerate(LEVELS):
        row = parse_line(lines[index], "level_table", 6)
        index += 1
        chunk = observations[i * TRIALS:(i + 1) * TRIALS]
        correct = sum(1 for _, value in chunk if value)
        close(float(row["level"]), level, "level_table level")
        if int(row["trials"]) != TRIALS or int(row["correct"]) != correct:
            sys.exit("level_table counts mismatch")
        max_error = max(
            max_error,
            close(float(row["proportion"]), correct / TRIALS, "proportion"),
            close(
                float(row["fitted_probability"]),
                probability(
                    level, threshold, slope, FIT_CONFIG["guess_rate"],
                    FIT_CONFIG["lapse_rate"],
                ),
                "fitted probability",
            ),
        )
    mle = log_likelihood(
        observations, threshold, slope, FIT_CONFIG["guess_rate"], FIT_CONFIG["lapse_rate"]
    )

    def profile(parameter, values):
        nonlocal index, max_error
        inside_low = None
        inside_high = None
        for value in values:
            row = parse_line(lines[index], "profile", 6)
            index += 1
            close(float(row["value"]), value, f"{parameter} profile value")
            if parameter == "threshold":
                ll = log_likelihood(
                    observations, value, slope,
                    FIT_CONFIG["guess_rate"], FIT_CONFIG["lapse_rate"],
                )
            else:
                ll = log_likelihood(
                    observations, threshold, value,
                    FIT_CONFIG["guess_rate"], FIT_CONFIG["lapse_rate"],
                )
            deviance = 2.0 * (mle - ll)
            inside = deviance <= CHI2_95
            if inside:
                if inside_low is None:
                    inside_low = value
                inside_high = value
            max_error = max(
                max_error,
                close(float(row["log_likelihood"]), ll, f"{parameter} profile ll"),
                close(float(row["deviance"]), deviance, f"{parameter} profile dev"),
            )
            if (row["inside95"] == "true") != inside:
                sys.exit(f"{parameter} inside95 mismatch")
        summary = parse_line(lines[index], "profile95", 6)
        index += 1
        if summary["parameter"] != parameter:
            sys.exit("profile95 parameter mismatch")
        expected_low = "none" if inside_low is None else repr(inside_low)
        expected_high = "none" if inside_high is None else repr(inside_high)
        if inside_low is None:
            if summary["low"] != "none":
                sys.exit("profile95 low should be none")
        else:
            max_error = max(
                max_error,
                close(float(summary["low"]), inside_low, "profile95 low"),
            )
        if inside_high is None:
            if summary["high"] != "none":
                sys.exit("profile95 high should be none")
        else:
            max_error = max(
                max_error,
                close(float(summary["high"]), inside_high, "profile95 high"),
            )
        max_error = max(
            max_error,
            close(float(summary["mle_log_likelihood"]), mle, "profile95 mle"),
            close(float(summary["chi_square_95"]), CHI2_95, "profile95 chi2"),
        )
        return expected_low, expected_high

    profile("threshold", THRESHOLD_GRID)
    profile("slope", SLOPE_GRID)
    gof = parse_line(lines[index], "gof", 8)
    index += 1
    pearson = 0.0
    deviance = 0.0
    saturated = 0.0
    for i, level in enumerate(LEVELS):
        chunk = observations[i * TRIALS:(i + 1) * TRIALS]
        correct = sum(1 for _, value in chunk if value)
        n = float(TRIALS)
        k = float(correct)
        p = probability(
            level, threshold, slope, FIT_CONFIG["guess_rate"], FIT_CONFIG["lapse_rate"]
        )
        exp_yes = n * p
        exp_no = n * (1.0 - p)
        pearson += (k - exp_yes) ** 2 / exp_yes + ((n - k) - exp_no) ** 2 / exp_no
        if correct > 0:
            deviance += 2.0 * k * math.log(k / exp_yes)
            saturated += k * math.log(k / n)
        if correct < TRIALS:
            deviance += 2.0 * (n - k) * math.log((n - k) / exp_no)
            saturated += (n - k) * math.log((n - k) / n)
    max_error = max(
        max_error,
        close(float(gof["pearson"]), pearson, "pearson"),
        close(float(gof["deviance"]), deviance, "deviance"),
        close(float(gof["saturated_log_likelihood"]), saturated, "saturated"),
        close(float(gof["deviance_from_ll"]), 2.0 * (saturated - log_like), "deviance ll"),
    )
    if int(gof["levels"]) != len(LEVELS) or int(gof["trials"]) != len(observations):
        sys.exit("gof counts mismatch")
    if int(gof["df"]) != len(LEVELS) - 2:
        sys.exit("gof df mismatch")
    boot_thresholds = []
    boot_slopes = []
    failures = 0
    boundary = 0
    for rep in range(1, BOOTSTRAP + 1):
        seed = BOOTSTRAP_BASE + rep
        sample_obs, _ = sample(seed, (threshold, slope, 0.5, 0.02))
        try:
            rt, rs, rll, re, rb = fit_weibull(sample_obs, FIT_CONFIG)
        except ValueError:
            failures += 1
            continue
        row = parse_line(lines[index], "bootstrap_sample", 7)
        index += 1
        if int(row["index"]) != rep or int(row["seed"]) != seed:
            sys.exit("bootstrap index/seed mismatch")
        max_error = max(
            max_error,
            close(float(row["threshold"]), rt, "bootstrap threshold", FIT_TOLERANCE),
            close(float(row["slope"]), rs, "bootstrap slope", FIT_TOLERANCE),
        )
        if int(row["evaluations"]) <= 0:
            sys.exit("bootstrap evaluations invalid")
        if (row["at_boundary"] == "true") != rb:
            sys.exit("bootstrap boundary mismatch")
        boot_thresholds.append(rt)
        boot_slopes.append(rs)
        if rb:
            boundary += 1
    summary = parse_line(lines[index], "bootstrap", 9)
    index += 1

    def mean_sd(values):
        if not values:
            return 0.0, 0.0
        mean = sum(values) / len(values)
        if len(values) < 2:
            return mean, 0.0
        var = sum((v - mean) ** 2 for v in values) / (len(values) - 1)
        return mean, math.sqrt(var)

    mt, st = mean_sd(boot_thresholds)
    ms, ss = mean_sd(boot_slopes)
    if int(summary["replications"]) != BOOTSTRAP or int(summary["successes"]) != len(boot_thresholds):
        sys.exit("bootstrap count mismatch")
    if int(summary["failures"]) != failures or int(summary["at_boundary"]) != boundary:
        sys.exit("bootstrap failure/boundary mismatch")
    max_error = max(
        max_error,
        close(float(summary["mean_threshold"]), mt, "bootstrap mean threshold", FIT_TOLERANCE),
        close(float(summary["sd_threshold"]), st, "bootstrap sd threshold", FIT_TOLERANCE),
        close(float(summary["mean_slope"]), ms, "bootstrap mean slope", FIT_TOLERANCE),
        close(float(summary["sd_slope"]), ss, "bootstrap sd slope", FIT_TOLERANCE),
    )
    if index != len(lines):
        sys.exit("trailing output")
    print(
        f"fit threshold={threshold:.12g} slope={slope:.12g} evaluations={evaluations}; "
        f"bootstrap {len(boot_thresholds)}/{BOOTSTRAP} success; "
        f"max abs err={max_error:.3g}"
    )


if __name__ == "__main__":
    main()
