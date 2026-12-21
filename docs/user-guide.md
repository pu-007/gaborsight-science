# User Guide

[Home](../README.md) · [Docs Index](README.md) · [简体中文](zh-CN/user-guide.md) · [← Quickstart](quickstart.md) · [Next: API Reference →](api-reference.md)

This guide follows one synthetic visual-detection setup from screen calibration to pixel generation and adaptive trial updates. Every step keeps physical units explicit so that millimeters, CSS pixels, drawing-buffer pixels, degrees, cycles per degree (cpd), linear light, and encoded sRGB codes are never conflated.

Use `center` and `flat` from the [frame example](../examples/generate_stimulus/main.mbt) as inputs for two intervals. One contains a target, the other only the background. The host chooses the order and records responses. See [sources and reconstruction](gallery.md) for the five schematics.

## 1. Screen Scale & Visual Angle Geometry

Start with `pu-007/gaborsight-science/geometry`. The display model assumes a flat screen, square drawing-buffer pixels, and an observer positioned head-on at the screen center.

1. Measure a physical reference object on screen — for example an ID-1 card (`reference_mm = 85.60` mm).
2. Convert CSS pixels to drawing-buffer pixels **once** using the actual canvas buffer-to-CSS ratio (for example, `428 CSS px × (3840 / 1920) = 856` buffer px). Never multiply by `devicePixelRatio` a second time.
3. Construct `Display::new(reference_mm~, reference_px~, distance_mm~)` to obtain density `ρ = N / M` (px/mm) and scale `S = ρD` (px).

![Two edge rays span the centered width. One ray and the center line define the off-axis angle.](images/screen-geometry.svg)

*Plate 1 · Screen scale and visual-angle geometry (synthetic schematic, rebuilt via `python3 validation/figures.py`). Compare centered full width `2 atan(P/(2S))` against off-axis coordinate `atan(x/S)`: pixels per degree increase away from center, so `check_sampling` evaluates the local minimum density nearest `x = 0`. [Full-size SVG](images/screen-geometry.svg) · [Runnable example](../examples/geometry/main.mbt)*

Before rendering any stimulus:

- Call `check_bounds` to verify the continuous stimulus rectangle fits inside `[−W/2, W/2] × [−H/2, H/2]` without silent clipping.
- Call `display.check_sampling(min_px~, max_px~, frequency_cpd~)` to verify the axial carrier frequency is strictly below the local Nyquist limit `nyquist_cpd`. Frequencies at or above the limit raise `Undersampled(pixels_per_cycle~)`.

For the example itself, 600 mm spans 5,100 buffer px at a viewing distance of 600 mm. This gives `S = 5100 px`. The centered 5 px span about 0.05617°. The center Nyquist limit is about 44.51 cpd, so the 2 cpd carrier passes.

## 2. Explicit Spacing Units (`λ` vs `σ` vs `deg`)

Papers often report target-to-flanker separation in wavelengths (`3λ`), Gaussian standard deviations (`3σ`), or degrees (`0.5°`). The root package `pu-007/gaborsight-science` separates these with the `Spacing` enum (`Degrees`, `Wavelengths`, `Sigmas`).

![At 6 cpd and sigma 0.7°, three wavelengths span 0.5° and three sigmas span 2.1°. Right-opening E shown alongside.](images/flanker-spacing.svg)

*Plate 2 · Flanker spacing units and Tumbling E 5×5 reference mask (rebuilt via `python3 validation/figures.py`). At `f = 6 cpd` and `σ = 0.7°`, `Wavelengths(3)` is `0.5°` while `Sigmas(3)` is `2.1°`. [Full-size SVG](images/flanker-spacing.svg) · [Spacing example](../examples/spacing/main.mbt) · [Tumbling E tutorial](tutorials/tumbling-e-mask.md)*

## 3. Gabor Orientation, Carrier Frequency & Phase

