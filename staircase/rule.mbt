///|
/// Direction refers to stimulus strength, independent of the response task.
#derive(Eq, Debug)
pub(all) enum Step {
  Hold
  Increase
  Decrease
}

///|
/// Progress within one group of three valid responses.
#derive(Eq, Debug)
pub(all) enum Streak {
  Zero
  One
  Two
}

///|
/// Consume one valid response. Reset the streak after either step.
/// The caller owns step sizes, bounds, reversal tracking and stopping rules.
pub fn Streak::respond(self : Streak, correct~ : Bool) -> (Streak, Step) {
  if !correct {
    return (Zero, Increase)
  }
  match self {
    Zero => (One, Hold)
    One => (Two, Hold)
    Two => (Zero, Decrease)
  }
}
