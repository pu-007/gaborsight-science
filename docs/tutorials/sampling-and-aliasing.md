# Sampling, Aliasing and Display Conditions

[Home](../../README.md) · [User Guide](../user-guide.md) · [简体中文](../zh-CN/tutorials/sampling-and-aliasing.md) · [Examples Gallery](../examples.md) · [Multi-spatial-frequency](multi-spatial-frequency.md)

A grating can look coarse on one screen and fine on another even when both
show exactly the same pixel bytes. What matters is how many pixels cover
one visual degree at the actual viewing distance, and that changes across
the screen because the angle subtended by a pixel is not constant. When a
carrier reaches the local Nyquist limit, a sampled grating can turn into a
different apparent frequency (aliasing); Science's frame pipeline therefore
rejects undersampled axial carriers rather than drawing a misleading
pattern.

This tutorial uses the `geometry` package and the runnable
`examples/sampling_limits` output to explain the strict limit, the boundary
probes and the display conditions that remain outside the model.

## Local Nyquist limit and strict check

A flat screen with square drawing-buffer pixels at viewing distance `D` mm
has scale `S = ρD` px, where `ρ = N / M` is calibrated buffer pixels per
mm. On one axis, let `x` be the signed pixel offset from screen centre.
The local angular density and axial Nyquist rejection limit are

```text
L(x) = (π / 180) · S · (1 + (x / S)²)        px per degree
T(x) = L(x) / 2 = π (S² + x²) / (360 S)      cpd
```

`Display::check_sampling(min_px~, max_px~, frequency_cpd~)` chooses the
point in the closed interval nearest zero (where `L` is smallest) and
requires `0 < f < T`. On success it returns `pixels_per_cycle = 2T / f`;
on `f >= T` it raises `GeometryError::Undersampled(pixels_per_cycle~)`
with the same ratio, which is at most `2`. `nyquist_cpd` returns the
binary64 rejection threshold `T`; for exact boundary checks the
implementation uses an integer rational comparison so frequencies very
close to `T` are classified conservatively.

The local limit increases away from screen centre: at `S = 2500 px`
(`85.60 mm = 428 px`, `D = 500 mm`) the centred limit is
`21.8166 cpd`, and at `x = 1000 px` it is `25.3073 cpd`. A stimulus placed
off-axis can therefore support a higher carrier frequency than a centered
one on the same display. The check is only for the axial carrier over the
given pixel interval; arbitrary 2-D orientations, envelope bandwidth and
display MTF are not modelled.

![Left: local axial Nyquist rejection limit versus buffer-pixel eccentricity from actual Display::nyquist_cpd output, with 16, 24 and 28 cpd reference lines and centered/off-axis markers. Right: analytic illustration of a 0.8 cycle/sample sinusoid sampled at 1 sample/px aliasing to 0.2 cycles/sample.](../images/sampling-aliasing.svg)

