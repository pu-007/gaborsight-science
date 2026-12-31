# Reversals, Stopping Rules and Threshold Reliability

[Home](../../README.md) · [User Guide](../user-guide.md) · [简体中文](../zh-CN/tutorials/staircase-reliability.md) · [Examples Gallery](../examples.md) · [Simulated observers](simulated-observers.md)

A staircase session is a small deterministic state machine: each valid
response updates a streak, a step may change the stimulus level, and a
change of direction records a reversal. When the host stops the session,
`Session::estimate()` turns the recorded reversal levels into a threshold
or an explicit missing reason. Those rules are easy to confuse: a
"reversal" is not every change of response, the reported `log10_sd` is not
a confidence interval, and reaching a stopping rule does not make a short
session research-grade.

This tutorial walks through the exact rules in
`pu-007/gaborsight-science/staircase` using the runnable session example
and the existing robustness ensemble.

## Rule, reversal and stop precedence

- `Streak::respond(correct~)` has states `Zero`, `One`, `Two`. Three
  consecutive correct responses produce `Hold`, `Hold`, `Decrease` and
  return to `Zero`; any incorrect valid response returns `Zero` and
  `Increase`. Only the host decides whether a response is valid; invalid
  trials must not call `Session::respond`.
- A step is requested in the direction of physical stimulus intensity.
  `Geometric(decrease_ratio~, increase_ratio~)` multiplies the positive
  level; `Linear(decrease_step~, increase_step~)` adds or subtracts a
  positive increment in the same unit. The result is clamped to
  `[min_level, max_level]`.
- A boundary hit is counted when a non-`Hold` requested target is
  `<= min_level` or `>= max_level`. If clamping leaves the level unchanged,
  the transition has `moved = false`, creates no direction and cannot
  record a reversal.
- **Direction** exists only after an actual movement. A **reversal** is
  recorded only when actual movement changes that direction; its recorded
  level is the level *before* the reversing movement. So a response that
  merely changes from correct to incorrect does not by itself create a
  reversal; the level must actually move in the opposite direction.
- Stop checks run after each valid response. Reaching `target_reversals`
  returns `ReversalTarget` even if the same response also reaches
  `max_valid_trials`; otherwise `max_valid_trials` returns
  `ValidTrialLimit`. After stopping, `respond` returns the same session and
  a no-op `Hold` transition.

The estimate reason precedence is:

| Priority | Reason | Exact condition |
|---:|---|---|
| 1 | `NoValidResponses` | `valid_count == 0` |
| 2 | `NotStopped` | `stop_reason` is `None` |
| 3 | `BoundDominated` | `bound_hit_count >= valid_count − valid_count / 2` |
| 4 | `InsufficientReversals` | after discarding `discard_initial_reversals` reversal levels, fewer than `min_used_reversals` remain |
| 5 | `UnrepresentableThreshold` | back-transformed geometric mean is not a finite positive `Double` |
| 6 | `Estimated` | otherwise; `threshold` is present |

For `Estimated`, the threshold is the geometric mean of used reversal
levels, computed in base-10 log space:

```text
threshold = 10 ^ ( mean(log10(level_i)) )
log10_sd  = sample SD of log10(level_i)   (divisor n − 1; None when n < 2)
```

Missing fields are `None`/`null`, never zero. The reversal count is an
audit counter, not a confidence interval. `log10_sd` describes spread of
reversal levels inside one session; it is not a standard error and does not
measure between-session bias.

## Run the session example

From the repository root of this source checkout:

```bash
set -o pipefail
moon run examples/staircase_session --target js | python3 validation/staircase_session.py
moon test staircase --target all --deny-warn
```

Independent replay summary:

```text
staircase-session-v1: 8 trials, 3 reversals, 2 used;
threshold=0.3535533905932738 log10_sd=0.2128603512745581;
max abs err=2.78e-17
```

Actual output of `moon run examples/staircase_session --target js`:

```text
staircase-session-v1
config start=0.5 min=0.125 max=1 domain=geometric decrease_ratio=0.5 increase_ratio=2 target_reversals=3 max_valid_trials=30 discard_initial_reversals=1 min_used_reversals=2
trial	correct	step	before	after	moved	reversal	valid	reversals	bound_hits	stop
1	true	Hold	0.5	0.5	false	false	1	0	0	none
2	true	Hold	0.5	0.5	false	false	2	0	0	none
3	true	Decrease	0.5	0.25	true	false	3	0	0	none
4	false	Increase	0.25	0.5	true	true	4	1	0	none
5	true	Hold	0.5	0.5	false	false	5	1	0	none
6	true	Hold	0.5	0.5	false	false	6	1	0	none
7	true	Decrease	0.5	0.25	true	true	7	2	0	none
8	false	Increase	0.25	0.5	true	true	8	3	0	ReversalTarget
estimate reason=Estimated threshold=0.3535533905932738 log10_sd=0.21286035127455813 valid=8 reversals=3 used=2 bound_hits=0
```

Trial 3 is the first `Decrease`; trial 4 moves `0.25 → 0.5` (`Increase`)
and records reversal level `0.25`. Trial 7 records `0.5`; trial 8 records
`0.25` and stops with three reversals. `discard_initial_reversals = 1`
drops the first recorded reversal (`0.25`), leaving `0.5` and `0.25`. Their
geometric mean is `sqrt(0.5 × 0.25) = 0.3535533905932738`; their log10
sample SD with divisor `2 − 1 = 1` is `0.21286035127455813`. The
independent Python script recomputes every row and the estimate without
importing MoonBit code.

