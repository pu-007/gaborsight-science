///|
test "six consecutive hits produce exactly two decreases" {
  let mut state = @staircase.Zero
  let steps = []
  for _ in 0..<6 {
    let (next, step) = state.respond(correct=true)
    steps.push(step)
    state = next
  }
  assert_eq(steps, [Hold, Hold, Decrease, Hold, Hold, Decrease])
  assert_eq(state, Zero)
}

///|
test "a miss increases strength and clears any pending streak" {
  for pending in [@staircase.Zero, One, Two] {
    assert_eq(pending.respond(correct=false), (Zero, Increase))
  }
}
