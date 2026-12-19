///|
fn[T] invalid(f : () -> T raise @geometry.GeometryError) -> Unit raise {
  try f() catch {
    @geometry.InvalidInput(_) => ()
    err => raise err
  } noraise {
    _ => fail("invalid input accepted")
  }
}

///|
fn[T] range_error(f : () -> T raise @geometry.GeometryError) -> Unit raise {
  try f() catch {
    @geometry.Unrepresentable => ()
    err => raise err
  } noraise {
    _ => fail("unrepresentable quantity accepted")
  }
}

///|
test "invalid physical measurements and carriers" {
  let d = display()
  for
    bad in [
      0.0, -0.0, -1.0, @double.not_a_number, @double.infinity, @double.neg_infinity,
    ] {
    invalid(() => {
      @geometry.Display::new(
        reference_mm=bad,
        reference_px=856,
        distance_mm=500,
      )
    })
    invalid(() => {
      @geometry.Display::new(
        reference_mm=85.60,
        reference_px=bad,
        distance_mm=500,
      )
    })
    invalid(() => {
      @geometry.Display::new(
        reference_mm=85.60,
        reference_px=856,
        distance_mm=bad,
      )
    })
    invalid(() => d.check_sampling(min_px=0, max_px=0, frequency_cpd=bad))
  }
}

///|
test "invalid angles, widths and intervals" {
  let d = display()
  for bad in [@double.not_a_number, @double.infinity, @double.neg_infinity] {
    invalid(() => d.position_deg(offset_px=bad))
    invalid(() => d.separation_deg(a_px=0, b_px=bad))
    invalid(() => d.nyquist_cpd(min_px=bad, max_px=0))
    invalid(() => d.nyquist_cpd(min_px=0, max_px=bad))
    invalid(() => d.width_deg(width_px=bad))
    invalid(() => d.width_px(width_deg=bad))
    invalid(() => d.offset_px(position_deg=bad))
  }
  invalid(() => d.width_deg(width_px=-1))
  invalid(() => d.width_px(width_deg=-1))
  invalid(() => d.width_px(width_deg=180))
  invalid(() => d.width_px(width_deg=181))
  invalid(() => d.offset_px(position_deg=-90))
  invalid(() => d.offset_px(position_deg=90))
  invalid(() => d.nyquist_cpd(min_px=1, max_px=-1))
}

///|
test "reject range loss in density, scale, angle, inverse and sampling" {
  let tiny = 1.0e-300
  let huge = 1.0e300
  let subnormal = 1L.reinterpret_as_double()
  for
    (mm, px, dist) in [
      (tiny, huge, 1.0),
      (huge, tiny, 1.0),
      (1.0, huge, huge),
      (1.0, tiny, tiny),
      (subnormal, subnormal, 1.0),
    ] {
    range_error(() => {
      @geometry.Display::new(reference_mm=mm, reference_px=px, distance_mm=dist)
    })
  }
  let d = display()
  range_error(() => d.position_deg(offset_px=huge))
  range_error(() => d.width_deg(width_px=huge))
  range_error(() => d.width_px(width_deg=subnormal))
  range_error(() => d.check_sampling(min_px=0, max_px=0, frequency_cpd=3.0e-308))
  let far = @geometry.Display::new(
    reference_mm=1,
    reference_px=1,
    distance_mm=huge,
  )
  range_error(() => far.width_deg(width_px=tiny))
  range_error(() => far.position_deg(offset_px=tiny))
  range_error(() => far.width_px(width_deg=179.99999999999997))
  range_error(() => far.offset_px(position_deg=-89.99999999999999))
  range_error(() => far.nyquist_cpd(min_px=1.0e308, max_px=1.0e308))
  let near = @geometry.Display::new(
    reference_mm=1,
    reference_px=1,
    distance_mm=tiny,
  )
  range_error(() => near.width_px(width_deg=tiny))
  range_error(() => near.offset_px(position_deg=tiny))
  range_error(() => near.check_sampling(min_px=0, max_px=0, frequency_cpd=huge))
}
