# Multi-Spatial-Frequency Experiments

[Home](../../README.md) · [User Guide](../user-guide.md) · [简体中文](../zh-CN/tutorials/multi-spatial-frequency.md) · [Examples Gallery](../examples.md) · [Contrast sensitivity](contrast-sensitivity.md) · [Sampling and aliasing](sampling-and-aliasing.md)

Contrast sensitivity is not one number. A grating that is easy to see at
4 cycles per degree (cpd) may be invisible at 16 cpd on the same display,
and the pattern of sensitivity across spatial frequency is the contrast
sensitivity function (CSF). Measuring several frequencies means repeating
the threshold procedure with frequency-specific stimuli and sampling checks,
then reporting each frequency's threshold separately before any conversion.

Science has no multi-frequency experiment container API. The host owns the
frequency list, trial order and storage; `geometry`, `photometry`, `gabor`,
`frame`, `staircase`, `observer` and `fit` supply the deterministic pieces.
The published 0.6.0 release provides `photometry.contrast_sensitivity` for
the valid reciprocal conversion. This tutorial shows how to check whether each
frequency is renderable on a display and how to turn per-frequency
detection thresholds into a CSF table without mixing units.

## Sampling and frequency definitions

Let `f` be spatial frequency in cpd and `λ = 1 / f` its wavelength in
degrees. The Gabor envelope width is a separate parameter: `σu` and `σv`
are Gaussian standard deviations in degrees, independent of `f`. Choosing a
fixed `σ` while scanning frequency changes how many cycles fit inside the
envelope (`f · σu`); record `σ` and support radius with every frequency.

For a display with measured pixel density `ρ = N / M` (buffer pixels per
mm) and viewing distance `D` mm, the scale is `S = ρD` px. The local axial
angular sampling density is

```text
L(x) = (π / 180) · S · (1 + (x / S)²)   px per degree
T(x) = L(x) / 2 = π (S² + x²) / (360 S)  cpd
```

where `x` is the signed buffer-pixel offset from screen centre on one axis.
`T(x)` is the strict axial Nyquist rejection limit; `Display::check_sampling`
passes when `f < T` and fits `x` over the interval `[min_px, max_px]`
choosing the point nearest zero (the smallest `L`). On the example display
(`85.60 mm = 428 px`, `500 mm` distance, `S=2500 px`) the centered window
limit is `21.8166 cpd`; at `x=1000 px` it is `25.3073 cpd`. Thus 24 cpd is
rejected in a centered window but passes in an off-axis window, even though
the stimulus parameters are otherwise identical. The check covers the
axial carrier only; it is not a general 2-D spectrum or display MTF test.

The CSF conversion uses only a valid detection threshold `C(f)` in
`(0, 1]` on the same contrast definition (Michelson contrast in linear
light):

```text
S(f) = 1 / C(f)
```

A relative increment `Δ`, spacing in wavelengths, or an opening threshold
is not a detection contrast and cannot be inverted this way.

## Run the multi-frequency example

From the repository root of this source checkout:

```bash
set -o pipefail
moon run examples/multi_frequency --target js | python3 validation/multi_frequency.py
moon test geometry photometry --target all --deny-warn
```

The independent validator prints:

```text
6 synthetic frequency rows; contrast sensitivity = 1/threshold; max abs err=0
```

Complete actual output of the example:

```text
multi-frequency-v1 synthetic_teaching_data=true
display reference_mm=85.60 reference_px=428 distance_mm=500 window_min_px=-256 window_max_px=256 nyquist_cpd=21.81661564992912
frequency value=1 sampling_ok=true pixels_per_cycle=43.63323129985824 threshold=0.018 sensitivity=55.55555555555556
frequency value=2 sampling_ok=true pixels_per_cycle=21.81661564992912 threshold=0.008 sensitivity=125
frequency value=4 sampling_ok=true pixels_per_cycle=10.90830782496456 threshold=0.005 sensitivity=200
frequency value=8 sampling_ok=true pixels_per_cycle=5.45415391248228 threshold=0.009 sensitivity=111.11111111111111
frequency value=16 sampling_ok=true pixels_per_cycle=2.72707695624114 threshold=0.022 sensitivity=45.45454545454546
frequency value=24 sampling_ok=false pixels_per_cycle=1.81805130416076 threshold=0.06 sensitivity=16.666666666666668
```

The thresholds (`0.018`, `0.008`, ...) are **synthetic teaching values**
chosen to show a band-pass CSF shape; they are not human measurements and
must not be cited as data. The table demonstrates two practical checks:

1. Frequencies 1–16 cpd pass the strict centered-window sampling check with
   `2.727` to `43.63` px/cycle; 24 cpd fails with `1.818` px/cycle and is
   marked `sampling_ok=false`. Even though the reciprocal of its synthetic
   threshold is printed, a real experiment on this display could not
   collect that 24 cpd threshold in the centered window. Fix the display or
   window geometry first; do not silently convert an unrenderable
   condition.
