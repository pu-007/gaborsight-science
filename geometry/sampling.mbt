///|
/// Lowest local Nyquist limit (cpd) on a closed, ordered buffer-px interval.
/// Both ends must be valid signed positions on one axis. Uses the angular
/// derivative at the point nearest zero. Rejects non-normal limits.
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
  normal(normal(self.scale_px * (@math.PI / 180)) * (1.0 + ratio * ratio) / 2)
}

///|
/// Minimum local buffer pixels per cycle on the same interval as nyquist_cpd.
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
