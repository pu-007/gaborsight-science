# Topic Coverage and Gap Matrix

[Home](../README.md) · [Docs Index](README.md) · [简体中文](zh-CN/topics.md) · [Methods & Validation](methods-and-validation.md) · [Benchmarks](benchmarks.md)

This index maps the 20 common psychophysics study topics to the
authoritative page in this repository and records both implementation and
documentation status. It is a navigation aid, not a second copy of the
formulas. Each linked page lists inputs, units, errors, runnable checks and
limits where those apply.

## How to read the status columns

**Implementation status** distinguishes library code from host
responsibilities and background only:

- **Implemented** — public packages perform the calculation/rendering with
  tests and independent references.
- **Partially implemented (host composition)** — building blocks exist, but
  the complete workflow/scheduler/data format is host-owned or planned;
  the linked tutorial shows exactly which part is runnable today.
- **Not implemented (background/plan)** — no public API; listed only to
  keep scope explicit.

**Documentation status** uses six categories:

| Label | Meaning |
|---|---|
| **Independent tutorial** | Problem, figure, math/units, runnable example with real output, verification, common errors and limits in one entry (EN + 中文 where noted) |
| **Scattered across pages** | Complete pieces live across several pages; this matrix names the entry points |
| **API reference only** | Signature/domain documentation and maybe an example; no end-to-end teaching path |
| **Index/concept only** | Only a topic index or conceptual mention |
| **Implemented, docs missing** | Code exists but no adequate explanation yet |
| **Not implemented / background** | Only general background or future plan exists |

## The 20 topics

