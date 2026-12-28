///|
fn layout_display() -> @geometry.Display raise {
  @geometry.Display::new(reference_mm=85.6, reference_px=428, distance_mm=500)
}

///|
let layout_target : @frame.Target = {
  frequency_cpd: 6,
  sigma_u_deg: 0.2,
  sigma_v_deg: 0.5,
  direction_deg: 0,
  phase_deg: 0,
  contrast: 0.4,
}

///|
fn layout_patch(x_deg : Double, left_px : Int32) -> @frame.PlacedTarget {
  {
    x_deg,
    y_deg: 0,
    window: { left_px, top_px: 0, width_px: 41, height_px: 9, },
    target: layout_target,
  }
}

///|
test "triplet GS-014 changes centre contrast or moves flankers independently" {
  let display = layout_display()
  let background = @photometry.LinearLight::new(0.5)
  let left = layout_patch(-0.6, 4)
  let right = layout_patch(0.6, 56)
  let center = layout_patch(0, 30)
  let strong = { ..center, target: { ..layout_target, contrast: 0.6, }, }
  let only_flankers = @frame.generate_layout(
    display~,
    width_px=101,
    height_px=9,
    targets=[left, right],
    background~,
    mode=Nearest,
  )
  let with_target = @frame.generate_layout(
    display~,
    width_px=101,
    height_px=9,
    targets=[left, right, center],
    background~,
    mode=Nearest,
  )
  let stronger = @frame.generate_layout(
    display~,
    width_px=101,
    height_px=9,
    targets=[left, right, strong],
    background~,
    mode=Nearest,
  )
  let closer = @frame.generate_layout(
    display~,
    width_px=101,
    height_px=9,
    targets=[layout_patch(-0.5, 8), layout_patch(0.5, 52), center],
    background~,
    mode=Nearest,
  )
  let i = 4 * 101
  assert_eq(only_flankers.gray8[i + 50].to_int(), 188)
  assert_eq(with_target.gray8[i + 50].to_int(), 218)
  assert_eq(stronger.gray8[i + 50].to_int(), 231)
  assert_eq(closer.gray8[i + 50].to_int(), 218)
  for column in [24, 76] {
    let j = i + column
    assert_eq(only_flankers.gray8[j].to_int(), 218)
    assert_eq(
      only_flankers.samples[j].linear.value,
      with_target.samples[j].linear.value,
    )
    assert_eq(
      with_target.samples[j].linear.value,
      stronger.samples[j].linear.value,
    )
    assert_true(
      (with_target.samples[j].linear.value - closer.samples[j].linear.value).abs() >
      0.05,
    )
  }
  for column in [28, 72] {
    assert_eq(closer.gray8[i + column].to_int(), 217)
  }
  // In the overlapping supports the target changes the composed light.
  assert_true(
    (with_target.samples[i + 35].linear.value -
    only_flankers.samples[i + 35].linear.value).abs() >
    0.02,
  )
}

///|
test "overlap composes signed carrier before checking light and quantizing" {
  let display = layout_display()
  let window : @frame.Window = {
    left_px: 0,
    top_px: 0,
    width_px: 1,
    height_px: 1,
  }
  let center : @frame.PlacedTarget = {
    x_deg: 0,
    y_deg: 0,
    window,
    target: layout_target,
  }
  let dark = {
    ..center,
    target: { ..layout_target, phase_deg: 180, contrast: 0.25, },
  }
  let bright = { ..center, target: { ..layout_target, contrast: 0.5, }, }
  let background = @photometry.LinearLight::new(0.75)
  let rescued = @frame.generate_layout(
    display~,
    width_px=1,
    height_px=1,
    targets=[bright, dark],
    background~,
    mode=Nearest,
  )
  // The positive component alone would exceed white (1.125). At the one
  // central sample, g = +/-1, so L = 0.75 * (1 + 0.5 - 0.25) = 0.9375.
  assert_eq(rescued.samples[0].linear.value, 0.9375)
  assert_eq(rescued.gray8[0].to_int(), 248)
  for
    (a, b) in [
      (bright, bright),
      (
        { ..dark, target: { ..dark.target, contrast: 0.75, }, },
        { ..dark, target: { ..dark.target, contrast: 0.75, }, },
      ),
    ] {
    try
      @frame.generate_layout(
        display~,
        width_px=1,
        height_px=1,
        targets=[a, b],
        background~,
        mode=Nearest,
      )
    catch {
      @frame.CompositeLight(row=0, column=0, cause=@photometry.OutOfRange) => ()
      _ => fail("wrong overlap error")
    } noraise {
      _ => fail("out-of-range composite accepted")
    }
  }
}

