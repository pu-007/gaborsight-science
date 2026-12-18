///|
/// Check a normalized sRGB code. Reject non-finite values and codes outside [0, 1].
pub fn Srgb::new(value : Double) -> Srgb raise PhotometryError {
  guard value.is_finite() && value >= 0 && value <= 1 else { raise InvalidSrgb }
  { value, }
}

///|
/// Check relative linear light. Reject non-finite values and levels outside [0, 1].
pub fn LinearLight::new(value : Double) -> LinearLight raise PhotometryError {
  guard value.is_finite() && value >= 0 && value <= 1 else {
    raise InvalidLight
  }
  { value, }
}

///|
/// Decode one sRGB channel to relative linear light. A positive code that
/// would become black raises Underflow. No quantization or display correction.
pub fn Srgb::decode(self : Srgb) -> LinearLight raise PhotometryError {
  let s = self.value
  let light = if s <= 0.04045 {
    s / 12.92
  } else {
    @math.pow((s + 0.055) / 1.055, 2.4)
  }
  guard s == 0 || light != 0 else { raise Underflow }
  LinearLight::new(light)
}

///|
/// Encode one relative linear level to normalized sRGB. Preserve white
/// exactly and reject any invalid result instead of clipping it.
pub fn LinearLight::encode(self : LinearLight) -> Srgb raise PhotometryError {
  let light = self.value
  let code = if light <= 0.0031308 {
    12.92 * light
  } else if light == 1 {
    1.0
  } else {
    1.055 * @math.pow(light, 1.0 / 2.4) - 0.055
  }
  Srgb::new(code)
}
