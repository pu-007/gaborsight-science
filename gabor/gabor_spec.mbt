///|
/// Invalid geometry, unrepresentable intermediate or propagated light error.
pub(all) suberror GaborError {
  InvalidFrequency
  InvalidSigmaU
  InvalidSigmaV
  InvalidDirection
  InvalidPhase
  InvalidPosition
  Unrepresentable
  Photometry(@photometry.PhotometryError)
}

///|
/// Immutable angular Gabor with a checked linear background and contrast.
declare pub type Gabor

///|
/// Positive finite cycles/degree and Gaussian standard deviations in degrees.
/// Direction is the frequency vector counterclockwise from +x. Direction and
/// additive cosine phase are finite degrees. Contrast is in [0, 1].
declare pub fn Gabor::new(
  frequency_cpd~ : Double,
  sigma_u_deg~ : Double,
  sigma_v_deg~ : Double,
  direction_deg~ : Double,
  phase_deg~ : Double,
  background~ : @photometry.LinearLight,
  contrast~ : Double,
) -> Gabor raise GaborError

///|
/// Relative linear light at a finite offset in degrees, +x right, +y up.
/// Reject unrepresentable samples and out-of-range light without clipping.
declare pub fn Gabor::sample(
  self : Gabor,
  x_deg~ : Double,
  y_deg~ : Double,
) -> @photometry.LinearLight raise GaborError

///|
/// Signed Gaussian-windowed carrier in [-1, 1], evaluated independently of
/// contrast and background. Coordinates and representability follow sample.
declare pub fn Gabor::carrier_sample(
  self : Gabor,
  x_deg~ : Double,
  y_deg~ : Double,
) -> Double raise GaborError