![Staircase robustness figure: estimate rate bars and baseline convergence trajectory for four deterministic simulated-observer configs.](../images/staircase-robustness.svg)

*Plate: existing deterministic output of [examples/staircase_robustness/main.mbt](../../examples/staircase_robustness/main.mbt), rebuilt by `validation/staircase_robustness_figure.py`. Baseline observer `T=0.4, β=2, γ=0.5, δ=0.02`; target level `0.3891` at 79.37% correct. The short linear config completes 158/200 seeds with RMSE `0.0667`; the short geometric config completes 177/200 with RMSE `0.1115`; longer linear configs improve both at higher trial cost. Panel A rounds to whole percentages. The rightmost bar shows 100% for 199/200 (99.5%), with one missing estimate. Panel B starts at trial 1. [Full-size SVG](../images/staircase-robustness.svg) · [Simulated observers](simulated-observers.md) · [Rebuild](../gallery.md#staircase-robustness)*

## Why a short completed session is not reliable

The 12-trial/2-reversal configuration is a complete-flow and teaching
configuration, not a validated research threshold. Three mechanisms make
its estimate coarse:

1. **Few reversal levels.** With two reversals (and `discard = 0`) the
   geometric mean is determined by two discrete levels; `log10_sd` has only
   one degree of freedom and sampling variability across sessions is large.
2. **Discrete finite steps.** Linear steps `0.1` in `[0.1, 0.9]` quantize
   the possible estimates; geometric steps `×0.5 / ×2` move in large
   jumps and can bounce.
3. **Stop-before-convergence and bounds.** The session stops as soon as
   `target_reversals` is reached, even if the trajectory has not settled.
   If many responses hit bounds, `BoundDominated` refuses to report a
   number rather than pretending the bound is a threshold.

The robustness table (from the [simulated observers tutorial](simulated-observers.md))
shows the consequence for the baseline observer: short linear completes
79% with RMSE `0.0667`; short geometric completes 88.5% with RMSE `0.1115`;
30 trials with 4 reversals (discard 1) completes 95.5% with RMSE `0.0623`;
60 trials with 6 reversals (discard 1) completes 99.5% with RMSE `0.0420`.
The ensemble also covers low/high thresholds, an out-of-range threshold,
4AFC guess rate, high lapse and shallow/steep slopes. Large error for the
out-of-range curve is a design warning, not a bug to hide by widening the
report.

A passed short run therefore proves only that the software flow and
arithmetic completed. Scientific reliability needs a defined target
accuracy, enough reversals/trials, a level range covering the observer,
explicit missing reasons and uncertainty reported alongside the estimate.
The package does not claim confidence-interval coverage for the
reversal-level estimator.

## Common errors

- **Counting every wrong answer as a reversal.** A reversal requires an
  actual level movement that changes direction; a first `Increase` after
  only `Decrease` has no previous direction to reverse.
- **Treating a clipped request as a reversal.** If clamping produces no
  movement (`moved = false`), no direction is created and no reversal is
  counted; the boundary hit is still counted.
- **Submitting invalid trials to `respond`.** Early presses, timeouts,
  focus loss and duplicates belong to the host's validity filter; passing
  them through changes the staircase state.
- **Using `log10_sd` as a confidence interval** or the reversal count as a
  measure of precision.
- **Using a relative increment or spacing as a contrast threshold.** The
  estimator keeps the caller's level unit; it does not know whether the
  number is Michelson contrast, relative increment `Δ`, degrees or
  wavelengths. Convert only with the matching protocol definition; see
  [Contrast sensitivity](contrast-sensitivity.md).
- **Ignoring priority rules.** `NoValidResponses` wins even before
  `NotStopped`; `BoundDominated` and `InsufficientReversals` can return
  `None` even after reaching a stop reason; `ReversalTarget` wins over
  `ValidTrialLimit` on a tied response.

## Limits, version notes and references

The session is clock-free and storage-free: validity, deduplication,
persistence, recovery and export are host responsibilities. The estimator
does not fit a psychometric function and does not aggregate frequencies or
provide clinical interpretation. The package APIs used here are present in
Mooncakes `0.6.0` (and earlier `0.5.0`); commands run from this source
checkout.
Rebuild the figures:

```bash
moon run examples/staircase_robustness --target js > /tmp/robustness.out
python3 validation/staircase_robustness_figure.py /tmp/robustness.out docs/images/staircase-robustness.svg
python3 validation/staircase_matrix_figure.py /tmp/robustness.out docs/images/staircase-config-matrix.svg
```

References:

- Levitt, H. (1971). Transformed up-down methods in psychoacoustics.
  *Journal of the Acoustical Society of America*, 49(2B), 467–477.
  <https://pubmed.ncbi.nlm.nih.gov/5541744/>
- García-Pérez, M. A. (1998). Forced-choice staircases with fixed step
  sizes: asymptotic and small-sample properties. *Vision Research*,
  38(12), 1861–1881. <https://pubmed.ncbi.nlm.nih.gov/9797963/>
- Wetherill, G. B. & Levitt, H. (1965). Sequential estimation of points
  on a psychometric function. *British Journal of Mathematical and
  Statistical Psychology*, 18, 1–10.
  <https://pubmed.ncbi.nlm.nih.gov/5857534/>
- [staircase package guide](../../staircase/README.md) · [`examples/staircase_session`](../../examples/staircase_session/main.mbt) · [independent reference](../../validation/staircase_session.py)
