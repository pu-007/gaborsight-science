///|
/// Apply one signed sample g in [-1, 1] with nominal contrast C in [0, 1]
/// to a linear background L0. Reject non-finite parameters, L0(1+Cg) > 1
/// and positive levels that underflow to zero.
pub fn LinearLight::modulate(
  self : LinearLight,
  contrast~ : Double,
  sample~ : Double,
) -> LinearLight raise PhotometryError {
  guard contrast.is_finite() && contrast >= 0 && contrast <= 1 else {
    raise InvalidContrast
  }
  guard sample.is_finite() && sample >= -1 && sample <= 1 else {
    raise InvalidSample
  }
  let b = self.value
  if b > 0.5 && contrast > 0 && sample > 0 && exceeds_white(b, contrast, sample) {
    raise OutOfRange
  }
  // Avoid cancellation near a dark trough.
  let factor = if sample < -0.5 && contrast > 0.5 {
    1.0 - contrast + contrast * (1.0 + sample)
  } else {
    1.0 + contrast * sample
  }
  let light = b * factor
  guard light != 0 || b == 0 || factor == 0 else { raise Underflow }
  LinearLight::new(light)
}

///|
// Compare b*C*g against 1-b before adding the background. For 0.5 < b < 1
// the subtraction is exact. Two rounded products incur at most 3 steps near
// the boundary. Resolve close calls by comparing exact binary significands.
fn exceeds_white(b : Double, c : Double, g : Double) -> Bool {
  if b == 1 {
    return true
  }
  let room = 1.0 - b
  let delta = b * (c * g)
  let steps = delta.reinterpret_as_int64() - room.reinterpret_as_int64()
  if steps < -4L || steps > 4L {
    return steps > 0L
  }
  let (bm, be) = decompose(b)
  let (cm, ce) = decompose(c)
  let (gm, ge) = decompose(g)
  let (rm, re) = decompose(room)
  bm * cm * gm > rm << (re - be - ce - ge)
}

///|
// x = significand * 2^exponent. All four operands in the close case are
// positive normal doubles since room >= 2^-53 and b, C, g <= 1.
fn decompose(x : Double) -> (BigInt, Int32) {
  let bits = x.reinterpret_as_int64()
  let hidden = 1L << 52
  (
    BigInt::from_int64(hidden | (bits & (hidden - 1L))),
    (bits >> 52).to_int() - 1023 - 52,
  )
}

///|
/// Measure dimensionless Michelson contrast in [0, 1] from sampled linear
/// extrema. Reject reversed bounds and the all-black (zero sum) case.
pub fn michelson(
  minimum~ : LinearLight,
  maximum~ : LinearLight,
) -> Double raise PhotometryError {
  let lo = minimum.value
  let hi = maximum.value
  guard hi >= lo else { raise ReversedExtrema }
  guard hi > 0 else { raise ZeroDenominator }
  (hi - lo) / (hi + lo)
}
