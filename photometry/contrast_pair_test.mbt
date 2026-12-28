///|
test "geometrically centred nominal contrast pairs" {
  // Decimal rational oracles: (2/5) × (8/5) and (2/5) ÷ (8/5),
  // followed by exact binary endpoints and a pair with Δ above the archived
  // clear protocol's upper bound of 1.
  for
    (reference, increment, lo, hi) in [
      (0.4, 0.6, 0.25, 0.64),
      (0.4, 0.25, 0.32, 0.5),
      (0.5, 1.0, 0.25, 1.0),
      (0.25, 3.0, 0.0625, 1.0),
    ] {
    let pair = @photometry.ContrastPair::new(
      reference~,
      relative_increment=increment,
    )
    assert_true((pair.low - lo).abs() <= 2.0e-16)
    assert_true((pair.high - hi).abs() <= 2.0e-16)
    assert_true((pair.low * pair.high - reference * reference).abs() <= 2.0e-16)
  }
  let edge = @photometry.ContrastPair::new(
    reference=0.5,
    relative_increment=1.0,
  )
  assert_eq(edge.low, 0.25)
  assert_eq(edge.high, 1.0)
}

///|
test "reject excessive high contrast without clipping either member" {
  for
    (reference, increment) in [
      (0.75, 0.6),
      (0.95, 0.25),
      (0.5000000000000001, 1.0),
      (1.0, 1.0),
    ] {
    try
      @photometry.ContrastPair::new(reference~, relative_increment=increment)
    catch {
      HighContrastOutOfRange => ()
      _ => fail("wrong range error")
    } noraise {
      _ => fail("accepted a high contrast above one")
    }
  }
  let pair = @photometry.ContrastPair::new(
    reference=0.49999999999999994,
    relative_increment=1.0,
  )
  assert_eq(pair.high, 0.9999999999999999)
}

///|
test "reject non-finite and invalid contrast pair inputs" {
  for
    invalid in [
      @double.not_a_number, @double.infinity, @double.neg_infinity, -0.1, 0.0,
    ] {
    try
      @photometry.ContrastPair::new(reference=invalid, relative_increment=0.6)
    catch {
      InvalidReference => ()
      _ => fail("wrong reference error")
    } noraise {
      _ => fail("accepted an invalid reference")
    }
    try
      @photometry.ContrastPair::new(reference=0.4, relative_increment=invalid)
    catch {
      InvalidRelativeIncrement => ()
      _ => fail("wrong increment error")
    } noraise {
      _ => fail("accepted an invalid increment")
    }
  }
  try
    @photometry.ContrastPair::new(
      reference=1.0000000000000002,
      relative_increment=0.6,
    )
  catch {
    InvalidReference => ()
    _ => fail("wrong reference domain error")
  } noraise {
    _ => fail("accepted a reference above one")
  }
}

///|
test "reject contrast order lost to rounding and low rounded to zero" {
  let min_positive = 1L.reinterpret_as_double()
  for
    (reference, increment) in [
      (0.4, 1.1102230246251565e-16), // k rounds to one at the half-step.
      (min_positive, 0.6), // C/k rounds back to C.
      (min_positive, 1.0), // C/k rounds to zero at the half-step.
    ] {
    try
      @photometry.ContrastPair::new(reference~, relative_increment=increment)
    catch {
      UnrepresentablePair => ()
      _ => fail("wrong representability error")
    } noraise {
      _ => fail("accepted a pair without strict positive ordering")
    }
  }
}
