///|
/// Apply one signed sample g in [-1, 1] with nominal contrast C in [0, 1]
/// to a linear background L0. Reject non-finite parameters, L0(1+Cg) > 1
/// and positive levels that round to zero. Underflow classification uses
/// the exact binary64 inputs and one final round to nearest, ties to even.
/// Other positive values can include intermediate rounding error.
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
  if b == 0 || (contrast == 1 && sample == -1) {
    return LinearLight::new(0.0)
  }
  if b > 0.5 && contrast > 0 && sample > 0 && exceeds_white(b, contrast, sample) {
    raise OutOfRange
  }
  // The smallest positive factor is 2^-53. Only backgrounds up to the
  // smallest normal (2^-1022) can reach half a subnormal step.
  let min_normal = (1L << 52).reinterpret_as_double()
  if b <= min_normal &&
    contrast >= 0.5 &&
    sample <= -0.5 &&
    rounds_to_black(b, contrast, -sample) {
    raise Underflow
  }
  // Avoid cancellation near a dark trough.
  let factor = if sample < -0.5 && contrast > 0.5 {
    1.0 - contrast + contrast * (1.0 + sample)
  } else {
    1.0 + contrast * sample
  }
  let light = b * factor
  // A factor rounded to a tie can erase a result just above the midpoint.
  LinearLight::new(if light == 0 { 1L.reinterpret_as_double() } else { light })
}

///|
// For b = n * 2^-1074 up to and including the first normal, the bit
// pattern is n. With c and |g| in [1/2, 1], write c*|g| = m / 2^k.
// Compare n*(1-c*|g|) <= 1/2 exactly. True zero was handled separately.
fn rounds_to_black(b : Double, c : Double, magnitude : Double) -> Bool {
  let n = BigInt::from_int64(b.reinterpret_as_int64())
  let (cm, ce) = decompose(c)
  let (gm, ge) = decompose(magnitude)
  let k = -ce - ge
  n * ((1N << k) - cm * gm) <= 1N << (k - 1)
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
// x = significand * 2^exponent for positive normal doubles. At the white
// boundary all operands are normal since room >= 2^-53 and b, C, g <= 1.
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

///|
/// Contrast sensitivity `S = 1 / C` for a Michelson contrast threshold `C`
/// in the closed interval `(0, 1]`. The result is dimensionless reciprocal
/// contrast. Reject non-finite, zero, negative and greater-than-one
/// thresholds with `InvalidContrast`; reject a reciprocal that overflows to
/// infinity with `OutOfRange`. This converts a detection threshold only; a
/// relative increment from a discrimination task must be combined with its
/// reference contrast before it can be reported as sensitivity.
///
/// ```mbt check
/// test {
///   assert_eq(@photometry.contrast_sensitivity(threshold=0.5), 2.0)
/// }
/// ```
pub fn contrast_sensitivity(
  threshold~ : Double,
) -> Double raise PhotometryError {
  guard threshold.is_finite() && threshold > 0 && threshold <= 1 else {
    raise InvalidContrast
  }
  let sensitivity = 1.0 / threshold
  guard sensitivity.is_finite() else { raise OutOfRange }
  sensitivity
}
