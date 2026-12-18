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
  let result = match self {
    Degrees(x) => x
    Wavelengths(n) => n / frequency_cpd
    Sigmas(n) => n * sigma_deg
  }
  guard result.is_finite() && result >= 0 else {
    fail("invalid separation in degrees")
  }
  result
}
