///|
fn moving_display() -> @geometry.Display raise {
  @geometry.Display::new(reference_mm=85.6, reference_px=428, distance_mm=500)
}

///|
fn same_window(a : @frame.Window, b : @frame.Window) -> Bool {
  a.left_px == b.left_px &&
  a.top_px == b.top_px &&
  a.width_px == b.width_px &&
  a.height_px == b.height_px
}

///|
fn moving_condition(
  direction : @moving_gabor.Direction,
  shift_deg : Double,
) -> @moving_gabor.Condition raise {
  @moving_gabor.Condition::new(
    direction~,
    shift_deg~,
    gap_deg=0.6,
    support_radius_deg=0.75,
    frequency_cpd=6.0,
    sigma_u_deg=0.2,
    sigma_v_deg=0.2,
    contrast=0.4,
    phase_deg=0.0,
  )
}

///|
test "direction schedule, axis, carrier and target interval" {
  let schedule : Array[@moving_gabor.Direction] = [
    @moving_gabor.Down,
    @moving_gabor.Left,
    @moving_gabor.Right,
    @moving_gabor.Up,
    @moving_gabor.Down,
  ]
  for id in 0..<5 {
    assert_eq(@moving_gabor.direction_for_trial(trial_id=id), schedule[id])
  }
  assert_eq(@moving_gabor.direction_for_trial(trial_id=-1), @moving_gabor.Up)
  assert_eq(@moving_gabor.Left.axis(), @moving_gabor.Horizontal)
  assert_eq(@moving_gabor.Right.axis(), @moving_gabor.Horizontal)
  assert_eq(@moving_gabor.Up.axis(), @moving_gabor.Vertical)
  assert_eq(@moving_gabor.Down.axis(), @moving_gabor.Vertical)
  assert_eq(@moving_gabor.Left.carrier_direction_deg(), 0.0)
  assert_eq(@moving_gabor.Right.carrier_direction_deg(), 0.0)
  assert_eq(@moving_gabor.Up.carrier_direction_deg(), 90.0)
  assert_eq(@moving_gabor.Down.carrier_direction_deg(), 90.0)
  assert_eq(@moving_gabor.Left.target_interval(), @two_interval.First)
  assert_eq(@moving_gabor.Down.target_interval(), @two_interval.First)
  assert_eq(@moving_gabor.Right.target_interval(), @two_interval.Second)
  assert_eq(@moving_gabor.Up.target_interval(), @two_interval.Second)
}

