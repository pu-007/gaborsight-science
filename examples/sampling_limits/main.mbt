///|
fn emit_sampling(
  display : @geometry.Display,
  region : String,
  min_px : Double,
  max_px : Double,
  frequency_cpd : Double,
) -> Unit raise {
  let prefix = "check region=\{region} min_px=\{min_px} max_px=\{max_px} frequency_cpd=\{frequency_cpd}"
  try display.check_sampling(min_px~, max_px~, frequency_cpd~) catch {
    @geometry.Undersampled(pixels_per_cycle~) =>
      println("\{prefix} result=reject pixels_per_cycle=\{pixels_per_cycle}")
    err => raise err
  } noraise {
    pixels_per_cycle =>
      println("\{prefix} result=pass pixels_per_cycle=\{pixels_per_cycle}")
  }
}

///|
fn main {
  println("sampling-limits-v1")
  let display = @geometry.Display::new(
    reference_mm=85.60,
    reference_px=428.0,
    distance_mm=500.0,
  )
  println(
    "display reference_mm=85.60 reference_px=428 distance_mm=500 px_per_mm=\{display.px_per_mm()}",
  )
  for x in [0.0, 250.0, 500.0, 750.0, 1000.0, 1250.0, 1500.0, 1750.0, 2000.0] {
    let limit = display.nyquist_cpd(min_px=x, max_px=x)
    println("nyquist x_px=\{x} frequency_cpd=\{limit}")
  }
  let centered_nyquist = display.nyquist_cpd(min_px=-256.0, max_px=256.0)
  let offaxis_nyquist = display.nyquist_cpd(min_px=1000.0, max_px=1256.0)
  println(
    "region region=centered min_px=-256 max_px=256 nyquist_cpd=\{centered_nyquist}",
  )
  println(
    "region region=offaxis min_px=1000 max_px=1256 nyquist_cpd=\{offaxis_nyquist}",
  )
  for frequency in [4.0, 8.0, 12.0, 16.0, 20.0, 24.0, 28.0] {
    emit_sampling(display, "centered", -256.0, 256.0, frequency)
    emit_sampling(display, "offaxis", 1000.0, 1256.0, frequency)
  }
  let bits = centered_nyquist.reinterpret_as_int64()
  for delta in [-1L, 0L, 1L] {
    let frequency = (bits + delta).reinterpret_as_double()
    emit_sampling(display, "boundary", -256.0, 256.0, frequency)
  }
}
