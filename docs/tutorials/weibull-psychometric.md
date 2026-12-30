# Psychometric Functions and the Weibull Model

[Home](../../README.md) · [User Guide](../user-guide.md) · [简体中文](../zh-CN/tutorials/weibull-psychometric.md) · [Examples Gallery](../examples.md) · [Simulated observers](simulated-observers.md)

A detection experiment produces binary answers: correct or incorrect, seen or
not seen. Averaged across trials, the probability of a correct answer rises
with stimulus strength. A **psychometric function** is the curve that maps
stimulus level to that probability. Without an explicit curve, "threshold"
has no numerical meaning: one paper may mean the 75% point, another the
82% point, and the 3-down/1-up staircase targets about 79.37% for an
equal-step rule.

This tutorial uses the deterministic Weibull curve in
`pu-007/gaborsight-science/observer`:

```text
p(x) = γ + (1 − γ − δ) · (1 − exp(−(x / T)^β))
```

It shows what each parameter means, why the curve parameter `T` is not the
same as a 75%-correct threshold, and how to check the implementation against
an independent calculation.

## The curve and its parameters

| Symbol | Meaning | Unit / valid range | Typical 2IFC contrast task |
|---|---|---|---|
| `x` | Stimulus level (for example nominal Michelson contrast) | finite, `x >= 0`, same unit as `T` | `0` to `1` |
| `p(x)` | Probability of a correct response | `[0, 1]` | observed fraction correct |
| `T` | Weibull scale parameter: `x` where the Weibull factor is `1 − e⁻¹` | finite, `T > 0` | fitted threshold parameter |
| `β` | Slope (shape) parameter | finite, `β > 0` | often about 1–4 for contrast |
| `γ` | Guess rate (lower asymptote) | finite, `0 <= γ < 1` | `0.5` for 2IFC, `0.25` for 4AFC |
| `δ` | Lapse rate (upper asymptote is `1 − δ`) | finite, `0 <= δ < 1` | small, for example `0.02` |

The implementation requires `γ + δ < 1`, finite non-negative `x` and finite
positive `T` and `β`. The reachable accuracy interval is strictly between
`γ` and `1 − δ`. Inverting the curve for a target accuracy `a` gives

```text
x(a) = T · (−ln(1 − (a − γ) / (1 − γ − δ)))^(1/β)
```

for `γ < a < 1 − δ`; otherwise `level_for_accuracy` raises
`InvalidAccuracy`. At `x = T` the probability is
`γ + (1 − γ − δ)(1 − e⁻¹)`, which for the default 2IFC curve is about
`0.8034`, not `0.5` or `0.75`. The parameter `T` is a scale parameter.

![Five Weibull curves with the same threshold T=0.4 but different slope, guess and lapse rates. Left: probability vs level. Right: the 75% level differs across curves even though T is identical.](../images/weibull-curves.svg)

