///|
/// Version identifier for the crowding array protocol definitions.
pub let algorithm_version : String = "crowding-letter-array-v1"

///|
/// Nominal Michelson contrast definition used by the crowding array. The
/// uniform background is the maximum and only the letters are darkened.
pub let contrast_definition : String = "Lmin = L0 * (1 - contrast) / (1 + contrast)"

///|
/// Deterministic opening schedule for consecutive trial ids. Ids 1, 2, 3 and
/// 0 (modulo 4) select Right, Down, Left and Up. Negative ids wrap into the
/// same cycle.
pub fn opening_for_trial(trial_id~ : Int32) -> @tumbling_e.Opening {
  let index = (trial_id % 4 + 4) % 4
  match index {
    1 => @tumbling_e.Right
    2 => @tumbling_e.Down
    3 => @tumbling_e.Left
    _ => @tumbling_e.Up
  }
}

///|
/// Validation and rendering failures. `Clipped` means the centered square
/// array support does not fit the canvas. `PixelLimit` compares the window's
/// row-major pixel count with `frame.pixel_limit()`.
pub(all) suberror CrowdingError {
  InvalidLetterSize
  InvalidGapRatio
  InvalidGridSize
  InvalidContrast
  Clipped
  PixelLimit(requested_pixels~ : Int64, limit_pixels~ : Int32)
  Geometry(@geometry.GeometryError)
  Photometry(@photometry.PhotometryError)
  Quantization(@quantization.QuantizationError)
  Mask(@tumbling_e.MaskError)
}

///|
/// A centered square array of `grid_n` by `grid_n` Tumbling E letters. All
/// letters share one opening and one letter edge length. Centers are spaced
/// by `letter_size_deg * gap_ratio`, leaving an edge gap of
/// `letter_size_deg * (gap_ratio - 1)`. `grid_n` is odd so exactly one cell
/// is central. `contrast` is the nominal Michelson contrast between the
/// uniform background (maximum) and the letters (minimum):
/// `Lmin = L0 * (1 - contrast) / (1 + contrast)`.
pub struct Condition {
  opening : @tumbling_e.Opening
  letter_size_deg : Double
  gap_ratio : Double
  grid_n : Int32
  contrast : Double
}

///|
/// Validate and construct an array condition. Raises `InvalidLetterSize`
/// unless the edge length is finite and positive, `InvalidGapRatio` unless
/// the center spacing ratio is finite and strictly greater than one,
/// `InvalidGridSize` unless `grid_n` is a positive odd integer, and
/// `InvalidContrast` unless the contrast is finite within `[0, 1]`.
pub fn Condition::new(
  opening~ : @tumbling_e.Opening,
  letter_size_deg~ : Double,
  gap_ratio~ : Double,
  grid_n~ : Int32,
  contrast~ : Double,
) -> Condition raise CrowdingError {
  guard letter_size_deg.is_finite() && letter_size_deg > 0 else {
    raise InvalidLetterSize
  }
  guard gap_ratio.is_finite() && gap_ratio > 1 else { raise InvalidGapRatio }
  guard grid_n >= 1 && grid_n % 2 == 1 else { raise InvalidGridSize }
  guard contrast.is_finite() && contrast >= 0 && contrast <= 1 else {
    raise InvalidContrast
  }
  { opening, letter_size_deg, gap_ratio, grid_n, contrast, }
}

///|
/// Center-to-center spacing in degrees.
pub fn Condition::center_spacing_deg(self : Condition) -> Double {
  self.letter_size_deg * self.gap_ratio
}

///|
/// Clear edge-to-edge gap between neighboring letters in degrees.
pub fn Condition::edge_gap_deg(self : Condition) -> Double {
  self.center_spacing_deg() - self.letter_size_deg
}

///|
/// Half-extent of the centered square array in degrees: the outermost letter
/// center plus half a letter.
pub fn Condition::extent_deg(self : Condition) -> Double {
  let half_n = (self.grid_n - 1).to_double() / 2.0
  half_n * self.center_spacing_deg() + self.letter_size_deg / 2.0
}

///|
/// Letter linear light for this condition's contrast on `background`.
pub fn Condition::foreground_light(
  self : Condition,
  background~ : @photometry.LinearLight,
) -> @photometry.LinearLight raise CrowdingError {
  let light = background.value * (1.0 - self.contrast) / (1.0 + self.contrast)
  @photometry.LinearLight::new(light) catch {
    err => raise Photometry(err)
  }
}

///|
/// Buffer-pixel window containing the centered array. Uses the angular
/// half-extent of the outer letter edges, rounded outward, in global canvas
/// coordinates. Rejects canvases with non-positive dimensions, geometry
/// failures, or a window that crosses any canvas edge.
pub fn window(
  display~ : @geometry.Display,
  canvas_width_px~ : Int32,
  canvas_height_px~ : Int32,
  condition~ : Condition,
) -> @frame.Window raise CrowdingError {
  guard canvas_width_px > 0 && canvas_height_px > 0 else {
    raise Geometry(@geometry.InvalidInput("canvas"))
  }
  let radius = display.offset_px(position_deg=condition.extent_deg()) catch {
    err => raise Geometry(err)
  }
  let half_width = canvas_width_px.to_double() / 2
  let half_height = canvas_height_px.to_double() / 2
  let left = (half_width - radius).floor()
  let right = (half_width + radius).ceil()
  let top = (half_height - radius).floor()
  let bottom = (half_height + radius).ceil()
  guard left >= 0 &&
    top >= 0 &&
    right <= canvas_width_px.to_double() &&
    bottom <= canvas_height_px.to_double() else {
    raise Clipped
  }
  {
    left_px: left.to_int(),
    top_px: top.to_int(),
    width_px: right.to_int() - left.to_int(),
    height_px: bottom.to_int() - top.to_int(),
  }
}

