# Likelihood, Fit Quality and Uncertainty

[Home](../../README.md) · [User Guide](../user-guide.md) · [简体中文](../zh-CN/tutorials/fit-likelihood.md) · [Examples Gallery](../examples.md) · [Weibull model](weibull-psychometric.md)

A maximum-likelihood fit returns a curve and a log-likelihood. That is a
point estimate, not a proof that the curve is close to the truth. A
threshold of `0.33` from one finite sample may be compatible with a true
threshold of `0.40`; the only way to say how compatible is to report
uncertainty and check the fit's assumptions.

The `pu-007/gaborsight-science/fit` package provides a deterministic
grid-plus-pattern search for the Weibull threshold and slope with fixed
guess and lapse rates. It deliberately returns no confidence interval and
no goodness-of-fit p-value. This tutorial separates the likelihood
objective, the optimizer, fit diagnostics and uncertainty, and shows how to
compute profile-likelihood intervals and a parametric bootstrap from the
public `observer` and `fit` APIs without adding a new scientific API.

## What the optimizer maximizes

For independent binary observations `(x_i, y_i)` with `y_i ∈ {0, 1}`, the
Bernoulli log-likelihood is

```text
ℓ(T, β) = Σ_i [ y_i · ln p_i + (1 − y_i) · ln(1 − p_i) ]
```

where `p_i = p(x_i; T, β, γ, δ)` uses the fixed rates supplied in
`FitConfig`. The implementation clamps each probability factor `q` to
`[1e-15, 1 − 1e-15]` before taking `ln`, so a zero-probability observation
cannot produce `−inf`; this protects the search but also means the reported
`log_likelihood` is a regularized objective.

The search evaluates a `33 × 17` grid over `log10` threshold and slope
bounds, then refines the best grid point with an 8-neighbour pattern
search. Steps are halved when a round does not improve, ending when both
`log10` steps are at most `1e-10` or after 256 rounds. `Fit` reports:

| Field | Meaning |
|---|---|
| `curve` | fitted `threshold`, `slope`, and the fixed `guess_rate`, `lapse_rate` |
| `log_likelihood` | maximized clamped log-likelihood |
| `evaluations` | number of likelihood evaluations |
| `at_boundary` | true when a fitted parameter lies within `1e-9` (log10) of a bound |

`evaluations` is an audit count, not a precision score. The optimizer is
deterministic for a fixed dataset and configuration; different library math
implementations can take slightly different last-bit steps.

## Diagnostics used in this tutorial

The fit package itself stops at the point estimate. The runnable example
builds three standard diagnostics with the public API:

- **Deviance and Pearson goodness of fit.** Aggregate observations by level
  into `k` correct out of `n`, compute the saturated-model log-likelihood
  `ℓ_sat` and deviance `D = 2(ℓ_sat − ℓ)` plus `X² = Σ (k − n p)²/(n p) +
  ((n−k) − n(1−p))²/(n(1−p))`. With two estimated parameters (`T`, `β`) and
  fixed rates, the approximate degrees of freedom are `levels − 2` when
  each level has a reasonable expected count. The example reports the
  statistic and `df`, not a p-value; sparse bins and fixed `γ`/`δ` make
  the chi-square reference approximate.
- **Profile likelihood for one parameter.** Fix the other parameter at its
  MLE and evaluate `D_prof(θ) = 2(ℓ̂ − ℓ(θ, β̂))` over a grid. The set where
  `D_prof(θ) <= 3.841458820694124` is an approximate 95% profile-likelihood
  interval for a single parameter (`χ²₁,0.95 = 3.841`). The grid sets the
  resolution; the interval is not a claim about coverage for every design.
- **Parametric bootstrap.** Simulate new datasets from the fitted curve
  with deterministic seeds, refit each one with the same configuration,
  and summarize the spread of fitted thresholds and slopes. This estimates
  variability conditional on the fitted model and the chosen design.

![Three diagnostic panels for the synthetic likelihood example: fitted Weibull curve with observed proportions, profile deviance for threshold with 95% cutoff, and bootstrap fitted thresholds against true and fitted values.](../images/likelihood-diagnostics.svg)

*Plate: real output of [examples/likelihood_diagnostics/main.mbt](../../examples/likelihood_diagnostics/main.mbt) (`likelihood-diagnostics-v1`): 8 fixed levels × 20 trials, seed 4242, truth `T=0.4`, `β=2`, `γ=0.5`, `δ=0.02`; 24 bootstrap refits. Panel B's shaded region is the grid-based 95% profile set. [Full-size SVG](../images/likelihood-diagnostics.svg) · [Rebuild](../gallery.md#tutorial-figures)*

## Run the example and interpret the numbers

From the repository root of the `0.6.0` source checkout:

```bash
set -o pipefail
moon run examples/likelihood_diagnostics --target js | python3 validation/likelihood_diagnostics.py
moon test fit --target all --deny-warn
```

The independent validator repeats the PRNG responses, deterministic fit,
profile grids, goodness-of-fit statistics and all 24 bootstrap refits
without importing MoonBit code. It reports:

```text
fit threshold=0.332158228922 slope=1.2361462548 evaluations=945;
bootstrap 24/24 success; max abs err=2.97e-08
```

Selected output from the MoonBit example:

