# API Reference

[Home](../README.md) · [Docs Index](README.md) · [简体中文](zh-CN/api-reference.md) · [← User Guide](user-guide.md) · [Next: Examples Gallery →](examples.md)

Every package in `pu-007/gaborsight-science` can be imported independently without a browser, DOM, clock, or database. Signatures below match the compiler-generated `pkg.generated.mbti` files at the current commit.

All arguments are required except `pixels_per_cell`.

## 1. Root Package — `pu-007/gaborsight-science`

Interface: [`pkg.generated.mbti`](../pkg.generated.mbti) · Example: [`examples/spacing/main.mbt`](../examples/spacing/main.mbt)

- `pub(all) enum Spacing { Degrees(Double); Wavelengths(Double); Sigmas(Double) }`
- `pub fn Spacing::degrees(Self, frequency_cpd~ : Double, sigma_deg~ : Double) -> Double raise`
  - **Units & domain:** `frequency_cpd > 0` (cycles/degree, finite), `sigma_deg > 0` (degrees, finite), spacing payload `>= 0` (finite).
  - **Returns:** Angular separation in degrees (`n / frequency_cpd` for `Wavelengths(n)`, `n * sigma_deg` for `Sigmas(n)`, `d` for `Degrees(d)`).
  - **Errors:** Raises on non-finite inputs, non-positive `frequency_cpd` or `sigma_deg`, negative spacing, overflow, or non-zero spacing underflowing to zero.

## 2. Display Geometry — `pu-007/gaborsight-science/geometry`

Interface: [`geometry/pkg.generated.mbti`](../geometry/pkg.generated.mbti) · Deep dive: [`docs/geometry.md`](geometry.md) · Example: [`examples/geometry/main.mbt`](../examples/geometry/main.mbt)

- `type Display` is opaque. Construct it via `Display::new`.
- `pub(all) suberror GeometryError { InvalidInput(String); Unrepresentable; OutsideImage; Undersampled(pixels_per_cycle~ : Double) }`
- `pub fn Display::new(reference_mm~ : Double, reference_px~ : Double, distance_mm~ : Double) -> Self raise GeometryError`
  - **Units & domain:** All three finite, positive binary64 normal numbers (`mm` for physical size/distance, buffer `px` for `reference_px`).
  - **Errors:** `InvalidInput` for non-finite/non-positive inputs; `Unrepresentable` if density or scale overflows or underflows to subnormal/zero.
- `pub fn Display::px_per_mm(Self) -> Double` — returns calibrated pixel density `ρ = reference_px / reference_mm` (px/mm).
- `pub fn Display::width_deg(Self, width_px~ : Double) -> Double raise GeometryError` — centered full width `width_px >= 0` (px) → visual angle in degrees.
- `pub fn Display::width_px(Self, width_deg~ : Double) -> Double raise GeometryError` — centered visual angle in `[0, 180)` deg → buffer pixels.
- `pub fn Display::position_deg(Self, offset_px~ : Double) -> Double raise GeometryError` — signed single-axis pixel coordinate (`+` right or up) → angle in degrees.
- `pub fn Display::offset_px(Self, position_deg~ : Double) -> Double raise GeometryError` — signed angle in `(-90, 90)` deg → buffer pixel coordinate.
- `pub fn Display::separation_deg(Self, a_px~ : Double, b_px~ : Double) -> Double raise GeometryError` — angular distance `|θ(b) − θ(a)|` in degrees between two coordinates on the same axis.
- `pub fn Display::nyquist_cpd(Self, min_px~ : Double, max_px~ : Double) -> Double raise GeometryError` — binary64 axial Nyquist rejection threshold `T` (cpd) over closed interval `[min_px, max_px]` (`min_px <= max_px`).
- `pub fn Display::check_sampling(Self, min_px~ : Double, max_px~ : Double, frequency_cpd~ : Double) -> Double raise GeometryError` — returns `pixels_per_cycle` when `0 < frequency_cpd < T`; raises `Undersampled(pixels_per_cycle~)` when `frequency_cpd >= T`.
- `pub fn check_bounds(image_width_px~ : Int32, image_height_px~ : Int32, center_x_px~ : Double, center_y_px~ : Double, width_px~ : Double, height_px~ : Double) -> Unit raise GeometryError` — checks that a centered rectangle fits inside an `image_width_px × image_height_px` buffer without clipping; raises `OutsideImage` if any edge exceeds `±W/2` or `±H/2`.

## 3. Photometry — `pu-007/gaborsight-science/photometry`

