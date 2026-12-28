///|
// Exact signed count of 2^-1074 steps in a finite binary64 input.
fn binary_units(value : Double) -> BigInt {
  let bits = value.abs().reinterpret_as_int64()
  let exponent = (bits >> 52).to_int()
  let hidden = 1L << 52
  let fraction = bits & (hidden - 1L)
  let units = if exponent == 0 {
    BigInt::from_int64(fraction)
  } else {
    BigInt::from_int64(fraction | hidden) << (exponent - 1)
  }
  if value < 0 {
    -units
  } else {
    units
  }
}

///|
// The factor is in 2^-2148 steps, so light is in 2^-3222 steps. Check
// gamut before rounding. Round once to nearest binary64, ties to even.
fn exact_light(
  background : @photometry.LinearLight,
  factor : BigInt,
) -> @photometry.LinearLight raise @photometry.PhotometryError {
  let units = binary_units(background.value) * factor
  guard units >= 0N && units <= 1N << 3222 else { raise @photometry.OutOfRange }
  if units == 0N {
    return @photometry.LinearLight::new(0)
  }
  let shift = (2148).max(units.bit_length() - 53)
  let significand = units >> shift
  let remainder = units - (significand << shift)
  let half = 1N << (shift - 1)
  let mut mantissa = significand.to_int64()
  if remainder > half || (remainder == half && (mantissa & 1L) == 1L) {
    mantissa += 1L
  }
  guard mantissa > 0L else { raise @photometry.Underflow }
  // Adding the hidden bit (and any carry) creates the correct exponent,
  // including promotion of a rounded subnormal to the smallest normal.
  let bits = ((shift - 2148).to_int64() << 52) + mantissa
  @photometry.LinearLight::new(bits.reinterpret_as_double())
}
