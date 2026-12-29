# Independent consumers and MoonBit research tooling examples

[Home](../README.md) · [Docs Index](README.md) · [简体中文](zh-CN/independent-consumers.md)

This page documents two standalone consumer tools built on the public
GaborSight Science API. They are ordinary MoonBit command-line modules in
`consumers/`, each with its own `moon.mod`, installable dependency declaration,
README, tests, and committed real output. The goal is to show that Science is
usable as an independent library without Lab, Rabbita, a browser, a database,
or this workspace: each tool resolves only `pu-007/gaborsight-science@0.5.0`
from Mooncakes and calls public packages.

These consumers are **project-provided examples**, not third-party adoption.
They demonstrate the module boundary and reuse value, but they should not be
cited as external communities adopting Science.

## Layout and publishing boundary

```text
consumers/
  gabor-stimulus-cli/     # independent module: stimulus generator CLI
  psychophysics-sim/      # independent module: experiment design simulator
```

The Science root `.moonignore` excludes `/consumers/` from `moon package` and
`moon publish`, while keeping the library's existing ignore rules. Verified
with `moon package --list`: no `consumers\...` entry appears in the candidate
archive (only the documentation image filename contains the word
"consumers"). The consumers therefore do not change the published package
contents, public API, existing performance benchmark directory, or root
README. Each consumer has its own module name
(`gaborsight-consumers/gabor-stimulus-cli`,
`gaborsight-consumers/psychophysics-sim`) and is not separately published.

## Consumer A: Gabor stimulus CLI

[Consumer README](../consumers/gabor-stimulus-cli/README.md)

A batch/positioned Gabor stimulus generator that emits binary P5 PGM or raw
`gray8` plus a deterministic JSON manifest. It has three subcommands:

- `single`: one target with size, frequency, direction, phase, contrast,
  Gaussian envelope (`sigma_u_deg`, `sigma_v_deg`), position, background,
  quantization mode, format, and display geometry.
- `batch`: frequency × direction × phase × contrast sweep with stable
  zero-padded filenames and one manifest.
- `layout`: JSON configuration for one or more positioned targets composited by
  `frame.generate_layout`.

Quick start from the consumer directory:

```bash
moon run cmd -- single --output out.pgm
moon run cmd -- batch --width-px 128 --height-px 128 \
  --frequencies 2,4 --directions 0,45 --phases 0 --contrasts 0.4 \
  --output-dir out-batch
moon run cmd -- layout --config samples/two-targets.json
```

The default 256×256 single render writes 65,551 bytes (15-byte PGM header +
65,536 gray bytes) and a replayable manifest. The centre pixel of the
default render is 218, matching the documented Science 5×5 centre sample. The
manifest contains no timestamps or absolute paths and records the display,
quantization mode, target parameters, requested and pixel-grid centre,
per-target window, format and file size.

![Four actual Gabor outputs: 2 cpd 0°, 2 cpd 45°, 4 cpd 0°, 4 cpd 45°](images/independent-consumers-gabor.png)

*Actual pixels from `consumers/gabor-stimulus-cli/samples/batch/gabor-000..003.pgm`,
assembled by `moon run tools/sheet -- ...` (292×292 PNG). Panels: top-left
2 cpd 0°, top-right 2 cpd 45°, bottom-left 4 cpd 0°, bottom-right 4 cpd 45°;
phase 0°, contrast 0.4, 128×128, nearest quantization, background linear 0.5.*

Committed sample outputs live in
`consumers/gabor-stimulus-cli/samples/` (`minimal.pgm`,
`minimal.manifest.json`, `batch/gabor-000..003.pgm`,
`batch/manifest.json`, `two-targets.pgm`, `two-targets.manifest.json`).
The module has 7 black-box tests and uses only public `geometry`, `photometry`,
`frame`, and `gabor` error interfaces.

## Consumer B: Psychophysics simulation CLI

[Consumer README](../consumers/psychophysics-sim/README.md)

A configurable headless experiment-design simulator that runs the existing
deterministic observer and staircase session, reports ensemble statistics and
failure reasons, writes single trajectories, and adds a fixed-level Weibull
fit check with the public `fit` API. Configuration options cover the true
threshold, slope, guess rate, lapse rate, staircase bounds, linear or
geometric steps, max valid trials, reversal stop/discard/use counts, number of
simulations, seed, fit points/repeats, JSON/CSV format, optional output file,
and optional trajectory path/seed.

Quick start from the consumer directory:

