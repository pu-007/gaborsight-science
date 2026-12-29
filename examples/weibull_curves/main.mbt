///|
fn curve_line(label : String, curve : @observer.Curve) -> String {
  "curve label=\{label} threshold=\{curve.threshold} slope=\{curve.slope} guess_rate=\{curve.guess_rate} lapse_rate=\{curve.lapse_rate}"
}

///|
fn show_accuracy(
  label : String,
  curve : @observer.Curve,
  accuracy : Double,
) -> Unit raise {
  let prefix = "accuracy label=\{label} accuracy=\{accuracy}"
  try curve.level_for_accuracy(accuracy~) catch {
    @observer.InvalidAccuracy => println("\{prefix} InvalidAccuracy")
    err => raise err
  } noraise {
    level => println("\{prefix} level=\{level}")
  }
}

///|
fn main {
  println("weibull-curves-v1 \{@observer.algorithm_version}")
  let curves : Array[(String, @observer.Curve)] = [
    (
      "baseline",
      @observer.Curve::new(
        threshold=0.4,
        slope=2.0,
        guess_rate=0.5,
        lapse_rate=0.02,
      ),
    ),
    (
      "shallow",
      @observer.Curve::new(
        threshold=0.4,
        slope=1.2,
        guess_rate=0.5,
        lapse_rate=0.02,
      ),
    ),
    (
      "steep",
      @observer.Curve::new(
        threshold=0.4,
        slope=4.0,
        guess_rate=0.5,
        lapse_rate=0.02,
      ),
    ),
    (
      "guess4afc",
      @observer.Curve::new(
        threshold=0.4,
        slope=2.0,
        guess_rate=0.25,
        lapse_rate=0.02,
      ),
    ),
    (
      "lapsehigh",
      @observer.Curve::new(
        threshold=0.4,
        slope=2.0,
        guess_rate=0.5,
        lapse_rate=0.1,
      ),
    ),
  ]
  for entry in curves {
    println(curve_line(entry.0, entry.1))
  }
  for entry in curves {
    for accuracy in [0.6, 0.75, 0.9, 0.95] {
      show_accuracy(entry.0, entry.1, accuracy)
    }
  }
  for entry in curves {
    for i in 0..<=100 {
      let level = i.to_double() / 100.0
      let probability = entry.1.probability(level~)
      println(
        "curve_probability label=\{entry.0} level=\{level} probability=\{probability}",
      )
    }
  }
}
