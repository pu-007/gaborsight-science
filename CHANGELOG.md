# Changelog

This file summarizes notable library changes. The latest published package is
`0.6.0`, released on 2026-12-30. Release evidence and compatibility notes are
maintained in [docs/maintenance.md](docs/maintenance.md).

## 0.6.0 — 2026-12-30

### Added

- `photometry.contrast_sensitivity(threshold~)` for reciprocal contrast
  sensitivity with checked inputs and errors. This function is available in
  the published `0.6.0` package; the earlier `0.5.0` release does not export it.
- A deterministic frame-generation benchmark covering 17 scenarios, a memory
  measurement suite, an independent NumPy frame audit with negative controls,
  and an optional SciPy same-objective likelihood comparison.
- Six tutorial examples with independent Python references:
  Weibull curves, constant stimuli, likelihood diagnostics, interleaved
  conditions, sampling limits, and multi-frequency experiments.
- A bilingual documentation gate covering links, anchors, images, tables,
  code fences, and English/Chinese pairs, plus the `20`-topic documentation map.
- Two standalone consumer modules under `consumers/` that build against the
  published `0.6.0` package (`consumers/` is excluded from the library archive).
- Heavy-workflow fixes in this release: the SciPy comparison now reads
  `examples/psychometric` output, and the memory suite selects the native
  artifact produced by current toolchains.

### Compatibility

- Existing `0.5.0` public APIs and examples remain valid. The generated
  `photometry` interface adds `contrast_sensitivity`; no existing public symbol
  was removed or renamed.
- Data and CLI output formats used by the existing examples and validators are
  unchanged. The new benchmark and memory results are additive validation
  artifacts.
- Install the release with `moon add pu-007/gaborsight-science@0.6.0`; see
  [docs/zh-CN/quickstart.md](docs/zh-CN/quickstart.md) and
  [docs/quickstart.md](docs/quickstart.md) for setup and verification.

### Known limitations

- Formal proofs run on Linux/WSL with Z3; the current Windows toolchain reports
  a proof-harness `mkdir` error before attempting goals.
- NumPy/SciPy checks validate formulas and the same objective; they are not a
  PsychoPy/Psychtoolbox or display-timing comparison.
- Simulated observers use synthetic responses; physical luminance, latency, and
  clinical outcomes require separate measurement.

## 0.5.0 — 2026-12-29

- Added linear staircase step domains, deterministic simulated observers and
  session simulation, and a deterministic Weibull likelihood fit.
- Added the psychometric example and independent Python reference; four
  backends passed 134 tests and 22 proof goals.

## 0.4.0 — 2026-12-29

- Added the `crowding` five-by-five Tumbling E array package and the
  `moving_gabor` three-Gabor direction package, with checked layouts,
  renderers, examples, and independent references.

## 0.3.0 — 2026-12-29

- Added deterministic geometric staircase sessions, explicit stop reasons, and
  threshold estimates with missing-reason handling.

## 0.2.0 — 2026-12-29

- Added multi-target layout, local layout windows, and `ContrastPair`.

## 0.1.0 — 2026-12-23

- First published package: display geometry, photometry, quantization, Gabor
  frame generation, basic staircase rules, and two-interval plans.
