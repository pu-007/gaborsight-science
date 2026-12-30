# Method of Constant Stimuli

[Home](../../README.md) · [User Guide](../user-guide.md) · [简体中文](../zh-CN/tutorials/constant-stimuli.md) · [Examples Gallery](../examples.md) · [Fit likelihood](fit-likelihood.md)

In the **method of constant stimuli**, the experimenter chooses a fixed set
of stimulus levels in advance and presents each level many times in a
predetermined (usually randomized) order. Unlike an adaptive staircase,
the level never changes because of the previous answer. This gives a direct
picture of the whole psychometric function, but it spends trials away from
the interesting region and depends strongly on choosing a level range that
straddles the transition.

Science does not provide a constant-stimuli scheduler API; the host
presents the fixed levels and records responses. The existing `observer`
and `fit` packages can simulate the responses and fit the resulting
observations. This tutorial shows that composition and separates the
host-owned design choices from the library calls.

## Design and likelihood

Choose `K` levels `x₁ < ... < x_K` in one unit (for example nominal
Michelson contrast) and `n_k` trials at each level. For level `k`, let
`k_k` be the number of correct responses out of `n_k`. The binomial
likelihood for the Weibull parameters `(T, β)` with fixed `γ, δ` is

```text
L(T, β) = Π_k p_k^k_k · (1 − p_k)^(n_k − k_k)
ln L    = Σ_k [ k_k ln p_k + (n_k − k_k) ln(1 − p_k) ]
```

The `fit` package consumes individual `Observation(level~, correct~)`
records, not aggregated counts; feed one record per trial. Its deterministic
optimizer is described in [Likelihood, Fit Quality and Uncertainty](fit-likelihood.md).
The fitted curve's threshold at a target accuracy `a` is obtained with
`fit.curve.level_for_accuracy(accuracy~ a)` under `γ < a < 1 − δ`.

Practical parameter effects:

- **Level range.** If all levels below the transition are answered at
  chance and all above are near ceiling, the fit is controlled by bounds
  and reports `at_boundary = true`. Include levels near and on both sides
  of the expected transition.
- **Trials per level.** Binomial noise shrinks as `1/√n`; with a shallow
  slope or a small lapse, many trials are needed to distinguish curves.
- **Fixed guess/lapse rates.** `FitConfig` requires them; they are task
  parameters, not fitted values. Using 2IFC `γ=0.5` for a 4AFC task biases
  the curve.
- **Order.** The library does not randomize or counterbalance level order;
  the example uses fixed blocked order for deterministic replay. A real
  host should randomize trial order and audit invalid responses.

![Constant stimuli: observed proportions at eight fixed contrast levels with Wilson 95% intervals, fitted and true Weibull curves.](../images/constant-stimuli.svg)

