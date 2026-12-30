# Data Replay and Numerical Consistency

[Home](../../README.md) · [User Guide](../user-guide.md) · [简体中文](../zh-CN/tutorials/replay-and-consistency.md) · [Examples Gallery](../examples.md) · [Proof scope](proof-scope.md)

An interrupted trial is not always detectable from its visible outcome.
Two different pseudo-random draws can both put the target in interval 1;
repeating the interval number is not evidence that the same plan was
reused. Reliable replay needs the explicit random state before and after a
draw, the pending plan, and a commit rule that advances state once and only
once. Numerical consistency has the same discipline: a result is credible
only when an independent reference can reproduce the same values with a
stated tolerance or exact byte comparison.

This tutorial walks through the deterministic two-interval commit pattern,
the actual replay output, and the numerical reference policy used across
the native, JavaScript, Wasm and Wasm GC backends.

## Two-interval state and commit contract

`pu-007/gaborsight-science/two_interval` implements the non-cryptographic
C++ `std::minstd_rand` recurrence in `Int64`:

```text
state_after = (48271 × state_before) mod 2147483647
```

`State::new(value)` accepts `1..=2147483646` and raises `InvalidState`
otherwise. `State::plan()` returns an immutable `Plan` with
`state_before`, `state_after` and `target_interval`; a `state_after` up to
and including `1073741823` assigns `First`, a larger result assigns
`Second`. `Plan::target_flags()` returns the two flags in presentation order
without advancing state. `algorithm_version` is `minstd-rand-2ifc-v1` and
must be stored with session records.

The host lifecycle is deliberately explicit:

1. Generate a pending plan from the current cursor and keep it while the
   trial is presented. Retrying after an interruption uses that saved
   plan—do not draw a new state.
2. Present the two intervals in the order given by the plan.
3. On a **valid** response to the active attempt, compute the staircase
   outcome with `Streak::respond` (or `Session::respond`), commit
   `plan.state_after` as the new cursor, clear the pending plan, and record
   the trial, attempt, validity and state chain. On an invalid response,
   timeout, focus loss or duplicate delivery, do not commit or clear the
   plan in a way that allows a second commit.
4. On a new trial, draw once from the committed cursor. The next state
   differs even if the next target interval happens to be the same.

`two_interval/commit.mbt.md` is an executable in-memory example; run:

```bash
moon test two_interval/commit.mbt.md --target all --deny-warn
moon run examples/two_interval --target js
```

Actual output of `moon run examples/two_interval --target js`:

```text
minstd-rand-2ifc-v1
Trial	Attempt	Action	State before	State after	Target interval
1	1	Draw	1	48271	1
1	2	Reuse saved plan	1	48271	1
2	1	Draw	48271	182605794	1
```

Trial 1 and trial 2 both target interval 1, yet the state differs
(`48271` vs `182605794`). The retry row repeats `1 → 48271` because it
reuses the saved plan; it must not draw. This is why storing only
`target_interval` is insufficient for replay.

![Two-interval replay output: the three rows produced by the seed-1 example, showing before/after states for the draw, retry and next trial.](../images/two-interval-replay.svg)

*Plate: actual text output of [examples/two_interval/main.mbt](../../examples/two_interval/main.mbt), rendered by `moonx validation/two_interval_figure.mbtx > docs/images/two-interval-replay.svg`. The host's committed cursor is checked separately by the [in-memory commit example](../../two_interval/commit.mbt.md). [Full-size SVG](../images/two-interval-replay.svg) · [Rebuild](../gallery.md#two-interval-replay-output--两时段重放输出)*

## Deterministic observer and session replay

The same recurrence is used by `observer.Observer` for simulated
responses. For a fixed `Curve`, seed and list of levels, the full chain
`state_before → state_after`, `probability`, `uniform` and `correct` is
reproducible. `observer.simulate_session` returns a `Simulation` with every
`SimulatedTrial` chain plus the stopped session's `Estimate`,
`stop_reason` and final level. `staircase` sessions never read a clock or
host random source; `algorithm_version` (`staircase-session-v1`), the
configuration and the ordered valid-response history are enough to
recompute the state.

A host still has responsibilities the pure functions cannot observe:
which events are valid, deduplication by trial/attempt, atomic persistence
of response + cursor + staircase state, recovery checks of version,
configuration and display conditions, and export. Those are described in
[the host trial/session design](../design.md) and are not yet a public
Science session API. Do not claim that a screenshot or a repeated interval
label proves replay; compare the recorded contiguous state chain and
version.

## Numerical consistency across backends

The library is compiled to `native`, `js`, `wasm` and `wasm-gc` from the
same MoonBit packages. Tests run on all four targets, and independent
Python references recompute the formulas without importing MoonBit code.
Two distinct criteria are used:

