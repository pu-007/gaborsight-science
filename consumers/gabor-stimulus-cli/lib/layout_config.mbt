///|
pub(all) struct LayoutConfig {
  spec : RenderSpec
  output : String?
  manifest : String?
}

///|
fn expect_object(
  value : Json,
  label : String,
) -> Map[String, Json] raise CliError {
  match value {
    Json::Object(map) => map
    _ => raise InvalidArgument("\{label} must be a JSON object")
  }
}

///|
fn optional_number(
  object : Map[String, Json],
  key : String,
  default : Double,
  label : String,
) -> Double raise CliError {
  match object.get(key) {
    None => default
    Some(Json::Number(value, ..)) => value
    Some(_) => raise InvalidArgument("\{label}.\{key} must be a JSON number")
  }
}

///|
fn optional_string(
  object : Map[String, Json],
  key : String,
  label : String,
) -> String? raise CliError {
  match object.get(key) {
    None => None
    Some(Json::String(value)) => Some(value)
    Some(_) => raise InvalidArgument("\{label}.\{key} must be a string")
  }
}

///|
fn optional_int(
  object : Map[String, Json],
  key : String,
  default : Int32,
  label : String,
) -> Int32 raise CliError {
  match object.get(key) {
    None => default
    Some(Json::Number(value, ..)) => {
      if !value.is_finite() ||
        value != value.floor() ||
        value < 1.0 ||
        value > 2147483647.0 {
        raise InvalidArgument(
          "\{label}.\{key} must be a positive integer, got \{value}",
        )
      }
      value.to_int()
    }
    Some(_) => raise InvalidArgument("\{label}.\{key} must be a number")
  }
}

///|
fn parse_display(
  object : Map[String, Json],
  label : String,
) -> DisplaySpec raise CliError {
  let defaults = DisplaySpec::default()
  {
    reference_mm: optional_number(
      object,
      "reference_mm",
      defaults.reference_mm,
      label,
    ),
    reference_px: optional_number(
      object,
      "reference_px",
      defaults.reference_px,
      label,
    ),
    distance_mm: optional_number(
      object,
      "distance_mm",
      defaults.distance_mm,
      label,
    ),
  }
}

///|
fn parse_target(value : Json, label : String) -> TargetSpec raise CliError {
  let object = expect_object(value, label)
  let defaults = TargetSpec::default()
  {
    frequency_cpd: optional_number(
      object,
      "frequency_cpd",
      defaults.frequency_cpd,
      label,
    ),
    sigma_u_deg: optional_number(
      object,
      "sigma_u_deg",
      defaults.sigma_u_deg,
      label,
    ),
    sigma_v_deg: optional_number(
      object,
      "sigma_v_deg",
      defaults.sigma_v_deg,
      label,
    ),
    direction_deg: optional_number(
      object,
      "direction_deg",
      defaults.direction_deg,
      label,
    ),
    phase_deg: optional_number(object, "phase_deg", defaults.phase_deg, label),
    contrast: optional_number(object, "contrast", defaults.contrast, label),
    x_deg: optional_number(object, "x_deg", defaults.x_deg, label),
    y_deg: optional_number(object, "y_deg", defaults.y_deg, label),
  }
}

///|
/// Parse a small JSON layout description used by the `layout` subcommand.
/// Only public parameters are accepted; unknown top-level keys are ignored so
/// users can keep notes in their own configuration files.
pub fn parse_layout_config(text : String) -> LayoutConfig raise CliError {
  let parsed = @json.parse(text) catch {
    _ => raise InvalidArgument("config: invalid JSON")
  }
  let object = expect_object(parsed, "config")
  let defaults = RenderSpec::default()
  let display = match object.get("display") {
    None => defaults.display
    Some(value) =>
      parse_display(expect_object(value, "config.display"), "display")
  }
  let mode = match optional_string(object, "mode", "config") {
    None => defaults.mode
    Some(text) => parse_quantize_mode(text)
  }
  let format = match optional_string(object, "format", "config") {
    None => defaults.format
    Some(text) => parse_image_format(text)
  }
  let targets = match object.get("targets") {
    None => raise InvalidArgument("config.targets is required")
    Some(Json::Array(values)) => {
      if values.length() == 0 {
        raise InvalidArgument("config.targets must contain at least one target")
      }
      let result : Array[TargetSpec] = []
      let mut index = 0
      for value in values {
        result.push(parse_target(value, "targets[\{index}]"))
        index += 1
      }
      result
    }
    Some(_) => raise InvalidArgument("config.targets must be a JSON array")
  }
  let spec : RenderSpec = {
    width_px: optional_int(object, "width_px", defaults.width_px, "config"),
    height_px: optional_int(object, "height_px", defaults.height_px, "config"),
    background: optional_number(
      object,
      "background",
      defaults.background,
      "config",
    ),
    mode,
    format,
    display,
    targets,
  }
  validate_render_spec(spec)
  {
    spec,
    output: optional_string(object, "output", "config"),
    manifest: optional_string(object, "manifest", "config"),
  }
}
