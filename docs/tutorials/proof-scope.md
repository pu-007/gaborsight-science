# What Formal Proofs Do and Do Not Establish

[Home](../../README.md) · [User Guide](../user-guide.md) · [简体中文](../zh-CN/tutorials/proof-scope.md) · [Examples Gallery](../examples.md) · [Methods & Validation](../methods-and-validation.md)

Formal verification answers a narrow, valuable question: does the
implementation satisfy its stated contract for every input allowed by the
precondition? It does not answer whether the experiment measures a real
visual threshold, whether floating-point rendering matches an independent
formula to a tolerance, or whether a clinical claim is true. For
GaborSight Science, `moon prove` checks integer indexing and state
transitions in three packages; everything else rests on tests, independent
references, simulation and external measurement.

This tutorial summarizes the verified region, the exact contracts, the
evidence boundary and how to reproduce the checks. The detailed contracts
and historical counterexamples are in the Chinese technical note
[`docs/proof.md`](../proof.md) and the [Methods & Validation summary](../methods-and-validation.md).

## What the proofs cover

At baseline `ddcf32b159a00c14213122f7a21757ea053fb902`, the recorded
default mathematical-integer model passed **22 goals** (frame 18,
staircase 2, two_interval 2) with no failures or timeouts. Separate
machine-integer runs passed frame 19 and two_interval 9 goals; the five
machine-integer timeouts recorded in `docs/proof.md` belong to the
historical frame baseline `1f2ce7c`, not the current baseline. These counts
are recorded evidence from Linux/WSL/CI; they were not re-run in the
Windows session that produced this documentation because `moon prove`
stops on Windows with the harness anomaly described below.

| Package | Goals (default model) | Contract checked | Not covered by that contract |
|---|---:|---|---|
| `frame` | 18 | `pixel_at` splits an in-range row-major index into row/column and reconstructs `row × width + column`; `pixel_in_buffer` bounds a valid row/column under positive dimensions, area ≤ `4,194,304` and buffer length = area | Allocation, outer render call chain, floating-point samples, sRGB encoding and final bytes (checked by tests/references) |
| `staircase` | 2 | `Streak` transition matches `response_post`; a six-hit trace from `Zero` always yields `Hold, Hold, Decrease, Hold, Hold, Decrease` and ends at `Zero` | Step size, bounds, reversal/estimate quality, stopping reliability, human accuracy |
| `two_interval` | 2 | `State::plan` keeps a valid domain state, advances once by the recurrence, and `target_flags` has exactly one true flag matching `target_interval` | Randomness quality, host reuse of pending plan, invalid-event filtering, timing, persistence |

![Schematic comparing verified integer contracts (frame indexing 18 goals, staircase 2 goals, two-interval plan 2 goals at baseline ddcf32b) with unverified floating-point rendering, statistical estimation, host scheduling and physical/clinical claims.](../images/proof-scope.svg)

