# Simulated Observers and Measurement Bias

[Home](../../README.md) · [User Guide](../user-guide.md) · [简体中文](../zh-CN/tutorials/simulated-observers.md) · [Examples Gallery](../examples.md) · [Staircase reliability](staircase-reliability.md)

An staircase that produces a number is not automatically a good
measurement. With 12 trials, 2 reversals, discrete steps and a bounded
range, the same observer can end with no estimate or with a threshold far
from the 79.37% target. Before running human participants, you can test
the procedure on a **simulated observer** whose curve is known, then
measure bias, spread, completion rate and boundary hits across many seeds.

This tutorial uses the deterministic Weibull observer and the existing
`examples/staircase_robustness` ensemble. It explains what the simulation
guarantees, what it cannot guarantee, and how to read the three summary
statistics: completion rate, bias and RMSE.

## The simulated observer contract

`pu-007/gaborsight-science/observer` provides two deterministic pieces:

- `Curve::new(threshold~, slope~, guess_rate~, lapse_rate~)` defines the
  Weibull curve from [the previous tutorial](weibull-psychometric.md).
- `Observer::new(curve~, seed~)` accepts integer seeds `1..=2147483646`.
  Each `respond(level~)` advances the state exactly once with
  `state_after = (48271 × state_before) mod 2147483647`, forms
  `uniform = (state_after − 1) / 2147483646`, and returns
  `correct = uniform < p(level)` together with both states and the
  probability. No host clock or global random source is read.

`simulate_session(curve~, config~, seed~)` runs a real
`@staircase.Session` from its configured starting level: it draws one
response at the current level, submits exactly one valid response, and
repeats until the session stops. Every trial keeps the level, probability,
uniform draw, outcome, transition, reversal flag and state chain so the
run can be replayed independently.

## What the ensemble measures

For a fixed curve and staircase configuration, run seeds `1..=S` and
collect the sessions that return `EstimateReason::Estimated`.

| Quantity | Definition | Why it matters |
|---|---|---|
| `estimated_rate` | estimated sessions / `S` | Missing estimates are not failures to ignore; they change the effective sample and can bias summaries |
| `bias` | mean estimated threshold − target level | Systematic offset from the intended accuracy point |
| `variance`, `sd` | sample variance / SD of estimated thresholds | Between-session spread among completed sessions |
| `rmse` | `sqrt(mean((estimate − target)²))` over completed sessions | Combines bias and variance on the threshold scale |
| `mean_log10_sd` | mean within-session `log10_sd` of used reversal levels | Internal spread of reversals inside one session, **not** a standard error |
| `mean_valid_trials` | mean valid trials submitted | Cost of the configuration |
| `bound_hit_rate` | bound hits / valid trials | How often clipping or the bounds dominate the run |

The target is the curve level whose accuracy matches the staircase's
nominal point. For an ideal equal-step 3-down/1-up rule with independent
trials at fixed accuracy `p`, the drift balances when `p³ = 1 − p`;
solving gives `p ≈ 0.7937005`. With the baseline curve
(`T=0.4, β=2, γ=0.5, δ=0.02`), that target level is `0.3891386692923016`,
not `0.4`. The bias summary is therefore relative to the staircase's
operating point, not to the Weibull scale parameter `T`.

![Staircase RMSE and estimate rate across eight simulated Weibull observer curves and four staircase configurations.](../images/staircase-config-matrix.svg)

*Plate: reuses the deterministic output of [examples/staircase_robustness/main.mbt](../../examples/staircase_robustness/main.mbt) (8 curves × 4 configs × 200 seeds, independent replay by [validation/staircase_robustness.py](../../validation/staircase_robustness.py)); no new measurements were generated for this figure. Left: RMSE vs each curve's 79.37% target. Right: fraction of seeds returning an estimate. [Full-size SVG](../images/staircase-config-matrix.svg) · [Rebuild](../gallery.md#tutorial-figures)*

## Read the actual ensemble output

Run from the repository root of the `0.6.0` source candidate:

```bash
set -o pipefail
moon run examples/staircase_robustness --target js | python3 validation/staircase_robustness.py
moon test observer --target all --deny-warn
```

The independent Python replay prints:

```text
32 ensembles (200 seeds each) and 114 trajectory rows match independent Python replay
```

The baseline observer rows in the MoonBit output (each line contains more
audit fields; key values shown here from the actual output) are:

