///|
test "fit rejects invalid domains and empty observations" {
  for bad in [-0.1, 1.0, @double.not_a_number, @double.infinity] {
    try
      ignore(
        @fit.FitConfig::new(
          guess_rate=bad,
          lapse_rate=0.02,
          threshold_min=0.1,
          threshold_max=1.0,
          slope_min=0.5,
          slope_max=4.0,
        ),
      )
    catch {
      @fit.InvalidGuessRate => ()
      _ => fail("wrong guess-rate error")
    } noraise {
      _ => fail("accepted invalid guess rate")
    }
    try
      ignore(
        @fit.FitConfig::new(
          guess_rate=0.5,
          lapse_rate=bad,
          threshold_min=0.1,
          threshold_max=1.0,
          slope_min=0.5,
          slope_max=4.0,
        ),
      )
    catch {
      @fit.InvalidLapseRate => ()
      _ => fail("wrong lapse-rate error")
    } noraise {
      _ => fail("accepted invalid lapse rate")
    }
  }
  try
    ignore(
      @fit.FitConfig::new(
        guess_rate=0.5,
        lapse_rate=0.5,
        threshold_min=0.1,
        threshold_max=1.0,
        slope_min=0.5,
        slope_max=4.0,
      ),
    )
  catch {
    @fit.InvalidRates => ()
    _ => fail("wrong combined-rate error")
  } noraise {
    _ => fail("accepted invalid combined rates")
  }
  for
    (lo, hi) in [
      (0.0, 1.0),
      (1.0, 1.0),
      (1.0, 0.5),
      (-1.0, 1.0),
      (@double.not_a_number, 1.0),
    ] {
    try
      ignore(
        @fit.FitConfig::new(
          guess_rate=0.5,
          lapse_rate=0.02,
          threshold_min=lo,
          threshold_max=hi,
          slope_min=0.5,
          slope_max=4.0,
        ),
      )
    catch {
      @fit.InvalidThresholdBounds => ()
      _ => fail("wrong threshold-bounds error")
    } noraise {
      _ => fail("accepted invalid threshold bounds")
    }
  }
  for (lo, hi) in [(0.0, 1.0), (2.0, 2.0), (2.0, 1.0), (-1.0, 1.0)] {
    try
      ignore(
        @fit.FitConfig::new(
          guess_rate=0.5,
          lapse_rate=0.02,
          threshold_min=0.1,
          threshold_max=1.0,
          slope_min=lo,
          slope_max=hi,
        ),
      )
    catch {
      @fit.InvalidSlopeBounds => ()
      _ => fail("wrong slope-bounds error")
    } noraise {
      _ => fail("accepted invalid slope bounds")
    }
  }
  try ignore(@fit.Observation::new(level=-0.1, correct=true)) catch {
    @fit.InvalidLevel => ()
    _ => fail("wrong observation error")
  } noraise {
    _ => fail("accepted invalid observation")
  }
  let config = @fit.FitConfig::new(
    guess_rate=0.5,
    lapse_rate=0.02,
    threshold_min=0.1,
    threshold_max=1.0,
    slope_min=0.5,
    slope_max=4.0,
  )
  try ignore(@fit.fit_weibull([], config~)) catch {
    @fit.NoObservations => ()
    _ => fail("wrong empty error")
  } noraise {
    _ => fail("accepted empty observations")
  }
}

///|
test "fit recovers a synthetic Weibull curve with deterministic ties" {
  let truth = @observer.Curve::new(
    threshold=0.4,
    slope=2.0,
    guess_rate=0.5,
    lapse_rate=0.02,
  )
  let config = @fit.FitConfig::new(
    guess_rate=0.5,
    lapse_rate=0.02,
    threshold_min=0.1,
    threshold_max=1.0,
    slope_min=0.5,
    slope_max=4.0,
  )
  let observations : Array[@fit.Observation] = []
  let mut observer = @observer.Observer::new(curve=truth, seed=12345L)
  for level in [0.1, 0.2, 0.3, 0.4, 0.5, 0.6, 0.8, 1.0] {
    for _ in 0..<24 {
      let (next, response) = observer.respond(level~)
      observer = next
      observations.push(
        @fit.Observation::new(level~, correct=response.correct) catch {
          _ => fail("invalid synthetic observation")
        },
      )
    }
  }
  let readonly_observations = ReadOnlyArray::from_iter(observations.iter())
  let fit = @fit.fit_weibull(readonly_observations, config~)
  assert_true(!fit.at_boundary)
  assert_true(fit.evaluations > 500)
  assert_true((fit.curve.threshold - 0.4).abs() <= 0.08)
  assert_true((fit.curve.slope - 2.0).abs() <= 0.5)
  assert_true(fit.curve.guess_rate == 0.5)
  assert_true(fit.curve.lapse_rate == 0.02)
  let second = @fit.fit_weibull(readonly_observations, config~)
  assert_eq(second.curve.threshold, fit.curve.threshold)
  assert_eq(second.curve.slope, fit.curve.slope)
  assert_eq(second.log_likelihood, fit.log_likelihood)
  assert_eq(second.evaluations, fit.evaluations)
  // A constant all-correct dataset has no finite interior optimum and must
  // report a boundary fit instead of pretending convergence.
  let all_correct : Array[@fit.Observation] = []
  for _ in 0..<20 {
    all_correct.push(
      @fit.Observation::new(level=0.8, correct=true) catch {
        _ => fail("invalid observation")
      },
    )
  }
  let readonly_correct = ReadOnlyArray::from_iter(all_correct.iter())
  let boundary = @fit.fit_weibull(readonly_correct, config~)
  assert_true(boundary.at_boundary)
}