```bash
moon run cmd -- --output summary.json --trajectory trajectory.csv
moon run cmd -- --format csv --output summary.csv
moon run cmd -- --guess-rate 0.25 --step-domain geometric \
  --simulations 100 --seed 1000 --format json
```

The committed default sample (`samples/summary.json`, `samples/summary.csv`,
`samples/trajectory.csv`) uses true `threshold=0.4, slope=2, guess=0.5,
lapse=0.02`, the research-like linear staircase (`start=0.4`, bounds `0.1–0.9`,
step `0.05`, 4 reversals, 30 max valid trials, discard 1, min used 3), seeds
`1..200`, and 8×16 fit observations:

| Quantity | Actual default output |
|---|---:|
| Estimated sessions | 191 / 200 (95.5%) |
| Mean estimate | 0.3900439798950895 |
| Mean signed error vs staircase target | 0.0009053106027878677 |
| Mean absolute error vs staircase target | 0.04850401276138765 |
| RMSE vs staircase target | 0.06230754597924944 |
| Mean signed error vs true Weibull threshold | -0.009956020104910535 |
| RMSE vs true Weibull threshold | 0.06309146562727912 |
| Mean valid trials | 19.255 |
| Mean reversals | 3.945 |
| Failure reason counts | `insufficient_reversals: 9`, all other reasons 0 |
| Stop reason counts | `reversal_target: 191`, `valid_trial_limit: 9` |
| Fit check (8 levels × 16 repeats, seed 1) | threshold 0.3773942685935539, slope 4, logL -46.256523948494724, 921 evaluations, `at_boundary: true` |
| Trajectory seed 7 | 15 trials, `Estimated`, threshold 0.3979057207896392, `ReversalTarget` |

This reproduces the baseline `research-linear-30` numbers in Science's own
robustness example (191/200, RMSE ≈ 0.0623, mean valid trials ≈ 19.26) from a
configurable tool. The tool separates the Weibull threshold parameter from the
3-down/1-up convergence target (`curve.level_for_accuracy(0.7937005259840998)`)
and reports error/RMSE against both, so the expected ~79.37% staircase target
bias is not mislabelled as estimator error. The module has 6 tests and uses
public `observer`, `staircase`, and `fit` APIs only.

## Public API reuse map

| Consumer concern | Public Science API |
|---|---|
| Display mm/px/distance geometry and target offset pixels | `geometry.Display::new`, `offset_px`, `position_deg`, `px_per_mm` |
| Checked linear background light | `photometry.LinearLight::new` |
| Single/multi-target rendering, clipping windows, limits | `frame.generate_layout`, `frame.Target`, `frame.Window`, `frame.PlacedTarget`, `frame.Mode`, `frame.pixel_limit` |
| Structured error categories | `frame.LayoutError`, `frame.FrameError`, `geometry.GeometryError`, `gabor.GaborError`, `photometry.PhotometryError` |
| Weibull observer and replayable sessions | `observer.Curve::new`, `Curve::level_for_accuracy`, `simulate_session`, `Observer::new`, `Observer::respond` |
| Staircase configuration and estimates | `staircase.SessionConfig::new`, `StepDomain`, `EstimateReason` |
| Deterministic MLE fit check | `fit.FitConfig::new`, `fit.Observation::new`, `fit.fit_weibull` |

Neither module imports private Science files, internal packages, Lab, Rabbita,
browser APIs, a database, or a parent workspace.

## Version boundary and clean-install verification

Baseline: Science `ddcf32b159a00c14213122f7a21757ea053fb902` (main `0.6.0`
candidate); Mooncakes latest published version `0.5.0`. Verification date:
2026-12-29, Windows native, `moon 0.1.20261218` / `moonc
v1.0.0-rc3+59b6157b9`. No `moon add <local path>`, no registry upload, and no
local path appears in any committed `moon.mod`.

### 1. Published Mooncakes 0.5.0 in a clean isolated copy

Both consumer directories were copied to a fresh scratch directory outside
the Science checkout, with `MOON_WORK=off` so an enclosing workspace could not
inject local sources:

```bash
# run from a clean copy of consumers/gabor-stimulus-cli or consumers/psychophysics-sim
MOON_WORK=off moon tree --json
MOON_WORK=off moon test --deny-warn
MOON_WORK=off moon check --deny-warn
MOON_WORK=off moon run cmd -- ...   # small single / simulation outputs
```

Observed `moon tree --json` dependency entries (both consumers):

```json
{"name":"pu-007/gaborsight-science","version":"0.5.0","source":{"kind":"registry"},"workspace_member":false}
```

