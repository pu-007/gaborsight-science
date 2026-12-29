"""Independent reference for examples/constant_stimuli."""

import math
import sys

from weibull_fit import fit_weibull, level_for_accuracy, observe

HEADER = "constant-stimuli-v1 observer-weibull-minstd-v1 weibull-fit-grid-v1"
LEVELS = [0.1, 0.2, 0.25, 0.4, 0.5, 0.6, 0.75, 0.9]
TRIALS = 20
SEED = 2025
TRUTH = (0.4, 2.0, 0.5, 0.02)
FIT_CONFIG = {
    "guess_rate": 0.5,
    "lapse_rate": 0.02,
    "threshold_min": 0.05,
    "threshold_max": 1.5,
    "slope_min": 0.5,
    "slope_max": 5.0,
}
TOLERANCE = 1e-12
FIT_TOLERANCE = 1e-7


def close(actual, expected, where, tolerance=TOLERANCE):
    if not math.isfinite(actual) or abs(actual - expected) > tolerance:
        sys.exit(f"{where}: expected {expected!r}, got {actual!r}")
    return abs(actual - expected)


def main():
    lines = sys.stdin.read().strip().splitlines()
    if not lines or lines[0] != HEADER:
        sys.exit("header mismatch")
    index = 1
    state = SEED
    observations = []
    correct_counts = []
    for level in LEVELS:
        correct = 0
        for _ in range(TRIALS):
            state, row = observe(state, level, *TRUTH)
            observations.append((level, row["correct"]))
            if row["correct"]:
                correct += 1
        correct_counts.append(correct)

    header = lines[index].split()
    index += 1
    if not header[0] == "config" or header[1] != f"seed={SEED}":
        sys.exit("config line mismatch")
    obs_header = lines[index].split()
    index += 1
    if obs_header[0] != "observations" or obs_header[1] != "count=160":
        sys.exit("observations line mismatch")
    if obs_header[2] != f"final_state={state}":
        sys.exit("final state mismatch")
    max_error = 0.0
    for i, level in enumerate(LEVELS):
        fields = lines[index].split()
        index += 1
        if fields[0] != "level" or len(fields) != 6:
            sys.exit(f"invalid level line: {fields}")
        observed = dict(field.split("=", 1) for field in fields[1:])
        close(float(observed["value"]), level, "level input")
        if int(observed["trials"]) != TRIALS:
            sys.exit("trials mismatch")
        if int(observed["correct"]) != correct_counts[i]:
            sys.exit("correct count mismatch")
        close(
            float(observed["proportion"]),
            correct_counts[i] / TRIALS,
            "proportion",
        )
        expected_model = (
            TRUTH[2]
            + (1.0 - TRUTH[2] - TRUTH[3])
            * (1.0 - math.exp(-((level / TRUTH[0]) ** TRUTH[1])))
        )
        max_error = max(
            max_error,
            close(float(observed["model_probability"]), expected_model, "model"),
        )
    fit_fields = lines[index].split()
    index += 1
    if fit_fields[0] != "fit" or len(fit_fields) != 8:
        sys.exit(f"invalid fit line: {fit_fields}")
    observed_fit = dict(field.split("=", 1) for field in fit_fields[1:])
    threshold, slope, log_like, evaluations, at_boundary = fit_weibull(
        observations, FIT_CONFIG
    )
    close(float(observed_fit["threshold"]), threshold, "fit threshold", FIT_TOLERANCE)
    close(float(observed_fit["slope"]), slope, "fit slope", FIT_TOLERANCE)
    close(float(observed_fit["log_likelihood"]), log_like, "fit logL", FIT_TOLERANCE)
    if int(observed_fit["evaluations"]) != evaluations:
        sys.exit("fit evaluations mismatch")
    if (observed_fit["at_boundary"] == "true") != at_boundary:
        sys.exit("fit boundary mismatch")
    threshold75 = lines[index].split()
    index += 1
    if threshold75[0] != "threshold75" or len(threshold75) != 4:
        sys.exit("invalid threshold75 line")
    observed75 = dict(field.split("=", 1) for field in threshold75[1:])
    expected_true = level_for_accuracy(0.75, *TRUTH)
    expected_fit = level_for_accuracy(0.75, threshold, slope, 0.5, 0.02)
    max_error = max(
        max_error,
        close(float(observed75["true"]), expected_true, "true 75% level"),
        close(float(observed75["fit"]), expected_fit, "fit 75% level", FIT_TOLERANCE),
    )
    close(
        float(observed75["abs_error"]),
        abs(expected_fit - expected_true),
        "75% abs error",
        FIT_TOLERANCE,
    )
    if index != len(lines):
        sys.exit("trailing output")
    print(
        f"160 fixed-level trials; fit threshold={threshold:.12g} "
        f"slope={slope:.12g} evaluations={evaluations}; "
        f"max abs err={max_error:.3g}"
    )


if __name__ == "__main__":
    main()
