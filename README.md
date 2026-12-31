# GaborSight Science

[简体中文](README.zh-CN.md) · [Quickstart](docs/quickstart.md) · [Documentation](docs/README.md) · [Try Lab](https://pu-007.github.io/gaborsight-lab/)

GaborSight is a cross-platform toolkit for reproducible visual psychophysics in MoonBit. **Science** is its reusable computation library. Given a display scale, viewing distance and Gabor pattern, it computes the gray value at each pixel. Given a staircase configuration and a sequence of valid answers, it tracks how contrast changes and when a threshold can be estimated.

[![Science CI](https://github.com/pu-007/gaborsight-science/actions/workflows/ci.yml/badge.svg?branch=main)](https://github.com/pu-007/gaborsight-science/actions/workflows/ci.yml) · [Mooncakes 0.6.1](https://mooncakes.io/docs/pu-007/gaborsight-science@0.6.1) · [Release notes](CHANGELOG.md) · [v0.6.1](https://github.com/pu-007/gaborsight-science/releases/tag/v0.6.1)

## Install and first result

In a detection experiment, the observer chooses which of two intervals contained stripes. Suppose the Michelson detection threshold is `0.5`. What contrast sensitivity should the report show?

In a fresh MoonBit module, install the published package. The verified setup uses `moon 0.1.20261218`, `moonc v1.0.0-rc3` and a C compiler for native builds.

```sh
moon add pu-007/gaborsight-science@0.6.1
```

To upgrade an existing dependency, use `moon add --upgrade pu-007/gaborsight-science@0.6.1`. Put the import and executable declaration in `moon.pkg`.

```text
import {
  "pu-007/gaborsight-science/photometry",
}
pkgtype(kind: "executable")
```

Save this as `main.mbt`.

```moonbit
///|
fn main {
  let value = @photometry.contrast_sensitivity(threshold=0.5)
  println(value)
}
```

Run `moon run . --target native`. The result is **`2`** because sensitivity is `1 / 0.5`. Version `0.6.0` introduced the function. The same call fails to compile on `0.5.0` with `E4021`. [Photometry API](docs/api-reference.md#3-photometry--pu-007gaborsight-sciencephotometry) · [0.6.1 installation check](docs/maintenance.md#061-release-evidence)

## First Frame from Source

Generate a striped target (`center`) and a blank (`flat`). Run this in Bash at the root of the [source checkout](docs/quickstart.md#2-clone-and-verify-the-toolchain) with Python 3.10+.

```bash
set -o pipefail
moon run examples/generate_stimulus --target native | python3 validation/frame.py
```

The [MoonBit example](examples/generate_stimulus/main.mbt) calls [`generate_stimulus`](docs/api-reference.md#6-single-target-grayscale-frame--pu-007gaborsight-scienceframe). An [independent Python calculation](validation/frame.py) checks seven synthetic scenes. Expect this final line.

```text
Exact gray8 matches: 42461
```

Compare row 2, column 2 in the two 5×5 frames (zero-based index 12). The carrier frequency is 2 cycles per degree (cpd). Direction and phase are both 0°, and nominal contrast is 0.4. At its center, relative linear light is `0.5 × (1 + 0.4) = 0.7`. One sRGB encoding and `Nearest` quantization give **218**. The blank stays at linear light 0.5 and gives **188**. Read `frame.samples` for the original light values. [Oblique frame](frame/images/oblique.webp) · [Cross-section and error map](frame/README.mbt.md#从斜纹读出方向和截面)

![Four Gabor sample grids from examples/gabor: A direction 0 degrees with vertical stripes, B direction 90 degrees with horizontal stripes, C direction 30 degrees and phase 60 degrees with a diagonal shifted peak, and D contrast 0 as a uniform control.](docs/images/readme-comparison.webp)

*Compare A and D. Their centers have the same linear values as the target and blank above. B rotates the carrier by 90°. C changes direction to 30° and phase to 60°, so its center drops to 0.6.*

This separate plate uses a 2 cpd carrier, σu = 0.5°, σv = 0.25° and a sample spacing of 1/64°. It maps linear samples directly with `round(255 × L)`, so its background is 128. The lossless WebP uses 3× nearest-neighbor magnification. Run `moon run examples/gabor --target native` to regenerate the four 129×129 grids (66,564 samples, source `c2c074c`). [Plate settings and reconstruction](docs/gallery.md#readme-comparison)

## See it running

**GaborSight Lab 0.6.1** is the interactive experiment and teaching app. It uses the published Science 0.6.1 package. Open the single-Gabor task, calibrate the display, then choose the interval containing the stripes. [Run Lab](https://pu-007.github.io/gaborsight-lab/) · [Teaching gallery](https://pu-007.github.io/gaborsight-lab/gallery/)

In Lab’s synthetic 2 cpd test, the first target and blank read back as 218 and 188 at device pixel ratio 2. The downloaded session records how contrast changed.

1. Science plans the target interval. Lab records eight attempts. An interruption on the second attempt leaves the plan and staircase intact for the retry. [Two-interval replay](docs/user-guide.md#generate-and-replay-a-two-interval-plan-2ifc)
2. The seven valid answers are three correct, one wrong and three correct. In this configuration, three correct answers in a row halve the contrast and one wrong answer doubles it. The starting level and subsequent changes are `0.4 → 0.2 → 0.4 → 0.2`. [Response handling](docs/user-guide.md#commit-only-a-valid-response)
3. Export JSON and CSV. The two reversals give a threshold of `√(0.2 × 0.4) ≈ 0.282843`. Taking the reciprocal gives a sensitivity of about `3.5355`. A second session with no valid answers exports a `null` threshold. [Download and recompute both sessions](https://github.com/pu-007/gaborsight-lab/blob/6ef8536578fad01eb49dfc6f2eae13748e142f9d/docs/testing.md#复跑与下载复算)

## MoonBit Design and Cross-Platform Use

The [original TypeScript + Vue app](https://github.com/pu-007/gaborsight-archive/tree/f3fd64ad01951869203165294832861a0a6c7bec) combined calculations, interaction and storage. MoonBit lets the browser app and a native program run the same calculations with explicit units and errors. At 6 cpd and σ = 0.7°, `Spacing` distinguishes three wavelengths (0.5°) from three standard deviations (2.1°). Run `moon run examples/spacing` to check the wavelength conversion. [Unit tests](spacing_test.mbt)

Use **Science** to embed these calculations, compare raw gray bytes with a reference and rerun the same inputs across backends. Replace `native` in the frame command with `js`, `wasm` or `wasm-gc`.

For a graphical workflow to design and run a complete study, consider **PsychoPy Builder**. It can also generate browser experiments with PsychoJS. [PsychoPy Builder documentation](https://www.psychopy.org/builder/)

## Validation and Limits

The [0.6.1 integration check](https://github.com/pu-007/gaborsight-workspace/blob/9f546b7264c67c7bc705a03c0982d64f9dcec7e5/tasks/history/GS-022.md#lab-061-与三仓联验) passed 139 tests each on native, JavaScript, Wasm and Wasm GC. For the seven scenes above, each backend matched all 42,461 gray bytes. Linear light and sRGB each have an absolute error tolerance of `1e-12`. The separate 11-scene NumPy file audit covers native and Wasm. [Validation matrix](docs/validation.md)

In an off-center crop test, deliberately resetting the Bayer origin at the crop changed 193 of 888 bytes. The [4K example](frame/README.mbt.md#只生成局部窗口) keeps full-canvas coordinates. [Off-axis comparison](https://github.com/pu-007/gaborsight-workspace/blob/main/docs/feedback/01-frame-area.md)

Under their stated preconditions, the integer proofs cover frame indexing, staircase rules and interval planning (22 mathematical-integer goals and 30 machine-integer goals). Physical luminance and light onset require instrument measurements. [Proof scope](docs/proof.md)

## Documentation Map

### Three paths

- **Generate a stimulus.** Run the [Quickstart](docs/quickstart.md) and rebuild a plate from the [Examples Gallery](docs/examples.md).
- **Design a trial.** Follow the [User Guide](docs/user-guide.md) and check units and errors in the [API Reference](docs/api-reference.md).
- **Verify a result.** Find tolerances and counterexamples in [Methods & Validation](docs/methods-and-validation.md).

### How the repository is organised

MoonBit packages implement the calculations. Tests and `examples/` exercise the public API. Python, NumPy and SciPy provide independent checks in `validation/`. The same author wrote Science and both standalone tools in `consumers/`. These examples use the registry package and are excluded from the library archive. [Consumer examples](docs/independent-consumers.md) · [Full index](docs/README.md)

## Scope & License

Workspace tracks [reproduction evidence](https://github.com/pu-007/gaborsight-workspace) and the [Roadmap](https://github.com/pu-007/gaborsight-workspace/blob/main/ROADMAP.md). A cross-backend reproduction page is in development. A comparison with PsychoPy under matched conditions is planned.

Science reimplements the calculations from the MIT-licensed original application. The original UI and third-party tutorials remain outside the distribution.

[MIT License](LICENSE). For research, teaching and training support only. This library has no medical device certification, makes no claims of diagnosis, efficacy or clinical measurement, and does not replace professional care.
