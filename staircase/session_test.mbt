///|
fn config(
  start_level~ : Double = 0.5,
  min_level~ : Double = 0.125,
  max_level~ : Double = 1.0,
  decrease_ratio~ : Double = 0.5,
  increase_ratio~ : Double = 2.0,
  target_reversals~ : Int32 = 2,
  max_valid_trials~ : Int32 = 20,
  discard_initial_reversals~ : Int32 = 0,
  min_used_reversals~ : Int32 = 1,
) -> @staircase.SessionConfig raise @staircase.StaircaseError {
  @staircase.SessionConfig::new(
    start_level~,
    min_level~,
    max_level~,
    step_domain=@staircase.Geometric(decrease_ratio~, increase_ratio~),
    target_reversals~,
    max_valid_trials~,
    discard_initial_reversals~,
    min_used_reversals~,
  )
}

///|
fn play(
  cfg : @staircase.SessionConfig,
  responses : Array[Bool],
) -> (@staircase.Session, Array[@staircase.Transition]) {
  let mut session = @staircase.Session::new(cfg)
  let transitions : Array[@staircase.Transition] = []
  for correct in responses {
    let (next, transition) = session.respond(correct~)
    transitions.push(transition)
    session = next
  }
  (session, transitions)
}

///|
fn threshold_of(
  estimate : @staircase.Estimate,
  expected : Double,
) -> Unit raise {
  match estimate.threshold {
    Some(value) => assert_true((value - expected).abs() <= 1.0e-12)
    None => fail("expected a threshold")
  }
}

///|
fn spread_of(estimate : @staircase.Estimate, expected : Double) -> Unit raise {
  match estimate.log10_sd {
    Some(value) => assert_true((value - expected).abs() <= 1.0e-12)
    None => fail("expected a log10 spread")
  }
}

///|
test "six hits keep the 3-down rule and multiply levels twice" {
  let cfg = config(min_level=0.0625, target_reversals=4, min_used_reversals=1)
  let (session, transitions) = play(cfg, [true, true, true, true, true, true])
  let steps : Array[@staircase.Step] = []
  for transition in transitions {
    steps.push(transition.step)
  }
  assert_eq(steps, [
    @staircase.Hold,
    @staircase.Hold,
    @staircase.Decrease,
    @staircase.Hold,
    @staircase.Hold,
    @staircase.Decrease,
  ])
  assert_eq(session.level(), 0.125)
  assert_eq(session.valid_count(), 6)
  assert_eq(session.reversal_count(), 0)
  assert_eq(session.bound_hit_count(), 0)
  assert_eq(session.stop_reason(), None)
  assert_true(transitions[2].moved)
  assert_true(transitions[5].moved)
  assert_true(!transitions[2].reversal)
  assert_true(!transitions[5].reversal)
  assert_true(!transitions[0].moved)
  assert_eq(@staircase.algorithm_version, "staircase-session-v1")
}

///|
test "boundary clipping does not move or reverse, and a later move reverses" {
  let cfg = config(
    start_level=0.25,
    min_level=0.125,
    max_level=1.0,
    target_reversals=1,
    max_valid_trials=12,
  )
  let responses = [true, true, true, true, true, true, false]
  let (session, transitions) = play(cfg, responses)
  // Trial 3 lands on the minimum; trial 6 asks to go below it.
  assert_true(transitions[2].moved)
  assert_eq(transitions[2].level_after, 0.125)
  assert_true(!transitions[5].moved)
  assert_true(!transitions[5].reversal)
  assert_eq(transitions[5].level_before, 0.125)
  assert_eq(transitions[5].level_after, 0.125)
  assert_eq(session.bound_hit_count(), 2)
  // Trial 7 is the actual direction change at the level before movement.
  assert_true(transitions[6].moved)
  assert_true(transitions[6].reversal)
  assert_eq(transitions[6].level_before, 0.125)
  assert_eq(transitions[6].level_after, 0.25)
  assert_eq(session.reversal_count(), 1)
  assert_eq(session.stop_reason(), Some(@staircase.ReversalTarget))
  let estimate = session.estimate()
  assert_eq(estimate.reason, @staircase.Estimated)
  threshold_of(estimate, 0.125)
  assert_eq(estimate.used_reversal_count, 1)
  assert_eq(estimate.log10_sd, None)
}