Interface: [`photometry/pkg.generated.mbti`](../photometry/pkg.generated.mbti) · Runnable guide: [`photometry/README.mbt.md`](../photometry/README.mbt.md) · Example: [`examples/photometry/main.mbt`](../examples/photometry/main.mbt)

- `pub struct LinearLight { value : Double }` (read-only `.value` in `[0, 1]`)
- `pub struct Srgb { value : Double }` (read-only `.value` in `[0, 1]`)
- `pub(all) suberror PhotometryError { InvalidSrgb; InvalidLight; InvalidContrast; InvalidSample; ReversedExtrema; ZeroDenominator; OutOfRange; Underflow }`
- `pub fn LinearLight::new(Double) -> Self raise PhotometryError` — finite value in `[0, 1]`.
- `pub fn LinearLight::encode(Self) -> Srgb raise PhotometryError` — W3C single-channel linear → sRGB transfer function.
- `pub fn LinearLight::modulate(Self, contrast~ : Double, sample~ : Double) -> Self raise PhotometryError` — computes `L0 · (1 + contrast · sample)` for `contrast ∈ [0, 1]`, `sample ∈ [-1, 1]`; rejects overflow (`OutOfRange`) and positive-result underflow (`Underflow`) without silent clamping.
- `pub fn Srgb::new(Double) -> Self raise PhotometryError` — finite value in `[0, 1]`.
- `pub fn Srgb::decode(Self) -> LinearLight raise PhotometryError` — W3C single-channel sRGB → linear transfer function.
- `pub fn michelson(minimum~ : LinearLight, maximum~ : LinearLight) -> Double raise PhotometryError` — computes `(maximum − minimum) / (maximum + minimum)`; raises `ReversedExtrema` if `minimum > maximum` or `ZeroDenominator` if both are `0`.
- `pub fn contrast_sensitivity(threshold~ : Double) -> Double raise PhotometryError` — available in the published `0.6.0` package; the earlier `0.5.0` package does not export it (calling it from a consumer that installed `0.5.0` gives `E4021`). Returns `1 / threshold` for a detection contrast threshold in `(0, 1]` (dimensionless reciprocal contrast); raises `InvalidContrast` for non-finite, zero, negative or `> 1` thresholds and `OutOfRange` when the reciprocal overflows. It does not convert a discrimination relative increment without a reference contrast.
- `pub fn ContrastPair::new(reference~ : Double, relative_increment~ : Double) -> Self raise ContrastPairError` computes a nominal pair with the reference at its geometric center. The result exposes read-only `low` and `high` fields of type `Double`. [Inputs, failures and runnable example](contrast-pair.md)

## 4. 8-Bit Quantization — `pu-007/gaborsight-science/quantization`

Interface: [`quantization/pkg.generated.mbti`](../quantization/pkg.generated.mbti) · Runnable guide: [`quantization/README.mbt.md`](../quantization/README.mbt.md) · Example: [`examples/quantization/main.mbt`](../examples/quantization/main.mbt)

- `pub(all) enum Mode { Nearest; Bayer4(x~ : Int32, y~ : Int32) }`
- `pub(all) suberror QuantizationError { NegativePixel(x~ : Int32, y~ : Int32) }`
- `pub fn gray8(@photometry.Srgb, mode~ : Mode) -> Byte raise QuantizationError`
  - **Units & domain:** Accepts already-encoded `Srgb` (never re-encodes). `Bayer4` requires `x >= 0, y >= 0` in full-buffer coordinates (`x` right, `y` down).
  - **Returns:** 8-bit grayscale `Byte` in `0..=255`.
  - **Errors:** `NegativePixel(x~, y~)` if either coordinate is negative.

## 5. Gabor Point Sampling — `pu-007/gaborsight-science/gabor`

Interface: [`gabor/pkg.generated.mbti`](../gabor/pkg.generated.mbti) · Runnable guide: [`gabor/README.mbt.md`](../gabor/README.mbt.md) · Example: [`examples/gabor/main.mbt`](../examples/gabor/main.mbt)

- `type Gabor` is opaque and immutable after construction.
- `pub(all) suberror GaborError { InvalidFrequency; InvalidSigmaU; InvalidSigmaV; InvalidDirection; InvalidPhase; InvalidPosition; Unrepresentable; Photometry(@photometry.PhotometryError) }`
- `pub fn Gabor::new(frequency_cpd~ : Double, sigma_u_deg~ : Double, sigma_v_deg~ : Double, direction_deg~ : Double, phase_deg~ : Double, background~ : @photometry.LinearLight, contrast~ : Double) -> Self raise GaborError`
  - **Units & domain:** `frequency_cpd > 0` (cpd), `sigma_u_deg > 0` and `sigma_v_deg > 0` (deg), finite `direction_deg` and `phase_deg` (deg), `contrast ∈ [0, 1]`.
