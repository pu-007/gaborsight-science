///|
let robustness_seeds : Int32 = 200

///|
let staircase_accuracy : Double = 0.7937005259840998

///|
priv struct RobustCurve {
  label : String
  curve : @observer.Curve
  target : Double
}

///|
priv struct RobustConfig {
  label : String
  config : @staircase.SessionConfig
  start : Double
  min : Double
  max : Double
  linear : Bool
  decrease : Double
  increase : Double
  target_reversals : Int32
  max_valid_trials : Int32
  discard : Int32
  min_used : Int32
}

///|
fn make_curve(
  label : String,
  threshold : Double,
  slope : Double,
  guess_rate : Double,
  lapse_rate : Double,
) -> RobustCurve raise {
  let curve = @observer.Curve::new(threshold~, slope~, guess_rate~, lapse_rate~)
  let target = curve.level_for_accuracy(accuracy=staircase_accuracy)
  { label, curve, target, }
}

///|
fn make_linear(
  label : String,
  start : Double,
  min : Double,
  max : Double,
  step : Double,
  target_reversals : Int32,
  max_valid_trials : Int32,
  discard : Int32,
  min_used : Int32,
) -> RobustConfig raise {
  let config = @staircase.SessionConfig::new(
    start_level=start,
    min_level=min,
    max_level=max,
    step_domain=@staircase.Linear(decrease_step=step, increase_step=step),
    target_reversals~,
    max_valid_trials~,
    discard_initial_reversals=discard,
    min_used_reversals=min_used,
  )
  {
    label,
    config,
    start,
    min,
    max,
    linear: true,
    decrease: step,
    increase: step,
    target_reversals,
    max_valid_trials,
    discard,
    min_used,
  }
}

///|
fn make_geometric(
  label : String,
  start : Double,
  min : Double,
  max : Double,
  decrease_ratio : Double,
  increase_ratio : Double,
  target_reversals : Int32,
  max_valid_trials : Int32,
  discard : Int32,
  min_used : Int32,
) -> RobustConfig raise {
  let config = @staircase.SessionConfig::new(
    start_level=start,
    min_level=min,
    max_level=max,
    step_domain=@staircase.Geometric(decrease_ratio~, increase_ratio~),
    target_reversals~,
    max_valid_trials~,
    discard_initial_reversals=discard,
    min_used_reversals=min_used,
  )
  {
    label,
    config,
    start,
    min,
    max,
    linear: false,
    decrease: decrease_ratio,
    increase: increase_ratio,
    target_reversals,
    max_valid_trials,
    discard,
    min_used,
  }
}

///|
fn curve_line(item : RobustCurve) -> String {
  "curve label=\{item.label} threshold=\{item.curve.threshold} slope=\{item.curve.slope} guess=\{item.curve.guess_rate} lapse=\{item.curve.lapse_rate} target=\{item.target}"
}

///|
fn config_line(item : RobustConfig) -> String {
  let step = if item.linear {
    "domain=linear decrease_step=\{item.decrease} increase_step=\{item.increase}"
  } else {
    "domain=geometric decrease_ratio=\{item.decrease} increase_ratio=\{item.increase}"
  }
  "config label=\{item.label} start=\{item.start} min=\{item.min} max=\{item.max} \{step} target_reversals=\{item.target_reversals} max_valid_trials=\{item.max_valid_trials} discard_initial_reversals=\{item.discard} min_used_reversals=\{item.min_used}"
}

///|
fn ratio(numerator : Int32, denominator : Int32) -> Double {
  if denominator > 0 {
    numerator.to_double() / denominator.to_double()
  } else {
    0.0
  }
}

