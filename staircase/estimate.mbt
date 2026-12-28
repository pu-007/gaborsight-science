///|
/// Algorithm version to record with each session and estimate for replay.
pub let algorithm_version : String = "staircase-session-v1"

///|
/// Explicit estimator outcome. `Estimated` is the only case with a threshold.
#derive(Eq, Debug)
pub(all) enum EstimateReason {
  Estimated
  NoValidResponses
  NotStopped
  InsufficientReversals
  BoundDominated
  UnrepresentableThreshold
}

///|
/// Threshold estimate and audit counts. `threshold` is the geometric mean of
/// the used reversal levels (the mean of their log10 values transformed back
/// with 10^x), in the same unit as the session levels. `log10_sd` is the
/// sample standard deviation (divisor n - 1) of those log10 values, or `None`
/// when fewer than two reversals are used. Missing values are `None`, never
/// zero. Reversal counts are not confidence intervals.
pub struct Estimate {
  reason : EstimateReason
  threshold : Double?
  log10_sd : Double?
  valid_count : Int32
  reversal_count : Int32
  used_reversal_count : Int32
  bound_hit_count : Int32
}

///|
/// Estimate a threshold only after the session has stopped. Reason precedence
/// is: `NoValidResponses` (zero accepted responses), `NotStopped` (session
/// active), `BoundDominated` (bound hits are at least half of valid responses,
/// using `bound_hit_count >= valid_count - valid_count / 2`), `InsufficientReversals`
/// (reversals remaining after discarding the initial configured count are
/// fewer than `min_used_reversals`), `UnrepresentableThreshold` (the
/// geometric mean transformed back by `10^x` is not a finite positive Double),
/// then `Estimated`. The first configured `discard_initial_reversals`
/// reversal levels are excluded from both the threshold and `log10_sd`.
pub fn Session::estimate(self : Session) -> Estimate {
  let reversal_count = self.reversal_count
  let discard = self.config.discard_initial_reversals
  let used = if reversal_count > discard { reversal_count - discard } else { 0 }
  let mut threshold : Double? = None
  let mut log10_sd : Double? = None
  let reason = if self.valid_count == 0 {
    NoValidResponses
  } else if self.stop_reason is None {
    NotStopped
  } else if self.bound_hit_count >= self.valid_count - self.valid_count / 2 {
    BoundDominated
  } else if used < self.config.min_used_reversals {
    InsufficientReversals
  } else {
    let start = discard.to_int()
    let count = used.to_int()
    let end = start + count
    let logs : Array[Double] = []
    let mut sum = 0.0
    for i in start..<end {
      let value = @math.log10(self.reversal_levels[i])
      logs.push(value)
      sum += value
    }
    let mean = sum / count.to_double()
    let candidate = @math.pow(10.0, mean)
    if !candidate.is_finite() || candidate <= 0.0 {
      UnrepresentableThreshold
    } else {
      threshold = Some(candidate)
      if count >= 2 {
        let mut squared = 0.0
        for value in logs {
          let delta = value - mean
          squared += delta * delta
        }
        log10_sd = Some((squared / (count - 1).to_double()).sqrt())
      }
      Estimated
    }
  }
  {
    reason,
    threshold,
    log10_sd,
    valid_count: self.valid_count,
    reversal_count,
    used_reversal_count: used,
    bound_hit_count: self.bound_hit_count,
  }
}
