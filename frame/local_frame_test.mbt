///|
fn gs009_display(reference_px : Double) -> @geometry.Display raise {
  @geometry.Display::new(reference_mm=85.6, reference_px~, distance_mm=500)
}

///|
let gs009_target : @frame.Target = {
  frequency_cpd: 2,
  sigma_u_deg: 0.25,
  sigma_v_deg: 0.5,
  direction_deg: 0,
  phase_deg: 0,
  contrast: 0.4,
}

///|
fn gs009_check_crop(
  display : @geometry.Display,
  width : Int32,
  height : Int32,
  window : @frame.Window,
  target : @frame.Target,
  mode : @frame.Mode,
) -> @frame.LocalFrame raise {
  let background = @photometry.LinearLight::new(0.5)
  let full = @frame.generate_stimulus(
    display~,
    width_px=width,
    height_px=height,
    window~,
    target~,
    background~,
    mode~,
  )
  let crop = @frame.generate_local_stimulus(
    display~,
    canvas_width_px=width,
    canvas_height_px=height,
    window~,
    target~,
    background~,
    mode~,
  )
  let w = window.width_px
  let h = window.height_px
  assert_eq(crop.canvas_width_px, width)
  assert_eq(crop.canvas_height_px, height)
  assert_eq(crop.window.left_px, window.left_px)
  assert_eq(crop.window.top_px, window.top_px)
  assert_eq(crop.window.width_px, w)
  assert_eq(crop.window.height_px, h)
  assert_eq(crop.pixels.width_px, w)
  assert_eq(crop.pixels.height_px, h)
  assert_eq(crop.pixels.samples.length(), w * h)
  assert_eq(crop.pixels.gray8.length(), w * h)
  assert_eq(crop.background_srgb.value, background.encode().value)
  let mut outside = 0
  let background_codes = Set([], capacity=2)
  for row in 0..<height {
    for col in 0..<width {
      let i = row * width + col
      let dr = row - window.top_px
      let dc = col - window.left_px
      if dr >= 0 && dr < h && dc >= 0 && dc < w {
        let j = dr * w + dc
        assert_eq(
          crop.pixels.samples[j].linear.value.reinterpret_as_int64(),
          full.samples[i].linear.value.reinterpret_as_int64(),
        )
        assert_eq(
          crop.pixels.samples[j].srgb.value.reinterpret_as_int64(),
          full.samples[i].srgb.value.reinterpret_as_int64(),
        )
        assert_eq(crop.pixels.gray8[j], full.gray8[i])
      } else {
        let qmode : @quantization.Mode = match mode {
          Nearest => Nearest
          Bayer4 => Bayer4(x=col, y=row)
        }
        assert_eq(full.samples[i].linear.value, 0.5)
        assert_eq(full.samples[i].srgb.value, crop.background_srgb.value)
        let code = @quantization.gray8(crop.background_srgb, mode=qmode)
        assert_eq(code, full.gray8[i])
        background_codes.insert(code.to_int())
        outside += 1
      }
    }
  }
  match mode {
    Nearest => {
      assert_eq(background_codes.length(), 1)
      assert_true(background_codes.contains(188))
    }
    Bayer4 => {
      assert_eq(background_codes.length(), 2)
      assert_true(background_codes.contains(187))
      assert_true(background_codes.contains(188))
    }
  }
  println(
    "crop \{width}x\{height} at (\{window.left_px},\{window.top_px}) output=\{w*h} background=\{outside} exact",
  )
  crop
}

