///|
/// Version identifier for the moving-Gabor direction protocol definitions.
pub let algorithm_version : String = "moving-gabor-direction-v1"

///|
/// Four possible offsets of the central Gabor relative to the fixed reference
/// axis. Left and Right shift along x; Up and Down shift along y.
#derive(Eq, Debug)
pub(all) enum Direction {
  Left
  Right
  Up
  Down
}

///|
/// Axis of the reference Gabor pair and of the displacement direction.
#derive(Eq, Debug)
pub(all) enum Axis {
  Horizontal
  Vertical
}

///|
/// Deterministic direction schedule for consecutive trial ids. Ids 1, 2, 3
/// and 0 (modulo 4) select Left, Right, Up and Down. Negative ids wrap into
/// the same cycle.
pub fn direction_for_trial(trial_id~ : Int32) -> Direction {
  let index = (trial_id % 4 + 4) % 4
  match index {
    1 => Left
    2 => Right
    3 => Up
    _ => Down
  }
}

///|
/// Displacement axis implied by a direction.
pub fn Direction::axis(self : Direction) -> Axis {
  match self {
    Left | Right => Horizontal
    Up | Down => Vertical
  }
}

///|
/// Carrier frequency-vector direction in degrees for this direction. The
/// horizontal displacement uses 0° so the carrier varies along x; the
/// vertical displacement uses 90° so it varies along y.
pub fn Direction::carrier_direction_deg(self : Direction) -> Double {
  match self.axis() {
    Horizontal => 0.0
    Vertical => 90.0
  }
}

///|
/// Two-interval target interval for the correct offset. The two reference
/// Gabors sit on the axis perpendicular to the displacement, so Left and
/// Down map to the first interval and Right and Up to the second.
pub fn Direction::target_interval(self : Direction) -> @two_interval.Interval {
  match self {
    Left | Down => @two_interval.First
    Right | Up => @two_interval.Second
  }
}

///|
/// Condition validation and rendering failures. `Clipped` means a target
/// support does not fit inside the canvas. Frame layout failures retain the
/// original indexed placement and composite causes.
pub(all) suberror MovingGaborError {
  InvalidShift
  InvalidGap
  InvalidSupportRadius
  InvalidFrequency
  InvalidSigmaU
  InvalidSigmaV
  InvalidContrast
  InvalidPhase
  Clipped
  Geometry(@geometry.GeometryError)
  Layout(@frame.LayoutError)
}

///|
/// One moving-Gabor trial condition: two fixed reference Gabors and one
/// central Gabor displaced by `shift_deg` along `direction`. The references
/// sit symmetrically at `gap_deg` on the perpendicular axis. `support_radius_deg`
/// is the angular half-width of every square sampling window. The carrier
/// frequency, envelope sigmas, contrast and phase are shared by all three.
pub struct Condition {
  direction : Direction
  shift_deg : Double
  gap_deg : Double
  support_radius_deg : Double
  frequency_cpd : Double
  sigma_u_deg : Double
  sigma_v_deg : Double
  contrast : Double
  phase_deg : Double
}

///|
/// Validate and construct a moving-Gabor condition. Shift, gap and support
/// radius must be finite and within `(0, 90)` degrees (the angular layout is
/// only defined below the poles). Frequency and both sigmas must be finite
/// and positive, contrast finite within `[0, 1]`, and phase finite.
pub fn Condition::new(
  direction~ : Direction,
  shift_deg~ : Double,
  gap_deg~ : Double,
  support_radius_deg~ : Double,
  frequency_cpd~ : Double,
  sigma_u_deg~ : Double,
  sigma_v_deg~ : Double,
  contrast~ : Double,
  phase_deg~ : Double,
) -> Condition raise MovingGaborError {
  guard shift_deg.is_finite() && shift_deg > 0 && shift_deg < 90 else {
    raise InvalidShift
  }
  guard gap_deg.is_finite() && gap_deg > 0 && gap_deg < 90 else {
    raise InvalidGap
  }
  guard support_radius_deg.is_finite() &&
    support_radius_deg > 0 &&
    support_radius_deg < 90 else {
    raise InvalidSupportRadius
  }
  guard frequency_cpd.is_finite() && frequency_cpd > 0 else {
    raise InvalidFrequency
  }
  guard sigma_u_deg.is_finite() && sigma_u_deg > 0 else { raise InvalidSigmaU }
  guard sigma_v_deg.is_finite() && sigma_v_deg > 0 else { raise InvalidSigmaV }
  guard contrast.is_finite() && contrast >= 0 && contrast <= 1 else {
    raise InvalidContrast
  }
  guard phase_deg.is_finite() else { raise InvalidPhase }
  {
    direction,
    shift_deg,
    gap_deg,
    support_radius_deg,
    frequency_cpd,
    sigma_u_deg,
    sigma_v_deg,
    contrast,
    phase_deg,
  }
}

///|
/// The shared Gabor carrier with its direction set from the displacement
/// axis.
pub fn Condition::target(self : Condition) -> @frame.Target {
  {
    frequency_cpd: self.frequency_cpd,
    sigma_u_deg: self.sigma_u_deg,
    sigma_v_deg: self.sigma_v_deg,
    direction_deg: self.direction.carrier_direction_deg(),
    phase_deg: self.phase_deg,
    contrast: self.contrast,
  }
}