| Result type | Reference criterion | Examples |
|---|---|---|
| Structural/integer/bytes | Exact match | frame eight-bit bytes `42,461`; Tumbling E cells; quantized gray8 arrays; target flags; staircase counts |
| Floating-point samples | Stated absolute tolerance, often `1e-12`–`1e-13` for linear light/sRGB/Gabor | frame samples `<=1e-12`; Gabor `<=1e-13`; triplet `<=1e-12` with measured maxima `9.99e-16`/`8.88e-16` |
| Independent geometry | High-precision decimal/rational reference plus exact error class | angle/inverse/Nyquist boundary fixtures in [geometry](../geometry.md) |

The frame example demonstrates the difference between exact bytes and
floating values:

```bash
set -o pipefail
moon run examples/generate_stimulus --target native | python3 validation/frame.py
moon run examples/generate_stimulus --target native | python3 validation/frame.py --images /tmp/frame-evidence
```

Expected validator final line:

```text
Exact gray8 matches: 42461
```

Linear light and sRGB samples are checked within `1e-12`, while the
quantized `gray8` bytes are checked exactly; `near_half` (`255s = 1/2 −
2⁻⁵⁷`) catches rounding before quantization. In the new tutorial examples,
the independent references also report measured errors—for example
`weibull_curves` `1.11e-16`, `interleaved_conditions` `6.94e-18`,
`sampling_limits` `7.11e-15`, `multi_frequency` `0`; all are recomputed
from formulas or replay in Python, not from MoonBit output.

A tolerance is a contract for the tested synthetic cases, not a proof over
every input. The formal proofs cover integer contracts separately; see
[What formal proofs do and do not establish](proof-scope.md). Do not compare
raw screenshots across backends; compare raw buffers, states and independent
references. Physical luminance, display timing and compositor scaling are
outside these checks.

## Reproducible record checklist

For each trial/session keep:

- `algorithm_version` strings (`minstd-rand-2ifc-v1`, `staircase-session-v1`,
  `observer-weibull-minstd-v1`, `weibull-fit-grid-v1`, and renderer/protocol
  identifiers where applicable) and package version (published `0.6.0`; earlier
  `0.5.0` records remain valid);
- condition/protocol ID, units, calibration (`reference_mm`, `reference_px`,
  `distance_mm` or viewer `Display` inputs), quantization mode and background;
- seed and full `state_before`/`state_after` for every random draw, pending
  plan identity, attempt ID and validity;
- response, staircase transition (`level_before`, `level_after`, `moved`,
  `reversal`, stop reason), missing estimate reason, and null/`None` values;
- for exported tables: JSON as the lossless source of truth, CSV as a
  derived analysis view with units and escaping; recompute summaries from
  records rather than editing totals.

## Common errors

- **Redrawing after an interruption instead of reusing the saved plan.**
  The interval may look identical while the state advanced; replay fails.
- **Committing on timeout, focus loss or duplicate delivery.** Invalid
  events must not advance cursor, staircase or estimate.
- **Using wall-clock time, host RNG or unrecorded seeds.** The library is
  clock-free; a host that mixes external randomness must record it or the
  record is not replayable.
- **Storing only `target_interval` and not the state chain.** A same-side
  result can come from a different draw.
- **Assuming bitwise equality of floating-point results across math
  libraries/backends.** Byte outputs are exact when integer/quantization
  rules match; floating comparisons use documented tolerances. Independent
  example runs show tiny libm-dependent differences (for example bootstrap
  fit `evaluations` may differ while parameters stay within tolerance).
- **Using a passing short tutorial as proof of reliability or validity.**
  Replay and consistency verify arithmetic/state; statistical and clinical
  claims need separate evidence.

## Limits and version notes

Science exposes deterministic pure transitions and independent numerical
checks; it does not provide a complete session store, database, export
validator or browser timing recorder. Native, JS, Wasm and Wasm GC tests
share fixed synthetic cases; they do not prove arbitrary floating-point
inputs or physical display delivery. The examples in this repository run
from the `0.6.0` source checkout; `two_interval`, `staircase`, `observer`
and `fit` APIs used here are present in the published `0.6.0` package (and
were already present in `0.5.0`).
No new API is introduced by this tutorial.

## Rebuild and references

```bash
moon run examples/two_interval --target js
moon test two_interval/commit.mbt.md --target all --deny-warn
moonx validation/two_interval_figure.mbtx > docs/images/two-interval-replay.svg
moon run examples/generate_stimulus --target native | python3 validation/frame.py
```

- C++ draft standard, `std::minstd_rand` engine parameters:
  <https://eel.is/c++draft/rand.predef>
- IEEE 754-2019, *IEEE Standard for Floating-Point Arithmetic*.
- Sandve, G. K., Nekrutenko, A., Taylor, J. & Hovig, E. (2013). Ten simple
  rules for reproducible computational research. *PLOS Computational
  Biology*, 9(10), e1003285.
  <https://doi.org/10.1371/journal.pcbi.1003285>
- [User Guide: two-interval plan](../user-guide.md#generate-and-replay-a-two-interval-plan-2ifc) · [Methods & Validation](../methods-and-validation.md) · [Validation matrix](../validation.md)
