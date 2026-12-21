///|
pub fn State::new(value : Int64) -> State raise StateError {
  guard value >= 1L && value <= 2147483646L else { raise InvalidState(value) }
  { value, }
}

///|
pub fn State::plan(
  self : State,
) -> Plan where {
  proof_require: valid_state(self.value),
  proof_ensure: result => plan_post(self, result),
} {
  // C++ minstd_rand: multiplier 48271, increment 0, modulus 2^31 - 1.
  let next = 48271L * self.value % 2147483647L
  let target_interval = if next <= 1073741823L { First } else { Second }
  { state_before: self, state_after: { value: next, }, target_interval, }
}

///|
pub fn Plan::target_flags(
  self : Plan,
) -> (Bool, Bool) where {
  proof_ensure: result => target_flags_post(self.target_interval, result),
} {
  match self.target_interval {
    First => (true, false)
    Second => (false, true)
  }
}
