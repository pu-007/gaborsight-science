///|
/// The version to record with each input state for deterministic replay.
pub let algorithm_version : String = "minstd-rand-2ifc-v1"

///|
/// The position of the sole target in a two-interval trial.
#derive(Eq, Debug)
pub(all) enum Interval {
  First
  Second
}

///|
/// A validated, unitless PRNG state in 1..=2147483646.
pub struct State {
  value : Int64
}

///|
/// An immutable pair of intervals with one target and one PRNG transition.
pub struct Plan {
  state_before : State
  state_after : State
  target_interval : Interval
}

///|
/// Reject a raw state outside the nonzero domain of this algorithm.
#derive(Eq, Debug)
pub(all) suberror StateError {
  InvalidState(Int64)
}

///|
/// Start from a seed or resume from a recorded state, without drawing.
declare pub fn State::new(value : Int64) -> State raise StateError

///|
/// Draw exactly one new planned trial. Continue from its state_after.
declare pub fn State::plan(self : State) -> Plan

///|
/// Return the target flags in presentation order. Reuse this plan on retry.
declare pub fn Plan::target_flags(self : Plan) -> (Bool, Bool)
