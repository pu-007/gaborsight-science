# Commit a Two-Interval Response in Memory

[English user guide](../docs/user-guide.md#commit-only-a-valid-response) · [简体中文用户指南](../docs/zh-CN/user-guide.md#只提交有效应答)

The example starts with two previous correct responses (`Two`). The host holds a pending plan for one trial and can read it again after an interruption. Only a valid response to the active attempt reaches `accept_response`. The example clears the pending plan on acceptance, so a duplicate call for this trial has no effect. A multi-trial host also has to check trial and attempt IDs before accepting a response.

Run `moon test two_interval/commit.mbt.md --target all --deny-warn` from the repository root. The test covers retry, a valid hit, a valid miss and duplicate delivery. All state is held in memory during the test.

```mbt check
///|
priv struct Trial {
  pending : @two_interval.Plan?
  cursor : @two_interval.State
  streak : @staircase.Streak
}

///|
fn accept_response(
  trial : Trial,
  selected : @two_interval.Interval,
) -> (Trial, @staircase.Step?) {
  match trial.pending {
    None => (trial, None)
    Some(pending) => {
      let (streak, step) = trial.streak.respond(
        correct=selected == pending.target_interval,
      )
      ({ pending: None, cursor: pending.state_after, streak, }, Some(step))
    }
  }
}

///|
test "retry keeps the pending plan and a valid response commits once" {
  let cursor = @two_interval.State::new(1L)
  let pending = cursor.plan()
  let trial : Trial = { pending: Some(pending), cursor, streak: Two, }

  // The host records the interruption separately and retries the pending plan.
  guard trial.pending is Some(retry) else { fail("expected a pending plan") }
  assert_eq(retry.state_before.value, 1L)
  assert_eq(retry.state_after.value, 48271L)
  assert_eq(retry.target_flags(), (true, false))
  assert_eq(trial.cursor.value, 1L)
  assert_eq(trial.streak, Two)

  let (hit, hit_step) = accept_response(trial, First)
  assert_eq(hit.cursor.value, 48271L)
  assert_eq(hit.streak, Zero)
  assert_eq(hit_step, Some(Decrease))
  assert_true(hit.pending is None)

  let (duplicate, duplicate_step) = accept_response(hit, First)
  assert_eq(duplicate.cursor.value, hit.cursor.value)
  assert_eq(duplicate.streak, hit.streak)
  assert_eq(duplicate_step, None)
  assert_eq(hit.cursor.plan().state_after.value, 182605794L)

  // A valid wrong choice also commits the plan, with an Increase step.
  let (miss, miss_step) = accept_response(trial, Second)
  assert_eq(miss.cursor.value, 48271L)
  assert_eq(miss.streak, Zero)
  assert_eq(miss_step, Some(Increase))
}
```