///|
test "a clipped step before any movement does not create a direction" {
  let cfg = config(
    start_level=0.125,
    min_level=0.125,
    max_level=1.0,
    target_reversals=2,
    max_valid_trials=10,
  )
  let (after_clip, clipped) = play(cfg, [true, true, true])
  assert_true(!clipped[2].moved)
  assert_eq(after_clip.bound_hit_count(), 1)
  assert_eq(after_clip.reversal_count(), 0)
  let (_, transitions) = play(cfg, [true, true, true, false])
  let reversal = transitions[3]
  assert_true(reversal.moved)
  assert_true(!reversal.reversal)
  assert_eq(reversal.level_before, 0.125)
  assert_eq(reversal.level_after, 0.25)
}

///|
test "estimator uses geometric mean and sample log10 SD of reversals" {
  let cfg = config(
    target_reversals=2,
    max_valid_trials=20,
    discard_initial_reversals=0,
    min_used_reversals=2,
  )
  let responses = [true, true, true, false, true, true, true]
  let (session, _) = play(cfg, responses)
  assert_eq(session.stop_reason(), Some(@staircase.ReversalTarget))
  assert_eq(session.valid_count(), 7)
  assert_eq(session.reversal_count(), 2)
  assert_eq(session.bound_hit_count(), 0)
  let estimate = session.estimate()
  assert_eq(estimate.reason, @staircase.Estimated)
  // Used reversal levels are 0.25 and 0.5. Their geometric mean is
  // sqrt(0.25 * 0.5) = sqrt(0.125), and the sample SD in log10 is
  // log10(2) / sqrt(2).
  threshold_of(estimate, 0.3535533905932738)
  spread_of(estimate, 0.2128603512745581)
  assert_eq(estimate.valid_count, 7)
  assert_eq(estimate.reversal_count, 2)
  assert_eq(estimate.used_reversal_count, 2)
  assert_eq(estimate.bound_hit_count, 0)
}

///|
test "first reversals are discarded from threshold and spread" {
  let cfg = config(
    target_reversals=2,
    max_valid_trials=20,
    discard_initial_reversals=1,
    min_used_reversals=1,
  )
  let responses = [true, true, true, false, true, true, true]
  let (session, _) = play(cfg, responses)
  assert_eq(session.reversal_count(), 2)
  let estimate = session.estimate()
  assert_eq(estimate.reason, @staircase.Estimated)
  threshold_of(estimate, 0.5)
  assert_eq(estimate.log10_sd, None)
  assert_eq(estimate.used_reversal_count, 1)
  assert_eq(cfg.discard_initial_reversals, 1)
}

