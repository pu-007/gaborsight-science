///|
/// A contiguous target window using the coordinates of the original canvas.
pub struct LocalFrame {
  canvas_width_px : Int32
  canvas_height_px : Int32
  window : Window
  pixels : Frame
  background_srgb : @photometry.Srgb
}

///|
/// Resource failures refer to the allocated window, in buffer pixels.
pub(all) suberror LocalFrameError {
  LocalPixelLimit(requested_pixels~ : Int64, limit_pixels~ : Int32)
  Render(FrameError)
}

///|
/// Maximum number of output pixels in a frame or a local window.
pub fn pixel_limit() -> Int32 {
  4194304
}

///|
fn checked_local_area(window : Window) -> Int32 raise LocalFrameError {
  let requested_pixels = window.width_px.to_int64() *
    window.height_px.to_int64()
  let limit_pixels = pixel_limit()
  guard requested_pixels <= limit_pixels.to_int64() else {
    raise LocalPixelLimit(requested_pixels~, limit_pixels~)
  }
  requested_pixels.to_int()
}

///|
fn render_local_pixels(
  display : @geometry.Display,
  prepared : PreparedWindow,
  window : Window,
  count : Int32,
  mode : Mode,
) -> Frame raise FrameError {
  let width_px = window.width_px
  let height_px = window.height_px
  let axes = precompute_axes(
    display,
    prepared,
    window.left_px,
    window.top_px,
    width_px,
    height_px,
  )
  let samples : ReadOnlyArray[Sample] = match axes {
    Some((xs, ys)) =>
      ReadOnlyArray::makei(count, index => {
        let (row, column) = pixel_at(index, width_px)
        let x_deg = xs[column]
        let y_deg = ys[row]
        let light = prepared.carrier.sample(x_deg~, y_deg~) catch {
          err => raise Carrier(err)
        }
        encode_sample(light)
      })
    None =>
      ReadOnlyArray::makei(count, index => {
        let (row, column) = pixel_at(index, width_px)
        let canvas_row = window.top_px + row
        let canvas_column = window.left_px + column
        encode_sample(sample_at(display, prepared, canvas_row, canvas_column))
      })
  }
  let gray8 = Bytes::makei(count, index => {
    let (row, column) = pixel_at(index, width_px)
    encode_byte(
      samples[index].srgb,
      mode,
      window.top_px + row,
      window.left_px + column,
    )
  })
  { width_px, height_px, samples, gray8, }
}

///|
// Validate integer containment before forming a global pixel coordinate.
fn checked_output_window(
  canvas_width_px : Int32,
  canvas_height_px : Int32,
  window : Window,
) -> Int32 raise LocalFrameError {
  guard canvas_width_px > 0 && canvas_height_px > 0 else {
    raise Render(InvalidSize)
  }
  guard window.width_px > 0 else {
    raise Render(Geometry(@geometry.InvalidInput("width_px")))
  }
  guard window.height_px > 0 else {
    raise Render(Geometry(@geometry.InvalidInput("height_px")))
  }
  guard window.left_px >= 0 &&
    window.top_px >= 0 &&
    window.left_px <= canvas_width_px - window.width_px &&
    window.top_px <= canvas_height_px - window.height_px else {
    raise Render(Geometry(@geometry.OutsideImage))
  }
  checked_local_area(window)
}

///|
/// Render one target window with pixel centers and Bayer phase on the original
/// canvas. Only window-width by window-height samples and gray bytes are
/// allocated. Window and canvas sizes and positions are buffer pixels.
/// Returns no partial frame when validation or rendering fails.
pub fn generate_local_stimulus(
  display~ : @geometry.Display,
  canvas_width_px~ : Int32,
  canvas_height_px~ : Int32,
  window~ : Window,
  target~ : Target,
  background~ : @photometry.LinearLight,
  mode~ : Mode,
) -> LocalFrame raise LocalFrameError {
  let count = checked_output_window(canvas_width_px, canvas_height_px, window)
  let prepared = prepare_window(
    display, canvas_width_px, canvas_height_px, window, target, background,
  ) catch {
    err => raise Render(err)
  }
  let pixels = render_local_pixels(display, prepared, window, count, mode) catch {
    err => raise Render(err)
  }
  let background_srgb = background.encode() catch {
    err => raise Render(Encoding(err))
  }
  { canvas_width_px, canvas_height_px, window, pixels, background_srgb, }
}
