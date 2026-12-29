///|
fn step_name(step : @staircase.Step) -> String {
  match step {
    @staircase.Hold => "Hold"
    @staircase.Decrease => "Decrease"
    @staircase.Increase => "Increase"
  }
}

///|
fn stop_name(stop : @staircase.StopReason?) -> String {
  match stop {
    Some(@staircase.ReversalTarget) => "ReversalTarget"
    Some(@staircase.ValidTrialLimit) => "ValidTrialLimit"
    None => "none"
  }
}

///|
fn reason_name(reason : @staircase.EstimateReason) -> String {
  match reason {
    @staircase.Estimated => "Estimated"
    @staircase.NoValidResponses => "NoValidResponses"
    @staircase.NotStopped => "NotStopped"
    @staircase.InsufficientReversals => "InsufficientReversals"
    @staircase.BoundDominated => "BoundDominated"
    @staircase.UnrepresentableThreshold => "UnrepresentableThreshold"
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
  let cfg = @staircase.SessionConfig::new(
    start_level=0.5,
    min_level=0.125,
    max_level=1.0,
    step_domain=@staircase.Geometric(decrease_ratio=0.5, increase_ratio=2.0),
    target_reversals=3,
    max_valid_trials=30,
    discard_initial_reversals=1,
    min_used_reversals=2,
  )
  let responses = [true, true, true, false, true, true, true, false]
  let mut session = @staircase.Session::new(cfg)
  println(@staircase.algorithm_version)
  let (domain, decrease_ratio, increase_ratio) = match cfg.step_domain {
    @staircase.Geometric(decrease_ratio~, increase_ratio~) =>
      ("geometric", decrease_ratio, increase_ratio)
    @staircase.Linear(decrease_step~, increase_step~) =>
      ("linear", decrease_step, increase_step)
  }
  println(
    "config start=\{cfg.start_level} min=\{cfg.min_level} max=\{cfg.max_level} domain=\{domain} decrease_ratio=\{decrease_ratio} increase_ratio=\{increase_ratio} target_reversals=\{cfg.target_reversals} max_valid_trials=\{cfg.max_valid_trials} discard_initial_reversals=\{cfg.discard_initial_reversals} min_used_reversals=\{cfg.min_used_reversals}",
  )
  println(
    "trial\tcorrect\tstep\tbefore\tafter\tmoved\treversal\tvalid\treversals\tbound_hits\tstop",
  )
  for i in 0..<responses.length() {
    let correct = responses[i]
    let (next, transition) = session.respond(correct~)
    session = next
    println(
      "\{i + 1}\t\{correct}\t\{step_name(transition.step)}\t\{transition.level_before}\t\{transition.level_after}\t\{transition.moved}\t\{transition.reversal}\t\{session.valid_count()}\t\{session.reversal_count()}\t\{session.bound_hit_count()}\t\{stop_name(session.stop_reason())}",
    )
  }
  let estimate = session.estimate()
  println(
    "estimate reason=\{reason_name(estimate.reason)} threshold=\{option_double(estimate.threshold)} log10_sd=\{option_double(estimate.log10_sd)} valid=\{estimate.valid_count} reversals=\{estimate.reversal_count} used=\{estimate.used_reversal_count} bound_hits=\{estimate.bound_hit_count}",
  )
}
