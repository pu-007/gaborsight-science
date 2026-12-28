# Two-Interval Contrast Discrimination

[简体中文](zh-CN/contrast-pair.md) · [API Reference](api-reference.md#3-photometry--pu-007gaborsight-sciencephotometry) · [Examples](examples.md)

Show a centered Gabor in each interval with the same carrier frequency, Gaussian envelope, direction, phase, background, placement and exposure. Ask which interval had higher contrast. The archived Vue app calls this mode **清晰图像训练**. It uses dimensionless nominal carrier Michelson contrast, applied to relative linear light. The extrema of a finite sampled patch and the resulting gray codes depend on rendering. [Archived protocol](https://github.com/pu-007/gaborsight-archive/blob/4f2a8015618bddd58967801729bee731f097fd1a/src/core/protocols/index.ts#L170-L209) · [Archived tests](https://github.com/pu-007/gaborsight-archive/blob/4f2a8015618bddd58967801729bee731f097fd1a/tests/unit/protocols.spec.ts#L92-L149)

## Compute the two contrasts

For reference C and relative increment Δ, use factor k = 1 + Δ, low = C/k and high = C·k. In real arithmetic C is the geometric center of the pair, and high/low = k². The checked constructor takes finite C in (0, 1] and finite Δ > 0. It evaluates k, low and high in binary64 and requires 0 < low < C < high ≤ 1. It raises `HighContrastOutOfRange` if the computed high exceeds 1, or `UnrepresentablePair` when rounding erases the difference or the low rounds to zero. Invalid inputs raise `InvalidReference` or `InvalidRelativeIncrement`. The constructor never clips either value.

| C | Δ | Low | Computed high (binary64) | Result |
| --- | --- | --- | --- | --- |
| 0.4 | 0.6 | 0.25 | 0.6400000000000001 | Default archived pair, nominal high 0.64, absolute tolerance 2e-16 |
| 0.4 | 0.25 | 0.32 | 0.5 | Archived test vector |
| 0.5 | 1 | 0.25 | 1 | Exact accepted upper edge |
| 0.75 | 0.6 | — | 1.2000000000000002 | Nominal high 1.2, rejected |
| 0.95 | 0.25 | — | 1.1875 | Rejected in the archived tests |

Science baseline `db05214ff70e81e715b5ec2ae1057fed5aa64835` lacks a checked pair constructor for `@photometry.ContrastPair::new(reference=0.75, relative_increment=0.6)`. Adding the declaration and test before the implementation produced strict diagnostic `[0068] declaration_unimplemented`. The regression now requires `HighContrastOutOfRange` and tests both sides of the binary64 high = 1 boundary, non-finite inputs, rounding to equal values and rounding low to zero. [Black-box tests](../photometry/contrast_pair_test.mbt)

The old engine supplied log₁₀(C), defaulting to log₁₀(0.4). If a single-mode threshold existed, it doubled that threshold and bounded the reference to [0.2, 0.5] in log space. The old clear staircase starts at Δ = 0.6 and uses [0.04, 1]. The host selects the reference and step bounds. Record C, Δ, both actual nominal contrasts and the high interval, along with common geometry, quantization and the saved plan. Use that plan on retry and map `Plan::target_flags()` to the high-contrast interval. [Archived reference policy](https://github.com/pu-007/gaborsight-archive/blob/4f2a8015618bddd58967801729bee731f097fd1a/src/core/engine.ts#L203-L248) · [Runnable caller](../examples/contrast_pair/main.mbt)

Lab's four-trial single-target demo applies linear steps of ±0.1 to the target contrast within [0.1, 0.9]. The four-trial clear-image demo applies linear steps of ±0.1 to Δ within [0.04, 1] at fixed C = 0.4. The archived clear staircase moves in log₁₀(Δ), with step sizes 0.16 initially, 0.08 after the first reversal and 0.04 from the fourth reversal onward. `ContrastPair` checks each requested pair independently of the host's update rule. [Lab single-target step](https://github.com/pu-007/gaborsight-lab/blob/dc345dfda32f26063424a73ea7831f2a76aafedf/cmd/web/single_training.mbt#L39-L55) · [Archived staircase](https://github.com/pu-007/gaborsight-archive/blob/4f2a8015618bddd58967801729bee731f097fd1a/src/core/staircase.ts)

`ContrastPair` is available from this source tree. Use a pinned source checkout for integration before a release includes the constructor.

## Rebuild the two frames

The archived renderer used the center of the drawing buffer and an isotropic Gaussian. Direction and phase enter the shader in radians in screen coordinates with y down. The level-4 anchor is 6 cycles per degree, σ = 0.7° before applying the size factor (0.7, 1 or 1.4), 160 ms exposure and 400 ms between intervals. The renderer scales σ by pixels per degree and sets wavelength to pixels per degree divided by cycles per degree. It decodes background gray8 160 to linear light and uses sRGB encoding with Bayer dithering. Drawing-buffer density accounts for calibration and the presentation DPR cap. [Archived levels](https://github.com/pu-007/gaborsight-archive/blob/4f2a8015618bddd58967801729bee731f097fd1a/src/core/schedule.ts#L17-L44) · [Archived calibration](https://github.com/pu-007/gaborsight-archive/blob/4f2a8015618bddd58967801729bee731f097fd1a/src/views/TrainingView.vue#L113-L120) · [Archived units](https://github.com/pu-007/gaborsight-archive/blob/4f2a8015618bddd58967801729bee731f097fd1a/src/core/units.ts#L1-L64) · [Archived shader](https://github.com/pu-007/gaborsight-archive/blob/4f2a8015618bddd58967801729bee731f097fd1a/src/render/shaders.ts#L93-L140)

The Science example uses a synthetic 85.6 mm calibration spanning 428 buffer pixels at 500 mm, a 321×241 buffer and a centered 181×151 window. It selects size factor 1, direction −45° (equivalent to the archived +π/4 with y down), phase 0° and nearest quantization. Render each contrast with the same `generate_local_stimulus` settings. Supply the calibrated buffer-pixel scale. Science evaluates angular offsets at pixel centers and enforces strict local Nyquist sampling on each active axis across the window. The archive's one-degree conversion gives approximately 7.27 buffer pixels per cycle at the screen center under this calibration. The finite window, ray-angle sampling and nearest quantization define the Science fixture's pixel predictions. [Frame interface](../frame/pkg.generated.mbti)

`generate_local_stimulus` returns window pixels, their position and the encoded background as `LocalFrame.background_srgb`. To assemble a canvas using nearest quantization, the caller quantizes that background to gray8, fills the canvas and places the window. `generate_stimulus` returns a full frame with the background already rendered outside the window. [Local renderer](../frame/local_frame.mbt) · [Full-frame renderer](../frame/render.mbt)

Run from the repository root in Bash. The image command needs Pillow and Matplotlib.

~~~sh
set -o pipefail
for target in native js wasm wasm-gc; do
  moon run examples/contrast_pair --target "$target" | python3 -B validation/contrast_pair.py || exit
done
moon run examples/contrast_pair --target native |
  python3 -B validation/contrast_pair.py --images _build/contrast-pair-evidence
~~~

The independent reference uses fractions 1/4 and 16/25 and recomputes the Gaussian carrier from ray angles. Each backend yielded 109,324 exact gray bytes across the two orders. Linear-light and sRGB maximum absolute errors were 1.22e-15 and 9.99e-16 against the tolerance of 1e-12. The two orders exchange samples and bytes exactly. At global row 120, column 160, the high and low frames give 200 and 177. The 27,331-pixel windows differ at 20,273 positions. [Independent reference](../validation/contrast_pair.py)

![Centered high- and low-contrast Gabors with equal stripe geometry. Their row 120 profiles match the corresponding independent samples.](images/contrast-pair.webp)

At column 160 both row profiles peak. The nearest troughs deepen in the high condition. The Science and reference curves coincide at this scale. The image command saves raw row-major `.gray8` buffers, lossless PNGs and the diagnostic plot. The lossless WebP above decodes to the plot's pixels.

The existing integer proofs cover frame indexing and exactly one flagged interval. Four-backend tests and the independent reference exercise the floating-point pair and frames. Very small separated nominal contrasts can render identical gray bytes under a given display and quantization. Browser timing, physical luminance and perceptual discrimination require separate evidence. A discrimination threshold needs observed responses and an estimator.
