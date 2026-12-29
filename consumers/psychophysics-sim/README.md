# Psychophysics simulation CLI

A standalone, headless MoonBit tool for experiment designers. It configures a
synthetic Weibull observer and a 3-down/1-up staircase, runs a deterministic
ensemble of sessions, reports estimate success, bias, error, RMSE, trial
counts, failure reasons and stop reasons, can write one full trajectory, and
runs a fixed-level Weibull fit check. It is an independent consumer module of
`pu-007/gaborsight-science`: it has its own `moon.mod`, depends only on the
published Science package, and uses no Lab, Rabbita, browser, or private
Science source.

| | |
|---|---|
| Module | `gaborsight-consumers/psychophysics-sim` (standalone, not published separately) |
| Science requirement | `pu-007/gaborsight-science@0.5.0` (published registry API) |
| Verified toolchain | `moon 0.1.20261218`, `moonc v1.0.0-rc3+59b6157b9` |
| Verified target | `native` on Windows (MSVC) |
| Tests | `moon test --deny-warn` (6 unit tests) |
| Public APIs used | `observer.Curve`, `observer.Observer`, `observer.simulate_session`, `staircase.SessionConfig`, `staircase.EstimateReason`, `fit.FitConfig`, `fit.Observation`, `fit.fit_weibull` |

## What it outputs

- JSON (default) or CSV summary of an ensemble, with the full configuration
  echoed for replay.
- `estimated` / `estimate_rate`, mean estimate, mean signed error, mean
  absolute error, and RMSE against both the staircase target level and the
  true Weibull threshold.
- Mean valid trials, mean reversals, mean `log10_sd`, bound-hit rate, counts
  of every `EstimateReason` failure (`no_valid_responses`, `not_stopped`,
  `insufficient_reversals`, `bound_dominated`,
  `unrepresentable_threshold`), and counts of every `StopReason`.
- Optional single-session trajectory CSV for `--trajectory` (every trial's
  level, probability, uniform draw, response, step, movement, reversal and
  PRNG state before/after), with its seed and terminal estimate summarised in
  JSON.
- A deterministic `fit_check` using `@observer.Observer` at fixed levels and
  `@fit.fit_weibull` with the configured guess/lapse rates and the staircase
  bounds as fit bounds.

### Target level vs true threshold

The Science `Curve` threshold parameter is the Weibull threshold (63.2% of
the way from guess to lapse), whereas a 3-down/1-up staircase converges near
`2^(-1/3) = 79.37%` correct. The tool therefore reports:

- `observer.threshold` — the configured true Weibull threshold.
- `observer.target_level` — `curve.level_for_accuracy(0.7937005259840998)`,
  the expected convergence level of the 3-down/1-up rule.
- `mean_error_vs_target` / `rmse_vs_target` — error of staircase estimates
  against `target_level` (the meaningful convergence check).
- `mean_error_vs_true_threshold` / `rmse_vs_true_threshold` — the same
  estimates against the Weibull threshold, exposed separately so the two
  quantities are not confused.

`mean_estimate`, error and RMSE fields are `null` in JSON (empty in CSV) when
no session produced an estimate; failure counts then explain why.

## Quickstart (under 5 minutes)

From this directory:

```bash
moon run cmd -- --help
moon run cmd -- --output summary.json --trajectory trajectory.csv
moon run cmd -- --format csv --output summary.csv
```

The default run simulates 200 sessions with the true Weibull curve
`threshold=0.4, slope=2, guess_rate=0.5, lapse_rate=0.02` and the
research-like linear staircase (`start=0.4`, bounds `0.1–0.9`, step `0.05`,
4 reversals, 30 max valid trials, discard 1 reversal, min 3 used reversals),
seeds `1..200`, plus a fit check with 8 levels × 16 repeats at seed 1. Its
real output (committed as `samples/summary.json` and `samples/summary.csv`) is:

```text
estimated: 191 / 200 (95.5%)
mean_estimate: 0.3900439798950895
mean_error_vs_target: 0.0009053106027878677
mean_absolute_error_vs_target: 0.04850401276138765
rmse_vs_target: 0.06230754597924944
mean_error_vs_true_threshold: -0.009956020104910535
rmse_vs_true_threshold: 0.06309146562727912
mean_valid_trials: 19.255
mean_reversals: 3.945
failure_reasons.insufficient_reversals: 9
stop_reasons.reversal_target: 191
stop_reasons.valid_trial_limit: 9
fit_check: threshold 0.3773942685935539, slope 4, evaluations 921,
           observations 128, at_boundary true
```

