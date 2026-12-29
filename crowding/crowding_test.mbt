///|
fn test_display() -> @geometry.Display raise {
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
test "opening schedule cycles through four orientations" {
  let expected : Array[@tumbling_e.Opening] = [
    @tumbling_e.Up,
    @tumbling_e.Right,
    @tumbling_e.Down,
    @tumbling_e.Left,
    @tumbling_e.Up,
    @tumbling_e.Right,
  ]
  for id in 0..<6 {
    assert_eq(@crowding.opening_for_trial(trial_id=id), expected[id])
  }
  assert_eq(@crowding.opening_for_trial(trial_id=4), @tumbling_e.Up)
  assert_eq(@crowding.opening_for_trial(trial_id=1), @tumbling_e.Right)
  assert_eq(@crowding.opening_for_trial(trial_id=-1), @tumbling_e.Left)
}

///|
test "condition validates every input domain" {
  let valid = @crowding.Condition::new(
    opening=@tumbling_e.Up,
    letter_size_deg=0.75,
    gap_ratio=1.7,
    grid_n=5,
    contrast=0.5,
  )
  assert_eq(valid.opening, @tumbling_e.Up)
  assert_eq(valid.grid_n, 5)
  for
    bad in [
      0.0, -0.5, @double.not_a_number, @double.infinity, @double.neg_infinity,
    ] {
    try
      @crowding.Condition::new(
        opening=@tumbling_e.Up,
        letter_size_deg=bad,
        gap_ratio=1.7,
        grid_n=5,
        contrast=0.5,
      )
    catch {
      @crowding.InvalidLetterSize => ()
      _ => fail("wrong letter size error")
    } noraise {
      _ => fail("accepted an invalid letter size")
    }
  }
  for bad in [1.0, 0.5, -2.0, @double.not_a_number, @double.infinity] {
    try
      @crowding.Condition::new(
        opening=@tumbling_e.Up,
        letter_size_deg=0.75,
        gap_ratio=bad,
        grid_n=5,
        contrast=0.5,
      )
    catch {
      @crowding.InvalidGapRatio => ()
      _ => fail("wrong gap ratio error")
    } noraise {
      _ => fail("accepted an invalid gap ratio")
    }
  }
  for bad in [0, -1, 2, 4, 6] {
    try
      @crowding.Condition::new(
        opening=@tumbling_e.Up,
        letter_size_deg=0.75,
        gap_ratio=1.7,
        grid_n=bad,
        contrast=0.5,
      )
    catch {
      @crowding.InvalidGridSize => ()
      _ => fail("wrong grid size error")
    } noraise {
      _ => fail("accepted an invalid grid size")
    }
  }
  for bad in [-0.1, 1.1, @double.not_a_number, @double.neg_infinity] {
    try
      @crowding.Condition::new(
        opening=@tumbling_e.Up,
        letter_size_deg=0.75,
        gap_ratio=1.7,
        grid_n=5,
        contrast=bad,
      )
    catch {
      @crowding.InvalidContrast => ()
      _ => fail("wrong contrast error")
    } noraise {
      _ => fail("accepted an invalid contrast")
    }
  }
  let edge = @crowding.Condition::new(
    opening=@tumbling_e.Right,
    letter_size_deg=0.75,
    gap_ratio=1.7,
    grid_n=1,
    contrast=0,
  )
  assert_eq(edge.extent_deg(), 0.375)
}

///|
test "spacing, gap and Michelson foreground follow the declared formulas" {
  let condition = @crowding.Condition::new(
    opening=@tumbling_e.Up,
    letter_size_deg=0.75,
    gap_ratio=1.7,
    grid_n=5,
    contrast=0.5,
  )
  assert_true((condition.center_spacing_deg() - 1.275).abs() <= 1.0e-15)
  assert_true((condition.edge_gap_deg() - 0.525).abs() <= 1.0e-15)
  assert_true((condition.extent_deg() - 2.925).abs() <= 1.0e-15)
  let background = @photometry.LinearLight::new(0.5)
  let foreground = condition.foreground_light(background~)
  let expected = 0.5 * (1.0 - 0.5) / (1.0 + 0.5)
  assert_true((foreground.value - expected).abs() <= 1.0e-16)
  let measured = @photometry.michelson(minimum=foreground, maximum=background)
  assert_true((measured - 0.5).abs() <= 3.0e-16)
  let zero = @crowding.Condition::new(
    opening=@tumbling_e.Up,
    letter_size_deg=0.75,
    gap_ratio=1.7,
    grid_n=5,
    contrast=0.0,
  )
  assert_eq(zero.foreground_light(background~).value, 0.5)
}

///|
test "centered window and frames separate outer letters from the center cell" {
  let display = test_display()
  let background = @photometry.LinearLight::new(0.5)
  let condition = @crowding.Condition::new(
    opening=@tumbling_e.Up,
    letter_size_deg=0.75,
    gap_ratio=1.7,
    grid_n=5,
    contrast=0.5,
  )
  let expected_window : @frame.Window = {
    left_px: 32,
    top_px: 32,
    width_px: 257,
    height_px: 257,
  }
  let actual = @crowding.window(
    display~,
    canvas_width_px=321,
    canvas_height_px=321,
    condition~,
  )
  assert_true(same_window(actual, expected_window))
  let frames = @crowding.generate_frames(
    display~,
    canvas_width_px=321,
    canvas_height_px=321,
    condition~,
    background~,
  )
  assert_true(same_window(frames.window, expected_window))
  assert_eq(frames.background_gray8.to_int(), 188)
  let foreground = frames.foreground_gray8.to_int()
  assert_true(foreground > 0 && foreground < 188)
  assert_eq(frames.absent.length(), 257 * 257)
  assert_eq(frames.present.length(), 257 * 257)
  // The canvas center pixel is the center of the central letter.
  let center = 128 * 257 + 128
  assert_eq(frames.absent[center].to_int(), 188)
  assert_eq(frames.present[center].to_int(), foreground)
  // The center of the right neighboring letter stays visible in both.
  let right_cell = 128 * 257 + 184
  assert_eq(frames.absent[right_cell].to_int(), foreground)
  assert_eq(frames.present[right_cell].to_int(), foreground)
  // A point halfway between letter centers is background in both frames.
  let gap = 128 * 257 + 156
  assert_eq(frames.absent[gap].to_int(), 188)
  assert_eq(frames.present[gap].to_int(), 188)
  let mut absent_foreground = 0
  let mut present_foreground = 0
  for index in 0..<(257 * 257) {
    let absent = frames.absent[index].to_int()
    let present = frames.present[index].to_int()
    assert_true(absent == 188 || absent == foreground)
    assert_true(present == 188 || present == foreground)
    if absent == foreground {
      absent_foreground += 1
    }
    if present == foreground {
      present_foreground += 1
    }
    if absent != present {
      assert_eq(absent, 188)
      assert_eq(present, foreground)
    }
  }
  assert_true(present_foreground > absent_foreground)
  assert_true(present_foreground - absent_foreground > 300)
  let other_opening = @crowding.Condition::new(
    opening=@tumbling_e.Right,
    letter_size_deg=0.75,
    gap_ratio=1.7,
    grid_n=5,
    contrast=0.5,
  )
  let other = @crowding.generate_frames(
    display~,
    canvas_width_px=321,
    canvas_height_px=321,
    condition=other_opening,
    background~,
  )
  assert_true(same_window(other.window, frames.window))
  assert_true(other.present != frames.present)
  assert_eq(other.absent != frames.absent, true)
}

///|
test "crowding rejects clipped windows and oversized windows" {
  let display = test_display()
  let background = @photometry.LinearLight::new(0.5)
  let condition = @crowding.Condition::new(
    opening=@tumbling_e.Up,
    letter_size_deg=0.75,
    gap_ratio=1.7,
    grid_n=5,
    contrast=0.5,
  )
  try
    ignore(
      @crowding.window(
        display~,
        canvas_width_px=100,
        canvas_height_px=100,
        condition~,
      ),
    )
  catch {
    @crowding.Clipped => ()
    _ => fail("wrong clipping error")
  } noraise {
    _ => fail("accepted a clipped window")
  }
  try
    ignore(
      @crowding.generate_frames(
        display~,
        canvas_width_px=0,
        canvas_height_px=100,
        condition~,
        background~,
      ),
    )
  catch {
    @crowding.Geometry(@geometry.InvalidInput("canvas")) => ()
    _ => fail("wrong canvas error")
  } noraise {
    _ => fail("accepted a zero canvas")
  }
  let huge = @crowding.Condition::new(
    opening=@tumbling_e.Up,
    letter_size_deg=0.75,
    gap_ratio=1.7,
    grid_n=41,
    contrast=0.5,
  )
  try
    ignore(
      @crowding.generate_frames(
        display~,
        canvas_width_px=2600,
        canvas_height_px=2600,
        condition=huge,
        background~,
      ),
    )
  catch {
    @crowding.PixelLimit(requested_pixels~, limit_pixels~) => {
      assert_true(requested_pixels > limit_pixels.to_int64())
      assert_eq(limit_pixels, @frame.pixel_limit())
    }
    _ => fail("wrong pixel limit error")
  } noraise {
    _ => fail("accepted an oversized window")
  }
}