///|
/// Two nearest-quantized row-major gray8 buffers for the same window. In
/// `absent` the center cell always shows the background while the outer
/// letters remain visible. In `present` the center letter is shown as well.
/// `background_gray8` and `foreground_gray8` are the single quantized levels
/// used in both buffers.
pub struct ArrayFrames {
  window : @frame.Window
  absent : Bytes
  present : Bytes
  background_gray8 : Byte
  foreground_gray8 : Byte
}

///|
/// Query one pixel center in global canvas coordinates. Converts the center
/// to signed angular coordinates on both axes, selects the nearest array
/// cell, and tests the letter square and its 5x5 Tumbling E cell. Returns
/// whether the pixel is a stroke and whether its cell is the central cell.
fn pixel_mask(
  display : @geometry.Display,
  condition : Condition,
  half_width : Double,
  half_height : Double,
  global_x : Double,
  global_y : Double,
) -> (Bool, Bool) raise CrowdingError {
  let x_deg = display.position_deg(offset_px=global_x - half_width) catch {
    err => raise Geometry(err)
  }
  let y_deg = display.position_deg(offset_px=half_height - global_y) catch {
    err => raise Geometry(err)
  }
  let spacing = condition.center_spacing_deg()
  let size = condition.letter_size_deg
  let ix = @double.round(x_deg / spacing).to_int()
  let iy = @double.round(y_deg / spacing).to_int()
  let offset = (condition.grid_n - 1) / 2
  let cell_col = ix + offset
  let cell_row = offset - iy
  guard cell_col >= 0 &&
    cell_col < condition.grid_n &&
    cell_row >= 0 &&
    cell_row < condition.grid_n else {
    return (false, false)
  }
  let local_x = x_deg - ix.to_double() * spacing
  let local_y = y_deg - iy.to_double() * spacing
  let half = size / 2.0
  guard local_x.abs() <= half && local_y.abs() <= half else {
    return (false, false)
  }
  let raw_col = ((local_x / size + 0.5) * 5.0).floor().to_int()
  let raw_row = ((0.5 - local_y / size) * 5.0).floor().to_int()
  let col5 = if raw_col < 0 { 0 } else if raw_col > 4 { 4 } else { raw_col }
  let row5 = if raw_row < 0 { 0 } else if raw_row > 4 { 4 } else { raw_row }
  let mask = condition.opening.foreground(row=row5, column=col5) catch {
    err => raise Mask(err)
  }
  let is_center = cell_row == offset && cell_col == offset
  (mask, is_center)
}

///|
/// Render the centered array window with the letter strokes at
/// `foreground_light` and all other pixels at `background`, encoded to sRGB
/// once and quantized with `Nearest`. Rejects invalid windows, canvas edge
/// clipping, windows above `frame.pixel_limit()`, geometry, mask, photometry
/// and quantization failures without returning partial buffers.
pub fn generate_frames(
  display~ : @geometry.Display,
  canvas_width_px~ : Int32,
  canvas_height_px~ : Int32,
  condition~ : Condition,
  background~ : @photometry.LinearLight,
) -> ArrayFrames raise CrowdingError {
  let window = window(display~, canvas_width_px~, canvas_height_px~, condition~)
  let requested = window.width_px.to_int64() * window.height_px.to_int64()
  let limit = @frame.pixel_limit()
  guard requested <= limit.to_int64() else {
    raise PixelLimit(requested_pixels=requested, limit_pixels=limit)
  }
  let count = requested.to_int()
  let background_srgb = background.encode() catch {
    err => raise Photometry(err)
  }
  let background_gray = @quantization.gray8(background_srgb, mode=Nearest) catch {
    err => raise Quantization(err)
  }
  let foreground_light = condition.foreground_light(background~)
  let foreground_srgb = foreground_light.encode() catch {
    err => raise Photometry(err)
  }
  let foreground_gray = @quantization.gray8(foreground_srgb, mode=Nearest) catch {
    err => raise Quantization(err)
  }
  let half_width = canvas_width_px.to_double() / 2
  let half_height = canvas_height_px.to_double() / 2
  let absent_rows = Array::makei(count, _ => background_gray)
  let present_rows = Array::makei(count, _ => background_gray)
  for row in 0..<window.height_px {
    for col in 0..<window.width_px {
      let global_x = window.left_px.to_double() + col.to_double() + 0.5
      let global_y = window.top_px.to_double() + row.to_double() + 0.5
      let (mask, is_center) = pixel_mask(
        display, condition, half_width, half_height, global_x, global_y,
      )
      if mask {
        let index = row * window.width_px + col
        present_rows[index] = foreground_gray
        if !is_center {
          absent_rows[index] = foreground_gray
        }
      }
    }
  }
  {
    window,
    absent: Bytes::from_iter(absent_rows.iter()),
    present: Bytes::from_iter(present_rows.iter()),
    background_gray8: background_gray,
    foreground_gray8: foreground_gray,
  }
}
