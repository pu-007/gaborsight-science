///|
fn bool_text(value : Bool) -> String {
  if value {
    "true"
  } else {
    "false"
  }
}

///|
fn step_name(step : @staircase.Step) -> String {
  match step {
    Hold => "Hold"
    Decrease => "Decrease"
    Increase => "Increase"
  }
}

///|
fn stop_name(stop : @staircase.StopReason?) -> String {
  match stop {
    Some(ReversalTarget) => "ReversalTarget"
    Some(ValidTrialLimit) => "ValidTrialLimit"
    None => "none"
  }
}

///|
fn reason_name(reason : @staircase.EstimateReason) -> String {
  match reason {
    Estimated => "Estimated"
    NoValidResponses => "NoValidResponses"
    NotStopped => "NotStopped"
    InsufficientReversals => "InsufficientReversals"
    BoundDominated => "BoundDominated"
    UnrepresentableThreshold => "UnrepresentableThreshold"
  }
}

///|
fn option_double(value : Double?) -> String {
  match value {
    Some(number) => "\{number}"
    None => "none"
  }
}

///|
fn main {
  let curve = @observer.Curve::new(
    threshold=0.4,
    slope=2.0,
    guess_rate=0.5,
    lapse_rate=0.02,
  )
  println("\{@observer.algorithm_version} \{@fit.algorithm_version}")
  println(
    "curve threshold=\{curve.threshold} slope=\{curve.slope} guess_rate=\{curve.guess_rate} lapse_rate=\{curve.lapse_rate}",
  )
  for level in [0.0, 0.1, 0.2, 0.4, 0.6, 0.8, 1.0] {
    let p = curve.probability(level~)
    println("probability \{level} \{p}")
  }
  for accuracy in [0.6, 0.75, 0.9, 0.95] {
    let level = curve.level_for_accuracy(accuracy~)
    println("accuracy \{accuracy} \{level}")
  }
  let config = @staircase.SessionConfig::new(
    start_level=0.5,
    min_level=0.1,
    max_level=0.9,
    step_domain=@staircase.Linear(decrease_step=0.1, increase_step=0.1),
    target_reversals=2,
    max_valid_trials=12,
    discard_initial_reversals=0,
    min_used_reversals=2,
  )
  let sim = @observer.simulate_session(curve~, config~, seed=12345L)
  println(
    "sim seed=12345 start=0.5 min=0.1 max=0.9 domain=linear decrease_step=0.1 increase_step=0.1 target_reversals=2 max_valid_trials=12 discard_initial_reversals=0 min_used_reversals=2",
  )
  println(
    "trial\tindex\tlevel_before\tprobability\tuniform\tcorrect\tstep\tlevel_after\tmoved\treversal\tstate_before\tstate_after",
  )
  for trial in sim.trials {
    println(
      "\{trial.index}\t\{trial.level_before}\t\{trial.probability}\t\{trial.uniform}\t\{bool_text(trial.correct)}\t\{step_name(trial.step)}\t\{trial.level_after}\t\{bool_text(trial.moved)}\t\{bool_text(trial.reversal)}\t\{trial.state_before}\t\{trial.state_after}",
    )
  }
  let estimate = sim.estimate
  println(
    "estimate reason=\{reason_name(estimate.reason)} threshold=\{option_double(estimate.threshold)} log10_sd=\{option_double(estimate.log10_sd)} valid=\{estimate.valid_count} reversals=\{estimate.reversal_count} used=\{estimate.used_reversal_count} bound_hits=\{estimate.bound_hit_count} stop=\{stop_name(sim.stop_reason)}",
  )
  let mut observer = @observer.Observer::new(curve~, seed=12345L)
  let observations : Array[@fit.Observation] = []
  println("obs level correct probability uniform")
  for level in [0.1, 0.2, 0.3, 0.4, 0.5, 0.6, 0.8, 1.0] {
    for _ in 0..<24 {
      let (next, response) = observer.respond(level~)
      observer = next
      println(
        "obs \{level} \{bool_text(response.correct)} \{response.probability} \{response.uniform}",
      )
      observations.push(
        @fit.Observation::new(level~, correct=response.correct) catch {
          _ => panic()
        },
      )
    }
  }
  let fit_config = @fit.FitConfig::new(
    guess_rate=0.5,
    lapse_rate=0.02,
    threshold_min=0.1,
    threshold_max=1.0,
    slope_min=0.5,
    slope_max=4.0,
  )
  let fit = @fit.fit_weibull(
    ReadOnlyArray::from_iter(observations.iter()),
    config=fit_config,
  )
  println(
    "fit threshold=\{fit.curve.threshold} slope=\{fit.curve.slope} guess_rate=\{fit.curve.guess_rate} lapse_rate=\{fit.curve.lapse_rate} log_likelihood=\{fit.log_likelihood} evaluations=\{fit.evaluations} at_boundary=\{bool_text(fit.at_boundary)}",
  )
  let target = curve.level_for_accuracy(accuracy=0.75)
  let base = @staircase.SessionConfig::new(
    start_level=0.5,
    min_level=0.1,
    max_level=0.9,
    step_domain=@staircase.Linear(decrease_step=0.1, increase_step=0.1),
    target_reversals=2,
    max_valid_trials=12,
    discard_initial_reversals=0,
    min_used_reversals=2,
  )
  let fine = @staircase.SessionConfig::new(
    start_level=0.5,
    min_level=0.1,
    max_level=0.9,
    step_domain=@staircase.Linear(decrease_step=0.05, increase_step=0.05),
    target_reversals=2,
    max_valid_trials=24,
    discard_initial_reversals=0,
    min_used_reversals=2,
  )
  let low_start = @staircase.SessionConfig::new(
    start_level=0.3,
    min_level=0.1,
    max_level=0.9,
    step_domain=@staircase.Linear(decrease_step=0.1, increase_step=0.1),
    target_reversals=3,
    max_valid_trials=18,
    discard_initial_reversals=0,
    min_used_reversals=3,
  )
  let geometric = @staircase.SessionConfig::new(
    start_level=0.5,
    min_level=0.1,
    max_level=0.9,
    step_domain=@staircase.Geometric(decrease_ratio=0.8, increase_ratio=1.25),
    target_reversals=2,
    max_valid_trials=24,
    discard_initial_reversals=0,
    min_used_reversals=2,
  )
  for
    entry in [
      ("linear-base", base),
      ("linear-fine", fine),
      ("linear-start03-rev3", low_start),
      ("geometric", geometric),
    ] {
    println(ensemble_line(entry.0, curve, entry.1, 200, target))
  }
}