Observed results: consumer A tests **7/7 passed**, consumer B tests **6/6
passed**, both `moon check --deny-warn` clean, and both CLIs produced files
(`8×8` PGM + manifest; 5-simulation JSON summary). This verifies the published
0.5.0 package provides the API these tools need.

### 2. 0.6.0 candidate source in an explicit temporary workspace

A fresh scratch workspace contained a source copy of the 0.6.0 candidate
(Science packages needed by the consumers) and copies of both consumers, with
a temporary `moon.work`:

```moonbit
members = [
  "./science",
  "./gabor-stimulus-cli",
  "./psychophysics-sim",
]
```

Run in the consumer members:

```bash
moon tree --json    # Science entry: version 0.6.0, source.kind = "local", workspace_member = true
moon check --deny-warn
moon test --deny-warn
```

Both consumers compiled and all tests passed against the 0.6.0 candidate
source. The consumers use no 0.6.0-only symbol. The temporary `moon.work` and
source copy are verification scaffolding, not committed files.

### 3. 0.6.0 candidate-only API probe

The 0.6.0 candidate adds `photometry.contrast_sensitivity`. A tiny temporary
probe module importing `pu-007/gaborsight-science@0.6.0` was checked three
ways:

| Probe setup | Result |
|---|---|
| Workspace member `./science` copied from 0.6.0 source (`source.kind = "local"`) | `moon run .` prints `contrast_sensitivity(0.5) = 2` |
| Same probe with `MOON_WORK=off` | exits with resolution error: `version 0.6.0 was not found in the registry` |
| Same source pinned to `@0.5.0` with `MOON_WORK=off` (registry) | exits 1 with `E4021` / `Value contrast_sensitivity not found in package photometry` |

This explicitly marks the candidate API as 0.6.0-only and proves the local
source run is not a disguised registry install.

### 4. Minimal switch after 0.6.0 is published

No consumer source change is required. Once `pu-007/gaborsight-science@0.6.0`
is published and verified, run in each consumer directory:

```bash
moon add pu-007/gaborsight-science@0.6.0
moon test --deny-warn
```

If a consumer later adopts `contrast_sensitivity`, update its `moon.mod`
import to `@0.6.0`, replace the threshold-to-sensitivity calculation with the
public call (no copied formula), and record that adoption in this page and the
consumer README. Until then, keep consumers pinned to the registry version
they were verified with (`0.5.0`).

## Mooncakes ecosystem survey (2026-12-29)

Queries were run with `moon search <keyword> --limit 8` against the current
Mooncakes registry from the Science checkout; package pages and repositories
were cross-checked with web search on the same date. Versions and download
counts are snapshots and can change. This is a survey of related building
blocks, not a performance comparison, and it does not support any claim that
Science is the only, first, or fastest project.