- `pub fn Gabor::sample(Self, x_deg~ : Double, y_deg~ : Double) -> @photometry.LinearLight raise GaborError`
  - **Units & domain:** Finite angular offsets from stimulus center (`+x` right, `+y` up, deg). Rejects `|f·u| >= 2^51` cycles or non-finite/underflowing intermediate products with `Unrepresentable`.
- `pub fn Gabor::carrier_sample(Self, x_deg~ : Double, y_deg~ : Double) -> Double raise GaborError` returns signed `g` in [−1, 1] independently of background and contrast, using the same offsets and carrier representability checks.

## 6. Single-Target Grayscale Frame — `pu-007/gaborsight-science/frame`

Interface: [`frame/pkg.generated.mbti`](../frame/pkg.generated.mbti) · Runnable guide: [`frame/README.mbt.md`](../frame/README.mbt.md) · Example: [`examples/generate_stimulus/main.mbt`](../examples/generate_stimulus/main.mbt)

- `pub(all) struct Window { left_px : Int32; top_px : Int32; width_px : Int32; height_px : Int32 }`
- `pub(all) struct Target { frequency_cpd : Double; sigma_u_deg : Double; sigma_v_deg : Double; direction_deg : Double; phase_deg : Double; contrast : Double }`
- `pub(all) enum Mode { Nearest; Bayer4 }`
- `pub struct Sample { linear : @photometry.LinearLight; srgb : @photometry.Srgb }`
- `pub struct Frame { width_px : Int32; height_px : Int32; samples : ReadOnlyArray[Sample]; gray8 : Bytes }`
- `pub(all) suberror FrameError { InvalidSize; AreaOverflow; PixelLimit; Geometry(@geometry.GeometryError); SamplingX(@geometry.GeometryError); SamplingY(@geometry.GeometryError); Carrier(@gabor.GaborError); Encoding(@photometry.PhotometryError); Quantization(@quantization.QuantizationError) }`
- `pub fn generate_stimulus(display~ : @geometry.Display, width_px~ : Int32, height_px~ : Int32, window~ : Window, target~ : Target, background~ : @photometry.LinearLight, mode~ : Mode) -> Frame raise FrameError`
  - **Domain & layout:** `width_px > 0`, `height_px > 0`, `width_px * height_px <= 4_194_304`. Window dimensions must be positive and the window must fit the buffer. Invalid bounds raise `Geometry`, failed sampling checks raise `SamplingX` or `SamplingY`. Row-major index `row * width_px + column` from top-left `(0, 0)`.
- `pub struct LocalFrame { canvas_width_px; canvas_height_px; window : Window; pixels : Frame; background_srgb : @photometry.Srgb }` — `pixels` contains only the target window, row-major from its top-left. `window` retains its top-left-origin full-canvas location.
- `pub(all) suberror LocalFrameError { LocalPixelLimit(requested_pixels~ : Int64, limit_pixels~ : Int32); Render(FrameError) }`
- `pub fn pixel_limit() -> Int32` — output limit, currently `4_194_304` samples.
- `pub fn generate_local_stimulus(display~, canvas_width_px~, canvas_height_px~, window~, target~, background~, mode~) -> LocalFrame raise LocalFrameError` — canvas and window use buffer pixels. Checks canvas and window dimensions, window bounds, then the window area. Allocates only `window.width_px * window.height_px` samples and bytes. Pixel centers, visual angles and axial Nyquist checks use the original canvas. `Bayer4` uses full-canvas coordinates `(window.left_px + column, window.top_px + row)`. Resource errors report the Int64 requested area and the output limit. Geometry, carrier, sampling, encoding and quantization failures are wrapped in `Render(FrameError)`.

### Multi-Gabor layout

- `PlacedTarget { x_deg; y_deg; window; target }` combines a carrier with its own sampling rectangle. Both angular coordinates are relative to canvas center, right/up positive, within (−90°, 90°). The resolved center must lie strictly inside the in-bounds pixel window.
- `generate_layout(display~, width_px~, height_px~, targets~, background~, mode~) -> Frame raise LayoutError` accepts an ordered `ReadOnlyArray[PlacedTarget]`. An empty list gives background. The full canvas is subject to the ordinary output area limit.
- `generate_local_layout(display~, canvas_width_px~, canvas_height_px~, window~, targets~, background~, mode~) -> LocalFrame raise LayoutError` validates each placement and its sampling interval, then renders the requested in-bounds output window using original canvas coordinates for both geometry and Bayer4. The area limit applies to that output window. The gamut check covers only emitted pixels.
- `LayoutError` carries `Output(LocalFrameError)`, `Placement(index~, cause~ : FrameError)` with the zero-based placement index, or `CompositeLight(row~, column~, cause~ : PhotometryError)` with global coordinates. Sampling uses the existing strict Nyquist checks on each active carrier axis across the whole support. The composite has one shared linear background and one encode/quantize pass. [Runnable three-Gabor guide](triplet.md)