///|
test "condition validates every input domain" {
  for
    bad in [
      0.0, -1.0, 90.0, 100.0, @double.not_a_number, @double.infinity, @double.neg_infinity,
    ] {
    try
      @moving_gabor.Condition::new(
        direction=@moving_gabor.Left,
        shift_deg=bad,
        gap_deg=0.6,
        support_radius_deg=0.75,
        frequency_cpd=6.0,
        sigma_u_deg=0.2,
        sigma_v_deg=0.2,
        contrast=0.4,
        phase_deg=0.0,
      )
    catch {
      @moving_gabor.InvalidShift => ()
      _ => fail("wrong shift error")
    } noraise {
      _ => fail("accepted an invalid shift")
    }
  }
  for bad in [0.0, -0.6, 90.0, @double.not_a_number, @double.infinity] {
    try
      @moving_gabor.Condition::new(
        direction=@moving_gabor.Left,
        shift_deg=0.8,
        gap_deg=bad,
        support_radius_deg=0.75,
        frequency_cpd=6.0,
        sigma_u_deg=0.2,
        sigma_v_deg=0.2,
        contrast=0.4,
        phase_deg=0.0,
      )
    catch {
      @moving_gabor.InvalidGap => ()
      _ => fail("wrong gap error")
    } noraise {
      _ => fail("accepted an invalid gap")
    }
  }
  for bad in [0.0, -0.75, 90.0, @double.not_a_number] {
    try
      @moving_gabor.Condition::new(
        direction=@moving_gabor.Left,
        shift_deg=0.8,
        gap_deg=0.6,
        support_radius_deg=bad,
        frequency_cpd=6.0,
        sigma_u_deg=0.2,
        sigma_v_deg=0.2,
        contrast=0.4,
        phase_deg=0.0,
      )
    catch {
      @moving_gabor.InvalidSupportRadius => ()
      _ => fail("wrong radius error")
    } noraise {
      _ => fail("accepted an invalid radius")
    }
  }
  for bad in [0.0, -6.0, @double.not_a_number, @double.infinity] {
    try
      @moving_gabor.Condition::new(
        direction=@moving_gabor.Left,
        shift_deg=0.8,
        gap_deg=0.6,
        support_radius_deg=0.75,
        frequency_cpd=bad,
        sigma_u_deg=0.2,
        sigma_v_deg=0.2,
        contrast=0.4,
        phase_deg=0.0,
      )
    catch {
      @moving_gabor.InvalidFrequency => ()
      _ => fail("wrong frequency error")
    } noraise {
      _ => fail("accepted an invalid frequency")
    }
    try
      @moving_gabor.Condition::new(
        direction=@moving_gabor.Left,
        shift_deg=0.8,
        gap_deg=0.6,
        support_radius_deg=0.75,
        frequency_cpd=6.0,
        sigma_u_deg=bad,
        sigma_v_deg=0.2,
        contrast=0.4,
        phase_deg=0.0,
      )
    catch {
      @moving_gabor.InvalidSigmaU => ()
      _ => fail("wrong sigma u error")
    } noraise {
      _ => fail("accepted an invalid sigma u")
    }
    try
      @moving_gabor.Condition::new(
        direction=@moving_gabor.Left,
        shift_deg=0.8,
        gap_deg=0.6,
        support_radius_deg=0.75,
        frequency_cpd=6.0,
        sigma_u_deg=0.2,
        sigma_v_deg=bad,
        contrast=0.4,
        phase_deg=0.0,
      )
    catch {
      @moving_gabor.InvalidSigmaV => ()
      _ => fail("wrong sigma v error")
    } noraise {
      _ => fail("accepted an invalid sigma v")
    }
  }
  for bad in [-0.1, 1.1, @double.not_a_number] {
    try
      @moving_gabor.Condition::new(
        direction=@moving_gabor.Left,
        shift_deg=0.8,
        gap_deg=0.6,
        support_radius_deg=0.75,
        frequency_cpd=6.0,
        sigma_u_deg=0.2,
        sigma_v_deg=0.2,
        contrast=bad,
        phase_deg=0.0,
      )
    catch {
      @moving_gabor.InvalidContrast => ()
      _ => fail("wrong contrast error")
    } noraise {
      _ => fail("accepted an invalid contrast")
    }
  }
  for bad in [@double.not_a_number, @double.infinity, @double.neg_infinity] {
    try
      @moving_gabor.Condition::new(
        direction=@moving_gabor.Left,
        shift_deg=0.8,
        gap_deg=0.6,
        support_radius_deg=0.75,
        frequency_cpd=6.0,
        sigma_u_deg=0.2,
        sigma_v_deg=0.2,
        contrast=0.4,
        phase_deg=bad,
      )
    catch {
      @moving_gabor.InvalidPhase => ()
      _ => fail("wrong phase error")
    } noraise {
      _ => fail("accepted an invalid phase")
    }
  }
}

///|
test "layout places references and displaced target with derived carrier" {
  let display = moving_display()
  let right = moving_condition(@moving_gabor.Right, 0.8)
  let layout = @moving_gabor.layout(
    display~,
    canvas_width_px=201,
    canvas_height_px=121,
    condition=right,
  )
  let expected_window : @frame.Window = {
    left_px: 67,
    top_px: 1,
    width_px: 102,
    height_px: 119,
  }
  assert_true(same_window(layout.window, expected_window))
  assert_eq(layout.reference_a.x_deg, 0.0)
  assert_eq(layout.reference_a.y_deg, 0.6)
  assert_eq(layout.reference_b.x_deg, 0.0)
  assert_eq(layout.reference_b.y_deg, -0.6)
  assert_eq(layout.shifted.x_deg, 0.8)
  assert_eq(layout.shifted.y_deg, 0.0)
  assert_eq(layout.shifted.target.direction_deg, 0.0)
  assert_eq(layout.reference_a.target.contrast, 0.4)
  assert_eq(
    layout.reference_a.window.width_px,
    layout.reference_b.window.width_px,
  )
  assert_eq(
    layout.reference_a.window.height_px,
    layout.reference_b.window.height_px,
  )
  let up = moving_condition(@moving_gabor.Up, 1.0)
  let raised = @moving_gabor.layout(
    display~,
    canvas_width_px=201,
    canvas_height_px=201,
    condition=up,
  )
  assert_eq(raised.reference_a.x_deg, -0.6)
  assert_eq(raised.reference_b.x_deg, 0.6)
  assert_eq(raised.shifted.x_deg, 0.0)
  assert_eq(raised.shifted.y_deg, 1.0)
  assert_eq(raised.shifted.target.direction_deg, 90.0)
  assert_eq(raised.window.width_px, 119)
  assert_eq(raised.window.height_px, 110)
  assert_eq(raised.window.left_px, 41)
  assert_eq(raised.window.top_px, 24)
}

