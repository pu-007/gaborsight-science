# GaborSight Science

[简体中文](README.zh-CN.md) · [Online Demo](https://pu-007.github.io/gaborsight-lab/) · [Quickstart](docs/quickstart.md) · [User Guide](docs/user-guide.md) · [API Reference](docs/api-reference.md) · [Examples Gallery](docs/examples.md) · [Methods & Validation](docs/methods-and-validation.md) · [Contributing](CONTRIBUTING.md) · [Changelog](CHANGELOG.md)

**GaborSight Science** is a MoonBit library for visual psychophysics. It helps researchers and experiment developers translate visual angles, spatial frequencies, and contrast into reproducible stimuli for contrast detection, lateral masking, and visual crowding studies.

A stripe pattern can have exactly the same pixel values on two screens and still look finer on one of them. Pixel density and viewing distance determine how many cycles fall within one degree of vision. Science uses those measurements to check sampling and generate the pattern, from a single linear-light sample to a window on a 4K canvas.

**One implementation serves the lab bench and the web.** Run reference checks in a native program, then compile the same MoonBit packages to JavaScript or WebAssembly. The calculations need no display, browser, or database. An existing experiment runner can keep its own timing and input system and import only the geometry, rendering, or trial-planning code it needs.

- **Install** in a consumer module with `moon add pu-007/gaborsight-science@0.6.0` (latest published release, 2026-12-30). This release adds `photometry.contrast_sensitivity`; the earlier `0.5.0` package does not export that function (calling it after installing `0.5.0` raises `E4021`). [Release evidence and installation checks](docs/maintenance.md#060-release-evidence)
- **Try the application.** Open the [GaborSight Lab online demo](https://pu-007.github.io/gaborsight-lab/) (GitHub Pages, static build from Lab `main` consuming the published Science `0.6.0` package; the page footer and `version.json` record the deployed commit and Science checksum) or read the [Lab source](https://github.com/pu-007/gaborsight-lab). Lab handles calibration, drawing, input, and recovery in MoonBit and Rabbita. Current Lab builds resolve released Science packages; version 0.3.0 supplies multi-target layout, `ContrastPair`, and the staircase session/estimator, version 0.4.0 adds crowding arrays and moving-Gabor protocols, version 0.5.0 adds linear staircase steps, simulated observers and a deterministic Weibull fit, version 0.6.0 adds `photometry.contrast_sensitivity`, while the [single-patch demo](https://github.com/pu-007/gaborsight-lab/blob/main/docs/testing.md#重建隔离单图演示) remains a pinned-source record.
- **Trace the evidence.** [GaborSight Workspace](https://github.com/pu-007/gaborsight-workspace) records failed cases, independent checks, and changes prompted by Lab.

## First Frame from Source

From the repository root, use Bash, MoonBit (`moon 0.1.20261218`, `moonc v1.0.0-rc3`), a C compiler and Python 3.10+. [Quickstart](docs/quickstart.md) includes setup and the command to save raw pixels and PNG files.

```bash
set -o pipefail
moon run examples/generate_stimulus --target native | python3 validation/frame.py
```

Expected final line across all seven synthetic scenes:

```text
Exact gray8 matches: 42461
```

![Oblique Gabor patch right of center on a gray background, encoded with Bayer4](frame/images/oblique.webp)

*Actual 8-bit `gray8` output of the `oblique` scene (240×176 buffer px, `Bayer4` dithering, source commit `1a518e6`, rebuilt via `examples/generate_stimulus/main.mbt` and `validation/frame.py`). [Download full-size lossless image (240×176 px, WebP)](frame/images/oblique.webp) · [Diagnostics & cross-section](frame/README.mbt.md)*

### From Linear Light to Gray Code `218`

Start with the first scene, `center` (a 5×5 buffer-pixel frame, 2 cpd Gabor, 0° direction, 0° phase, nominal contrast `0.4`, linear background `0.5`, `Nearest` quantization):

- Row and column indices are zero-based from the top-left corner. The center pixel sits at row `2`, column `2`, which maps to row-major index `2 × 5 + 2 = 12`.
- At the center, relative linear light is `0.5 × (1 + 0.4) = 0.7`.
- Encoding `0.7` once through the sRGB transfer function gives `~0.854306`; rounding `255 × 0.854306` to the nearest integer yields 8-bit gray code **`218`**.
- **Encoding matters**: inspection diagrams that directly scale linear light (`round(255 × L)`) map background `0.5` to `128`, whereas single-pass sRGB encoding plus `Nearest` quantization maps the same `0.5` background to **`188`**. Never recover linear light by dividing `gray8` by `255`; read `frame.samples` instead.

## Applications and Packages

MoonBit already has [image filters](https://mooncakes.io/docs/walkzzz/image.process) for analyzing pictures and [Gabor transforms](https://mooncakes.io/docs/hwlxmm/dsp) for analyzing signals. Science starts with an experimental specification and produces the image an observer will see. It also keeps the parameters and the target order available for independent checks.

- **Contrast detection.** Generate a grating that fades toward its edges. Show it in one interval and a uniform background in the other. Compare the output buffers across spatial frequencies before collecting responses.
- **Lateral masking.** Convert the spacing in a paper to visual degrees, then to screen coordinates. Check the positions before the host draws the central target and flankers.
- **Visual crowding.** Lay out a centered 5×5 array of Tumbling E letters with one shared opening and nominal Michelson contrast. Compare the two buffers with and without the central letter.
- **Moving Gabor direction.** Place two fixed reference Gabors and one displaced Gabor along one of four directions, then map the direction to a two-interval target and a shared carrier axis.

| Task | Package | Result you can inspect |
|---|---|---|
| Stimulus spacing | [Root package](spacing.mbt) | Convert degrees, wavelengths, or Gaussian standard deviations to degrees. |
| Display calibration | [Geometry](geometry/) | Convert angles, sizes, and offsets using a measured reference and viewing distance. Check local sampling on both axes. |
| Contrast and encoding | [Photometry](photometry/) · [Quantization](quantization/) | Compute Michelson contrast and reciprocal contrast sensitivity, convert between linear light and sRGB, and compare nearest rounding with ordered dithering. |
| Stimulus generation | [Gabor](gabor/) · [Frame](frame/) | Set frequency, orientation, phase, envelope widths, background, and contrast. Inspect one sample, a full frame, or a window. |
| Optotypes | [Tumbling E](tumbling_e/) | Generate a mask with the opening facing up, down, left, or right. |
| Crowding arrays | [Crowding](crowding/) | Validate letter size, spacing and gap ratio; render absent/present nearest-quantized arrays for a centered window. |
| Moving-Gabor directions | [Moving Gabor](moving_gabor/) | Derive direction schedules, target intervals, carrier axis, outward-rounded support layout and one composite local frame. |
| Reproducible trials | [Two-interval plan](two_interval/) | Record the target interval and generator states before and after a draw. |
| Adaptive contrast | [Staircase](staircase/) | The three-down, one-up rule returns a streak and direction; a checked geometric or linear session adds bounds, reversal counting, stop reasons and a geometric-mean threshold estimate. [Rule test](staircase/rule_test.mbt) · [Session test](staircase/session_test.mbt) · [Example](examples/staircase_session/main.mbt) · [Original case](docs/provenance.md) |
| Simulated observer & fitting | [Observer](observer/) · [Fit](fit/) | Evaluate and invert a Weibull curve, draw deterministic observer responses, replay a staircase simulation, and fit threshold and slope by a deterministic likelihood grid and pattern search. [Observer guide](observer/README.md) · [Fit guide](fit/README.md) · [Example](examples/psychometric/main.mbt) |

## MoonBit Design and Cross-Platform Use

The [original TypeScript + Vue app](https://github.com/pu-007/gaborsight-archive/tree/f3fd64ad01951869203165294832861a0a6c7bec) combined stimulus generation, interaction, and storage. Moving calculations into independent packages lets researchers inspect the numbers before opening a browser. Lab can then check what the browser drew and which responses it accepted.

### Keeping units attached to experimental parameters

At 6 cycles per degree (cpd), **three wavelengths** span `3 / 6 = 0.5°`. With a Gaussian envelope of σ = 0.7°, **three standard deviations** span `3 × 0.7 = 2.1°`. Both pictures could look plausible. In the old app, the preview and protocol code mixed these units. A bare TypeScript `number` does not tell a reader which one was intended.

Science carries the unit in `Spacing`: `Wavelengths(3.0)` and `Sigmas(3.0)` take different branches. Try `moon run examples/spacing`. [Spacing regression test](spacing_test.mbt) · [Methods and units](docs/methods.md#从屏幕到视角)

MoonBit checks that pattern matching covers each unit. The public interface exposes opaque display and Gabor types, so callers go through checked constructors. Those checks apply in the native runner and the web build alike. [API reference](docs/api-reference.md)

### Local rendering on a 4K canvas

A 1920×1080 page at device pixel ratio 2 can have a **3840×2160 drawing buffer**. Lab needed a small patch, but the old full-frame API requested 8,294,400 pixels and hit its 4,194,304-pixel limit. Raising the limit would still have made callers generate the whole background.

Science added `generate_local_stimulus`. Only the requested window is generated. Geometry and Bayer dithering still use full-canvas coordinates. The caller draws the background and places the window. The [runnable 4K example](frame/README.mbt.md#只生成局部窗口) uses a 2×2 window.

In the [Lab integration check](https://github.com/pu-007/gaborsight-workspace/blob/main/docs/feedback/01-frame-area.md), the four central pixels read **218** and the rest read **188**. Removing the patch restored 188 everywhere. An off-center 37×24 test caught a subtler error: resetting the Bayer origin changed 193 of 888 bytes in one configuration. A centered patch alone would not have caught it. [Earlier isolated Lab builds](docs/validation.md#lab-隔离源码复验)

### Replaying a trial across an interruption

A repeat of the same interval is not evidence of a replay. Two different draws can both put the target in interval 1. The [plan example](examples/two_interval/main.mbt) prints the state on each side of the draw so the caller can tell them apart.

~~~bash
moon run examples/two_interval
moon test two_interval/commit.mbt.md --target all --deny-warn
moon test staircase --deny-warn
~~~

Both attempts at trial 1 show `1 → 48271`. Trial 2 begins at `48271`, even though its target is also in interval 1. The [in-memory test](two_interval/commit.mbt.md) checks that a retry reuses the plan and a duplicate delivery has no effect. [Lab's browser recovery records](https://github.com/pu-007/gaborsight-lab/blob/main/docs/application.md#单图恢复记录) add the part a pure function cannot observe: whether presentation completed before the page lost focus.

[Proof contracts](docs/proof.md) · [Host trial and session design](docs/design.md#宿主试次与会话设计)

## Validation and Limits

- **Numbers:** Independent calculations compare linear samples within stated tolerances and check 42,461 output bytes exactly per backend across seven synthetic scenes. The comparison reads buffers, not screenshots.
- **Behavior:** The recorded suite passed 139 tests on each of native, JavaScript, Wasm, and Wasm GC (local 2026-12-30 Windows native with MSVC `14.52`, Windows JS/Wasm/Wasm GC runs and Linux CI). The benchmark validator passes 23 positive and negative schema/probe cases. [Verification scope](docs/methods-and-validation.md#verification-summary--unverified-scope)
- **Performance & memory:** A repeatable frame-generation benchmark covers 17 scenarios (core 6 plus window size, Bayer, parameter, batch, crop and multi-target cases) with five runs per backend across four targets. Process working set, JS heap/allocations and theoretical pixel payloads are recorded separately and are not interchangeable. [Method, platform and limits](docs/benchmarks.md).
- **Independent references:** A file-level NumPy audit compares 11 frame scenarios pixel-by-pixel on native and wasm with negative controls, and a separate NumPy formula/array reference covers three representative scenes. These are formula-level checks, not a PsychoPy/Psychtoolbox or display-timing comparison. JS/Wasm GC file audits remain limited by `async/fs`; they are covered by 139 cross-target tests and the 42,461-byte four-target generator check. [Benchmarks](docs/benchmarks.md).
- **Consumers:** Two standalone MoonBit modules under `consumers/` (`gabor-stimulus-cli` and `psychophysics-sim`) exercise the published 0.6.0 package and are excluded from the library archive. They are project-provided examples, not third-party adoption. [Independent consumers](docs/independent-consumers.md).
- **Contracts:** With the default model, `moon prove` and Z3 discharged 18 goals for frame indexing, two for the staircase, and two for interval planning. These cover the stated preconditions and transitions, not floating-point accuracy or the scientific validity of a protocol.
- **Review:** [Workspace's review process](https://github.com/pu-007/gaborsight-workspace/blob/main/docs/collaboration.md) separates implementation, numerical checks, and visual inspection. MoonBit Skills, generated `.mbti` interfaces, and executable counterexamples let lower-cost agents repeat focused checks without reconstructing the whole application.

## Documentation Map

| Section | What you can accomplish | Entry |
|---|---|---|
| **Quickstart** | Run checks, tests, and your first verified stimulus from a clean checkout | [Quickstart](docs/quickstart.md) · [简体中文](docs/zh-CN/quickstart.md) |
| **User Guide** | Walk through one experiment from screen scale & viewing distance to frames and staircases | [User Guide](docs/user-guide.md) · [简体中文](docs/zh-CN/user-guide.md) |
| **API Reference** | Look up independent packages, signatures, domains, units, errors, and runnable tests | [API Reference](docs/api-reference.md) · [简体中文](docs/zh-CN/api-reference.md) |
| **Examples Gallery** | Inspect runnable examples, parameters, scientific plates, and rebuild commands | [Examples Gallery](docs/examples.md) · [简体中文](docs/zh-CN/examples.md) |
| **Methods & Validation** | Check formulas, references, tolerances, counterexamples, and formal proof bounds | [Methods & Validation](docs/methods-and-validation.md) · [简体中文](docs/zh-CN/methods-and-validation.md) |
| **Performance** | Reproduce frame-generation timings, memory measurements and limits across backends | [Benchmarks](docs/benchmarks.md) · [Benchmark example](examples/benchmark/main.mbt) · [Memory probe](examples/memory_probe/main.mbt) |
| **Independent Consumers** | Build and test standalone MoonBit tools consuming the published package | [Independent consumers](docs/independent-consumers.md) · [CLI consumer](consumers/gabor-stimulus-cli/README.md) · [Simulation consumer](consumers/psychophysics-sim/README.md) |
| **Topics & Plates** | Find the 20-topic coverage map and scientific figure reconstruction commands | [Topics](docs/topics.md) · [Gallery](docs/gallery.md) |

Focused concept tutorials: [Why a 0° Gabor Has Vertical Stripes](docs/tutorials/gabor-orientation.md) · [Reading the Tumbling E Optotype Mask](docs/tutorials/tumbling-e-mask.md) · [Independent Consumers](docs/independent-consumers.md) · [Full Docs Index](docs/README.md)

## Scope & License

The current source includes [multi-Gabor layout and three-target rendering](docs/triplet.md), the [staircase session and estimate](staircase/estimate.mbt) with geometric or linear steps and explicit stop and failure reasons, a [deterministic simulated observer and staircase simulation](observer/README.md), and a [deterministic Weibull likelihood fit](fit/README.md). Confidence intervals and host session storage remain planned. The host records attempts and owns history and export. All examples use synthetic inputs. Physical luminance, optical latency, and clinical outcomes require separate evidence.

The archived application's original code is MIT-licensed. Science reimplements the calculations and does not redistribute the old UI or third-party tutorials.

[MIT License](LICENSE). For research, teaching, and training support only. This library has no medical device certification, makes no claims of diagnosis, efficacy, or clinical measurement, and does not replace professional care.
