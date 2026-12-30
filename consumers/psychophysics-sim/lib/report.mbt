///|
fn json_quote(text : String) -> String {
  let escaped = text
    .replace_all(old="\\", new="\\\\")
    .replace_all(old="\"", new="\\\"")
    .replace_all(old="\n", new="\\n")
    .replace_all(old="\r", new="\\r")
    .replace_all(old="\t", new="\\t")
  "\"" + escaped + "\""
}

///|
fn opt_number(value : Double?) -> String {
  match value {
    Some(number) => number.to_string()
    None => "null"
  }
}

///|
fn opt_number_csv(value : Double?) -> String {
  match value {
    Some(number) => number.to_string()
    None => ""
  }
}

///|
fn opt_string(value : String?) -> String {
  match value {
    Some(text) => json_quote(text)
    None => "null"
  }
}

///|
fn write_indent(out : StringBuilder, level : Int32) -> Unit {
  for _ in 0..<level {
    out.write_string("  ")
  }
}

///|
fn write_string_field(
  out : StringBuilder,
  level : Int32,
  key : String,
  value : String,
  last : Bool,
) -> Unit {
  write_indent(out, level)
  out.write_string(json_quote(key))
  out.write_string(": ")
  out.write_string(json_quote(value))
  if !last {
    out.write_string(",")
  }
  out.write_string("\n")
}

///|
fn write_raw_field(
  out : StringBuilder,
  level : Int32,
  key : String,
  raw : String,
  last : Bool,
) -> Unit {
  write_indent(out, level)
  out.write_string(json_quote(key))
  out.write_string(": ")
  out.write_string(raw)
  if !last {
    out.write_string(",")
  }
  out.write_string("\n")
}

