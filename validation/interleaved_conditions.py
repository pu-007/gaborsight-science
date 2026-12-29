"""Independent reference for examples/interleaved_conditions."""

import math
import sys

HEADER = (
    "interleaved-conditions-v1 staircase-session-v1 "
    "observer-weibull-minstd-v1 minstd-rand-2ifc-v1"
)
LABELS = ["A", "B", "C"]
THRESHOLDS = [0.25, 0.4, 0.65]
ACTIVE = 0.7937005259840998
OBSERVER_SEEDS = [1001, 2002, 3003]
PLAN_SEEDS = [101, 202, 303]
MOD = 2147483647
START = 0.45
MIN = 0.1
MAX = 0.9
STEP = 0.05
TARGET_REVERSALS = 3
MAX_VALID = 30
DISCARD = 0
MIN_USED = 2
TOLERANCE = 1e-12


def close(actual, expected, where, tolerance=TOLERANCE):
    if not math.isfinite(actual) or abs(actual - expected) > tolerance:
        sys.exit(f"{where}: expected {expected!r}, got {actual!r}")
    return abs(actual - expected)


def probability(level, threshold):
    ratio = level / threshold
    return 0.5 + (1.0 - 0.5 - 0.02) * (1.0 - math.exp(-(ratio ** 2.0)))


def level_for_accuracy(accuracy, threshold):
    span = 1.0 - 0.5 - 0.02
    fraction = (accuracy - 0.5) / span
    base = -math.log1p(-fraction)
    return threshold * (base ** (1.0 / 2.0))


def parse_fields(line):
    return line.split()[0], dict(
        field.split("=", 1) for field in line.split()[1:]
    )


class Session:
    def __init__(self):
        self.level = START
        self.streak = 0
        self.direction = None
        self.valid = 0
        self.bound_hits = 0
        self.reversal_levels = []
        self.stop = None

    def respond(self, correct):
        before = self.level
        self.valid += 1
        if correct:
            if self.streak < 2:
                step = "Hold"
                self.streak += 1
            else:
                step = "Decrease"
                self.streak = 0
        else:
            step = "Increase"
            self.streak = 0
        after = before
        moved = False
        reversal = False
        if step != "Hold":
            raw = before - STEP if step == "Decrease" else before + STEP
            if raw <= MIN or raw >= MAX:
                self.bound_hits += 1
            after = min(max(raw, MIN), MAX)
            moved = after != before
            if moved:
                if self.direction is not None and self.direction != step:
                    reversal = True
                    self.reversal_levels.append(before)
                self.direction = step
        if len(self.reversal_levels) >= TARGET_REVERSALS:
            self.stop = "ReversalTarget"
        elif self.valid >= MAX_VALID:
            self.stop = "ValidTrialLimit"
        self.level = after
        return step, before, after, moved, reversal

    def estimate(self):
        reason = "Estimated"
        if self.valid == 0:
            reason = "NoValidResponses"
        elif self.stop is None:
            reason = "NotStopped"
        elif self.bound_hits >= self.valid - self.valid // 2:
            reason = "BoundDominated"
        used = self.reversal_levels[DISCARD:]
        if reason == "Estimated" and len(used) < MIN_USED:
            reason = "InsufficientReversals"
        threshold = None
        log10_sd = None
        if reason == "Estimated":
            logs = [math.log10(value) for value in used]
            mean = sum(logs) / len(logs)
            threshold = 10.0 ** mean
            if not math.isfinite(threshold) or threshold <= 0:
                reason = "UnrepresentableThreshold"
                threshold = None
            elif len(logs) >= 2:
                var = sum((v - mean) ** 2 for v in logs) / (len(logs) - 1)
                log10_sd = math.sqrt(var)
        return reason, threshold, log10_sd


