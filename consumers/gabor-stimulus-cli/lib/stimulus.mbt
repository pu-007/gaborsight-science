///|
/// User-facing configuration error for the stimulus CLI. Every message is
/// written to be shown directly on standard error with a non-zero exit code.
pub(all) suberror CliError {
  InvalidArgument(String)
}

///|
pub fn error_message(err : CliError) -> String {
  match err {
    InvalidArgument(message) => message
  }
}

///|
pub fn CliError::message(self : CliError) -> String {
  error_message(self)
}

///|
pub(all) enum QuantizeMode {
  Nearest
  Bayer4
}

///|
pub fn QuantizeMode::name(self : QuantizeMode) -> String {
  match self {
    Nearest => "nearest"
    Bayer4 => "bayer4"
  }
}

///|
pub fn parse_quantize_mode(text : String) -> QuantizeMode raise CliError {
  let lowered = text.to_lower()
  if lowered == "nearest" {
    Nearest
  } else if lowered == "bayer4" || lowered == "bayer" {
    Bayer4
  } else {
    raise InvalidArgument(
      "unknown quantization mode '\{text}' (expected nearest or bayer4)",
    )
  }
}

///|
pub(all) enum ImageFormat {
  Pgm
  Gray8
}

///|
pub fn ImageFormat::name(self : ImageFormat) -> String {
  match self {
    Pgm => "pgm"
    Gray8 => "gray8"
  }
}

///|
pub fn ImageFormat::extension(self : ImageFormat) -> String {
  match self {
    Pgm => ".pgm"
    Gray8 => ".gray8"
  }
}

///|
pub fn parse_image_format(text : String) -> ImageFormat raise CliError {
  let lowered = text.to_lower()
  if lowered == "pgm" {
    Pgm
  } else if lowered == "gray8" || lowered == "raw" {
    Gray8
  } else {
    raise InvalidArgument(
      "unknown output format '\{text}' (expected pgm or gray8)",
    )
  }
}

///|
pub(all) struct DisplaySpec {
  reference_mm : Double
  reference_px : Double
  distance_mm : Double
}

///|
pub fn DisplaySpec::default() -> DisplaySpec {
  { reference_mm: 600.0, reference_px: 5100.0, distance_mm: 600.0, }
}

///|
pub(all) struct TargetSpec {
  frequency_cpd : Double
  sigma_u_deg : Double
  sigma_v_deg : Double
  direction_deg : Double
  phase_deg : Double
  contrast : Double
  x_deg : Double
  y_deg : Double
}

///|
pub fn TargetSpec::default() -> TargetSpec {
  {
    frequency_cpd: 2.0,
    sigma_u_deg: 0.25,
    sigma_v_deg: 0.5,
    direction_deg: 0.0,
    phase_deg: 0.0,
    contrast: 0.4,
    x_deg: 0.0,
    y_deg: 0.0,
  }
}

///|
pub(all) struct RenderSpec {
  width_px : Int32
  height_px : Int32
  background : Double
  mode : QuantizeMode
  format : ImageFormat
  display : DisplaySpec
  targets : Array[TargetSpec]
}

///|
pub fn RenderSpec::default() -> RenderSpec {
  {
    width_px: 256,
    height_px: 256,
    background: 0.5,
    mode: Nearest,
    format: Pgm,
    display: DisplaySpec::default(),
    targets: [TargetSpec::default()],
  }
}

///|
fn require_finite(name : String, value : Double) -> Unit raise CliError {
  if !value.is_finite() {
    raise InvalidArgument("\{name} must be a finite number, got \{value}")
  }
}

///|
fn require_positive(name : String, value : Double) -> Unit raise CliError {
  require_finite(name, value)
  if value <= 0.0 {
    raise InvalidArgument("\{name} must be greater than 0, got \{value}")
  }
}

///|
fn require_contrast(name : String, value : Double) -> Unit raise CliError {
  require_finite(name, value)
  if value < 0.0 || value > 1.0 {
    raise InvalidArgument("\{name} must lie in [0, 1], got \{value}")
  }
}

///|
fn require_position(name : String, value : Double) -> Unit raise CliError {
  require_finite(name, value)
  if value.abs() >= 90.0 {
    raise InvalidArgument(
      "\{name} must lie strictly between -90 and 90, got \{value}",
    )
  }
}

///|
pub fn validate_display(display : DisplaySpec) -> Unit raise CliError {
  require_positive("reference_mm", display.reference_mm)
  require_positive("reference_px", display.reference_px)
  require_positive("distance_mm", display.distance_mm)
}

///|
pub fn validate_target(target : TargetSpec) -> Unit raise CliError {
  require_positive("frequency_cpd", target.frequency_cpd)
  require_positive("sigma_u_deg", target.sigma_u_deg)
  require_positive("sigma_v_deg", target.sigma_v_deg)
  require_finite("direction_deg", target.direction_deg)
  require_finite("phase_deg", target.phase_deg)
  require_contrast("contrast", target.contrast)
  require_position("x_deg", target.x_deg)
  require_position("y_deg", target.y_deg)
}

