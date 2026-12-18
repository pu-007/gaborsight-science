///|
// Emit one row per synthetic pixel center. No device geometry or encoding.
fn main {
  let background = @photometry.LinearLight::new(0.5)
  println("field x_deg y_deg linear")
  for
    (name, direction, phase, contrast) in [
      ("x", 0.0, 0.0, 0.4),
      ("y", 90.0, 0.0, 0.4),
      ("oblique", 30.0, 60.0, 0.4),
      ("flat", 30.0, 60.0, 0.0),
    ] {
    let patch = @stimulus.Gabor::new(
      frequency_cpd=2,
      sigma_u_deg=0.5,
      sigma_v_deg=0.25,
      direction_deg=direction,
      phase_deg=phase,
      background~,
      contrast~,
    )
    for row in 0..<=128 {
      let y_deg = (64 - row).to_double() / 64
      for column in 0..<=128 {
        let x_deg = (column - 64).to_double() / 64
        let light = patch.sample(x_deg~, y_deg~)
        println("\{name} \{x_deg} \{y_deg} \{light.value}")
      }
    }
  }
}
