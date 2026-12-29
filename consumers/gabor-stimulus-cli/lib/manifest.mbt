///|
pub(all) struct OutputRecord {
  file_name : String
  spec : RenderSpec
  rendered : RenderedImage
}

///|
fn json_quote(text : String) -> String {
  let escaped = text
    .replace_all(old="\\", new="\\\\")
    .replace_all(old="\"", new="\\\"")
    .replace_all(old="\n", new="\\n")
    .replace_all(old="\r", new="\\r")
    .replace_all(old="\t", new="\\t")
  "\"" + escaped + "\""
}

///|
fn write_indent(out : StringBuilder, level : Int32) -> Unit {
  for _ in 0..<level {
    out.write_string("  ")
  }
}

///|
fn write_field_string(
  out : StringBuilder,
  level : Int32,
  key : String,
  value : String,
  last : Bool,
) -> Unit {
  write_indent(out, level)
  out.write_string(json_quote(key))
  out.write_string(": ")
  out.write_string(json_quote(value))
  if !last {
    out.write_string(",")
  }
  out.write_string("\n")
}

///|
fn write_field_number(
  out : StringBuilder,
  level : Int32,
  key : String,
  value : Double,
  last : Bool,
) -> Unit {
  write_indent(out, level)
  out.write_string(json_quote(key))
  out.write_string(": ")
  out.write_string(value.to_string())
  if !last {
    out.write_string(",")
  }
  out.write_string("\n")
}

///|
fn write_field_int(
  out : StringBuilder,
  level : Int32,
  key : String,
  value : Int32,
  last : Bool,
) -> Unit {
  write_indent(out, level)
  out.write_string(json_quote(key))
  out.write_string(": ")
  out.write_string("\{value}")
  if !last {
    out.write_string(",")
  }
  out.write_string("\n")
}

///|
fn write_target(
  out : StringBuilder,
  level : Int32,
  target : TargetSpec,
  info : PlacementInfo,
  last : Bool,
) -> Unit {
  write_indent(out, level)
  out.write_string("{\n")
  write_field_number(
    out,
    level + 1,
    "frequency_cpd",
    target.frequency_cpd,
    false,
  )
  write_field_number(out, level + 1, "sigma_u_deg", target.sigma_u_deg, false)
  write_field_number(out, level + 1, "sigma_v_deg", target.sigma_v_deg, false)
  write_field_number(
    out,
    level + 1,
    "direction_deg",
    target.direction_deg,
    false,
  )
  write_field_number(out, level + 1, "phase_deg", target.phase_deg, false)
  write_field_number(out, level + 1, "contrast", target.contrast, false)
  write_field_number(
    out,
    level + 1,
    "requested_x_deg",
    info.requested_x_deg,
    false,
  )
  write_field_number(
    out,
    level + 1,
    "requested_y_deg",
    info.requested_y_deg,
    false,
  )
  write_field_number(out, level + 1, "center_x_deg", info.center_x_deg, false)
  write_field_number(out, level + 1, "center_y_deg", info.center_y_deg, false)
  write_indent(out, level + 1)
  out.write_string("\"window_px\": {\n")
  write_field_int(out, level + 2, "left_px", info.window_left_px, false)
  write_field_int(out, level + 2, "top_px", info.window_top_px, false)
  write_field_int(out, level + 2, "width_px", info.window_width_px, false)
  write_field_int(out, level + 2, "height_px", info.window_height_px, true)
  write_indent(out, level + 1)
  out.write_string("}\n")
  write_indent(out, level)
  out.write_string("}")
  if !last {
    out.write_string(",")
  }
  out.write_string("\n")
}

///|
fn write_entry(
  out : StringBuilder,
  index : Int32,
  record : OutputRecord,
  last : Bool,
) -> Unit raise CliError {
  let spec = record.spec
  let rendered = record.rendered
  if spec.targets.length() != rendered.placements.length() {
    raise InvalidArgument(
      "internal manifest error: target and placement counts differ",
    )
  }
  out.write_string("    {\n")
  write_field_int(out, 3, "index", index, false)
  write_field_string(out, 3, "file", record.file_name, false)
  write_field_string(out, 3, "format", spec.format.name(), false)
  write_field_int(out, 3, "bytes", rendered.bytes.length(), false)
  out.write_string("      \"targets\": [\n")
  let count = spec.targets.length()
  for i, target in spec.targets {
    write_target(out, 4, target, rendered.placements[i], i + 1 == count)
  }
  out.write_string("      ]\n")
  out.write_string("    }")
  if !last {
    out.write_string(",")
  }
  out.write_string("\n")
}

///|
/// Deterministic JSON manifest with every parameter needed to re-run one or
/// more renders and compare the emitted files byte for byte.
pub fn manifest_json(
  records : ReadOnlyArray[OutputRecord],
) -> String raise CliError {
  if records.length() == 0 {
    raise InvalidArgument("manifest requires at least one rendered file")
  }
  let first = records[0]
  let spec = first.spec
  let rendered = first.rendered
  let out = StringBuilder()
  out.write_string("{\n")
  write_field_string(out, 1, "schema", "gabor-stimulus-manifest-v1", false)
  write_field_string(out, 1, "consumer", "gabor-stimulus-cli", false)
  write_field_string(out, 1, "consumer_version", "0.1.0", false)
  write_field_string(
    out, 1, "science_module", "pu-007/gaborsight-science", false,
  )
  write_field_string(out, 1, "science_version_tested", "0.5.0", false)
  out.write_string("  \"image\": {\n")
  write_field_int(out, 2, "width_px", spec.width_px, false)
  write_field_int(out, 2, "height_px", spec.height_px, false)
  write_field_number(out, 2, "background_linear", spec.background, false)
  write_field_string(out, 2, "mode", spec.mode.name(), false)
  write_field_string(out, 2, "format", spec.format.name(), false)
  out.write_string("    \"display\": {\n")
  write_field_number(out, 3, "reference_mm", spec.display.reference_mm, false)
  write_field_number(out, 3, "reference_px", spec.display.reference_px, false)
  write_field_number(out, 3, "distance_mm", spec.display.distance_mm, false)
  write_field_number(out, 3, "px_per_mm", rendered.display_px_per_mm, false)
  write_field_number(out, 3, "scale_px", rendered.display_scale_px, true)
  out.write_string("    }\n")
  out.write_string("  },\n")
  out.write_string("  \"entries\": [\n")
  let count = records.length()
  for i, record in records {
    write_entry(out, i, record, i + 1 == count)
  }
  out.write_string("  ]\n")
  out.write_string("}\n")
  out.to_string()
}