///|
test "GS-009 centered crop at Lab calibrations and two canvas parities" {
  let window : @frame.Window = {
    left_px: 528,
    top_px: 258,
    width_px: 384,
    height_px: 384,
  }
  for reference_px in [428.0, 856.0] {
    let crop = gs009_check_crop(
      gs009_display(reference_px),
      1440,
      900,
      window,
      gs009_target,
      Nearest,
    )
    let i = 192 * 384 + 192
    assert_eq(crop.pixels.gray8[i].to_int(), 218)
    println(
      "calibration reference_px=\{reference_px} nearest center-right code=\{crop.pixels.gray8[i].to_int()}",
    )
  }
  let odd = gs009_check_crop(
    gs009_display(856),
    11,
    8,
    { left_px: 3, top_px: 2, width_px: 5, height_px: 4, },
    { ..gs009_target, direction_deg: 90, },
    Nearest,
  )
  assert_true(odd.pixels.samples[2 * 5 + 2].linear.value < 0.7)
  let centered = gs009_check_crop(
    gs009_display(856),
    13,
    11,
    { left_px: 4, top_px: 3, width_px: 5, height_px: 5, },
    gs009_target,
    Nearest,
  )
  assert_eq(centered.pixels.samples[12].linear.value, 0.7)
  assert_eq(centered.pixels.gray8[12].to_int(), 218)
}

///|
test "GS-009 whole-canvas window matches the retained full-frame API bit for bit" {
  let display = gs009_display(856)
  let background = @photometry.LinearLight::new(0.5)
  let target = { ..gs009_target, direction_deg: 33, phase_deg: 57, }
  for (width, height) in [(11, 8), (13, 11), (64, 48)] {
    let window : @frame.Window = {
      left_px: 0,
      top_px: 0,
      width_px: width,
      height_px: height,
    }
    for mode in [@frame.Nearest, @frame.Bayer4] {
      let full = @frame.generate_stimulus(
        display~,
        width_px=width,
        height_px=height,
        window~,
        target~,
        background~,
        mode~,
      )
      let crop = @frame.generate_local_stimulus(
        display~,
        canvas_width_px=width,
        canvas_height_px=height,
        window~,
        target~,
        background~,
        mode~,
      )
      assert_eq(crop.pixels.samples.length(), full.samples.length())
      assert_eq(crop.pixels.gray8.length(), full.gray8.length())
      for i in 0..<full.gray8.length() {
        assert_eq(
          crop.pixels.samples[i].linear.value.reinterpret_as_int64(),
          full.samples[i].linear.value.reinterpret_as_int64(),
        )
        assert_eq(
          crop.pixels.samples[i].srgb.value.reinterpret_as_int64(),
          full.samples[i].srgb.value.reinterpret_as_int64(),
        )
        assert_eq(crop.pixels.gray8[i], full.gray8[i])
      }
    }
  }
}

///|
test "GS-009 off-axis odd-even window and wrong crop coordinates" {
  let display = gs009_display(428)
  let window : @frame.Window = {
    left_px: 211,
    top_px: 7,
    width_px: 37,
    height_px: 24,
  }
  let target = { ..gs009_target, direction_deg: 33, phase_deg: 57, }
  let crop = gs009_check_crop(display, 255, 140, window, target, Bayer4)
  let background = @photometry.LinearLight::new(0.5)
  let small = @frame.generate_stimulus(
    display~,
    width_px=37,
    height_px=24,
    window={ ..window, left_px: 0, top_px: 0, },
    target~,
    background~,
    mode=Bayer4,
  )
  let mut recentered = 0
  let mut reset = 0
  let mut shifted = 0
  for r in 0..<24 {
    for c in 0..<37 {
      let i = r * 37 + c
      if small.samples[i].linear.value != crop.pixels.samples[i].linear.value {
        recentered += 1
      }
      let srgb = crop.pixels.samples[i].srgb
      if @quantization.gray8(srgb, mode=Bayer4(x=c, y=r)) !=
        crop.pixels.gray8[i] {
        reset += 1
      }
      if @quantization.gray8(
          srgb,
          mode=Bayer4(x=window.left_px + c + 1, y=window.top_px + r),
        ) !=
        crop.pixels.gray8[i] {
        shifted += 1
      }
    }
  }
  assert_true(recentered > 0 && reset > 0 && shifted > 0)
  println(
    "negative controls re-centered linear=\{recentered}, reset Bayer=\{reset}, one-column shift Bayer=\{shifted}",
  )
}