def main():
    lines = sys.stdin.read().strip().splitlines()
    if not lines or lines[0] != HEADER:
        sys.exit("header mismatch")
    index = 1
    kind, design = parse_fields(lines[index])
    index += 1
    if kind != "design":
        sys.exit("design line mismatch")
    observed_curves = []
    max_error = 0.0
    for label, threshold in zip(LABELS, THRESHOLDS):
        kind, row = parse_fields(lines[index])
        index += 1
        if kind != "condition" or row["label"] != label:
            sys.exit("condition line mismatch")
        max_error = max(
            max_error,
            close(float(row["threshold"]), threshold, "condition threshold"),
        )
        max_error = max(
            max_error,
            close(
                float(row["target_79"]),
                level_for_accuracy(ACTIVE, threshold),
                "target",
            ),
        )
        observed_curves.append(row)
    observer_states = list(OBSERVER_SEEDS)
    plan_states = list(PLAN_SEEDS)
    sessions = [Session() for _ in LABELS]
    active = len(LABELS)
    cursor = 0
    trial = 1
    while active > 0 and trial <= 90:
        if sessions[cursor].stop is not None:
            cursor = (cursor + 1) % len(LABELS)
            continue
        plan_before = plan_states[cursor]
        plan_after = (48271 * plan_before) % MOD
        target = "First" if plan_after <= 1073741823 else "Second"
        observer_before = observer_states[cursor]
        observer_after = (48271 * observer_before) % MOD
        uniform = (observer_after - 1) / 2147483646.0
        session = sessions[cursor]
        p = probability(session.level, THRESHOLDS[cursor])
        correct = uniform < p
        selected = target if correct else ("Second" if target == "First" else "First")
        step, before, after, moved, reversal = session.respond(correct)
        plan_states[cursor] = plan_after
        observer_states[cursor] = observer_after
        kind, row = parse_fields(lines[index])
        index += 1
        if kind != "trial" or int(row["index"]) != trial or row["condition"] != LABELS[cursor]:
            sys.exit("trial identity mismatch")
        if row["target"] != target or row["selected"] != selected:
            sys.exit("interval mismatch")
        if (row["correct"] == "true") != correct:
            sys.exit("correct mismatch")
        if row["step"] != step:
            sys.exit("step mismatch")
        if (row["moved"] == "true") != moved or (row["reversal"] == "true") != reversal:
            sys.exit("movement/reversal mismatch")
        if int(row["plan_before"]) != plan_before or int(row["plan_after"]) != plan_after:
            sys.exit("plan state mismatch")
        if int(row["observer_before"]) != observer_before or int(row["observer_after"]) != observer_after:
            sys.exit("observer state mismatch")
        if int(row["valid"]) != session.valid or int(row["reversals"]) != len(session.reversal_levels):
            sys.exit("counter mismatch")
        if int(row["bound_hits"]) != session.bound_hits:
            sys.exit("bound hits mismatch")
        stop_text = session.stop if session.stop is not None else "none"
        if row["stop"] != stop_text:
            sys.exit("stop mismatch")
        max_error = max(
            max_error,
            close(float(row["probability"]), p, "probability"),
            close(float(row["uniform"]), uniform, "uniform"),
            close(float(row["level_before"]), before, "level before"),
            close(float(row["level_after"]), after, "level after"),
        )
        if session.stop is not None:
            active -= 1
        cursor = (cursor + 1) % len(LABELS)
        trial += 1
    kind, ended = parse_fields(lines[index])
    index += 1
    if kind != "ended" or int(ended["global_trials"]) != trial - 1:
        sys.exit("ended line mismatch")
    for i, label in enumerate(LABELS):
        kind, row = parse_fields(lines[index])
        index += 1
        if kind != "summary" or row["condition"] != label:
            sys.exit("summary line mismatch")
        reason, threshold, log10_sd = sessions[i].estimate()
        if row["estimate_reason"] != reason:
            sys.exit(f"estimate reason mismatch: {row['estimate_reason']} != {reason}")
        if int(row["valid"]) != sessions[i].valid:
            sys.exit("summary valid mismatch")
        if int(row["reversals"]) != len(sessions[i].reversal_levels):
            sys.exit("summary reversals mismatch")
        if threshold is None:
            if row["threshold"] != "none":
                sys.exit("threshold should be none")
        else:
            max_error = max(
                max_error,
                close(float(row["threshold"]), threshold, "threshold"),
            )
        if log10_sd is None:
            if row["log10_sd"] != "none":
                sys.exit("log10_sd should be none")
        else:
            max_error = max(
                max_error,
                close(float(row["log10_sd"]), log10_sd, "log10_sd"),
            )
    if index != len(lines):
        sys.exit("trailing output")
    print(
        f"3 interleaved conditions, {trial - 1} global trials; "
        f"max abs err={max_error:.3g}"
    )


if __name__ == "__main__":
    main()
