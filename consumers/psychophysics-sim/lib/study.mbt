///|
pub(all) suberror SimError {
  InvalidArgument(String)
}

///|
pub fn error_message(err : SimError) -> String {
  match err {
    InvalidArgument(message) => message
  }
}

///|
pub(all) enum StepKind {
  Linear
  Geometric
}

///|
pub fn StepKind::name(self : StepKind) -> String {
  match self {
    Linear => "linear"
    Geometric => "geometric"
  }
}

///|
pub fn parse_step_kind(text : String) -> StepKind raise SimError {
  let lowered = text.to_lower()
  if lowered == "linear" {
    Linear
  } else if lowered == "geometric" {
    Geometric
  } else {
    raise InvalidArgument(
      "unknown step domain '\{text}' (expected linear or geometric)",
    )
  }
}

///|
pub let staircase_target_accuracy : Double = 0.7937005259840998

///|
pub let fit_slope_min : Double = 0.5

///|
pub let fit_slope_max : Double = 4.0

///|
pub(all) struct StudyConfig {
  threshold : Double
  slope : Double
  guess_rate : Double
  lapse_rate : Double
  start_level : Double
  min_level : Double
  max_level : Double
  step_kind : StepKind
  decrease_step : Double
  increase_step : Double
  decrease_ratio : Double
  increase_ratio : Double
  target_reversals : Int32
  max_valid_trials : Int32
  discard_initial_reversals : Int32
  min_used_reversals : Int32
  simulations : Int32
  seed : Int64
  fit_points : Int32
  fit_repeats : Int32
}

///|
pub fn StudyConfig::default() -> StudyConfig {
  {
    threshold: 0.4,
    slope: 2.0,
    guess_rate: 0.5,
    lapse_rate: 0.02,
    start_level: 0.4,
    min_level: 0.1,
    max_level: 0.9,
    step_kind: Linear,
    decrease_step: 0.05,
    increase_step: 0.05,
    decrease_ratio: 0.8,
    increase_ratio: 1.25,
    target_reversals: 4,
    max_valid_trials: 30,
    discard_initial_reversals: 1,
    min_used_reversals: 3,
    simulations: 200,
    seed: 1L,
    fit_points: 8,
    fit_repeats: 16,
  }
}

///|
pub fn describe_observer_error(err : @observer.ObserverError) -> String {
  match err {
    @observer.InvalidThreshold => "threshold must be finite and positive"
    @observer.InvalidSlope => "slope must be finite and positive"
    @observer.InvalidGuessRate => "guess_rate must lie in [0, 1)"
    @observer.InvalidLapseRate => "lapse_rate must lie in [0, 1)"
    @observer.InvalidRates => "guess_rate + lapse_rate must be below 1"
    @observer.InvalidLevel => "level must be finite and non-negative"
    @observer.InvalidAccuracy =>
      "accuracy is not inside (guess_rate, 1 - lapse_rate)"
    @observer.InvalidSeed => "seed must lie in 1..=2147483646"
    @observer.Unrepresentable => "value is not representable"
  }
}

///|
pub fn describe_staircase_error(err : @staircase.StaircaseError) -> String {
  match err {
    @staircase.InvalidStartLevel => "start_level must be finite and positive"
    @staircase.InvalidMinLevel => "min_level must be finite and positive"
    @staircase.InvalidMaxLevel => "max_level must be finite and positive"
    @staircase.InvalidBounds => "min_level must be strictly below max_level"
    @staircase.StartOutsideBounds =>
      "start_level must lie inside [min_level, max_level]"
    @staircase.InvalidDecreaseRatio => "decrease_ratio must lie in (0, 1)"
    @staircase.InvalidIncreaseRatio => "increase_ratio must be greater than 1"
    @staircase.InvalidDecreaseStep =>
      "decrease_step must be finite and positive"
    @staircase.InvalidIncreaseStep =>
      "increase_step must be finite and positive"
    @staircase.InvalidTargetReversals => "target_reversals must be positive"
    @staircase.InvalidMaxValidTrial => "max_valid_trials must be positive"
    @staircase.InvalidDiscardReversals =>
      "discard_initial_reversals must be non-negative"
    @staircase.InvalidMinUsedReversals => "min_used_reversals must be positive"
    @staircase.IncompatibleReversalCounts =>
      "target_reversals must cover discard_initial_reversals + min_used_reversals"
  }
}

