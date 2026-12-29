///|
test "precomputed axis angles match angular_offsets bitwise" {
  let display = @geometry.Display::new(
    reference_mm=85.6,
    reference_px=802,
    distance_mm=500,
  )
  let window : Window = { left_px: 10, top_px: 7, width_px: 37, height_px: 29, }
  let target : Target = {
    frequency_cpd: 4.5,
    sigma_u_deg: 0.24,
    sigma_v_deg: 0.33,
    direction_deg: 33,
    phase_deg: 57,
    contrast: 0.4,
  }
  let background = @photometry.LinearLight::new(0.5)
  let prepared = prepare_window(display, 101, 83, window, target, background)
  let axes = precompute_axes(
    display,
    prepared,
    window.left_px,
    window.top_px,
    window.width_px,
    window.height_px,
  )
  match axes {
    Some((xs, ys)) => {
      assert_eq(xs.length(), window.width_px)
      assert_eq(ys.length(), window.height_px)
      for row in 0..<window.height_px {
        for column in 0..<window.width_px {
          let (x_deg, y_deg) = angular_offsets(
            display,
            prepared,
            window.top_px + row,
            window.left_px + column,
          )
          assert_eq(
            xs[column].reinterpret_as_int64(),
            x_deg.reinterpret_as_int64(),
          )
          assert_eq(
            ys[row].reinterpret_as_int64(),
            y_deg.reinterpret_as_int64(),
          )
        }
      }
    }
    None => fail("expected axis precomputation for a 37 by 29 window")
  }
}

///|
test "precomputation is skipped for tiny windows and preserves fallback results" {
  let display = @geometry.Display::new(
    reference_mm=85.6,
    reference_px=802,
    distance_mm=500,
  )
  let window : Window = { left_px: 4, top_px: 3, width_px: 5, height_px: 4, }
  let target : Target = {
    frequency_cpd: 2,
    sigma_u_deg: 0.25,
    sigma_v_deg: 0.5,
    direction_deg: 33,
    phase_deg: 57,
    contrast: 0.4,
  }
  let background = @photometry.LinearLight::new(0.5)
  let prepared = prepare_window(display, 12, 8, window, target, background)
  let axes = precompute_axes(
    display,
    prepared,
    window.left_px,
    window.top_px,
    window.width_px,
    window.height_px,
  )
  assert_true(axes is None)
  let frame = generate_stimulus(
    display~,
    width_px=12,
    height_px=8,
    window~,
    target~,
    background~,
    mode=Nearest,
  )
  let (row, column) = (6, 6)
  let index = row * 12 + column
  let light = sample_at(display, prepared, row, column)
  assert_eq(light.value, frame.samples[index].linear.value)
}
