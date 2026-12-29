///|
let canvas_width = 201

///|
let canvas_height = 201

///|
let background_light = 0.5

///|
fn direction_name(direction : @moving_gabor.Direction) -> String {
  match direction {
    Left => "left"
    Right => "right"
    Up => "up"
    Down => "down"
  }
}

///|
fn emit(
  name : String,
  direction : @moving_gabor.Direction,
  shift_deg : Double,
) -> Unit raise {
  let display = @geometry.Display::new(
    reference_mm=85.6,
    reference_px=428,
    distance_mm=500,
  )
  let condition = @moving_gabor.Condition::new(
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
  let background = @photometry.LinearLight::new(background_light)
  let frame = @moving_gabor.generate_local_frame(
    display~,
    canvas_width_px=canvas_width,
    canvas_height_px=canvas_height,
    condition~,
    background~,
    mode=Nearest,
  )
  let { left_px, top_px, width_px, height_px, } = frame.window
  let carrier = condition.target()
  println(
    "\{name} \{canvas_width} \{canvas_height} \{left_px} \{top_px} \{width_px} \{height_px} \{direction_name(direction)} \{shift_deg} \{condition.gap_deg} \{condition.support_radius_deg} \{carrier.frequency_cpd} \{carrier.sigma_u_deg} \{carrier.sigma_v_deg} \{carrier.contrast} \{carrier.phase_deg} \{carrier.direction_deg} \{background_light}",
  )
  let pixels = frame.pixels
  for index in 0..<pixels.samples.length() {
    let row = top_px + index / width_px
    let column = left_px + index % width_px
    let sample = pixels.samples[index]
    println(
      "\{row} \{column} \{sample.linear.value} \{sample.srgb.value} \{pixels.gray8[index].to_int()}",
    )
  }
}

///|
fn main {
  try! emit("left_08", @moving_gabor.Left, 0.8)
  try! emit("right_15", @moving_gabor.Right, 1.5)
  try! emit("up_10", @moving_gabor.Up, 1.0)
  try! emit("down_12", @moving_gabor.Down, 1.2)
}
