///|
/// Version identifier for the deterministic Weibull maximum-likelihood fit.
pub let algorithm_version : String = "weibull-fit-grid-v1"

///|
/// Validation and numerical failures of the deterministic fit.
#derive(Eq, Debug)
pub(all) suberror FitError {
  InvalidGuessRate
  InvalidLapseRate
  InvalidRates
  InvalidThresholdBounds
  InvalidSlopeBounds
  InvalidLevel
  NoObservations
  NonFiniteLikelihood
  UnrepresentableCurve
}

///|
/// Fitting domain: fixed guess and lapse rates, with logarithmically spaced
/// positive bounds for the Weibull threshold and slope. All parameters are in
/// the same level unit and probability scale as `@observer.Curve`.
pub struct FitConfig {
  guess_rate : Double
  lapse_rate : Double
  threshold_min : Double
  threshold_max : Double
  slope_min : Double
  slope_max : Double
}

///|
/// Validate fitting configuration. Rates must be finite in `[0, 1)` with
/// `guess_rate + lapse_rate < 1`; bounds must be finite positive with strict
/// lower < upper ordering.
pub fn FitConfig::new(
  guess_rate~ : Double,
  lapse_rate~ : Double,
  threshold_min~ : Double,
  threshold_max~ : Double,
  slope_min~ : Double,
  slope_max~ : Double,
) -> FitConfig raise FitError {
  guard guess_rate.is_finite() && guess_rate >= 0 && guess_rate < 1 else {
    raise InvalidGuessRate
  }
  guard lapse_rate.is_finite() && lapse_rate >= 0 && lapse_rate < 1 else {
    raise InvalidLapseRate
  }
  guard guess_rate + lapse_rate < 1 else { raise InvalidRates }
  guard threshold_min.is_finite() &&
    threshold_max.is_finite() &&
    threshold_min > 0 &&
    threshold_max > 0 &&
    threshold_min < threshold_max else {
    raise InvalidThresholdBounds
  }
  guard slope_min.is_finite() &&
    slope_max.is_finite() &&
    slope_min > 0 &&
    slope_max > 0 &&
    slope_min < slope_max else {
    raise InvalidSlopeBounds
  }
  {
    guess_rate,
    lapse_rate,
    threshold_min,
    threshold_max,
    slope_min,
    slope_max,
  }
}

///|
/// One binary observation at a finite non-negative level.
pub struct Observation {
  level : Double
  correct : Bool
}

///|
/// Construct a checked binary observation.
pub fn Observation::new(
  level~ : Double,
  correct~ : Bool,
) -> Observation raise FitError {
  guard level.is_finite() && level >= 0 else { raise InvalidLevel }
  { level, correct, }
}

///|
/// Fitted maximum-likelihood Weibull curve and audit fields.
pub struct Fit {
  curve : @observer.Curve
  log_likelihood : Double
  evaluations : Int32
  at_boundary : Bool
}

///|
fn log_likelihood(
  config : FitConfig,
  observations : ReadOnlyArray[Observation],
  threshold_log : Double,
  slope_log : Double,
) -> Double? {
  let curve = @observer.Curve::new(
    threshold=@math.pow(10.0, threshold_log),
    slope=@math.pow(10.0, slope_log),
    guess_rate=config.guess_rate,
    lapse_rate=config.lapse_rate,
  ) catch {
    _ => return None
  }
  let mut total = 0.0
  for observation in observations {
    let p = curve.probability(level=observation.level) catch {
      _ => return None
    }
    let q = if observation.correct { p } else { 1.0 - p }
    let safe = if q < 1.0e-15 {
      1.0e-15
    } else if q > 1.0 - 1.0e-15 {
      1.0 - 1.0e-15
    } else {
      q
    }
    total += @math.ln(safe)
    if !total.is_finite() {
      return None
    }
  }
  Some(total)
}

