# Weibull likelihood fit

`pu-007/gaborsight-science/fit` fits the two free parameters of an
`@observer.Curve` (threshold and slope) by maximum likelihood with fixed
guess and lapse rates. The algorithm is deterministic and versioned
(`weibull-fit-grid-v1`).

## Configuration and observations

- `FitConfig::new(guess_rate~, lapse_rate~, threshold_min~, threshold_max~,
  slope_min~, slope_max~)` requires rates in `[0, 1)` whose sum is below one
  and finite positive bounds with strict `min < max` ordering.
- `Observation::new(level~, correct~)` accepts finite non-negative levels.

## Fitting

`fit_weibull(observations, config~)` evaluates a log10 grid of 33 thresholds
by 17 slopes spanning the configured bounds, then refines the best grid point
with an 8-neighbour pattern search. Both log10 steps are halved whenever a
round does not improve, and the search stops when both steps are at most
`1e-10` or after 256 rounds. Every likelihood factor is clamped to
`[1e-15, 1 - 1e-15]` before taking `ln`. The returned `Fit` holds the fitted
`Curve` with the supplied fixed rates, the log likelihood, the number of
likelihood evaluations and an `at_boundary` flag marking fits within `1e-9`
(log10) of any bound. Empty observations, non-finite sums and curves that
cannot be constructed raise explicit `FitError` variants.

This is a point estimate for synthetic validation; it reports no confidence
interval and makes no clinical claim.

## Run the checks

```bash
moon test fit --deny-warn
moon run examples/psychometric --target native | python3 validation/psychometric.py
```

The independent Python reference repeats the grid search and pattern search
without importing MoonBit code. See
[the API reference](../docs/api-reference.md#13-weibull-likelihood-fit--pu-007gaborsight-sciencefit).
