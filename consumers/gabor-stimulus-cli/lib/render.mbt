///|
pub(all) struct PlacementInfo {
  requested_x_deg : Double
  requested_y_deg : Double
  center_x_deg : Double
  center_y_deg : Double
  window_left_px : Int32
  window_top_px : Int32
  window_width_px : Int32
  window_height_px : Int32
}

///|
pub(all) struct RenderedImage {
  width_px : Int32
  height_px : Int32
  format : ImageFormat
  bytes : Bytes
  placements : Array[PlacementInfo]
  display_px_per_mm : Double
  display_scale_px : Double
}

///|
fn clamp_index(value : Int32, low : Int32, high : Int32) -> Int32 {
  if value < low {
    low
  } else if value > high {
    high
  } else {
    value
  }
}

///|
/// Choose the largest integer window centred on a target that stays inside
/// the canvas. Coordinates are pixel-centre coordinates in [0, extent].
fn axis_window(
  center_px : Double,
  extent_px : Int32,
  label : String,
) -> (Int32, Int32) raise CliError {
  let extent = extent_px.to_double()
  if center_px < 0.5 || center_px > extent - 0.5 {
    raise InvalidArgument(
      "\{label} position lies outside the \{extent_px}px canvas; use a larger canvas or a smaller offset",
    )
  }
  let half_min = center_px.min(extent - center_px)
  let span_d = (2.0 * half_min).floor()
  if span_d < 1.0 {
    raise InvalidArgument(
      "\{label} position leaves no positive pixel window inside the canvas",
    )
  }
  let span = span_d.to_int()
  let max_left = extent_px - span
  let left = clamp_index(
    (center_px - span.to_double() / 2.0).round().to_int(),
    0,
    max_left,
  )
  (left, span)
}

///|
fn place_target(
  display : @geometry.Display,
  width_px : Int32,
  height_px : Int32,
  target : TargetSpec,
) -> (@frame.PlacedTarget, PlacementInfo) raise CliError {
  validate_target(target)
  let dx = display.offset_px(position_deg=target.x_deg) catch {
    err => raise InvalidArgument("x_deg: \{describe_geometry_error(err)}")
  }
  let dy = display.offset_px(position_deg=target.y_deg) catch {
    err => raise InvalidArgument("y_deg: \{describe_geometry_error(err)}")
  }
  let center_x_px = width_px.to_double() / 2.0 + dx
  let center_y_px = height_px.to_double() / 2.0 - dy
  let (left, span_x) = axis_window(center_x_px, width_px, "x_deg")
  let (top, span_y) = axis_window(center_y_px, height_px, "y_deg")
  let actual_dx_px = left.to_double() +
    span_x.to_double() / 2.0 -
    width_px.to_double() / 2.0
  let actual_dy_px = height_px.to_double() / 2.0 -
    (top.to_double() + span_y.to_double() / 2.0)
  let actual_x_deg = display.position_deg(offset_px=actual_dx_px) catch {
    err => raise InvalidArgument("x_deg: \{describe_geometry_error(err)}")
  }
  let actual_y_deg = display.position_deg(offset_px=actual_dy_px) catch {
    err => raise InvalidArgument("y_deg: \{describe_geometry_error(err)}")
  }
  let window : @frame.Window = {
    left_px: left,
    top_px: top,
    width_px: span_x,
    height_px: span_y,
  }
  let placed : @frame.PlacedTarget = {
    x_deg: actual_x_deg,
    y_deg: actual_y_deg,
    window,
    target: {
      frequency_cpd: target.frequency_cpd,
      sigma_u_deg: target.sigma_u_deg,
      sigma_v_deg: target.sigma_v_deg,
      direction_deg: target.direction_deg,
      phase_deg: target.phase_deg,
      contrast: target.contrast,
    },
  }
  let info : PlacementInfo = {
    requested_x_deg: target.x_deg,
    requested_y_deg: target.y_deg,
    center_x_deg: actual_x_deg,
    center_y_deg: actual_y_deg,
    window_left_px: left,
    window_top_px: top,
    window_width_px: span_x,
    window_height_px: span_y,
  }
  (placed, info)
}

///|
pub fn pgm_header(width_px : Int32, height_px : Int32) -> String {
  "P5\n\{width_px} \{height_px}\n255\n"
}

///|
pub fn render_stimulus(spec : RenderSpec) -> RenderedImage raise CliError {
  validate_render_spec(spec)
  let display = make_display(spec.display)
  let background = @photometry.LinearLight::new(spec.background) catch {
    err =>
      raise InvalidArgument("background: \{describe_photometry_error(err)}")
  }
  let placed : Array[@frame.PlacedTarget] = []
  let placements : Array[PlacementInfo] = []
  for target in spec.targets {
    let (item, info) = place_target(
      display,
      spec.width_px,
      spec.height_px,
      target,
    )
    placed.push(item)
    placements.push(info)
  }
  let mode : @frame.Mode = match spec.mode {
    Nearest => @frame.Nearest
    Bayer4 => @frame.Bayer4
  }
  let frame = @frame.generate_layout(
    display~,
    width_px=spec.width_px,
    height_px=spec.height_px,
    targets=ReadOnlyArray::from_iter(placed.iter()),
    background~,
    mode~,
  ) catch {
    err => raise InvalidArgument("render: \{describe_layout_error(err)}")
  }
  let pixels = frame.gray8
  let bytes = match spec.format {
    Pgm => @utf8.encode(pgm_header(spec.width_px, spec.height_px)) + pixels
    Gray8 => pixels
  }
  {
    width_px: spec.width_px,
    height_px: spec.height_px,
    format: spec.format,
    bytes,
    placements,
    display_px_per_mm: display.px_per_mm(),
    display_scale_px: display.px_per_mm() * spec.display.distance_mm,
  }
}
