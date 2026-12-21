///|
test "known minstd_rand vector from the first seed" {
  assert_eq(@two_interval.algorithm_version, "minstd-rand-2ifc-v1")
  let first = @two_interval.State::new(1L).plan()
  assert_eq(first.state_before.value, 1L)
  assert_eq(first.state_after.value, 48271L)
  assert_eq(first.target_interval, @two_interval.First)
  assert_eq(first.target_flags(), (true, false))
  let second = first.state_after.plan()
  assert_eq(second.state_before.value, 48271L)
  assert_eq(second.state_after.value, 182605794L)
  assert_eq(second.target_interval, @two_interval.First)
  assert_eq(second.target_flags(), (true, false))
}

///|
test "known minstd_rand vector from the last seed" {
  let first = @two_interval.State::new(2147483646L).plan()
  assert_eq(first.state_before.value, 2147483646L)
  assert_eq(first.state_after.value, 2147435376L)
  assert_eq(first.target_interval, @two_interval.Second)
  assert_eq(first.target_flags(), (false, true))
  let second = first.state_after.plan()
  assert_eq(second.state_before.value, 2147435376L)
  assert_eq(second.state_after.value, 1964877853L)
  assert_eq(second.target_interval, @two_interval.Second)
  assert_eq(second.target_flags(), (false, true))
}

///|
test "state input must be representable and nonzero" {
  for
    value in [-9223372036854775808L, -1L, 0L, 2147483647L, 9223372036854775807L] {
    try @two_interval.State::new(value) catch {
      @two_interval.InvalidState(rejected) => assert_eq(rejected, value)
    } noraise {
      _ => fail("accepted invalid seed or state")
    }
  }
}

///|
test "retry preserves the plan and the next draw, even if redraw keeps the same target" {
  let first = @two_interval.State::new(1L).plan()
  let uninterrupted = first.state_after.plan()
  // Attempt two reads the saved plan again. It leaves the cursor at 48271.
  assert_eq(first.target_flags(), (true, false))
  assert_eq(first.target_flags(), (true, false))
  assert_eq(first.state_before.value, 1L)
  assert_eq(first.state_after.value, 48271L)
  let restored = @two_interval.State::new(first.state_after.value)
  let next = restored.plan()
  assert_eq(next.state_before.value, uninterrupted.state_before.value)
  assert_eq(next.state_after.value, 182605794L)
  assert_eq(next.state_after.value, uninterrupted.state_after.value)
  assert_eq(next.target_flags(), uninterrupted.target_flags())
  let regenerated = @two_interval.State::new(first.state_before.value).plan()
  assert_eq(regenerated.state_before.value, first.state_before.value)
  assert_eq(regenerated.state_after.value, first.state_after.value)
  assert_eq(regenerated.target_flags(), first.target_flags())
  // The wrong retry draws from the saved post-state. Its first target still
  // looks right, but the next scheduled trial now uses draw three.
  let redraw = first.state_after.plan()
  assert_eq(redraw.target_flags(), first.target_flags())
  assert_eq(redraw.state_after.value, 182605794L)
  let shifted = redraw.state_after.plan()
  assert_eq(shifted.state_before.value, 182605794L)
  assert_eq(shifted.state_after.value, 1291394886L)
  assert_eq(shifted.target_flags(), (false, true))
}

///|
test "adjacent generated states straddle the target split" {
  // Independent std::minstd_rand on these seeds gives adjacent states.
  let lower = @two_interval.State::new(123832544L).plan()
  let upper = @two_interval.State::new(2023651103L).plan()
  assert_eq(lower.state_after.value, 1073741823L)
  assert_eq(upper.state_after.value, 1073741824L)
  assert_eq(lower.target_flags(), (true, false))
  assert_eq(upper.target_flags(), (false, true))
}
