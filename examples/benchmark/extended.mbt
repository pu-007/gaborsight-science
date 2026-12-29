///|
fn option_value(args : Array[String], name : String) -> String? {
  for index, arg in args {
    if arg == name && index + 1 < args.length() {
      return Some(args[index + 1])
    }
  }
  None
}

///|
fn parse_bench_count(args : Array[String], default : UInt32) -> UInt32 raise {
  match option_value(args, "--count") {
    Some(text) => {
      let value : Int32 = @string.from_str(text) catch {
        _ => fail("--count must be an integer, got \{text}")
      }
      guard value > 0 else { fail("--count must be positive") }
      value.reinterpret_as_uint()
    }
    None => default
  }
}

///|
fn extended_target() -> @frame.Target {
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
fn varying_bench_targets() -> ReadOnlyArray[@frame.Target] {
  let base = extended_target()
  [
    base,
    { ..base, phase_deg: 45.0, },
    { ..base, phase_deg: 90.0, },
    { ..base, phase_deg: 180.0, },
    { ..base, direction_deg: 33.0, },
    { ..base, direction_deg: 90.0, },
    { ..base, contrast: 0.25, },
    { ..base, frequency_cpd: 5.0, sigma_u_deg: 0.18, sigma_v_deg: 0.24, },
  ]
}

///|
fn emit_full_scenario(
  backend : String,
  count : UInt32,
  display : @geometry.Display,
  background : @photometry.LinearLight,
  name : String,
  width : Int32,
  height : Int32,
  left : Int32,
  top : Int32,
) -> Unit raise {
  let window : @frame.Window = {
    left_px: left,
    top_px: top,
    width_px: 512,
    height_px: 512,
  }
  let target = extended_target()
  let mut sink = 0
  let render = () => {
    let frame = try! @frame.generate_stimulus(
      display~,
      width_px=width,
      height_px=height,
      window~,
      target~,
      background~,
      mode=Nearest,
    )
    sink = frame.gray8[(height / 2 * width + width / 2).to_int()].to_int()
  }
  render()
  let probe = sink
  let summary = @bench.single_bench(name~, count~, render)
  emit(backend, name, summary, probe, sink, count, extended=true)
}

///|
fn emit_local_scenario(
  backend : String,
  count : UInt32,
  display : @geometry.Display,
  background : @photometry.LinearLight,
  name : String,
  canvas_width : Int32,
  canvas_height : Int32,
  window : @frame.Window,
  mode : @frame.Mode,
  target~ : @frame.Target = extended_target(),
) -> Unit raise {
  let mut sink = 0
  let width = window.width_px
  let height = window.height_px
  let probe_index = (height / 2 * width + width / 2).to_int()
  let render = () => {
    let local_frame = try! @frame.generate_local_stimulus(
      display~,
      canvas_width_px=canvas_width,
      canvas_height_px=canvas_height,
      window~,
      target~,
      background~,
      mode~,
    )
    sink = local_frame.pixels.gray8[probe_index].to_int()
  }
  render()
  let probe = sink
  let summary = @bench.single_bench(name~, count~, render)
  emit(backend, name, summary, probe, sink, count, extended=true)
}

///|
fn emit_varying_scenario(
  backend : String,
  count : UInt32,
  display : @geometry.Display,
  background : @photometry.LinearLight,
) -> Unit raise {
  let name = "local_512_1080p_varying"
  let window : @frame.Window = {
    left_px: 704,
    top_px: 284,
    width_px: 512,
    height_px: 512,
  }
  let variants = varying_bench_targets()
  let mut sink = 0
  let mut step = 0
  let render_variant = (index : Int32) => {
    let target = variants[index % variants.length()]
    let local_frame = try! @frame.generate_local_stimulus(
      display~,
      canvas_width_px=1920,
      canvas_height_px=1080,
      window~,
      target~,
      background~,
      mode=Nearest,
    )
    sink = local_frame.pixels.gray8[(256 * 512 + 256).to_int()].to_int()
  }
  render_variant(0)
  let probe = sink
  let render = () => {
    render_variant(step)
    step = step + 1
  }
  let summary = @bench.single_bench(name~, count~, render)
  emit(
    backend,
    name,
    summary,
    probe,
    sink,
    count,
    verify_last=false,
    extended=true,
  )
}

///|
fn emit_batch_scenario(
  backend : String,
  count : UInt32,
  display : @geometry.Display,
  background : @photometry.LinearLight,
) -> Unit raise {
  let name = "local_512_1080p_batch4"
  let window : @frame.Window = {
    left_px: 704,
    top_px: 284,
    width_px: 512,
    height_px: 512,
  }
  let target = extended_target()
  let mut sink = 0
  let render_one = () => {
    let local_frame = try! @frame.generate_local_stimulus(
      display~,
      canvas_width_px=1920,
      canvas_height_px=1080,
      window~,
      target~,
      background~,
      mode=Nearest,
    )
    sink = local_frame.pixels.gray8[(256 * 512 + 256).to_int()].to_int()
  }
  render_one()
  let probe = sink
  let render = () => {
    for _ in 0..<4 {
      render_one()
    }
  }
  let summary = @bench.single_bench(name~, count~, render)
  emit(
    backend,
    name,
    summary,
    probe,
    sink,
    count,
    renders_per_call=4,
    extended=true,
  )
}

///|
fn emit_full_crop_scan_scenario(
  backend : String,
  count : UInt32,
  display : @geometry.Display,
  background : @photometry.LinearLight,
) -> Unit raise {
  let name = "full_1080p_crop_scan"
  let width = 1920
  let height = 1080
  let window : @frame.Window = {
    left_px: 704,
    top_px: 284,
    width_px: 512,
    height_px: 512,
  }
  let target = extended_target()
  let mut sink = 0
  let render = () => {
    let frame = try! @frame.generate_stimulus(
      display~,
      width_px=width,
      height_px=height,
      window~,
      target~,
      background~,
      mode=Nearest,
    )
    let mut crop_sum = 0
    for row in window.top_px..<(window.top_px + window.height_px) {
      let row_start = (row * width + window.left_px).to_int()
      for column in 0..<window.width_px {
        crop_sum += frame.gray8[row_start + column].to_int()
      }
    }
    sink = crop_sum
  }
  render()
  let crop_sum_probe = sink
  let probe = crop_sum_probe % 251
  let summary = @bench.single_bench(name~, count~, render)
  emit(
    backend,
    name,
    summary,
    probe,
    sink,
    count,
    verify_last=false,
    extended=true,
  )
}

///|
fn multi_grid_targets(
  display : @geometry.Display,
) -> Array[@frame.PlacedTarget] {
  let base = extended_target()
  let offsets : ReadOnlyArray[(Int32, Int32, Double)] = [
    (0, 0, 0.2),
    (-128, 0, 0.4),
    (128, 0, 0.4),
    (0, -128, 0.4),
    (0, 128, 0.4),
    (-128, -128, 0.4),
    (128, -128, 0.4),
    (-128, 128, 0.4),
    (128, 128, 0.4),
  ]
  let result : Array[@frame.PlacedTarget] = []
  for dx in offsets {
    let (dx_px, dy_px, contrast) = dx
    let x_deg = try! display.position_deg(offset_px=dx_px.to_double())
    let y_deg = try! display.position_deg(offset_px=dy_px.to_double())
    result.push({
      x_deg,
      y_deg,
      window: {
        left_px: 1920 + dx_px - 96,
        top_px: 1080 - dy_px - 96,
        width_px: 192,
        height_px: 192,
      },
      target: { ..base, contrast, },
    })
  }
  result
}

///|
fn emit_multi_count_scenario(
  backend : String,
  count : UInt32,
  display : @geometry.Display,
  background : @photometry.LinearLight,
  target_count : Int32,
) -> Unit raise {
  let name = "multi_target_\{(target_count)}_local_4k"
  let grid = multi_grid_targets(display)
  let targets : ReadOnlyArray[@frame.PlacedTarget] = ReadOnlyArray::makei(
    target_count,
    index => grid[index],
  )
  let output : @frame.Window = {
    left_px: 1536,
    top_px: 696,
    width_px: 768,
    height_px: 768,
  }
  let mut sink = 0
  let probe_index = (384 * 768 + 448).to_int()
  let render = () => {
    let local_frame = try! @frame.generate_local_layout(
      display~,
      canvas_width_px=3840,
      canvas_height_px=2160,
      window=output,
      targets~,
      background~,
      mode=Nearest,
    )
    sink = local_frame.pixels.gray8[probe_index].to_int()
  }
  render()
  let probe = sink
  let summary = @bench.single_bench(name~, count~, render)
  emit(backend, name, summary, probe, sink, count, extended=true)
}

///|
fn run_extended(
  backend : String,
  count : UInt32,
  display : @geometry.Display,
  background : @photometry.LinearLight,
) -> Unit raise {
  // Existing six scenarios (same probes and parameters as the core suite).
  emit_full_scenario(
    backend, count, display, background, "full_1080p", 1920, 1080, 704, 284,
  )
  emit_full_scenario(
    backend, count, display, background, "full_1440p", 2560, 1440, 1024, 464,
  )
  emit_local_scenario(
    backend,
    count,
    display,
    background,
    "local_512_1080p",
    1920,
    1080,
    { left_px: 704, top_px: 284, width_px: 512, height_px: 512, },
    Nearest,
  )
  emit_local_scenario(
    backend,
    count,
    display,
    background,
    "local_512_1440p",
    2560,
    1440,
    { left_px: 1024, top_px: 464, width_px: 512, height_px: 512, },
    Nearest,
  )
  emit_local_scenario(
    backend,
    count,
    display,
    background,
    "local_512_4k",
    3840,
    2160,
    { left_px: 1664, top_px: 824, width_px: 512, height_px: 512, },
    Nearest,
  )
  // Three-target 4K layout (same as the core multi-target scenario).
  let core_center_x = 1920
  let core_center_y = 1080
  let core_offset_deg = try! display.position_deg(offset_px=60.0)
  let core_target = extended_target()
  let core_placed : ReadOnlyArray[@frame.PlacedTarget] = [
    {
      x_deg: -core_offset_deg,
      y_deg: 0.0,
      window: {
        left_px: core_center_x - 60 - 256,
        top_px: core_center_y - 256,
        width_px: 512,
        height_px: 512,
      },
      target: core_target,
    },
    {
      x_deg: 0.0,
      y_deg: 0.0,
      window: {
        left_px: core_center_x - 256,
        top_px: core_center_y - 256,
        width_px: 512,
        height_px: 512,
      },
      target: { ..core_target, contrast: 0.2, },
    },
    {
      x_deg: core_offset_deg,
      y_deg: 0.0,
      window: {
        left_px: core_center_x + 60 - 256,
        top_px: core_center_y - 256,
        width_px: 512,
        height_px: 512,
      },
      target: core_target,
    },
  ]
  let core_output : @frame.Window = {
    left_px: core_center_x - 60 - 256,
    top_px: core_center_y - 256,
    width_px: 632,
    height_px: 512,
  }
  let mut core_sink = 0
  let core_render = () => {
    let local_frame = try! @frame.generate_local_layout(
      display~,
      canvas_width_px=3840,
      canvas_height_px=2160,
      window=core_output,
      targets=core_placed,
      background~,
      mode=Nearest,
    )
    core_sink = local_frame.pixels.gray8[(256 * 632 + 316).to_int()].to_int()
  }
  core_render()
  let core_probe = core_sink
  let core_summary = @bench.single_bench(
    name="multi_target_local_4k",
    count~,
    core_render,
  )
  emit(
    backend,
    "multi_target_local_4k",
    core_summary,
    core_probe,
    core_sink,
    count,
    extended=true,
  )
  // Window-size series.
  emit_local_scenario(
    backend,
    count,
    display,
    background,
    "local_128_1080p",
    1920,
    1080,
    { left_px: 896, top_px: 476, width_px: 128, height_px: 128, },
    Nearest,
  )
  emit_local_scenario(
    backend,
    count,
    display,
    background,
    "local_256_1080p",
    1920,
    1080,
    { left_px: 832, top_px: 412, width_px: 256, height_px: 256, },
    Nearest,
  )
  emit_local_scenario(
    backend,
    count,
    display,
    background,
    "local_1024_1080p",
    1920,
    1080,
    { left_px: 448, top_px: 28, width_px: 1024, height_px: 1024, },
    Nearest,
    target={ ..extended_target(), sigma_u_deg: 0.4, sigma_v_deg: 0.4, },
  )
  emit_local_scenario(
    backend,
    count,
    display,
    background,
    "local_512_1080p_bayer",
    1920,
    1080,
    { left_px: 704, top_px: 284, width_px: 512, height_px: 512, },
    Bayer4,
  )
  // Parameter variation, batch rendering, and full-frame crop scan.
  emit_varying_scenario(backend, count, display, background)
  emit_batch_scenario(backend, count, display, background)
  emit_full_crop_scan_scenario(backend, count, display, background)
  // Target-count series at 4K local output (same 768x768 output window).
  emit_multi_count_scenario(backend, count, display, background, 1)
  emit_multi_count_scenario(backend, count, display, background, 3)
  emit_multi_count_scenario(backend, count, display, background, 5)
  emit_multi_count_scenario(backend, count, display, background, 9)
}