///|
test "GS-009 4K resource limits, legal edge, and full area above Int32" {
  let display = gs009_display(856)
  let background = @photometry.LinearLight::new(0.5)
  let tight : @frame.Window = {
    left_px: 1919,
    top_px: 1079,
    width_px: 2,
    height_px: 2,
  }
  let crop = @frame.generate_local_stimulus(
    display~,
    canvas_width_px=3840,
    canvas_height_px=2160,
    window=tight,
    target=gs009_target,
    background~,
    mode=Nearest,
  )
  assert_eq(crop.pixels.gray8.length(), 4)
  assert_eq(crop.pixels.samples.length(), 4)
  for i in 0..<4 {
    assert_eq(crop.pixels.gray8[i].to_int(), 218)
  }
  println("4K 2x2 codes=218,218,218,218 arrays=4,4")
  assert_eq(@frame.pixel_limit(), 4194304)
  try
    @frame.generate_stimulus(
      display~,
      width_px=3840,
      height_px=2160,
      window={ left_px: 1919, top_px: 1079, width_px: 2, height_px: 2, },
      target=gs009_target,
      background~,
      mode=Nearest,
    )
  catch {
    @frame.PixelLimit => ()
    err => raise err
  } noraise {
    _ => fail("full-frame API no longer checks the canvas area")
  }
  for
    (w, h, x, y, want) in [
      (2160, 2160, 3840, 2160, 4665600L),
      (65536, 65536, 65536, 65536, 4294967296L),
    ] {
    try
      @frame.generate_local_stimulus(
        display~,
        canvas_width_px=x,
        canvas_height_px=y,
        window={
          left_px: (x - w) / 2,
          top_px: (y - h) / 2,
          width_px: w,
          height_px: h,
        },
        target=gs009_target,
        background~,
        mode=Nearest,
      )
    catch {
      @frame.LocalPixelLimit(requested_pixels~, limit_pixels~) => {
        assert_eq(requested_pixels, want)
        assert_eq(limit_pixels, 4194304)
        println("crop request=\{requested_pixels} limit=\{limit_pixels}")
      }
      err => raise err
    } noraise {
      _ => fail("accepted oversized output")
    }
  }
  try
    @frame.generate_local_stimulus(
      display~,
      canvas_width_px=2147483647,
      canvas_height_px=2147483647,
      window={
        left_px: 0,
        top_px: 0,
        width_px: 2147483647,
        height_px: 2147483647,
      },
      target=gs009_target,
      background~,
      mode=Nearest,
    )
  catch {
    @frame.LocalPixelLimit(requested_pixels~, limit_pixels~) => {
      assert_eq(requested_pixels, 4611686014132420609L)
      assert_eq(limit_pixels, 4194304)
    }
    err => raise err
  } noraise {
    _ => fail("accepted maximal Int32 window area")
  }
  let edge = @frame.generate_local_stimulus(
    display~,
    canvas_width_px=2147483647,
    canvas_height_px=2147483647,
    window={
      left_px: 2147483646,
      top_px: 2147483646,
      width_px: 1,
      height_px: 1,
    },
    target=gs009_target,
    background~,
    mode=Bayer4,
  )
  assert_eq(edge.pixels.samples[0].linear.value, 0.7)
  println(
    "Int32 max canvas, lower-right 1x1 produces \{edge.pixels.gray8[0].to_int()}",
  )
}

