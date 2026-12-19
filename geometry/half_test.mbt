///|
/// The rational oracle in validation/half.py supplies a once-rounded ratio.
/// Evaluate the expected angle with a unit-scale ray through the public API.
fn check_half(scale : Double, width : Double, ratio : Double) -> Unit raise {
  let d = unit_density(scale)
  let half = width / 2
  let comparable = width >= 0x1.0p-1021
  if ratio < 0x1.0p-1022 {
    if comparable {
      range_error(() => d.position_deg(offset_px=half))
    }
    try d.width_deg(width_px=width) catch {
      @geometry.Unrepresentable => ()
      err => raise err
    } noraise {
      angle =>
        fail(
          "S=\{scale}, P=\{width}: expected Unrepresentable, got \{angle} degrees",
        )
    }
  } else {
    let angle = d.width_deg(width_px=width)
    let expected = unit_density(1).position_deg(offset_px=ratio) * 2
    assert_eq(angle, expected)
    if comparable {
      assert_eq(angle, d.position_deg(offset_px=half) * 2)
    }
  }
}

///|
test "half-width ratio on both sides of the first normal value" {
  for scale in [1.5, 1.75, 1.875] {
    let width = scale * 0x1.0p-1021
    let bits = width.reinterpret_as_int64()
    check_half(
      scale,
      (bits - 1).reinterpret_as_double(),
      0x0.fffffffffffffp-1022,
    )
    check_half(scale, width, 0x1.0p-1022)
    check_half(
      scale,
      (bits + 1).reinterpret_as_double(),
      0x1.0000000000001p-1022,
    )
  }
}

///|
test "inexact half widths and ties to even at the normal boundary" {
  // Exactly halfway to the smallest normal. Its low bit is even.
  check_half(1, 0x1.fffffffffffffp-1022, 0x1.0p-1022)
  check_half(1, 0x1.ffffffffffffep-1022, 0x0.fffffffffffffp-1022)
  // Halving the width before division would accept the first and reject
  // the second. Both widths have an odd last bit in the first binade.
  check_half(0.75, 0x1.7ffffffffffffp-1022, 0x0.fffffffffffffp-1022)
  check_half(0x1.8000000000001p-1, 0x1.8000000000001p-1022, 0x1.0p-1022)
}

///|
test "half-width ratios at extreme scales" {
  check_half(0x1.0p-1022, 0x1.0p-1022, 0.5)
  check_half(@double.max_value, @double.max_value, 0.5)
  check_half(0x1.0p1023, 0x1.fffffffffffffp1, 0x1.0p-1022)
  check_half(@double.max_value, 0x1.ffffffffffffep2, 0x0.fffffffffffffp-1022)
  check_half(@double.max_value, 0x1.fffffffffffffp2, 0x1.0p-1022)
  check_half(@double.max_value, 0x1.0p-1022, 0)
}
