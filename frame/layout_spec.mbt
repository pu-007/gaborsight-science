///|
/// One Gabor with its centre on the canvas in angular coordinates. Both
/// angles are in (-90, 90) degrees relative to the canvas centre, +x right,
/// +y up. The sampling window is an explicit half-open rectangle in buffer
/// pixels. It must fit the canvas and contain the centre in its interior.
pub(all) struct PlacedTarget {
  x_deg : Double
  y_deg : Double
  window : Window
  target : Target
}

///|
/// Output errors retain the single-frame cause. Placement identifies the
/// zero-based input index. CompositeLight identifies a global row and column.
pub(all) suberror LayoutError {
  Output(LocalFrameError)
  Placement(index~ : Int32, cause~ : FrameError)
  CompositeLight(
    row~ : Int32,
    column~ : Int32,
    cause~ : @photometry.PhotometryError,
  )
}

///|
/// Render a row-major full canvas in buffer pixels with one shared linear
/// background. An empty layout renders only the background. At each pixel
/// sum the signed Gabor modulations inside their windows before encoding and
/// quantizing once. Overlap terms are accumulated in input order. Reject
/// invalid placements, insufficient sampling, light
/// outside [0,1], positive light rounded to zero, or excessive output area.
declare pub fn generate_layout(
  display~ : @geometry.Display,
  width_px~ : Int32,
  height_px~ : Int32,
  targets~ : ReadOnlyArray[PlacedTarget],
  background~ : @photometry.LinearLight,
  mode~ : Mode,
) -> Frame raise LayoutError

///|
/// Render only the requested positive, in-bounds buffer-pixel window. Use
/// global canvas geometry and quantization phase. Validate every placement
/// and its full sampling window, then check light only for emitted pixels.
/// Use a window that contains all stimulus windows to fill the rest of the
/// canvas with background. Failures return no partial frame.
declare pub fn generate_local_layout(
  display~ : @geometry.Display,
  canvas_width_px~ : Int32,
  canvas_height_px~ : Int32,
  window~ : Window,
  targets~ : ReadOnlyArray[PlacedTarget],
  background~ : @photometry.LinearLight,
  mode~ : Mode,
) -> LocalFrame raise LayoutError
