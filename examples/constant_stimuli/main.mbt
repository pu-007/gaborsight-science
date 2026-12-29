///|
let levels : Array[Double] = [0.1, 0.2, 0.25, 0.4, 0.5, 0.6, 0.75, 0.9]

///|
let trials_per_level : Int32 = 20

///|
fn main {
  println(
    "constant-stimuli-v1 \{@observer.algorithm_version} \{@fit.algorithm_version}",
  )
  let truth = @observer.Curve::new(
    threshold=0.4,
    slope=2.0,
    guess_rate=0.5,
    lapse_rate=0.02,
  )
  let seed = 2025L
  println(
    "config seed=\{seed} trials_per_level=\{trials_per_level} levels=0.1,0.2,0.25,0.4,0.5,0.6,0.75,0.9 truth_threshold=0.4 truth_slope=2 guess_rate=0.5 lapse_rate=0.02",
  )
  let observations : Array[@fit.Observation] = []
  let counts : Array[Int32] = Array(capacity=levels.length())
  for _ in levels {
    counts.push(0)
  }
  let mut observer = @observer.Observer::new(curve=truth, seed~)
  for level_index in 0..<levels.length() {
    let level = levels[level_index]
    for _ in 0..<trials_per_level {
      let (next, response) = observer.respond(level~)
      observer = next
      if response.correct {
        counts[level_index] += 1
      }
      observations.push(
        @fit.Observation::new(level~, correct=response.correct) catch {
          _ => fail("invalid synthetic observation")
        },
      )
    }
  }
  println(
    "observations count=\{observations.length()} final_state=\{observer.state()}",
  )
  for level_index in 0..<levels.length() {
    let level = levels[level_index]
    let correct = counts[level_index]
    let proportion = correct.to_double() / trials_per_level.to_double()
    let model = truth.probability(level~)
    println(
      "level value=\{level} trials=\{trials_per_level} correct=\{correct} proportion=\{proportion} model_probability=\{model}",
    )
  }
  let config = @fit.FitConfig::new(
    guess_rate=0.5,
    lapse_rate=0.02,
    threshold_min=0.05,
    threshold_max=1.5,
    slope_min=0.5,
    slope_max=5.0,
  )
  let fit = @fit.fit_weibull(
    ReadOnlyArray::from_iter(observations.iter()),
    config~,
  )
  println(
    "fit threshold=\{fit.curve.threshold} slope=\{fit.curve.slope} guess_rate=\{fit.curve.guess_rate} lapse_rate=\{fit.curve.lapse_rate} log_likelihood=\{fit.log_likelihood} evaluations=\{fit.evaluations} at_boundary=\{fit.at_boundary}",
  )
  let true_level = truth.level_for_accuracy(accuracy=0.75)
  let fit_level = fit.curve.level_for_accuracy(accuracy=0.75)
  println(
    "threshold75 true=\{true_level} fit=\{fit_level} abs_error=\{(fit_level - true_level).abs()}",
  )
}
