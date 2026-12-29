///|
let default_benchmark_count : UInt32 = 5

///|
fn emit(
  backend : String,
  name : String,
  summary : @bench.Summary,
  probe : Int32,
  last : Int32,
  count : UInt32,
  verify_last~ : Bool = true,
  renders_per_call~ : Int32 = 1,
  extended~ : Bool = false,
) -> Unit raise {
  if verify_last {
    guard last == probe else { fail("repeated render changed the probe pixel") }
  }
  let row : Json = if extended {
    {
      "name": name,
      "backend": backend,
      "count": count,
      "probe": probe,
      "renders_per_call": renders_per_call,
      "summary": @json.to_json(summary),
    }
  } else {
    {
      "name": name,
      "backend": backend,
      "count": count,
      "probe": probe,
      "summary": @json.to_json(summary),
    }
  }
  println(row.stringify())
}

///|
fn main {
  let args = @env.args()
  let mut backend = "unspecified"
  for index, arg in args {
    if arg == "--backend" && index + 1 < args.length() {
      let value = args[index + 1]
      if !value.is_empty() {
        backend = value
      }
    }
  }
  let suite = match option_value(args, "--suite") {
    Some(value) => value
    None => "core"
  }
  let count = parse_bench_count(args, default_benchmark_count)
  let display = try! @geometry.Display::new(
    reference_mm=85.6,
    reference_px=802,
    distance_mm=500,
  )
  let background = try! @photometry.LinearLight::new(0.5)
  if suite == "extended" {
    try! run_extended(backend, count, display, background)
    return
  }
  guard suite == "core" else {
    fail("unknown --suite \{suite} (expected core or extended)")
  }
  let target : @frame.Target = {
    frequency_cpd: 6.0,
    sigma_u_deg: 0.2,
    sigma_v_deg: 0.2,
    direction_deg: 0.0,
    phase_deg: 0.0,
    contrast: 0.4,
  }
  let mut sink = 0
  for
    (name, width, height, left, top) in [
      ("full_1080p", 1920, 1080, 704, 284),
      ("full_1440p", 2560, 1440, 1024, 464),
    ] {
    let window : @frame.Window = {
      left_px: left,
      top_px: top,
      width_px: 512,
      height_px: 512,
    }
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
    emit(backend, name, summary, probe, sink, count)
  }
  for
    (name, width, height, left, top) in [
      ("local_512_1080p", 1920, 1080, 704, 284),
      ("local_512_1440p", 2560, 1440, 1024, 464),
      ("local_512_4k", 3840, 2160, 1664, 824),
    ] {
    let window : @frame.Window = {
      left_px: left,
      top_px: top,
      width_px: 512,
      height_px: 512,
    }
    let render = () => {
      let frame = try! @frame.generate_local_stimulus(
        display~,
        canvas_width_px=width,
        canvas_height_px=height,
        window~,
        target~,
        background~,
        mode=Nearest,
      )
      sink = frame.pixels.gray8[(256 * 512 + 256).to_int()].to_int()
    }
    render()
    let probe = sink
    let summary = @bench.single_bench(name~, count~, render)
    emit(backend, name, summary, probe, sink, count)
  }
  let center_x = 1920
  let center_y = 1080
  let offset_deg = try! display.position_deg(offset_px=60.0)
  let placed : ReadOnlyArray[@frame.PlacedTarget] = [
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
  let output : @frame.Window = {
    left_px: center_x - 60 - 256,
    top_px: center_y - 256,
    width_px: 632,
    height_px: 512,
  }
  let render = () => {
    let frame = try! @frame.generate_local_layout(
      display~,
      canvas_width_px=3840,
      canvas_height_px=2160,
      window=output,
      targets=placed,
      background~,
      mode=Nearest,
    )
    sink = frame.pixels.gray8[(256 * 632 + 316).to_int()].to_int()
  }
  render()
  let probe = sink
  let multi = @bench.single_bench(name="multi_target_local_4k", count~, render)
  emit(backend, "multi_target_local_4k", multi, probe, sink, count)
}