```text
likelihood-diagnostics-v1 observer-weibull-minstd-v1 weibull-fit-grid-v1
config seed=4242 trials_per_level=20 levels=0.1,0.2,0.25,0.3,0.4,0.5,0.65,0.8 truth_threshold=0.4 truth_slope=2 guess_rate=0.5 lapse_rate=0.02 bootstrap_replications=24 bootstrap_seed_base=5000
fit threshold=0.33215822892227215 slope=1.236146254797646 guess_rate=0.5 lapse_rate=0.02 log_likelihood=-71.78385568560454 evaluations=945 at_boundary=false
check log_likelihood_mle=-71.78385568560454 fit_log_likelihood=-71.78385568560454 abs_delta=0
profile95 parameter=threshold low=0.245 high=0.45999999999999996 mle_log_likelihood=-71.78385568560454 chi_square_95=3.841458820694124
profile95 parameter=slope low=0.65 high=2.0500000000000003 mle_log_likelihood=-71.78385568560454 chi_square_95=3.841458820694124
gof levels=8 trials=160 pearson=5.716588762124677 deviance=6.199452173522166 df=6 saturated_log_likelihood=-68.68412959884373 deviance_from_ll=6.199452173521621
bootstrap replications=24 successes=24 failures=0 at_boundary=0 mean_threshold=0.34060151551045575 sd_threshold=0.06079318898120555 mean_slope=1.2554340001102717 sd_slope=0.48329391555137335
```

Read the result in this order:

1. The point fit (`T=0.332`, `β=1.236`) differs from the generating truth
   (`0.4`, `2.0`). With only 20 trials per level this is possible; the
   profile interval for `T` is roughly `[0.245, 0.460]` on this grid and
   includes `0.4`. Skipping uncertainty would make the point estimate look
   more precise than it is.
2. The profile grid is coarse (`0.005` step) and its interval endpoints
   are grid values. The interval for slope `[0.65, 2.05]` just includes the
   truth `2.0`; the bootstrap slope spread is large (`SD ≈ 0.48`).
3. The goodness-of-fit deviance is about `6.20` with `df = 6`, and the
   saturated consistency check `deviance_from_ll` agrees with the formula
   to `5e-13`. This does not prove the model; it gives a compact summary of
   residual disagreement per level.
4. The bootstrap mean threshold (`0.341`) is close to the point fit and its
   sample SD (`0.061`) is smaller than the profile half-width because the
   bootstrap is conditioned on the fitted curve and uses 24 replications.
   It is a diagnostic, not a coverage guarantee.

## Minimal API usage

The core call pattern is visible in
[examples/likelihood_diagnostics/main.mbt](../../examples/likelihood_diagnostics/main.mbt):

```moonbit
let config = @fit.FitConfig::new(
  guess_rate=0.5, lapse_rate=0.02,
  threshold_min=0.05, threshold_max=2.0,
  slope_min=0.25, slope_max=8.0,
)
let fit = @fit.fit_weibull(
  ReadOnlyArray::from_iter(observations.iter()), config~,
)
let p = fit.curve.probability(level~)
```

To evaluate any candidate log-likelihood for a profile or bootstrap step,
construct a candidate `@observer.Curve::new(...)` and call
`curve.probability(level~)` for each observation, applying the documented
`[1e-15, 1−1e-15]` clamp. Do not call private helpers or hand-edit
`.mbti` files.

## Common errors

- **Reporting `log_likelihood` as a measure of absolute fit.** A larger
  log-likelihood is better only on the same data with the same rates; a
  saturated model provides a reference through deviance.
- **Ignoring `at_boundary`.** A fit sitting on the configured bound means
  the bounds, not the data, chose the estimate. Widen the bounds or report
  the boundary status.
- **Using profile intervals from a grid that clips the interval.** If the
  set touches the grid edge, expand the grid; the example uses `0.15–0.65`
  for threshold to cover the whole accepted region.
- **Treating bootstrap SD as a confidence interval coverage claim.** The
  bootstrap uses the fitted curve as truth and assumes the same design;
  misspecification, lapse variation and between-session effects are outside
  this simulation.
- **Comparing fits with different fixed guess/lapse rates as if they were
  nested likelihoods.** Keep rates fixed and documented, or compare models
  deliberately with valid likelihood-ratio conditions.
- **Using raw `ln(0)`.** The package's clamp is documented and must be
  mirrored when comparing a custom objective; otherwise likelihoods will
  diverge.

## Limits and version notes

The example uses synthetic binary observations and 24 bootstrap
replications to keep runtime short. It does not implement a confidence
interval in the public API, and it does not test coverage over repeated
experiments. The fit package returns a deterministic point estimate; the
diagnostics in this tutorial are teaching code built on the public
`@observer.Curve` and `@fit.fit_weibull` APIs.

The `observer` and `fit` packages are present in Mooncakes `0.6.0` (and
earlier `0.5.0`). The example command runs from the `0.6.0` source checkout;
a consumer module with `moon add pu-007/gaborsight-science@0.6.0` can use the
same public calls. `validation/likelihood_diagnostics.py` is an independent
source-tree check, not a published package API.

## Rebuild and references

```bash
moon run examples/likelihood_diagnostics --target js | python3 validation/likelihood_diagnostics.py
moon run examples/likelihood_diagnostics --target js > /tmp/likelihood.out
python3 validation/likelihood_diagnostics_figure.py /tmp/likelihood.out docs/images/likelihood-diagnostics.svg
```

- Wichmann, F. A. & Hill, N. J. (2001). The psychometric function: I.
  Fitting, sampling, and goodness of fit. *Perception & Psychophysics*,
  63(8), 1293–1313. <https://doi.org/10.3758/BF03194544>
- Pawitan, Y. (2001). *In All Likelihood: Statistical Modelling and
  Inference Using Likelihood*. Oxford University Press.
- Efron, B. & Tibshirani, R. J. (1993). *An Introduction to the Bootstrap*.
  Chapman & Hall.
- [fit package guide](../../fit/README.md) · [observer package guide](../../observer/README.md)
