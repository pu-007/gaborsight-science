///|
/// Synthetic fullscreen canvas. Convert CSS to drawing-buffer pixels once.
fn desktop(width_px : Int32, height_px : Int32) -> @screen.Display raise {
  let scale = width_px.to_double() / 1920
  guard scale == height_px.to_double() / 1080 else { fail("non-uniform scale") }
  let d = @screen.Display::new(
    reference_mm=85.60,
    reference_px=428 * scale,
    distance_mm=500,
  )
  @screen.check_bounds(
    image_width_px=width_px,
    image_height_px=height_px,
    center_x_px=0,
    center_y_px=0,
    width_px=width_px.to_double(),
    height_px=height_px.to_double(),
  )
  let field = d.width_deg(width_px=width_px.to_double())
  println("desktop \{width_px} px = \{field} deg")
  d
}

///|
fn show_sampling(
  d : @screen.Display,
  a : Double,
  b : Double,
  frequency_cpd : Double,
) -> Unit raise {
  let label = "\{a} \{b} px \{frequency_cpd} cpd"
  try d.check_sampling(min_px=a, max_px=b, frequency_cpd~) catch {
    @screen.Undersampled(pixels_per_cycle~) =>
      println("reject \{label} = \{pixels_per_cycle} px/cycle")
    err => raise err
  } noraise {
    period => println("pass \{label} = \{period} px/cycle")
  }
}

///|
fn main {
  ignore(desktop(1920, 1080))
  let d = desktop(3840, 2160)
  // Pure geometric probes can exceed the drawable area.
  for p in [1.0, 856.0, 5000.0, 10000.0] {
    let angle = d.width_deg(width_px=p)
    println("width \{p} px = \{angle} deg")
  }
  for x in [-10000.0, -5000.0, -1500.0, 0.0, 1500.0, 5000.0, 10000.0] {
    let angle = d.position_deg(offset_px=x)
    println("position \{x} px = \{angle} deg")
  }
  for (a, b) in [(-5000.0, 5000.0), (5000.0, 10000.0), (-1750.0, -1500.0)] {
    let gap = d.separation_deg(a_px=a, b_px=b)
    println("gap \{a} \{b} px = \{gap} deg")
  }
  for angle in [1.0, 90.0, 150.0, 179.99999904632568, 179.99999999999997] {
    let width = d.width_px(width_deg=angle)
    println("width \{angle} deg = \{width} px")
  }
  for angle in [-75.0, -45.0, 1.0, 45.0, 75.0] {
    let x = d.offset_px(position_deg=angle)
    println("position \{angle} deg = \{x} px")
  }
  for
    (a, b) in [
      (0.0, 0.0),
      (1500.0, 1500.0),
      (-1920.0, -1500.0),
      (-1800.0, 1600.0),
    ] {
    show_sampling(d, a, b, 45)
  }
  // Report the immediate neighbours of two off-axis rejection thresholds.
  for (scale, x) in [(5100.0, 1805.0), (500.0, 1096.0)] {
    let probe = @screen.Display::new(
      reference_mm=1,
      reference_px=1,
      distance_mm=scale,
    )
    let bits = probe.nyquist_cpd(min_px=x, max_px=x + 1).reinterpret_as_int64()
    for delta in [-1L, 0L, 1L] {
      show_sampling(probe, x, x + 1, (bits + delta).reinterpret_as_double())
    }
  }
}
