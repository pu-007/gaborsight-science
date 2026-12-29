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

## Run the checks

```bash
moon test staircase --target all --deny-warn
moon run examples/staircase_session --target native | python3 validation/staircase_session.py
moon run examples/psychometric --target native | python3 validation/psychometric.py
moonx validation/prove.mbtx
```

The ruler proof covers the single-step transition contract; the independent
Python references recompute session levels, reversals, stop reasons and
estimates without importing MoonBit code. See
[methods](../docs/methods.md), [API reference](../docs/api-reference.md) and
[Levitt (1971)](https://pubmed.ncbi.nlm.nih.gov/5541744/) /
[García-Pérez (1998)](https://pubmed.ncbi.nlm.nih.gov/9797963/) for transformed
up-down assumptions and finite-step effects.