///|
test "estimator failure reasons are explicit and never zero-padded" {
  let cfg = config(target_reversals=2, max_valid_trials=20)
  let initial = @staircase.Session::new(cfg)
  let empty = initial.estimate()
  assert_eq(empty.reason, @staircase.NoValidResponses)
  assert_eq(empty.threshold, None)
  assert_eq(empty.log10_sd, None)
  assert_eq(empty.valid_count, 0)
  assert_eq(empty.reversal_count, 0)
  assert_eq(empty.used_reversal_count, 0)
  assert_eq(empty.bound_hit_count, 0)

  let (active, _) = play(cfg, [true])
  let not_stopped = active.estimate()
  assert_eq(not_stopped.reason, @staircase.NotStopped)
  assert_eq(not_stopped.threshold, None)
  assert_eq(not_stopped.valid_count, 1)

  let insufficient_cfg = config(
    target_reversals=4,
    max_valid_trials=4,
    discard_initial_reversals=0,
    min_used_reversals=2,
  )
  let (insufficient, _) = play(insufficient_cfg, [true, true, true, false])
  assert_eq(insufficient.stop_reason(), Some(@staircase.ValidTrialLimit))
  let insufficient_estimate = insufficient.estimate()
  assert_eq(insufficient_estimate.reason, @staircase.InsufficientReversals)
  assert_eq(insufficient_estimate.threshold, None)
  assert_eq(insufficient_estimate.valid_count, 4)
  assert_eq(insufficient_estimate.reversal_count, 1)
  assert_eq(insufficient_estimate.used_reversal_count, 1)

  let discarded_cfg = config(
    target_reversals=3,
    max_valid_trials=4,
    discard_initial_reversals=1,
    min_used_reversals=1,
  )
  let (discarded, _) = play(discarded_cfg, [true, true, true, false])
  assert_eq(discarded.stop_reason(), Some(@staircase.ValidTrialLimit))
  let discarded_estimate = discarded.estimate()
  assert_eq(discarded_estimate.reason, @staircase.InsufficientReversals)
  assert_eq(discarded_estimate.reversal_count, 1)
  assert_eq(discarded_estimate.used_reversal_count, 0)

  let bound_cfg = config(
    start_level=0.5,
    min_level=0.125,
    max_level=0.5,
    target_reversals=2,
    max_valid_trials=4,
  )
  let (bounded, _) = play(bound_cfg, [false, false, false, false])
  assert_eq(bounded.stop_reason(), Some(@staircase.ValidTrialLimit))
  assert_eq(bounded.bound_hit_count(), 4)
  let bound_estimate = bounded.estimate()
  assert_eq(bound_estimate.reason, @staircase.BoundDominated)
  assert_eq(bound_estimate.threshold, None)
  assert_eq(bound_estimate.log10_sd, None)
  assert_eq(bound_estimate.valid_count, 4)
  assert_eq(bound_estimate.bound_hit_count, 4)

  let half_cfg = config(
    start_level=0.5,
    min_level=0.125,
    max_level=0.5,
    target_reversals=3,
    max_valid_trials=4,
  )
  let (half, _) = play(half_cfg, [false, false, true, true])
  assert_eq(half.stop_reason(), Some(@staircase.ValidTrialLimit))
  assert_eq(half.bound_hit_count(), 2)
  assert_eq(half.estimate().reason, @staircase.BoundDominated)
}

///|
test "reversal target takes stop precedence over the valid trial limit" {
  let cfg = config(target_reversals=1, max_valid_trials=4)
  let (session, _) = play(cfg, [true, true, true, false])
  assert_eq(session.valid_count(), 4)
  assert_eq(session.reversal_count(), 1)
  assert_eq(session.stop_reason(), Some(@staircase.ReversalTarget))
  let estimate = session.estimate()
  assert_eq(estimate.reason, @staircase.Estimated)
  threshold_of(estimate, 0.25)

  let limit_cfg = config(target_reversals=2, max_valid_trials=3)
  let (limited, _) = play(limit_cfg, [true, true, true])
  assert_eq(limited.valid_count(), 3)
  assert_eq(limited.reversal_count(), 0)
  assert_eq(limited.stop_reason(), Some(@staircase.ValidTrialLimit))
  assert_eq(limited.estimate().reason, @staircase.InsufficientReversals)
}

///|
test "invalid configuration levels and bounds are rejected" {
  for
    bad in [
      @double.not_a_number, @double.infinity, @double.neg_infinity, 0.0, -1.0,
    ] {
    try config(start_level=bad) catch {
      @staircase.InvalidStartLevel => ()
      err => raise err
    } noraise {
      _ => fail("accepted an invalid start level")
    }
    try config(min_level=bad) catch {
      @staircase.InvalidMinLevel => ()
      err => raise err
    } noraise {
      _ => fail("accepted an invalid minimum level")
    }
    try config(max_level=bad) catch {
      @staircase.InvalidMaxLevel => ()
      err => raise err
    } noraise {
      _ => fail("accepted an invalid maximum level")
    }
  }
  for (min_level, max_level) in [(0.5, 0.5), (0.75, 0.5)] {
    try config(min_level~, max_level~) catch {
      @staircase.InvalidBounds => ()
      err => raise err
    } noraise {
      _ => fail("accepted min >= max")
    }
  }
  for start_level in [0.1, 1.1] {
    try config(start_level~) catch {
      @staircase.StartOutsideBounds => ()
      err => raise err
    } noraise {
      _ => fail("accepted a start outside bounds")
    }
  }
  assert_eq(config(start_level=0.125).start_level, 0.125)
  assert_eq(config(start_level=1.0).start_level, 1.0)
}