///|
test "empty layout and one midpoint target reproduce legacy samples and bytes" {
  let display = layout_display()
  let background = @photometry.LinearLight::new(0.5)
  let window : @frame.Window = {
    left_px: 4,
    top_px: 2,
    width_px: 5,
    height_px: 3,
  }
  let target = { ..layout_target, direction_deg: 31, phase_deg: 53, }
  let targets : ReadOnlyArray[@frame.PlacedTarget] = [
    { x_deg: 0, y_deg: 0, window, target, },
  ]
  for mode in [@frame.Nearest, @frame.Bayer4] {
    let legacy = @frame.generate_stimulus(
      display~,
      width_px=13,
      height_px=7,
      window~,
      target~,
      background~,
      mode~,
    )
    let full = @frame.generate_layout(
      display~,
      width_px=13,
      height_px=7,
      targets~,
      background~,
      mode~,
    )
    let crop = @frame.generate_local_layout(
      display~,
      canvas_width_px=13,
      canvas_height_px=7,
      window={ left_px: 3, top_px: 1, width_px: 9, height_px: 6, },
      targets~,
      background~,
      mode~,
    )
    let blank = @frame.generate_layout(
      display~,
      width_px=13,
      height_px=7,
      targets=[],
      background~,
      mode~,
    )
    let legacy_blank = @frame.generate_stimulus(
      display~,
      width_px=13,
      height_px=7,
      window~,
      target={ ..target, contrast: 0, },
      background~,
      mode~,
    )
    assert_eq(blank.gray8, legacy_blank.gray8)
    assert_eq(full.gray8, legacy.gray8)
    for i in 0..<full.samples.length() {
      assert_eq(full.samples[i].linear.value, legacy.samples[i].linear.value)
      assert_eq(full.samples[i].srgb.value, legacy.samples[i].srgb.value)
    }
    for i in 0..<crop.pixels.samples.length() {
      let global = (i / 9 + 1) * 13 + i % 9 + 3
      assert_eq(
        crop.pixels.samples[i].linear.value,
        full.samples[global].linear.value,
      )
      assert_eq(
        crop.pixels.samples[i].srgb.value,
        full.samples[global].srgb.value,
      )
      assert_eq(crop.pixels.gray8[i], full.gray8[global])
    }
  }
}

///|
test "layout keeps original canvas geometry for a tiny 4K output" {
  let display = layout_display()
  let background = @photometry.LinearLight::new(0.5)
  let window : @frame.Window = {
    left_px: 1919,
    top_px: 1079,
    width_px: 2,
    height_px: 2,
  }
  let target = { ..layout_target, frequency_cpd: 2, }
  let targets : ReadOnlyArray[@frame.PlacedTarget] = [
    { x_deg: 0, y_deg: 0, window, target, },
  ]
  let crop = @frame.generate_local_layout(
    display~,
    canvas_width_px=3840,
    canvas_height_px=2160,
    window~,
    targets~,
    background~,
    mode=Nearest,
  )
  assert_eq(crop.pixels.samples.length(), 4)
  assert_eq(crop.pixels.gray8.length(), 4)
  for byte in crop.pixels.gray8 {
    assert_eq(byte.to_int(), 218)
  }
  try
    @frame.generate_layout(
      display~,
      width_px=3840,
      height_px=2160,
      targets~,
      background~,
      mode=Nearest,
    )
  catch {
    @frame.Output(@frame.Render(@frame.PixelLimit)) => ()
    _ => fail("wrong 4K full-frame error")
  } noraise {
    _ => fail("allocated 4K full frame")
  }
  try
    @frame.generate_local_layout(
      display~,
      canvas_width_px=3840,
      canvas_height_px=2160,
      window={ left_px: 0, top_px: 0, width_px: 3840, height_px: 2160, },
      targets~,
      background~,
      mode=Nearest,
    )
  catch {
    @frame.Output(
      @frame.LocalPixelLimit(requested_pixels=8294400L, limit_pixels=4194304),
    ) => ()
    _ => fail("wrong 4K local-area error")
  } noraise {
    _ => fail("allocated 4K local frame")
  }
}

