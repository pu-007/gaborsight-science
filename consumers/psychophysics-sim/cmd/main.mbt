///|
fn build_command() -> @argparse.Command {
  @argparse.Command(
    "psychophysics-sim",
    version="0.1.0",
    about="Simulate a configurable adaptive staircase with the public GaborSight Science observer, staircase and fit APIs.",
    options=[
      @argparse.OptionArg(
        "threshold",
        long="threshold",
        about="true Weibull threshold parameter in the level unit [default: 0.4]",
        default_values=["0.4"],
      ),
      @argparse.OptionArg(
        "slope",
        long="slope",
        about="Weibull slope [default: 2]",
        default_values=["2"],
      ),
      @argparse.OptionArg(
        "guess_rate",
        long="guess-rate",
        about="guess rate in [0, 1) [default: 0.5]",
        default_values=["0.5"],
      ),
      @argparse.OptionArg(
        "lapse_rate",
        long="lapse-rate",
        about="lapse rate in [0, 1) [default: 0.02]",
        default_values=["0.02"],
      ),
      @argparse.OptionArg(
        "start_level",
        long="start-level",
        about="staircase start level [default: 0.4]",
        default_values=["0.4"],
      ),
      @argparse.OptionArg(
        "min_level",
        long="min-level",
        about="lower staircase bound [default: 0.1]",
        default_values=["0.1"],
      ),
      @argparse.OptionArg(
        "max_level",
        long="max-level",
        about="upper staircase bound [default: 0.9]",
        default_values=["0.9"],
      ),
      @argparse.OptionArg(
        "step_domain",
        long="step-domain",
        about="linear or geometric step domain [default: linear]",
        default_values=["linear"],
      ),
      @argparse.OptionArg(
        "decrease_step",
        long="decrease-step",
        about="linear decrease step [default: 0.05]",
        default_values=["0.05"],
      ),
      @argparse.OptionArg(
        "increase_step",
        long="increase-step",
        about="linear increase step [default: 0.05]",
        default_values=["0.05"],
      ),
      @argparse.OptionArg(
        "decrease_ratio",
        long="decrease-ratio",
        about="geometric decrease ratio [default: 0.8]",
        default_values=["0.8"],
      ),
      @argparse.OptionArg(
        "increase_ratio",
        long="increase-ratio",
        about="geometric increase ratio [default: 1.25]",
        default_values=["1.25"],
      ),
      @argparse.OptionArg(
        "target_reversals",
        long="target-reversals",
        about="reversals needed to stop [default: 4]",
        default_values=["4"],
      ),
      @argparse.OptionArg(
        "max_valid_trials",
        long="max-valid-trials",
        about="maximum valid trials [default: 30]",
        default_values=["30"],
      ),
      @argparse.OptionArg(
        "discard_initial_reversals",
        long="discard-initial-reversals",
        about="initial reversals excluded from the estimate [default: 1]",
        default_values=["1"],
      ),
      @argparse.OptionArg(
        "min_used_reversals",
        long="min-used-reversals",
        about="minimum used reversals required for an estimate [default: 3]",
        default_values=["3"],
      ),
      @argparse.OptionArg(
        "simulations",
        long="simulations",
        about="number of simulated sessions [default: 200]",
        default_values=["200"],
      ),
      @argparse.OptionArg(
        "seed",
        long="seed",
        about="first observer seed in 1..=2147483646; seeds increment per run [default: 1]",
        default_values=["1"],
      ),
      @argparse.OptionArg(
        "fit_points",
        long="fit-points",
        about="fixed levels used by the Weibull fit check [default: 8]",
        default_values=["8"],
      ),
      @argparse.OptionArg(
        "fit_repeats",
        long="fit-repeats",
        about="observations per fixed level in the fit check [default: 16]",
        default_values=["16"],
      ),
      @argparse.OptionArg(
        "format",
        long="format",
        about="summary output format: json or csv [default: json]",
        default_values=["json"],
      ),
      @argparse.OptionArg(
        "output",
        short='o',
        long="output",
        about="write the summary to this file instead of stdout",
      ),
      @argparse.OptionArg(
        "trajectory",
        long="trajectory",
        about="write one explicit-seed trajectory as CSV to this path",
      ),
      @argparse.OptionArg(
        "trajectory_seed",
        long="trajectory-seed",
        about="seed for --trajectory [default: --seed]",
      ),
    ],
  )
}

