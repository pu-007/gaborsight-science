///|
/// Step domain for level updates. `Geometric` multiplies the positive level by
/// dimensionless ratios (`0 < decrease_ratio < 1`, `increase_ratio > 1`).
/// `Linear` adds and subtracts positive level increments in the same unit as
/// the levels; the result is clamped to the configured closed bounds.
#derive(Eq, Debug)
pub(all) enum StepDomain {
  Geometric(decrease_ratio~ : Double, increase_ratio~ : Double)
  Linear(decrease_step~ : Double, increase_step~ : Double)
}

///|
/// Why a staircase session stopped accepting valid responses.
#derive(Eq, Debug)
pub(all) enum StopReason {
  ReversalTarget
  ValidTrialLimit
}

///|
/// Invalid session configuration. Counts are non-negative integers; reversal
/// counts must be positive, and the discard plus minimum used counts cannot
/// exceed the target reversal count.
#derive(Eq, Debug)
pub(all) suberror StaircaseError {
  InvalidStartLevel
  InvalidMinLevel
  InvalidMaxLevel
  InvalidBounds
  StartOutsideBounds
  InvalidDecreaseRatio
  InvalidIncreaseRatio
  InvalidDecreaseStep
  InvalidIncreaseStep
  InvalidTargetReversals
  InvalidMaxValidTrial
  InvalidDiscardReversals
  InvalidMinUsedReversals
  IncompatibleReversalCounts
}

///|
/// Checked configuration for a deterministic 3-down/1-up session.
/// Levels are positive stimulus strengths in one caller-chosen unit. The
/// explicit `step_domain` carries either dimensionless geometric ratios or
/// additive steps in the level unit. The discard plus minimum used reversal
/// counts must not exceed `target_reversals`.
pub struct SessionConfig {
  start_level : Double
  min_level : Double
  max_level : Double
  step_domain : StepDomain
  target_reversals : Int32
  max_valid_trials : Int32
  discard_initial_reversals : Int32
  min_used_reversals : Int32
}

///|
/// Construct and validate a staircase configuration. Reject non-finite or
/// non-positive levels, min >= max, a start outside the closed bounds,
/// invalid geometric ratios (`0 < decrease_ratio < 1`, `increase_ratio > 1`)
/// or invalid linear steps (both finite and positive), and invalid or
/// incompatible counts.
pub fn SessionConfig::new(
  start_level~ : Double,
  min_level~ : Double,
  max_level~ : Double,
  step_domain~ : StepDomain,
  target_reversals~ : Int32,
  max_valid_trials~ : Int32,
  discard_initial_reversals~ : Int32,
  min_used_reversals~ : Int32,
) -> SessionConfig raise StaircaseError {
  guard min_level.is_finite() && min_level > 0 else { raise InvalidMinLevel }
  guard max_level.is_finite() && max_level > 0 else { raise InvalidMaxLevel }
  guard min_level < max_level else { raise InvalidBounds }
  guard start_level.is_finite() && start_level > 0 else {
    raise InvalidStartLevel
  }
  guard start_level >= min_level && start_level <= max_level else {
    raise StartOutsideBounds
  }
  match step_domain {
    Geometric(decrease_ratio~, increase_ratio~) => {
      guard decrease_ratio.is_finite() &&
        decrease_ratio > 0 &&
        decrease_ratio < 1 else {
        raise InvalidDecreaseRatio
      }
      guard increase_ratio.is_finite() && increase_ratio > 1 else {
        raise InvalidIncreaseRatio
      }
    }
    Linear(decrease_step~, increase_step~) => {
      guard decrease_step.is_finite() && decrease_step > 0 else {
        raise InvalidDecreaseStep
      }
      guard increase_step.is_finite() && increase_step > 0 else {
        raise InvalidIncreaseStep
      }
    }
  }
  guard target_reversals >= 1 else { raise InvalidTargetReversals }
  guard max_valid_trials >= 1 else { raise InvalidMaxValidTrial }
  guard discard_initial_reversals >= 0 else { raise InvalidDiscardReversals }
  guard min_used_reversals >= 1 else { raise InvalidMinUsedReversals }
  guard discard_initial_reversals.to_int64() + min_used_reversals.to_int64() <=
    target_reversals.to_int64() else {
    raise IncompatibleReversalCounts
  }
  {
    start_level,
    min_level,
    max_level,
    step_domain,
    target_reversals,
    max_valid_trials,
    discard_initial_reversals,
    min_used_reversals,
  }
}

///|
/// Auditable result of one `Session::respond` call. `step` is the requested
/// direction from `Streak::respond`; `level_before` and `level_after` are in
/// the configured level unit. A clipped step that does not move still records
/// its requested `step` but has `moved = false`.
pub struct Transition {
  step : Step
  level_before : Double
  level_after : Double
  moved : Bool
  reversal : Bool
}

