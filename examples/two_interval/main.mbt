///|
fn show(
  trial : Int32,
  attempt : Int32,
  action : String,
  plan : @plan.Plan,
) -> Unit {
  let (first, _) = plan.target_flags()
  let target = if first { "1" } else { "2" }
  println(
    "\{trial}\t\{attempt}\t\{action}\t\{plan.state_before.value}\t\{plan.state_after.value}\t\{target}",
  )
}

///|
fn main {
  let before = @plan.State::new(1L)
  let first = before.plan()
  println(@plan.algorithm_version)
  println("Trial\tAttempt\tAction\tState before\tState after\tTarget interval")
  show(1, 1, "Draw", first)
  show(1, 2, "Reuse saved plan", first)
  show(2, 1, "Draw", first.state_after.plan())
}
