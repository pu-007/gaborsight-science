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