///|
fn get_value(
  matches : @argparse.Matches,
  key : String,
) -> String raise @sim.SimError {
  match matches.values.get(key) {
    Some([value, ..]) => value
    _ => raise @sim.InvalidArgument("missing value for option '\{key}'")
  }
}

///|
fn optional_value(matches : @argparse.Matches, key : String) -> String? {
  match matches.values.get(key) {
    Some([value, ..]) => Some(value)
    _ => None
  }
}

///|
fn parse_double_arg(
  matches : @argparse.Matches,
  key : String,
  label : String,
) -> Double raise @sim.SimError {
  let raw = get_value(matches, key)
  @string.parse_double(raw[:]) catch {
    _ => raise @sim.InvalidArgument("\{label} expects a number, got '\{raw}'")
  }
}

///|
fn parse_int_arg(
  matches : @argparse.Matches,
  key : String,
  label : String,
) -> Int32 raise @sim.SimError {
  let raw = get_value(matches, key)
  @string.parse_int(raw[:]) catch {
    _ => raise @sim.InvalidArgument("\{label} expects an integer, got '\{raw}'")
  }
}

///|
fn parse_int64_arg(
  matches : @argparse.Matches,
  key : String,
  label : String,
) -> Int64 raise @sim.SimError {
  let raw = get_value(matches, key)
  @string.parse_int64(raw[:]) catch {
    _ => raise @sim.InvalidArgument("\{label} expects an integer, got '\{raw}'")
  }
}

///|
fn config_from_matches(
  matches : @argparse.Matches,
) -> @sim.StudyConfig raise @sim.SimError {
  let config : @sim.StudyConfig = {
    threshold: parse_double_arg(matches, "threshold", "--threshold"),
    slope: parse_double_arg(matches, "slope", "--slope"),
    guess_rate: parse_double_arg(matches, "guess_rate", "--guess-rate"),
    lapse_rate: parse_double_arg(matches, "lapse_rate", "--lapse-rate"),
    start_level: parse_double_arg(matches, "start_level", "--start-level"),
    min_level: parse_double_arg(matches, "min_level", "--min-level"),
    max_level: parse_double_arg(matches, "max_level", "--max-level"),
    step_kind: @sim.parse_step_kind(get_value(matches, "step_domain")),
    decrease_step: parse_double_arg(matches, "decrease_step", "--decrease-step"),
    increase_step: parse_double_arg(matches, "increase_step", "--increase-step"),
    decrease_ratio: parse_double_arg(
      matches, "decrease_ratio", "--decrease-ratio",
    ),
    increase_ratio: parse_double_arg(
      matches, "increase_ratio", "--increase-ratio",
    ),
    target_reversals: parse_int_arg(
      matches, "target_reversals", "--target-reversals",
    ),
    max_valid_trials: parse_int_arg(
      matches, "max_valid_trials", "--max-valid-trials",
    ),
    discard_initial_reversals: parse_int_arg(
      matches, "discard_initial_reversals", "--discard-initial-reversals",
    ),
    min_used_reversals: parse_int_arg(
      matches, "min_used_reversals", "--min-used-reversals",
    ),
    simulations: parse_int_arg(matches, "simulations", "--simulations"),
    seed: parse_int64_arg(matches, "seed", "--seed"),
    fit_points: parse_int_arg(matches, "fit_points", "--fit-points"),
    fit_repeats: parse_int_arg(matches, "fit_repeats", "--fit-repeats"),
  }
  @sim.validate_config(config)
  config
}