*Plate: left panel uses actual output of [examples/sampling_limits/main.mbt](../../examples/sampling_limits/main.mbt); right panel is an explicitly labelled analytical illustration computed in [validation/sampling_figure.py](../../validation/sampling_figure.py), not a frame output. The frame API rejects the illustrated undersampled frequency instead of rendering it. [Full-size SVG](../images/sampling-aliasing.svg) · [Rebuild](../gallery.md#tutorial-figures)*

## Run the sampling example and read the boundary

From the repository root of the `0.6.0` source candidate:

```bash
set -o pipefail
moon run examples/sampling_limits --target js | python3 validation/sampling_limits.py
moon test geometry --target all --deny-warn
```

The independent Python reference recomputes the display formula and the
strict classification; it prints:

```text
7 frequencies x 2 regions + 3 boundary probes; max abs err=7.11e-15
```

Selected actual output:

```text
sampling-limits-v1
display reference_mm=85.60 reference_px=428 distance_mm=500 px_per_mm=5
nyquist x_px=0 frequency_cpd=21.81661564992912
nyquist x_px=1000 frequency_cpd=25.30727415391778
region region=centered min_px=-256 max_px=256 nyquist_cpd=21.81661564992912
region region=offaxis min_px=1000 max_px=1256 nyquist_cpd=25.30727415391778
check region=centered min_px=-256 max_px=256 frequency_cpd=20 result=pass pixels_per_cycle=2.181661564992912
check region=centered min_px=-256 max_px=256 frequency_cpd=24 result=reject pixels_per_cycle=1.81805130416076
check region=offaxis min_px=1000 max_px=1256 frequency_cpd=24 result=pass pixels_per_cycle=2.1089395128264816
check region=offaxis min_px=1000 max_px=1256 frequency_cpd=28 result=reject pixels_per_cycle=1.8076624395655558
check region=boundary min_px=-256 max_px=256 frequency_cpd=21.816615649929116 result=pass pixels_per_cycle=2.0000000000000004
check region=boundary min_px=-256 max_px=256 frequency_cpd=21.81661564992912 result=reject pixels_per_cycle=2
check region=boundary min_px=-256 max_px=256 frequency_cpd=21.816615649929123 result=reject pixels_per_cycle=1.9999999999999998
```

The last three probes are the immediate binary64 neighbours of `T`: the
predecessor passes with just over 2 px/cycle; equality and the successor
are rejected. Note that `24 cpd` passes off-axis at `2.109 px/cycle` but
fails centered at `1.818 px/cycle`—the same frequency is not universally
valid or invalid on a screen. A `28 cpd` carrier fails in both regions.

The right panel of the figure illustrates aliasing: a continuous sinusoid
at `0.8 cycles/sample` sampled once per pixel appears as `0.2 cycles/sample`
(`1 − 0.8`) because the sampling rate is 1 sample/px. The frame API
prevents that hidden substitution by raising `SamplingX` / `SamplingY`
(`Undersampled`) when the carrier reaches or exceeds the local limit. If a
host resizes, scales with CSS transforms or bypasses the frame API, it must
re-check sampling for the new drawing-buffer geometry.

## Display conditions to record

- **Buffer pixels, not CSS pixels.** Convert CSS to drawing-buffer pixels
  once using the actual buffer-to-CSS ratio; do not multiply by
  `devicePixelRatio` twice. Record the measured reference card width `M`,
  its buffer width `N`, viewing distance `D`, and the ratio used.
- **Window bounds.** `check_sampling` checks the interval covered by the
  stimulus window; the smallest density in that interval controls. Check
  both axes separately; `generate_local_stimulus` reports `SamplingX` or
  `SamplingY`.
- **Screen position and square pixels.** Off-axis limits are higher than
  centered ones. The geometry model assumes flat screen, square buffer
  pixels and head-on observer; non-square pixels or curved screens need
  separate validation.
- **Physical conditions outside the model.** Display luminance, gamma,
  ICC colour management, compositor scaling, browser refresh and optical
  blur require measurement or separate tests. The `photometry` package
  defines encoding relationships, not a calibrated display.

## Common errors

- **Using the centered pixels-per-degree as a screen constant.** Large
  fields change density across the screen; `check_sampling` uses the actual
  interval.
- **Treating `f == T` as acceptable.** The check is strict; equality is
  rejected. Reproduce the boundary probes above.
- **Passing `T` from one calibration/window/monitor to another.** Rebuild
  `Display` after changing screen, zoom, buffer size or viewing distance.
- **Confusing λ, σ and degrees.** Spatial frequency `f` (cpd), wavelength
  `λ = 1/f` (deg), Gaussian `σ` (deg) and pixel offsets are different
  quantities; see [User Guide](../user-guide.md#2-explicit-spacing-units-λ-vs-σ-vs-deg).
- **Using the analytic aliasing panel as a rendered stimulus.** It is a
  teaching illustration of the sampling theorem; `frame` rejects that
  undersampled carrier. Do not present it as library output.
- **Assuming the axial check validates every pattern.** Oblique gratings,
  envelope bandwidth, sharp edges and text need their own sampling analysis.

## Limits and version notes

The model is geometric and axial; it does not replace photometry,
physical luminance measurement, display profile measurements or browser
timing tests. The example uses a synthetic 85.60 mm / 428 px / 500 mm
calibration. All geometry APIs used here are present in Mooncakes `0.5.0`;
the example command runs from the `0.6.0` candidate source checkout. The
details of floating-point rounding and exact boundary handling are in
[the geometry technical note](../geometry.md).

## Rebuild and references

```bash
moon run examples/sampling_limits --target js | python3 validation/sampling_limits.py
moon run examples/sampling_limits --target js > /tmp/sampling.out
python3 validation/sampling_figure.py /tmp/sampling.out docs/images/sampling-aliasing.svg
```

- Nyquist, H. (1928). Certain topics in telegraph transmission theory.
  *Transactions of the AIEE*, 47(2), 617–644.
  <https://doi.org/10.1109/T-AIEE.1928.5055024>
- Shannon, C. E. (1949). Communication in the presence of noise.
  *Proceedings of the IRE*, 37(1), 10–21.
  <https://doi.org/10.1109/JRPROC.1949.232969>
- Pelli, D. G. & Bex, P. (2013). Measuring contrast sensitivity. *Vision
  Research*, 90, 10–14. <https://doi.org/10.1016/j.visres.2013.04.015>
- Wandell, B. A. (1995). *Foundations of Vision*. Sinauer Associates.
- [geometry technical note](../geometry.md) · [Screen geometry plate](../user-guide.md#1-screen-scale--visual-angle-geometry)