///|
/// Immutable deterministic staircase session state.
struct Session {
  config : SessionConfig
  level : Double
  streak : Streak
  last_direction : Step?
  valid_count : Int32
  reversal_count : Int32
  bound_hit_count : Int32
  reversal_log_mean : Double
  reversal_log_m2 : Double
  stop_reason : StopReason?
}

///|
/// Start a fresh session at the configured start level with `Zero` streak,
/// no direction, and no valid trials or reversals.
pub fn Session::new(config : SessionConfig) -> Session {
  {
    config,
    level: config.start_level,
    streak: Zero,
    last_direction: None,
    valid_count: 0,
    reversal_count: 0,
    bound_hit_count: 0,
    reversal_log_mean: 0.0,
    reversal_log_m2: 0.0,
    stop_reason: None,
  }
}

///|
/// Current stimulus level in the configured unit.
pub fn Session::level(self : Session) -> Double {
  self.level
}

///|
/// Number of accepted valid responses.
pub fn Session::valid_count(self : Session) -> Int32 {
  self.valid_count
}

///|
/// Number of reversals of actual movement direction.
pub fn Session::reversal_count(self : Session) -> Int32 {
  self.reversal_count
}

///|
/// Number of requested non-Hold steps whose unclamped target reached or
/// crossed a bound.
pub fn Session::bound_hit_count(self : Session) -> Int32 {
  self.bound_hit_count
}

///|
/// Explicit stop reason, or `None` while the session remains active.
pub fn Session::stop_reason(self : Session) -> StopReason? {
  self.stop_reason
}

///|
/// Consume one valid response. A valid miss immediately requests `Increase`;
/// three consecutive valid hits request `Hold`, `Hold`, `Decrease` via
/// `Streak::respond`. Non-Hold levels are updated by the configured step
/// domain and clamped to the closed bounds. A non-Hold request whose unclamped
/// target is `<=` the minimum or `>=` the maximum counts as a bound hit.
/// Direction is recorded only by actual movement: a clipped request with no
/// movement changes no direction and creates no reversal. A reversal is counted
/// when actual movement changes direction, and its level is the level before
/// that movement. Stop checks run after each valid response: reaching
/// `target_reversals` yields `ReversalTarget` even if `max_valid_trials` is
/// also reached on that response; otherwise reaching `max_valid_trials` yields
/// `ValidTrialLimit`. Once stopped, further calls are no-ops that return the
/// same session and a `Hold` transition with no movement or reversal.
pub fn Session::respond(
  self : Session,
  correct~ : Bool,
) -> (Session, Transition) {
  match self.stop_reason {
    Some(_) =>
      (
        self,
        {
          step: Hold,
          level_before: self.level,
          level_after: self.level,
          moved: false,
          reversal: false,
        },
      )
    None => {
      let (next_streak, step) = self.streak.respond(correct~)
      let level_before = self.level
      let valid_count = self.valid_count + 1
      let mut level_after = level_before
      let mut moved = false
      let mut reversal = false
      let mut bound_hit_count = self.bound_hit_count
      let mut reversal_count = self.reversal_count
      let mut last_direction = self.last_direction
      let mut reversal_log_mean = self.reversal_log_mean
      let mut reversal_log_m2 = self.reversal_log_m2
      if step != Hold {
        let raw = match step {
          Decrease =>
            match self.config.step_domain {
              Geometric(decrease_ratio~, ..) => level_before * decrease_ratio
              Linear(decrease_step~, ..) => level_before - decrease_step
            }
          Increase =>
            match self.config.step_domain {
              Geometric(increase_ratio~, ..) => level_before * increase_ratio
              Linear(increase_step~, ..) => level_before + increase_step
            }
          Hold => level_before
        }
        let hits_bound = raw <= self.config.min_level ||
          raw >= self.config.max_level
        level_after = if raw <= self.config.min_level {
          self.config.min_level
        } else if raw >= self.config.max_level {
          self.config.max_level
        } else {
          raw
        }
        moved = level_after != level_before
        if hits_bound {
          bound_hit_count += 1
        }
        if moved {
          let changed = match last_direction {
            Some(previous) => previous != step
            None => false
          }
          if changed {
            reversal = true
            reversal_count += 1
            if reversal_count > self.config.discard_initial_reversals {
              let used = (reversal_count - self.config.discard_initial_reversals).to_double()
              let log_level = @math.log10(level_before)
              let delta = log_level - reversal_log_mean
              reversal_log_mean += delta / used
              reversal_log_m2 += delta * (log_level - reversal_log_mean)
            }
          }
          last_direction = Some(step)
        }
      }
      let stop = if reversal_count >= self.config.target_reversals {
        Some(ReversalTarget)
      } else if valid_count >= self.config.max_valid_trials {
        Some(ValidTrialLimit)
      } else {
        None
      }
      let next : Session = {
        config: self.config,
        level: level_after,
        streak: next_streak,
        last_direction,
        valid_count,
        reversal_count,
        bound_hit_count,
        reversal_log_mean,
        reversal_log_m2,
        stop_reason: stop,
      }
      (next, { step, level_before, level_after, moved, reversal, })
    }
  }
}
