///|
// Constants from the 80-digit Decimal calculation in validation/photometry.py.
test "half code is not half light" {
  let decoded = @photometry.Srgb::new(0.5).decode().value
  let encoded = @photometry.LinearLight::new(0.5).encode().value
  assert_true((decoded - 0.21404114048223244).abs() <= 1.0e-15)
  assert_true((encoded - 0.7353569830524495).abs() <= 1.0e-15)
}

///|
test "black and white are exact in both directions" {
  for x in [0.0, 1.0] {
    assert_eq(@photometry.Srgb::new(x).decode().value, x)
    assert_eq(@photometry.LinearLight::new(x).encode().value, x)
  }
}

///|
test "threshold and predecessor take the linear branch, successor takes the power" {
  let s = 0.04045.reinterpret_as_int64()
  let l = 0.0031308.reinterpret_as_int64()
  for offset in [-1L, 0L] {
    let code = (s + offset).reinterpret_as_double()
    let light = (l + offset).reinterpret_as_double()
    assert_eq(@photometry.Srgb::new(code).decode().value, code / 12.92)
    assert_eq(@photometry.LinearLight::new(light).encode().value, 12.92 * light)
  }
  let decoded = @photometry.Srgb::new((s + 1L).reinterpret_as_double()).decode()
  let encoded = @photometry.LinearLight::new((l + 1L).reinterpret_as_double()).encode()
  assert_true((decoded.value - 0.003130807283067683).abs() <= 1.0e-15)
  assert_true((encoded.value - 0.04044990748269016).abs() <= 1.0e-15)
}

///|
test "round trips follow the published constants at the join" {
  let code = @photometry.Srgb::new(0.04045).decode().encode()
  assert_true((code.value - 0.04044997040812201).abs() <= 1.0e-15)
  for x in [0.0031308, 0.25, 0.5, 0.75] {
    let light = @photometry.LinearLight::new(x).encode().decode()
    assert_true((light.value - x).abs() <= 1.0e-15)
  }
}

///|
test "reject non-finite and out-of-domain channels and decoding underflow" {
  for
    x in [
      @double.not_a_number, @double.infinity, @double.neg_infinity, -1.0e-300, 1.0000000000000002,
    ] {
    try @photometry.Srgb::new(x) catch {
      InvalidSrgb => ()
      _ => fail("wrong sRGB error")
    } noraise {
      _ => fail("invalid code accepted")
    }
    try @photometry.LinearLight::new(x) catch {
      InvalidLight => ()
      _ => fail("wrong light error")
    } noraise {
      _ => fail("invalid light accepted")
    }
  }
  let faint = @photometry.Srgb::new(1L.reinterpret_as_double())
  try faint.decode() catch {
    Underflow => ()
    _ => fail("wrong underflow error")
  } noraise {
    _ => fail("nonzero code became black")
  }
}