///|
fn ensemble_line(
  named : RobustCurve,
  config : RobustConfig,
  seeds : Int32,
) -> String raise {
  let thresholds : Array[Double] = []
  let mut sum_log10_sd = 0.0
  let mut log10_sd_count = 0
  let mut estimated = 0
  let mut no_valid = 0
  let mut not_stopped = 0
  let mut insufficient = 0
  let mut bound_dominated = 0
  let mut unrepresentable = 0
  let mut valid_total = 0
  let mut reversal_total = 0
  let mut bound_hits_total = 0
  let mut reversal_stops = 0
  let mut valid_limit_stops = 0
  let mut seed = 1L
  while seed <= seeds.to_int64() {
    let sim = @observer.simulate_session(
      curve=named.curve,
      config=config.config,
      seed~,
    )
    let estimate = sim.estimate
    valid_total += estimate.valid_count
    reversal_total += estimate.reversal_count
    bound_hits_total += estimate.bound_hit_count
    match sim.stop_reason {
      Some(ReversalTarget) => reversal_stops += 1
      Some(ValidTrialLimit) => valid_limit_stops += 1
      None => ()
    }
    match estimate.reason {
      Estimated => {
        estimated += 1
        match estimate.threshold {
          Some(value) => thresholds.push(value)
          None => ()
        }
        match estimate.log10_sd {
          Some(value) => {
            sum_log10_sd += value
            log10_sd_count += 1
          }
          None => ()
        }
      }
      NoValidResponses => no_valid += 1
      NotStopped => not_stopped += 1
      InsufficientReversals => insufficient += 1
      BoundDominated => bound_dominated += 1
      UnrepresentableThreshold => unrepresentable += 1
    }
    seed += 1L
  }
  let count = thresholds.length()
  let mut total = 0.0
  for value in thresholds {
    total += value
  }
  let mean = if count > 0 { total / count.to_double() } else { 0.0 }
  let mut squares = 0.0
  let mut squared_error = 0.0
  for value in thresholds {
    let delta = value - mean
    squares += delta * delta
    let error = value - named.target
    squared_error += error * error
  }
  let variance = if count > 1 { squares / (count - 1).to_double() } else { 0.0 }
  let rmse = if count > 0 {
    (squared_error / count.to_double()).sqrt()
  } else {
    0.0
  }
  let mean_log10_sd = if log10_sd_count > 0 {
    sum_log10_sd / log10_sd_count.to_double()
  } else {
    0.0
  }
  let mean_valid = valid_total.to_double() / seeds.to_double()
  let mean_reversals = reversal_total.to_double() / seeds.to_double()
  let bound_rate = if valid_total > 0 {
    bound_hits_total.to_double() / valid_total.to_double()
  } else {
    0.0
  }
  "ensemble curve=\{named.label} config=\{config.label} seeds=\{seeds} target=\{named.target} estimated=\{estimated} estimated_rate=\{ratio(estimated, seeds)} no_valid_responses=\{no_valid} not_stopped=\{not_stopped} insufficient_reversals=\{insufficient} bound_dominated=\{bound_dominated} unrepresentable_threshold=\{unrepresentable} mean_threshold=\{mean} bias=\{mean - named.target} variance=\{variance} rmse=\{rmse} mean_log10_sd=\{mean_log10_sd} mean_valid_trials=\{mean_valid} mean_reversals=\{mean_reversals} bound_hit_rate=\{bound_rate} reversal_stops=\{reversal_stops} valid_limit_stops=\{valid_limit_stops}"
}

///|
fn trajectory_lines(
  named : RobustCurve,
  config : RobustConfig,
  seeds : Int32,
) -> Array[String] raise {
  let max_trials = config.max_valid_trials.to_int()
  let levels : Array[Array[Double]] = []
  for _ in 0..<max_trials {
    levels.push([])
  }
  let mut seed = 1L
  while seed <= seeds.to_int64() {
    let sim = @observer.simulate_session(
      curve=named.curve,
      config=config.config,
      seed~,
    )
    for index, trial in sim.trials {
      if index < max_trials {
        levels[index].push(trial.level_after)
      }
    }
    seed += 1L
  }
  let lines : Array[String] = []
  for index in 0..<max_trials {
    let values = levels[index]
    if !values.is_empty() {
      let mut total = 0.0
      let mut total_error = 0.0
      for value in values {
        total += value
        total_error += @math.log10(value / named.target).abs()
      }
      let count = values.length().to_double()
      lines.push(
        "trajectory curve=\{named.label} config=\{config.label} trial=\{index + 1} n=\{values.length()} mean_level=\{total / count} mean_abs_log10_error=\{total_error / count}",
      )
    }
  }
  lines
}

///|
fn main {
  println(
    "staircase-robustness-v1 \{@observer.algorithm_version} \{@staircase.algorithm_version}",
  )
  let curves = [
    make_curve("baseline", 0.4, 2.0, 0.5, 0.02),
    make_curve("threshold-low", 0.25, 2.0, 0.5, 0.02),
    make_curve("threshold-high", 0.65, 2.0, 0.5, 0.02),
    make_curve("threshold-extreme", 0.95, 2.0, 0.5, 0.02),
    make_curve("guess-4afc", 0.4, 2.0, 0.25, 0.02),
    make_curve("lapse-high", 0.4, 2.0, 0.5, 0.1),
    make_curve("slope-shallow", 0.4, 1.2, 0.5, 0.02),
    make_curve("slope-steep", 0.4, 4.0, 0.5, 0.02),
  ]
  let configs = [
    make_linear("lab-short-linear", 0.4, 0.1, 0.9, 0.1, 2, 12, 0, 2),
    make_geometric("lab-short-geometric", 0.4, 0.1, 0.9, 0.5, 2.0, 2, 12, 0, 2),
    make_linear("research-linear-30", 0.4, 0.1, 0.9, 0.05, 4, 30, 1, 3),
    make_linear("research-linear-60", 0.4, 0.1, 0.9, 0.025, 6, 60, 1, 5),
  ]
  for curve in curves {
    println(curve_line(curve))
  }
  for config in configs {
    println(config_line(config))
  }
  for curve in curves {
    for config in configs {
      println(ensemble_line(curve, config, robustness_seeds))
    }
  }
  let baseline = curves[0]
  for config in configs {
    for line in trajectory_lines(baseline, config, robustness_seeds) {
      println(line)
    }
  }
}
