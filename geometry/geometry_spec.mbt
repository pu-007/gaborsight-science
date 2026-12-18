///|
/// Invalid field, binary64 range failure, image containment failure or
/// Nyquist rejection with the limiting pixels per cycle (including equality).
pub(all) suberror GeometryError {
  InvalidInput(String)
  Unrepresentable
  OutsideImage
  Undersampled(pixels_per_cycle~ : Double)
}

///|
declare pub type Display

///|
declare pub fn Display::new(
  reference_mm~ : Double,
  reference_px~ : Double,
  distance_mm~ : Double,
) -> Display raise GeometryError

///|
declare pub fn Display::px_per_mm(self : Display) -> Double

///|
declare pub fn Display::width_deg(
  self : Display,
  width_px~ : Double,
) -> Double raise GeometryError

///|
declare pub fn Display::width_px(
  self : Display,
  width_deg~ : Double,
) -> Double raise GeometryError

///|
declare pub fn Display::position_deg(
  self : Display,
  offset_px~ : Double,
) -> Double raise GeometryError

///|
declare pub fn Display::offset_px(
  self : Display,
  position_deg~ : Double,
) -> Double raise GeometryError

///|
declare pub fn Display::separation_deg(
  self : Display,
  a_px~ : Double,
  b_px~ : Double,
) -> Double raise GeometryError

///|
declare pub fn Display::nyquist_cpd(
  self : Display,
  min_px~ : Double,
  max_px~ : Double,
) -> Double raise GeometryError

///|
declare pub fn Display::check_sampling(
  self : Display,
  min_px~ : Double,
  max_px~ : Double,
  frequency_cpd~ : Double,
) -> Double raise GeometryError

///|
declare pub fn check_bounds(
  image_width_px~ : Int32,
  image_height_px~ : Int32,
  center_x_px~ : Double,
  center_y_px~ : Double,
  width_px~ : Double,
  height_px~ : Double,
) -> Unit raise GeometryError
