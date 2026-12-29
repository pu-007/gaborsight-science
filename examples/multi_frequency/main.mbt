///|
fn sampling_ok(
  display : @geometry.Display,
  min_px : Double,
  max_px : Double,
  frequency_cpd : Double,
) -> (Bool, Double) raise {
  let mut accepted = false
  let mut period = 0.0
  try display.check_sampling(min_px~, max_px~, frequency_cpd~) catch {
    @geometry.Undersampled(pixels_per_cycle~) => period = pixels_per_cycle
    err => raise err
  } noraise {
    value => {
      accepted = true
      period = value
    }
  }
  (accepted, period)
}

///|
fn main {
  println("multi-frequency-v1 synthetic_teaching_data=true")
  let display = @geometry.Display::new(
    reference_mm=85.60,
    reference_px=428.0,
    distance_mm=500.0,
  )
  let nyquist = display.nyquist_cpd(min_px=-256.0, max_px=256.0)
  println(
    "display reference_mm=85.60 reference_px=428 distance_mm=500 window_min_px=-256 window_max_px=256 nyquist_cpd=\{nyquist}",
  )
  let frequencies = [1.0, 2.0, 4.0, 8.0, 16.0, 24.0]
  // Illustrative synthetic detection thresholds only; not human measurements.
  let thresholds = [0.018, 0.008, 0.005, 0.009, 0.022, 0.06]
  for i in 0..<frequencies.length() {
    let frequency = frequencies[i]
    let threshold = thresholds[i]
    let (accepted, pixels_per_cycle) = sampling_ok(
      display, -256.0, 256.0, frequency,
    )
    let sensitivity = @photometry.contrast_sensitivity(threshold~)
    println(
      "frequency value=\{frequency} sampling_ok=\{accepted} pixels_per_cycle=\{pixels_per_cycle} threshold=\{threshold} sensitivity=\{sensitivity}",
    )
  }
}
