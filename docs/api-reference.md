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

## 8. 3-Down/1-Up Staircase Rule — `pu-007/gaborsight-science/staircase`

Interface: [`staircase/pkg.generated.mbti`](../staircase/pkg.generated.mbti) · Implementation: [`staircase/rule.mbt`](../staircase/rule.mbt) · Proof: [`docs/proof.md`](proof.md)

- `pub(all) enum Streak { Zero; One; Two }` (`#derive(Eq, @debug.Debug)`)
- `pub(all) enum Step { Hold; Increase; Decrease }` (`#derive(Eq, @debug.Debug)`)
- `pub fn Streak::respond(Self, correct~ : Bool) -> (Self, Step)`
  - **Behavior.** On a correct response, `Zero→One(Hold)`, `One→Two(Hold)`, and `Two→Zero(Decrease)`. A valid incorrect response returns `(Zero, Increase)`. The caller determines validity and submits each accepted response once. The returned `Step` is a direction. The caller applies step sizes and bounds and owns reversals, stopping and estimation.


[Executable examples](../staircase/rule_test.mbt) · `moon test staircase --deny-warn`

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
