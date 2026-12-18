///|
/// Spacing of stimulus centres, with the unit retained until resolution.
pub(all) enum Spacing {
  Degrees(Double)
  Wavelengths(Double)
  Sigmas(Double)
}

///|
/// Convert a non-negative separation to degrees. The carrier frequency is
/// in cycles per degree. Sigma is the Gaussian SD along the separation axis.
/// Reject non-finite inputs, negative spacing and conversions that overflow
/// or turn a non-zero separation into zero.
///
/// ```mbt check
/// test {
///   assert_eq(
///     @science.Wavelengths(3.0).degrees(frequency_cpd=6.0, sigma_deg=0.7),
///     0.5,
///   )
/// }
/// ```
pub fn Spacing::degrees(
  self : Spacing,
  frequency_cpd~ : Double,
  sigma_deg~ : Double,
) -> Double raise {
  guard frequency_cpd.is_finite() && frequency_cpd > 0 else {
    fail("frequency_cpd must be finite and positive")
  }
  guard sigma_deg.is_finite() && sigma_deg > 0 else {
    fail("sigma_deg must be finite and positive")
  }
  let magnitude = match self {
    Degrees(x) | Wavelengths(x) | Sigmas(x) => x
  }
  guard magnitude.is_finite() && magnitude >= 0 else {
    fail("spacing must be finite and non-negative")
  }
  if magnitude == 0 {
    return 0.0
  }
  let result = match self {
    Degrees(x) => x
    Wavelengths(n) => n / frequency_cpd
    Sigmas(n) => n * sigma_deg
  }
  guard result.is_finite() && result > 0 else {
    fail("invalid separation in degrees")
  }
  result
}