///|
test "layout reports invalid angular inputs bounds and sampling by placement" {
  let display = layout_display()
  let background = @photometry.LinearLight::new(0.5)
  let center = layout_patch(0, 30)
  let output : @frame.Window = {
    left_px: 0,
    top_px: 0,
    width_px: 1,
    height_px: 1,
  }
  let cases : Array[(@frame.PlacedTarget, String)] = [
    ({ ..center, x_deg: 90, }, "angle"),
    ({ ..center, y_deg: 0.0 / 0.0, }, "angle"),
    ({ ..center, x_deg: 0.8, }, "bounds"),
    ({ ..center, window: { ..center.window, left_px: -1, }, }, "bounds"),
    ({ ..center, target: { ..layout_target, sigma_u_deg: 0, }, }, "sigma"),
    ({ ..center, target: { ..layout_target, contrast: 1.1, }, }, "contrast"),
    ({ ..center, target: { ..layout_target, frequency_cpd: 22, }, }, "x"),
    (
      {
        ..center,
        target: { ..layout_target, frequency_cpd: 22, direction_deg: 90, },
      },
      "y",
    ),
  ]
  for (bad, expected) in cases {
    try
      @frame.generate_local_layout(
        display~,
        canvas_width_px=101,
        canvas_height_px=9,
        window=output,
        targets=[center, bad],
        background~,
        mode=Nearest,
      )
    catch {
      @frame.Placement(index=1, cause~) => {
        let actual = match cause {
          Geometry(@geometry.InvalidInput("position_deg")) => "angle"
          Geometry(@geometry.OutsideImage) => "bounds"
          Carrier(@gabor.InvalidSigmaU) => "sigma"
          Carrier(@gabor.Photometry(@photometry.InvalidContrast)) => "contrast"
          SamplingX(@geometry.Undersampled(..)) => "x"
          SamplingY(@geometry.Undersampled(..)) => "y"
          _ => "other"
        }
        assert_eq(actual, expected)
      }
      _ => fail("wrong placement index or error kind")
    } noraise {
      _ => fail("accepted invalid placement outside output crop")
    }
  }
}

