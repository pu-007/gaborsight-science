///|
let levels : Array[Double] = [0.1, 0.2, 0.25, 0.3, 0.4, 0.5, 0.65, 0.8]

///|
let trials_per_level : Int32 = 20

///|
let fit_seed : Int64 = 4242L

///|
let bootstrap_replications : Int32 = 24

///|
let chi_square_95 : Double = 3.841458820694124

///|
fn reason_curve(
  threshold : Double,
  slope : Double,
  guess_rate : Double,
  lapse_rate : Double,
) -> @observer.Curve raise {
  @observer.Curve::new(threshold~, slope~, guess_rate~, lapse_rate~)
}

///|
fn log_likelihood(
  observations : Array[@fit.Observation],
  curve : @observer.Curve,
) -> Double raise {
  let mut total = 0.0
  for observation in observations {
    let p = curve.probability(level=observation.level)
    let q = if observation.correct { p } else { 1.0 - p }
    let safe = if q < 1.0e-15 {
      1.0e-15
    } else if q > 1.0 - 1.0e-15 {
      1.0 - 1.0e-15
    } else {
      q
    }
    total += @math.ln(safe)
  }
  total
}

///|
fn sample_observations(
  curve : @observer.Curve,
  seed : Int64,
) -> (Array[@fit.Observation], Int64) raise {
  let observations : Array[@fit.Observation] = []
  let mut observer = @observer.Observer::new(curve~, seed~)
  for level in levels {
    for _ in 0..<trials_per_level {
      let (next, response) = observer.respond(level~)
      observer = next
      observations.push(
        @fit.Observation::new(level~, correct=response.correct) catch {
          _ => fail("invalid synthetic observation")
        },
      )
    }
  }
  (observations, observer.state())
}

///|
fn profile(
  observations : Array[@fit.Observation],
  fitted : @fit.Fit,
  parameter : String,
  values : Array[Double],
) -> Unit raise {
  let rates = fitted.curve
  let mle = log_likelihood(observations, rates)
  let mut inside_low : Double? = None
  let mut inside_high : Double? = None
  for value in values {
    let curve = if parameter == "threshold" {
      reason_curve(
        value,
        fitted.curve.slope,
        fitted.curve.guess_rate,
        fitted.curve.lapse_rate,
      )
    } else {
      reason_curve(
        fitted.curve.threshold,
        value,
        fitted.curve.guess_rate,
        fitted.curve.lapse_rate,
      )
    }
    let ll = log_likelihood(observations, curve)
    let deviance = 2.0 * (mle - ll)
    let inside = deviance <= chi_square_95
    if inside {
      match inside_low {
        None => inside_low = Some(value)
        Some(_) => ()
      }
      inside_high = Some(value)
    }
    println(
      "profile parameter=\{parameter} value=\{value} log_likelihood=\{ll} deviance=\{deviance} inside95=\{inside}",
    )
  }
  let low_text = match inside_low {
    Some(value) => "\{value}"
    None => "none"
  }
  let high_text = match inside_high {
    Some(value) => "\{value}"
    None => "none"
  }
  println(
    "profile95 parameter=\{parameter} low=\{low_text} high=\{high_text} mle_log_likelihood=\{mle} chi_square_95=\{chi_square_95}",
  )
}

///|
fn fit_or_none(
  observations : Array[@fit.Observation],
  config : @fit.FitConfig,
) -> @fit.Fit? {
  let mut result : @fit.Fit? = None
  try
    @fit.fit_weibull(ReadOnlyArray::from_iter(observations.iter()), config~)
  catch {
    _ => ()
  } noraise {
    value => result = Some(value)
  }
  result
}