///|
test "invalid configuration ratios and counts are rejected" {
  for
    bad in [
      @double.not_a_number, @double.infinity, @double.neg_infinity, 0.0, -1.0, 1.0,
      1.5,
    ] {
    try config(decrease_ratio=bad) catch {
      @staircase.InvalidDecreaseRatio => ()
      err => raise err
    } noraise {
      _ => fail("accepted an invalid decrease ratio")
    }
  }
  for
    bad in [
      @double.not_a_number, @double.infinity, @double.neg_infinity, 0.0, -1.0, 0.5,
      1.0,
    ] {
    try config(increase_ratio=bad) catch {
      @staircase.InvalidIncreaseRatio => ()
      err => raise err
    } noraise {
      _ => fail("accepted an invalid increase ratio")
    }
  }
  for bad in [0, -1] {
    try config(target_reversals=bad) catch {
      @staircase.InvalidTargetReversals => ()
      err => raise err
    } noraise {
      _ => fail("accepted an invalid target reversal count")
    }
    try config(max_valid_trials=bad) catch {
      @staircase.InvalidMaxValidTrial => ()
      err => raise err
    } noraise {
      _ => fail("accepted an invalid valid trial limit")
    }
    try config(min_used_reversals=bad) catch {
      @staircase.InvalidMinUsedReversals => ()
      err => raise err
    } noraise {
      _ => fail("accepted an invalid minimum used reversal count")
    }
  }
  for bad in [-1, -2] {
    try config(discard_initial_reversals=bad) catch {
      @staircase.InvalidDiscardReversals => ()
      err => raise err
    } noraise {
      _ => fail("accepted an invalid discard count")
    }
  }
  for
    (target_reversals, discard_initial_reversals, min_used_reversals) in [
      (2, 2, 1),
      (2, 1, 2),
      (1, 1, 1),
    ] {
    try
      config(target_reversals~, discard_initial_reversals~, min_used_reversals~)
    catch {
      @staircase.IncompatibleReversalCounts => ()
      err => raise err
    } noraise {
      _ => fail("accepted incompatible reversal counts")
    }
  }
}

