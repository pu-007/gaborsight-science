///|
/// See validation/limits.py for the independent decimal reference. Zero marks
/// a non-normal result. All legal outputs in these fixtures are exact checks.
fn check_inverse(
  scale : Double,
  angle : Double,
  width : Bool,
  expected : Double,
) -> Unit raise {
  let d = unit_density(scale)
  try {
    if width {
      d.width_px(width_deg=angle)
    } else {
      d.offset_px(position_deg=angle)
    }
  } catch {
    @geometry.Unrepresentable => {
      guard expected == 0 else {
        fail("rejected \{scale} at \{angle} deg, expected \{expected}")
      }
    }
    err => raise err
  } noraise {
    actual => {
      guard actual == expected && expected != 0 else {
        fail(
          "scale \{scale} at \{angle} deg, expected \{expected}, got \{actual}",
        )
      }
    }
  }
}

///|
test "inverse widths at adjacent overflow and underflow scales" {
  let min_normal = 2.2250738585072014e-308
  let almost_max = 1.7976931348623155e308
  // Each row gives the predecessor, original review case, and successor.
  for
    (scale, angle, below, at, above) in [
      (8.988465674311582e307, 89.99999999999999, almost_max, 0.0, 0.0),
      (1.5259386674607273e308, 61.0, @double.max_value, 0.0, 0.0),
      (5.294610910720423e307, 119.0, 1.7976931348623153e308, almost_max, 0.0),
      (4.2486071239238982e-307, 3.0, 0.0, 0.0, min_normal),
      (8.4505569559366472e-308, 15.0, 0.0, min_normal, 2.225073858507202e-308),
    ] {
    let bits = scale.reinterpret_as_int64()
    check_inverse((bits - 1).reinterpret_as_double(), angle, true, below)
    check_inverse(scale, angle, true, at)
    check_inverse((bits + 1).reinterpret_as_double(), angle, true, above)
  }
}

///|
test "positive and negative inverse rays at adjacent overflow scales" {
  let bits = 1.0589221821440846e308.reinterpret_as_int64()
  for sign in [-1.0, 1.0] {
    let angle = sign * 59.5
    check_inverse(
      (bits - 1).reinterpret_as_double(),
      angle,
      false,
      sign * 1.7976931348623153e308,
    )
    check_inverse(
      bits.reinterpret_as_double(),
      angle,
      false,
      sign * 1.7976931348623155e308,
    )
    check_inverse((bits + 1).reinterpret_as_double(), angle, false, 0)
  }
}

///|
test "the radian argument must round to normal even when pixels would fit" {
  check_inverse(1.0e308, 1.2748734119735191e-306, false, 0)
  check_inverse(1.0e308, 1.2748734119735193e-306, false, 2.2250738585072014)
  check_inverse(1.0e308, 1.2748734119735196e-306, false, 2.225073858507202)
}
