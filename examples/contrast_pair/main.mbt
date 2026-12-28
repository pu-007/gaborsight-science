///|
fn render(contrast : Double) -> @frame.LocalFrame raise {
  let display = @geometry.Display::new(
    reference_mm=85.6,
    reference_px=428,
    distance_mm=500,
  )
  let background = @photometry.Srgb::new(160.0 / 255.0).decode()
  // Archive level 4, size factor 1, clockwise 45° in screen coordinates.
  @frame.generate_local_stimulus(
    display~,
    canvas_width_px=321,
    canvas_height_px=241,
    window={ left_px: 70, top_px: 45, width_px: 181, height_px: 151, },
    target={
      frequency_cpd: 6.0,
      sigma_u_deg: 0.7,
      sigma_v_deg: 0.7,
      direction_deg: -45.0,
      phase_deg: 0.0,
      contrast,
    },
    background~,
    mode=Nearest,
  )
}

///|
fn dump(local_frame : @frame.LocalFrame) -> Unit {
  let frame = local_frame.pixels
  let { left_px, top_px, width_px, height_px, } = local_frame.window
  println("\{left_px} \{top_px} \{width_px} \{height_px}")
  for i in 0..<frame.samples.length() {
    let row = top_px + i / width_px
    let col = left_px + i % width_px
    let sample = frame.samples[i]
    println(
      "\{row} \{col} \{sample.linear.value} \{sample.srgb.value} \{frame.gray8[i].to_int()}",
    )
  }
}

///|
fn main {
  let pair = @photometry.ContrastPair::new(
    reference=0.4,
    relative_increment=0.6,
  )
  println("\{pair.low} \{pair.high}")
  let low = render(pair.low)
  let high = render(pair.high)
  for seed in [1L, 2147483646L] {
    let plan = @two_interval.State::new(seed).plan()
    let (high_first, high_second) = plan.target_flags()
    println("\{seed} \{high_first} \{high_second}")
    dump(if high_first { high } else { low })
    dump(if high_second { high } else { low })
  }
}