| # | Topic | Implementation status | Documentation status | Authoritative entry | Gaps / notes |
|---:|---|---|---|---|---|
| 1 | Getting Started | Implemented toolchain checks and examples | Independent tutorial | [Quickstart](quickstart.md) · [简体中文](zh-CN/quickstart.md) | Windows native requires MSVC; verified 2026-12-29 with VS Build Tools 2026 / MSVC `14.52`; see [Windows native builds](quickstart.md#windows-native-builds). |
| 2 | Visual Angle and Display Calibration | Implemented (`geometry`) | Independent tutorial | [User Guide](user-guide.md) · [Geometry technical note](geometry.md) · [Sampling tutorial](tutorials/sampling-and-aliasing.md) · [Screen geometry SVG](images/screen-geometry.svg) | Physical display luminance and optical distance require separate measurement. |
| 3 | Spatial Frequency | Implemented conversions + sampling checks; multi-frequency scheduling is host-owned | Independent tutorial | [Multi-spatial-frequency experiments](tutorials/multi-spatial-frequency.md) · [简体中文](zh-CN/tutorials/multi-spatial-frequency.md) · [`examples/spacing`](../examples/spacing/main.mbt) | No multi-frequency experiment container API; record `f`, `σ`, calibration and per-frequency sampling. |
| 4 | Gabor Stimulus Generation | Implemented (`gabor`, `frame`) | Independent tutorial | [Gabor orientation tutorial](tutorials/gabor-orientation.md) · [`gabor` guide](../gabor/README.mbt.md) · [`frame` guide](../frame/README.mbt.md) | Full-canvas small-σ supports are rejected on envelope underflow; local windows are the supported path. |
| 5 | Photometry and Contrast | Implemented (`photometry`, `quantization`); `contrast_sensitivity` is available since 0.6.0 | Independent tutorial | [Contrast sensitivity tutorial](tutorials/contrast-sensitivity.md) · [`photometry` guide](../photometry/README.mbt.md) · [Methods](methods.md#从线性光到-8-位灰度) | `0.6.0` exports `contrast_sensitivity`; earlier `0.5.0` lacks it (`E4021`); relative increments need a reference contrast; spacing/degree/opening thresholds are not convertible. |
| 6 | Sampling and Aliasing | Implemented axial sampling checks (`geometry`, `frame`); oblique/MTF analysis not modelled | Independent tutorial | [Sampling, aliasing and display conditions](tutorials/sampling-and-aliasing.md) · [简体中文](zh-CN/tutorials/sampling-and-aliasing.md) · [Geometry technical note](geometry.md) | Strict `f < T` axial check; off-axis limits differ from centered; browser scaling and optical MTF are outside scope. |
| 7 | Linear Light and sRGB | Implemented (`photometry`, `quantization`) | Scattered across pages | [Quickstart](quickstart.md#3-generate-and-verify-your-first-frame) · [User Guide](user-guide.md#4-linear-light-srgb-encoding--8-bit-quantization) · [`photometry` guide](../photometry/README.mbt.md) · [Methods & Validation](methods-and-validation.md#linear-light-vs-encoded-srgb-vs-8-bit-bytes) | No single standalone tutorial page; the runnable guides and sRGB plate together cover `L=0.5→128 vs 188`, `0.7→218`; display ICC profiles are outside scope. |
| 8 | Multi-target Layout | Implemented (`frame` layout, `crowding`, `moving_gabor`) | Independent tutorial | [Multi-target, lateral masking and crowding](tutorials/crowding-and-multitarget.md) · [Triplet rendering](triplet.md) · [Crowding guide](../crowding/README.md) | Layout is caller-specified placements with shared linear-light composition; no automatic layout engine or crowding threshold protocol. |
| 9 | Lateral Masking and Flankers | Implemented physical layout; adaptive spacing threshold is exploratory/host-owned | Independent tutorial | [Lateral masking limits](lateral-masking.md) · [简体中文](zh-CN/lateral-masking.md) · [Multi-target tutorial](tutorials/crowding-and-multitarget.md) | 2–4λ supports overlap and 0.5λ steps flip carrier phase; adaptive spacing estimate is exploratory, not monotonic threshold. |
| 10 | Contrast Discrimination | Implemented pair constructor (`photometry.ContrastPair`) | Independent tutorial | [Contrast pair](contrast-pair.md) · [简体中文](zh-CN/contrast-pair.md) · [`examples/contrast_pair`](../examples/contrast_pair/main.mbt) | Pair rule `high = R(1+Δ)`, `low = R/(1+Δ)`; no external threshold database; `Δ` is not detection contrast. |
| 11 | Motion and Crowding | Implemented (`moving_gabor`, `crowding`); thresholds/protocol analysis host-owned | Scattered across pages | [Multi-target/crowding tutorial](tutorials/crowding-and-multitarget.md) · [`moving_gabor` guide](../moving_gabor/README.md) · [`crowding` guide](../crowding/README.md) | Crowding now has a tutorial with actual frame figure; motion remains a package guide + example: discrete four-direction shifts, not continuous motion energy. |
| 12 | Trial Planning and Reproducibility | Implemented single-trial plan/commit helpers; host session store/export planned | Independent tutorial | [Replay and numerical consistency](tutorials/replay-and-consistency.md) · [User Guide](user-guide.md#generate-and-replay-a-two-interval-plan-2ifc) · [Design](design.md) | Host owns storage, history, validity, deduplication and export; replay needs before/after state, not just interval label. |
| 13 | Adaptive Staircase | Implemented (`staircase` rule/session, geometric/linear steps) | Independent tutorial | [Staircase reliability](tutorials/staircase-reliability.md) · [`staircase` guide](../staircase/README.md) | Three-down/one-up and geometric/linear steps only; constant stimuli and multi-stage weighted schedules are not implemented. |
| 14 | Threshold Estimation | Implemented reversal geometric-mean estimate + explicit missing reasons | Independent tutorial | [Staircase reliability](tutorials/staircase-reliability.md) · [`staircase` guide](../staircase/README.md) · [Robustness example](../examples/staircase_robustness/main.mbt) | 12-trial/2-reversal configs are teaching/flow defaults, not validated research thresholds; no confidence intervals or coverage claim. |
| 15 | Simulated Observer | Implemented deterministic Weibull observer + session simulation | Independent tutorial | [Simulated observers and bias](tutorials/simulated-observers.md) · [`observer` guide](../observer/README.md) · [`examples/staircase_robustness`](../examples/staircase_robustness/main.mbt) | Synthetic validation only (8 curves × 4 configs × 200 seeds); deterministic minstd seed; not human performance evidence. |
| 16 | Psychometric Function Fitting | Implemented deterministic grid/pattern Weibull fit; diagnostics/uncertainty are example-level | Independent tutorial | [Weibull psychometric model](tutorials/weibull-psychometric.md) · [Likelihood, fit quality and uncertainty](tutorials/fit-likelihood.md) · [`fit` guide](../fit/README.md) | Fixed guess/lapse, point estimate only; profile likelihood/goodness-of-fit/bootstrap demonstrated in a teaching example using public APIs, no built-in CI/GoF API. |
| 17 | Numerical Validation | Implemented independent Python references + four-backend tests | Scattered across pages | [Replay and consistency](tutorials/replay-and-consistency.md) · [Methods & Validation](methods-and-validation.md) · [Validation matrix](validation.md) · [`validation/`](../validation/) | References cover fixed synthetic cases, not continuous parameter coverage; exact bytes vs stated tolerances are documented per result type. |
| 18 | Formal Verification | Implemented proof contracts for frame/staircase/two_interval | Independent tutorial | [What formal proofs do and do not establish](tutorials/proof-scope.md) · [Proof note](proof.md) | Recorded baseline: 22 default-model goals (frame 18, staircase 2, two_interval 2); proves integer contracts only, not floating point/statistics/clinical validity; Windows `moon prove` harness fails. |
| 19 | Performance and Benchmarks | Implemented benchmark example across four backends | API reference only | [Performance and Benchmarks](benchmarks.md) · [`examples/benchmark`](../examples/benchmark/main.mbt) | Dedicated performance report with rebuild commands; no memory metric or external implementation comparison yet; not a teaching tutorial. |
| 20 | Cross-platform Integration | Implemented multi-backend builds/tests; host integration documented | Scattered across pages | [README](../README.md#moonbit-design-and-cross-platform-use) · [Composition](composition.md) · [Replay and consistency](tutorials/replay-and-consistency.md) · [CI workflow](../.github/workflows/ci.yml) | Four backends share tests; Windows native (MSVC) verified for build/tests, `moon prove` remains Linux/WSL-only. |

## Unimplemented or host-owned parts (explicit scope)

- **Scheduler for multiple interleaved conditions:** no API; the
  [interleaved conditions tutorial](tutorials/interleaved-conditions.md)
  shows a deterministic host composition with independent state per
  condition. Randomization/counterbalancing/export remain future plan.
- **Constant-stimuli scheduler:** no API; the [constant stimuli tutorial](tutorials/constant-stimuli.md)
  shows fixed-level host presentation with `observer`/`fit` composition.
- **Adaptive spacing as a standard threshold:** the Lab spacing protocol is
  exploratory; no monotonic threshold API or clinical norm.
- **CSF model/clinical norm:** only per-frequency detection thresholds and
  `1/C` conversion exist; no multi-frequency fitting model or normative
  database.
- **Host session storage/JSON/CSV export:** described in [design](design.md);
  library provides pure transitions and deterministic checks only.

## Verification entry points

```bash
moon test --target all --deny-warn
moonx validation/prove.mbtx
for target in native js wasm wasm-gc; do
  moon run examples/benchmark --target "$target" --backend "$target" | python3 validation/benchmark.py --backend "$target"
done
moonx scripts/docs.mbtx
```

Each new tutorial example has its own independent Python validator; see
[Examples Gallery](examples.md) and [Methods & Validation](methods-and-validation.md).
Unverified physical and clinical conditions are listed in
[Methods & Validation](methods-and-validation.md#verification-summary--unverified-scope).