///|
pub fn validate_render_spec(spec : RenderSpec) -> Unit raise CliError {
  if spec.width_px <= 0 {
    raise InvalidArgument("width_px must be positive, got \{spec.width_px}")
  }
  if spec.height_px <= 0 {
    raise InvalidArgument("height_px must be positive, got \{spec.height_px}")
  }
  let area = spec.width_px.to_int64() * spec.height_px.to_int64()
  let limit = @frame.pixel_limit().to_int64()
  if area > limit {
    raise InvalidArgument(
      "image area \{area} pixels exceeds the Science frame limit \{limit}",
    )
  }
  require_contrast("background", spec.background)
  validate_display(spec.display)
  if spec.targets.length() == 0 {
    raise InvalidArgument("at least one target is required")
  }
  for target in spec.targets {
    validate_target(target)
  }
}

///|
pub fn make_display(display : DisplaySpec) -> @geometry.Display raise CliError {
  validate_display(display)
  @geometry.Display::new(
    reference_mm=display.reference_mm,
    reference_px=display.reference_px,
    distance_mm=display.distance_mm,
  ) catch {
    err => raise InvalidArgument("display: \{describe_geometry_error(err)}")
  }
}

///|
pub fn describe_geometry_error(err : @geometry.GeometryError) -> String {
  match err {
    @geometry.InvalidInput(field) => "invalid input '\{field}'"
    @geometry.Unrepresentable =>
      "value is not representable as a normal binary64 value"
    @geometry.OutsideImage => "stimulus window lies outside the image"
    @geometry.Undersampled(pixels_per_cycle~) =>
      "stimulus is undersampled at the requested display (\{pixels_per_cycle} px/cycle)"
  }
}

///|
pub fn describe_photometry_error(err : @photometry.PhotometryError) -> String {
  match err {
    @photometry.InvalidSrgb => "sRGB value outside [0, 1]"
    @photometry.InvalidLight => "linear light outside [0, 1]"
    @photometry.InvalidContrast => "contrast outside [0, 1]"
    @photometry.InvalidSample => "Gabor sample outside [-1, 1]"
    @photometry.ReversedExtrema => "reversed extrema"
    @photometry.ZeroDenominator => "zero contrast denominator"
    @photometry.OutOfRange =>
      "stimulus light exceeds the display white after contrast modulation"
    @photometry.Underflow => "stimulus light underflowed to zero"
  }
}

///|
pub fn describe_gabor_error(err : @gabor.GaborError) -> String {
  match err {
    @gabor.InvalidFrequency => "frequency_cpd must be finite and positive"
    @gabor.InvalidSigmaU => "sigma_u_deg must be finite and positive"
    @gabor.InvalidSigmaV => "sigma_v_deg must be finite and positive"
    @gabor.InvalidDirection => "direction_deg must be finite"
    @gabor.InvalidPhase => "phase_deg must be finite"
    @gabor.InvalidPosition => "sample position must be finite"
    @gabor.Unrepresentable => "Gabor carrier or envelope is not representable"
    @gabor.Photometry(cause) => describe_photometry_error(cause)
  }
}

///|
pub fn describe_frame_error(err : @frame.FrameError) -> String {
  match err {
    @frame.InvalidSize => "image size must be positive"
    @frame.AreaOverflow => "image area overflows a 32-bit integer"
    @frame.PixelLimit => "image exceeds the Science frame pixel limit"
    @frame.Geometry(cause) => describe_geometry_error(cause)
    @frame.SamplingX(cause) =>
      "horizontal sampling: \{describe_geometry_error(cause)}"
    @frame.SamplingY(cause) =>
      "vertical sampling: \{describe_geometry_error(cause)}"
    @frame.Carrier(cause) => describe_gabor_error(cause)
    @frame.Encoding(cause) => describe_photometry_error(cause)
    @frame.Quantization(_) => "negative quantization coordinate"
  }
}

///|
pub fn describe_local_frame_error(err : @frame.LocalFrameError) -> String {
  match err {
    @frame.LocalPixelLimit(requested_pixels~, limit_pixels~) =>
      "local window area \{requested_pixels} exceeds the limit \{limit_pixels}"
    @frame.Render(cause) => describe_frame_error(cause)
  }
}

///|
pub fn describe_layout_error(err : @frame.LayoutError) -> String {
  match err {
    @frame.Output(cause) => describe_local_frame_error(cause)
    @frame.Placement(index~, cause~) =>
      "target \{index}: \{describe_frame_error(cause)}"
    @frame.CompositeLight(row~, column~, cause~) =>
      "overlapping targets at row \{row}, column \{column}: \{describe_photometry_error(cause)}"
  }
}
