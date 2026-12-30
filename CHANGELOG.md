# Changelog

This file summarizes notable library changes. The latest published package is
`0.5.0`; the `main` branch currently carries the unreleased `0.6.0` candidate.
Release evidence and compatibility notes are maintained in
[docs/maintenance.md](docs/maintenance.md).

## 0.6.0 — unreleased candidate

### Added

- `photometry.contrast_sensitivity(threshold~)` for reciprocal contrast
  sensitivity with checked inputs and errors. This function is present in the
  candidate source and is **not** exported by the published `0.5.0` package.
- A deterministic frame-generation benchmark covering 17 scenarios, a memory
  measurement suite, an independent NumPy frame audit with negative controls,
  and an optional SciPy same-objective likelihood comparison.
- Six tutorial examples with independent Python references:
  Weibull curves, constant stimuli, likelihood diagnostics, interleaved
  conditions, sampling limits, and multi-frequency experiments.
- A bilingual documentation gate covering links, anchors, images, tables,
  code fences, and English/Chinese pairs, plus the `20`-topic documentation map.
- Two standalone consumer modules under `consumers/` that build against the
  published `0.5.0` package and the candidate source workspace.
- Heavy-workflow fixes in this candidate: the SciPy comparison now reads
  `examples/psychometric` output, and the memory suite selects the native
  artifact produced by current toolchains.

### Compatibility

- Existing `0.5.0` public APIs and examples remain valid. The generated
  `photometry` interface adds `contrast_sensitivity`; no existing public symbol
  was removed or renamed.
- Data and CLI output formats used by the existing examples and validators are
  unchanged. The new benchmark and memory results are additive validation
  artifacts.
- The published package remains `0.5.0` until a separately authorized release.
  See [docs/zh-CN/quickstart.md](docs/zh-CN/quickstart.md) and
  [docs/quickstart.md](docs/quickstart.md) for the explicit candidate boundary.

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