| Area | Found projects (observed version) | Relationship to Science |
|---|---|---|
| Scientific computing | [`ks250206/moonScienceCore@0.6.0`](https://mooncakes.io/docs/ks250206/moonScienceCore) | General math data types, linear algebra, optimization, FFT, signal processing, special functions, curve fitting. Complementary numeric foundation; Science focuses on visual-angle units, display geometry, Gabor/photometry, frames and psychophysical sessions. Not a dependency. |
| Numerical optimization / curve fitting | [`yyyt0807/curvefit@0.2.1`](https://mooncakes.io/docs/yyyt0807/curvefit), [`moonbitstack/moonopt@0.2.4`](https://mooncakes.io/docs/moonbitstack/moonopt), [`Freon793/moonopt@0.6.0`](https://mooncakes.io/docs/Freon793/moonopt) | General bounded residual/nonlinear least squares, LP/QP/MILP/BO and derivative-free optimization. Science `fit` is a small deterministic Weibull MLE intended for synthetic validation; `curvefit` can serve as an independent generic optimizer for other models. |
| Statistics | [`moonbitstack/moonstat@0.2.4`](https://mooncakes.io/docs/moonbitstack/moonstat), [`Quietcatalpa/regdiag@0.4.1`](https://mooncakes.io/docs/Quietcatalpa/regdiag), [`hxiuzheng/robust_stats@0.2.2`](https://mooncakes.io/docs/hxiuzheng/robust_stats) | Distributions, hypothesis tests, resampling, GLM, regression diagnostics, robust statistics. Complementary for analysing exported simulation/session CSVs; consumer B computes its own deterministic ensemble summaries without adding a dependency. |
| Image generation / codecs | [`mizchi/image@0.5.0`](https://mooncakes.io/docs/mizchi/image), [`moonbitstack/moonimage@0.4.2`](https://mooncakes.io/docs/moonbitstack/moonimage), [`walkzzz/image.mbt@0.1.65`](https://mooncakes.io/docs/walkzzz/image.mbt), [`gaato/png@0.1.4`](https://mooncakes.io/docs/gaato/png), [`TryAndRun-TvT/png-moon@0.1.4`](https://mooncakes.io/docs/TryAndRun-TvT/png-moon), [`Nanaloveyuki/image@0.2.3`](https://mooncakes.io/docs/Nanaloveyuki/image) | Pure-MoonBit PNG/BMP/JPEG/WebP/PNM codecs and image processing. Consumer A deliberately keeps PGM/gray8 output and zero image dependencies; these codecs are candidates for an optional PNG export, not required for reproducible PGM bytes. The included sheet tool writes a small PNG with the standard library only. |
| Visualization | [`moonbit-community/moonplot@0.19.0`](https://mooncakes.io/docs/moonbit-community/moonplot), [`moonbitstack/moonplot@0.2.6`](https://mooncakes.io/docs/moonbitstack/moonplot) | Plotting to SVG/PNG/PDF and Vega-Lite-style specifications. Could consume consumer B JSON/CSV or Science session output for plots; Science currently ships deterministic SVG/WebP plates and stdlib Python figure helpers. |
| Experiment design / tracking | [`pla678889/moon-experiment@0.2.3`](https://mooncakes.io/docs/pla678889/moon-experiment), [`AlexenderSokolov/moontrack@0.1.0`](https://mooncakes.io/docs/AlexenderSokolov/moontrack), [`caassien/moonbit-synthetic-vision@0.3.0`](https://mooncakes.io/docs/caassien/moonbit-synthetic-vision) | A/B testing and causal analysis, ML/research experiment tracking, deterministic synthetic vision fixtures. Complementary experiment infrastructure; none of these returned the visual psychophysics workflow (display-calibrated Gabor stimuli, luminance/sRGB checks, staircase observers, Weibull fitting). Synthetic vision fixtures target CV algorithm tests rather than calibrated visual stimuli. |
| Signal / vision libraries | [`hwlxmm/dsp@0.1.0`](https://mooncakes.io/docs/hwlxmm/dsp), [`walkzzz/image.process@0.1.193`](https://mooncakes.io/docs/walkzzz/image.process) | DSP includes Gabor transforms for time-frequency/audio analysis; image processing includes Gabor feature filters for computer vision. These are signal/feature tools, not stimulus generators with display geometry, linear-light photometry and psychophysical experiment APIs. |
| Direct psychophysics search | `moon search psychophysics` returned only `pu-007/gaborsight-science@0.5.0`; `moon search staircase` returned Science plus an unrelated SSH package; `moon search stimulus` returned Science and unrelated projects | In these search results on 2026-12-29 no other package returned a comparable visual psychophysics stimulus/session workflow. This is a search-result observation, not an ecosystem-wide uniqueness claim. `pu-007/gaborsight-lab@0.5.0` is the internal downstream application, not an external adopter. |

## Reproducing the checks

```bash
cd consumers/gabor-stimulus-cli
moon fmt --check && moon check --deny-warn && moon test --deny-warn   # 7 tests
moon run cmd -- single --output out.pgm
moon run tools/sheet -- out-sheet.png samples/batch/gabor-000.pgm \
  samples/batch/gabor-001.pgm samples/batch/gabor-002.pgm samples/batch/gabor-003.pgm

cd ../psychophysics-sim
moon fmt --check && moon check --deny-warn && moon test --deny-warn   # 6 tests
moon run cmd -- --output summary.json --trajectory trajectory.csv
moon run cmd -- --format csv --output summary.csv
```

From the repository root, the library checks remain:

```bash
moon fmt --check
moon check --deny-warn
moon test --deny-warn
moon package --list     # confirm no consumers/ entries are packaged
```

## Scope and limitations

- Both tools are synthetic, deterministic, and offline; they do not measure
  human performance, display hardware, browser rendering, or clinical validity.
- Consumer A does not integrate a PNG codec; PGM/gray8 remain the primary
  outputs, and the sheet helper is only a dependency-free inspection aid.
- Consumer B's fit check is a fixed-level sanity check of the deterministic
  `fit` API, not a confidence interval or coverage study. Its sample fit hits
  the slope upper bound and reports `at_boundary: true`.
- These are project-provided consumers, not external third-party adoption.
- No consumer was published to Mooncakes; 0.6.0 remains a candidate until
  authorized release.