This matches the `research-linear-30` ensemble in Science's own
`examples/staircase_robustness` for the baseline observer (191/200 estimates,
RMSE 0.0623, mean valid trials 19.26), while the tool is configurable rather
than hard-coded to that study. The 9 misses are all
`InsufficientReversals` under the short 30-trial cap; the fit check hits the
configured slope upper bound 4.0 at this sample size, which is reported
honestly as `at_boundary: true` rather than hidden.

To use the module from a clean copy outside the Science checkout:

```bash
cp -r consumers/psychophysics-sim ~/my-psychophysics-sim
cd ~/my-psychophysics-sim
MOON_WORK=off moon test --deny-warn
MOON_WORK=off moon run cmd -- --simulations 20 --output clean.json
```

There is no local path in `moon.mod`; `MOON_WORK=off` keeps an enclosing
workspace manifest from changing dependency resolution.

## Configuration options

All options have defaults; every option is echoed into the JSON/CSV summary
and the two format families agree on the same run.

| Option | Default | Meaning |
|---|---:|---|
| `--threshold` | `0.4` | True Weibull threshold parameter, finite > 0 |
| `--slope` | `2` | Weibull slope, finite > 0 |
| `--guess-rate` | `0.5` | Guess rate in `[0, 1)`; use `0.25`/`0.5` for 4AFC/2AFC |
| `--lapse-rate` | `0.02` | Lapse rate in `[0, 1)`; `guess + lapse < 1` |
| `--start-level` | `0.4` | Staircase starting level inside bounds |
| `--min-level`, `--max-level` | `0.1`, `0.9` | Closed staircase bounds, `min < max` |
| `--step-domain` | `linear` | `linear` or `geometric` |
| `--decrease-step`, `--increase-step` | `0.05`, `0.05` | Positive linear steps when `--step-domain linear` |
| `--decrease-ratio`, `--increase-ratio` | `0.8`, `1.25` | Geometric ratios (`0<decrease<1`, `increase>1`) when `--step-domain geometric` |
| `--target-reversals` | `4` | Reversals needed to stop |
| `--max-valid-trials` | `30` | Maximum valid trials before `ValidTrialLimit` |
| `--discard-initial-reversals` | `1` | Initial reversals excluded from the estimate |
| `--min-used-reversals` | `3` | Minimum used reversals required for an estimate |
| `--simulations` | `200` | Number of sessions, seeds `seed..seed+N-1` |
| `--seed` | `1` | First observer seed in `1..=2147483646`; all derived seeds must stay in range |
| `--fit-points`, `--fit-repeats` | `8`, `16` | Fixed levels and observations per level in the fit check (fixed slope bounds `0.5..4.0`) |
| `--format` | `json` | `json` or `csv` |
| `--output`, `-o` | stdout | Write the summary to a file instead of stdout |
| `--trajectory` | none | Write one explicit-seed trajectory CSV to this path |
| `--trajectory-seed` | `--seed` | Seed for `--trajectory` |

Examples:

```bash
# 4AFC, shallow slope, high lapse, geometric steps
moon run cmd -- --guess-rate 0.25 --slope 1.5 --lapse-rate 0.05 \
  --step-domain geometric --decrease-ratio 0.8 --increase-ratio 1.25 \
  --simulations 100 --seed 1000 --format json --output 4afc.json

# One trajectory for inspection
moon run cmd -- --simulations 1 --seed 7 --trajectory one.csv --output one.json

# CSV summary for a spreadsheet or downstream plotting tool
moon run cmd -- --simulations 100 --format csv --output summary.csv
```

## Output formats

### JSON summary

The committed `samples/summary.json` is valid pretty-printed JSON with
`schema: "psychophysics-sim-summary-v1"`, `algorithm_versions` (`observer`,
`staircase`, `fit`), `observer`, `staircase`, `simulation`, `summary`,
`fit_check`, and optional `trajectory` blocks. It contains no timestamps or
absolute paths. Example shape:

```json
{
  "schema": "psychophysics-sim-summary-v1",
  "science_version_tested": "0.5.0",
  "observer": { "threshold": 0.4, "slope": 2, "guess_rate": 0.5,
                "lapse_rate": 0.02, "staircase_target_accuracy": 0.7937005259840998,
                "target_level": 0.3891386692923016 },
  "staircase": { "start_level": 0.4, "min_level": 0.1, "max_level": 0.9,
                 "step_domain": "linear", "decrease_step": 0.05,
                 "increase_step": 0.05, "target_reversals": 4,
                 "max_valid_trials": 30, "discard_initial_reversals": 1,
                 "min_used_reversals": 3 },
  "simulation": { "count": 200, "seed_first": 1, "seed_last": 200 },
  "summary": {
    "estimated": 191, "estimate_rate": 0.955,
    "mean_estimate": 0.3900439798950895,
    "mean_error_vs_target": 0.0009053106027878677,
    "mean_absolute_error_vs_target": 0.04850401276138765,
    "rmse_vs_target": 0.06230754597924944,
    "failure_reasons": { "insufficient_reversals": 9, "...": 0 },
    "stop_reasons": { "reversal_target": 191, "valid_trial_limit": 9, "none": 0 }
  },
  "fit_check": { "observations": 128, "threshold": 0.3773942685935539,
                 "slope": 4, "at_boundary": true },
  "trajectory": { "seed": 7, "trials": 15, "estimate_reason": "Estimated",
                  "threshold": 0.3979057207896392, "stop_reason": "ReversalTarget" }
}
```