///|
fn ensemble_line(
  label : String,
  curve : @observer.Curve,
  config : @staircase.SessionConfig,
  seeds : Int32,
  target : Double,
) -> String raise {
  let thresholds : Array[Double] = []
  let mut sum_log10_sd = 0.0
  let mut log10_sd_count = 0
  let mut estimated = 0
  let mut bound_hits = 0
  let mut valid = 0
  let mut reversal_stops = 0
  let mut valid_limit_stops = 0
  let mut seed = 1L
  while seed <= seeds.to_int64() {
    let sim = @observer.simulate_session(curve~, config~, seed~)
    let estimate = sim.estimate
    valid += estimate.valid_count
    bound_hits += estimate.bound_hit_count
    match sim.stop_reason {
      Some(ReversalTarget) => reversal_stops += 1
      Some(ValidTrialLimit) => valid_limit_stops += 1
      None => ()
    }
    if estimate.reason is @staircase.Estimated {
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
    seed += 1
  }
  let count = thresholds.length()
  let mut total = 0.0
  for value in thresholds {
    total += value
  }
  let mean = if count > 0 { total / count.to_double() } else { 0.0 }
  let mut squares = 0.0
  for value in thresholds {
    let delta = value - mean
    squares += delta * delta
  }
  let sd = if count > 1 {
    (squares / (count - 1).to_double()).sqrt()
  } else {
    0.0
  }
  let mean_log10_sd = if log10_sd_count > 0 {
    sum_log10_sd / log10_sd_count.to_double()
  } else {
    0.0
  }
  let bound_rate = if valid > 0 {
    bound_hits.to_double() / valid.to_double()
  } else {
    0.0
  }
  let mean_valid = valid.to_double() / seeds.to_double()
  "ensemble label=\{label} seeds=\{seeds} target=\{target} estimated=\{estimated} mean_threshold=\{mean} bias=\{mean - target} sd_threshold=\{sd} mean_log10_sd=\{mean_log10_sd} bound_hit_rate=\{bound_rate} mean_valid=\{mean_valid} reversal_stops=\{reversal_stops} valid_limit_stops=\{valid_limit_stops}"
}
