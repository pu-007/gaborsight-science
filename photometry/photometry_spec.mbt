///|
/// One normalized sRGB channel, finite and in [0, 1].
pub struct Srgb {
  value : Double
}

///|
/// Relative linear light, finite and in [0, 1].
pub struct LinearLight {
  value : Double
}

///|
/// Invalid inputs, an undefined contrast, or an unrepresentable output.
pub(all) suberror PhotometryError {
  InvalidSrgb
  InvalidLight
  InvalidContrast
  InvalidSample
  ReversedExtrema
  ZeroDenominator
  OutOfRange
  Underflow
}

///|
declare pub fn Srgb::new(value : Double) -> Srgb raise PhotometryError

///|
declare pub fn LinearLight::new(
  value : Double,
) -> LinearLight raise PhotometryError

///|
declare pub fn Srgb::decode(self : Srgb) -> LinearLight raise PhotometryError

///|
declare pub fn LinearLight::encode(
  self : LinearLight,
) -> Srgb raise PhotometryError

///|
declare pub fn LinearLight::modulate(
  self : LinearLight,
  contrast~ : Double,
  sample~ : Double,
) -> LinearLight raise PhotometryError

///|
declare pub fn michelson(
  minimum~ : LinearLight,
  maximum~ : LinearLight,
) -> Double raise PhotometryError
