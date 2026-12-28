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

///|
/// Two dimensionless nominal carrier contrasts, ordered from low to high.
pub struct ContrastPair {
  low : Double
  high : Double
}

///|
/// A reference outside (0, 1], an increment outside (0, +∞), a high
/// contrast above 1, or a pair that loses positivity or strict ordering.
pub(all) suberror ContrastPairError {
  InvalidReference
  InvalidRelativeIncrement
  HighContrastOutOfRange
  UnrepresentablePair
}

///|
/// Construct contrasts with the reference at their geometric centre.
/// Given finite dimensionless reference C and relative increment Δ, compute
/// k = 1 + Δ, low = C/k and high = C*k in binary64. The outputs must satisfy
/// 0 < low < C < high <= 1. Reject invalid inputs, overflow, underflow to
/// zero and rounding that erases a contrast difference. No clipping.
declare pub fn ContrastPair::new(
  reference~ : Double,
  relative_increment~ : Double,
) -> ContrastPair raise ContrastPairError
