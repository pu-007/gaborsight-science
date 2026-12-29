///|
fn reject_message(action : () -> Unit raise @sim.SimError) -> String {
  let outcome : Result[Unit, String] = Ok(action()) catch {
    @sim.InvalidArgument(message) => Err(message)
  }
  match outcome {
    Ok(_) => ""
    Err(message) => message
  }
}

///|
test "default study is deterministic and separates failure reasons" {
  let study = @sim.StudyConfig::default()
  let summary = @sim.simulate_study(study)
  assert_eq(summary.estimated, 191)
  assert_true((summary.estimate_rate - 0.955).abs() < 1.0e-12)
  let failures = summary.no_valid_responses +
    summary.not_stopped +
    summary.insufficient_reversals +
    summary.bound_dominated +
    summary.unrepresentable_threshold
  assert_eq(summary.estimated + failures, study.simulations)
  let stops = summary.reversal_target_stops +
    summary.valid_trial_limit_stops +
    summary.no_stop_reason
  assert_eq(stops, study.simulations)
  assert_true(summary.mean_valid_trials > 10.0)
  assert_true(summary.mean_valid_trials <= study.max_valid_trials.to_double())
  assert_true(summary.fit_observation_count == 128)
  assert_true(summary.fit_evaluations > 0)
  assert_true(summary.fit_log_likelihood.is_finite())
  let again = @sim.simulate_study(study)
  let first_json = @sim.summary_json(study, summary, None)
  let second_json = @sim.summary_json(study, again, None)
  assert_eq(first_json, second_json)
}

///|
test "json and csv summaries agree on the configured run" {
  let study = @sim.StudyConfig::default()
  let summary = @sim.simulate_study(study)
  let text = @sim.summary_json(study, summary, None)
  let parsed = @json.parse(text)
  guard parsed
    is {
      "schema": String(schema),
      "simulation": {
        "count": Number(count, ..),
        "seed_first": Number(first, ..),
        ..
      },
      "summary": {
        "estimated": Number(estimated, ..),
        "estimate_rate": Number(rate, ..),
        "failure_reasons": {
          "insufficient_reversals": Number(insufficient, ..),
          ..
        },
        ..
      },
      "fit_check": { "observations": Number(observations, ..), .. },
      ..
    } else {
    fail("unexpected summary JSON shape")
  }
  assert_eq(schema, "psychophysics-sim-summary-v1")
  assert_eq(count.to_int(), 200)
  assert_eq(first.to_int(), 1)
  assert_eq(estimated.to_int(), 191)
  assert_true((rate - 0.955).abs() < 1.0e-12)
  assert_eq(insufficient.to_int(), summary.insufficient_reversals)
  assert_eq(observations.to_int(), 128)
  let csv = @sim.summary_csv(study, summary)
  let lines = csv.split("\n").collect()
  assert_eq(lines.length(), 3)
  assert_eq(lines[0].split(",").count(), lines[1].split(",").count())
  assert_true(lines[1].has_prefix("200,1,200,0.4,2"))
}

///|
test "trajectory CSV is deterministic and has one row per trial" {
  let study : @sim.StudyConfig = {
    ..@sim.StudyConfig::default(),
    simulations: 1,
    seed: 7L,
  }
  let first = @sim.simulate_trajectory(study, 7L)
  let second = @sim.simulate_trajectory(study, 7L)
  assert_eq(first.csv, second.csv)
  assert_true(first.trials > 0)
  let lines = first.csv.split("\n").collect()
  assert_eq(lines.length(), first.trials + 2)
  assert_true(
    lines[0].has_prefix(
      "index,level_before,probability,uniform,correct,step,level_after,moved,reversal",
    ),
  )
  assert_true(lines[1].split(",").count() == lines[0].split(",").count())
  let other = @sim.simulate_trajectory(study, 8L)
  assert_true(other.csv != first.csv)
  let json = @sim.summary_json(study, @sim.simulate_study(study), Some(first))
  let parsed = @json.parse(json)
  guard parsed
    is {
      "trajectory": {
        "seed": Number(seed, ..),
        "trials": Number(trials, ..),
        "estimate_reason": String(reason),
        ..
      },
      ..
    } else {
    fail("missing trajectory summary")
  }
  assert_eq(seed.to_int(), 7)
  assert_eq(trials.to_int(), first.trials)
  assert_eq(reason, first.estimate_reason)
}