`pu-007/gaborsight-science/gabor` evaluates relative linear light `L = L0 · (1 + Cg)` at angular offsets `(x_deg, y_deg)` measured from the stimulus center (`+x` right, `+y` up).

- `direction_deg` (θ) rotates the **spatial frequency vector** counter-clockwise from `+x`. Stripes run **perpendicular** to θ, so `0°` produces vertical stripes and `90°` produces horizontal stripes.
- `sigma_u_deg` acts along the frequency vector; `sigma_v_deg` acts along the stripes.
- `phase_deg` (φ) is the additive cosine phase in degrees.

See the dedicated tutorial [Why a 0° Gabor Has Vertical Stripes](tutorials/gabor-orientation.md) for the 0° / 30° / 90° linear-light and 2D FFT spectral comparison.

Use `σu = 0.25°`, `σv = 0.5°`, `θ = φ = 0°` and background 0.5 in both frames. The center gives linear light 0.7 at contrast 0.4 and 0.5 at zero contrast.

## 4. Linear Light, sRGB Encoding & 8-Bit Quantization

All stimulus modulation happens in **relative linear light** (`photometry::LinearLight`, range `[0, 1]`). Encode once to `photometry::Srgb`, then quantize with `quantization::gray8` using either `Nearest` or `Bayer4(x~, y~)`.

![At linear light 0.5 direct scaling gives 128 and sRGB nearest gives 188. Bayer ranks select 187 or 188.](images/srgb-quantization.svg)

*Plate 3 · Linear light vs. sRGB encoding and 8-bit quantization (rebuilt via `python3 validation/figures.py`). Compare the dashed linear line (`L = 0.5 → 128`) with the solid sRGB curve (`L = 0.5 → 188`, `center` peak `L = 0.7 → 218`). `Bayer4` anchors its 4×4 matrix at full-buffer `(0, 0)` so cropped windows never reset the dither phase. [Full-size SVG](images/srgb-quantization.svg) · [Photometry](../photometry/README.mbt.md) · [Quantization](../quantization/README.mbt.md)*

## 5. Rendering a Single-Target Grayscale Frame

`pu-007/gaborsight-science/frame` combines `geometry`, `gabor`, `photometry`, and `quantization` in `generate_stimulus`:

- Buffer dimensions `(width_px, height_px)` and `Window` use zero-based top-left pixel coordinates (`row` down, `column` right).
- Inside `Window`, pixel centers are converted to angular offsets relative to the window center (`+y` up), sampled in linear light, encoded once to sRGB, and quantized using full-frame `(column, row)` coordinates.
- Outside `Window`, pixels hold the background value without silently altering the Gaussian envelope.
- Read `frame.samples` for linear light and sRGB values; use `frame.gray8` only as the 8-bit encoded output buffer.

### Check the center of a 5×5 frame