///|
pub fn summary_json(
  study : StudyConfig,
  summary : StudySummary,
  trajectory : Trajectory?,
) -> String {
  let out = StringBuilder()
  out.write_string("{\n")
  write_string_field(out, 1, "schema", "psychophysics-sim-summary-v1", false)
  write_string_field(out, 1, "consumer", "psychophysics-sim", false)
  write_string_field(out, 1, "consumer_version", "0.1.0", false)
  write_string_field(
    out, 1, "science_module", "pu-007/gaborsight-science", false,
  )
  write_string_field(out, 1, "science_version_tested", "0.6.0", false)
  out.write_string("  \"algorithm_versions\": {\n")
  write_string_field(out, 2, "observer", @observer.algorithm_version, false)
  write_string_field(out, 2, "staircase", @staircase.algorithm_version, false)
  write_string_field(out, 2, "fit", @fit.algorithm_version, true)
  out.write_string("  },\n")
  out.write_string("  \"observer\": {\n")
  write_raw_field(out, 2, "threshold", study.threshold.to_string(), false)
  write_raw_field(out, 2, "slope", study.slope.to_string(), false)
  write_raw_field(out, 2, "guess_rate", study.guess_rate.to_string(), false)
  write_raw_field(out, 2, "lapse_rate", study.lapse_rate.to_string(), false)
  write_raw_field(
    out,
    2,
    "staircase_target_accuracy",
    staircase_target_accuracy.to_string(),
    false,
  )
  write_raw_field(
    out,
    2,
    "target_level",
    summary.target_level.to_string(),
    true,
  )
  out.write_string("  },\n")
  out.write_string("  \"staircase\": {\n")
  write_raw_field(out, 2, "start_level", study.start_level.to_string(), false)
  write_raw_field(out, 2, "min_level", study.min_level.to_string(), false)
  write_raw_field(out, 2, "max_level", study.max_level.to_string(), false)
  write_string_field(out, 2, "step_domain", study.step_kind.name(), false)
  match study.step_kind {
    Linear => {
      write_raw_field(
        out,
        2,
        "decrease_step",
        study.decrease_step.to_string(),
        false,
      )
      write_raw_field(
        out,
        2,
        "increase_step",
        study.increase_step.to_string(),
        false,
      )
    }
    Geometric => {
      write_raw_field(
        out,
        2,
        "decrease_ratio",
        study.decrease_ratio.to_string(),
        false,
      )
      write_raw_field(
        out,
        2,
        "increase_ratio",
        study.increase_ratio.to_string(),
        false,
      )
    }
  }
  write_raw_field(
    out,
    2,
    "target_reversals",
    "\{study.target_reversals}",
    false,
  )
  write_raw_field(
    out,
    2,
    "max_valid_trials",
    "\{study.max_valid_trials}",
    false,
  )
  write_raw_field(
    out,
    2,
    "discard_initial_reversals",
    "\{study.discard_initial_reversals}",
    false,
  )
  write_raw_field(
    out,
    2,
    "min_used_reversals",
    "\{study.min_used_reversals}",
    true,
  )
  out.write_string("  },\n")
  out.write_string("  \"simulation\": {\n")
  write_raw_field(out, 2, "count", "\{study.simulations}", false)
  write_raw_field(out, 2, "seed_first", "\{study.seed}", false)
  write_raw_field(
    out,
    2,
    "seed_last",
    "\{study.seed + (study.simulations - 1).to_int64()}",
    true,
  )
  out.write_string("  },\n")
  out.write_string("  \"summary\": {\n")
  write_raw_field(out, 2, "estimated", "\{summary.estimated}", false)
  write_raw_field(
    out,
    2,
    "estimate_rate",
    summary.estimate_rate.to_string(),
    false,
  )
  write_raw_field(
    out,
    2,
    "mean_estimate",
    opt_number(summary.mean_estimate),
    false,
  )
  write_raw_field(
    out,
    2,
    "mean_error_vs_target",
    opt_number(summary.mean_error_vs_target),
    false,
  )
  write_raw_field(
    out,
    2,
    "mean_absolute_error_vs_target",
    opt_number(summary.mean_absolute_error_vs_target),
    false,
  )
  write_raw_field(
    out,
    2,
    "rmse_vs_target",
    opt_number(summary.rmse_vs_target),
    false,
  )
  write_raw_field(
    out,
    2,
    "mean_error_vs_true_threshold",
    opt_number(summary.mean_error_vs_true_threshold),
    false,
  )
  write_raw_field(
    out,
    2,
    "rmse_vs_true_threshold",
    opt_number(summary.rmse_vs_true_threshold),
    false,
  )
  write_raw_field(
    out,
    2,
    "mean_valid_trials",
    summary.mean_valid_trials.to_string(),
    false,
  )
  write_raw_field(
    out,
    2,
    "mean_reversals",
    summary.mean_reversals.to_string(),
    false,
  )
  write_raw_field(
    out,
    2,
    "mean_log10_sd",
    opt_number(summary.mean_log10_sd),
    false,
  )
  write_raw_field(
    out,
    2,
    "bound_hit_rate",
    summary.bound_hit_rate.to_string(),
    false,
  )
  write_raw_field(
    out,
    2,
    "failure_reasons",
    "{\n" +
    "      \"no_valid_responses\": \{summary.no_valid_responses},\n" +
    "      \"not_stopped\": \{summary.not_stopped},\n" +
    "      \"insufficient_reversals\": \{summary.insufficient_reversals},\n" +
    "      \"bound_dominated\": \{summary.bound_dominated},\n" +
    "      \"unrepresentable_threshold\": \{summary.unrepresentable_threshold}\n" +
    "    }",
    false,
  )
  write_raw_field(
    out,
    2,
    "stop_reasons",
    "{\n" +
    "      \"reversal_target\": \{summary.reversal_target_stops},\n" +
    "      \"valid_trial_limit\": \{summary.valid_trial_limit_stops},\n" +
    "      \"none\": \{summary.no_stop_reason}\n" +
    "    }",
    true,
  )
  out.write_string("  },\n")
  out.write_string("  \"fit_check\": {\n")
  write_raw_field(out, 2, "seed", "\{summary.fit_seed}", false)
  write_raw_field(out, 2, "levels", "\{summary.fit_points}", false)
  write_raw_field(out, 2, "repeats", "\{summary.fit_repeats}", false)
  write_raw_field(
    out,
    2,
    "observations",
    "\{summary.fit_observation_count}",
    false,
  )
  write_raw_field(
    out,
    2,
    "threshold_min",
    summary.fit_level_min.to_string(),
    false,
  )
  write_raw_field(
    out,
    2,
    "threshold_max",
    summary.fit_level_max.to_string(),
    false,
  )
  write_raw_field(out, 2, "slope_min", fit_slope_min.to_string(), false)
  write_raw_field(out, 2, "slope_max", fit_slope_max.to_string(), false)
  write_raw_field(out, 2, "threshold", summary.fit_threshold.to_string(), false)
  write_raw_field(out, 2, "slope", summary.fit_slope.to_string(), false)
  write_raw_field(
    out,
    2,
    "log_likelihood",
    summary.fit_log_likelihood.to_string(),
    false,
  )
  write_raw_field(out, 2, "evaluations", "\{summary.fit_evaluations}", false)
  write_raw_field(
    out,
    2,
    "at_boundary",
    if summary.fit_at_boundary {
      "true"
    } else {
      "false"
    },
    true,
  )
  out.write_string("  }")
  match trajectory {
    Some(info) => {
      out.write_string(",\n")
      out.write_string("  \"trajectory\": {\n")
      write_raw_field(out, 2, "seed", "\{info.seed}", false)
      write_raw_field(out, 2, "trials", "\{info.trials}", false)
      write_string_field(out, 2, "estimate_reason", info.estimate_reason, false)
      write_raw_field(out, 2, "threshold", opt_number(info.threshold), false)
      write_raw_field(out, 2, "log10_sd", opt_number(info.log10_sd), false)
      write_raw_field(out, 2, "stop_reason", opt_string(info.stop_reason), true)
      out.write_string("  }\n")
    }
    None => out.write_string("\n")
  }
  out.write_string("}\n")
  out.to_string()
}

