///|
test "full modulation, constant background and sampled contrast" {
  let b = @photometry.LinearLight::new(0.5)
  assert_eq(b.modulate(contrast=1.0, sample=-1.0).value, 0.0)
  assert_eq(b.modulate(contrast=1.0, sample=1.0).value, 1.0)
  assert_eq(b.modulate(contrast=0.0, sample=-1.0).value, 0.5)
  assert_eq(b.modulate(contrast=0.9, sample=0.0).value, 0.5)
  let lo = b.modulate(contrast=1.0, sample=-0.5)
  let hi = b.modulate(contrast=1.0, sample=0.5)
  assert_eq(@photometry.michelson(minimum=lo, maximum=hi), 0.5)
  assert_eq(@photometry.michelson(minimum=lo, maximum=lo), 0.0)
}

///|
test "reject out-of-gamut light even if rounded to white" {
  let b = @photometry.LinearLight::new(0.75)
  // The two binary64 values straddling 1/3 both give 1 after rounding.
  assert_eq(b.modulate(contrast=0.3333333333333333, sample=1.0).value, 1.0)
  for
    (level, c, g) in [
      (0.75, 1.0, 1.0),
      (0.75, 0.33333333333333337, 1.0),
      (1.0, 1.0e-300, 1.0e-300),
    ] {
    let background = @photometry.LinearLight::new(level)
    try background.modulate(contrast=c, sample=g) catch {
      OutOfRange => ()
      _ => fail("wrong range error")
    } noraise {
      _ => fail("accepted out-of-range modulation")
    }
  }
}

///|
test "invalid modulation inputs are rejected even on black" {
  let black = @photometry.LinearLight::new(0.0)
  for
    x in [
      @double.not_a_number, @double.infinity, @double.neg_infinity, -1.0000000000000002,
      1.0000000000000002,
    ] {
    try black.modulate(contrast=0.0, sample=x) catch {
      InvalidSample => ()
      _ => fail("wrong sample error")
    } noraise {
      _ => fail("invalid sample accepted")
    }
    try black.modulate(contrast=x, sample=0.0) catch {
      InvalidContrast => ()
      _ => fail("wrong contrast error")
    } noraise {
      _ => fail("invalid contrast accepted")
    }
  }
  try black.modulate(contrast=-1.0e-300, sample=0.0) catch {
    InvalidContrast => ()
    _ => fail("wrong contrast error")
  } noraise {
    _ => fail("negative contrast accepted")
  }
}

///|
test "distinguish exact black, output underflow and tiny extrema" {
  let tiny = @photometry.LinearLight::new(1L.reinterpret_as_double())
  assert_eq(tiny.modulate(contrast=1.0, sample=-1.0).value, 0.0)
  try tiny.modulate(contrast=0.75, sample=-1.0) catch {
    Underflow => ()
    _ => fail("wrong underflow error")
  } noraise {
    _ => fail("underflow accepted")
  }
  let high = @photometry.LinearLight::new(3L.reinterpret_as_double())
  assert_eq(@photometry.michelson(minimum=tiny, maximum=high), 0.5)
}

///|
test "zero denominator and reversed linear extrema have distinct errors" {
  let black = @photometry.LinearLight::new(0.0)
  let white = @photometry.LinearLight::new(1.0)
  assert_eq(@photometry.michelson(minimum=black, maximum=white), 1.0)
  try @photometry.michelson(minimum=black, maximum=black) catch {
    ZeroDenominator => ()
    _ => fail("wrong denominator error")
  } noraise {
    _ => fail("undefined contrast accepted")
  }
  try @photometry.michelson(minimum=white, maximum=black) catch {
    ReversedExtrema => ()
    _ => fail("wrong ordering error")
  } noraise {
    _ => fail("reversed extrema accepted")
  }
}
