# GaborSight Science

[Quickstart](docs/quickstart.md) · [Examples](docs/examples.md) · [简体中文](README.zh-CN.md)

**GaborSight Science** is a MoonBit library for visual psychophysics. Generate Gabor stimuli and run adaptive psychophysics experiments in MoonBit. Use the same checked units, trial plans and trial rules on native, JavaScript, WebAssembly and Wasm GC targets. [Try GaborSight Lab](https://pu-007.github.io/gaborsight-lab/)

[![Science CI](https://github.com/pu-007/gaborsight-science/actions/workflows/ci.yml/badge.svg?branch=main)](https://github.com/pu-007/gaborsight-science/actions/workflows/ci.yml) · [Mooncakes 0.6.0](https://mooncakes.io/docs/pu-007/gaborsight-science@0.6.0) · [MIT License](LICENSE)

![Four Gabor sample grids from examples/gabor: A direction 0 degrees with vertical stripes, B direction 90 degrees with horizontal stripes, C direction 30 degrees and phase 60 degrees with a diagonal shifted peak, and D contrast 0 as a uniform control.](docs/images/readme-comparison.webp)

*A shows vertical stripes (0°), B horizontal stripes (90°) and C diagonal stripes (30°, phase 60°). D is the uniform zero-contrast control. Centre linear light is 0.7, 0.7, 0.6 and 0.5, respectively.*

Reproduce the four grids with `moon run examples/gabor --target native` (source `c2c074c`). Each uses a 2 cpd carrier, σu 0.5°, σv 0.25°, background linear light 0.5 and 129×129 samples at 1/64°. All 66,564 samples match `validation/gabor.py`. The lossless WebP shows `round(255 × linear light)` at 3× nearest-neighbour magnification, before sRGB encoding.

## Install and first result

With MoonBit (`moon 0.1.20261218`, `moonc v1.0.0-rc3`), add the published package to a new consumer module. [Line 11 of the README bundled with `0.6.0`](https://github.com/pu-007/gaborsight-science/blob/9687f4c82bc9e3dfa822293c0aaa899fa19de201/README.md#L11) still recommends `0.5.0` and describes `0.6.0` as unreleased. Use `0.6.0` for `contrast_sensitivity`.

```sh
moon add pu-007/gaborsight-science@0.6.0
```

Declare the package import in `moon.pkg`:

```text
import {
  "pu-007/gaborsight-science/photometry",
}
pkgtype(kind: "executable")
```

Call the published API from `main.mbt`:

```moonbit
///|
fn main {
  let value = @photometry.contrast_sensitivity(threshold=0.5)
  println(value)
}
```

Run `moon run . --target native`. In a clean module with `MOON_WORK=off`, version `0.6.0` printed `2`, the reciprocal of the Michelson contrast threshold (`1 / 0.5`). The same example failed to compile with `0.5.0` (`E4021`). [Release CI and registry checksum](docs/maintenance.md#060-release-evidence) · [Changelog](CHANGELOG.md)

## Three paths

| What you want to do | Start here | What you get |
|---|---|---|
| **Generate a stimulus** | [Quickstart](docs/quickstart.md) · [Examples](docs/examples.md) | Display geometry, linear light and sRGB encoding, Gabor/Tumbling-E/crowding/moving frames, runnable commands and expected bytes |
| **Design an experiment** | [User Guide](docs/user-guide.md) · [API Reference](docs/api-reference.md) | Checked units, deterministic two-interval plans, geometric/linear staircases, simulated observers and Weibull fitting |
| **Verify results** | [Methods & Validation](docs/methods-and-validation.md) · [Validation](docs/validation.md) | Independent Python/NumPy/SciPy references, counterexamples and Z3 proof bounds |

Library use and independent verification are separate paths. The library lives in the MoonBit packages and `examples/`; `validation/` re-implements numerical, pixel, format and staircase checks in Python so it can verify MoonBit output without sharing MoonBit implementation code. An independent Python reference does not weaken the MoonBit positioning: it is the external check, not the production path (see [Workspace decision 0003](https://github.com/pu-007/gaborsight-workspace/blob/main/docs/decisions/0003-moonbit-first.md)).

## See it running

[GaborSight Lab](https://pu-007.github.io/gaborsight-lab/) is the MoonBit + Rabbita application built on the published `0.6.0` package: it runs calibration, practice, formal trials, recovery, history and JSON/CSV export in the browser. The [visual science gallery](https://pu-007.github.io/gaborsight-lab/gallery/) shows the stimuli and scientific plates with their sources. [Lab source](https://github.com/pu-007/gaborsight-lab) · [Workspace evidence](https://github.com/pu-007/gaborsight-workspace)

## How the repository is organised

| Layer | Location | Implementation | Role |
|---|---|---|---|
| Production library | root packages (`geometry`, `photometry`, `gabor`, `frame`, `quantization`, `tumbling_e`, `crowding`, `moving_gabor`, `two_interval`, `staircase`, `observer`, `fit`) | MoonBit | Stimulus generation, units, trial state and estimation across four targets |
| Runnable specification and examples | `*_test.mbt`, `*.mbt.md`, `examples/`, `consumers/` | MoonBit | Checked contracts and standalone tools; `consumers/` is excluded from the published archive |
| Independent reference and regression | `validation/*.py`, `scripts/*.mbtx` | Python/NumPy/SciPy; MoonBit scripts | External numerical/pixel checks, figure plates, docs and release tooling |
| Real application and browser checks | Lab repository (separate clone) | MoonBit + Rabbita; Playwright at the test boundary | Consumes the published package; never a build dependency of Science |

## First Frame from Source

From a source checkout, use Bash, MoonBit and Python 3.10+; a C compiler is needed for the native target. [Quickstart](docs/quickstart.md) covers setup for each target.

```bash
set -o pipefail
moon run examples/generate_stimulus --target native | python3 validation/frame.py
```

Expected final line across all seven synthetic scenes:

```text
Exact gray8 matches: 42461
```

Start with the first scene, `center` (5×5 buffer pixels, 2 cpd, direction 0°, phase 0°, nominal contrast 0.4, linear background 0.5, `Nearest` quantization): the centre is row 2, column 2, row-major index 12. Relative linear light `0.5 × (1 + 0.4) = 0.7` encodes once through sRGB to `~0.854306`; `255 × 0.854306` rounds to 8-bit gray code **`218`**, while the same background `0.5` encodes to **`188`**. Never recover linear light by dividing `gray8` by 255; read `frame.samples` instead. The existing [oblique frame](frame/images/oblique.webp) is another actual sample from this path ([640-byte output and cross-section](frame/README.mbt.md)).

## MoonBit Design and Cross-Platform Use

The [original TypeScript + Vue app](https://github.com/pu-007/gaborsight-archive/tree/f3fd64ad01951869203165294832861a0a6c7bec) combined stimulus generation, interaction and storage. Moving calculations into independent packages lets researchers inspect the numbers before opening a browser; Lab then checks what the browser drew and which responses it accepted.

- **Units stay attached to parameters.** At 6 cpd, three wavelengths span `3 / 6 = 0.5°`; three Gaussian standard deviations with σ = 0.7° span `3 × 0.7 = 2.1°`. `Spacing` keeps `Wavelengths` and `Sigmas` as separate branches; opaque display and Gabor types expose checked constructors. Run `moon run examples/spacing`; see [Spacing regression](spacing_test.mbt) and [Methods and units](docs/methods.md#从屏幕到视角).
- **Local rendering on a 4K canvas.** A 1920×1080 page at device pixel ratio 2 has a 3840×2160 drawing buffer. `generate_local_stimulus` computes only the requested window while keeping full-canvas geometry and Bayer phase; the [runnable 4K example](frame/README.mbt.md#只生成局部窗口) uses a 2×2 window. An off-centre test caught a subtler origin error that a centred patch alone would miss ([Lab integration check](https://github.com/pu-007/gaborsight-workspace/blob/main/docs/feedback/01-frame-area.md)).
- **Replaying a trial across an interruption.** Two different draws can both put the target in interval 1; the [plan example](examples/two_interval/main.mbt) prints the state on each side of the draw. `moon test two_interval/commit.mbt.md --target all --deny-warn` and `moon test staircase --deny-warn` check that a retry reuses the plan and a duplicate delivery has no effect ([host recovery records](https://github.com/pu-007/gaborsight-lab/blob/main/docs/application.md#单图恢复记录)).
- **Proofs and scale.** `moon prove` discharges 22 goals for frame indexing, staircase transitions and interval planning; these cover stated preconditions and transitions, not floating-point accuracy or scientific validity. [Proof contracts](docs/proof.md) · [Host trial and session design](docs/design.md#宿主试次与会话设计)

## Validation and Limits

- **Numbers:** Independent calculations compare linear samples within stated tolerances and check 42,461 output bytes exactly per backend across seven synthetic scenes; comparisons read buffers, not screenshots.
- **Behavior:** The recorded suite passed 139 tests on each of native, JavaScript, Wasm and Wasm GC (2026-12-30; Windows native uses MSVC, Linux runs in CI). The benchmark validator passes 23 positive and negative schema/probe cases. [Verification scope](docs/methods-and-validation.md#verification-summary--unverified-scope)
- **Performance and memory:** A repeatable frame-generation benchmark covers 17 scenarios (core 6 plus window size, Bayer, parameter, batch, crop and multi-target cases) with five runs per backend across four targets. Process working set, JS heap/allocations and theoretical payloads are recorded separately and are not interchangeable ([Benchmarks](docs/benchmarks.md)).
- **Independent references:** A file-level NumPy audit compares 11 frame scenarios pixel-by-pixel on native and wasm with negative controls, and a NumPy formula/array reference covers three representative scenes. These are formula-level checks, not a PsychoPy/Psychtoolbox or timing comparison. JS/Wasm GC file audits remain limited by `async/fs`; they are covered by 139 cross-target tests and the 42,461-byte four-target generator check.
- **Consumers:** Two standalone MoonBit modules under `consumers/` exercise the published 0.6.0 package and are excluded from the library archive. They are project-provided examples, not third-party adoption ([Independent consumers](docs/independent-consumers.md)).
- **Limits and review:** All examples use synthetic inputs; physical luminance, optical latency and clinical outcomes need separate evidence. [Workspace's review process](https://github.com/pu-007/gaborsight-workspace/blob/main/docs/collaboration.md) separates implementation, numerical checks and visual inspection; see also the [Python/MoonBit implementation ledger](docs/moonbit-first.md).

## Documentation Map

| Section | What you can accomplish | Entry |
|---|---|---|
| **Quickstart** | Run checks, tests and your first verified stimulus from a clean checkout | [Quickstart](docs/quickstart.md) · [简体中文](docs/zh-CN/quickstart.md) |
| **User Guide** | Walk through one experiment from screen scale and viewing distance to frames and staircases | [User Guide](docs/user-guide.md) · [简体中文](docs/zh-CN/user-guide.md) |
| **API Reference** | Look up independent packages, signatures, domains, units, errors and runnable tests | [API Reference](docs/api-reference.md) · [简体中文](docs/zh-CN/api-reference.md) |
| **Examples Gallery** | Inspect runnable examples, parameters, scientific plates and rebuild commands | [Examples Gallery](docs/examples.md) · [简体中文](docs/zh-CN/examples.md) |
| **Methods & Validation** | Check formulas, references, tolerances, counterexamples and formal proof bounds | [Methods & Validation](docs/methods-and-validation.md) · [简体中文](docs/zh-CN/methods-and-validation.md) |
| **Performance** | Reproduce frame-generation timings, memory measurements and limits across backends | [Benchmarks](docs/benchmarks.md) · [Benchmark example](examples/benchmark/main.mbt) · [Memory probe](examples/memory_probe/main.mbt) |
| **Independent Consumers** | Build and test standalone MoonBit tools consuming the published package | [Independent consumers](docs/independent-consumers.md) · [CLI consumer](consumers/gabor-stimulus-cli/README.md) · [Simulation consumer](consumers/psychophysics-sim/README.md) |
| **Topics & Plates** | Find the 20-topic coverage map and scientific figure reconstruction commands | [Topics](docs/topics.md) · [Gallery](docs/gallery.md) |
| **Implementation ledger** | Audit the Python/MoonBit split with Git blob bytes, per-file roles and dispositions | [MoonBit-first ledger](docs/moonbit-first.md) · [Inventory](docs/moonbit-first-inventory.tsv) |

Focused concept tutorials: [Why a 0° Gabor Has Vertical Stripes](docs/tutorials/gabor-orientation.md) · [Reading the Tumbling E Optotype Mask](docs/tutorials/tumbling-e-mask.md) · [Independent Consumers](docs/independent-consumers.md) · [Full Docs Index](docs/README.md)

## Scope & License

The current source includes [multi-Gabor layout and three-target rendering](docs/triplet.md), the [staircase session and estimate](staircase/estimate.mbt) with geometric or linear steps and explicit stop and failure reasons, a [deterministic simulated observer and staircase simulation](observer/README.md), a [deterministic Weibull likelihood fit](fit/README.md) and `photometry.contrast_sensitivity`. Confidence intervals and host session storage remain planned. The host records attempts and owns history and export. All examples use synthetic inputs. Physical luminance, optical latency and clinical outcomes require separate evidence.

The archived application's original code is MIT-licensed. Science reimplements the calculations and does not redistribute the old UI or third-party tutorials.

[MIT License](LICENSE). For research, teaching and training support only. This library has no medical device certification, makes no claims of diagnosis, efficacy or clinical measurement, and does not replace professional care.
