///|
/// Decompose a nonnegative normal binary64 into an integer significand
/// and biased exponent. Zero can share any exponent with a zero significand.
fn parts(value : Double) -> (BigInt, Int32) {
  if value == 0 {
    return (0N, 2047)
  }
  let bits = value.reinterpret_as_int64()
  let significand = (bits & 0xfffffffffffffL) | 0x10000000000000L
  (BigInt::from_int64(significand), (bits >> 52).to_int())
}

///|
/// Compare 360 f S with pi (S² + x²) in common binary units. The integer
/// below is floor(pi * 2^160), independently checked in validation/geometry.py.
/// A strict pass against this lower bound implies a strict analytic pass.
fn below_nyquist(scale : Double, x : Double, frequency : Double) -> Bool {
  let (ms, es) = parts(scale)
  let (mx, ex) = parts(x.abs())
  let (mf, ef) = parts(frequency)
  let base = es.min(ex).min(ef)
  let s = ms << (es - base)
  let p = mx << (ex - base)
  let f = mf << (ef - base)
  let pi_floor = 4591442807048218921384805199743311128454155024418N
  (f * s * 360) << 160 < pi_floor * (s * s + p * p)
}

///|
/// Local Nyquist rejection threshold (cpd) on a closed, ordered buffer-px interval.
/// Both ends must be valid signed positions on one axis. Uses the angular
/// derivative at the point nearest zero. Rejects non-normal limits. Adjusts
/// downward only if the preceding normal frequency cannot be certified safe.
pub fn Display::nyquist_cpd(
  self : Display,
  min_px~ : Double,
  max_px~ : Double,
) -> Double raise GeometryError {
  ignore(self.position_deg(offset_px=min_px))
  ignore(self.position_deg(offset_px=max_px))
  guard min_px <= max_px else { raise InvalidInput("interval") }
  let nearest = if min_px > 0 {
    min_px
  } else if max_px < 0 {
    max_px
  } else {
    0.0
  }
  let ratio = nearest / self.scale_px
  let mut threshold = normal(
    normal(self.scale_px * (@math.PI / 180)) * (1.0 + ratio * ratio) / 2,
  )
  // check_sampling accepts only normal f < threshold. It suffices to
  // certify the greatest such f, retaining the original threshold if safe.
  while threshold > 2.2250738585072014e-308 {
    let previous = (threshold.reinterpret_as_int64() - 1).reinterpret_as_double()
    if below_nyquist(self.scale_px, nearest, previous) {
      break
    }
    threshold = previous
  }
  threshold
}

///|
/// Buffer pixels per cycle from twice the returned threshold divided by cpd.
/// Requires positive finite cpd. At or above Nyquist raises Undersampled with
/// the available pixels per cycle. Unrepresentable takes priority on range loss.
pub fn Display::check_sampling(
  self : Display,
  min_px~ : Double,
  max_px~ : Double,
  frequency_cpd~ : Double,
) -> Double raise GeometryError {
  positive(frequency_cpd, "frequency_cpd")
  let limit = self.nyquist_cpd(min_px~, max_px~)
  let pixels_per_cycle = normal(limit * 2 / frequency_cpd)
  guard frequency_cpd < limit else { raise Undersampled(pixels_per_cycle~) }
  pixels_per_cycle
}

///|
fn fits(center : Double, size : Double, extent : Int32) -> Bool {
  // Subtract the larger term first: even a tiny positive overhang must
  // fail when the other term already reaches the edge.
  let half = extent.to_double() / 2
  let radius = size / 2
  let offset = center.abs()
  offset.min(radius) <= half - offset.max(radius)
}

///|
/// Check an axis-aligned positive rectangle against positive integer image
/// dimensions, all in buffer px. The origin is image centre, right/up positive.
/// Touching an edge is valid. Crossing any edge raises OutsideImage.
pub fn check_bounds(
  image_width_px~ : Int32,
  image_height_px~ : Int32,
  center_x_px~ : Double,
  center_y_px~ : Double,
  width_px~ : Double,
  height_px~ : Double,
) -> Unit raise GeometryError {
  guard image_width_px > 0 else { raise InvalidInput("image_width_px") }
  guard image_height_px > 0 else { raise InvalidInput("image_height_px") }
  finite(center_x_px, "center_x_px")
  finite(center_y_px, "center_y_px")
  positive(width_px, "width_px")
  positive(height_px, "height_px")
  guard fits(center_x_px, width_px, image_width_px) &&
    fits(center_y_px, height_px, image_height_px) else {
    raise OutsideImage
  }
}
