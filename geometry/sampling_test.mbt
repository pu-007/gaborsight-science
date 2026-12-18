///|
fn rejected_period(
  d : @geometry.Display,
  a : Double,
  b : Double,
  f : Double,
) -> Double raise {
  try d.check_sampling(min_px=a, max_px=b, frequency_cpd=f) catch {
    @geometry.Undersampled(pixels_per_cycle~) => pixels_per_cycle
    err => raise err
  } noraise {
    _ => fail("unsafe carrier accepted")
  }
}

///|
test "worst point on closed interval, including its interior and mirror" {
  let d = display()
  for (a, b) in [(-1500.0, 1600.0), (0.0, 0.0), (-1500.0, -0.0), (0.0, 1500.0)] {
    assert_true((rejected_period(d, a, b, 45) - 1.939254724438).abs() <= 1.0e-9)
  }
  for (a, b) in [(1500.0, 1500.0), (1500.0, 1920.0), (-1920.0, -1500.0)] {
    let period = d.check_sampling(min_px=a, max_px=b, frequency_cpd=45)
    assert_true((period - 2.113787649638).abs() <= 1.0e-9)
  }
}

///|
test "Nyquist and its adjacent binary64 frequencies have exact classifications" {
  let d = display()
  for (a, b) in [(-100.0, 150.0), (-1800.0, -1500.0), (1500.0, 1800.0)] {
    let limit = d.nyquist_cpd(min_px=a, max_px=b)
    let bits = limit.reinterpret_as_int64()
    let below = (bits - 1).reinterpret_as_double()
    let above = (bits + 1).reinterpret_as_double()
    assert_true(d.check_sampling(min_px=a, max_px=b, frequency_cpd=below) > 2)
    assert_eq(rejected_period(d, a, b, limit), 2.0)
    assert_true(rejected_period(d, a, b, above) < 2)
  }
}

///|
fn frame(
  x : Double,
  y : Double,
  w : Double,
  h : Double,
  width~ : Int32 = 3840,
  height~ : Int32 = 2160,
) -> Unit raise @geometry.GeometryError {
  @geometry.check_bounds(
    image_width_px=width,
    image_height_px=height,
    center_x_px=x,
    center_y_px=y,
    width_px=w,
    height_px=h,
  )
}

///|
test "rectangle can touch all edges but cannot cross even one" {
  frame(0, 0, 3840, 2160)
  frame(1919.5, -1079.5, 1, 1)
  frame(-1919.5, 1079.5, 1, 1)
  frame(0, 0, 1, 1, width=1, height=1)
  for
    (x, y, w, h) in [
      (0.0, 0.0, 3841.0, 2160.0),
      (0.0, 0.0, 3840.0, 2161.0),
      (0.0, 0.0, 10000.0, 1.0),
      (1920.5, 0.0, 1.0, 1.0),
      (-1920.5, 0.0, 1.0, 1.0),
      (0.0, 1080.5, 1.0, 1.0),
      (0.0, -1080.5, 1.0, 1.0),
      (1.0e-20, 0.0, 3840.0, 1.0),
      (1920.0, 0.0, 1.0e-20, 1.0),
    ] {
    try frame(x, y, w, h) catch {
      @geometry.OutsideImage => ()
      err => raise err
    } noraise {
      _ => fail("rectangle crossed image edge")
    }
  }
}

///|
test "invalid image or rectangle" {
  invalid(() => frame(0, 0, 1, 1, width=0))
  invalid(() => frame(0, 0, 1, 1, height=-1))
  invalid(() => frame(@double.not_a_number, 0, 1, 1))
  invalid(() => frame(0, @double.infinity, 1, 1))
  invalid(() => frame(0, 0, -0.0, 1))
  invalid(() => frame(0, 0, 1, -1))
  invalid(() => frame(0, 0, @double.infinity, 1))
  invalid(() => frame(0, 0, 1, @double.not_a_number))
}

///|
test "Nyquist predecessor must not cross the analytic boundary" {
  let d = unit_density(5100)
  // Decimal reference: pi*(5100^2+1805^2)/(360*5100) = 50.080725667256213642786...
  let first_unsafe = 50.08072566725622
  let bits = first_unsafe.reinterpret_as_int64()
  for (a, b) in [(1805.0, 1806.0), (-1806.0, -1805.0)] {
    try d.check_sampling(min_px=a, max_px=b, frequency_cpd=first_unsafe) catch {
      @geometry.Undersampled(pixels_per_cycle~) =>
        assert_eq(pixels_per_cycle, 2.0)
      err => raise err
    } noraise {
      period =>
        fail(
          "accepted \{first_unsafe} cpd, limit \{d.nyquist_cpd(min_px=a,max_px=b)}, period \{period}",
        )
    }
    assert_eq(d.nyquist_cpd(min_px=a, max_px=b), first_unsafe)
    assert_true(
      d.check_sampling(
        min_px=a,
        max_px=b,
        frequency_cpd=(bits - 1).reinterpret_as_double(),
      ) >
      2,
    )
    assert_true(
      rejected_period(d, a, b, (bits + 1).reinterpret_as_double()) < 2,
    )
  }
}

///|
test "Nyquist can require two predecessor steps or none" {
  let d = unit_density(500)
  // The analytic limit 25.328497357622029913... lies two steps below
  // the original candidate 25.328497357622037 (see validation/geometry.py).
  let limit = d.nyquist_cpd(min_px=1096, max_px=1097)
  assert_eq(limit, 25.32849735762203)
  assert_eq(rejected_period(d, 1096, 1097, limit), 2.0)
  assert_true(
    d.check_sampling(min_px=1096, max_px=1097, frequency_cpd=25.328497357622027) >
    2,
  )
  // The original centre and off-axis thresholds were already safe.
  let ordinary = display()
  assert_eq(ordinary.nyquist_cpd(min_px=0, max_px=0), 43.63323129985824)
  assert_eq(ordinary.nyquist_cpd(min_px=1500, max_px=1500), 47.56022211684548)
  // At the smallest normal threshold no admissible positive predecessor exists.
  let tiny = unit_density(2.549746823947039e-306)
  let smallest = 2.2250738585072014e-308
  assert_eq(tiny.nyquist_cpd(min_px=0, max_px=0), smallest)
  assert_eq(rejected_period(tiny, 0, 0, smallest), 2.0)
}
