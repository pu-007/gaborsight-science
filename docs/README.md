# GaborSight Science Documentation

[Home](../README.md) · [简体中文](zh-CN/README.md) · [Maintenance](maintenance.md)

For a first check with Science 0.6.1, [convert a detection threshold of 0.5 to sensitivity 2](../README.md#install-and-first-result). To trace a threshold back to the trials, follow the [single-Gabor experiment](../README.md#see-it-running) through Lab’s JSON and CSV downloads.

## Five Core Paths

| Start here | What to check |
|---|---|
| [Quickstart](quickstart.md) | Generate the 5×5 frames and compare the 240×176 oblique frame with a reference. |
| [User Guide](user-guide.md) | Set the viewing distance, plan two intervals and follow a 3-down/1-up staircase. |
| [API Reference](api-reference.md) | Check package signatures, units, input ranges, errors and tests. |
| [Examples Gallery](examples.md) | Run an example, compare its output and rebuild the figure. |
| [Methods & Validation](methods-and-validation.md) | Check equations, tolerances, counterexamples and proof assumptions. |

## Focused Tutorials & Topic Pages

### Stimuli

- Explain the [vertical stripes at 0°](tutorials/gabor-orientation.md) and check [sampling and aliasing](tutorials/sampling-and-aliasing.md).
- Read the [Tumbling E mask](tutorials/tumbling-e-mask.md) and compare [crowding and multi-target layouts](tutorials/crowding-and-multitarget.md).
- Distinguish [three-Gabor detection](triplet.md), [lateral masking](lateral-masking.md) and [contrast discrimination](contrast-pair.md).

### Trials and estimates

- Compare [staircase stopping rules](tutorials/staircase-reliability.md) with the [method of constant stimuli](tutorials/constant-stimuli.md).
- [Interleave conditions](tutorials/interleaved-conditions.md) and track [multiple spatial frequencies](tutorials/multi-spatial-frequency.md) when calculating [contrast sensitivity](tutorials/contrast-sensitivity.md).
- Use a [Weibull model](tutorials/weibull-psychometric.md) to study [simulated observer bias](tutorials/simulated-observers.md) and [fit uncertainty](tutorials/fit-likelihood.md).

### Reproduction and scope

- Check [replay across backends](tutorials/replay-and-consistency.md), [proof scope](tutorials/proof-scope.md) and [benchmark conditions](benchmarks.md).
- [Rebuild the plates](gallery.md) or run the [two standalone tools by the Science author](independent-consumers.md). The [20-topic index](topics.md) lists which steps belong to the host application.
- Trace the [MoonBit and Python implementation history](moonbit-first.md). The following technical notes are in Chinese.

| Question | Technical notes |
|---|---|
| How do packages fit together? | [Composition](composition.md) · [Host session design](design.md) · [Migration history](provenance.md) |
| How do the calculations work? | [Display geometry](geometry.md) · [Methods and units](methods.md) |
| Which cases were checked? | [Validation matrix and references](validation.md) · [Proof contracts](proof.md) |