///|
fn parse_format(text : String) -> String raise @sim.SimError {
  let lowered = text.to_lower()
  if lowered == "json" || lowered == "csv" {
    lowered
  } else {
    raise @sim.InvalidArgument(
      "unknown format '\{text}' (expected json or csv)",
    )
  }
}

///|
fn parent_dir(path : String) -> String? {
  match path.rev_split_once("/") {
    Some((dir, _)) => if dir.is_empty() { None } else { Some(dir.to_owned()) }
    None =>
      match path.rev_split_once("\\") {
        Some((dir, _)) =>
          if dir.is_empty() {
            None
          } else {
            Some(dir.to_owned())
          }
        None => None
      }
  }
}

///|
async fn write_text(path : String, text : String) -> Unit raise @sim.SimError {
  match parent_dir(path) {
    Some(dir) =>
      @fs.mkdir(dir, recursive=true, allow_existing=true) catch {
        _ => raise @sim.InvalidArgument("cannot create directory '\{dir}'")
      }
    None => ()
  }
  @fs.write_text(path, text) catch {
    _ => raise @sim.InvalidArgument("cannot write file '\{path}'")
  }
}

///|
async fn write_stdout(text : String) -> Unit raise @sim.SimError {
  @stdio.stdout.write(@utf8.encode(text)) catch {
    _ => raise @sim.InvalidArgument("cannot write summary to stdout")
  }
}

///|
async fn notice(text : String) -> Unit noraise {
  @stdio.stderr.write(@utf8.encode("\{text}\n")) catch {
    _ => ()
  }
}

///|
async fn report_error(message : String) -> Unit noraise {
  @stdio.stderr.write(@utf8.encode("error: \{message}\n")) catch {
    _ => ()
  }
}

///|
async fn run(matches : @argparse.Matches) -> Unit raise @sim.SimError {
  let study = config_from_matches(matches)
  let format = parse_format(get_value(matches, "format"))
  let summary = @sim.simulate_study(study)
  let trajectory = match optional_value(matches, "trajectory") {
    Some(path) => {
      let seed = match optional_value(matches, "trajectory_seed") {
        Some(raw) =>
          @string.parse_int64(raw[:]) catch {
            _ =>
              raise @sim.InvalidArgument(
                "--trajectory-seed expects an integer, got '\{raw}'",
              )
          }
        None => study.seed
      }
      let info = @sim.simulate_trajectory(study, seed)
      write_text(path, info.csv)
      notice(
        "wrote trajectory \{path} (\{info.trials} trials, seed \{info.seed})",
      )
      Some(info)
    }
    None => None
  }
  let text = if format == "json" {
    @sim.summary_json(study, summary, trajectory)
  } else {
    @sim.summary_csv(study, summary)
  }
  match optional_value(matches, "output") {
    Some(path) => {
      write_text(path, text)
      println("wrote \{path} (\{format})")
    }
    None => write_stdout(text)
  }
}

///|
async fn main {
  let outcome = build_command().parse_outcome(argv=@env.args()[1:])
  match outcome {
    @argparse.Help(text) => {
      println(text)
      @env.exit(0)
    }
    @argparse.Version(text) => {
      println(text)
      @env.exit(0)
    }
    @argparse.Failed(err) => {
      @stdio.stderr.write(@utf8.encode("\{err}\n")) catch {
        _ => ()
      }
      @env.exit(2)
    }
    @argparse.Parsed(matches) => {
      let result : Result[Unit, String] = Ok(run(matches)) catch {
        @sim.InvalidArgument(message) => Err(message)
      }
      let code = match result {
        Ok(_) => 0
        Err(message) => {
          report_error(message)
          2
        }
      }
      @env.exit(code)
    }
  }
}
