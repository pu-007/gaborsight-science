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

The pipeline prints a summary. To inspect individual pixels, replace `| python3` with `| tee frame.txt | python3`. In `frame.txt`, find the line starting with `2 2` under each of `center` and `flat`. The last column is the 8-bit gray code at the center of each 5×5 frame (zero-based index 12).

Both frames use a carrier frequency of 2 cycles per degree (cpd), direction and phase 0°, and `Nearest` quantization. In `center`, nominal contrast 0.4 gives relative linear light `0.5 × (1 + 0.4) = 0.7` at the center. One sRGB encoding and quantization give **218**. In `flat`, zero contrast leaves the background at 0.5, giving **188**. Read `frame.samples` for the original light values. [Expected output](docs/quickstart.md#expected-output)

The seventh scene in the same example generates the [`oblique` frame](frame/images/oblique.webp). It uses 240×176 buffer pixels, a 4.5 cpd carrier at 33°, phase 57°, contrast 0.82 and `Bayer4` dithering. [Source and cross-section](frame/README.mbt.md#从斜纹读出方向和截面)

![Four Gabor sample grids from examples/gabor: A direction 0 degrees with vertical stripes, B direction 90 degrees with horizontal stripes, C direction 30 degrees and phase 60 degrees with a diagonal shifted peak, and D contrast 0 as a uniform control.](docs/images/readme-comparison.webp)

*Compare A and D. Their centers have the same linear values as the target and blank above. B rotates the carrier by 90°. C changes direction to 30° and phase to 60°, so its center drops to 0.6.*

This separate plate uses a 2 cpd carrier, σu = 0.5°, σv = 0.25° and a sample spacing of 1/64°. It maps linear samples directly with `round(255 × L)`, so its background is 128. The lossless WebP uses 3× nearest-neighbor magnification. Run `moon run examples/gabor --target native` to regenerate the four 129×129 grids (66,564 samples, source `c2c074c`). [Plate settings and reconstruction](docs/gallery.md#readme-comparison)

## See it running

**GaborSight Lab 0.6.1** is the interactive experiment and teaching app. It uses the published Science 0.6.1 package. Open the single-Gabor task, calibrate the display, then choose the interval containing the stripes. [Run Lab](https://pu-007.github.io/gaborsight-lab/) · [Teaching gallery](https://pu-007.github.io/gaborsight-lab/gallery/)

The first 2 cpd trial in Lab’s synthetic test uses an 85.60 mm reference spanning 401 CSS pixels and a viewing distance of 500 mm. Both canvases have even dimensions, so the sampled pixel lies half a buffer pixel from the center on each axis. In `frames.json`, the target reads **217** at device pixel ratio (DPR) 1 and **218** at DPR 2. The blank reads **188** at both scales.

1. Science plans the target interval. Lab records eight attempts in session `a`. An interruption on the second attempt leaves the plan and staircase intact for the retry. [Two-interval replay](docs/user-guide.md#generate-and-replay-a-two-interval-plan-2ifc)
2. The seven valid answers are three correct, one wrong and three correct. In this configuration, three correct answers in a row halve the contrast and one wrong answer doubles it. The starting level and subsequent changes are `0.4 → 0.2 → 0.4 → 0.2`. [Response handling](docs/user-guide.md#commit-only-a-valid-response)
3. Lab exports JSON and CSV. In `a.csv`, attempts 5 and 8 have `transition_reversal=true`. Their `contrast_before` values give the threshold `√(0.2 × 0.4) ≈ 0.282843` and sensitivity `1 / √(0.2 × 0.4) ≈ 3.5355`. Check both against `a.json`.

Session `b` has no valid answers. Its `threshold` is `null` in JSON and an empty field in CSV. Both exports give `no_valid_responses` as the `threshold_reason`.

### Recompute the Lab downloads

Use a clean checkout of [Lab 0.6.1](https://github.com/pu-007/gaborsight-lab/tree/6ef8536578fad01eb49dfc6f2eae13748e142f9d) in WSL Linux with MoonBit RC3, Node.js, `unzip` and network access to Mooncakes.

1. In the Lab root, run `export MOON_WORK=off` and `export TMPDIR=$(mktemp -d /var/tmp/gs.XXXXXX)`. The registry check uses the private directory to compare the downloaded ZIP with the installed sources.
2. Set `PYTHON` to the absolute path of a Linux Python 3.10+ interpreter with Playwright installed. Set `CHROMIUM` to the absolute path of Linux Chromium Headless Shell.
3. In the same shell, run the checks from `moon update` through `moon test --deny-warn`, then the block starting with `stamp=`. The `0.1.0` installation command in the introduction is historical. [Lab build and replay instructions (in Chinese)](https://github.com/pu-007/gaborsight-lab/blob/6ef8536578fad01eb49dfc6f2eae13748e142f9d/docs/testing.md#复跑与下载复算)

The script runs two isolated browser profiles and saves the results under `$evidence/1440x900-dpr1` and `$evidence/1920x1080-dpr2`.

## MoonBit Design and Cross-Platform Use

The [original TypeScript + Vue app](https://github.com/pu-007/gaborsight-archive/tree/f3fd64ad01951869203165294832861a0a6c7bec) combined calculations, interaction and storage. MoonBit lets the browser app and a native program run the same calculations with explicit units and errors. At 6 cpd and σ = 0.7°, `Spacing` distinguishes three wavelengths (0.5°) from three standard deviations (2.1°). Run `moon run examples/spacing` to check the wavelength conversion. [Unit tests](spacing_test.mbt)

Use **Science** to embed these calculations, compare raw gray bytes with a reference and rerun the same inputs across backends. Replace `native` in the [frame command](#first-frame-from-source) with `js`, `wasm` or `wasm-gc`.

Choose a preset in [Lab’s Gabor comparison (in Chinese)](https://pu-007.github.io/gaborsight-lab/repro/). The browser computes gray values with JavaScript, Wasm and Wasm GC. It compares each result pixel by pixel with a Native reference frame generated when the site was built.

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

Workspace collects [verification records](https://github.com/pu-007/gaborsight-workspace). Its [Roadmap](https://github.com/pu-007/gaborsight-workspace/blob/main/ROADMAP.md) describes the planned comparison with PsychoPy under matched conditions.

Science reimplements the calculations from the MIT-licensed original application. The original UI and third-party tutorials remain outside the distribution.

[MIT License](LICENSE). For research, teaching and training support only. This library has no medical device certification, makes no claims of diagnosis, efficacy or clinical measurement, and does not replace professional care.
