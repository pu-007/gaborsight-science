///|
test "closed window edges, not pixel centers or entire screen, set axial limits" {
  let limit = display().nyquist_cpd(min_px=5, max_px=10)
  let bits = limit.reinterpret_as_int64()
  let below = (bits - 1).reinterpret_as_double()
  let above = (bits + 1).reinterpret_as_double()
  for direction in [0.0, 180.0, -90.0, 270.0] {
    let horizontal = direction == 0 || direction == 180
    let window = if horizontal {
      { ..centered, left_px: 15, top_px: 8, }
    } else {
      { ..centered, left_px: 8, top_px: 15, }
    }
    let target = { ..carrier, frequency_cpd: below, direction_deg: direction, }
    ignore(render(width=20, height=20, window~, target~))
    for frequency in [limit, above] {
      try
        render(width=20, height=20, window~, target={
          ..target,
          frequency_cpd: frequency,
        })
      catch {
        @frame.SamplingX(@geometry.Undersampled(pixels_per_cycle~)) => {
          assert_true(horizontal)
          assert_eq(pixels_per_cycle, 2 * limit / frequency)
        }
        @frame.SamplingY(@geometry.Undersampled(pixels_per_cycle~)) => {
          assert_false(horizontal)
          assert_eq(pixels_per_cycle, 2 * limit / frequency)
        }
        err => raise err
      } noraise {
        _ => fail("accepted at or above the local limit")
      }
    }
  }
}

///|
test "oblique carrier checks full frequency on both axes" {
  let limit = display().nyquist_cpd(min_px=-2, max_px=3)
  try
    render(
      width=20,
      height=20,
      window={ ..centered, left_px: 15, top_px: 8, },
      target={ ..carrier, direction_deg: 30, frequency_cpd: limit, },
    )
  catch {
    @frame.SamplingY(@geometry.Undersampled(pixels_per_cycle~)) =>
      assert_eq(pixels_per_cycle, 2.0)
    err => raise err
  } noraise {
    _ => fail("vertical bound ignored")
  }
}