2. Sensitivity changes non-monotonically with frequency (peak at 4 cpd in
   this synthetic table). Report the pair `(f, C(f))` alongside `S(f)`,
   calibrated display, envelope `σ`, phase, duration and protocol. A single
   session does not produce a multi-frequency curve unless each frequency's
   observations and threshold are generated and validated separately.

The essential calls are also visible in
[examples/multi_frequency/main.mbt](../../examples/multi_frequency/main.mbt):

```moonbit
let (accepted, pixels_per_cycle) = sampling_ok(
  display, -256.0, 256.0, frequency,
)
let sensitivity = @photometry.contrast_sensitivity(threshold~)
```

![Synthetic contrast sensitivity function on log-log axes for 1-24 cpd. Five renderable frequencies follow a band-pass shape; 24 cpd is a hollow point marked not renderable because it exceeds the example display's centered axial Nyquist limit.](../images/csf-synthetic.svg)

*Plate: computed from the actual output of [examples/multi_frequency/main.mbt](../../examples/multi_frequency/main.mbt). Data are explicitly synthetic teaching values; the vertical dashed line is the centered axial Nyquist limit `21.82 cpd`. [Full-size SVG](../images/csf-synthetic.svg) · [Rebuild](../gallery.md#tutorial-figures) · [CSF background](contrast-sensitivity.md#from-one-threshold-to-a-contrast-sensitivity-function-csf)*

## What a multi-frequency protocol must record

| Item | Why it matters |
|---|---|
| Frequency list and order | Condition identity; frequency order and interleaving can affect adaptation/criterion |
| Threshold unit and definition | Contrast detection threshold `C` in `(0,1]` is not a relative increment or spacing |
| Envelope `σu`, `σv`, support radius and window | Fixed `σ` changes cycles per envelope as `f` changes; check support and Nyquist per frequency |
| Calibration, viewing distance and buffer ratio | `T(x)` and angular size depend on them; a change invalidates comparisons |
| Background, duration, phase and task | Michelson contrast and threshold interpretation require the same reference |
| Per-frequency estimates and missing reasons | Never replace missing thresholds with zero or average across frequencies |

The example uses synthetic thresholds and checks sampling; the host must
actually generate frames for each frequency and present them with the same
timing and validity rules. Randomizing/interleaving frequencies is a host
design choice; see [Interleaved conditions](interleaved-conditions.md).

## Common errors

- **Using one `σ` without checking envelope cycles.** At 1 cpd a `σ=0.2°`
  envelope spans only a fraction of a cycle; at 16 cpd the same `σ` spans
  several cycles. Record `f` and `σ` together.
- **Assuming `T` is the same across the screen.** The centered window limit
  is lower than off-axis; check the actual window interval and both axes.
- **Using `f = T` (equality).** The check is strict `f < T`; equality raises
  `Undersampled`. See the boundary probes in the sampling example.
- **Converting the wrong quantity.** `1/Δ` is not contrast sensitivity for
  a discrimination pair; `1/spacing` is not sensitivity; `C > 1` or
  non-finite values raise errors. See [Contrast sensitivity](contrast-sensitivity.md).
- **Using the 0.6.0 API in a 0.5.0 consumer.** `contrast_sensitivity`
  is not exported by Mooncakes `0.5.0`; calling it gives `E4021`. Upgrade to
  `0.6.0` (or later) to use the public call; the geometry sampling APIs used
  here are present in `0.5.0` as well.
- **Fitting a single Weibull curve to pooled frequencies.** Different
  frequencies are different conditions; pool only with an explicit model
  that includes frequency as a factor.

## Limits and version notes

This tutorial does not add a multi-frequency API, CSF fitting model or
clinical norm. The example's thresholds are synthetic and the display
checks cover only the axial carrier; visible CSF also depends on optical
blur, adaptation, luminance, temporal presentation and observer state.
`contrast_sensitivity` is available in the published `0.6.0` release;
earlier `0.5.0` does not export it. Run the example from this source
checkout. See the [Quickstart](../quickstart.md) for installation.

## Rebuild and references

```bash
moon run examples/multi_frequency --target js | python3 validation/multi_frequency.py
moon run examples/multi_frequency --target js > /tmp/multi.out
python3 validation/csf_figure.py /tmp/multi.out docs/images/csf-synthetic.svg
```

- Campbell, F. W. & Robson, J. G. (1968). Application of Fourier analysis
  to the visibility of gratings. *Journal of Physiology*, 197(3), 551–566.
  <https://pubmed.ncbi.nlm.nih.gov/5666169/>
- Pelli, D. G. & Bex, P. (2013). Measuring contrast sensitivity. *Vision
  Research*, 90, 10–14. <https://doi.org/10.1016/j.visres.2013.04.015>
- Graham, N. V. S. (1989). *Visual Pattern Analyzers*. Oxford University
  Press.
- Kingdom, F. A. A. & Prins, N. (2016). *Psychophysics: A Practical
  Introduction* (2nd ed.). Academic Press.
- [Sampling and aliasing](sampling-and-aliasing.md) · [Contrast sensitivity](contrast-sensitivity.md) · [geometry technical note](../geometry.md)
