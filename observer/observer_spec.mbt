///|
/// Version identifier for the deterministic simulated observer and session
/// simulation contract.
pub let algorithm_version : String = "observer-weibull-minstd-v1"

///|
/// Deterministic failure modes for psychometric curves and simulations.
#derive(Eq, Debug)
pub(all) suberror ObserverError {
  InvalidThreshold
  InvalidSlope
  InvalidGuessRate
  InvalidLapseRate
  InvalidRates
  InvalidLevel
  InvalidAccuracy
  InvalidSeed
  Unrepresentable
}

///|
/// Two-alternative (or general forced-choice) Weibull psychometric curve:
///
/// `p(x) = gamma + (1 - gamma - delta) * (1 - exp(-(x / threshold)^slope))`
///
/// `threshold` is the positive level at which the Weibull factor reaches
/// `1 - exp(-1)`; `slope` is positive; `guess_rate` and `lapse_rate` are
/// finite probabilities in `[0, 1)` with `guess_rate + lapse_rate < 1`.
pub struct Curve {
  threshold : Double
  slope : Double
  guess_rate : Double
  lapse_rate : Double
}

///|
/// Validate and construct a Weibull curve. Reject non-finite or non-positive
/// threshold/slope, rates outside `[0, 1)`, or `guess_rate + lapse_rate >= 1`.
pub fn Curve::new(
  threshold~ : Double,
  slope~ : Double,
  guess_rate~ : Double,
  lapse_rate~ : Double,
) -> Curve raise ObserverError {
  guard threshold.is_finite() && threshold > 0 else { raise InvalidThreshold }
  guard slope.is_finite() && slope > 0 else { raise InvalidSlope }
  guard guess_rate.is_finite() && guess_rate >= 0 && guess_rate < 1 else {
    raise InvalidGuessRate
  }
  guard lapse_rate.is_finite() && lapse_rate >= 0 && lapse_rate < 1 else {
    raise InvalidLapseRate
  }
  guard guess_rate + lapse_rate < 1 else { raise InvalidRates }
  { threshold, slope, guess_rate, lapse_rate, }
}

///|
/// Probability of a correct response at a finite non-negative level in the
/// same unit as `threshold`.
pub fn Curve::probability(
  self : Curve,
  level~ : Double,
) -> Double raise ObserverError {
  guard level.is_finite() && level >= 0 else { raise InvalidLevel }
  let ratio = level / self.threshold
  let z = @math.pow(ratio, self.slope)
  let survival = @math.exp(-z)
  let p = self.guess_rate +
    (1.0 - self.guess_rate - self.lapse_rate) * (1.0 - survival)
  guard p.is_finite() && p >= 0 && p <= 1 else { raise Unrepresentable }
  p
}

///|
/// Invert the curve for a target accuracy strictly inside the reachable
/// interval `(guess_rate, 1 - lapse_rate)`. The result is a finite positive
/// level in the same unit as `threshold`.
pub fn Curve::level_for_accuracy(
  self : Curve,
  accuracy~ : Double,
) -> Double raise ObserverError {
  guard accuracy.is_finite() &&
    accuracy > self.guess_rate &&
    accuracy < 1.0 - self.lapse_rate else {
    raise InvalidAccuracy
  }
  let span = 1.0 - self.guess_rate - self.lapse_rate
  let fraction = (accuracy - self.guess_rate) / span
  guard fraction > 0 && fraction < 1 else { raise InvalidAccuracy }
  let base = -@math.ln_1p(-fraction)
  let level = self.threshold * @math.pow(base, 1.0 / self.slope)
  guard level.is_finite() && level > 0 else { raise Unrepresentable }
  level
}

///|
/// One deterministic Bernoulli draw from the observer's uniform variate.
pub struct Response {
  level : Double
  correct : Bool
  probability : Double
  uniform : Double
  state_before : Int64
  state_after : Int64
}

///|
/// Stateful deterministic observer. The state advances once per response with
/// `(48271 * state) mod 2147483647` in Int64; the uniform variate is
/// `(state_after - 1) / 2147483646`. Seeds are restricted to
/// `1..=2147483646`. No host clock or global random source is used.
pub struct Observer {
  curve : Curve
  state : Int64
}

///|
/// Create an observer at an explicit seed.
pub fn Observer::new(
  curve~ : Curve,
  seed~ : Int64,
) -> Observer raise ObserverError {
  guard seed > 0 && seed < 2147483647 else { raise InvalidSeed }
  { curve, state: seed, }
}

///|
/// Current recorded random state.
pub fn Observer::state(self : Observer) -> Int64 {
  self.state
}

///|
/// Expose the curve carried by this observer.
pub fn Observer::curve(self : Observer) -> Curve {
  self.curve
}

///|
/// Draw one response at `level`. Advances the deterministic state exactly
/// once, even when the resulting probability is at a boundary.
pub fn Observer::respond(
  self : Observer,
  level~ : Double,
) -> (Observer, Response) raise ObserverError {
  let probability = self.curve.probability(level~)
  let before = self.state
  let after = 48271L * before % 2147483647L
  guard after > 0 && after < 2147483647L else { raise Unrepresentable }
  let uniform = (after - 1L).to_double() / 2147483646.0
  let correct = uniform < probability
  (
    { ..self, state: after, },
    {
      level,
      correct,
      probability,
      uniform,
      state_before: before,
      state_after: after,
    },
  )
}

///|
/// One auditable trial of a simulated staircase session.
pub struct SimulatedTrial {
  index : Int32
  level_before : Double
  probability : Double
  uniform : Double
  correct : Bool
  step : @staircase.Step
  level_after : Double
  moved : Bool
  reversal : Bool
  state_before : Int64
  state_after : Int64
}

///|
/// Complete replayable result of simulating one deterministic staircase
/// session with a known observer curve.
pub struct Simulation {
  curve : Curve
  config : @staircase.SessionConfig
  seed : Int64
  trials : Array[SimulatedTrial]
  estimate : @staircase.Estimate
  stop_reason : @staircase.StopReason?
  final_level : Double
}

///|
/// Simulate valid responses from a deterministic observer at each already
/// reached staircase level until the session stops. Each trial consumes one
/// observer draw and one valid staircase response. The returned trial array
/// preserves the exact level, probability, uniform draw, transition and state
/// chain for independent replay.
pub fn simulate_session(
  curve~ : Curve,
  config~ : @staircase.SessionConfig,
  seed~ : Int64,
) -> Simulation raise ObserverError {
  let mut observer = Observer::new(curve~, seed~)
  let mut session = @staircase.Session::new(config)
  let trials : Array[SimulatedTrial] = []
  let mut index = 1
  while session.stop_reason() is None {
    let level_before = session.level()
    let (next_observer, response) = observer.respond(level=level_before)
    observer = next_observer
    let (next_session, transition) = session.respond(correct=response.correct)
    session = next_session
    trials.push({
      index,
      level_before,
      probability: response.probability,
      uniform: response.uniform,
      correct: response.correct,
      step: transition.step,
      level_after: transition.level_after,
      moved: transition.moved,
      reversal: transition.reversal,
      state_before: response.state_before,
      state_after: response.state_after,
    })
    index += 1
  }
  {
    curve,
    config,
    seed,
    trials,
    estimate: session.estimate(),
    stop_reason: session.stop_reason(),
    final_level: session.level(),
  }
}