///|
/// Placement of the two references, the shifted Gabor, and their enclosing
/// window. `reference_a` precedes `reference_b` and `shifted` in the
/// composite order.
pub struct Layout {
  reference_a : @frame.PlacedTarget
  reference_b : @frame.PlacedTarget
  shifted : @frame.PlacedTarget
  window : @frame.Window
}

///|
/// Compute the three placements and the union window for a condition in
/// global canvas buffer pixels. Each square support is rounded outward from
/// the angular center ± support radius. Rejects non-positive canvas sizes,
/// geometry failures and supports crossing any canvas edge.
pub fn layout(
  display~ : @geometry.Display,
  canvas_width_px~ : Int32,
  canvas_height_px~ : Int32,
  condition~ : Condition,
) -> Layout raise MovingGaborError {
  guard canvas_width_px > 0 && canvas_height_px > 0 else {
    raise Geometry(@geometry.InvalidInput("canvas"))
  }
  let target = condition.target()
  let gap = condition.gap_deg
  let shift = condition.shift_deg
  let radius = condition.support_radius_deg
  let (a_x, a_y, b_x, b_y, t_x, t_y) = match condition.direction {
    Left => (0.0, gap, 0.0, -gap, -shift, 0.0)
    Right => (0.0, gap, 0.0, -gap, shift, 0.0)
    Up => (-gap, 0.0, gap, 0.0, 0.0, shift)
    Down => (-gap, 0.0, gap, 0.0, 0.0, -shift)
  }
  let reference_a = placed_target(
    display, canvas_width_px, canvas_height_px, a_x, a_y, radius, target,
  )
  let reference_b = placed_target(
    display, canvas_width_px, canvas_height_px, b_x, b_y, radius, target,
  )
  let shifted = placed_target(
    display, canvas_width_px, canvas_height_px, t_x, t_y, radius, target,
  )
  let window = union(
    union(reference_a.window, reference_b.window),
    shifted.window,
  )
  { reference_a, reference_b, shifted, window, }
}

///|
fn offset_px(
  display : @geometry.Display,
  position_deg : Double,
) -> Double raise MovingGaborError {
  display.offset_px(position_deg~) catch {
    err => raise Geometry(err)
  }
}

///|
fn placed_target(
  display : @geometry.Display,
  canvas_width_px : Int32,
  canvas_height_px : Int32,
  x_deg : Double,
  y_deg : Double,
  radius_deg : Double,
  target : @frame.Target,
) -> @frame.PlacedTarget raise MovingGaborError {
  let half_width = canvas_width_px.to_double() / 2
  let half_height = canvas_height_px.to_double() / 2
  let left = (half_width + offset_px(display, x_deg - radius_deg)).floor()
  let right = (half_width + offset_px(display, x_deg + radius_deg)).ceil()
  let top = (half_height - offset_px(display, y_deg + radius_deg)).floor()
  let bottom = (half_height - offset_px(display, y_deg - radius_deg)).ceil()
  guard left >= 0 &&
    top >= 0 &&
    right <= canvas_width_px.to_double() &&
    bottom <= canvas_height_px.to_double() else {
    raise Clipped
  }
  {
    x_deg,
    y_deg,
    window: {
      left_px: left.to_int(),
      top_px: top.to_int(),
      width_px: right.to_int() - left.to_int(),
      height_px: bottom.to_int() - top.to_int(),
    },
    target,
  }
}

///|
fn union(a : @frame.Window, b : @frame.Window) -> @frame.Window {
  let left = if a.left_px < b.left_px { a.left_px } else { b.left_px }
  let top = if a.top_px < b.top_px { a.top_px } else { b.top_px }
  let ar = a.left_px + a.width_px
  let br = b.left_px + b.width_px
  let right = if ar > br { ar } else { br }
  let ab = a.top_px + a.height_px
  let bb = b.top_px + b.height_px
  let bottom = if ab > bb { ab } else { bb }
  {
    left_px: left,
    top_px: top,
    width_px: right - left,
    height_px: bottom - top,
  }
}

///|
/// Render the union window containing both references and the shifted Gabor
/// in one shared linear background. Uses the global canvas geometry and
/// quantization phase of `frame.generate_local_layout`. Returns no partial
/// frame on any failure.
pub fn generate_local_frame(
  display~ : @geometry.Display,
  canvas_width_px~ : Int32,
  canvas_height_px~ : Int32,
  condition~ : Condition,
  background~ : @photometry.LinearLight,
  mode~ : @frame.Mode,
) -> @frame.LocalFrame raise MovingGaborError {
  let layout = layout(display~, canvas_width_px~, canvas_height_px~, condition~)
  let targets : ReadOnlyArray[@frame.PlacedTarget] = [
    layout.reference_a,
    layout.reference_b,
    layout.shifted,
  ]
  @frame.generate_local_layout(
    display~,
    canvas_width_px~,
    canvas_height_px~,
    window=layout.window,
    targets~,
    background~,
    mode~,
  ) catch {
    err => raise Layout(err)
  }
}
