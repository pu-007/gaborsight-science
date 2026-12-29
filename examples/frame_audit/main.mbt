///|
// Frame audit helper used by validation/frame_audit.py.
// It renders a predefined scene, compares every pixel against an independent
// NumPy reference file written by the validation script, and prints one JSON
// summary. The reference format is:
//   0..8   ASCII "GSREF001"
//   8..24  reserved (width, height, reserved, reserved; little-endian int32)
//   24..   linear f64 LE array (8 bytes/pixel)
//   then   sRGB f64 LE array (8 bytes/pixel)
//   then   gray8 byte array (1 byte/pixel)
priv struct Metrics {
  mut pixels : Int32
  mut max_linear : Double
  mut max_linear_row : Int32
  mut max_linear_col : Int32
  mut max_srgb : Double
  mut max_srgb_row : Int32
  mut max_srgb_col : Int32
  mut gray8_mismatches : Int32
  mut first_mismatch_row : Int32
  mut first_mismatch_col : Int32
  mut first_mismatch_actual : Int32
  mut first_mismatch_expected : Int32
  mut local_pixels : Int32
  mut local_max_linear : Double
  mut local_max_srgb : Double
  mut local_gray8_mismatches : Int32
  mut local_first_mismatch_row : Int32
  mut local_first_mismatch_col : Int32
  mut crop_sample_mismatches : Int32
  mut crop_gray8_mismatches : Int32
  mut crop_first_row : Int32
  mut crop_first_col : Int32
}

///|
fn Metrics::Metrics() -> Metrics {
  {
    pixels: 0,
    max_linear: 0.0,
    max_linear_row: -1,
    max_linear_col: -1,
    max_srgb: 0.0,
    max_srgb_row: -1,
    max_srgb_col: -1,
    gray8_mismatches: 0,
    first_mismatch_row: -1,
    first_mismatch_col: -1,
    first_mismatch_actual: -1,
    first_mismatch_expected: -1,
    local_pixels: 0,
    local_max_linear: 0.0,
    local_max_srgb: 0.0,
    local_gray8_mismatches: 0,
    local_first_mismatch_row: -1,
    local_first_mismatch_col: -1,
    crop_sample_mismatches: 0,
    crop_gray8_mismatches: 0,
    crop_first_row: -1,
    crop_first_col: -1,
  }
}

///|
fn ref_double(data : Bytes, index : Int32) -> Double {
  data.unsafe_read_uint64_le(index).reinterpret_as_double()
}

///|
fn check_reference_size(data : Bytes, pixels : Int32) -> Unit raise {
  let expected = 24 + pixels * 17
  guard data.length() >= 24 else { fail("reference file is too short") }
  guard data[0].to_int() == 71 &&
    data[1].to_int() == 83 &&
    data[2].to_int() == 82 &&
    data[3].to_int() == 69 &&
    data[4].to_int() == 70 &&
    data[5].to_int() == 48 &&
    data[6].to_int() == 48 &&
    data[7].to_int() == 49 else {
    fail("reference file has an unknown magic")
  }
  guard data.length() == expected else {
    fail(
      "reference file size \{data.length()} does not match \{expected} for \{pixels} pixels",
    )
  }
}

///|
// Compare a rendered frame whose pixels are in row-major order against
// contiguous reference arrays. Report coordinates are shifted by
// (report_row_offset, report_col_offset) so local windows report canvas px.
fn compare_contiguous(
  metrics : Metrics,
  frame : @frame.Frame,
  data : Bytes,
  linear_base : Int32,
  srgb_base : Int32,
  byte_base : Int32,
  report_row_offset : Int32,
  report_col_offset : Int32,
) -> Unit {
  let width = frame.width_px
  let count = frame.samples.length()
  metrics.pixels = count
  for index in 0..<count {
    let row = index / width
    let column = index % width
    let canvas_row = row + report_row_offset
    let canvas_column = column + report_col_offset
    let sample = frame.samples[index]
    let linear_ref = ref_double(data, linear_base + index * 8)
    let srgb_ref = ref_double(data, srgb_base + index * 8)
    let linear_error = (sample.linear.value - linear_ref).abs()
    if !(linear_error <= metrics.max_linear) {
      metrics.max_linear = linear_error
      metrics.max_linear_row = canvas_row
      metrics.max_linear_col = canvas_column
    }
    let srgb_error = (sample.srgb.value - srgb_ref).abs()
    if !(srgb_error <= metrics.max_srgb) {
      metrics.max_srgb = srgb_error
      metrics.max_srgb_row = canvas_row
      metrics.max_srgb_col = canvas_column
    }
    let actual = frame.gray8[index].to_int()
    let expected = data[byte_base + index].to_int()
    if actual != expected {
      if metrics.gray8_mismatches == 0 {
        metrics.first_mismatch_row = canvas_row
        metrics.first_mismatch_col = canvas_column
        metrics.first_mismatch_actual = actual
        metrics.first_mismatch_expected = expected
      }
      metrics.gray8_mismatches += 1
    }
  }
}