///|
/// Fit the Weibull threshold and slope by maximum likelihood with fixed guess
/// and lapse rates. A deterministic coarse logarithmic grid is refined by a
/// pattern search with halving log10 steps until both steps are at most
/// `1e-10` or 256 refinement rounds pass. Observations must be non-empty and
/// finite; zero-probability log terms are floored at `1e-15` for numerical
/// stability. The returned curve uses the fitted parameters and the supplied
/// fixed rates.
pub fn fit_weibull(
  observations : ReadOnlyArray[Observation],
  config~ : FitConfig,
) -> Fit raise FitError {
  guard observations.length() > 0 else { raise NoObservations }
  for observation in observations {
    guard observation.level.is_finite() && observation.level >= 0 else {
      raise InvalidLevel
    }
  }
  let threshold_low = @math.log10(config.threshold_min)
  let threshold_high = @math.log10(config.threshold_max)
  let slope_low = @math.log10(config.slope_min)
  let slope_high = @math.log10(config.slope_max)
  let threshold_points = 33
  let slope_points = 17
  let threshold_span = threshold_high - threshold_low
  let slope_span = slope_high - slope_low
  let mut best_threshold = threshold_low
  let mut best_slope = slope_low
  let mut best_value : Double? = None
  let mut evaluations = 0
  for ti in 0..<threshold_points {
    let threshold_log = threshold_low +
      threshold_span * ti.to_double() / (threshold_points - 1).to_double()
    for si in 0..<slope_points {
      let slope_log = slope_low +
        slope_span * si.to_double() / (slope_points - 1).to_double()
      let value = log_likelihood(config, observations, threshold_log, slope_log)
      evaluations += 1
      match value {
        Some(candidate) =>
          match best_value {
            Some(current) =>
              if candidate > current {
                best_threshold = threshold_log
                best_slope = slope_log
                best_value = Some(candidate)
              }
            None => {
              best_threshold = threshold_log
              best_slope = slope_log
              best_value = Some(candidate)
            }
          }
        None => ()
      }
    }
  }
  guard best_value is Some(_) else { raise NonFiniteLikelihood }
  let mut threshold_step = threshold_span /
    ((threshold_points - 1).to_double() * 2.0)
  let mut slope_step = slope_span / ((slope_points - 1).to_double() * 2.0)
  let mut rounds = 0
  while rounds < 256 && (threshold_step > 1.0e-10 || slope_step > 1.0e-10) {
    rounds += 1
    let mut improved = false
    let candidates : Array[(Double, Double)] = [
      (best_threshold - threshold_step, best_slope),
      (best_threshold + threshold_step, best_slope),
      (best_threshold, best_slope - slope_step),
      (best_threshold, best_slope + slope_step),
      (best_threshold - threshold_step, best_slope - slope_step),
      (best_threshold - threshold_step, best_slope + slope_step),
      (best_threshold + threshold_step, best_slope - slope_step),
      (best_threshold + threshold_step, best_slope + slope_step),
    ]
    for candidate in candidates {
      let threshold_log = candidate.0.clamp(
        min=threshold_low,
        max=threshold_high,
      )
      let slope_log = candidate.1.clamp(min=slope_low, max=slope_high)
      let value = log_likelihood(config, observations, threshold_log, slope_log)
      evaluations += 1
      match (value, best_value) {
        (Some(candidate_value), Some(current)) =>
          if candidate_value > current {
            best_threshold = threshold_log
            best_slope = slope_log
            best_value = Some(candidate_value)
            improved = true
          }
        _ => ()
      }
    }
    if !improved {
      threshold_step *= 0.5
      slope_step *= 0.5
    }
  }
  let curve = @observer.Curve::new(
    threshold=@math.pow(10.0, best_threshold),
    slope=@math.pow(10.0, best_slope),
    guess_rate=config.guess_rate,
    lapse_rate=config.lapse_rate,
  ) catch {
    _ => raise UnrepresentableCurve
  }
  let at_boundary = (best_threshold - threshold_low).abs() <= 1.0e-9 ||
    (best_threshold - threshold_high).abs() <= 1.0e-9 ||
    (best_slope - slope_low).abs() <= 1.0e-9 ||
    (best_slope - slope_high).abs() <= 1.0e-9
  { curve, log_likelihood: best_value.unwrap(), evaluations, at_boundary, }
}