*Plate: schematic built by [validation/proof_scope_figure.py](../../validation/proof_scope_figure.py) from the scope described in [docs/proof.md](../proof.md). It is not a proof report; counts and package names refer to the recorded default-model result at baseline `ddcf32b`. [Full-size SVG](../images/proof-scope.svg) · [Rebuild](../gallery.md#tutorial-figures)*

## Contracts in plain terms

The proof-carrying code itself is executable MoonBit with `proof_require`,
`proof_ensure` and `proof_assert` annotations; the model predicates live in
`.mbtp` files and are checked by Z3 through `moon prove`. The important
logical shape is a Hoare-style triple:

```text
{ precondition }  implementation  { postcondition }
```

For example, `pixel_at(index, width)` assumes `width > 0` and
`0 <= index < 4_194_304`, and guarantees non-negative row/column with
`column < width` and `row * width + column == index`. That is a statement
about mathematical integers under the stated bounds. It catches off-by-one
and overflow-prone formulas on every allowed integer input in the model,
which fixed examples cannot. It does not prove that the caller computes the
correct pixel centre, that the floating-point Gabor sum is accurate, or
that the composite range check always passes.

The six-hit staircase contract is similarly local: it relates the
transition table to a trace property. It does not prove that a
3-down/1-up session has low bias, that a short session converged, or that
the reversal-level estimate has confidence-interval coverage. Those are
statistical questions checked by deterministic simulation, not by Z3.

## Evidence layers: do not substitute one for another

| Layer | Question it answers | Evidence in this repository |
|---|---|---|
| Formal proof | Does the code satisfy the stated contract for all model inputs? | `moon prove` / `validation/prove.mbtx` for frame, staircase, two_interval |
| Unit/black-box tests | Do concrete legal and illegal examples behave as specified on four backends? | `moon test --target all --deny-warn` |
| Independent numerical reference | Do formulas match an independent implementation within stated tolerance/bytes? | Python validators for frame, geometry, photometry, Gabor, quantization, triplet, crowding, moving Gabor, staircase, observer/fit |
| Simulation | How does a procedure behave under a known synthetic model? | `examples/staircase_robustness`, `examples/likelihood_diagnostics` |
| Physical/clinical measurement | What does a display actually emit and what does a human observer do? | Requires photometer, photodiode, calibrated display and human study; not established by code |

A proof passing says nothing about the later rows. Conversely, a numerical
reference matching fixed cases does not replace a proof about all integer
inputs. Keep the layers separate in reports and reviews.

## Reproduce in Linux/WSL or CI

The proofs are intended to run on Linux/WSL and CI with MoonBit
`0.1.20261218` / `moonc v1.0.0-rc3` and Z3 `4.15.4`. Install Z3 once (for
example `uv tool install z3-solver==4.15.4.0`) and run from the repository
root:

```bash
moon check --deny-warn
moonx validation/prove.mbtx
moon prove frame --deny-warn
moon prove staircase --deny-warn
moon prove two_interval --deny-warn
```

`validation/prove.mbtx` creates a temporary proof target directory, requires
non-zero valid goals for each of the three packages, requires `success`
with no failures/invalid/timeout/oom/step_limit/unknown, and cleans up on
exit. The default model is expected to report frame 18, staircase 2 and
two_interval 2 goals. The machine-integer model uses
`MOON_PROVE_PRELUDE_OVERRIDE="$HOME/.moon/lib/prelude_proof_machine_int"`
and expects frame 19 and two_interval 9 goals in the recorded baseline; see
[`docs/proof.md`](../proof.md) for the exact commands and JSON report paths.

**Windows note.** On the Windows toolchain used for this repository,
`moon prove` stops before any goal with the harness error
`Unix.Unix_error(Unix.EINVAL, "mkdir", "\\\\?")` and reports
`result=harness_error`, 0 goals. That is a toolchain/harness limitation, not
a proof success or failure. Record Windows proof runs as unverified and run
them in WSL/Linux/CI.

## Common errors and misinterpretations

- **"The library is formally verified."** Only the stated integer contracts
  in those three packages are verified under their preconditions. Floating
  point, rendering call chains, statistics, host timing and clinical claims
  are not.
- **"The proof covers all inputs, so tests are unnecessary."** Proofs cover
  the contract model, not the surrounding host, allocation, or physical
  behavior; tests and independent references cover different layers.
- **Weakening a precondition to make a goal pass.** A contract that assumes
  away the failing input proves nothing useful. Keep the domain honest and
  report failures.
- **Turning a failing goal into an axiom.** `proof_axiomatized` would hide
  the gap; none is used in the default proofs. Report the timeout/failure
  and reduce the counterexample instead.
- **Mixing the default and machine-integer models.** They have different
  counts and semantics; report each separately, including historical
  timeouts only with their baseline commit.
- **Reading a Windows harness error as a verification result.** It is an
  environment failure; the proof has not run.
- **Claiming clinical efficacy from code correctness.** A correct integer
  index in a stimulus frame is not evidence of visual improvement,
  diagnosis or treatment.

## Limits and version notes

The proofs do not cover the outer render call chain, array allocation,
floating-point precision, Bayer/sRGB arithmetic, statistical estimator
bias/coverage, host validity/commit behavior, browser compositor scaling,
physical luminance or onset timing. They also do not cover new tutorial
examples; those are checked by independent Python references and tests.
The proof baseline is `ddcf32b`; `docs/proof.md` records the contract files,
proof targets and historical counterexamples. The package APIs referenced
here exist in the published `0.5.0` package; the proof scripts and `.mbtp`
files are repository source/CI tools, not installed public runtime APIs.

## Rebuild and references

```bash
moonx validation/prove.mbtx
python3 validation/proof_scope_figure.py docs/images/proof-scope.svg
```

- Hoare, C. A. R. (1969). An axiomatic basis for computer programming.
  *Communications of the ACM*, 12(10), 576–580.
  <https://doi.org/10.1145/363235.363259>
- Woodcock, J., Larsen, P. G., Bicarregui, J. & Okamoto, S. (2009). Formal
  methods: practice and experience. *ACM Computing Surveys*, 41(4), 1–36.
  <https://doi.org/10.1145/1592434.1592436>
- MoonBit language documentation, verification:
  <https://docs.moonbitlang.com/en/latest/language/verification.html>
- [docs/proof.md (contracts, commands and counterexamples)](../proof.md) · [Methods & Validation](../methods-and-validation.md) · [Validation matrix](../validation.md)
