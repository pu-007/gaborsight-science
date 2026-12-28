///|
let canvas_width = 181

///|
let canvas_height = 81

///|
let carrier : @frame.Target = {
  frequency_cpd: 6,
  sigma_u_deg: 0.2,
  sigma_v_deg: 0.5,
  direction_deg: 0,
  phase_deg: 0,
  contrast: 0.4,
}

///|
fn patch(
  display : @geometry.Display,
  x_deg : Double,
  y_deg : Double,
  target : @frame.Target,
) -> @frame.PlacedTarget raise {
  // Align the support to pixels while keeping the carrier centre at the
  // requested angle. This synthetic case uses explicit finite supports.
  let dx = display.offset_px(position_deg=x_deg).round().to_int()
  let dy = display.offset_px(position_deg=y_deg).round().to_int()
  {
    x_deg,
    y_deg,
    target,
    window: { left_px: 70 + dx, top_px: 1 - dy, width_px: 41, height_px: 79, },
  }
}

///|
fn dump(name : String, left : Int32, top : Int32, frame : @frame.Frame) -> Unit {
  println("\{name} \{left} \{top} \{frame.width_px} \{frame.height_px}")
  for i in 0..<frame.samples.length() {
    let row = top + i / frame.width_px
    let column = left + i % frame.width_px
    let sample = frame.samples[i]
    println(
      "\{row} \{column} \{sample.linear.value} \{sample.srgb.value} \{frame.gray8[i].to_int()}",
    )
  }
}

///|
fn triplet(
  display : @geometry.Display,
  background : @photometry.LinearLight,
  name : String,
  spacing : @science.Spacing,
  center_contrast : Double,
  plan : @two_interval.Plan,
) -> Unit raise {
  let separation = spacing.degrees(
    frequency_cpd=carrier.frequency_cpd,
    sigma_deg=carrier.sigma_u_deg,
  )
  let left = patch(display, -separation, 0, carrier)
  let right = patch(display, separation, 0, carrier)
  let center = patch(display, 0, 0, { ..carrier, contrast: center_contrast, })
  let absent : ReadOnlyArray[@frame.PlacedTarget] = [left, right]
  let present : ReadOnlyArray[@frame.PlacedTarget] = [left, right, center]
  let output : @frame.Window = {
    left_px: 39,
    top_px: 1,
    width_px: 103,
    height_px: 79,
  }
  let (first, second) = plan.target_flags()
  for i, has_center in [first, second] {
    let targets = if has_center { present } else { absent }
    let interval = i + 1
    let full = @frame.generate_layout(
      display~,
      width_px=canvas_width,
      height_px=canvas_height,
      targets~,
      background~,
      mode=Bayer4,
    )
    let crop = @frame.generate_local_layout(
      display~,
      canvas_width_px=canvas_width,
      canvas_height_px=canvas_height,
      window=output,
      targets~,
      background~,
      mode=Bayer4,
    )
    dump("\{name}_\{interval}_full", 0, 0, full)
    dump(
      "\{name}_\{interval}_crop",
      crop.window.left_px,
      crop.window.top_px,
      crop.pixels,
    )
  }
}

///|
fn main {
  let display = try! @geometry.Display::new(
    reference_mm=85.6,
    reference_px=428,
    distance_mm=500,
  )
  let background = try! @photometry.LinearLight::new(0.5)
  let first = (try! @two_interval.State::new(1L)).plan()
  let second = (try! @two_interval.State::new(2147483646L)).plan()
  try! triplet(display, background, "wide_first", Sigmas(3), 0.4, first)
  try! triplet(display, background, "wide_second", Sigmas(3), 0.4, second)
  try! triplet(display, background, "strong_first", Sigmas(3), 0.6, first)
  try! triplet(display, background, "close_first", Wavelengths(3), 0.4, first)
  let center = try! patch(display, 0, 0, carrier)
  for i, targets in [([center] : ReadOnlyArray[@frame.PlacedTarget]), []] {
    let full = try! @frame.generate_layout(
      display~,
      width_px=canvas_width,
      height_px=canvas_height,
      targets~,
      background~,
      mode=Nearest,
    )
    dump(if i == 0 { "single" } else { "blank" }, 0, 0, full)
  }
  let elevated = try! patch(display, -0.28, 0.20, {
    ..carrier,
    direction_deg: 33,
    phase_deg: 57,
    contrast: 0.3,
  })
  // Use a smaller explicit support for this off-axis patch.
  let elevated = {
    ..elevated,
    window: { ..elevated.window, top_px: 12, height_px: 37, },
  }
  let full = try! @frame.generate_layout(
    display~,
    width_px=canvas_width,
    height_px=canvas_height,
    targets=[elevated, center],
    background~,
    mode=Bayer4,
  )
  dump("oblique", 0, 0, full)
}
