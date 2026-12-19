///|
/// Pixel-aligned window, from top left (+right, +down). Its midpoint is the
/// target. Positive extents may touch but must not cross the frame edges.
pub(all) struct Window {
  left_px : Int32
  top_px : Int32
  width_px : Int32
  height_px : Int32
}

///|
/// Unchecked inputs for one carrier. Positive finite cpd and angular sigmas;
/// finite frequency-vector direction (CCW from right) and additive phase in
/// degrees. Michelson contrast in [0,1]. Validated by generate_stimulus.
pub(all) struct Target {
  frequency_cpd : Double
  sigma_u_deg : Double
  sigma_v_deg : Double
  direction_deg : Double
  phase_deg : Double
  contrast : Double
}

///|
/// Round half up or use the global top-left 4x4 Bayer lattice.
pub(all) enum Mode {
  Nearest
  Bayer4
}

///|
/// Failed input or rendering stage. Sampling errors identify the buffer axis.
pub(all) suberror FrameError {
  InvalidSize
  AreaOverflow
  PixelLimit
  Geometry(@geometry.GeometryError)
  SamplingX(@geometry.GeometryError)
  SamplingY(@geometry.GeometryError)
  Carrier(@gabor.GaborError)
  Encoding(@photometry.PhotometryError)
  Quantization(@quantization.QuantizationError)
}

///|
/// Pre-quantization relative linear light and encoded sRGB, both in [0,1].
pub struct Sample {
  linear : @photometry.LinearLight
  srgb : @photometry.Srgb
}

///|
/// Immutable top-left row-major samples and one gray byte per pixel, no padding.
pub struct Frame {
  width_px : Int32
  height_px : Int32
  samples : ReadOnlyArray[Sample]
  gray8 : Bytes
}

///|
/// Render one window on a checked linear background. Positive buffer dimensions,
/// at most 4,194,304 pixels. Reject invalid geometry, undersampling and failed
/// light/encoding calculations without clipping or returning partial results.
declare pub fn generate_stimulus(
  display~ : @geometry.Display,
  width_px~ : Int32,
  height_px~ : Int32,
  window~ : Window,
  target~ : Target,
  background~ : @photometry.LinearLight,
  mode~ : Mode,
) -> Frame raise FrameError
