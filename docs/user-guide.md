# User Guide

[Home](../README.md) · [Docs Index](README.md) · [简体中文](zh-CN/user-guide.md) · [← Quickstart](quickstart.md) · [Next: API Reference →](api-reference.md)

This guide follows one synthetic visual-detection setup from screen calibration to pixel generation and adaptive trial updates. Every step keeps physical units explicit so that millimeters, CSS pixels, drawing-buffer pixels, degrees, cycles per degree (cpd), linear light, and encoded sRGB codes are never conflated.

Use `center` and `flat` as the target and blank frames. The two-interval plan gives their order, and the host presents them and records the response. [Frame example](../examples/generate_stimulus/main.mbt) · [Two-interval plan](#generate-and-replay-a-two-interval-plan-2ifc) · [Figure sources and reconstruction](gallery.md)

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

### Check both buffer calibrations

With an 85.60 mm reference card displayed at 428 CSS px and a 500 mm viewing distance, a buffer-to-CSS ratio of 1 gives `reference_px = 428` (5 px/mm), and a ratio of 2 gives `reference_px = 856` (10 px/mm). Pass these buffer widths to `Display::new`. The centered 384×384 window in the Science test has center-right code `218` at 2 cpd in both calibrations. Its horizontal Nyquist limits are about 21.8166 and 43.6332 cpd. Use the value returned by `nyquist_cpd` for boundary checks. In the test, the preceding binary64 value passes and the limit and its successor are rejected.

An undersampled horizontal carrier raises `SamplingX(Undersampled(...))` in the full-frame API and `Render(SamplingX(Undersampled(...)))` in the local API. The vertical counterpart is `SamplingY`. The error retains the available pixels per cycle. Lowering the carrier frequency can fix undersampling. An area error requires a smaller returned buffer. [Run the calibration and boundary tests](examples.md#runnable-examples) · [简体中文](zh-CN/user-guide.md#核对两档缓冲校准)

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

[`generate_local_stimulus`](api-reference.md#6-single-target-grayscale-frame--pu-007gaborsight-scienceframe) uses the full-canvas geometry and allocates only the target window. In the [runnable 4K example](../frame/README.mbt.md#只生成局部窗口), the 2×2 window on a 3840×2160 canvas returns four samples and four gray bytes. Read local indices `0` through `3` in `LocalFrame.pixels.gray8`. All four bytes are `218` with `Nearest`. A 2160×2160 local window reports `LocalPixelLimit(4665600, 4194304)`, with the requested area and limit in pixels. On the same canvas, `generate_stimulus` checks all 8,294,400 pixels and returns `PixelLimit` even for the 2×2 window.

Paste the local buffer at `LocalFrame.window`, which is column 1919, row 1079 in the 2×2 example. Fill the rest of the canvas by quantizing `background_srgb` in the same mode. A linear background of 0.5 gives code 188 with `Nearest`. For `Bayer4`, call `gray8` on `background_srgb` with `Bayer4(x=column, y=row)` in full-canvas coordinates, or tile the equivalent 4×4 pattern from `(0, 0)`. Restore that same background phase at the old window when removing or moving the target. Generate a new window at its new position so geometry and dithering use the new coordinates. The off-axis test compares 888 pixels against a legal full frame and detects both a reset Bayer origin and a one-column phase shift. [Off-axis test](../frame/local_frame_test.mbt) · [简体中文](zh-CN/user-guide.md#在-4k-画布上生成-22-窗口)

## 6. Trials, Timing & Adaptive Staircase Rules

### Current Implemented Rule (`staircase`)

`pu-007/gaborsight-science/staircase` keeps the pure 3-down/1-up response counter `Streak::respond(correct~)`:

- Start at `Zero`. Three consecutive valid hits produce `Hold`, `Hold`, `Decrease` and reset to `Zero`.
- Any valid miss immediately resets to `Zero` and returns `Increase`.
- Pass only **valid** responses to `respond`; invalid trials (early press, timeout, focus loss) must be audited separately without advancing the staircase.

`Step` gives the direction of change in stimulus strength. The schematic uses contrast levels 0.40, 0.30 and 0.22. Four reversals in 15 valid trials fall short of its example stop rule of six reversals or 40 valid trials.

### Deterministic Session and Threshold Estimate (`staircase`)

`SessionConfig::new` validates one settings record: `start_level`, `min_level`, `max_level`, `step_domain` (`Geometric(decrease_ratio~, increase_ratio~)` with dimensionless ratios, or `Linear(decrease_step~, increase_step~)` with additive steps in the level unit), `target_reversals`, `max_valid_trials`, `discard_initial_reversals` and `min_used_reversals`. Levels are positive finite numbers in one caller-chosen unit (for example, nominal contrast or degrees); geometric ratios satisfy `0 < decrease_ratio < 1` and `increase_ratio > 1`; linear steps are finite and positive. Construction rejects non-finite or non-positive levels, invalid ratios or steps, `min_level >= max_level`, a start outside the closed bounds, invalid counts, and `discard_initial_reversals + min_used_reversals > target_reversals`, with explicit `StaircaseError` reasons.

`Session::new(config)` starts at the configured level. `Session::respond(correct~)` accepts only valid responses and returns `(Session, Transition)`. `Transition` records the requested `Step`, `level_before`, `level_after`, `moved` and `reversal`. A non-Hold request multiplies the level by the corresponding ratio (`Geometric`) or adds/subtracts the corresponding step (`Linear`) and clamps to the closed bounds. A requested step whose raw target is `<= min_level` or `>= max_level` increments `bound_hit_count`. Direction exists only after actual movement: a clipped request with `moved = false` changes no direction and creates no reversal. A reversal occurs only when actual movement changes direction, and its level is `level_before` (the level before the changing move). Stop precedence after each valid response is: reaching `target_reversals` gives `stop_reason() = Some(ReversalTarget)` even if that response also reaches `max_valid_trials`; otherwise reaching `max_valid_trials` gives `Some(ValidTrialLimit)`. Once stopped, further `respond` calls leave the session unchanged and return a no-op `Hold` transition. Accessors expose `level()`, `valid_count()`, `reversal_count()`, `bound_hit_count()` and `stop_reason()`.

`Session::estimate()` reports a numeric threshold only for a stopped session. Reason precedence is `NoValidResponses` (zero valid responses), `NotStopped`, `BoundDominated` (at least half of valid responses were bound hits: `bound_hit_count >= valid_count - valid_count / 2`), `InsufficientReversals` (fewer than `min_used_reversals` reversals remain after discarding the first `discard_initial_reversals`), `UnrepresentableThreshold` (the back-transformed geometric mean is not a finite positive Double), then `Estimated`. The threshold is the geometric mean of the used reversal levels: mean of their base-10 logarithms transformed back with `10^x`, in the same unit as levels. `log10_sd` is the sample standard deviation (divisor n − 1) of those logarithms, or `None` for fewer than two used reversals. Missing values are `None`, never zero; reversal counts are not confidence intervals. `algorithm_version` is `staircase-session-v1`; record it with replay data.

Run the deterministic synthetic example and independent Python check:

```sh
moon run examples/staircase_session --target js | python3 validation/staircase_session.py
```

The example discards its first reversal (0.25), uses reversals 0.5 and 0.25, and reports threshold `0.3535533905932738` and `log10_sd=0.2128603512745581`. `moon test staircase --deny-warn --target js` runs the rule and session tests. The `staircase` package itself does not fit psychometric functions, provide confidence intervals, simulate observers, or aggregate across frequencies; the separate `observer` and `fit` packages provide deterministic simulation and a Weibull likelihood fit. No package makes clinical claims. The host owns invalid attempts, deduplication, persistence and recovery; pass only valid responses once.

![Six hits lower contrast twice. Four reversals in 15 valid trials leave the threshold unestimated.](images/staircase-trajectory.svg)

*Plate 4 · 3-down/1-up staircase trajectory and threshold reporting contract (synthetic schematic, rebuilt via `python3 validation/figures.py`). The 15 valid trials reach four reversals but not the example stop rule of six reversals or 40 valid trials, so no threshold is reported. The library implements both `Streak::respond` and the deterministic `Session`/`Session::estimate` API; the plot is illustrative, not a replay of a library run. [Full-size SVG](images/staircase-trajectory.svg) · [Formal proof](proof.md)*

### Simulated Observer and Weibull Fit (`observer`, `fit`)

`observer` evaluates `p(x) = γ + (1 − γ − δ)(1 − exp(−(x/T)^β))`, inverts it for a target accuracy strictly inside `(γ, 1 − δ)`, and draws deterministic Bernoulli responses with `(48271 × state) mod 2147483647` from an explicit seed in `1..=2147483646`. `simulate_session` replays a `@staircase.Session` until it stops and keeps each trial's level, probability, uniform variate, transition and state chain. `fit` maximizes the Bernoulli log likelihood for threshold and slope with fixed rates over a 33 × 17 log10 grid refined by an 8-neighbour pattern search (step halving, `1e-10` floor or 256 rounds); likelihood factors are floored at `1e-15` and `at_boundary` flags fits within `1e-9` of a bound. Results are deterministic point checks with no confidence interval or clinical claim.

```sh
moon run examples/psychometric --target js | python3 validation/psychometric.py
```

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

Use `plan.target_flags()` in presentation order to choose the target frame for `true` and the blank for `false`. With seed 1, drawing again during retry would still put the target in interval 1, but the next new trial would advance to `1291394886` and put the target in interval 2. [Planner API](api-reference.md#9-two-interval-plan) · [Replay and extra-draw test](../two_interval/plan_test.mbt) · [简体中文](zh-CN/user-guide.md#生成并重放两时段计划)

### Commit only a valid response

1. **Prepare.** Draw one pending `Plan` from the committed cursor. Keep it with the session ID, trial ID, stimulus condition, algorithm version, both states and target interval. Keep the committed cursor at `state_before`. If the host later reconstructs this plan, check the recorded version, validate the pre-state with `State::new`, then regenerate from it and verify the recorded post-state and target.
2. **Retry.** Record an invalid attempt with its own attempt ID and reason. Reuse the pending plan for the next attempt of that trial. Keep the cursor and staircase streak unchanged.
3. **Accept.** Check that the response belongs to the active attempt and the trial is uncommitted. Compare the choice with the planned target. An incorrect but valid choice still commits the plan and passes `correct=false` to `Streak::respond`. Commit the response, `state_after`, and any resulting staircase state together, and clear the pending plan. Start the next trial from the committed cursor.

Run `moon test two_interval/commit.mbt.md --target all --deny-warn`. The synthetic example starts at streak `Two`. A retry leaves the cursor at `1` and the streak at `Two`. The first valid hit commits `48271` and returns `Decrease`, and a duplicate does neither. [Executable example](../two_interval/commit.mbt.md) · [简体中文](zh-CN/user-guide.md#只提交有效应答)

The example is in memory. Science returns the plan and the staircase transition. The host owns durable storage, transactional deduplication, session history, recovery and export. The library proofs cover a plan draw and the staircase rule under their stated inputs. Testing the example checks the illustrated in-memory sequence. [Proof scope](proof.md) · [Session and export design](design.md)

### Presentation Timing

The planner specifies the order of the target and blank. The host supplies scheduling, input, attempt numbering and persistence. Keep the intended schedule, software callbacks and physical light onset separate.

![Two planned intervals over software callbacks and a separate row for unmeasured light onset](images/two-interval-timeline.svg)

*Plate 5 · Two-interval forced-choice (2IFC) timeline (planned protocol schematic, rebuilt via `python3 validation/figures.py`). Never equate `requestAnimationFrame` callback timestamps with physical optical onset; physical luminance and latency require external photometric and photodiode measurement. [Full-size SVG](images/two-interval-timeline.svg) · [Engine Design](design.md)*
