# Contrast Sensitivity from a Detection Threshold

[Home](../../README.md) · [User Guide](../user-guide.md) · [简体中文](../zh-CN/tutorials/contrast-sensitivity.md) · [Photometry guide](../../photometry/README.mbt.md) · [Example](../../examples/contrast_sensitivity/main.mbt)

Contrast sensitivity is the reciprocal of a contrast detection threshold:

```text
S = 1 / C,      0 < C <= 1
```

`C` is a dimensionless **Michelson contrast detection threshold** (the
smallest contrast at which an observer detects the target). `S` is
dimensionless reciprocal contrast: a threshold of `0.5` gives `S = 2`, and a
threshold of `0.1` gives `S = 10`. A lower threshold means higher sensitivity.
This conversion does not measure the display's physical luminance, an
observer's visual acuity, or a clinical outcome.

## Version note

`@photometry.contrast_sensitivity(threshold~ C)` is available from the
`0.6.0` candidate on `main`. The latest Mooncakes release `0.5.0` does not
export it; calling it after installing `0.5.0` fails with `E4021`. Run the
example from this source checkout, or from a later release that includes the
function. See the [API reference](../api-reference.md) and
[Quickstart](../quickstart.md).

## Input domain and errors

| Input `C` | Result |
|---|---|
| finite, `0 < C <= 1` and finite `1/C` | `1/C` |
| `0`, negative, `> 1`, `NaN`, `+inf`, `-inf` | raises `InvalidContrast` |
| positive finite but so small that `1/C` overflows to infinity | raises `OutOfRange` |

Examples from the checked-in example (binary64):

| Input `C` | Result |
|---:|---:|
| `1.0` | `1.0` |
| `0.5` | `2.0` |
| `0.125` | `8.0` |
| `0.1` | `10.0` (binary64 approximation) |
| `0.9999999999999999` | `1.0000000000000002` |
| `2.2250738585072014e-308` (min normal) | `4.49423283715579e+307` |
| `1e-308` | `1e+308` |
| `1e-309` | `OutOfRange` |
| `5e-324` (min subnormal) | `OutOfRange` |
| `0`, `-0.1`, `1.0000000000000002`, `NaN`, `±Infinity` | `InvalidContrast` |

Use the checked-in example to verify all of these:

```bash
moon run examples/contrast_sensitivity --target js | python3 validation/contrast_sensitivity.py
moon test photometry --target all --deny-warn
```

The independent Python reference recomputes `1/C` and each boundary from the
Python standard library, without importing MoonBit code.

## What may be converted

Only a valid **detection contrast threshold** in `(0, 1]` on the same
contrast definition (here Michelson contrast in linear light) can be inverted
this way:

- A single-target or matched-control contrast detection threshold in `(0,1]`
  can be reported as `1/C` alongside its calibration, spatial frequency,
  stimulus duration, background and protocol.
- A discrimination relative increment `Δ` is **not** a detection threshold.
  For the pair definition `high = R(1+Δ)`, `low = R/(1+Δ)`, the Michelson
  contrast between the two levels is
  `((1+Δ)^2 - 1) / ((1+Δ)^2 + 1) = (2Δ + Δ^2) / (2 + 2Δ + Δ^2)`, not `Δ`.
  Convert it with the reference first, and do not blindly take `1/Δ`.
- A spacing threshold in wavelengths, a motion offset in degrees, or a
  crowding opening threshold has a different unit and meaning; taking its
  reciprocal does not produce contrast sensitivity. This includes Lab's
  exploratory triplet spacing condition.
- A threshold outside `(0,1]`, an unestimated session (`threshold = null`),
  or a value from a different contrast definition must be rejected or left
  unconverted; do not clamp it into range.

## From one threshold to a contrast sensitivity function (CSF)

A single `S = 1/C` is one point. Repeating detection measurements at
several spatial frequencies `f` gives a **contrast sensitivity function**

```text
CSF: f -> S(f) = 1 / C(f),      0 < C(f) <= 1
```

where each `C(f)` is a separately estimated contrast detection threshold
in the same Michelson linear-light definition. Plot `S(f)` on a
logarithmic frequency axis and report the threshold pair `(f, C(f))`
together with the calibrated display, envelope `σ`, duration, background
and protocol. The [multi-spatial-frequency tutorial](multi-spatial-frequency.md)
shows the per-frequency sampling checks and a runnable synthetic table.

![Synthetic contrast sensitivity function from 1 to 24 cpd on log-log axes. Five renderable frequencies follow a band-pass shape; the 24 cpd hollow point is not renderable on the example display because it exceeds the centered axial Nyquist limit.](../images/csf-synthetic.svg)

*Plate: actual output of [examples/multi_frequency/main.mbt](../../examples/multi_frequency/main.mbt) (`synthetic_teaching_data=true`; **not** human measurements). The vertical dashed line is the centered axial Nyquist limit `21.82 cpd`; the hollow point fails `Display::check_sampling` and is marked rather than presented as a valid measurement. [Full-size SVG](../images/csf-synthetic.svg) · [Rebuild](../gallery.md#tutorial-figures)*

Run the synthetic table and check:

```bash
set -o pipefail
moon run examples/multi_frequency --target js | python3 validation/multi_frequency.py
```

The validator recomputes the display limit, sampling classification and
each `1/C(f)` independently (`max abs err=0`). The printed 24 cpd row has
`sampling_ok=false` and `1.818 px/cycle`, so it must not be counted as a
renderable CSF point on that display. Science does not provide a
multi-frequency scheduler, CSF curve-fitting model or clinical norm; the
host collects per-frequency observations and each frequency is analyzed
separately. Do not convert a relative increment `Δ` to a CSF point, and do
not pool frequencies into one threshold.

## Lab display guidance

Lab may display `S = 1/C` only for an estimated single-target or
matched-control **contrast detection** threshold that is finite and in
`(0,1]`, alongside the protocol ID, unit and calibration. It must not convert
relative increments from the clear-image task, wavelengths from the triplet
spacing task, degrees from the moving-Gabor task, or opening thresholds.
The UI label should say "contrast sensitivity (`1/C`)" and keep the original
threshold visible. Lab currently records thresholds; the display conversion
is an optional presentation layer and does not change exported records.

## Limits

- Sensitivity is defined here against the stated Michelson contrast formula and
  linear-light background; display gamma, ambient light, viewing distance,
  optical blur, adaptation, practice and observer criterion are separate
  factors.
- A threshold with few reversals or a short staircase remains a finite
  estimate but is not automatically reliable; report `log10_sd` and missing
  reasons from the staircase session, and see [Adaptive staircase](../../staircase/README.md).
- The reciprocal is undefined at `0` and not a probability or a clinical
  score. No diagnosis or treatment claim follows from this number.

## References

- Campbell, F. W. & Robson, J. G. (1968). Application of Fourier analysis
  to the visibility of gratings. *Journal of Physiology*, 197(3), 551–566.
  <https://pubmed.ncbi.nlm.nih.gov/5666169/>
- Pelli, D. G. & Bex, P. (2013). Measuring contrast sensitivity. *Vision
  Research*, 90, 10–14. <https://doi.org/10.1016/j.visres.2013.04.015>
- Kingdom, F. A. A. & Prins, N. (2016). *Psychophysics: A Practical
  Introduction* (2nd ed.). Academic Press.
- IEC 61966-2-1:1999, *Multimedia systems and equipment — Colour measurement and management — Part 2-1: Colour management — Default RGB colour space — sRGB*.
- [Photometry guide](../../photometry/README.mbt.md) · [API Reference](../api-reference.md#3-photometry--pu-007gaborsight-sciencephotometry)