///|
pub fn describe_fit_error(err : @fit.FitError) -> String {
  match err {
    @fit.InvalidGuessRate => "fit guess_rate must lie in [0, 1)"
    @fit.InvalidLapseRate => "fit lapse_rate must lie in [0, 1)"
    @fit.InvalidRates => "fit guess_rate + lapse_rate must be below 1"
    @fit.InvalidThresholdBounds =>
      "fit threshold bounds must be positive with min < max"
    @fit.InvalidSlopeBounds =>
      "fit slope bounds must be positive with min < max"
    @fit.InvalidLevel => "fit observation level must be finite and non-negative"
    @fit.NoObservations => "fit requires at least one observation"
    @fit.NonFiniteLikelihood => "fit likelihood became non-finite"
    @fit.UnrepresentableCurve => "fit curve is not representable"
  }
}

///|
pub fn make_curve(study : StudyConfig) -> @observer.Curve raise SimError {
  @observer.Curve::new(
    threshold=study.threshold,
    slope=study.slope,
    guess_rate=study.guess_rate,
    lapse_rate=study.lapse_rate,
  ) catch {
    err => raise InvalidArgument(describe_observer_error(err))
  }
}

///|
pub fn make_staircase(
  study : StudyConfig,
) -> @staircase.SessionConfig raise SimError {
  let domain : @staircase.StepDomain = match study.step_kind {
    Linear =>
      @staircase.Linear(
        decrease_step=study.decrease_step,
        increase_step=study.increase_step,
      )
    Geometric =>
      @staircase.Geometric(
        decrease_ratio=study.decrease_ratio,
        increase_ratio=study.increase_ratio,
      )
  }
  @staircase.SessionConfig::new(
    start_level=study.start_level,
    min_level=study.min_level,
    max_level=study.max_level,
    step_domain=domain,
    target_reversals=study.target_reversals,
    max_valid_trials=study.max_valid_trials,
    discard_initial_reversals=study.discard_initial_reversals,
    min_used_reversals=study.min_used_reversals,
  ) catch {
    err => raise InvalidArgument(describe_staircase_error(err))
  }
}

///|
pub fn validate_config(study : StudyConfig) -> Unit raise SimError {
  let curve = make_curve(study)
  ignore(make_staircase(study))
  ignore(
    curve.level_for_accuracy(accuracy=staircase_target_accuracy) catch {
      err => raise InvalidArgument(describe_observer_error(err))
    },
  )
  if study.simulations <= 0 {
    raise InvalidArgument(
      "simulations must be positive, got \{study.simulations}",
    )
  }
  if study.simulations > 1_000_000 {
    raise InvalidArgument(
      "simulations must not exceed 1000000, got \{study.simulations}",
    )
  }
  if study.seed < 1L || study.seed > 2147483646L {
    raise InvalidArgument("seed must lie in 1..=2147483646, got \{study.seed}")
  }
  let last_seed = study.seed + (study.simulations - 1).to_int64()
  if last_seed > 2147483646L {
    raise InvalidArgument(
      "seed + simulations - 1 must not exceed 2147483646 (last seed would be \{last_seed})",
    )
  }
  if study.fit_points < 2 || study.fit_points > 256 {
    raise InvalidArgument(
      "fit_points must lie in 2..=256, got \{study.fit_points}",
    )
  }
  if study.fit_repeats < 1 || study.fit_repeats > 4096 {
    raise InvalidArgument(
      "fit_repeats must lie in 1..=4096, got \{study.fit_repeats}",
    )
  }
}

///|
pub(all) struct StudySummary {
  target_level : Double
  estimated : Int32
  estimate_rate : Double
  mean_estimate : Double?
  mean_error_vs_target : Double?
  mean_absolute_error_vs_target : Double?
  rmse_vs_target : Double?
  mean_error_vs_true_threshold : Double?
  rmse_vs_true_threshold : Double?
  mean_valid_trials : Double
  mean_reversals : Double
  mean_log10_sd : Double?
  bound_hit_rate : Double
  no_valid_responses : Int32
  not_stopped : Int32
  insufficient_reversals : Int32
  bound_dominated : Int32
  unrepresentable_threshold : Int32
  reversal_target_stops : Int32
  valid_trial_limit_stops : Int32
  no_stop_reason : Int32
  fit_threshold : Double
  fit_slope : Double
  fit_log_likelihood : Double
  fit_evaluations : Int32
  fit_at_boundary : Bool
  fit_observation_count : Int32
  fit_seed : Int64
  fit_level_min : Double
  fit_level_max : Double
  fit_points : Int32
  fit_repeats : Int32
}

