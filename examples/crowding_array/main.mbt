///|
let canvas_width = 321

///|
let canvas_height = 321

///|
let background_light = 0.5

///|
let letter_size_deg = 0.75

///|
let gap_ratio = 1.7

///|
let grid_n = 5

///|
fn opening_name(opening : @tumbling_e.Opening) -> String {
  match opening {
    Right => "right"
    Down => "down"
    Left => "left"
    Up => "up"
  }
}

///|
fn hex_nibble(value : Int32) -> Char raise {
  let code = if value < 10 {
    '0'.to_int() + value
  } else {
    'a'.to_int() + value - 10
  }
  match code.to_char() {
    Some(character) => character
    None => fail("invalid hex nibble")
  }
}

///|
fn hex(bytes : Bytes) -> String raise {
  let builder = StringBuilder()
  for byte in bytes {
    let value = byte.to_int()
    builder.write_char(hex_nibble(value / 16))
    builder.write_char(hex_nibble(value % 16))
  }
  builder.to_string()
}

///|
fn emit(
  name : String,
  opening : @tumbling_e.Opening,
  contrast : Double,
) -> Unit raise {
  let display = @geometry.Display::new(
    reference_mm=85.6,
    reference_px=428,
    distance_mm=500,
  )
  let condition = @crowding.Condition::new(
    opening~,
    letter_size_deg~,
    gap_ratio~,
    grid_n~,
    contrast~,
  )
  let background = @photometry.LinearLight::new(background_light)
  let frames = @crowding.generate_frames(
    display~,
    canvas_width_px=canvas_width,
    canvas_height_px=canvas_height,
    condition~,
    background~,
  )
  let { left_px, top_px, width_px, height_px, } = frames.window
  println(
    "\{name} \{opening_name(opening)} \{contrast} \{letter_size_deg} \{gap_ratio} \{grid_n} \{background_light} \{canvas_width} \{canvas_height} \{left_px} \{top_px} \{width_px} \{height_px} \{frames.background_gray8.to_int()} \{frames.foreground_gray8.to_int()}",
  )
  println(hex(frames.absent))
  println(hex(frames.present))
}

///|
fn main {
  try! emit("right_05", @tumbling_e.Right, 0.5)
  try! emit("down_01", @tumbling_e.Down, 0.1)
  try! emit("left_09", @tumbling_e.Left, 0.9)
}