## 7. Tumbling E Optotype Mask — `pu-007/gaborsight-science/tumbling_e`

Interface: [`tumbling_e/pkg.generated.mbti`](../tumbling_e/pkg.generated.mbti) · Package guide: [`tumbling_e/README.md`](../tumbling_e/README.md) · Example: [`examples/tumbling_e/main.mbt`](../examples/tumbling_e/main.mbt)

- `pub(all) enum Opening { Right; Down; Left; Up }` (`#derive(Eq, @debug.Debug)`)
- `pub(all) suberror MaskError { InvalidScale(Int32); OutOfBounds(row~ : Int32, column~ : Int32) }` (`#derive(Eq, @debug.Debug)`)
- `pub fn Opening::clockwise(Self) -> Self` — rotates the opening 90° clockwise (`Right → Down → Left → Up → Right`).
- `pub fn Opening::foreground(Self, row~ : Int32, column~ : Int32, pixels_per_cell? : Int32) -> Bool raise MaskError`
  - **Defaults & domain:** `pixels_per_cell` defaults to `1`, valid range `1..=429496729` (so `5 * pixels_per_cell` fits in `Int32`). `row` and `column` must lie in `0..<(5 * pixels_per_cell)`.

## 8. Staircase Rule, Session and Threshold Estimate — `pu-007/gaborsight-science/staircase`

Interface: [`staircase/pkg.generated.mbti`](../staircase/pkg.generated.mbti) · Implementation: [`rule.mbt`](../staircase/rule.mbt), [`session.mbt`](../staircase/session.mbt), [`estimate.mbt`](../staircase/estimate.mbt) · Proof: [`docs/proof.md`](proof.md) · Example: [`examples/staircase_session/main.mbt`](../examples/staircase_session/main.mbt) · Independent check: [`validation/staircase_session.py`](../validation/staircase_session.py)

- `pub(all) enum Streak { Zero; One; Two }` and `pub(all) enum Step { Hold; Increase; Decrease }` (`#derive(Eq, @debug.Debug)`).
- `pub fn Streak::respond(Self, correct~ : Bool) -> (Self, Step)` — on a correct response, `Zero→One(Hold)`, `One→Two(Hold)`, and `Two→Zero(Decrease)`. A valid incorrect response returns `(Zero, Increase)`. The caller determines validity and submits each accepted response once. The returned `Step` is a direction only; keep using it for custom step rules, or use the checked session below.
- `pub let algorithm_version : String` is `staircase-session-v1`. Store it with session and replay records.
- `pub(all) enum StepDomain { Geometric(decrease_ratio~ : Double, increase_ratio~ : Double); Linear(decrease_step~ : Double, increase_step~ : Double) }` selects the step domain. `Geometric` multiplies the positive level by dimensionless ratios (`0 < decrease_ratio < 1`, `increase_ratio > 1`); `Linear` subtracts or adds positive increments in the same unit as the levels (`decrease_step > 0`, `increase_step > 0`).
- `pub(all) enum StopReason { ReversalTarget; ValidTrialLimit }` is returned as `Some(reason)` once the session stops; `None` means active.
- `pub(all) suberror StaircaseError { InvalidStartLevel; InvalidMinLevel; InvalidMaxLevel; InvalidBounds; StartOutsideBounds; InvalidDecreaseRatio; InvalidIncreaseRatio; InvalidDecreaseStep; InvalidIncreaseStep; InvalidTargetReversals; InvalidMaxValidTrial; InvalidDiscardReversals; InvalidMinUsedReversals; IncompatibleReversalCounts }` carries the rejected configuration class.
- `pub struct SessionConfig { start_level; min_level; max_level; step_domain; target_reversals; max_valid_trials; discard_initial_reversals; min_used_reversals }` (`Double` levels and `Int32` counts; the ratios or steps live inside `step_domain`).
- `pub fn SessionConfig::new(start_level~, min_level~, max_level~, step_domain~, target_reversals~, max_valid_trials~, discard_initial_reversals~, min_used_reversals~) -> Self raise StaircaseError`
  - **Units & domain.** `start_level`, `min_level`, `max_level` are finite positive levels in one caller-chosen unit with `min_level <= start_level <= max_level` and `min_level < max_level`. `Geometric` ratios are finite with `0 < decrease_ratio < 1` and `increase_ratio > 1`; `Linear` steps are finite and positive in the same level unit (rejections use `InvalidDecreaseRatio`, `InvalidIncreaseRatio`, `InvalidDecreaseStep`, `InvalidIncreaseStep`). Counts satisfy `target_reversals >= 1`, `max_valid_trials >= 1`, `discard_initial_reversals >= 0`, `min_used_reversals >= 1`, and `discard_initial_reversals + min_used_reversals <= target_reversals`.
