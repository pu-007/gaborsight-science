///|
fn emit(
  name : String,
  width : Int32,
  height : Int32,
  window : @frame.Window,
  target : @frame.Target,
  mode : @frame.Mode,
  light~ : Double = 0.5,
) -> Unit raise {
  let scale_px = 5100.0
  let display = @geometry.Display::new(
    reference_mm=600,
    reference_px=scale_px,
    distance_mm=600,
  )
  let frame = @frame.generate_stimulus(
    display~,
    width_px=width,
    height_px=height,
    window~,
    target~,
    background=@photometry.LinearLight::new(light),
    mode~,
  )
  let mode_name = match mode {
    Nearest => "nearest"
    Bayer4 => "bayer4"
  }
  let bounds = "\{window.left_px} \{window.top_px} \{window.width_px} \{window.height_px}"
  let wave = "\{target.frequency_cpd} \{target.direction_deg} \{target.phase_deg}"
  let sigmas = "\{target.sigma_u_deg} \{target.sigma_v_deg}"
  println(
    "\{name} \{width} \{height} \{scale_px} \{bounds} \{light} \{target.contrast} \{wave} \{sigmas} \{mode_name}",
  )
  for index in 0..<frame.gray8.length() {
    let sample = frame.samples[index]
    println(
      "\{index / width} \{index % width} \{sample.linear.value} \{sample.srgb.value} \{frame.gray8[index].to_int()}",
    )
  }
}

///|
fn main {
  println(
    "name width_px height_px scale_px left_px top_px span_x_px span_y_px background contrast frequency_cpd direction_deg phase_deg sigma_u_deg sigma_v_deg mode",
  )
  println("row column linear srgb gray8")
  let full : @frame.Window = {
    left_px: 0,
    top_px: 0,
    width_px: 5,
    height_px: 5,
  }
  let center : @frame.Target = {
    frequency_cpd: 2,
    direction_deg: 0,
    phase_deg: 0,
    sigma_u_deg: 0.25,
    sigma_v_deg: 0.5,
    contrast: 0.4,
  }
  let flat = { ..center, contrast: 0, }
  emit("center", 5, 5, full, center, Nearest)
  emit("flat", 5, 5, full, flat, Nearest)
  emit("dither", 5, 5, full, flat, Bayer4)
  emit("near_half", 5, 5, full, flat, Nearest, light=1.0 / 510 / 12.92)
  emit("rank_tie", 5, 5, full, flat, Bayer4, light=1.0 / 32 / 12.92)
  let tilted = { ..center, direction_deg: 33, phase_deg: 57, }
  emit(
    "small",
    12,
    8,
    { left_px: 3, top_px: 1, width_px: 8, height_px: 6, },
    tilted,
    Bayer4,
  )
  let patch = {
    ..tilted,
    frequency_cpd: 4.5,
    sigma_u_deg: 0.24,
    sigma_v_deg: 0.33,
    contrast: 0.82,
  }
  emit(
    "oblique",
    240,
    176,
    { left_px: 69, top_px: 11, width_px: 162, height_px: 140, },
    patch,
    Bayer4,
  )
}
