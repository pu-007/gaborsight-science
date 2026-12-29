# Adaptive staircase and threshold estimate

`pu-007/gaborsight-science/staircase` provides the deterministic
three-down/one-up transition rule and an immutable session with explicit
configuration, bounds, reversal counting, stop reasons and a threshold
estimate. It reads no clock and no host random source; the host chooses which
valid responses to submit and records the configuration with its data.

## Rule and session

- `Streak::respond(correct~)` maps `Zero/One/Two` and one valid response to
  the next streak and `Step` (`Hold`, `Decrease` after the third consecutive
  correct response, `Increase` after any incorrect response). Every non-`Hold`
  step resets the streak to `Zero`.
- `StepDomain::Geometric(decrease_ratio~, increase_ratio~)` multiplies a
  positive level by `0 < decrease_ratio < 1` or `increase_ratio > 1`.
  `StepDomain::Linear(decrease_step~, increase_step~)` adds or subtracts
  positive increments in the same unit as the level.
- `SessionConfig::new(start_level~, min_level~, max_level~, step_domain~,
  target_reversals~, max_valid_trials~, discard_initial_reversals~,
  min_used_reversals~)` rejects non-finite or non-positive levels,
  `min_level >= max_level`, a start outside the closed bounds, invalid ratios
  or steps, non-positive reversal limits and incompatible discard/use counts.
  Levels are in one caller-chosen positive unit (for example Michelson
  contrast, relative increment, degrees or wavelengths). The unit is not
  inferred from the number; callers record it alongside the session.
- `Session::respond(correct~)` applies the rule, clips a requested step to the
  closed bounds, records whether the level moved and whether an actual
  movement changed direction (a reversal). A requested step whose unclamped
  target reaches or crosses a bound increments `bound_hit_count`; a clipped
  request that does not move changes no direction and creates no reversal.
  A reversal level is the level before that movement.
- Stop checks run after each valid response. Reaching `target_reversals`
  yields `ReversalTarget` even when the same response also reaches
  `max_valid_trials`; otherwise reaching `max_valid_trials` yields
  `ValidTrialLimit`. Once stopped, further `respond` calls return the same
  session and a no-movement `Hold` transition.

## Threshold estimate and validity

`Session::estimate()` returns an explicit `Estimate` only after a session:

| Reason | Condition |
|---|---|
| `NoValidResponses` | no valid responses were accepted |
| `NotStopped` | the session has no stop reason |
| `BoundDominated` | `bound_hit_count >= valid_count - valid_count / 2` |
| `InsufficientReversals` | remaining reversals after discarding the configured initial count are fewer than `min_used_reversals` |
| `UnrepresentableThreshold` | the geometric mean cannot be represented as a finite positive binary64 value |
| `Estimated` | otherwise; `threshold` is present |

For `Estimated`, the used reversal levels exclude the first
`discard_initial_reversals` reversals. The threshold is the geometric mean of
the remaining reversal levels:

```text
threshold = 10 ^ mean(log10(level_i))
log10_sd  = sample_standard_deviation(log10(level_i))   # divisor n - 1, when n >= 2
```

`log10_sd` is `None` when fewer than two reversals are used. Reversal counts
are audit counters, not confidence intervals. The estimator makes no
statement about sampling coverage, observer lapse, adaptive step bias or
clinical validity; compare those separately with fixed-seed simulations
(`observer`) or psychometric fits (`fit`).

## Finite-configuration reliability (deterministic simulated observer)

The 12-trial / 2-reversal configuration is a complete-flow and teaching
configuration, not a validated research threshold. `examples/staircase_robustness`
simulates 8 synthetic observers across 4 staircase configs with seeds
`1..200` using the deterministic Weibull observer and the public
`@observer.simulate_session` API; `validation/staircase_robustness.py`
replays every ensemble and baseline trajectory independently. The baseline
observer has true threshold `0.4`, slope `2`, guess `0.5`, lapse `0.02`; the
3-down/1-up convergence accuracy is `79.37%`, corresponding to target level
`0.389139`.

| Config | Estimated | Mean valid trials | Mean log10 SD | RMSE vs target | Mean bias |
|---|---:|---:|---:|---:|---:|
| `lab-short-linear` (Lab center/control spacing: 0.1 step, 2 rev, 12 max) | 158/200 (79.0%) | 9.74 | 0.127 | 0.0667 | -0.0063 |
| `lab-short-geometric` (Lab single default: 0.5/2 multipliers, 2 rev, 12 max) | 177/200 (88.5%) | 9.21 | 0.325 | 0.1115 | -0.0119 |
| `research-linear-30` (0.05 step, 4 rev, 30 max, discard 1) | 191/200 (95.5%) | 19.26 | 0.0647 | 0.0623 | +0.0009 |
| `research-linear-60` (0.025 step, 6 rev, 60 max, discard 1) | 199/200 (99.5%) | 29.77 | 0.0381 | 0.0420 | +0.0028 |

The short linear configuration leaves about one fifth of sessions without an
estimate (`insufficient_reversals`) even for a well-behaved observer; the
coarse geometric steps improve completion slightly but have much larger
reversal-level spread, bias and RMSE, and more boundary hits. Longer configs
greatly improve completion and RMSE at the cost of roughly 2–3× trials. The
simulation also covers low/high thresholds, extreme target (`0.95`, outside
the `0.1–0.9` range), 4AFC guess rate, high lapse and shallow/steep slopes;
an out-of-range true threshold shows large unavoidable bias even when the
session completes, so the configured bounds must match the observer range.
There is no confidence interval or coverage claim for the reversal-level
estimator; `log10_sd` is not a standard error. The table and figure use
synthetic data and do not establish human performance.

![Staircase robustness: estimate rate bars and baseline convergence trajectory for four deterministic simulated-observer configs.](../docs/images/staircase-robustness.svg)

*Generated from the actual `examples/staircase_robustness` output:
`moon run examples/staircase_robustness --target js | python3 validation/staircase_robustness_figure.py > docs/images/staircase-robustness.svg` (the script also accepts input and output paths).*

## Run the checks

```bash
moon test staircase --target all --deny-warn
moon run examples/staircase_session --target native | python3 validation/staircase_session.py
moon run examples/psychometric --target native | python3 validation/psychometric.py
moon run examples/staircase_robustness --target native | python3 validation/staircase_robustness.py
moonx validation/prove.mbtx
```

The ruler proof covers the single-step transition contract; the independent
Python references recompute session levels, reversals, stop reasons and
estimates without importing MoonBit code. See
[methods](../docs/methods.md), [API reference](../docs/api-reference.md) and
[Levitt (1971)](https://pubmed.ncbi.nlm.nih.gov/5541744/) /
[García-Pérez (1998)](https://pubmed.ncbi.nlm.nih.gov/9797963/) for transformed
up-down assumptions and finite-step effects.