*Plate: synthetic curves from [examples/weibull_curves/main.mbt](../../examples/weibull_curves/main.mbt) (`observer-weibull-minstd-v1`). All five curves share `T = 0.4`; `β` is 1.2, 2 or 4, `γ` is 0.25 or 0.5, and `δ` is 0.02 or 0.10. The right panel plots `level_for_accuracy(0.75)`. [Full-size SVG](../images/weibull-curves.svg) · [Rebuild](../gallery.md#tutorial-figures)*

## How parameters change the experiment

- **Guess rate `γ`** is set by the task and stimulus alternatives, not
  fitted freely in this package. For a two-interval forced-choice (2IFC)
  detection task with one target interval, a blind observer is correct 50%
  of the time, so `γ = 0.5`. For four alternatives `γ = 0.25`.
- **Lapse rate `δ`** describes occasional errors at high levels. Ignoring a
  lapse can flatten the fitted slope and pull the fitted `T` downward.
- **Slope `β`** controls how quickly `p(x)` rises. A shallow curve needs
  more trials or a wider level range; a steep curve makes staircase steps
  overshoot. Slope also changes `level_for_accuracy(a)` at a fixed `T`.
- **Threshold `T`** scales the horizontal axis. Doubling `T` shifts the
  curve right by a factor of two for fixed `β`, `γ` and `δ`.

For the baseline curve (`T=0.4`, `β=2`, `γ=0.5`, `δ=0.02`), the level at
75% correct is `0.3430934088504159`; the level at 90% is
`0.5354264796183402`. The 3-down/1-up staircase is usually described by its
zero-drift accuracy `2^(-1/3) ≈ 0.7937`, which maps to about `0.3891` on the
same curve. These numbers are different questions, not interchangeable
thresholds. See [staircase reliability](staircase-reliability.md) for how the
staircase's actual level statistic behaves.

## Run the example and read the output

From the repository root of the `0.6.0` source checkout:

```bash
set -o pipefail
moon run examples/weibull_curves --target js | python3 validation/weibull_curves.py
moon test observer --target all --deny-warn
```

The validator checks 5 curves × 101 levels and 20 inverse-curve cases
against an independent Python implementation of the formula. Its summary is:

```text
5 curves x 101 levels, 20 inverse checks; max abs err=1.11e-16
```

Selected real output of `moon run examples/weibull_curves --target js`
(complete output has 532 lines):

```text
weibull-curves-v1 observer-weibull-minstd-v1
curve label=baseline threshold=0.4 slope=2 guess_rate=0.5 lapse_rate=0.02
curve label=shallow threshold=0.4 slope=1.2 guess_rate=0.5 lapse_rate=0.02
curve label=steep threshold=0.4 slope=4 guess_rate=0.5 lapse_rate=0.02
curve label=guess4afc threshold=0.4 slope=2 guess_rate=0.25 lapse_rate=0.02
curve label=lapsehigh threshold=0.4 slope=2 guess_rate=0.5 lapse_rate=0.1
accuracy label=baseline accuracy=0.75 level=0.3430934088504159
accuracy label=shallow accuracy=0.75 level=0.309728115878499
accuracy label=steep accuracy=0.75 level=0.37045561615417083
accuracy label=guess4afc accuracy=0.75 level=0.4298772336784987
accuracy label=lapsehigh accuracy=0.75 level=0.39614729644650637
accuracy label=lapsehigh accuracy=0.9 InvalidAccuracy
accuracy label=lapsehigh accuracy=0.95 InvalidAccuracy
```

The five curves share `T=0.4`, yet their 75% levels range from `0.3097`
(shallow) to `0.4299` (4AFC guess rate). For `lapsehigh`, the ceiling is
`1 − δ = 0.9`, so accuracy 0.9 or 0.95 is unreachable and the API raises
`InvalidAccuracy` instead of returning a sentinel value. The output also
contains 505 `curve_probability` rows used to draw the figure.

## Check it yourself

- `validation/weibull_curves.py` recomputes every probability and inverse
  from the formula without importing MoonBit code. It accepts absolute
  error `1e-12`.
- `moon test observer --target all --deny-warn` exercises black-box tests
  for valid values, invalid domains, inversion and curve bounds.
- The public API is documented in [`observer/README.md`](../../observer/README.md)
  and section 12 of the [API reference](../api-reference.md#12-simulated-observer-and-session-simulation--pu-007gaborsight-scienceobserver).
- To fit a curve to observations, continue with
  [Likelihood, Fit Quality and Uncertainty](fit-likelihood.md).

## Common errors

1. **Calling `T` the "75% threshold"** or the "50% threshold". `T` is the
   Weibull scale parameter; report the accuracy level you mean and use
   `level_for_accuracy` when you need a specific percentage.
2. **Using the wrong guess rate.** A 2IFC curve and a 4AFC curve are not
   interchangeable. With 4AFC, `p(0)` must be close to `0.25`, not `0.5`.
3. **Requesting an unreachable accuracy.** `a <= γ` or `a >= 1 − δ` is
   mathematically impossible for the model and is rejected rather than
   clipped.
4. **Mixing level units.** `x` and `T` must share one unit (for example
   Michelson contrast). Do not substitute a relative increment `Δ` from a
   discrimination pair for a detection threshold. See
   [Contrast sensitivity](contrast-sensitivity.md).
5. **Treating a fitted curve as a mechanism.** A good Weibull fit shows that
   this curve describes the data; it does not by itself identify a neural
   channel, a clinical deficit, or a causal process.

## Limits and version notes

The curve is a parametric model for a synthetic observer. With a fixed
`γ` and `δ`, a small dataset may trade slope against lapse; the `fit` package
requires these rates to be supplied by the caller. Real observers can show
non-Weibull behavior, criterion changes, adaptation and lapses that are not
constant. This tutorial does not establish human accuracy or reliability.

The `observer` package and its `Curve` API are present in the published
`0.6.0` release (and earlier `0.5.0`). The command above runs the repository
example from the `0.6.0` source checkout; the same public calls can be used in
a consumer module installed with `moon add pu-007/gaborsight-science@0.6.0`.
The independent check here also uses the source checkout's Python validator.

## Rebuild and references

```bash
moon run examples/weibull_curves --target js | python3 validation/weibull_curves.py
python3 validation/weibull_curves_figure.py <saved-output> docs/images/weibull-curves.svg
```

References for the model and its interpretation:

- Macmillan, N. A. & Creelman, C. D. (2005). *Detection Theory: A User's
  Guide* (2nd ed.). Lawrence Erlbaum.
- Kingdom, F. A. A. & Prins, N. (2016). *Psychophysics: A Practical
  Introduction* (2nd ed.). Academic Press.
- Wichmann, F. A. & Hill, N. J. (2001). The psychometric function: I.
  Fitting, sampling, and goodness of fit. *Perception & Psychophysics*,
  63(8), 1293–1313. <https://doi.org/10.3758/BF03194544>
- Quick, R. F. (1974). A vector-magnitude model of contrast detection.
  *Kybernetik*, 16(2), 65–67. <https://doi.org/10.1007/BF00271628>
