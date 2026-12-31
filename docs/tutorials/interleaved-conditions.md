# Multi-Condition Interleaved Experimental Design

[Home](../../README.md) · [User Guide](../user-guide.md) · [简体中文](../zh-CN/tutorials/interleaved-conditions.md) · [Examples Gallery](../examples.md) · [Constant stimuli](constant-stimuli.md)

Many vision experiments compare several conditions in one session: three
spatial frequencies, flanked versus unflanked targets, or two orientations.
Running all trials of condition A, then all of B, then all of C (blocked
design) mixes condition effects with time: adaptation, fatigue, practice
and criterion drift can differ between blocks. Interleaving conditions
trial by trial spreads these effects and keeps the observer's task
comparable across conditions.

Science has no multi-condition scheduler API. The existing deterministic
pieces—`staircase.Session`, `observer.Observer`, `two_interval.State`—can
be composed by the host, one independent state per condition. This
tutorial shows that host pattern, separates what is implemented from what
remains host responsibility, and checks a synthetic three-condition run.

## Design: interleaving with independent state

The example uses three synthetic conditions `A`, `B`, `C` with different
Weibull thresholds (`0.25`, `0.40`, `0.65`), one independent
`staircase.Session` each, one `observer.Observer` each with its own seed,
and one `two_interval.State` each with its own seed. Trials are scheduled
round-robin `A, B, C`, skipping conditions that have already stopped.

The host must keep the following invariants explicit:

- **One state object per condition.** Do not share a `Session`,
  `two_interval.State` or `Observer` across conditions; sharing mixes
  adaptation histories and makes a condition's replay depend on the other
  condition's past.
- **One valid response = one commit.** For the active condition, read the
  pending `Plan`, evaluate one response, then commit exactly once:
  `plan.state_after` becomes the condition's plan cursor, and
  `session.respond(correct~)` advances that condition's staircase. Invalid
  trials, timeouts, focus loss and duplicate events must not advance either
  state.
- **Independent deterministic seeds.** Record the seed of each condition's
  plan and observer. The same seeds reproduce the same schedule and
  responses; using the same seed for all conditions would correlate their
  target-interval sequences unless deliberately designed.
- **Equal or documented exposure.** Count valid trials per condition.
  Round-robin gives near-equal exposure while all conditions are active;
  stopping changes counts, so report them rather than assuming balance.
- **Record condition identity with every trial.** Protocol ID, condition
  label, unit, level, target interval, response, validity, transition,
  stop reason and calibration must travel together.

Randomization of condition order, balanced Latin squares, carryover
control, interleaving across sessions and cross-condition stopping rules
are not library APIs; they belong to the host or are future work in the
[experiment engine design](../design.md).