///|
test "geometric staircase step domain is configurable" {
  let study : @sim.StudyConfig = {
    ..@sim.StudyConfig::default(),
    step_kind: @sim.Geometric,
    simulations: 25,
    seed: 3L,
    fit_points: 6,
    fit_repeats: 8,
  }
  let summary = @sim.simulate_study(study)
  let failures = summary.no_valid_responses +
    summary.not_stopped +
    summary.insufficient_reversals +
    summary.bound_dominated +
    summary.unrepresentable_threshold
  assert_eq(summary.estimated + failures, study.simulations)
  let text = @sim.summary_json(study, summary, None)
  assert_true(text.contains("\"step_domain\": \"geometric\""))
  assert_true(text.contains("\"decrease_ratio\": 0.8"))
  let csv = @sim.summary_csv(study, summary)
  assert_true(csv.contains("geometric,0.8,1.25"))
}

///|
test "invalid configurations report specific arguments" {
  let base = @sim.StudyConfig::default()
  let bad_threshold = reject_message(() => {
    @sim.validate_config({ ..base, threshold: 0.0, })
  })
  assert_true(bad_threshold.contains("threshold"))
  let bad_rates = reject_message(() => {
    @sim.validate_config({ ..base, guess_rate: 0.6, lapse_rate: 0.5, })
  })
  assert_true(
    bad_rates.contains("guess_rate") || bad_rates.contains("lapse_rate"),
  )
  let bad_bounds = reject_message(() => {
    @sim.validate_config({ ..base, start_level: 2.0, })
  })
  assert_true(bad_bounds.contains("start_level"))
  let bad_reversals = reject_message(() => {
    @sim.validate_config({ ..base, min_used_reversals: 10, })
  })
  assert_true(bad_reversals.contains("reversals"))
  let bad_sims = reject_message(() => {
    @sim.validate_config({ ..base, simulations: 0, })
  })
  assert_true(bad_sims.contains("simulations"))
  let bad_seed = reject_message(() => {
    @sim.validate_config({ ..base, seed: 0L, })
  })
  assert_true(bad_seed.contains("seed"))
  let bad_seed_end = reject_message(() => {
    @sim.validate_config({ ..base, seed: 2147483646L, simulations: 2, })
  })
  assert_true(bad_seed_end.contains("2147483646"))
  let bad_fit = reject_message(() => {
    @sim.validate_config({ ..base, fit_points: 1, })
  })
  assert_true(bad_fit.contains("fit_points"))
  let bad_domain = reject_message(() => {
    ignore(@sim.parse_step_kind("logarithmic"))
  })
  assert_true(bad_domain.contains("linear"))
  let bad_trajectory_seed = reject_message(() => {
    ignore(@sim.simulate_trajectory(base, 0L))
  })
  assert_true(bad_trajectory_seed.contains("trajectory seed"))
}

///|
test "an impossible short session records failures without crashing" {
  let study : @sim.StudyConfig = {
    ..@sim.StudyConfig::default(),
    max_valid_trials: 1,
    target_reversals: 4,
    discard_initial_reversals: 0,
    min_used_reversals: 4,
    simulations: 10,
    seed: 1L,
    fit_points: 4,
    fit_repeats: 4,
  }
  let summary = @sim.simulate_study(study)
  assert_eq(summary.estimated, 0)
  assert_true(summary.mean_estimate is None)
  let text = @sim.summary_json(study, summary, None)
  assert_true(text.contains("\"mean_estimate\": null"))
  assert_true(text.contains("\"rmse_vs_target\": null"))
  let csv = @sim.summary_csv(study, summary)
  assert_true(csv.contains(",0,0,"))
}