///|
test "sessions are immutable, deterministic and no-op after stopping" {
  let cfg = config(target_reversals=1, max_valid_trials=4)
  let start = @staircase.Session::new(cfg)
  let responses = [true, true, true, false]
  let (first, first_transitions) = play(cfg, responses)
  let (second, second_transitions) = play(cfg, responses)
  assert_eq(start.level(), 0.5)
  assert_eq(start.valid_count(), 0)
  assert_eq(start.reversal_count(), 0)
  assert_eq(start.bound_hit_count(), 0)
  assert_eq(start.stop_reason(), None)
  assert_eq(first.level(), second.level())
  assert_eq(first.valid_count(), second.valid_count())
  assert_eq(first.reversal_count(), second.reversal_count())
  assert_eq(first.bound_hit_count(), second.bound_hit_count())
  assert_eq(first.stop_reason(), second.stop_reason())
  assert_eq(first_transitions.length(), second_transitions.length())
  for i in 0..<first_transitions.length() {
    let a = first_transitions[i]
    let b = second_transitions[i]
    assert_eq(a.step, b.step)
    assert_eq(a.level_before, b.level_before)
    assert_eq(a.level_after, b.level_after)
    assert_eq(a.moved, b.moved)
    assert_eq(a.reversal, b.reversal)
  }
  let estimate = first.estimate()
  let duplicate = second.estimate()
  assert_eq(estimate.reason, duplicate.reason)
  assert_eq(estimate.threshold, duplicate.threshold)
  assert_eq(estimate.log10_sd, duplicate.log10_sd)
  assert_eq(estimate.valid_count, duplicate.valid_count)
  assert_eq(estimate.reversal_count, duplicate.reversal_count)
  assert_eq(estimate.used_reversal_count, duplicate.used_reversal_count)
  assert_eq(estimate.bound_hit_count, duplicate.bound_hit_count)

  let (still, noop) = first.respond(correct=true)
  assert_eq(still.level(), first.level())
  assert_eq(still.valid_count(), first.valid_count())
  assert_eq(still.reversal_count(), first.reversal_count())
  assert_eq(still.bound_hit_count(), first.bound_hit_count())
  assert_eq(still.stop_reason(), first.stop_reason())
  assert_eq(noop.step, @staircase.Hold)
  assert_true(!noop.moved)
  assert_true(!noop.reversal)
  assert_eq(noop.level_before, noop.level_after)
  let unchanged = still.estimate()
  assert_eq(unchanged.reason, estimate.reason)
  assert_eq(unchanged.threshold, estimate.threshold)
  assert_eq(unchanged.log10_sd, estimate.log10_sd)
  assert_eq(unchanged.valid_count, estimate.valid_count)
  assert_eq(unchanged.reversal_count, estimate.reversal_count)
  assert_eq(unchanged.used_reversal_count, estimate.used_reversal_count)
  assert_eq(unchanged.bound_hit_count, estimate.bound_hit_count)

  let (still_after_miss, noop_miss) = still.respond(correct=false)
  assert_eq(still_after_miss.level(), first.level())
  assert_eq(still_after_miss.valid_count(), first.valid_count())
  assert_eq(still_after_miss.reversal_count(), first.reversal_count())
  assert_eq(still_after_miss.bound_hit_count(), first.bound_hit_count())
  assert_eq(still_after_miss.stop_reason(), first.stop_reason())
  assert_eq(noop_miss.step, @staircase.Hold)
  assert_true(!noop_miss.moved)
  assert_true(!noop_miss.reversal)
}

///|
test "a non-finite back-transformed threshold is reported explicitly" {
  let cfg = config(
    start_level=1.6e308,
    min_level=1.0e307,
    max_level=1.7976931348623157e308,
    target_reversals=1,
    max_valid_trials=10,
    discard_initial_reversals=0,
    min_used_reversals=1,
  )
  let (session, _) = play(cfg, [false, true, true, true])
  assert_eq(session.stop_reason(), Some(@staircase.ReversalTarget))
  assert_eq(session.reversal_count(), 1)
  assert_eq(session.bound_hit_count(), 1)
  let estimate = session.estimate()
  assert_eq(estimate.reason, @staircase.UnrepresentableThreshold)
  assert_eq(estimate.threshold, None)
  assert_eq(estimate.log10_sd, None)
  assert_eq(estimate.valid_count, 4)
  assert_eq(estimate.used_reversal_count, 1)
}

///|
test "bound dominance uses the ceiling half for an odd valid count" {
  let cfg = config(
    start_level=0.5,
    min_level=0.125,
    max_level=0.5,
    target_reversals=3,
    max_valid_trials=5,
    discard_initial_reversals=0,
    min_used_reversals=1,
  )
  let (session, _) = play(cfg, [false, false, true, true, true])
  assert_eq(session.stop_reason(), Some(@staircase.ValidTrialLimit))
  assert_eq(session.valid_count(), 5)
  assert_eq(session.bound_hit_count(), 2)
  assert_eq(session.estimate().reason, @staircase.InsufficientReversals)
}

///|
fn linear_config(
  start_level~ : Double = 0.5,
  min_level~ : Double = 0.1,
  max_level~ : Double = 0.9,
  decrease_step~ : Double = 0.1,
  increase_step~ : Double = 0.1,
  target_reversals~ : Int32 = 2,
  max_valid_trials~ : Int32 = 20,
  discard_initial_reversals~ : Int32 = 0,
  min_used_reversals~ : Int32 = 1,
) -> @staircase.SessionConfig raise @staircase.StaircaseError {
  @staircase.SessionConfig::new(
    start_level~,
    min_level~,
    max_level~,
    step_domain=@staircase.Linear(decrease_step~, increase_step~),
    target_reversals~,
    max_valid_trials~,
    discard_initial_reversals~,
    min_used_reversals~,
  )
}

