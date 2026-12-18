///|
fn main {
  for n in [2.0, 3.0, 4.0, 8.0] {
    let gap = @science.Wavelengths(n).degrees(frequency_cpd=6.0, sigma_deg=0.7) catch {
      err => abort(err.to_string())
    }
    println("\{n} wavelengths at 6 cpd = \{gap} deg")
  }
}