///|
test "generated frame renders background, references and shifted Gabor" {
  let display = moving_display()
  let background = @photometry.LinearLight::new(0.5)
  let right = moving_condition(@moving_gabor.Right, 0.8)
  let layout = @moving_gabor.layout(
    display~,
    canvas_width_px=201,
    canvas_height_px=121,
    condition=right,
  )
  let frame = @moving_gabor.generate_local_frame(
    display~,
    canvas_width_px=201,
    canvas_height_px=121,
    condition=right,
    background~,
    mode=Nearest,
  )
  assert_true(same_window(frame.window, layout.window))
  assert_eq(frame.pixels.width_px, 102)
  assert_eq(frame.pixels.height_px, 119)
  assert_eq(frame.pixels.gray8.length(), 102 * 119)
  // The top-right corner of the union window lies outside all three supports.
  assert_eq(frame.pixels.gray8[101].to_int(), 188)
  let width = layout.window.width_px
  let row = 60 - layout.window.top_px
  let column = 135 - layout.window.left_px
  let shifted_index = row * width + column
  assert_true(frame.pixels.samples[shifted_index].linear.value > 0.69)
  assert_eq(frame.pixels.gray8[shifted_index].to_int(), 218)
  let reference_row = 34 - layout.window.top_px
  let reference_column = 100 - layout.window.left_px
  let reference_index = reference_row * width + reference_column
  assert_true(frame.pixels.samples[reference_index].linear.value > 0.68)
}

///|
test "layout rejects clipping and propagates frame sampling errors" {
  let display = moving_display()
  let background = @photometry.LinearLight::new(0.5)
  let right = moving_condition(@moving_gabor.Right, 0.8)
  try
    ignore(
      @moving_gabor.layout(
        display~,
        canvas_width_px=121,
        canvas_height_px=121,
        condition=right,
      ),
    )
  catch {
    @moving_gabor.Clipped => ()
    _ => fail("wrong clipping error")
  } noraise {
    _ => fail("accepted a clipped layout")
  }
  try
    ignore(
      @moving_gabor.generate_local_frame(
        display~,
        canvas_width_px=0,
        canvas_height_px=121,
        condition=right,
        background~,
        mode=Nearest,
      ),
    )
  catch {
    @moving_gabor.Geometry(@geometry.InvalidInput("canvas")) => ()
    _ => fail("wrong canvas error")
  } noraise {
    _ => fail("accepted a zero canvas")
  }
  let undersampled = @moving_gabor.Condition::new(
    direction=@moving_gabor.Right,
    shift_deg=0.8,
    gap_deg=0.6,
    support_radius_deg=0.75,
    frequency_cpd=100.0,
    sigma_u_deg=0.2,
    sigma_v_deg=0.2,
    contrast=0.4,
    phase_deg=0.0,
  )
  try
    ignore(
      @moving_gabor.generate_local_frame(
        display~,
        canvas_width_px=201,
        canvas_height_px=121,
        condition=undersampled,
        background~,
        mode=Nearest,
      ),
    )
  catch {
    @moving_gabor.Layout(@frame.Placement(cause=@frame.SamplingX(_), ..)) => ()
    _ => fail("wrong sampling error")
  } noraise {
    _ => fail("accepted an undersampled frame")
  }
}