### CSV summary

One header row and one data row with the same configuration and summary
values. The header has 49 columns including `step_domain`, `decrease`,
`increase` (the step or ratio selected by the domain), `target_level`,
`estimated`, `estimate_rate`, error/RMSE columns, failure counts, stop counts,
and fit columns. Missing optional numbers are empty fields.

### Trajectory CSV

Header:
`index,level_before,probability,uniform,correct,step,level_after,moved,reversal,state_before,state_after`.
The committed `samples/trajectory.csv` is seed 7 (15 trials, `Estimated`,
threshold `0.3979057207896392`, `ReversalTarget`) and every row corresponds to
one simulated valid response; the first rows show the deterministic PRNG and
3-down/1-up state chain.

## Errors

Invalid configurations exit with status 2 and write `error: ...` to standard
error; no partial summary is written. Representative cases:

| Input | Actual message |
|---|---|
| `--simulations 0` | `error: simulations must be positive, got 0` |
| `--threshold 0` | `error: threshold must be finite and positive` |
| `--guess-rate 0.6 --lapse-rate 0.5` | `error: guess_rate + lapse_rate must be below 1` |
| `--start-level 2` | `error: start_level must lie inside [min_level, max_level]` |
| `--min-used-reversals 10` | `error: target_reversals must cover discard_initial_reversals + min_used_reversals` |
| `--seed 0` | `error: seed must lie in 1..=2147483646, got 0` |
| `--seed 2147483646 --simulations 2` | `error: seed + simulations - 1 must not exceed 2147483646 (last seed would be 2147483647)` |
| `--fit-points 1` | `error: fit_points must lie in 2..=256, got 1` |
| `--step-domain logarithmic` | `error: unknown step domain 'logarithmic' (expected linear or geometric)` |
| `--trajectory-seed 0 --trajectory x.csv` | `error: trajectory seed must lie in 1..=2147483646, got 0` |
| `--format xml` | `error: unknown format 'xml' (expected json or csv)` |

## Tests

```bash
moon fmt --check
moon check --deny-warn
moon test --deny-warn
```

The 6 tests check that the default 200-seed run is deterministic and yields
the expected 191 estimates with mutually exclusive failure/stop counts, JSON
and CSV agree, trajectory CSV row counts and determinism, geometric step
selection, field-specific invalid configuration messages, and an impossible
one-trial session that reports zero estimates with `null` error fields instead
of crashing.

## Science API and version boundary

This module imports only public packages `observer`, `staircase`, and `fit`
from `pu-007/gaborsight-science@0.5.0`. It uses `Curve::new`,
`Curve::level_for_accuracy`, `simulate_session`, `SessionConfig::new`,
`EstimateReason`, `Observer::new`, `Observer::respond`, `FitConfig::new`,
`Observation::new`, and `fit_weibull`; it does not duplicate the staircase
simulation or fitting algorithm.

- Verified against the **published Mooncakes 0.5.0** package in a clean copied
  directory with `MOON_WORK=off` (`source.kind = "registry"`, tests 6/6).
- Also compiled and tested against the **0.6.0 candidate source** through a
  temporary `moon.work` workspace (`source.kind = "local"`, version 0.6.0,
  tests passed). No candidate-only symbol is called, so after 0.6.0 is
  published the switch is just:

  ```bash
  moon add pu-007/gaborsight-science@0.6.0
  moon test --deny-warn
  ```

- The 0.6.0 candidate `photometry.contrast_sensitivity` API was verified
  separately with an isolated source workspace probe; it returns `2` for
  `threshold=0.5`. The same probe with `MOON_WORK=off` fails resolution
  because 0.6.0 is not in the registry, and the same probe pinned to 0.5.0
  fails with `E4021` because `contrast_sensitivity` is not exported there.
  This is documented as a **0.6.0 candidate-only** check, not a registry
  install. A temporary probe is not part of this committed module.

See [docs/independent-consumers.md](../../docs/independent-consumers.md)
for the version matrix, isolation commands and ecosystem survey.