///|
// Compare a local frame against the corresponding slice of a full-frame
// reference array (coordinates are canvas pixels).
fn compare_local_slice(
  metrics : Metrics,
  frame : @frame.Frame,
  data : Bytes,
  canvas_width : Int32,
  window : @frame.Window,
  linear_base : Int32,
  srgb_base : Int32,
  byte_base : Int32,
) -> Unit {
  let width = frame.width_px
  let count = frame.samples.length()
  metrics.local_pixels = count
  for index in 0..<count {
    let row = index / width
    let column = index % width
    let canvas_row = window.top_px + row
    let canvas_column = window.left_px + column
    let full_index = canvas_row * canvas_width + canvas_column
    let sample = frame.samples[index]
    let linear_ref = ref_double(data, linear_base + full_index * 8)
    let srgb_ref = ref_double(data, srgb_base + full_index * 8)
    let linear_error = (sample.linear.value - linear_ref).abs()
    if !(linear_error <= metrics.local_max_linear) {
      metrics.local_max_linear = linear_error
    }
    let srgb_error = (sample.srgb.value - srgb_ref).abs()
    if !(srgb_error <= metrics.local_max_srgb) {
      metrics.local_max_srgb = srgb_error
    }
    let actual = frame.gray8[index].to_int()
    let expected = data[byte_base + full_index].to_int()
    if actual != expected {
      if metrics.local_gray8_mismatches == 0 {
        metrics.local_first_mismatch_row = canvas_row
        metrics.local_first_mismatch_col = canvas_column
      }
      metrics.local_gray8_mismatches += 1
    }
  }
}

///|
// Compare a local frame with the exact same window cropped from a full frame.
fn compare_crop_exact(
  metrics : Metrics,
  full : @frame.Frame,
  local_frame : @frame.Frame,
  window : @frame.Window,
) -> Unit {
  let local_width = local_frame.width_px
  let full_width = full.width_px
  let count = local_frame.samples.length()
  for index in 0..<count {
    let row = index / local_width
    let column = index % local_width
    let canvas_row = window.top_px + row
    let canvas_column = window.left_px + column
    let full_index = canvas_row * full_width + canvas_column
    let local_sample = local_frame.samples[index]
    let full_sample = full.samples[full_index]
    if local_sample.linear.value != full_sample.linear.value ||
      local_sample.srgb.value != full_sample.srgb.value {
      metrics.crop_sample_mismatches += 1
      if metrics.crop_first_row < 0 {
        metrics.crop_first_row = canvas_row
        metrics.crop_first_col = canvas_column
      }
    }
    if local_frame.gray8[index] != full.gray8[full_index] {
      metrics.crop_gray8_mismatches += 1
      if metrics.crop_first_row < 0 {
        metrics.crop_first_row = canvas_row
        metrics.crop_first_col = canvas_column
      }
    }
  }
}

///|
fn audit_display() -> @geometry.Display raise {
  @geometry.Display::new(reference_mm=85.6, reference_px=802, distance_mm=500)
}

///|
fn audit_background() -> @photometry.LinearLight raise {
  @photometry.LinearLight::new(0.5)
}

///|
fn base_target() -> @frame.Target {
  {
    frequency_cpd: 6.0,
    sigma_u_deg: 0.2,
    sigma_v_deg: 0.2,
    direction_deg: 0.0,
    phase_deg: 0.0,
    contrast: 0.4,
  }
}

