# Topic Coverage

[Home](../README.md) · [Docs Index](README.md) · [Methods & Validation](methods-and-validation.md) · [Benchmarks](benchmarks.md)

This index maps the common psychophysics study topics to the authoritative
page in this repository and records known gaps. It is a navigation aid, not a
second copy of the formulas. Each linked page lists inputs, units, errors,
runnable checks and limits where those apply.

| # | Topic | Authoritative entry | Gaps / notes |
|---:|---|---|---|
| 1 | Getting Started | [Quickstart](quickstart.md) · [简体中文](zh-CN/quickstart.md) | Windows native requires MSVC and was verified 2026-12-29 with Visual Studio Build Tools 2026 / MSVC `14.52`; see [Windows native builds](quickstart.md#windows-native-builds). |
| 2 | Visual Angle and Display Calibration | [Geometry](geometry.md) · [User Guide](user-guide.md) · [Screen geometry SVG](images/screen-geometry.svg) | Physical display luminance and optical distance require separate measurement. |
| 3 | Spatial Frequency | [Methods](methods.md#从屏幕到视角) · [`examples/spacing`](../examples/spacing/main.mbt) | — |
| 4 | Gabor Stimulus Generation | [`gabor` guide](../gabor/README.mbt.md) · [`frame` guide](../frame/README.mbt.md) · [Orientation tutorial](tutorials/gabor-orientation.md) | Full-canvas small-σ supports are rejected on envelope underflow; local windows are the supported path. |
| 5 | Photometry and Contrast | [`photometry` guide](../photometry/README.mbt.md) · [Methods](methods.md#从线性光到-8-位灰度) · [Contrast sensitivity tutorial](tutorials/contrast-sensitivity.md) | Contrast sensitivity converts only valid detection thresholds in `(0,1]`; relative increments need a reference contrast and spacing/degree/opening thresholds are not convertible. |
| 6 | Sampling and Aliasing | [Display geometry & sampling](geometry.md) · [`frame` guide](../frame/README.mbt.md) | Axial Nyquist checks are strict; oblique aliasing is not modelled as an MTF. |
| 7 | Linear Light and sRGB | [`photometry` guide](../photometry/README.mbt.md) · [Methods & Validation](methods-and-validation.md#linear-light-vs-encoded-srgb-vs-8-bit-bytes) | Encoding uses W3C single-channel sRGB; display ICC profiles are outside scope. |
| 8 | Multi-target Layout | [Three-Gabor rendering](triplet.md) · [`frame` guide](../frame/README.mbt.md) | Layout is caller-specified placements with shared linear-light composition. |
| 9 | Lateral Masking and Flankers | [Three-Gabor limits](lateral-masking.md) · [Three-Gabor rendering](triplet.md) · [Methods](methods.md#检测辨别与估计部分实现) | Protocol thresholds belong to the host application; spacing adaptive estimate is exploratory because 2–4λ supports overlap and 0.5λ steps flip carrier phase. |
| 10 | Contrast Discrimination | [Contrast pair](contrast-pair.md) · [`examples/contrast_pair`](../examples/contrast_pair/main.mbt) | Pair rule is `high = reference * (1 + Δ)`, `low = reference / (1 + Δ)`; no external threshold database. |
| 11 | Motion and Crowding | [`moving_gabor` guide](../moving_gabor/README.md) · [`crowding` guide](../crowding/README.md) · [Methods](methods.md#移图与拥挤协议) | Motion is discrete four-direction position shifts, not continuous motion energy. |
| 12 | Trial Planning and Reproducibility | [User Guide](user-guide.md) · [`two_interval` commit example](../two_interval/commit.mbt.md) · [Design](design.md) | Host storage, history and export remain application responsibilities. |
| 13 | Adaptive Staircase | [`staircase` guide](../staircase/README.md) · [Methods](methods.md#检测辨别与估计部分实现) | Three-down/one-up and geometric/linear steps only; constant stimuli and multi-stage step schedules are not implemented. |
| 14 | Threshold Estimation | [`staircase` guide](../staircase/README.md) · [Estimate source](../staircase/estimate.mbt) · [`examples/staircase_robustness`](../examples/staircase_robustness/main.mbt) | Geometric-mean reversal estimate with explicit missing reasons; 12-trial/2-reversal configs are teaching/flow defaults, not validated research thresholds; no confidence intervals or coverage claim. |
| 15 | Simulated Observer | [`observer` guide](../observer/README.md) · [`examples/psychometric`](../examples/psychometric/main.mbt) · [`examples/staircase_robustness`](../examples/staircase_robustness/main.mbt) | Deterministic Weibull observer with explicit minstd seed; synthetic validation only, 32 ensembles × 200 seeds. |
| 16 | Psychometric Function Fitting | [`fit` guide](../fit/README.md) · [`examples/psychometric`](../examples/psychometric/main.mbt) | Fixed guess/lapse, grid + pattern search, no uncertainty or goodness-of-fit statistics yet. |
| 17 | Numerical Validation | [Validation matrix](validation.md) · [Methods & Validation](methods-and-validation.md) · [`validation/`](../validation/) | Independent Python references cover fixed synthetic cases, not continuous parameter coverage. |
| 18 | Formal Verification | [Proofs](proof.md) · [`validation/prove.mbtx`](../validation/prove.mbtx) | 22 default-model goals cover integer transitions/indexing, not floating-point rendering or statistical validity. |
| 19 | Performance and Benchmarks | [Performance and Benchmarks](benchmarks.md) · [`examples/benchmark`](../examples/benchmark/main.mbt) | Frame-generation timings across four backends; no memory metric or external implementation comparison yet. |
| 20 | Cross-platform Integration | [README](../README.md#moonbit-design-and-cross-platform-use) · [Composition](composition.md) · [CI workflow](../.github/workflows/ci.yml) | Four backends share tests; Windows native (MSVC) verified 2026-12-29 for build and tests, while `moon prove` remains Linux/WSL-only. |

## Verification entry points

```bash
moon test --target all --deny-warn
moonx validation/prove.mbtx
for target in native js wasm wasm-gc; do
  moon run examples/benchmark --target "$target" --backend "$target" | python3 validation/benchmark.py --backend "$target"
done
```

Unverified physical and clinical conditions are listed in
[Methods & Validation](methods-and-validation.md#verification-summary--unverified-scope).
