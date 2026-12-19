///|
fn display() -> @geometry.Display raise @geometry.GeometryError {
  @geometry.Display::new(reference_mm=85.60, reference_px=856, distance_mm=500)
}

///|
test "whole width and signed offset have different angles" {
  let d = display()
  assert_eq(d.px_per_mm(), 10.0)
  assert_true((d.width_deg(width_px=10000) - 90).abs() <= 1.0e-10)
  assert_true((d.position_deg(offset_px=5000) - 45).abs() <= 1.0e-10)
  assert_true((d.width_deg(width_px=5000) - 53.130102354156).abs() <= 1.0e-10)
}

///|
fn relative(actual : Double, expected : Double) -> Unit raise {
  assert_true(((actual - expected) / expected).abs() <= 1.0e-12)
}

///|
test "both inverses and signed off-axis separations" {
  let d = display()
  assert_true((d.width_deg(width_px=3840) - 42.013578861544).abs() <= 1.0e-10)
  for x in [0.125, 1.0, 428.0, 1500.0, 5000.0, 10000.0, 100000.0] {
    let angle = d.position_deg(offset_px=x)
    assert_eq(d.position_deg(offset_px=-x), -angle)
    relative(d.offset_px(position_deg=angle), x)
    relative(d.offset_px(position_deg=-angle), -x)
    relative(d.width_px(width_deg=d.width_deg(width_px=x)), x)
  }
  for
    (a, b, expected) in [
      (-5000.0, 5000.0, 90.0),
      (5000.0, 10000.0, 18.434948822922),
      (-10000.0, -5000.0, 18.434948822922),
      (0.0, 5000.0, 45.0),
    ] {
    let gap = d.separation_deg(a_px=a, b_px=b)
    assert_true((gap - expected).abs() <= 1.0e-10)
    assert_eq(d.separation_deg(a_px=b, b_px=a), gap)
  }
  // Adjacent binary64 inputs differ by 2^-40 px at 5000 px.
  relative(
    d.separation_deg(a_px=5000, b_px=5000.000000000001),
    5.211020790109826e-15,
  )
}

///|
test "both signs of zero map to positive zero" {
  let d = display()
  for zero in [-0.0, 0.0] {
    for
      value in [
        d.position_deg(offset_px=zero),
        d.offset_px(position_deg=zero),
        d.width_deg(width_px=zero),
        d.width_px(width_deg=zero),
        d.separation_deg(a_px=zero, b_px=0),
      ] {
      assert_eq(value.reinterpret_as_int64(), 0L)
    }
  }
}

///|
test "complementary angles at the last representable width below 180 degrees" {
  let d = display()
  for
    (angle, width) in [
      (179.99999904632568, 1.201579585974196e12),
      (179.99999999999997, 4.031832051015932e19),
    ] {
    relative(d.width_px(width_deg=angle), width)
    relative(d.offset_px(position_deg=-angle / 2), -width / 2)
    assert_eq(d.width_deg(width_px=width), angle)
    assert_eq(d.position_deg(offset_px=width / 2), angle / 2)
  }
}

///|
test "distance is not a host policy and doubling a large scale is unnecessary" {
  for distance in [1.0, 5000.0, 1.0e308] {
    let d = @geometry.Display::new(
      reference_mm=1,
      reference_px=1,
      distance_mm=distance,
    )
    assert_true(
      (d.width_deg(width_px=distance) - 53.130102354156).abs() <= 1.0e-10,
    )
    relative(d.width_px(width_deg=53.130102354156), distance)
  }
}

///|
fn unit_density(
  scale : Double,
) -> @geometry.Display raise @geometry.GeometryError {
  @geometry.Display::new(reference_mm=1, reference_px=1, distance_mm=scale)
}

///|
test "I-07 exact 90 degree width overflows at 2^1023 px" {
  let boundary = 0x7fe0000000000000L
  for bits in [boundary, boundary + 1] {
    let d = unit_density(bits.reinterpret_as_double())
    try d.width_px(width_deg=90) catch {
      @geometry.Unrepresentable => ()
      err => raise err
    } noraise {
      width => fail("expected Unrepresentable, got \{width} px")
    }
  }
}

///|
test "I-07 exact 45 degree rays and last finite 90 degree width" {
  let boundary = 0x7fe0000000000000L
  let prior = unit_density((boundary - 1).reinterpret_as_double())
  assert_eq(prior.width_px(width_deg=90), @double.max_value)
  assert_eq(prior.width_deg(width_px=@double.max_value), 90.0)
  for
    scale in [
      2.2250738585072014e-308,
      5000.0,
      (boundary - 1).reinterpret_as_double(),
      boundary.reinterpret_as_double(),
      (boundary + 1).reinterpret_as_double(),
      @double.max_value,
    ] {
    let d = unit_density(scale)
    for sign in [-1.0, 1.0] {
      assert_eq(d.offset_px(position_deg=sign * 45), sign * scale)
      assert_eq(d.position_deg(offset_px=sign * scale), sign * 45)
    }
  }
  let d = unit_density(boundary.reinterpret_as_double())
  let angle = 90.0.reinterpret_as_int64()
  assert_true(
    d.width_px(width_deg=(angle - 1).reinterpret_as_double()) <
    @double.max_value,
  )
  range_error(() => d.width_px(width_deg=(angle + 1).reinterpret_as_double()))
}