///|
fn main {
  println(
    "likelihood-diagnostics-v1 \{@observer.algorithm_version} \{@fit.algorithm_version}",
  )
  let truth = @observer.Curve::new(
    threshold=0.4,
    slope=2.0,
    guess_rate=0.5,
    lapse_rate=0.02,
  )
  println(
    "config seed=\{fit_seed} trials_per_level=\{trials_per_level} levels=0.1,0.2,0.25,0.3,0.4,0.5,0.65,0.8 truth_threshold=0.4 truth_slope=2 guess_rate=0.5 lapse_rate=0.02 bootstrap_replications=\{bootstrap_replications} bootstrap_seed_base=5000",
  )
  let (observations, final_state) = sample_observations(truth, fit_seed)
  println(
    "observations count=\{observations.length()} final_state=\{final_state}",
  )
  let config = @fit.FitConfig::new(
    guess_rate=0.5,
    lapse_rate=0.02,
    threshold_min=0.05,
    threshold_max=2.0,
    slope_min=0.25,
    slope_max=8.0,
  )
  let fit = @fit.fit_weibull(
    ReadOnlyArray::from_iter(observations.iter()),
    config~,
  )
  let recomputed = log_likelihood(observations, fit.curve)
  println(
    "fit threshold=\{fit.curve.threshold} slope=\{fit.curve.slope} guess_rate=\{fit.curve.guess_rate} lapse_rate=\{fit.curve.lapse_rate} log_likelihood=\{fit.log_likelihood} evaluations=\{fit.evaluations} at_boundary=\{fit.at_boundary}",
  )
  println(
    "check log_likelihood_mle=\{recomputed} fit_log_likelihood=\{fit.log_likelihood} abs_delta=\{(recomputed - fit.log_likelihood).abs()}",
  )
  // Per-level table for the fitted curve.
  let mut offset = 0
  for level in levels {
    let mut correct = 0
    for i in 0..<trials_per_level {
      if observations[offset + i].correct {
        correct += 1
      }
    }
    offset += trials_per_level
    let proportion = correct.to_double() / trials_per_level.to_double()
    let fitted_probability = fit.curve.probability(level~)
    println(
      "level_table level=\{level} trials=\{trials_per_level} correct=\{correct} proportion=\{proportion} fitted_probability=\{fitted_probability}",
    )
  }
  let threshold_grid : Array[Double] = []
  for i in 0..<=100 {
    threshold_grid.push(0.15 + i.to_double() * 0.005)
  }
  profile(observations, fit, "threshold", threshold_grid)
  let slope_grid : Array[Double] = []
  for i in 0..<=52 {
    slope_grid.push(0.4 + i.to_double() * 0.05)
  }
  profile(observations, fit, "slope", slope_grid)
  // Goodness-of-fit statistics against the saturated per-level model.
  let mut pearson = 0.0
  let mut deviance = 0.0
  let mut saturated = 0.0
  offset = 0
  for level in levels {
    let mut correct = 0
    for i in 0..<trials_per_level {
      if observations[offset + i].correct {
        correct += 1
      }
    }
    offset += trials_per_level
    let n = trials_per_level.to_double()
    let k = correct.to_double()
    let p = fit.curve.probability(level~)
    let expected_yes = n * p
    let expected_no = n * (1.0 - p)
    let delta_yes = k - expected_yes
    let delta_no = n - k - expected_no
    pearson += delta_yes * delta_yes / expected_yes +
      delta_no * delta_no / expected_no
    if correct > 0 {
      deviance += 2.0 * k * @math.ln(k / expected_yes)
      saturated += k * @math.ln(k / n)
    }
    if correct < trials_per_level {
      deviance += 2.0 * (n - k) * @math.ln((n - k) / expected_no)
      saturated += (n - k) * @math.ln((n - k) / n)
    }
  }
  let deviance_from_ll = 2.0 * (saturated - fit.log_likelihood)
  println(
    "gof levels=\{levels.length()} trials=\{observations.length()} pearson=\{pearson} deviance=\{deviance} df=\{levels.length() - 2} saturated_log_likelihood=\{saturated} deviance_from_ll=\{deviance_from_ll}",
  )
  // Parametric bootstrap from the fitted curve with deterministic seeds.
  let thresholds : Array[Double] = []
  let slopes : Array[Double] = []
  let mut failures = 0
  let mut boundary_count = 0
  for index in 1..<=bootstrap_replications {
    let seed = (5000 + index).to_int64()
    let (sample, _) = sample_observations(fit.curve, seed)
    match fit_or_none(sample, config) {
      Some(refit) => {
        if refit.at_boundary {
          boundary_count += 1
        }
        thresholds.push(refit.curve.threshold)
        slopes.push(refit.curve.slope)
        println(
          "bootstrap_sample index=\{index} seed=\{seed} threshold=\{refit.curve.threshold} slope=\{refit.curve.slope} evaluations=\{refit.evaluations} at_boundary=\{refit.at_boundary}",
        )
      }
      None => failures += 1
    }
  }
  let (mean_threshold, sd_threshold) = mean_sd(thresholds)
  let (mean_slope, sd_slope) = mean_sd(slopes)
  println(
    "bootstrap replications=\{bootstrap_replications} successes=\{thresholds.length()} failures=\{failures} at_boundary=\{boundary_count} mean_threshold=\{mean_threshold} sd_threshold=\{sd_threshold} mean_slope=\{mean_slope} sd_slope=\{sd_slope}",
  )
}

///|
fn mean_sd(values : Array[Double]) -> (Double, Double) {
  let n = values.length()
  if n == 0 {
    return (0.0, 0.0)
  }
  let mut total = 0.0
  for value in values {
    total += value
  }
  let mean = total / n.to_double()
  if n < 2 {
    return (mean, 0.0)
  }
  let mut squares = 0.0
  for value in values {
    let delta = value - mean
    squares += delta * delta
  }
  (mean, (squares / (n - 1).to_double()).sqrt())
}
