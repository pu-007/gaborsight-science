# GaborSight Science Documentation

[Home](../README.md) · [简体中文](zh-CN/README.md) · [Maintenance](maintenance.md)

Documentation is organized by reader task. Code, public `.mbti` interfaces, and passing tests in the current commit are authoritative.

## Five Core Paths

| Entry | Goal | Chinese |
|---|---|---|
| [Quickstart](quickstart.md) | Set up the toolchain, run checks, and verify your first 5×5 and 240×176 frames | [快速上手](zh-CN/quickstart.md) |
| [User Guide](user-guide.md) | Follow one continuous experiment from display calibration to frames and 3-down/1-up steps | [用户指南](zh-CN/user-guide.md) |
| [API Reference](api-reference.md) | Inspect every public package, signature, input domain, unit, error, and runnable test | [API 参考](zh-CN/api-reference.md) |
| [Examples Gallery](examples.md) | Browse single-source runnable examples, scientific plates, and rebuild commands | [示例与图版](zh-CN/examples.md) |
| [Methods & Validation](methods-and-validation.md) | Verify equations, literature, tolerances, counterexamples, and formal proof bounds | [方法与验证](zh-CN/methods-and-validation.md) |

## Focused Tutorials & Topic Pages

- **Gabor orientation & spectrum**: [Why a 0° Gabor Has Vertical Stripes](tutorials/gabor-orientation.md) ([简体中文](zh-CN/tutorials/gabor-orientation.md))
- **Tumbling E optotype mask**: [Reading the Tumbling E Mask](tutorials/tumbling-e-mask.md) ([简体中文](zh-CN/tutorials/tumbling-e-mask.md))
- **Three-Gabor lateral masking limits**: [What the protocols measure](lateral-masking.md) ([简体中文](zh-CN/lateral-masking.md))
- **Contrast sensitivity & CSF**: [From a detection threshold](tutorials/contrast-sensitivity.md) ([简体中文](zh-CN/tutorials/contrast-sensitivity.md))
- **Independent consumers**: [Standalone MoonBit tools and ecosystem survey](independent-consumers.md) ([简体中文](zh-CN/independent-consumers.md))
- **Psychometric functions**: [Weibull model and parameters](tutorials/weibull-psychometric.md) ([简体中文](zh-CN/tutorials/weibull-psychometric.md))
- **Likelihood & fit uncertainty**: [Fit quality, profile likelihood, bootstrap](tutorials/fit-likelihood.md) ([简体中文](zh-CN/tutorials/fit-likelihood.md))
- **Simulated observers & bias**: [Deterministic ensembles and measurement bias](tutorials/simulated-observers.md) ([简体中文](zh-CN/tutorials/simulated-observers.md))
- **Reversals, stopping & reliability**: [Staircase rules and short-session limits](tutorials/staircase-reliability.md) ([简体中文](zh-CN/tutorials/staircase-reliability.md))
- **Interleaved conditions**: [Multi-condition host composition](tutorials/interleaved-conditions.md) ([简体中文](zh-CN/tutorials/interleaved-conditions.md))
- **Method of constant stimuli**: [Fixed levels, likelihood fit and limits](tutorials/constant-stimuli.md) ([简体中文](zh-CN/tutorials/constant-stimuli.md))
- **Multi-spatial-frequency experiments**: [Per-frequency sampling and CSF table](tutorials/multi-spatial-frequency.md) ([简体中文](zh-CN/tutorials/multi-spatial-frequency.md))
- **Sampling & aliasing**: [Local Nyquist limits and display conditions](tutorials/sampling-and-aliasing.md) ([简体中文](zh-CN/tutorials/sampling-and-aliasing.md))
- **Multi-target, lateral masking & crowding**: [Layouts, overlap, phase and letters](tutorials/crowding-and-multitarget.md) ([简体中文](zh-CN/tutorials/crowding-and-multitarget.md))
- **Replay & numerical consistency**: [State chains, tolerances and backends](tutorials/replay-and-consistency.md) ([简体中文](zh-CN/tutorials/replay-and-consistency.md))
- **Formal proof scope**: [What proofs do and do not establish](tutorials/proof-scope.md) ([简体中文](zh-CN/tutorials/proof-scope.md))

The following technical notes are in Chinese. The [figure guide](gallery.md) includes both languages.

- **Python/MoonBit implementation ledger**: [Implementation ledger and reproducible checks](moonbit-first.md)
- **Composable package boundaries**: [docs/composition.md](composition.md)
- **Figure plates & reproduction**: [docs/gallery.md](gallery.md)
- **Display geometry & floating-point bounds**: [docs/geometry.md](geometry.md)
- **Psychophysical methods & conventions**: [docs/methods.md](methods.md)
- **Validation matrix & literature**: [docs/validation.md](validation.md)
- **Formal verification (Z3 proofs)**: [docs/proof.md](proof.md)
- **Performance and benchmarks**: [docs/benchmarks.md](benchmarks.md)
- **Topic coverage map**: [docs/topics.md](topics.md) ([简体中文](zh-CN/topics.md))
- **Experiment engine design (planned)**: [docs/design.md](design.md)
- **Provenance & migration differences**: [docs/provenance.md](provenance.md)