///|
fn full_case(
  _name : String,
  data : Bytes,
  display : @geometry.Display,
  background : @photometry.LinearLight,
  width : Int32,
  height : Int32,
  window : @frame.Window,
  target : @frame.Target,
  mode : @frame.Mode,
) -> Metrics raise {
  let count = width * height
  check_reference_size(data, count)
  let frame = @frame.generate_stimulus(
    display~,
    width_px=width,
    height_px=height,
    window~,
    target~,
    background~,
    mode~,
  )
  let metrics = Metrics::Metrics()
  compare_contiguous(
    metrics,
    frame,
    data,
    24,
    24 + count * 8,
    24 + count * 16,
    0,
    0,
  )
  metrics
}

///|
fn local_case(
  _name : String,
  data : Bytes,
  display : @geometry.Display,
  background : @photometry.LinearLight,
  canvas_width : Int32,
  canvas_height : Int32,
  window : @frame.Window,
  target : @frame.Target,
  mode : @frame.Mode,
) -> Metrics raise {
  let count = window.width_px * window.height_px
  check_reference_size(data, count)
  let local_frame = @frame.generate_local_stimulus(
    display~,
    canvas_width_px=canvas_width,
    canvas_height_px=canvas_height,
    window~,
    target~,
    background~,
    mode~,
  )
  let metrics = Metrics::Metrics()
  compare_contiguous(
    metrics,
    local_frame.pixels,
    data,
    24,
    24 + count * 8,
    24 + count * 16,
    window.top_px,
    window.left_px,
  )
  metrics
}

///|
fn full_local_case(
  _name : String,
  data : Bytes,
  display : @geometry.Display,
  background : @photometry.LinearLight,
  canvas_width : Int32,
  canvas_height : Int32,
  window : @frame.Window,
  target : @frame.Target,
  mode : @frame.Mode,
) -> Metrics raise {
  let count = canvas_width * canvas_height
  check_reference_size(data, count)
  let full = @frame.generate_stimulus(
    display~,
    width_px=canvas_width,
    height_px=canvas_height,
    window~,
    target~,
    background~,
    mode~,
  )
  let local_frame = @frame.generate_local_stimulus(
    display~,
    canvas_width_px=canvas_width,
    canvas_height_px=canvas_height,
    window~,
    target~,
    background~,
    mode~,
  )
  let metrics = Metrics::Metrics()
  let linear_base = 24
  let srgb_base = 24 + count * 8
  let byte_base = 24 + count * 16
  compare_contiguous(
    metrics, full, data, linear_base, srgb_base, byte_base, 0, 0,
  )
  compare_local_slice(
    metrics,
    local_frame.pixels,
    data,
    canvas_width,
    window,
    linear_base,
    srgb_base,
    byte_base,
  )
  compare_crop_exact(metrics, full, local_frame.pixels, window)
  metrics
}

///|
fn layout_full_local_case(
  _name : String,
  data : Bytes,
  display : @geometry.Display,
  background : @photometry.LinearLight,
  canvas_width : Int32,
  canvas_height : Int32,
  output : @frame.Window,
  targets : ReadOnlyArray[@frame.PlacedTarget],
  mode : @frame.Mode,
) -> Metrics raise {
  let count = canvas_width * canvas_height
  check_reference_size(data, count)
  let full = @frame.generate_layout(
    display~,
    width_px=canvas_width,
    height_px=canvas_height,
    targets~,
    background~,
    mode~,
  )
  let local_frame = @frame.generate_local_layout(
    display~,
    canvas_width_px=canvas_width,
    canvas_height_px=canvas_height,
    window=output,
    targets~,
    background~,
    mode~,
  )
  let metrics = Metrics::Metrics()
  let linear_base = 24
  let srgb_base = 24 + count * 8
  let byte_base = 24 + count * 16
  compare_contiguous(
    metrics, full, data, linear_base, srgb_base, byte_base, 0, 0,
  )
  compare_local_slice(
    metrics,
    local_frame.pixels,
    data,
    canvas_width,
    output,
    linear_base,
    srgb_base,
    byte_base,
  )
  compare_crop_exact(metrics, full, local_frame.pixels, output)
  metrics
}

