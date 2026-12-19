///|
/// Immutable, measured scale for a flat display with square buffer pixels.
pub struct Display {
  priv density : Double
  priv scale_px : Double
}

///|
/// Nonzero quantities must retain normal binary64 precision.
fn normal(value : Double) -> Double raise GeometryError {
  guard value.is_finite() && value.abs() >= 2.2250738585072014e-308 else {
    raise Unrepresentable
  }
  value
}

///|
fn finite(value : Double, field : String) -> Unit raise GeometryError {
  guard value.is_finite() else { raise InvalidInput(field) }
  if value != 0 {
    ignore(normal(value))
  }
}

///|
fn positive(value : Double, field : String) -> Unit raise GeometryError {
  finite(value, field)
  guard value > 0 else { raise InvalidInput(field) }
}

///|
/// Measure a known length (mm) in buffer pixels at the given distance (mm).
/// All three inputs must be positive and finite. Raises Unrepresentable for
/// non-normal inputs, density or scale. Host scaling is already accounted for.
///
/// ```mbt check
/// test {
///   let d = @geometry.Display::new(
///     reference_mm=85.60,
///     reference_px=856,
///     distance_mm=500,
///   )
///   assert_eq(d.px_per_mm(), 10.0)
///   assert_true((d.position_deg(offset_px=5000) - 45).abs() <= 1.0e-10)
/// }
/// ```
pub fn Display::new(
  reference_mm~ : Double,
  reference_px~ : Double,
  distance_mm~ : Double,
) -> Display raise GeometryError {
  positive(reference_mm, "reference_mm")
  positive(reference_px, "reference_px")
  positive(distance_mm, "distance_mm")
  let density = normal(reference_px / reference_mm)
  { density, scale_px: normal(density * distance_mm), }
}

///|
/// Positive buffer pixels per millimetre on either axis.
pub fn Display::px_per_mm(self : Display) -> Double {
  self.density
}

///|
/// Positive ray angle in degrees. Use the complement above 45 degrees so
/// rounding a radian argument near pi/2 cannot hide the distance to the pole.
fn ray_deg(ratio : Double) -> Double raise GeometryError {
  let angle = if normal(ratio) <= 1 {
    @math.atan(ratio) * (180.0 / @math.PI)
  } else {
    90.0 - @math.atan(1.0 / ratio) * (180.0 / @math.PI)
  }
  guard angle < 90 else { raise Unrepresentable }
  angle
}

///|
fn inverse_px(
  scale : Double,
  deg : Double,
  full_width~ : Bool,
) -> Double raise GeometryError {
  let factor = if full_width { 2.0 } else { 1.0 }
  // tan(45°) is exactly one. Rounding pi/4 before tan can hide a
  // subsequent overflow, e.g. twice a scale of 2^1023 for a 90° width.
  if deg == 45 {
    return normal(scale * factor)
  }
  let reciprocal = deg > 45
  let reduced = if reciprocal { 90.0 - deg } else { deg }
  let radians = reduced * (@math.PI / 180)
  let tangent = @math.tan(radians)
  let ratio = if reciprocal { 1.0 / tangent } else { tangent }
  let estimate = scale * (ratio * factor)
  // Re-evaluate the entire first and last normal binades and any apparent
  // range failure. These cutoffs select precision, never acceptance.
  if radians < 0x1.0p-1021 || estimate < 0x1.0p-1021 || estimate >= 0x1.0p1023 {
    return precise_inverse(scale, reduced, reciprocal~, full_width~)
  }
  normal(estimate)
}

///|
/// Centred full width in buffer px (finite, >= 0) to [0, 180) degrees.
/// Rejects underflow of the half-width ratio and saturation at 180 degrees.
pub fn Display::width_deg(
  self : Display,
  width_px~ : Double,
) -> Double raise GeometryError {
  finite(width_px, "width_px")
  guard width_px >= 0 else { raise InvalidInput("width_px") }
  if width_px == 0 {
    return 0.0
  }
  // Scale one operand exactly so P/(2S) is rounded only once. Halving
  // the quotient instead can promote a subnormal ratio to normal.
  let ratio = if self.scale_px < 0x1.0p1023 {
    width_px / (2.0 * self.scale_px)
  } else {
    // Doubling S would overflow. If P/2 is below the normal range,
    // its ratio to this large S is necessarily below it as well.
    guard width_px >= 0x1.0p-1021 else { raise Unrepresentable }
    width_px / 2 / self.scale_px
  }
  ray_deg(ratio) * 2
}

///|
/// Full width in [0, 180) degrees to buffer px. Rejects non-normal
/// half angles, radian arguments or nonzero results outside normal range.
pub fn Display::width_px(
  self : Display,
  width_deg~ : Double,
) -> Double raise GeometryError {
  finite(width_deg, "width_deg")
  guard width_deg >= 0 && width_deg < 180 else {
    raise InvalidInput("width_deg")
  }
  if width_deg == 0 {
    return 0.0
  }
  inverse_px(self.scale_px, width_deg / 2, full_width=true)
}

///|
/// Signed buffer px from centre (right/up positive) to (-90, 90) degrees.
/// Rejects non-finite offsets, ratio underflow and saturated angles.
pub fn Display::position_deg(
  self : Display,
  offset_px~ : Double,
) -> Double raise GeometryError {
  finite(offset_px, "offset_px")
  if offset_px == 0 {
    return 0.0
  }
  let angle = ray_deg(offset_px.abs() / self.scale_px)
  if offset_px < 0 {
    -angle
  } else {
    angle
  }
}

///|
/// Signed angle in (-90, 90) degrees to buffer px, right/up positive.
/// Rejects non-normal nonzero radian arguments and unrepresentable results.
pub fn Display::offset_px(
  self : Display,
  position_deg~ : Double,
) -> Double raise GeometryError {
  finite(position_deg, "position_deg")
  guard position_deg.abs() < 90 else { raise InvalidInput("position_deg") }
  if position_deg == 0 {
    return 0.0
  }
  let offset = inverse_px(self.scale_px, position_deg.abs(), full_width=false)
  if position_deg < 0 {
    -offset
  } else {
    offset
  }
}

///|
/// Unsigned angle in [0, 180) degrees between two valid signed positions
/// on one axis (buffer px). Rejects unrepresentable nonzero angular gaps.
pub fn Display::separation_deg(
  self : Display,
  a_px~ : Double,
  b_px~ : Double,
) -> Double raise GeometryError {
  let a = self.position_deg(offset_px=a_px)
  let b = self.position_deg(offset_px=b_px)
  if a_px == b_px {
    return 0.0
  }
  if (a_px < 0) != (b_px < 0) {
    return (a - b).abs()
  }
  // atan subtraction identity avoids cancellation for nearby off-axis rays.
  let gap = (a_px - b_px).abs() / self.scale_px
  ray_deg(gap / (1.0 + a_px / self.scale_px * (b_px / self.scale_px)))
}