Run `moon run examples/generate_stimulus` and compare `center` and `flat`, two 5×5 frames from the [example](../examples/generate_stimulus/main.mbt). In each frame, zero-based row 2 and column 2 give byte index `12`. With `Nearest`, expect `218` for the target and `188` for the blank. See the [5×5 center test](../frame/README.mbt.md#先核对-55-的中心点) and the [240×176 oblique diagnostics](../frame/README.mbt.md#从斜纹读出方向和截面).

### Render a 2×2 window on a 4K canvas

[`generate_local_stimulus`](api-reference.md#6-single-target-grayscale-frame--pu-007gaborsight-scienceframe) uses the full-canvas geometry and allocates only the target window. In the [runnable 4K example](../frame/README.mbt.md#只生成局部窗口), the 2×2 window on a 3840×2160 canvas returns four samples and four gray bytes. Read only local indices `0` through `3` in `LocalFrame.pixels.gray8`. All four bytes are `218` with `Nearest`. A 2160×2160 local window exceeds the cap and reports `LocalPixelLimit(4665600, 4194304)`.

Paste the local buffer at `LocalFrame.window` and fill the rest of the canvas by quantizing `background_srgb` with the same mode. For `Bayer4`, use each background pixel's full-canvas column and row, so the background and target share the phase anchored at `(0, 0)`.

## 6. Trials, Timing & Adaptive Staircase Rules

### Current Implemented Rule (`staircase`)

`pu-007/gaborsight-science/staircase` implements the pure 3-down/1-up response counter `Streak::respond(correct~)`:

- Start at `Zero`. Three consecutive valid hits produce `Hold`, `Hold`, `Decrease` and reset to `Zero`.
- Any valid miss immediately resets to `Zero` and returns `Increase`.
- Pass only **valid** responses to `respond`; invalid trials (early press, timeout, focus loss) must be audited separately without advancing the staircase.

The host uses contrast levels 0.40, 0.30 and 0.22. Four reversals in 15 valid trials fall short of the example stop rule (six reversals or 40 valid trials), so the threshold is pending.

![Six hits lower contrast twice. Four reversals in 15 valid trials leave the threshold unestimated.](images/staircase-trajectory.svg)

*Plate 4 · 3-down/1-up staircase trajectory and threshold reporting contract (synthetic schematic, rebuilt via `python3 validation/figures.py`). Distinguishes the implemented `Streak::respond` transitions from the planned reversal/stopping-rule estimator, which must report valid trial count, stopping rule, and explicit unestimated reasons rather than padding with zero. [Full-size SVG](images/staircase-trajectory.svg) · [Formal proof](proof.md)*

### Generate and Replay a Two-Interval Plan (2IFC)

From the repository root, run the example.

```sh
moon run examples/two_interval
```

The example starts from seed 1. Each trial has one target interval and one blank interval.

- **Trial 1, attempt 1.** Draw the plan. State `1` advances to `48271` and the target goes in interval 1.
- **Trial 1, attempt 2.** Reuse the saved plan. The next state remains `48271`.
- **Trial 2, attempt 1.** Draw from `48271` and advance to `182605794`. The target is again in interval 1.

![Trial 1 attempt 2 reuses the saved plan. Trial 2 starts at state 48271 and advances to 182605794. All three rows show interval 1 for this seed. Other seeds can place the target in interval 2.](images/two-interval-replay.svg)

*Synthetic planner output. Rebuild it from the repository root with `moonx validation/two_interval_figure.mbtx > docs/images/two-interval-replay.svg`.* To enlarge the figure, select **Raw** on the GitHub file page or download the SVG, open it separately, and zoom in. On a narrow screen, open the **…** menu in the **Preview** bar and choose **View** or **Download**. [Replay figure SVG file](images/two-interval-replay.svg) · [Example source](../examples/two_interval/main.mbt)

Record the algorithm version and both states with the plan. On interruption, keep the same trial and reuse its plan for the next attempt. To reconstruct a lost plan, check that the recorded version matches `algorithm_version`, validate the saved pre-state with `State::new`, and call `plan` on that pre-state. Verify the recorded post-state and target. Draw from the post-state only when beginning a new trial. See the [two-interval planner API](api-reference.md#9-two-interval-plan) and [简体中文](zh-CN/user-guide.md#生成并重放两时段计划).

### Presentation Timing

The planner specifies the order of the target and blank. The host supplies scheduling, input, attempt numbering and persistence. Keep the intended schedule, software callbacks and physical light onset separate.

![Two planned intervals over software callbacks and a separate row for unmeasured light onset](images/two-interval-timeline.svg)

*Plate 5 · Two-interval forced-choice (2IFC) timeline (planned protocol schematic, rebuilt via `python3 validation/figures.py`). Never equate `requestAnimationFrame` callback timestamps with physical optical onset; physical luminance and latency require external photometric and photodiode measurement. [Full-size SVG](images/two-interval-timeline.svg) · [Engine Design](design.md)*
