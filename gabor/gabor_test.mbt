///|
fn patch(
  f~ : Double = 2.0,
  u~ : Double = 0.5,
  v~ : Double = 0.25,
  direction~ : Double = 0.0,
  phase~ : Double = 0.0,
  b~ : Double = 0.5,
  c~ : Double = 0.4,
) -> @gabor.Gabor raise @gabor.GaborError {
  @gabor.Gabor::new(
    frequency_cpd=f,
    sigma_u_deg=u,
    sigma_v_deg=v,
    direction_deg=direction,
    phase_deg=phase,
    background=try! @photometry.LinearLight::new(b),
    contrast=c,
  )
}

///|
fn close(actual : @photometry.LinearLight, expected : Double) -> Unit raise {
  assert_true((actual.value - expected).abs() <= 1.0e-13)
}

///|
test "center, quarter cycle, symmetry and orthogonal carrier" {
  let horizontal = patch()
  close(horizontal.sample(x_deg=0, y_deg=0), 0.7)
  close(horizontal.sample(x_deg=0.125, y_deg=0), 0.5)
  // Half a cycle at u = ±σu/2, v = 0 gives 0.5 - 0.2 exp(-1/8).
  for offset in [-0.25, 0.25] {
    close(horizontal.sample(x_deg=offset, y_deg=0), 0.3235006194830809)
    close(patch(direction=90).sample(x_deg=0, y_deg=offset), 0.3235006194830809)
    // One σv from the origin along the stripes.
    close(patch(direction=90).sample(x_deg=offset, y_deg=0), 0.6213061319425267)
  }
}

///|
test "oblique vector, unequal widths and additive phase" {
  // θ=30°, φ=60°, u=(√3+2)/16, v=(2√3-1)/16 degrees.
  for (direction, phase) in [(30.0, 60.0), (-330.0, 420.0)] {
    let p = patch(direction~, phase~)
    close(p.sample(x_deg=0, y_deg=0), 0.6)
    close(p.sample(x_deg=0.125, y_deg=0.25), 0.4006050608388131)
  }
}

///|
test "zero contrast preserves every background sample" {
  let flat = patch(direction=30, phase=60, b=0.375, c=0)
  for row in 0..<=128 {
    for col in 0..<=128 {
      assert_eq(
        flat.sample(
          x_deg=(col - 64).to_double() / 64,
          y_deg=(64 - row).to_double() / 64,
        ).value,
        0.375,
      )
    }
  }
}

///|
test "finite inputs and strictly positive scale parameters" {
  let p = patch(c=0)
  for bad in [@double.not_a_number, @double.infinity, @double.neg_infinity] {
    assert_true(rejection(() => patch(direction=bad)) is InvalidDirection)
    assert_true(rejection(() => patch(phase=bad)) is InvalidPhase)
    assert_true(
      rejection(() => p.sample(x_deg=bad, y_deg=0)) is InvalidPosition,
    )
    assert_true(
      rejection(() => p.sample(x_deg=0, y_deg=bad)) is InvalidPosition,
    )
  }
  for
    bad in [
      @double.not_a_number, @double.infinity, @double.neg_infinity, 0.0, -1.0,
    ] {
    assert_true(rejection(() => patch(f=bad)) is InvalidFrequency)
    assert_true(rejection(() => patch(u=bad)) is InvalidSigmaU)
    assert_true(rejection(() => patch(v=bad)) is InvalidSigmaV)
  }
}

///|
test "photometry errors and exact extrema including white at a carrier zero" {
  for c in [-0.01, 1.01, @double.not_a_number, @double.infinity] {
    assert_true(rejection(() => patch(c~)) is Photometry(InvalidContrast))
  }
  assert_eq(patch(c=1).sample(x_deg=0, y_deg=0).value, 1.0)
  assert_eq(patch(phase=-180, c=1).sample(x_deg=0, y_deg=0).value, 0.0)
  let white = patch(b=1)
  assert_eq(white.sample(x_deg=0.125, y_deg=0).value, 1.0)
  assert_true(
    rejection(() => white.sample(x_deg=0, y_deg=0)) is Photometry(OutOfRange),
  )
  let dark = patch(b=1L.reinterpret_as_double(), c=0.75, phase=180)
  assert_true(
    rejection(() => dark.sample(x_deg=0, y_deg=0)) is Photometry(Underflow),
  )
}

///|
test "unrepresentable projections, cycles and Gaussian tails" {
  let tiny = 1L.reinterpret_as_double()
  let huge = @double.max_value
  close(patch(f=huge, u=tiny, v=tiny).sample(x_deg=0, y_deg=0), 0.7)
  for
    (p, x, y) in [
      (patch(direction=45), huge, huge),
      (patch(u=tiny), 1.0, 0.0),
      (patch(), 20.0, 0.0),
      (patch(f=tiny), 0.25, 0.0),
      (patch(f=huge), 2.0, 0.0),
      (patch(f=2251799813685248.0), 1.0, 0.0),
    ] {
    assert_true(rejection(() => p.sample(x_deg=x, y_deg=y)) is Unrepresentable)
  }
}

///|
fn[T] rejection(
  call : () -> T raise @gabor.GaborError,
) -> @gabor.GaborError raise {
  try call() catch {
    err => err
  } noraise {
    _ => fail("accepted invalid input")
  }
}

///|
test "a tiny positive carrier next to quadrature still exceeds white" {
  // cos(π/2 - 4π·10^-20) > 0 although 90 - 720·10^-20 rounds to 90.
  let p = patch(b=1, phase=90)
  assert_true(
    rejection(() => p.sample(x_deg=-1.0e-20, y_deg=0)) is Photometry(OutOfRange),
  )
  assert_eq(p.sample(x_deg=1.0e-20, y_deg=0).value, 1.0)
}

///|
test "large finite degrees, last quarter-cycle and extreme widths" {
  // The largest binary64 number is (2^53 - 1) · 2^971 ≡ 128 (mod 360).
  let large = patch(direction=@double.max_value, phase=-@double.max_value)
  let reduced = patch(direction=128, phase=-128)
  assert_eq(
    large.sample(x_deg=0.125, y_deg=0.25).value,
    reduced.sample(x_deg=0.125, y_deg=0.25).value,
  )
  let below = patch(f=2251799813685247.75)
  assert_eq(below.sample(x_deg=1, y_deg=0).value, 0.5)
  let narrow = patch(direction=90, u=1L.reinterpret_as_double())
  close(narrow.sample(x_deg=0.25, y_deg=0), 0.6213061319425267)
}
