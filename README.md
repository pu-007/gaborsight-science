# GaborSight Science

[简体中文](README.zh-CN.md) · [Quickstart](docs/quickstart.md) · [User Guide](docs/user-guide.md) · [API Reference](docs/api-reference.md) · [Examples Gallery](docs/examples.md) · [Methods & Validation](docs/methods-and-validation.md)

**GaborSight Science** is a MoonBit library for visual psychophysics. Convert visual angles to screen pixels, generate Gabor stimuli, and use response rules to adjust stimulus intensity.

[GaborSight Workspace](https://github.com/pu-007/gaborsight-workspace) records the architecture, cross-repository validation, and project status.

[GaborSight Lab](https://github.com/pu-007/gaborsight-lab) is a MoonBit and Rabbita web app for preview and fullscreen calibration, with single-patch workflows tested in [isolated source builds](docs/validation.md#lab-隔离源码复验).

Install Science 0.1.0 from Mooncakes in a consumer module with `moon add pu-007/gaborsight-science@0.1.0`. The [first release record](docs/maintenance.md#first-release-evidence) includes the source commit and the installed spacing example results.

## First Frame from Source

From the repository root, use Bash, MoonBit (`moon 0.1.20261207`, `moonc v1.0.0-rc2`), a C compiler and Python 3.10+. [Quickstart](docs/quickstart.md) includes setup and the command to save raw pixels and PNG files.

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

### How the `center` Scene Produces `218`

Start with the first scene, `center` (a 5×5 buffer-pixel frame, 2 cpd Gabor, 0° direction, 0° phase, nominal contrast `0.4`, linear background `0.5`, `Nearest` quantization):

- Row and column indices are zero-based from the top-left corner. The center pixel sits at row `2`, column `2`, which maps to row-major index `2 × 5 + 2 = 12`.
- At the center, relative linear light is `0.5 × (1 + 0.4) = 0.7`.
- Encoding `0.7` once through the sRGB transfer function gives `~0.854306`; rounding `255 × 0.854306` to the nearest integer yields 8-bit gray code **`218`**.
- **Encoding matters**: inspection diagrams that directly scale linear light (`round(255 × L)`) map background `0.5` to `128`, whereas single-pass sRGB encoding plus `Nearest` quantization maps the same `0.5` background to **`188`**. Never recover linear light by dividing `gray8` by `255`; read `frame.samples` instead.

Full-frame output is limited to 4,194,304 pixels. On a 3840×2160 canvas, the [runnable 4K example](frame/README.mbt.md#只生成局部窗口) uses `generate_local_stimulus` to allocate just a 2×2 window. It uses the full canvas for geometry and Bayer phase and leaves the surrounding background to the caller.

## From a Browser Prototype to a Reusable Library

The [archived TypeScript and Vue prototype](https://github.com/pu-007/gaborsight-archive/tree/f3fd64ad01951869203165294832861a0a6c7bec) put experiment logic, presentation, and session handling in one web app. Science moves stimulus calculations and response rules into independent MoonBit packages so native programs, JavaScript, Wasm, and Wasm GC can use the same implementation. The application owns presentation timing, input, and storage. This split lets the numerical code run without a browser and keeps browser behavior visible in the host's tests.

A TypeScript `number` carries no physical unit. In Science, the `Spacing` variants `Wavelengths(3.0)` and `Sigmas(3.0)` keep the unit explicit through conversion. At 6 cycles per degree and σ = 0.7°, they give 3λ = 0.5° and 3σ = 2.1°, respectively. [Spacing regression test](spacing_test.mbt) · [Methods and units](docs/methods.md#从屏幕到视角)

In Archive `f3fd64a`, the counter stayed at three after the first decrease. Six consecutive correct responses caused four decreases, two more than intended. MoonBit's `Streak` enum represents only `Zero`, `One`, and `Two`. The third correct response returns `Zero` and `Decrease`. A black-box test checks the six-response trace against the rule, and the contracts check one transition and how six correct transitions compose. Independent numerical references check specified synthetic samples on all four backends, including exact agreement on 42,461 gray bytes per backend for the seven frame scenes. [Historical counterexample](docs/provenance.md#历史反例六次连对下调四次) · [Staircase test](staircase/rule_test.mbt) · [Verification scope](docs/methods-and-validation.md#verification-summary--unverified-scope)

## Documentation Map

| Section | What you can accomplish | Entry |
|---|---|---|
| **Quickstart** | Run checks, tests, and your first verified stimulus from a clean checkout | [Quickstart](docs/quickstart.md) · [简体中文](docs/zh-CN/quickstart.md) |
| **User Guide** | Walk through one experiment from screen scale & viewing distance to frames and staircases | [User Guide](docs/user-guide.md) · [简体中文](docs/zh-CN/user-guide.md) |
| **API Reference** | Look up independent packages, signatures, domains, units, errors, and runnable tests | [API Reference](docs/api-reference.md) · [简体中文](docs/zh-CN/api-reference.md) |
| **Examples Gallery** | Inspect runnable examples, parameters, scientific plates, and rebuild commands | [Examples Gallery](docs/examples.md) · [简体中文](docs/zh-CN/examples.md) |
| **Methods & Validation** | Check formulas, references, tolerances, counterexamples, and formal proof bounds | [Methods & Validation](docs/methods-and-validation.md) · [简体中文](docs/zh-CN/methods-and-validation.md) |

Focused concept tutorials: [Why a 0° Gabor Has Vertical Stripes](docs/tutorials/gabor-orientation.md) · [Reading the Tumbling E Optotype Mask](docs/tutorials/tumbling-e-mask.md) · [Full Docs Index](docs/README.md)

## Scope & License

The library includes versioned two-interval target plans with same-plan replay. Multi-stimulus rendering, observer simulation, and threshold estimation remain planned. Session storage, history, and export belong to the host. The checks use synthetic data and cover calculations, selected state transitions, and documented input cases. Physical luminance, optical latency, and clinical outcomes require separate evidence. [API reference](docs/api-reference.md) · [Host trial and session design](docs/design.md#宿主试次与会话设计)

[MIT License](LICENSE). For research, teaching, and training support only. This library has no medical device certification, makes no claims of diagnosis, efficacy, or clinical measurement, and does not replace professional care.