- `type Session` is opaque. `Session::new(config : SessionConfig) -> Session` starts at `start_level` with `Zero` streak and zero counts.
  - `Session::level(Self) -> Double` returns the current level.
  - `Session::valid_count(Self) -> Int32`, `Session::reversal_count(Self) -> Int32`, `Session::bound_hit_count(Self) -> Int32` and `Session::stop_reason(Self) -> StopReason?` expose session audit state.
  - `pub struct Transition { step : Step; level_before : Double; level_after : Double; moved : Bool; reversal : Bool }`.
  - `Session::respond(Self, correct~ : Bool) -> (Self, Transition)` consumes one valid response. `Hold` leaves the level; `Decrease` multiplies by `decrease_ratio` under `Geometric` or subtracts `decrease_step` under `Linear`; `Increase` multiplies by `increase_ratio` or adds `increase_step`; the result is clamped to `[min_level, max_level]`. A non-Hold request whose raw target is `<= min_level` or `>= max_level` counts as a bound hit. Direction is created only by actual movement; a clipped non-moving request changes no direction and cannot reverse. A reversal occurs only when actual movement changes direction, and its recorded level is `level_before`. Stop checks run after each valid response: `target_reversals` yields `ReversalTarget` even when `max_valid_trials` is also reached on that response; otherwise `max_valid_trials` yields `ValidTrialLimit`. Once stopped, `respond` returns the same session and a no-op `Hold` transition.
- `pub(all) enum EstimateReason { Estimated; NoValidResponses; NotStopped; InsufficientReversals; BoundDominated; UnrepresentableThreshold }` (`#derive(Eq, @debug.Debug)`).
- `pub struct Estimate { reason; threshold : Double?; log10_sd : Double?; valid_count; reversal_count; used_reversal_count; bound_hit_count }`.
- `Session::estimate(Self) -> Estimate` — precedence: zero valid responses gives `NoValidResponses`; an active session gives `NotStopped`; at least half of valid responses being bound hits (`bound_hit_count >= valid_count - valid_count / 2`) gives `BoundDominated`; after discarding the first `discard_initial_reversals` reversal levels, fewer than `min_used_reversals` remaining gives `InsufficientReversals`; a back-transformed geometric mean that is not a finite positive Double gives `UnrepresentableThreshold`; otherwise `Estimated`. `threshold` is the geometric mean of the used reversal levels (mean of log10 values transformed back by `10^x`), in the same unit as levels. `log10_sd` is their sample standard deviation in base-10 log space (divisor n − 1), or `None` for fewer than two used reversals. Missing values are `None`, never zero; reversal counts are not confidence intervals. The estimator does not require or imply clinical validity, psychometric-function fitting, or cross-frequency aggregation; simulated observers and a separate Weibull fit live in sections 12 and 13. The host owns invalid attempts, deduplication, storage and recovery.

[Executable examples](../staircase/rule_test.mbt) · [Session tests](../staircase/session_test.mbt) · [Runnable example](../examples/staircase_session/main.mbt) · `moon test staircase --deny-warn`

## 9. Two-Interval Plan

Import `pu-007/gaborsight-science/two_interval`.

- `algorithm_version : String` is `minstd-rand-2ifc-v1`. Store and check this version when reconstructing a plan.
- `pub(all) enum Interval { First; Second }` names the target or the host's response in presentation order.
- `pub(all) suberror StateError { InvalidState(Int64) }` carries the rejected raw state.
- `State::new(value : Int64) -> State raise StateError` accepts a unitless seed or recorded state from `1` through `2147483646` inclusive. It raises `InvalidState(value)` for other values and performs no draw. Read the integer from `State.value`.
- `State::plan(Self) -> Plan` returns immutable `state_before`, `state_after` and `target_interval` fields. It advances once with `(48271 × state_before.value) mod 2147483647` in Int64. A result up to and including `1073741823` assigns `First` and a larger result assigns `Second`. This v1 mapping uses the two equal halves of the legal output domain. Short runs can repeat either position.
- `Plan::target_flags(Self) -> (Bool, Bool)` gives the two target flags in presentation order. Read the same `Plan` for retries. This method draws no state. The host owns trial and attempt IDs, conditions, version checking, and timing.