///|
/// Run the configured ensemble with deterministic seeds `seed..seed+N-1`,
/// summarise estimate success, error, failure reasons, and run one
/// fixed-level Weibull fit check with the same public `fit` package.
pub fn simulate_study(study : StudyConfig) -> StudySummary raise SimError {
  validate_config(study)
  let curve = make_curve(study)
  let staircase_config = make_staircase(study)
  let target_level = curve.level_for_accuracy(
    accuracy=staircase_target_accuracy,
  ) catch {
    err => raise InvalidArgument(describe_observer_error(err))
  }
  let thresholds : Array[Double] = []
  let mut sum_log10_sd = 0.0
  let mut log10_sd_count = 0
  let mut estimated = 0
  let mut no_valid_responses = 0
  let mut not_stopped = 0
  let mut insufficient_reversals = 0
  let mut bound_dominated = 0
  let mut unrepresentable_threshold = 0
  let mut reversal_target_stops = 0
  let mut valid_trial_limit_stops = 0
  let mut no_stop_reason = 0
  let mut valid_total = 0
  let mut reversal_total = 0
  let mut bound_hits_total = 0
  for offset in 0..<study.simulations {
    let seed = study.seed + offset.to_int64()
    let simulation = @observer.simulate_session(
      curve~,
      config=staircase_config,
      seed~,
    ) catch {
      err => raise InvalidArgument(describe_observer_error(err))
    }
    let estimate = simulation.estimate
    valid_total += estimate.valid_count
    reversal_total += estimate.reversal_count
    bound_hits_total += estimate.bound_hit_count
    match simulation.stop_reason {
      Some(ReversalTarget) => reversal_target_stops += 1
      Some(ValidTrialLimit) => valid_trial_limit_stops += 1
      None => no_stop_reason += 1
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
      NoValidResponses => no_valid_responses += 1
      NotStopped => not_stopped += 1
      InsufficientReversals => insufficient_reversals += 1
      BoundDominated => bound_dominated += 1
      UnrepresentableThreshold => unrepresentable_threshold += 1
    }
  }
  let count = thresholds.length()
  let mut total = 0.0
  let mut absolute_error = 0.0
  let mut squared_error_target = 0.0
  let mut squared_error_truth = 0.0
  for value in thresholds {
    total += value
    let error_target = value - target_level
    absolute_error += error_target.abs()
    squared_error_target += error_target * error_target
    let error_truth = value - study.threshold
    squared_error_truth += error_truth * error_truth
  }
  let count_d = count.to_double()
  let mean_estimate = if count > 0 { Some(total / count_d) } else { None }
  let mean_error_vs_target = if count > 0 {
    Some(total / count_d - target_level)
  } else {
    None
  }
  let mean_absolute_error_vs_target = if count > 0 {
    Some(absolute_error / count_d)
  } else {
    None
  }
  let rmse_vs_target = if count > 0 {
    Some((squared_error_target / count_d).sqrt())
  } else {
    None
  }
  let mean_error_vs_true_threshold = if count > 0 {
    Some(total / count_d - study.threshold)
  } else {
    None
  }
  let rmse_vs_true_threshold = if count > 0 {
    Some((squared_error_truth / count_d).sqrt())
  } else {
    None
  }
  let simulation_count = study.simulations.to_double()
  let mean_valid_trials = valid_total.to_double() / simulation_count
  let mean_reversals = reversal_total.to_double() / simulation_count
  let mean_log10_sd = if log10_sd_count > 0 {
    Some(sum_log10_sd / count_d)
  } else {
    None
  }
  let bound_hit_rate = if valid_total > 0 {
    bound_hits_total.to_double() / valid_total.to_double()
  } else {
    0.0
  }

  let observations : Array[@fit.Observation] = []
  let mut observer = @observer.Observer::new(curve~, seed=study.seed) catch {
    err => raise InvalidArgument(describe_observer_error(err))
  }
  let fit_points = study.fit_points
  let fit_denominator = (fit_points - 1).to_double()
  for index in 0..<fit_points {
    let fraction = index.to_double() / fit_denominator
    let level = study.min_level + fraction * (study.max_level - study.min_level)
    for _ in 0..<study.fit_repeats {
      let (next, response) = observer.respond(level~) catch {
        err => raise InvalidArgument(describe_observer_error(err))
      }
      observer = next
      observations.push(
        @fit.Observation::new(level~, correct=response.correct) catch {
          err => raise InvalidArgument(describe_fit_error(err))
        },
      )
    }
  }
  let fit_config = @fit.FitConfig::new(
    guess_rate=study.guess_rate,
    lapse_rate=study.lapse_rate,
    threshold_min=study.min_level,
    threshold_max=study.max_level,
    slope_min=fit_slope_min,
    slope_max=fit_slope_max,
  ) catch {
    err => raise InvalidArgument(describe_fit_error(err))
  }
  let fit = @fit.fit_weibull(
    ReadOnlyArray::from_iter(observations.iter()),
    config=fit_config,
  ) catch {
    err => raise InvalidArgument(describe_fit_error(err))
  }
  {
    target_level,
    estimated,
    estimate_rate: estimated.to_double() / simulation_count,
    mean_estimate,
    mean_error_vs_target,
    mean_absolute_error_vs_target,
    rmse_vs_target,
    mean_error_vs_true_threshold,
    rmse_vs_true_threshold,
    mean_valid_trials,
    mean_reversals,
    mean_log10_sd,
    bound_hit_rate,
    no_valid_responses,
    not_stopped,
    insufficient_reversals,
    bound_dominated,
    unrepresentable_threshold,
    reversal_target_stops,
    valid_trial_limit_stops,
    no_stop_reason,
    fit_threshold: fit.curve.threshold,
    fit_slope: fit.curve.slope,
    fit_log_likelihood: fit.log_likelihood,
    fit_evaluations: fit.evaluations,
    fit_at_boundary: fit.at_boundary,
    fit_observation_count: observations.length(),
    fit_seed: study.seed,
    fit_level_min: study.min_level,
    fit_level_max: study.max_level,
    fit_points: study.fit_points,
    fit_repeats: study.fit_repeats,
  }
}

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
pub fn reason_name(reason : @staircase.EstimateReason) -> String {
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
fn stop_name(stop : @staircase.StopReason?) -> String? {
  match stop {
    Some(ReversalTarget) => Some("ReversalTarget")
    Some(ValidTrialLimit) => Some("ValidTrialLimit")
    None => None
  }
}

///|
pub(all) struct Trajectory {
  seed : Int64
  trials : Int32
  estimate_reason : String
  threshold : Double?
  log10_sd : Double?
  stop_reason : String?
  csv : String
}

///|
/// Simulate one explicit-seed trajectory and return both its machine-readable
/// CSV rows and the terminal estimate metadata.
pub fn simulate_trajectory(
  study : StudyConfig,
  seed : Int64,
) -> Trajectory raise SimError {
  validate_config(study)
  if seed < 1L || seed > 2147483646L {
    raise InvalidArgument(
      "trajectory seed must lie in 1..=2147483646, got \{seed}",
    )
  }
  let curve = make_curve(study)
  let staircase_config = make_staircase(study)
  let simulation = @observer.simulate_session(
    curve~,
    config=staircase_config,
    seed~,
  ) catch {
    err => raise InvalidArgument(describe_observer_error(err))
  }
  let out = StringBuilder()
  out.write_string(
    "index,level_before,probability,uniform,correct,step,level_after,moved,reversal,state_before,state_after\n",
  )
  for trial in simulation.trials {
    out.write_string(
      "\{trial.index},\{trial.level_before},\{trial.probability},\{trial.uniform},\{bool_text(trial.correct)},\{step_name(trial.step)},\{trial.level_after},\{bool_text(trial.moved)},\{bool_text(trial.reversal)},\{trial.state_before},\{trial.state_after}\n",
    )
  }
  let estimate = simulation.estimate
  {
    seed,
    trials: simulation.trials.length(),
    estimate_reason: reason_name(estimate.reason),
    threshold: estimate.threshold,
    log10_sd: estimate.log10_sd,
    stop_reason: stop_name(simulation.stop_reason),
    csv: out.to_string(),
  }
}