///|
pub fn summary_csv(study : StudyConfig, summary : StudySummary) -> String {
  let header =
    #|simulations,seed_first,seed_last,threshold,slope,guess_rate,lapse_rate,start_level,min_level,max_level,step_domain,decrease,increase,target_reversals,max_valid_trials,discard_initial_reversals,min_used_reversals,target_accuracy,target_level,estimated,estimate_rate,mean_estimate,mean_error_vs_target,mean_absolute_error_vs_target,rmse_vs_target,mean_error_vs_true_threshold,rmse_vs_true_threshold,mean_valid_trials,mean_reversals,mean_log10_sd,bound_hit_rate,no_valid_responses,not_stopped,insufficient_reversals,bound_dominated,unrepresentable_threshold,reversal_target_stops,valid_trial_limit_stops,no_stop_reason,fit_seed,fit_levels,fit_repeats,fit_observations,fit_threshold,fit_slope,fit_log_likelihood,fit_evaluations,fit_at_boundary
  let decrease = match study.step_kind {
    Linear => study.decrease_step
    Geometric => study.decrease_ratio
  }
  let increase = match study.step_kind {
    Linear => study.increase_step
    Geometric => study.increase_ratio
  }
  let row = "\{study.simulations},\{study.seed},\{study.seed + (study.simulations - 1).to_int64()},\{study.threshold},\{study.slope},\{study.guess_rate},\{study.lapse_rate},\{study.start_level},\{study.min_level},\{study.max_level},\{study.step_kind.name()},\{decrease},\{increase},\{study.target_reversals},\{study.max_valid_trials},\{study.discard_initial_reversals},\{study.min_used_reversals},\{staircase_target_accuracy},\{summary.target_level},\{summary.estimated},\{summary.estimate_rate},\{opt_number_csv(summary.mean_estimate)},\{opt_number_csv(summary.mean_error_vs_target)},\{opt_number_csv(summary.mean_absolute_error_vs_target)},\{opt_number_csv(summary.rmse_vs_target)},\{opt_number_csv(summary.mean_error_vs_true_threshold)},\{opt_number_csv(summary.rmse_vs_true_threshold)},\{summary.mean_valid_trials},\{summary.mean_reversals},\{opt_number_csv(summary.mean_log10_sd)},\{summary.bound_hit_rate},\{summary.no_valid_responses},\{summary.not_stopped},\{summary.insufficient_reversals},\{summary.bound_dominated},\{summary.unrepresentable_threshold},\{summary.reversal_target_stops},\{summary.valid_trial_limit_stops},\{summary.no_stop_reason},\{summary.fit_seed},\{summary.fit_points},\{summary.fit_repeats},\{summary.fit_observation_count},\{summary.fit_threshold},\{summary.fit_slope},\{summary.fit_log_likelihood},\{summary.fit_evaluations},\{summary.fit_at_boundary}"
  header + "\n" + row + "\n"
}