///|
test "composite catches excess or negative light even when binary64 rounds to endpoint" {
  let display = layout_display()
  let window : @frame.Window = {
    left_px: 0,
    top_px: 0,
    width_px: 1,
    height_px: 1,
  }
  let center : @frame.PlacedTarget = {
    x_deg: 0,
    y_deg: 0,
    window,
    target: layout_target,
  }
  let bright = { ..center, target: { ..layout_target, contrast: 0x1.0p-60, }, }
  let dark = { ..bright, target: { ..bright.target, phase_deg: 180, }, }
  let dark_unit = { ..dark, target: { ..dark.target, contrast: 1, }, }
  let cases : Array[(Double, @frame.PlacedTarget, @frame.PlacedTarget, String)] = [
    (1, bright, bright, "range"),
    (0.5, dark_unit, dark, "range"),
    (
      1L.reinterpret_as_double(),
      dark,
      { ..dark, target: { ..dark.target, contrast: 0.75, }, },
      "underflow",
    ),
  ]
  for (level, a, b, expected) in cases {
    try
      @frame.generate_layout(
        display~,
        width_px=1,
        height_px=1,
        targets=[a, b],
        background=@photometry.LinearLight::new(level),
        mode=Nearest,
      )
    catch {
      @frame.CompositeLight(row=0, column=0, cause=@photometry.OutOfRange) =>
        assert_eq("range", expected)
      @frame.CompositeLight(row=0, column=0, cause=@photometry.Underflow) =>
        assert_eq("underflow", expected)
      _ => fail("wrong endpoint error")
    } noraise {
      _ => fail("invalid endpoint rounded into range")
    }
  }
  let white = @frame.generate_layout(
    display~,
    width_px=1,
    height_px=1,
    targets=[bright, dark],
    background=@photometry.LinearLight::new(1),
    mode=Nearest,
  )
  assert_eq(white.samples[0].linear.value, 1.0)
  assert_eq(white.gray8[0].to_int(), 255)
  let black = @frame.generate_layout(
    display~,
    width_px=1,
    height_px=1,
    targets=[dark_unit, bright, dark],
    background=@photometry.LinearLight::new(0.5),
    mode=Nearest,
  )
  assert_eq(black.samples[0].linear.value, 0.0)
  assert_eq(black.gray8[0].to_int(), 0)
  let subnormal = @frame.generate_layout(
    display~,
    width_px=1,
    height_px=1,
    targets=[bright, dark],
    background=@photometry.LinearLight::new(1L.reinterpret_as_double()),
    mode=Nearest,
  )
  assert_eq(subnormal.samples[0].linear.value.reinterpret_as_int64(), 1L)
  let quarter_dark = { ..dark, target: { ..dark.target, contrast: 0.25, }, }
  // Three subnormal steps times (1 - 0.25 - 0.25) is 1.5 steps.
  // The exact fallback must round that midpoint to the even two steps.
  let tie = @frame.generate_layout(
    display~,
    width_px=1,
    height_px=1,
    targets=[quarter_dark, quarter_dark],
    background=@photometry.LinearLight::new(3L.reinterpret_as_double()),
    mode=Nearest,
  )
  assert_eq(tie.samples[0].linear.value.reinterpret_as_int64(), 2L)
}

///|
test "Lab 4K locked triplet inputs reproduce both protocol conditions" {
  let display = @geometry.Display::new(
    reference_mm=85.6,
    reference_px=802,
    distance_mm=500,
  )
  let background = @photometry.LinearLight::new(0.5)
  let output : @frame.Window = {
    left_px: 1664,
    top_px: 824,
    width_px: 512,
    height_px: 512,
  }
  let carrier = { ..layout_target, sigma_v_deg: 0.2, contrast: 0.2, }
  // Synthetic support of 127 x 127 pixels for each patch. All three supports
  // overlap at the canvas centre. Centres remain at their requested angles.
  let patch = (x_deg, left_px, target) => {
    (
      {
        x_deg,
        y_deg: 0,
        window: { left_px, top_px: 1016, width_px: 127, height_px: 127, },
        target,
      } : @frame.PlacedTarget)
  }
  let center = patch(0, 1856, { ..carrier, contrast: 0.4, })
  let tight_center = { ..center, target: { ..center.target, contrast: 0.6, }, }
  let wide_left = patch(-0.6, 1808, carrier)
  let wide_right = patch(0.6, 1904, carrier)
  let close_left = patch(-0.5, 1816, carrier)
  let close_right = patch(0.5, 1896, carrier)
  let cases : Array[(ReadOnlyArray[@frame.PlacedTarget], Double, Int32)] = [
    ([wide_left, wide_right], 0.49821697166489076, 187),
    ([wide_left, wide_right, center], 0.6927434785568685, 217),
    ([wide_left, wide_right, tight_center], 0.7900067320028573, 230),
    ([close_left, close_right], 0.5085718817676684, 189),
    ([close_left, close_right, center], 0.7030983886596461, 218),
  ]
  for (targets, linear, byte) in cases {
    let frame = @frame.generate_local_layout(
      display~,
      canvas_width_px=3840,
      canvas_height_px=2160,
      window=output,
      targets~,
      background~,
      mode=Nearest,
    )
    let i = (1079 - output.top_px) * 512 + 1919 - output.left_px
    assert_eq(frame.pixels.gray8.length(), 262144)
    assert_eq(frame.pixels.gray8[i].to_int(), byte)
    assert_true((frame.pixels.samples[i].linear.value - linear).abs() < 1.0e-12)
    assert_eq(frame.pixels.gray8[0].to_int(), 188)
  }
}
