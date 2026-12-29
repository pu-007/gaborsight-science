///|
let staircase_accuracy : Double = 0.7937005259840998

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
fn interval_name(interval : @two_interval.Interval) -> String {
  match interval {
    First => "First"
    Second => "Second"
  }
}

///|
fn other_interval(interval : @two_interval.Interval) -> @two_interval.Interval {
  match interval {
    First => Second
    Second => First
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
  println(
    "interleaved-conditions-v1 \{@staircase.algorithm_version} \{@observer.algorithm_version} \{@two_interval.algorithm_version}",
  )
  let labels = ["A", "B", "C"]
  let thresholds = [0.25, 0.4, 0.65]
  let observer_seeds = [1001L, 2002L, 3003L]
  let plan_seeds = [101L, 202L, 303L]
  let config = @staircase.SessionConfig::new(
    start_level=0.45,
    min_level=0.1,
    max_level=0.9,
    step_domain=@staircase.Linear(decrease_step=0.05, increase_step=0.05),
    target_reversals=3,
    max_valid_trials=30,
    discard_initial_reversals=0,
    min_used_reversals=2,
  )
  println(
    "design schedule=round-robin(A,B,C) start=0.45 min=0.1 max=0.9 decrease_step=0.05 increase_step=0.05 target_reversals=3 max_valid_trials=30 discard_initial_reversals=0 min_used_reversals=2 max_global_trials=90",
  )
  let curves : Array[@observer.Curve] = []
  let observers : Array[@observer.Observer] = []
  let plan_states : Array[@two_interval.State] = []
  let sessions : Array[@staircase.Session] = []
  for i in 0..<labels.length() {
    let curve = @observer.Curve::new(
      threshold=thresholds[i],
      slope=2.0,
      guess_rate=0.5,
      lapse_rate=0.02,
    )
    curves.push(curve)
    observers.push(@observer.Observer::new(curve~, seed=observer_seeds[i]))
    plan_states.push(@two_interval.State::new(plan_seeds[i]))
    sessions.push(@staircase.Session::new(config))
    let target = curve.level_for_accuracy(accuracy=staircase_accuracy)
    println(
      "condition label=\{labels[i]} threshold=\{thresholds[i]} slope=2 guess_rate=0.5 lapse_rate=0.02 target_79=\{target} observer_seed=\{observer_seeds[i]} plan_seed=\{plan_seeds[i]}",
    )
  }
  let mut active = labels.length()
  let mut cursor = 0
  let mut trial = 1
  while active > 0 && trial <= 90 {
    if sessions[cursor].stop_reason() is Some(_) {
      cursor = (cursor + 1) % labels.length()
      continue
    }
    let plan = plan_states[cursor].plan()
    let level_before = sessions[cursor].level()
    let (next_observer, response) = observers[cursor].respond(
      level=level_before,
    )
    observers[cursor] = next_observer
    let selected = if response.correct {
      plan.target_interval
    } else {
      other_interval(plan.target_interval)
    }
    plan_states[cursor] = plan.state_after
    let (next_session, transition) = sessions[cursor].respond(
      correct=response.correct,
    )
    sessions[cursor] = next_session
    println(
      "trial index=\{trial} condition=\{labels[cursor]} target=\{interval_name(plan.target_interval)} selected=\{interval_name(selected)} correct=\{response.correct} probability=\{response.probability} uniform=\{response.uniform} level_before=\{level_before} step=\{step_name(transition.step)} level_after=\{transition.level_after} moved=\{transition.moved} reversal=\{transition.reversal} valid=\{sessions[cursor].valid_count()} reversals=\{sessions[cursor].reversal_count()} bound_hits=\{sessions[cursor].bound_hit_count()} stop=\{stop_name(sessions[cursor].stop_reason())} plan_before=\{plan.state_before.value} plan_after=\{plan.state_after.value} observer_before=\{response.state_before} observer_after=\{response.state_after}",
    )
    if sessions[cursor].stop_reason() is Some(_) {
      active -= 1
    }
    cursor = (cursor + 1) % labels.length()
    trial += 1
  }
  println("ended global_trials=\{trial - 1}")
  for i in 0..<labels.length() {
    let estimate = sessions[i].estimate()
    println(
      "summary condition=\{labels[i]} valid=\{estimate.valid_count} reversals=\{estimate.reversal_count} used=\{estimate.used_reversal_count} bound_hits=\{estimate.bound_hit_count} stop=\{stop_name(sessions[i].stop_reason())} estimate_reason=\{reason_name(estimate.reason)} threshold=\{option_double(estimate.threshold)} log10_sd=\{option_double(estimate.log10_sd)}",
    )
  }
}