///|
fn emit_metrics(name : String, metrics : Metrics) -> Unit {
  println(
    "{\"kind\":\"frame_audit\",\"case\":\"\{name}\",\"pixels\":\{metrics.pixels},\"max_linear_error\":\{metrics.max_linear},\"max_linear_row\":\{metrics.max_linear_row},\"max_linear_col\":\{metrics.max_linear_col},\"max_srgb_error\":\{metrics.max_srgb},\"max_srgb_row\":\{metrics.max_srgb_row},\"max_srgb_col\":\{metrics.max_srgb_col},\"gray8_mismatches\":\{metrics.gray8_mismatches},\"first_mismatch_row\":\{metrics.first_mismatch_row},\"first_mismatch_col\":\{metrics.first_mismatch_col},\"first_mismatch_actual\":\{metrics.first_mismatch_actual},\"first_mismatch_expected\":\{metrics.first_mismatch_expected},\"local_pixels\":\{metrics.local_pixels},\"local_max_linear_error\":\{metrics.local_max_linear},\"local_max_srgb_error\":\{metrics.local_max_srgb},\"local_gray8_mismatches\":\{metrics.local_gray8_mismatches},\"local_first_mismatch_row\":\{metrics.local_first_mismatch_row},\"local_first_mismatch_col\":\{metrics.local_first_mismatch_col},\"crop_sample_mismatches\":\{metrics.crop_sample_mismatches},\"crop_gray8_mismatches\":\{metrics.crop_gray8_mismatches},\"crop_first_row\":\{metrics.crop_first_row},\"crop_first_col\":\{metrics.crop_first_col}}",
  )
}

///|
fn arg_value(args : Array[String], name : String) -> String? {
  for index, arg in args {
    if arg == name && index + 1 < args.length() {
      return Some(args[index + 1])
    }
  }
  None
}

