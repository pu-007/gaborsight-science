# GaborSight Science

[简体中文](README.zh-CN.md) · [Quickstart](docs/quickstart.md) · [User Guide](docs/user-guide.md) · [API Reference](docs/api-reference.md) · [Examples Gallery](docs/examples.md) · [Methods & Validation](docs/methods-and-validation.md)

**GaborSight Science** is a MoonBit library for visual psychophysics. Convert visual angles to screen pixels, generate Gabor stimuli, and use response rules to adjust stimulus intensity.

When an experiment moves from a notebook to a browser, a change in how the two programs interpret pixel size or contrast can change the stimulus. Use the same calculations in native programs, JavaScript, and WebAssembly.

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

Current packages run without a display, browser, or database. They cover spacing units, geometry, photometry, quantization, Gabor stimuli, full and local frames, Tumbling E masks, a staircase rule, and versioned two-interval plans with same-plan replay. The host design outlines planned multi-stimulus layouts, response records and summary fields for threshold estimation, and full-session replay and export. [API reference](docs/api-reference.md) · [Host trial and session design](docs/design.md#宿主试次与会话设计)

[MIT License](LICENSE). For research, teaching, and training support only. This library has no medical device certification, makes no claims of diagnosis, efficacy, or clinical measurement, and does not replace professional care.