*Plate: actual deterministic output of [examples/constant_stimuli/main.mbt](../../examples/constant_stimuli/main.mbt) (`constant-stimuli-v1`): 8 fixed levels × 20 trials, seed 2025, true `T=0.4, β=2, γ=0.5, δ=0.02`. Points are observed proportions with computed Wilson 95% intervals; curved lines are the fitted and true Weibull functions. [Full-size SVG](../images/constant-stimuli.svg) · [Rebuild](../gallery.md#tutorial-figures)*

## Run the example and read the output

From the repository root of the `0.6.0` source checkout:

```bash
set -o pipefail
moon run examples/constant_stimuli --target js | python3 validation/constant_stimuli.py
moon test fit --target all --deny-warn
```

Independent Python validation replays the deterministic observer and
grid/pattern fit without importing MoonBit code:

```text
160 fixed-level trials; fit threshold=0.393159911697 slope=1.87333297455
evaluations=977; max abs err=0
```

Complete actual output of `moon run examples/constant_stimuli --target js`:

```text
constant-stimuli-v1 observer-weibull-minstd-v1 weibull-fit-grid-v1
config seed=2025 trials_per_level=20 levels=0.1,0.2,0.25,0.4,0.5,0.6,0.75,0.9 truth_threshold=0.4 truth_slope=2 guess_rate=0.5 lapse_rate=0.02
observations count=160 final_state=1321910917
level value=0.1 trials=20 correct=13 proportion=0.65 model_probability=0.5290817298495316
level value=0.2 trials=20 correct=11 proportion=0.55 model_probability=0.6061756241257257
level value=0.25 trials=20 correct=15 proportion=0.75 model_probability=0.6552157538423701
level value=0.4 trials=20 correct=15 proportion=0.75 model_probability=0.8034178682377077
level value=0.5 trials=20 correct=17 proportion=0.85 model_probability=0.879386534167473
level value=0.6 trials=20 correct=19 proportion=0.95 model_probability=0.929408372210305
level value=0.75 trials=20 correct=20 proportion=1 model_probability=0.9657299761346438
level value=0.9 trials=20 correct=19 proportion=0.95 model_probability=0.9769617365948069
fit threshold=0.39315991169722325 slope=1.8733329745540759 guess_rate=0.5 lapse_rate=0.02 log_likelihood=-67.99431796764296 evaluations=977 at_boundary=false
threshold75 true=0.3430934088504159 fit=0.3337453137888604 abs_error=0.009348095061555484
```

At 20 trials per level, the empirical proportions fluctuate binomially
(for example `0.75` observed vs `0.803` model at `0.4`) and the fit
recovers `T=0.393` against truth `0.4` and `β=1.873` against `2`. The
75%-accuracy level is `0.3337` vs truth `0.3431` (absolute error
`0.00935`). One dataset does not establish bias or coverage; use
`likelihood_diagnostics` and the robustness ensemble for repeated-seed
checks.

The call pattern is simply:

```moonbit
let observation = @fit.Observation::new(level~, correct~)
let fit = @fit.fit_weibull(observations, config~)
let p75 = fit.curve.level_for_accuracy(accuracy=0.75)
```

See the full [example source](../../examples/constant_stimuli/main.mbt)
for the observer loop and fixed configuration.

## Common errors

- **Fitting aggregated counts as if they were one trial per level.**
  `fit_weibull` counts each `Observation`; a level with 20 trials needs 20
  records. Passing one record per level with a proportion is not possible
  because `correct` is a `Bool`.
- **Fixed levels that miss the transition.** Check the observed
  proportions and `at_boundary`; if all responses are near chance or
  ceiling, the data do not identify `T` and `β`.
- **Using the wrong guess rate or lapse rate.** For 2IFC detection
  `guess_rate=0.5`; for 4AFC `0.25`. Do not leave a default from another
  task.
- **Reporting the raw 75% interpolated proportion as a fitted threshold.**
  Observed proportions are binomial estimates; use the fitted curve when
  reporting a model threshold, and report the model/interval caveat.
- **Ignoring trial order.** Fixed order can mix time/adaptation with level;
  randomized order is an experimental-design requirement, not something
  the `fit` package does.
- **Treating a discrimination relative increment as detection contrast.**
  The level unit here is whatever the host presents; `1/C` conversion only
  applies to a valid detection threshold in `(0,1]`. See
  [Contrast sensitivity](contrast-sensitivity.md).

## Limits and version notes

The method of constant stimuli is a host-level experimental design, not a
new public API. The synthetic example uses fixed blocked order and 20
trials per level; it does not measure human perception. The fit returns a
point estimate without confidence intervals; see
[fit likelihood](fit-likelihood.md) for diagnostics built on public APIs.
`observer` and `fit` are present in Mooncakes `0.6.0` (and earlier `0.5.0`);
the example command runs from the `0.6.0` source checkout.

## Rebuild and references

```bash
moon run examples/constant_stimuli --target js | python3 validation/constant_stimuli.py
moon run examples/constant_stimuli --target js > /tmp/constant.out
python3 validation/constant_stimuli_figure.py /tmp/constant.out docs/images/constant-stimuli.svg
```

- Kingdom, F. A. A. & Prins, N. (2016). *Psychophysics: A Practical
  Introduction* (2nd ed.). Academic Press.
- Macmillan, N. A. & Creelman, C. D. (2005). *Detection Theory: A User's
  Guide* (2nd ed.). Lawrence Erlbaum.
- Wichmann, F. A. & Hill, N. J. (2001). The psychometric function: I.
  Fitting, sampling, and goodness of fit. *Perception & Psychophysics*,
  63(8), 1293–1313. <https://doi.org/10.3758/BF03194544>
- Green, D. M. & Swets, J. A. (1966). *Signal Detection Theory and
  Psychophysics*. Wiley.
