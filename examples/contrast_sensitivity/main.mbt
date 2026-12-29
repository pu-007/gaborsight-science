///|
fn show(label : String, threshold : Double) -> Unit raise {
  let prefix = "sensitivity \{label} \{threshold}"
  try @photometry.contrast_sensitivity(threshold~) catch {
    InvalidContrast => println("\{prefix} InvalidContrast")
    OutOfRange => println("\{prefix} OutOfRange")
    err => raise err
  } noraise {
    value => println("\{prefix} \{value}")
  }
}

///|
fn main {
  println("contrast-sensitivity-v1")
  let below_one = (1.0.reinterpret_as_int64() - 1L).reinterpret_as_double()
  for
    (label, value) in [
      ("one", 1.0),
      ("half", 0.5),
      ("eighth", 0.125),
      ("tenth", 0.1),
      ("below_one", below_one),
      ("min_normal", 2.2250738585072014e-308),
      ("small_finite", 1.0e-308),
      ("overflow_1e-309", 1.0e-309),
      ("min_subnormal", 5.0e-324),
      ("zero", 0.0),
      ("negative", -0.1),
      ("above_one", 1.0000000000000002),
      ("nan", @double.not_a_number),
      ("infinity", @double.infinity),
      ("negative_infinity", @double.neg_infinity),
    ] {
    show(label, value)
  }
}
