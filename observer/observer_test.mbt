///|
test "Weibull curve validates parameters and inverts target accuracy" {
  let curve = @observer.Curve::new(
    threshold=0.4,
    slope=2.0,
    guess_rate=0.5,
    lapse_rate=0.02,
  )
  let p0 = curve.probability(level=0.0)
  assert_true((p0 - 0.5).abs() <= 1.0e-15)
  let at_threshold = curve.probability(level=0.4)
  let expected = 0.5 + (1.0 - 0.5 - 0.02) * (1.0 - @math.exp(-1.0))
  assert_true((at_threshold - expected).abs() <= 1.0e-15)
  let level = curve.level_for_accuracy(accuracy=0.75)
  let round_trip = curve.probability(level~)
  assert_true((round_trip - 0.75).abs() <= 1.0e-13)
  let minimum = curve.level_for_accuracy(accuracy=0.5000001)
  assert_true(minimum > 0 && minimum < 0.4)
  let maximum = curve.level_for_accuracy(accuracy=0.979)
  assert_true(maximum > 0.4)
}

///|
test "curve rejects invalid parameters, levels and accuracies" {
  for
    bad in [
      @double.not_a_number, @double.infinity, @double.neg_infinity, 0.0, -0.1,
    ] {
    try
      ignore(
        @observer.Curve::new(
          threshold=bad,
          slope=2.0,
          guess_rate=0.5,
          lapse_rate=0.02,
        ),
      )
    catch {
      @observer.InvalidThreshold => ()
      _ => fail("wrong threshold error")
    } noraise {
      _ => fail("accepted invalid threshold")
    }
    try
      ignore(
        @observer.Curve::new(
          threshold=0.4,
          slope=bad,
          guess_rate=0.5,
          lapse_rate=0.02,
        ),
      )
    catch {
      @observer.InvalidSlope => ()
      _ => fail("wrong slope error")
    } noraise {
      _ => fail("accepted invalid slope")
    }
  }
  for bad in [-0.1, 1.0, 1.5, @double.not_a_number] {
    try
      ignore(
        @observer.Curve::new(
          threshold=0.4,
          slope=2.0,
          guess_rate=bad,
          lapse_rate=0.02,
        ),
      )
    catch {
      @observer.InvalidGuessRate => ()
      _ => fail("wrong guess-rate error")
    } noraise {
      _ => fail("accepted invalid guess rate")
    }
  }
  try
    ignore(
      @observer.Curve::new(
        threshold=0.4,
        slope=2.0,
        guess_rate=0.5,
        lapse_rate=0.5,
      ),
    )
  catch {
    @observer.InvalidRates => ()
    _ => fail("wrong combined-rate error")
  } noraise {
    _ => fail("accepted guess + lapse >= 1")
  }
  let curve = @observer.Curve::new(
    threshold=0.4,
    slope=2.0,
    guess_rate=0.25,
    lapse_rate=0.0,
  )
  for bad in [@double.not_a_number, @double.neg_infinity, -0.1] {
    try ignore(curve.probability(level=bad)) catch {
      @observer.InvalidLevel => ()
      _ => fail("wrong level error")
    } noraise {
      _ => fail("accepted invalid level")
    }
  }
  for bad in [0.25, 0.2, 1.0, 1.2, @double.not_a_number] {
    try ignore(curve.level_for_accuracy(accuracy=bad)) catch {
      @observer.InvalidAccuracy => ()
      _ => fail("wrong accuracy error")
    } noraise {
      _ => fail("accepted unreachable accuracy")
    }
  }
}

///|
test "observer draws are deterministic and simulate a linear staircase" {
  let curve = @observer.Curve::new(
    threshold=0.4,
    slope=2.0,
    guess_rate=0.5,
    lapse_rate=0.02,
  )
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
  let first = @observer.simulate_session(curve~, config~, seed=12345L)
  let second = @observer.simulate_session(curve~, config~, seed=12345L)
  assert_eq(first.stop_reason, second.stop_reason)
  assert_eq(first.trials.length(), second.trials.length())
  assert_true(first.trials.length() >= 1 && first.trials.length() <= 12)
  assert_eq(first.estimate.reason, second.estimate.reason)
  assert_eq(first.estimate.threshold, second.estimate.threshold)
  assert_eq(first.estimate.log10_sd, second.estimate.log10_sd)
  assert_eq(first.estimate.valid_count, second.estimate.valid_count)
  assert_eq(first.estimate.reversal_count, second.estimate.reversal_count)
  assert_eq(first.estimate.bound_hit_count, second.estimate.bound_hit_count)
  for i in 0..<first.trials.length() {
    let a = first.trials[i]
    let b = second.trials[i]
    assert_eq(a.index, b.index)
    assert_eq(a.level_before, b.level_before)
    assert_eq(a.probability, b.probability)
    assert_eq(a.uniform, b.uniform)
    assert_eq(a.correct, b.correct)
    assert_eq(a.step, b.step)
    assert_eq(a.level_after, b.level_after)
    assert_eq(a.moved, b.moved)
    assert_eq(a.reversal, b.reversal)
    assert_eq(a.state_before, b.state_before)
    assert_eq(a.state_after, b.state_after)
    if i > 0 {
      assert_eq(first.trials[i - 1].state_after, a.state_before)
      assert_eq(first.trials[i - 1].level_after, a.level_before)
      assert_eq(
        first.trials[i - 1].correct,
        first.trials[i - 1].uniform < first.trials[i - 1].probability,
      )
    }
  }
  assert_eq(48271L * 12345L % 2147483647L, first.trials[0].state_after)
  try ignore(@observer.Observer::new(curve~, seed=0L)) catch {
    @observer.InvalidSeed => ()
    _ => fail("wrong seed error")
  } noraise {
    _ => fail("accepted zero seed")
  }
}