Keep `state_after` with the pending plan and use it as the next committed cursor only when the host accepts a valid response. `State::plan` and `Streak::respond` return values without changing host state. The host handles which events are eligible, atomic commits, persistence and exports. [Commit lifecycle](user-guide.md#commit-only-a-valid-response) · [Executable in-memory example](../two_interval/commit.mbt.md)

The recurrence is the non-cryptographic C++ `std::minstd_rand` engine. This interface explicitly rejects zero and out-of-range states. [Engine specification](https://eel.is/c++draft/rand.predef) · [Generated interface](../two_interval/pkg.generated.mbti) · [Known-vector tests](../two_interval/plan_test.mbt) · [Replay example](user-guide.md#generate-and-replay-a-two-interval-plan-2ifc)

## 10. Crowding Letter Array — `pu-007/gaborsight-science/crowding`

Interface: [`crowding/pkg.generated.mbti`](../crowding/pkg.generated.mbti) · Package guide: [`crowding/README.md`](../crowding/README.md) · Example: [`examples/crowding_array/main.mbt`](../examples/crowding_array/main.mbt) · Independent check: [`validation/crowding.py`](../validation/crowding.py)

- `pub let algorithm_version : String` is `crowding-letter-array-v1`; `pub let contrast_definition : String` records `Lmin = L0 * (1 - contrast) / (1 + contrast)`.
- `pub fn opening_for_trial(trial_id~ : Int32) -> @tumbling_e.Opening` cycles `Right, Down, Left, Up` for ids `1, 2, 3, 0` modulo 4; negative ids wrap into the same cycle.
- `pub(all) suberror CrowdingError { InvalidLetterSize; InvalidGapRatio; InvalidGridSize; InvalidContrast; Clipped; PixelLimit(requested_pixels~ : Int64, limit_pixels~ : Int32); Geometry(@geometry.GeometryError); Photometry(@photometry.PhotometryError); Quantization(@quantization.QuantizationError); Mask(@tumbling_e.MaskError) }`.
- `pub struct Condition { opening; letter_size_deg; gap_ratio; grid_n; contrast }` is built with `Condition::new(opening~, letter_size_deg~, gap_ratio~, grid_n~, contrast~) -> Self raise CrowdingError`.
  - **Domain.** Letter edge length must be finite and positive; the center spacing ratio must be finite and `> 1`; `grid_n` must be a positive odd `Int32`; contrast must be finite in `[0, 1]`. Rejections use the matching constructor error variant.
  - `Condition::center_spacing_deg(Self) -> Double` returns `letter_size_deg * gap_ratio`; `edge_gap_deg(Self) -> Double` returns `letter_size_deg * (gap_ratio - 1)`; `extent_deg(Self) -> Double` returns the square half-extent `((grid_n - 1) / 2) * center_spacing + letter_size / 2`.
  - `Condition::foreground_light(Self, background~ : @photometry.LinearLight) -> @photometry.LinearLight raise CrowdingError` returns the darkened minimum `L0 * (1 - contrast) / (1 + contrast)`.
- `window(display~, canvas_width_px~, canvas_height_px~, condition~) -> @frame.Window raise CrowdingError` converts the angular half-extent to buffer pixels, rounds it outward symmetrically around canvas center, and rejects `Clipped` or geometry failures.
- `pub struct ArrayFrames { window : @frame.Window; absent : Bytes; present : Bytes; background_gray8 : Byte; foreground_gray8 : Byte }`.
- `generate_frames(display~, canvas_width_px~, canvas_height_px~, condition~, background~) -> ArrayFrames raise CrowdingError` renders both nearest-quantized gray8 buffers of the same window. `absent` hides only the center letter while the outer array stays visible; `present` shows all letters. Windows above `frame.pixel_limit()` raise `PixelLimit`; geometry, mask, photometry and quantization errors propagate without partial frames.

## 11. Moving Gabor Direction — `pu-007/gaborsight-science/moving_gabor`

Interface: [`moving_gabor/pkg.generated.mbti`](../moving_gabor/pkg.generated.mbti) · Package guide: [`moving_gabor/README.md`](../moving_gabor/README.md) · Example: [`examples/moving/main.mbt`](../examples/moving/main.mbt) · Independent check: [`validation/moving_gabor.py`](../validation/moving_gabor.py)

- `pub let algorithm_version : String` is `moving-gabor-direction-v1`.
- `pub(all) enum Direction { Left; Right; Up; Down }` and `pub(all) enum Axis { Horizontal; Vertical }` derive `Eq` and `Debug`.
- `pub fn direction_for_trial(trial_id~ : Int32) -> Direction` cycles `Left, Right, Up, Down` for ids `1, 2, 3, 0` modulo 4; negative ids wrap into the same cycle.
- `Direction::axis(Self) -> Axis` maps horizontal directions to `Horizontal` and vertical ones to `Vertical`. `Direction::carrier_direction_deg(Self) -> Double` is `0.0` on the horizontal axis and `90.0` on the vertical axis. `Direction::target_interval(Self) -> @two_interval.Interval` maps `Left` and `Down` to `First`, `Right` and `Up` to `Second`.
- `pub(all) suberror MovingGaborError { InvalidShift; InvalidGap; InvalidSupportRadius; InvalidFrequency; InvalidSigmaU; InvalidSigmaV; InvalidContrast; InvalidPhase; Clipped; Geometry(@geometry.GeometryError); Layout(@frame.LayoutError) }`.
- `pub struct Condition { direction; shift_deg; gap_deg; support_radius_deg; frequency_cpd; sigma_u_deg; sigma_v_deg; contrast; phase_deg }` is built with `Condition::new(direction~, shift_deg~, gap_deg~, support_radius_deg~, frequency_cpd~, sigma_u_deg~, sigma_v_deg~, contrast~, phase_deg~) -> Self raise MovingGaborError`. Shift, gap and support radius must be finite in `(0, 90)` degrees; frequency and sigmas finite and positive; contrast finite in `[0, 1]`; phase finite.
- `Condition::target(Self) -> @frame.Target` returns the shared carrier with `direction_deg` derived from the displacement axis.
- `pub struct Layout { reference_a : @frame.PlacedTarget; reference_b : @frame.PlacedTarget; shifted : @frame.PlacedTarget; window : @frame.Window }`.
- `layout(display~, canvas_width_px~, canvas_height_px~, condition~) -> Layout raise MovingGaborError` places the two references at `(0, ±gap)` for horizontal or `(∓gap, 0)` for vertical displacement and the shifted Gabor at `shift_deg` along the chosen direction. Each support is the outward-rounded square around center ± support radius; the union is returned as `window`. Supports crossing the canvas raise `Clipped`.
- `generate_local_frame(display~, canvas_width_px~, canvas_height_px~, condition~, background~, mode~ : @frame.Mode) -> @frame.LocalFrame raise MovingGaborError` renders `[reference_a, reference_b, shifted]` with `frame.generate_local_layout`; frame placement, sampling and composite errors are wrapped in `Layout`.

## 12. Simulated Observer and Session Simulation — `pu-007/gaborsight-science/observer`

Interface: [`observer/pkg.generated.mbti`](../observer/pkg.generated.mbti) · Package guide: [`observer/README.md`](../observer/README.md) · Example: [`examples/psychometric/main.mbt`](../examples/psychometric/main.mbt) · Independent check: [`validation/psychometric.py`](../validation/psychometric.py)

- `pub let algorithm_version : String` is `observer-weibull-minstd-v1`.
- `pub(all) suberror ObserverError { InvalidThreshold; InvalidSlope; InvalidGuessRate; InvalidLapseRate; InvalidRates; InvalidLevel; InvalidAccuracy; InvalidSeed; Unrepresentable }` (`#derive(Eq, @debug.Debug)`).
- `pub struct Curve { threshold; slope; guess_rate; lapse_rate }` uses the Weibull curve `p(x) = gamma + (1 - gamma - delta) * (1 - exp(-(x / threshold)^slope))`.
  - `Curve::new(threshold~, slope~, guess_rate~, lapse_rate~) -> Self raise ObserverError` requires finite positive `threshold` and `slope`; finite rates in `[0, 1)` with `guess_rate + lapse_rate < 1`; rejections use `InvalidThreshold`, `InvalidSlope`, `InvalidGuessRate`, `InvalidLapseRate`, `InvalidRates`.
  - `Curve::probability(level~) -> Double raise ObserverError` accepts a finite non-negative level in the same unit as `threshold` (`InvalidLevel`) and raises `Unrepresentable` if the result leaves `[0, 1]`.
  - `Curve::level_for_accuracy(accuracy~) -> Double raise ObserverError` inverts the curve for a finite accuracy strictly inside `(guess_rate, 1 - lapse_rate)` using `-ln(1 - fraction)`, returning a finite positive level; invalid targets raise `InvalidAccuracy`, non-finite or non-positive results raise `Unrepresentable`.
- `pub struct Observer { curve; state }` is a deterministic Bernoulli observer built with `Observer::new(curve~, seed~) -> Self raise ObserverError`; the seed must satisfy `1 <= seed <= 2147483646` (`InvalidSeed`). `Observer::state() -> Int64` and `Observer::curve() -> Curve` expose its state and curve.
- `Observer::respond(level~) -> (Observer, Response) raise ObserverError` evaluates `probability(level)` and always advances the state once with `(48271 * state_before) mod 2147483647` in `Int64`; `uniform = (state_after - 1) / 2147483646` and `correct = uniform < probability`. `Response` records `level`, `correct`, `probability`, `uniform`, `state_before` and `state_after`. No host clock or global random source is read; an out-of-domain next state raises `Unrepresentable`.
- `pub struct SimulatedTrial { index; level_before; probability; uniform; correct; step : @staircase.Step; level_after; moved; reversal; state_before; state_after }` and `pub struct Simulation { curve; config; seed; trials : Array[SimulatedTrial]; estimate : @staircase.Estimate; stop_reason : @staircase.StopReason?; final_level }`.
- `simulate_session(curve~, config~, seed~) -> Simulation raise ObserverError` starts a `@staircase.Session` from `config`, draws one observer response at the current level, submits that valid response once, and repeats until `Session::stop_reason()` is non-`None`. Each recorded trial keeps the exact level, probability, uniform variate, transition flags and state chain for independent replay; `estimate` and `stop_reason` are the stopped session's values.

[Runnable example](../examples/psychometric/main.mbt) · [Tests](../observer/observer_test.mbt) · `moon test observer --deny-warn`

## 13. Weibull Likelihood Fit — `pu-007/gaborsight-science/fit`

Interface: [`fit/pkg.generated.mbti`](../fit/pkg.generated.mbti) · Package guide: [`fit/README.md`](../fit/README.md) · Example: [`examples/psychometric/main.mbt`](../examples/psychometric/main.mbt) · Independent check: [`validation/psychometric.py`](../validation/psychometric.py)

- `pub let algorithm_version : String` is `weibull-fit-grid-v1`.
- `pub(all) suberror FitError { InvalidGuessRate; InvalidLapseRate; InvalidRates; InvalidThresholdBounds; InvalidSlopeBounds; InvalidLevel; NoObservations; NonFiniteLikelihood; UnrepresentableCurve }` (`#derive(Eq, @debug.Debug)`).
- `pub struct FitConfig { guess_rate; lapse_rate; threshold_min; threshold_max; slope_min; slope_max }` is built with `FitConfig::new(guess_rate~, lapse_rate~, threshold_min~, threshold_max~, slope_min~, slope_max~) -> Self raise FitError`. Fixed rates follow the same `[0, 1)` and sum `< 1` rules as `Curve`; threshold and slope bounds must be finite positive with strict `min < max` ordering (`InvalidThresholdBounds`, `InvalidSlopeBounds`).
- `pub struct Observation { level; correct }` is built with `Observation::new(level~, correct~) -> Self raise FitError`; `level` must be finite and non-negative (`InvalidLevel`).
- `pub struct Fit { curve : @observer.Curve; log_likelihood : Double; evaluations : Int32; at_boundary : Bool }`.
- `fit_weibull(observations : ReadOnlyArray[Observation], config~) -> Fit raise FitError` maximizes the Bernoulli log likelihood with fixed guess and lapse rates over a deterministic log10 grid of 33 thresholds × 17 slopes spanning the configured bounds, then refines the best grid point with an 8-neighbour pattern search that halves both log10 steps whenever a round does not improve, stopping when both steps are at most `1e-10` or after 256 rounds. Each likelihood factor `q` is clamped to `[1e-15, 1 - 1e-15]` before `ln`; `evaluations` counts every likelihood evaluation; `at_boundary` is true when the fitted log10 threshold or slope lies within `1e-9` of a bound. Empty observations raise `NoObservations`, non-finite sums raise `NonFiniteLikelihood`, and a final curve that fails `Curve::new` raises `UnrepresentableCurve`. The fit is a deterministic point estimate with no confidence interval and makes no clinical claim.

[Runnable example](../examples/psychometric/main.mbt) · [Tests](../fit/fit_test.mbt) · `moon test fit --deny-warn`
