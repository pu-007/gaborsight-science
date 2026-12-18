///|
test "three wavelengths and three sigmas are different at 6 cpd" {
  assert_eq(@science.Sigmas(0.0).degrees(frequency_cpd=6.0, sigma_deg=0.7), 0.0)
  let a = @science.Wavelengths(3.0).degrees(frequency_cpd=6.0, sigma_deg=0.7)
  let b = @science.Sigmas(3.0).degrees(frequency_cpd=6.0, sigma_deg=0.7)
  assert_eq(a, 0.5)
  assert_true((b - 2.1).abs() < 1.0e-12)
  assert_eq(
    @science.Degrees(0.25).degrees(frequency_cpd=6.0, sigma_deg=0.7),
    0.25,
  )
}

///|
test "reject an invalid carrier or separation" {
  for
    (gap, freq, sigma) in [
      (@science.Wavelengths(2.0), 0.0, 0.5),
      (@science.Sigmas(-1.0), 2.0, 0.5),
      (@science.Degrees(0.0), 2.0, 0.0),
    ] {
    let rejected = try {
      ignore(gap.degrees(frequency_cpd=freq, sigma_deg=sigma))
      false
    } catch {
      _ => true
    }
    assert_true(rejected)
  }
}

///|
test "reject non-finite values and unrepresentable separations" {
  for
    (gap, freq, sigma) in [
      (@science.Degrees(@double.not_a_number), 6.0, 0.7),
      (@science.Wavelengths(1.0), @double.infinity, 0.7),
      (@science.Degrees(1.0), 6.0, @double.not_a_number),
      (@science.Sigmas(@double.max_value), 6.0, 2.0),
      (@science.Sigmas(-1.0e-300), 6.0, 1.0e-300),
      (@science.Wavelengths(1.0e-300), 1.0e300, 1.0),
    ] {
    try gap.degrees(frequency_cpd=freq, sigma_deg=sigma) catch {
      _ => ()
    } noraise {
      _ => fail("invalid spacing was accepted")
    }
  }
}
