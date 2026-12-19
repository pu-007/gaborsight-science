///|
fn display() -> @geometry.Display raise {
  @geometry.Display::new(reference_mm=100, reference_px=850, distance_mm=600)
}

///|
let centered : @frame.Window = {
  left_px: 0,
  top_px: 0,
  width_px: 5,
  height_px: 5,
}

///|
let carrier : @frame.Target = {
  frequency_cpd: 2,
  sigma_u_deg: 0.25,
  sigma_v_deg: 0.5,
  direction_deg: 0,
  phase_deg: 0,
  contrast: 0.4,
}

///|
fn render(
  width~ : Int32 = 5,
  height~ : Int32 = 5,
  window~ : @frame.Window = centered,
  target~ : @frame.Target = carrier,
  light~ : Double = 0.5,
  mode~ : @frame.Mode = Nearest,
) -> @frame.Frame raise {
  @frame.generate_stimulus(
    display=display(),
    width_px=width,
    height_px=height,
    window~,
    target~,
    background=@photometry.LinearLight::new(light),
    mode~,
  )
}

///|
test "center at index 12 is 0.7 linear and 218 after one sRGB transfer" {
  let frame = render()
  assert_eq(frame.width_px, 5)
  assert_eq(frame.height_px, 5)
  assert_eq(frame.gray8.length(), 25)
  assert_eq(frame.samples.length(), 25)
  assert_eq(frame.samples[12].linear.value, 0.7)
  assert_eq(frame.gray8[12].to_int(), 218)
}

///|
test "zero contrast is flat only before dithering" {
  let target = { ..carrier, contrast: 0, }
  let plain = render(target~)
  let bayer = render(target~, mode=Bayer4)
  for index in 0..<25 {
    assert_eq(plain.samples[index].linear.value, 0.5)
    assert_eq(bayer.samples[index].linear.value, 0.5)
    assert_eq(plain.gray8[index].to_int(), 188)
    let expected = if (index / 5 + index % 5) % 2 == 0 { 188 } else { 187 }
    assert_eq(bayer.gray8[index].to_int(), expected)
  }
}

///|
test "encoded low side of half-step and exact Bayer rank 15 tie" {
  let target = { ..carrier, contrast: 0, }
  let near_half = render(target~, light=1.0 / 510 / 12.92)
  assert_eq(near_half.samples[0].srgb.value, 1.0 / 510)
  assert_eq(near_half.gray8[0].to_int(), 0)
  let tie = render(target~, light=1.0 / 32 / 12.92, mode=Bayer4)
  assert_eq(tie.samples[15].srgb.value, 1.0 / 32)
  assert_eq(tie.gray8[15].to_int(), 8)
}

///|
test "invalid carrier and unrepresentable Gaussian tails keep their causes" {
  try render(target={ ..carrier, frequency_cpd: 0, }) catch {
    @frame.Carrier(@gabor.InvalidFrequency) => ()
    err => raise err
  } noraise {
    _ => fail("zero frequency")
  }
  try render(target={ ..carrier, sigma_u_deg: 0.00001, }) catch {
    @frame.Carrier(@gabor.Unrepresentable) => ()
    err => raise err
  } noraise {
    _ => fail("silently dropped Gaussian tails")
  }
}

///|
test "off-axis complex rotation reference, absolute linear tolerance 1e-12" {
  let frame = render(
    width=12,
    height=8,
    window={ left_px: 3, top_px: 1, width_px: 8, height_px: 6, },
    target={ ..carrier, direction_deg: 33, phase_deg: 57, },
    mode=Bayer4,
  )
  for
    (row, column, linear, code) in [
      (1, 3, 0.6422767836776544, 210),
      (2, 6, 0.599270850243179, 204),
      (5, 8, 0.5981533870727803, 203),
      (6, 10, 0.5688376340436053, 199),
      (7, 10, 0.5, 187),
      (0, 0, 0.5, 188),
    ] {
    let index = row * 12 + column
    assert_true((frame.samples[index].linear.value - linear).abs() <= 1.0e-12)
    assert_eq(frame.gray8[index].to_int(), code)
  }
}

///|
test "white peak fails even after valid background pixels" {
  try
    render(light=1, window={ left_px: 4, top_px: 4, width_px: 1, height_px: 1, })
  catch {
    @frame.Carrier(@gabor.Photometry(@photometry.OutOfRange)) => ()
    err => raise err
  } noraise {
    _ => fail("returned a clipped or partial frame")
  }
}

///|
test "reject nonpositive, wrapping and over-budget areas before allocation" {
  for (width, height) in [(0, 1), (1, -1), (-1, -1)] {
    try render(width~, height~) catch {
      @frame.InvalidSize => ()
      err => raise err
    } noraise {
      _ => fail("invalid frame size")
    }
  }
  try render(width=65536, height=65536) catch {
    @frame.AreaOverflow => ()
    err => raise err
  } noraise {
    _ => fail("wrapping pixel count")
  }
  try render(width=4194305, height=1) catch {
    @frame.PixelLimit => ()
    err => raise err
  } noraise {
    _ => fail("excess pixel count")
  }
}

///|
test "window outside any edge is not clipped, including Int32 overflow" {
  for
    window in [
      { ..centered, left_px: -1, },
      { ..centered, top_px: -1, },
      { ..centered, left_px: 1, },
      { ..centered, top_px: 1, },
      { ..centered, left_px: 2147483647, },
      { ..centered, top_px: 2147483647, },
    ] {
    try render(window~) catch {
      @frame.Geometry(@geometry.OutsideImage) => ()
      err => raise err
    } noraise {
      _ => fail("crossed frame edge")
    }
  }
  try render(window={ ..centered, width_px: 0, }) catch {
    @frame.Geometry(@geometry.InvalidInput(_)) => ()
    err => raise err
  } noraise {
    _ => fail("empty window")
  }
}

///|
test "one bright pixel visits every row-major slot including the last byte" {
  for (width, height) in [(1, 1), (1, 5), (7, 1), (3, 2), (2, 3)] {
    let mut expected_index = 0
    for row in 0..<height {
      for column in 0..<width {
        let frame = render(width~, height~, window={
          left_px: column,
          top_px: row,
          width_px: 1,
          height_px: 1,
        })
        assert_eq(frame.gray8.length(), width * height)
        assert_eq(frame.samples.length(), frame.gray8.length())
        for index in 0..<frame.gray8.length() {
          let bright = index == expected_index
          assert_eq(frame.gray8[index].to_int(), if bright { 218 } else { 188 })
          assert_eq(
            frame.samples[index].linear.value,
            if bright {
              0.7
            } else {
              0.5
            },
          )
        }
        expected_index += 1
      }
    }
  }
}