///|
test "GS-009 bounds, sampling, and carrier errors retain their cause" {
  let background = @photometry.LinearLight::new(0.5)
  let valid : @frame.Window = {
    left_px: 0,
    top_px: 0,
    width_px: 5,
    height_px: 5,
  }
  let display = gs009_display(856)
  let make = (w, window, target) => {
    @frame.generate_local_stimulus(
      display~,
      canvas_width_px=w,
      canvas_height_px=5,
      window~,
      target~,
      background~,
      mode=Nearest,
    )
  }
  try make(0, valid, gs009_target) catch {
    @frame.Render(@frame.InvalidSize) => ()
    err => raise err
  } noraise {
    _ => fail("accepted zero canvas")
  }
  try make(5, { ..valid, width_px: 0, }, gs009_target) catch {
    @frame.Render(@frame.Geometry(@geometry.InvalidInput(_))) => ()
    err => raise err
  } noraise {
    _ => fail("accepted zero width")
  }
  try make(5, { ..valid, height_px: 0, }, gs009_target) catch {
    @frame.Render(@frame.Geometry(@geometry.InvalidInput(_))) => ()
    err => raise err
  } noraise {
    _ => fail("accepted zero height")
  }
  try make(5, { ..valid, left_px: -1, }, gs009_target) catch {
    @frame.Render(@frame.Geometry(@geometry.OutsideImage)) => ()
    err => raise err
  } noraise {
    _ => fail("accepted negative left edge")
  }
  try make(5, { ..valid, top_px: -1, }, gs009_target) catch {
    @frame.Render(@frame.Geometry(@geometry.OutsideImage)) => ()
    err => raise err
  } noraise {
    _ => fail("accepted negative top edge")
  }
  try
    make(
      2147483647,
      { ..valid, left_px: 2147483646, width_px: 2, },
      gs009_target,
    )
  catch {
    @frame.Render(@frame.Geometry(@geometry.OutsideImage)) => ()
    err => raise err
  } noraise {
    _ => fail("accepted oversized right endpoint")
  }
  try make(5, valid, { ..gs009_target, frequency_cpd: 0.0, }) catch {
    @frame.Render(@frame.Carrier(@gabor.InvalidFrequency)) => ()
    err => raise err
  } noraise {
    _ => fail("accepted invalid carrier")
  }
  for reference_px in [428.0, 856.0] {
    let d = gs009_display(reference_px)
    let limit = d.nyquist_cpd(min_px=-192, max_px=192)
    let bits = limit.reinterpret_as_int64()
    let window : @frame.Window = {
      left_px: 528,
      top_px: 258,
      width_px: 384,
      height_px: 384,
    }
    for (offset, should_pass) in [(-1L, true), (0L, false), (1L, false)] {
      let frequency = (bits + offset).reinterpret_as_double()
      let trial = { ..gs009_target, frequency_cpd: frequency, }
      try
        @frame.generate_local_stimulus(
          display=d,
          canvas_width_px=1440,
          canvas_height_px=900,
          window~,
          target=trial,
          background~,
          mode=Nearest,
        )
      catch {
        @frame.Render(
          @frame.SamplingX(@geometry.Undersampled(pixels_per_cycle~)),
        ) => {
          assert_false(should_pass)
          assert_eq(pixels_per_cycle, 2 * limit / frequency)
        }
        err => raise err
      } noraise {
        _ => assert_true(should_pass)
      }
    }
    let vertical_window : @frame.Window = {
      left_px: 718,
      top_px: 258,
      width_px: 384,
      height_px: 384,
    }
    for (offset, should_pass) in [(-1L, true), (0L, false), (1L, false)] {
      let frequency = (bits + offset).reinterpret_as_double()
      let trial = {
        ..gs009_target,
        direction_deg: 90,
        frequency_cpd: frequency,
      }
      try
        @frame.generate_local_stimulus(
          display=d,
          canvas_width_px=1440,
          canvas_height_px=900,
          window=vertical_window,
          target=trial,
          background~,
          mode=Nearest,
        )
      catch {
        @frame.Render(
          @frame.SamplingY(@geometry.Undersampled(pixels_per_cycle~)),
        ) => {
          assert_false(should_pass)
          assert_eq(pixels_per_cycle, 2 * limit / frequency)
        }
        err => raise err
      } noraise {
        _ => assert_true(should_pass)
      }
    }
    println(
      "reference=\{reference_px} horizontal limit=\{limit}; predecessor pass, equality and successor SamplingX",
    )
  }
}