///|
test "linear step domain updates by additive steps and estimates reversals" {
  let cfg = linear_config(target_reversals=2, max_valid_trials=20)
  let (session, transitions) = play(cfg, [
    true, true, true, false, true, true, true, false,
  ])
  assert_eq(session.valid_count(), 7)
  assert_eq(session.reversal_count(), 2)
  assert_eq(session.bound_hit_count(), 0)
  assert_true((transitions[2].level_after - 0.4).abs() <= 1.0e-15)
  assert_true((transitions[3].level_after - 0.5).abs() <= 1.0e-15)
  assert_true(transitions[3].reversal)
  assert_eq(transitions[7].step, @staircase.Hold)
  assert_true(!transitions[7].moved)
  assert_eq(session.stop_reason(), Some(@staircase.ReversalTarget))
  let estimate = session.estimate()
  assert_eq(estimate.reason, @staircase.Estimated)
  let expected = (0.4 * 0.5).sqrt()
  assert_true((estimate.threshold.unwrap() - expected).abs() <= 1.0e-15)
  let expected_sd = @math.log10(0.4 / 0.5).abs() / 2.0.sqrt()
  assert_true((estimate.log10_sd.unwrap() - expected_sd).abs() <= 1.0e-14)
}

///|
test "linear steps clamp at bounds without creating reversals on non-movement" {
  let cfg = linear_config(
    start_level=0.2,
    min_level=0.1,
    max_level=0.3,
    target_reversals=2,
    max_valid_trials=10,
  )
  let (session, transitions) = play(cfg, [
    true, true, true, false, true, true, true,
  ])
  assert_eq(session.valid_count(), 7)
  assert_eq(session.reversal_count(), 2)
  assert_true(transitions[2].moved)
  assert_true((transitions[2].level_after - 0.1).abs() <= 1.0e-15)
  assert_true(!transitions[2].reversal)
  assert_eq(transitions[3].step, @staircase.Increase)
  assert_true((transitions[3].level_after - 0.2).abs() <= 1.0e-15)
  assert_true(transitions[3].reversal)
  assert_eq(transitions[5].step, @staircase.Hold)
  assert_true(!transitions[5].moved)
  assert_eq(session.bound_hit_count(), 2)
  assert_true(transitions[6].moved)
  assert_eq(transitions[6].step, @staircase.Decrease)
  assert_true(transitions[6].reversal)
  assert_true((transitions[6].level_after - 0.1).abs() <= 1.0e-15)
  assert_eq(session.stop_reason(), Some(@staircase.ReversalTarget))
  let clamped = linear_config(
    start_level=0.1,
    min_level=0.1,
    max_level=0.3,
    target_reversals=1,
    max_valid_trials=5,
  )
  let (still, still_transitions) = play(clamped, [true, true, true])
  assert_eq(still.bound_hit_count(), 1)
  assert_eq(still.reversal_count(), 0)
  assert_true(!still_transitions[2].moved)
  assert_true(!still_transitions[2].reversal)
  assert_true((still.level() - 0.1).abs() <= 1.0e-15)
}

///|
test "linear step domain rejects non-positive or non-finite steps" {
  for
    bad in [
      @double.not_a_number, @double.infinity, @double.neg_infinity, 0.0, -0.1,
    ] {
    try linear_config(decrease_step=bad) catch {
      @staircase.InvalidDecreaseStep => ()
      err => raise err
    } noraise {
      _ => fail("accepted an invalid linear decrease step")
    }
    try linear_config(increase_step=bad) catch {
      @staircase.InvalidIncreaseStep => ()
      err => raise err
    } noraise {
      _ => fail("accepted an invalid linear increase step")
    }
  }
}
