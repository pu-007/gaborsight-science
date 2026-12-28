///|
/// Immutable parameters for one angular Gabor. Construct with `Gabor::new`.
struct Gabor {
  frequency_cpd : Double
  sigma_u_deg : Double
  sigma_v_deg : Double
  cos_theta : Double
  sin_theta : Double
  phase_deg : Double
  background : @photometry.LinearLight
  contrast : Double
}

///|
/// Positive finite frequency (cycles/degree) and standard deviations (degrees)
/// along the frequency vector u and stripes v. Direction is counterclockwise
/// from +x. Direction and additive cosine phase are finite degrees modulo 360.
/// Reject invalid geometry and contrast outside [0, 1] (Photometry).
pub fn Gabor::new(
  frequency_cpd~ : Double,
  sigma_u_deg~ : Double,
  sigma_v_deg~ : Double,
  direction_deg~ : Double,
  phase_deg~ : Double,
  background~ : @photometry.LinearLight,
  contrast~ : Double,
) -> Gabor raise GaborError {
  guard frequency_cpd.is_finite() && frequency_cpd > 0 else {
    raise InvalidFrequency
  }
  guard sigma_u_deg.is_finite() && sigma_u_deg > 0 else { raise InvalidSigmaU }
  guard sigma_v_deg.is_finite() && sigma_v_deg > 0 else { raise InvalidSigmaV }
  guard direction_deg.is_finite() else { raise InvalidDirection }
  guard phase_deg.is_finite() else { raise InvalidPhase }
  // Validate contrast without assuming the peak occurs at any sampled point.
  ignore(
    background.modulate(contrast~, sample=0) catch {
      err => raise Photometry(err)
    },
  )
  let (cos_theta, sin_theta) = unit_vector(direction_deg.mod(360), 0)
  {
    frequency_cpd,
    sigma_u_deg,
    sigma_v_deg,
    cos_theta,
    sin_theta,
    phase_deg: phase_deg.mod(360),
    background,
    contrast,
  }
}

///|
// Reduce to within 45° of a quadrant before converting to radians. A residual
// cos(π/2) > 0 would incorrectly exceed white at an exact carrier zero.
fn unit_vector(
  degrees : Double,
  cycles : Double,
) -> (Double, Double) raise GaborError {
  // Split the two terms separately so adding a tiny cycle offset to a
  // 90° phase (or vice versa) does not round a positive carrier to zero.
  let phase_quarters = (degrees / 90).round()
  let wave_quarters = (cycles * 4).round()
  let angle = degrees - phase_quarters * 90 + (cycles * 4 - wave_quarters) * 90
  let carry = (angle / 90).round()
  let quarter = phase_quarters + wave_quarters.mod(4) + carry
  let residual = angle - carry * 90
  let radians = product(residual, @math.PI / 180)
  let s = @math.sin(radians)
  let c = if residual.abs() == 45 { s.abs() } else { @math.cos(radians) }
  match quarter.to_int() & 3 {
    0 => (c, s)
    1 => (-s, c)
    2 => (-c, -s)
    _ => (s, -c)
  }
}

///|
fn product(a : Double, b : Double) -> Double raise GaborError {
  let result = a * b
  guard result.is_finite() && (result != 0 || a == 0 || b == 0) else {
    raise Unrepresentable
  }
  result
}

///|
/// Sample linear light in [0, 1] at finite offsets (degrees) from the patch
/// center, +x right and +y up. Zero contrast returns the background directly.
/// Reject unrepresentable products, envelope underflow and |fu| >= 2^51
/// cycles. Retain photometry errors for out-of-range or underflowing light.
pub fn Gabor::sample(
  self : Gabor,
  x_deg~ : Double,
  y_deg~ : Double,
) -> @photometry.LinearLight raise GaborError {
  if self.contrast == 0 {
    guard x_deg.is_finite() && y_deg.is_finite() else { raise InvalidPosition }
    return self.background
  }
  let sample = self.carrier_sample(x_deg~, y_deg~)
  self.background.modulate(contrast=self.contrast, sample~) catch {
    err => raise Photometry(err)
  }
}

///|
/// Evaluate g at finite angular offsets (degrees), +x right and +y up.
/// Reject invalid positions, unrepresentable products, envelope underflow
/// and |fu| >= 2^51 cycles. Returns the signed carrier even at zero contrast.
pub fn Gabor::carrier_sample(
  self : Gabor,
  x_deg~ : Double,
  y_deg~ : Double,
) -> Double raise GaborError {
  guard x_deg.is_finite() && y_deg.is_finite() else { raise InvalidPosition }
  let u = product(x_deg, self.cos_theta) + product(y_deg, self.sin_theta)
  let v = product(y_deg, self.cos_theta) - product(x_deg, self.sin_theta)
  let cycles = product(self.frequency_cpd, u)
  // A binary64 spacing of half a cycle cannot distinguish quadrature.
  guard cycles.abs() < 2251799813685248.0 else { raise Unrepresentable }
  let a = u / self.sigma_u_deg
  let b = v / self.sigma_v_deg
  let radius_squared = a * a + b * b
  guard radius_squared.is_finite() else { raise Unrepresentable }
  let envelope = @math.exp(-0.5 * radius_squared)
  guard envelope > 0 else { raise Unrepresentable }
  let (carrier, _) = unit_vector(self.phase_deg, cycles)
  product(envelope, carrier)
}