```text
curve label=baseline threshold=0.4 slope=2 guess=0.5 lapse=0.02 target=0.3891386692923016
ensemble curve=baseline config=lab-short-linear seeds=200 estimated=158 estimated_rate=0.79 insufficient_reversals=42 mean_threshold=0.38281228826676605 bias=-0.006326381025535566 rmse=0.06666439932565638 mean_valid_trials=9.74
ensemble curve=baseline config=lab-short-geometric seeds=200 estimated=177 estimated_rate=0.885 insufficient_reversals=23 mean_threshold=0.3772858933787526 bias=-0.011852775913548996 rmse=0.11148368183655771 mean_valid_trials=9.205
ensemble curve=baseline config=research-linear-30 seeds=200 estimated=191 estimated_rate=0.955 insufficient_reversals=9 mean_threshold=0.3900439798950895 bias=0.0009053106027878677 rmse=0.06230754597924944 mean_valid_trials=19.255
ensemble curve=baseline config=research-linear-60 seeds=200 estimated=199 estimated_rate=0.995 insufficient_reversals=1 mean_threshold=0.39193542906844675 bias=0.00279675977614513 rmse=0.04195341629405163 mean_valid_trials=29.765
```

Four things are visible:

1. The short 12-trial linear config produces an estimate in only `158/200`
   (79%) of runs even for a well-behaved observer; the missing reason is
   `insufficient_reversals` (42 runs). A completed demo session can still
   finish without a threshold, and a reported threshold is conditional on
   completion.
2. Its bias is small (`−0.0063`) yet its RMSE (`0.0667`) is larger than
   the bias because of between-session noise. Short geometric steps have
   slightly better completion (`177/200`) but much larger RMSE (`0.1115`)
   and reversal spread.
3. Longer 30- and 60-trial configs reduce RMSE to `0.0623` and `0.0420`
   and raise completion to `191/200` and `199/200`, at roughly 2–3× the
   mean valid trials (`19.3` and `29.8` versus `9.7`).
4. The extreme observer (`T=0.95`, outside the configured `0.1–0.9`
   bounds) shows a large unavoidable bias in the full output even when the
   session completes: the bounds, not the observer, determine the top
   level. Configure the level range to cover the observer range you intend
   to measure.

## What the simulation is and is not

It is a deterministic property check: same seed and configuration give the
same response chain, and the independent Python replay checks the arithmetic
and state transitions. It is **not** evidence that human observers follow
this Weibull curve or that these numbers transfer to a lab. It also does
not test trial-order randomization, invalid trials, display timing,
adaptation, practice or criterion changes; those belong to the host
protocol.

A passed example or a 100%-completion simulation does not prove a threshold
is scientifically reliable. Report the observer curve, seed set, config,
estimate rate, bias, RMSE, mean trials, boundary hits and missing reasons
together. For exact session-level stopping and reversal rules, see
[Staircase Reliability](staircase-reliability.md).

## Common errors

- **Looking only at completed sessions.** If most seeds fail to reach
  `min_used_reversals`, the mean of the few completed thresholds is a
  selected subset. Always report `estimated_rate` and missing reasons.
- **Comparing bias against `T` instead of the operating point.** The
  staircase targets ~79.37% correct; for the baseline curve that level is
  `0.3891`, not `0.4`.
- **Treating `log10_sd` as a confidence interval or standard error.**
  It is the sample SD of the used reversal levels inside one session.
- **Choosing one lucky seed.** The example uses seeds `1..=200`; a single
  trajectory can look converged or diverge for reasons unrelated to the
  procedure.
- **Ignoring the observer's lapse/guess/slope.** Same `T` with a 4AFC
  guess rate or high lapse changes the target level and difficulty; the
  ensemble includes those cases to show the effect.
- **Claiming human reliability from synthetic runs.** The simulation
  validates the algorithm under its model assumptions, not vision science
  outcomes.

## Version notes, rebuild and references

The `observer` package is in Mooncakes `0.5.0`; the commands run from the
`0.6.0` source candidate checkout. To reproduce the summary, run the two
commands above. To rebuild the matrix figure from the saved output:

```bash
moon run examples/staircase_robustness --target js > /tmp/robustness.out
python3 validation/staircase_matrix_figure.py /tmp/robustness.out docs/images/staircase-config-matrix.svg
```

References:

- Levitt, H. (1971). Transformed up-down methods in psychoacoustics.
  *Journal of the Acoustical Society of America*, 49(2B), 467–477.
  <https://pubmed.ncbi.nlm.nih.gov/5541744/>
- García-Pérez, M. A. (1998). Forced-choice staircases with fixed step
  sizes: asymptotic and small-sample properties. *Vision Research*,
  38(12), 1861–1881. <https://pubmed.ncbi.nlm.nih.gov/9797963/>
- Treutwein, B. (1995). Adaptive psychophysical procedures. *Vision
  Research*, 35(17), 2503–2522.
  <https://pubmed.ncbi.nlm.nih.gov/8593923/>
- [observer guide](../../observer/README.md) · [staircase guide](../../staircase/README.md)