![Interleaved three-condition run: top strip marks each global trial's condition and step type; bottom panel traces the three independent staircase levels over global trial index against their 79.37% targets.](../images/interleaved-design.svg)

*Plate: actual deterministic output of [examples/interleaved_conditions/main.mbt](../../examples/interleaved_conditions/main.mbt) (`interleaved-conditions-v1`): 3 conditions, round-robin schedule, 44 global trials, independent seeds. Top markers show requested step at each condition's own trial; dashed lines in the bottom panel are each condition's 79.37% target. [Full-size SVG](../images/interleaved-design.svg) · [Rebuild](../gallery.md#tutorial-figures)*

## Run the example and read the output

From the repository root of this source checkout:

```bash
set -o pipefail
moon run examples/interleaved_conditions --target js | python3 validation/interleaved_conditions.py
moon test staircase two_interval --target all --deny-warn
```

The independent Python replay reproduces the round-robin schedule, each
condition's two-interval plan state, observer PRNG chain, staircase
transitions, stop reasons and estimates. It prints:

```text
3 interleaved conditions, 44 global trials; max abs err=6.94e-18
```

Selected actual output:

```text
interleaved-conditions-v1 staircase-session-v1 observer-weibull-minstd-v1 minstd-rand-2ifc-v1
design schedule=round-robin(A,B,C) start=0.45 min=0.1 max=0.9 decrease_step=0.05 increase_step=0.05 target_reversals=3 max_valid_trials=30 discard_initial_reversals=0 min_used_reversals=2 max_global_trials=90
condition label=A threshold=0.25 slope=2 guess_rate=0.5 lapse_rate=0.02 target_79=0.2432116683076885 observer_seed=1001 plan_seed=101
condition label=B threshold=0.4 slope=2 guess_rate=0.5 lapse_rate=0.02 target_79=0.3891386692923016 observer_seed=2002 plan_seed=202
condition label=C threshold=0.65 slope=2 guess_rate=0.5 lapse_rate=0.02 target_79=0.6323503375999902 observer_seed=3003 plan_seed=303
ended global_trials=44
summary condition=A valid=19 reversals=3 used=3 bound_hits=0 stop=ReversalTarget estimate_reason=Estimated threshold=0.2971960976381565 log10_sd=0.0731493280655861
summary condition=B valid=10 reversals=3 used=3 bound_hits=0 stop=ReversalTarget estimate_reason=Estimated threshold=0.48274469230281486 log10_sd=0.026418099492647548
summary condition=C valid=15 reversals=3 used=3 bound_hits=0 stop=ReversalTarget estimate_reason=Estimated threshold=0.5633115856672879 log10_sd=0.057677322555802574
```

The run stops each condition by `ReversalTarget`; valid trial counts differ
(`19`, `10`, `15`) because each condition's responses and reversals differ.
The estimates (`0.297`, `0.483`, `0.563`) are short-session reversal-level
geometric means; they are not unbiased estimates of `0.25`, `0.40`, `0.65`
and are not a significance test between conditions. To compare conditions
scientifically you need longer sessions, uncertainty (see
[likelihood and uncertainty](fit-likelihood.md)) and a host-level statistical
plan.

## Minimal host composition pattern

The example's core loop (see
[examples/interleaved_conditions/main.mbt](../../examples/interleaved_conditions/main.mbt))
keeps arrays indexed by condition:

```moonbit
let plan = plan_states[cursor].plan()
let (next_observer, response) = observers[cursor].respond(
  level=level_before,
)
let (next_session, transition) = sessions[cursor].respond(
  correct=response.correct,
)
plan_states[cursor] = plan.state_after
observers[cursor] = next_observer
sessions[cursor] = next_session
```

In a real host, add the trial/attempt validity gate before replacing the
arrays and persist the pending plan until a valid response commits it. The
library functions are pure transitions; they do not read a clock, open a
store, or check whether a response is valid.

## Common errors

- **One shared state across conditions.** Using one `Session` for three
  conditions destroys condition-specific histories and makes the estimate
  uninterpretable. Keep separate state even if all conditions share a
  schedule.
- **Reusing seeds without intent.** Identical seeds across conditions make
  their target intervals and observer uniforms identical sequences; if
  that is not a deliberate matched design, record distinct seeds.
- **Advancing on invalid trials.** A missed response or duplicate key must
  not call `respond` or commit the plan; otherwise exposure and stopping
  diverge from the recorded data.
- **Hiding imbalance.** Round-robin is not perfectly balanced after
  conditions stop early. Report trials per condition, stop reasons and
  missing estimates; do not present the raw mean of whichever sessions
  completed as a clean comparison.
- **Confusing condition with level unit.** In this example all three
  conditions use nominal contrast; a real multi-frequency or multi-spacing
  study must record each condition's unit and mapping to stimulus.
- **Ignoring order effects.** Interleaving reduces block drift but does not
  remove adaptation or practice; counterbalancing and rest breaks are host
  design decisions.

## Limits and version notes

The scheduler, condition randomization, counterbalancing, invalid-trial
auditing, persistence and export are **not implemented** in Science; they
are planned host/engine work described in [docs/design.md](../design.md)
and [composition](../composition.md). The example demonstrates only a
deterministic host composition using public APIs. It uses synthetic
observers and the same short-session reliability limits as a single
staircase; it does not establish human performance.

All library packages used here (`staircase`, `observer`, `two_interval`)
are present in Mooncakes `0.6.0` (and earlier `0.5.0`). The example command
runs from this source checkout; follow the [Quickstart](../quickstart.md) in a consumer module
to use the same public calls from the registry.

## Rebuild and references

```bash
moon run examples/interleaved_conditions --target js | python3 validation/interleaved_conditions.py
moon run examples/interleaved_conditions --target js > /tmp/interleaved.out
python3 validation/interleaved_conditions_figure.py /tmp/interleaved.out docs/images/interleaved-design.svg
```

- Kingdom, F. A. A. & Prins, N. (2016). *Psychophysics: A Practical
  Introduction* (2nd ed.). Academic Press.
- Macmillan, N. A. & Creelman, C. D. (2005). *Detection Theory: A User's
  Guide* (2nd ed.). Lawrence Erlbaum.
- Pelli, D. G. & Bex, P. (2013). Measuring contrast sensitivity. *Vision
  Research*, 90, 10–14. <https://doi.org/10.1016/j.visres.2013.04.015>
- [Two-interval plan](../api-reference.md#9-two-interval-plan) · [Experiment engine design (planned)](../design.md)