///|
fn main {
  let args = @env.args()
  let case_name = match arg_value(args, "--case") {
    Some(value) => value
    None => fail("missing --case")
  }
  let reference_path = match arg_value(args, "--reference") {
    Some(value) => value
    None => fail("missing --reference")
  }
  let data = @fs.read_binary(reference_path)
  let display = try! audit_display()
  let background = try! audit_background()
  let metrics = match case_name {
    "full_1080p_nearest" =>
      full_case(
        case_name,
        data,
        display,
        background,
        1920,
        1080,
        { left_px: 704, top_px: 284, width_px: 512, height_px: 512, },
        base_target(),
        Nearest,
      )
    "full_1080p_oblique_bayer" =>
      full_case(
        case_name,
        data,
        display,
        background,
        1920,
        1080,
        { left_px: 500, top_px: 200, width_px: 512, height_px: 512, },
        {
          frequency_cpd: 4.5,
          sigma_u_deg: 0.24,
          sigma_v_deg: 0.33,
          direction_deg: 33.0,
          phase_deg: 57.0,
          contrast: 0.62,
        },
        Bayer4,
      )
    "full_local_1080p_bayer" =>
      full_local_case(
        case_name,
        data,
        display,
        background,
        1920,
        1080,
        { left_px: 704, top_px: 284, width_px: 512, height_px: 512, },
        {
          frequency_cpd: 6.0,
          sigma_u_deg: 0.3,
          sigma_v_deg: 0.35,
          direction_deg: 33.0,
          phase_deg: 57.0,
          contrast: 0.4,
        },
        Bayer4,
      )
    "small_phase0_dir0_nearest" =>
      full_case(
        case_name,
        data,
        display,
        background,
        129,
        97,
        { left_px: 0, top_px: 0, width_px: 64, height_px: 64, },
        {
          frequency_cpd: 3.0,
          sigma_u_deg: 0.3,
          sigma_v_deg: 0.4,
          direction_deg: 0.0,
          phase_deg: 0.0,
          contrast: 0.5,
        },
        Nearest,
      )
    "small_phase45_dir33_bayer" =>
      full_case(
        case_name,
        data,
        display,
        background,
        129,
        97,
        { left_px: 30, top_px: 20, width_px: 64, height_px: 48, },
        {
          frequency_cpd: 4.5,
          sigma_u_deg: 0.24,
          sigma_v_deg: 0.33,
          direction_deg: 33.0,
          phase_deg: 45.0,
          contrast: 0.62,
        },
        Bayer4,
      )
    "small_phase180_dir90_bayer" =>
      full_case(
        case_name,
        data,
        display,
        background,
        129,
        97,
        { left_px: 65, top_px: 49, width_px: 64, height_px: 48, },
        {
          frequency_cpd: 5.0,
          sigma_u_deg: 0.25,
          sigma_v_deg: 0.35,
          direction_deg: 90.0,
          phase_deg: 180.0,
          contrast: 0.3,
        },
        Bayer4,
      )
    "small_phase270_dir135_nearest" =>
      full_case(
        case_name,
        data,
        display,
        background,
        129,
        97,
        { left_px: 32, top_px: 24, width_px: 65, height_px: 49, },
        {
          frequency_cpd: 3.5,
          sigma_u_deg: 0.25,
          sigma_v_deg: 0.4,
          direction_deg: 135.0,
          phase_deg: 270.0,
          contrast: 0.2,
        },
        Nearest,
      )
    "small_zero_contrast_bayer" =>
      full_case(
        case_name,
        data,
        display,
        background,
        64,
        48,
        { left_px: 8, top_px: 4, width_px: 32, height_px: 32, },
        {
          frequency_cpd: 3.0,
          sigma_u_deg: 0.3,
          sigma_v_deg: 0.4,
          direction_deg: 45.0,
          phase_deg: 123.0,
          contrast: 0.0,
        },
        Bayer4,
      )
    "layout_full_local_640x480_bayer" => {
      let left_dx = -60
      let right_dx = 60
      let center_x_deg = 0.0
      let left_x_deg = try! display.position_deg(offset_px=left_dx.to_double())
      let right_x_deg = try! display.position_deg(
        offset_px=right_dx.to_double(),
      )
      let targets : ReadOnlyArray[@frame.PlacedTarget] = [
        {
          x_deg: left_x_deg,
          y_deg: 0.0,
          window: { left_px: 170, top_px: 150, width_px: 180, height_px: 180, },
          target: {
            frequency_cpd: 5.0,
            sigma_u_deg: 0.28,
            sigma_v_deg: 0.36,
            direction_deg: 33.0,
            phase_deg: 57.0,
            contrast: 0.25,
          },
        },
        {
          x_deg: center_x_deg,
          y_deg: 0.0,
          window: { left_px: 230, top_px: 150, width_px: 180, height_px: 180, },
          target: {
            frequency_cpd: 4.0,
            sigma_u_deg: 0.3,
            sigma_v_deg: 0.4,
            direction_deg: 0.0,
            phase_deg: 0.0,
            contrast: 0.2,
          },
        },
        {
          x_deg: right_x_deg,
          y_deg: 0.0,
          window: { left_px: 290, top_px: 150, width_px: 180, height_px: 180, },
          target: {
            frequency_cpd: 3.5,
            sigma_u_deg: 0.32,
            sigma_v_deg: 0.28,
            direction_deg: 90.0,
            phase_deg: 180.0,
            contrast: 0.25,
          },
        },
      ]
      layout_full_local_case(
        case_name,
        data,
        display,
        background,
        640,
        480,
        { left_px: 140, top_px: 120, width_px: 360, height_px: 240, },
        targets,
        Bayer4,
      )
    }
    "local_4k_center_nearest" =>
      local_case(
        case_name,
        data,
        display,
        background,
        3840,
        2160,
        { left_px: 1664, top_px: 824, width_px: 512, height_px: 512, },
        base_target(),
        Nearest,
      )
    "local_4k_edge_bayer" =>
      local_case(
        case_name,
        data,
        display,
        background,
        3840,
        2160,
        { left_px: 3326, top_px: 1646, width_px: 512, height_px: 512, },
        {
          frequency_cpd: 6.0,
          sigma_u_deg: 0.25,
          sigma_v_deg: 0.3,
          direction_deg: 33.0,
          phase_deg: 57.0,
          contrast: 0.4,
        },
        Bayer4,
      )
    _ => fail("unknown audit case: \{case_name}")
  }
  emit_metrics(case_name, metrics)
}
