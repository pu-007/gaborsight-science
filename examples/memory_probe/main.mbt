///|
// Memory and long-run stability probe for frame generation.
// The program prints one JSON object after a warm-up render and a timed loop.
// Process RSS and runtime heap are observed externally by
// validation/memory_monitor.py; this probe only supplies deterministic work,
// buffer geometry and the theoretical payload byte counts.
priv struct ProbeSpec {
  name : String
  canvas_width : Int32
  canvas_height : Int32
  window : @frame.Window
  targets : Int32
  varying : Bool
  probe_offset_x : Int32
  probe_offset_y : Int32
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
fn scenario_target(spec : ProbeSpec) -> @frame.Target {
  if spec.name == "local_1024_1080p" {
    { ..base_target(), sigma_u_deg: 0.4, sigma_v_deg: 0.4, }
  } else {
    base_target()
  }
}

///|
fn varying_targets() -> ReadOnlyArray[@frame.Target] {
  [
    base_target(),
    { ..base_target(), phase_deg: 45.0, },
    { ..base_target(), phase_deg: 90.0, },
    { ..base_target(), phase_deg: 180.0, },
    { ..base_target(), direction_deg: 33.0, },
    { ..base_target(), direction_deg: 90.0, },
    { ..base_target(), contrast: 0.25, },
    {
      ..base_target(),
      frequency_cpd: 5.0,
      sigma_u_deg: 0.18,
      sigma_v_deg: 0.24,
    },
  ]
}

///|
fn spec_for(name : String) -> ProbeSpec raise {
  match name {
    "local_512_1080p" =>
      {
        name,
        canvas_width: 1920,
        canvas_height: 1080,
        window: { left_px: 704, top_px: 284, width_px: 512, height_px: 512, },
        targets: 1,
        varying: false,
        probe_offset_x: 0,
        probe_offset_y: 0,
      }
    "local_512_1080p_varying" =>
      {
        name,
        canvas_width: 1920,
        canvas_height: 1080,
        window: { left_px: 704, top_px: 284, width_px: 512, height_px: 512, },
        targets: 1,
        varying: true,
        probe_offset_x: 0,
        probe_offset_y: 0,
      }
    "local_1024_1080p" =>
      {
        name,
        canvas_width: 1920,
        canvas_height: 1080,
        window: { left_px: 448, top_px: 28, width_px: 1024, height_px: 1024, },
        targets: 1,
        varying: false,
        probe_offset_x: 0,
        probe_offset_y: 0,
      }
    "local_512_4k" =>
      {
        name,
        canvas_width: 3840,
        canvas_height: 2160,
        window: { left_px: 1664, top_px: 824, width_px: 512, height_px: 512, },
        targets: 1,
        varying: false,
        probe_offset_x: 0,
        probe_offset_y: 0,
      }
    "full_1080p" =>
      {
        name,
        canvas_width: 1920,
        canvas_height: 1080,
        window: { left_px: 704, top_px: 284, width_px: 512, height_px: 512, },
        targets: 1,
        varying: false,
        probe_offset_x: 0,
        probe_offset_y: 0,
      }
    "multi_target_local_4k" =>
      {
        name,
        canvas_width: 3840,
        canvas_height: 2160,
        window: { left_px: 1664, top_px: 824, width_px: 632, height_px: 512, },
        targets: 3,
        varying: false,
        probe_offset_x: 0,
        probe_offset_y: 0,
      }
    _ => fail("unknown scenario: \{name}")
  }
}

///|
fn placed_targets(
  display : @geometry.Display,
  target : @frame.Target,
) -> ReadOnlyArray[@frame.PlacedTarget] raise {
  let center_x = 1920
  let center_y = 1080
  let offset_deg = display.position_deg(offset_px=60.0)
  [
    {
      x_deg: -offset_deg,
      y_deg: 0.0,
      window: {
        left_px: center_x - 60 - 256,
        top_px: center_y - 256,
        width_px: 512,
        height_px: 512,
      },
      target,
    },
    {
      x_deg: 0.0,
      y_deg: 0.0,
      window: {
        left_px: center_x - 256,
        top_px: center_y - 256,
        width_px: 512,
        height_px: 512,
      },
      target: { ..target, contrast: 0.2, },
    },
    {
      x_deg: offset_deg,
      y_deg: 0.0,
      window: {
        left_px: center_x + 60 - 256,
        top_px: center_y - 256,
        width_px: 512,
        height_px: 512,
      },
      target,
    },
  ]
}

///|
priv struct Rendered {
  frame : @frame.Frame
}

///|
fn render(
  spec : ProbeSpec,
  display : @geometry.Display,
  background : @photometry.LinearLight,
  iteration : Int32,
) -> Rendered raise {
  if spec.name == "full_1080p" {
    return {
      frame: @frame.generate_stimulus(
        display~,
        width_px=spec.canvas_width,
        height_px=spec.canvas_height,
        window=spec.window,
        target=base_target(),
        background~,
        mode=Nearest,
      ),
    }
  }
  if spec.targets == 1 && spec.varying {
    let variants = varying_targets()
    let target = variants[iteration % variants.length()]
    let local_frame = @frame.generate_local_stimulus(
      display~,
      canvas_width_px=spec.canvas_width,
      canvas_height_px=spec.canvas_height,
      window=spec.window,
      target~,
      background~,
      mode=Nearest,
    )
    return { frame: local_frame.pixels, }
  }
  if spec.targets == 1 {
    let local_frame = @frame.generate_local_stimulus(
      display~,
      canvas_width_px=spec.canvas_width,
      canvas_height_px=spec.canvas_height,
      window=spec.window,
      target=scenario_target(spec),
      background~,
      mode=Nearest,
    )
    return { frame: local_frame.pixels, }
  }
  let targets = placed_targets(display, base_target())
  let local_frame = @frame.generate_local_layout(
    display~,
    canvas_width_px=spec.canvas_width,
    canvas_height_px=spec.canvas_height,
    window=spec.window,
    targets~,
    background~,
    mode=Nearest,
  )
  { frame: local_frame.pixels, }
}

///|
fn probe_byte(
  frame : @frame.Frame,
  spec : ProbeSpec,
  iteration : Int32,
) -> Int32 {
  let width = frame.width_px
  let height = frame.height_px
  let row = if spec.varying {
    height / 2
  } else if spec.name == "full_1080p" {
    height / 2 + spec.probe_offset_y
  } else {
    spec.window.height_px / 2 + spec.probe_offset_y
  }
  let column = if spec.varying {
    width / 2 + iteration % 8 - 4
  } else if spec.name == "full_1080p" {
    width / 2 + spec.probe_offset_x
  } else {
    spec.window.width_px / 2 + spec.probe_offset_x
  }
  frame.gray8[(row * width + column).to_int()].to_int()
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
fn parse_int_arg(
  args : Array[String],
  name : String,
  default : Int32,
) -> Int32 raise {
  match arg_value(args, name) {
    Some(text) => {
      let value : Int32 = @string.from_str(text) catch {
        _ => fail("--\{name} must be an integer, got \{text}")
      }
      value
    }
    None => default
  }
}

///|
fn main {
  let args = @env.args()
  let scenario_name = match arg_value(args, "--scenario") {
    Some(value) => value
    None => "local_512_1080p"
  }
  let backend = match arg_value(args, "--backend") {
    Some(value) => value
    None => "unspecified"
  }
  let spec = spec_for(scenario_name)
  let iterations = parse_int_arg(args, "--iterations", 30)
  let retain = parse_int_arg(args, "--retain", 0)
  guard iterations > 0 else { fail("--iterations must be positive") }
  guard retain >= 0 else { fail("--retain must be non-negative") }
  let display = try! @geometry.Display::new(
    reference_mm=85.6,
    reference_px=802,
    distance_mm=500,
  )
  let background = try! @photometry.LinearLight::new(0.5)
  let held : Array[@frame.Frame] = []
  // One untimed warm-up render; also gives the stable probe for fixed scenes.
  let warm = render(spec, display, background, 0)
  let expected_probe = probe_byte(warm.frame, spec, 0)
  let mut probe_last = expected_probe
  let mut probe_sum : Int64 = 0
  let mut stable = true
  let start = @env.now()
  for i in 0..<iterations {
    let rendered = render(spec, display, background, i)
    let byte = probe_byte(rendered.frame, spec, i)
    probe_last = byte
    probe_sum += byte.to_int64()
    if !spec.varying && byte != expected_probe {
      stable = false
    }
    // Keeping the first K frames alive measures the K-fold buffer footprint;
    // later frames are rendered and discarded as usual.
    if retain > 0 && i < retain {
      held.push(rendered.frame)
    }
  }
  let mut held_check : Int64 = 0
  for frame in held {
    held_check = (held_check * 31 + frame.gray8[0].to_int64()) % 1000000007
  }
  probe_sum += held_check
  let elapsed_ms = @env.now() - start
  let output_pixels = if spec.name == "full_1080p" {
    spec.canvas_width * spec.canvas_height
  } else {
    spec.window.width_px * spec.window.height_px
  }
  let samples_bytes = output_pixels.to_int64() * 16L
  let gray8_bytes = output_pixels.to_int64()
  let payload_bytes = samples_bytes + gray8_bytes
  let per_iteration_us = if elapsed_ms == 0 {
    0.0
  } else {
    elapsed_ms.to_double() * 1000.0 / iterations.to_double()
  }
  println(
    "{\"kind\":\"memory_probe\",\"backend\":\"\{backend}\",\"scenario\":\"\{scenario_name}\",\"iterations\":\{iterations},\"retain\":\{retain},\"canvas_width_px\":\{spec.canvas_width},\"canvas_height_px\":\{spec.canvas_height},\"window_left_px\":\{spec.window.left_px},\"window_top_px\":\{spec.window.top_px},\"window_width_px\":\{spec.window.width_px},\"window_height_px\":\{spec.window.height_px},\"targets\":\{spec.targets},\"output_pixels\":\{output_pixels},\"samples_payload_bytes\":\{samples_bytes},\"gray8_bytes\":\{gray8_bytes},\"buffer_payload_bytes\":\{payload_bytes},\"warmup\":1,\"elapsed_ms\":\{elapsed_ms},\"per_iteration_us\":\{per_iteration_us},\"probe_first\":\{expected_probe},\"probe_last\":\{probe_last},\"probe_sum\":\{probe_sum},\"stable_probe\":\{stable}}",
  )
}
