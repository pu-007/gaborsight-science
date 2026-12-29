# Multi-Target Stimuli, Lateral Masking and Crowding

[Home](../../README.md) · [User Guide](../user-guide.md) · [简体中文](../zh-CN/tutorials/crowding-and-multitarget.md) · [Examples Gallery](../examples.md) · [Lateral masking limits](../lateral-masking.md)

Many vision tasks show more than one item: a central target with two
flankers (lateral masking), a grid of similar letters around a target
(crowding), or three Gabors that differ by a shift (direction task). The
scientific question depends on the task and the exact physical stimulus.
A detector deciding whether a center patch appeared is a different
measurement from an observer identifying the gap of a letter surrounded by
other letters. The library provides deterministic rendering and geometric
checks for these layouts; it does not turn a layout into a threshold, a
clinical score, or a claim about a neural mechanism.

![Actual gray8 crowding frames: left panel hides the center letter while outer flankers remain visible; right panel shows the center letter. Both use a 5x5 grid, right-opening Tumbling E, contrast 0.5, background gray8 188, foreground gray8 113.](../images/crowding-array.webp)

*Plate: exact 8-bit `gray8` output of [examples/crowding_array/main.mbt](../../examples/crowding_array/main.mbt) (`right_05`, 257×257 window, 5×5 Tumbling E array; nearest-neighbour display of the raw buffers, lossless WebP). Background code 188, foreground code 113; the outer 24 letters are byte-identical between absent and present. [Full-size WebP](../images/crowding-array.webp) · [Rebuild](../gallery.md#tutorial-figures)*

## Shared linear-light layout rule

`frame.generate_layout` and `frame.generate_local_layout` composite an
ordered list of `PlacedTarget` contributors. Each `PlacedTarget` carries
its own angular centre `(x_deg, y_deg)` relative to canvas centre (`+x`
right, `+y` up), its own pixel sampling window and a `Target` carrier
(frequency, `σu`, `σv`, direction, phase, contrast). Inside each support
window the contribution is

```text
L = L0 · (1 + Σ_i C_i · g_i)
```

where `g_i` is the signed Gaussian-carrier sample in `[-1, 1]` and `L0` is
the shared linear-light background. The renderer checks the composite
range, then performs **one** sRGB encoding and **one** quantization pass.
Overlapping supports therefore add in linear light before encoding; do not
render targets separately and paste/alpha-blend the encoded images. The
local renderer uses full-canvas coordinates for pixel centres, angular
samples and `Bayer4(x~, y~)` so cropping a window never resets the dither
phase. All angles and distances remain in degrees; layout positions,
windows and pixels are separate units.

## Lateral masking: spacing units and phase

In a three-Gabor lateral-masking trial, two flankers appear in both
intervals and the center target is added in exactly one interval. A
center-to-one-flanker separation can be written in wavelengths (`nλ =
n / f`), Gaussian standard deviations (`nσ`) or degrees (`d`). The root
package represents these as `Spacing::Wavelengths(n)`, `Sigmas(n)` and
`Degrees(d)`, and converts with `Spacing::degrees(frequency_cpd~,
sigma_deg~)`. At 6 cpd (`λ = 1/6°`) and `σ = 0.7°`, `3λ` is `0.5°` while
`3σ` is `2.1°`—a factor 4.2 apart. The [flanker-spacing plate](../user-guide.md#2-explicit-spacing-units-λ-vs-σ-vs-deg)
and [`examples/spacing`](../../examples/spacing/main.mbt) make the
distinction inspectable.

The physical layout has consequences that are easy to miss:

- Support windows may overlap. At 6 cpd, `σ = 0.2°` and support radius
  `0.75°` (`4.5λ`), every separation below `9λ` has overlapping support
  rectangles; at `2λ` the two flanker modulations sum to about `+0.0997` at
  the target centre, and a `0.5λ` step flips the carrier phase (`cos(2πd/λ)`)
  to about `−0.0457` at `2.5λ`. The nominal center contrast is not the
  composite center modulation. The full table is computed by
  [`validation/lateral_masking.py`](../../validation/lateral_masking.py) and
  discussed in [Lateral masking: what the protocols measure](../lateral-masking.md).
- Because of that phase flip, an adaptive spacing protocol stepping in
  `0.5λ` increments does not have a monotonic "closer is harder" order.
  The Lab spacing condition is an **exploratory estimate**, not a standard
  threshold, receptive-field size or contrast sensitivity. The fixed
  spacing contrast condition with a matched unflanked control is the
  primary interpretable comparison; see [lateral-masking limits](../lateral-masking.md)
  for the protocol table and saved-record guidance.
- A relative increment `Δ` from the contrast pair task is not a detection
  threshold. Keep units and protocol definitions separate when reporting
  ratios; see [Contrast sensitivity](contrast-sensitivity.md) and
  [Contrast-pair discrimination](../contrast-pair.md).

![Three-Gabor trial diagnostics: two interval frames with identical flankers and a center grating in the second interval, plus row 40 linear-light profiles against the independent reference.](../images/triplet-diagnostics.webp)

*Plate: existing diagnostic output of [examples/triplet/main.mbt](../../examples/triplet/main.mbt) and [validation/triplet.py](../../validation/triplet.py): 226,367 exact bytes across backends, row 40 profiles coincide at this scale. The center peak appears only in the second interval; flanker peaks remain fixed. [Full-size WebP](../images/triplet-diagnostics.webp) · [Three-Gabor rendering](../triplet.md)*

## Crowding arrays: geometry and contrast

`pu-007/gaborsight-science/crowding` lays out a centered odd
`grid_n × grid_n` array (default `5`) of Tumbling E letters, all sharing
one opening, edge length `letter_size_deg`, and nominal Michelson contrast
`C` against a uniform background `L0`. The geometry is:

```text
centre spacing = letter_size_deg · gap_ratio
clear edge gap = letter_size_deg · (gap_ratio − 1)
half extent    = ((grid_n − 1) / 2) · centre spacing + letter_size_deg / 2
Lmin           = L0 · (1 − C) / (1 + C)
```

`Condition::new` validates `letter_size_deg > 0`, `gap_ratio > 1`, odd
grid size and contrast scope; `window` rounds the extent outward to global
buffer pixels and rejects clipped canvases. `generate_frames` returns
`absent` (only the central letter hidden, outer letters kept) and
`present` (center letter shown) `gray8` buffers of the same window, plus
background and foreground bytes. Opening cycles `Right, Down, Left, Up`
for trial ids `1, 2, 3, 0` modulo 4. The foreground darkens the letter
relative to the maximum background light, so the contrast definition is
explicit; the formula is recorded in `crowding.contrast_definition`.

![Crowding array output: actual gray8 frames, right opening, contrast 0.5, 5x5 grid, letter 0.75 degrees, gap_ratio 1.7, window 257x257 at (32,32), background 188, foreground 113.](../images/crowding-array.webp)

*Plate repeated at full width for reading the letter gaps and the center-only difference; generated by [validation/crowding_figure.py](../../validation/crowding_figure.py) from [examples/crowding_array/main.mbt](../../examples/crowding_array/main.mbt). The 5×5 mask is synthetic; the figure is not a human measurement. [Full-size WebP](../images/crowding-array.webp)*

Run the checks from the repository root of the `0.6.0` source candidate:

```bash
set -o pipefail
moon run examples/crowding_array --target js | python3 validation/crowding.py
moon run examples/triplet --target js | python3 validation/triplet.py
moon test frame crowding moving_gabor --target all --deny-warn
```

Actual crowding example headers (followed by two hex buffers per case):

```text
right_05 right 0.5 0.75 1.7 5 0.5 321 321 32 32 257 257 188 113
down_01 down 0.1 0.75 1.7 5 0.5 321 321 32 32 257 257 188 171
left_09 left 0.9 0.75 1.7 5 0.5 321 321 32 32 257 257 188 45
```

Independent Python validation summary:

```text
right_05: 66049 exact gray8, 17472 outer and 777 center foreground pixels, bg=188 fg=113
down_01: 66049 exact gray8, 17472 outer and 777 center foreground pixels, bg=188 fg=171
left_09: 66049 exact gray8, 17472 outer and 777 center foreground pixels, bg=188 fg=45
3 crowding arrays matched, maximum absolute byte/contrast error 0
```

The `absent` and `present` frames differ only at the 777 center-letter
foreground pixels in this fixture; the outer 24 letters and background are
byte-identical. For the three-Gabor example, the independent reference
checks 226,367 exact bytes across four backends and verifies interval swap
symmetry; the moving-Gabor example checks four direction cases with
`55,097` exact bytes and linear-light/sRGB maximum errors `1.78e-15` /
`1.33e-15`. Those are synthetic pixel checks, not perceptual thresholds.

## Moving-Gabor direction layout

`moving_gabor` composes two fixed reference Gabors (symmetrically at
`±gap_deg` on the axis perpendicular to the shift) and one shifted Gabor.
`Direction::axis`, `carrier_direction_deg` and `target_interval` map
`Left/Down` to interval 1 and `Right/Up` to interval 2; trial ids
`1, 2, 3, 0` cycle `Left, Right, Up, Down`. `layout` turns each target's
centre plus `support_radius_deg` into an outward-rounded square window,
rejects clipped supports and unions the three windows; `generate_local_frame`
renders the union with shared background and requested quantization mode.
The motion is **discrete four-direction position shifts**, not continuous
motion energy; see [moving_gabor guide](../../moving_gabor/README.md).

## Common errors and limits

- **Mixing `λ`, `σ` and degrees.** Use `Spacing` and record `frequency_cpd`
  and `sigma_deg`; never treat a bare `3.0` as one unit.
- **Pasting encoded targets.** Composite linear-light modulation first,
  then encode/quantize once; overlapping supports change pixels and
  composite contrast.
- **Resetting Bayer origin on a crop.** Use full-canvas coordinates in
  `generate_local_layout`; a centered-patch test misses off-axis phase
  bugs.
- **Interpreting the exploratory spacing estimate as a monotonic
  threshold.** Phase flips at `0.5λ`, overlap at `2–4λ`, and approach to
  the unflanked threshold do not define one difficulty order.
- **Calling crowding a detection threshold or pooling tasks.** Crowding
  identification, 2IFC detection, contrast discrimination and moving
  direction are different tasks with different units and analysis.
- **Treating `absent`/`present` as the same task as direction
  identification.** The center-present detection task and E-opening
  identification must not be merged in analysis; the host owns timing,
  validity and threshold policy.
- **Clinical or mechanistic claims.** These synthetic layouts do not
  establish visual acuity, receptive-field size, a clinical deficit or a
  neural mechanism.

## Version notes, rebuild and references

The layout API and example are included in version `0.2.0`; crowding and
moving-Gabor packages in `0.4.0`; all are present in the published `0.5.0`
package. Commands run from the `0.6.0` candidate source checkout. The host
owns timing, response validity, persistence and threshold estimation;
Science supplies checked layout/rendering and deterministic trial helpers.

Rebuild the crowding figure:

```bash
moon run examples/crowding_array --target js > /tmp/crowding.out
python3 validation/crowding_figure.py --input /tmp/crowding.out --output docs/images/crowding-array.webp
python3 validation/lateral_masking.py
```

References:

- Polat, U. & Sagi, D. (1993). Lateral interactions between spatial
  channels: suppression and facilitation revealed by lateral masking
  experiments. *Vision Research*, 33(7), 993–999.
  <https://pubmed.ncbi.nlm.nih.gov/8506641/>
- Polat, U. & Sagi, D. (1994). The architecture of perceptual spatial
  interactions. *Vision Research*, 34(1), 73–78.
  <https://pubmed.ncbi.nlm.nih.gov/8116270/>
- Woods, R. L., Nugent, A. K. & Peli, E. (2002). Lateral interactions:
  size does matter. *Vision Research*, 42(6), 733–745.
  <https://pubmed.ncbi.nlm.nih.gov/11888539/>
- Bouma, H. (1970). Interaction effects in parafoveal letter recognition.
  *Nature*, 226, 177–178.
  <https://pubmed.ncbi.nlm.nih.gov/5436947/>
- Whitney, D. & Levi, D. M. (2011). Visual crowding: a fundamental limit on
  conscious perception and object recognition. *Trends in Cognitive
  Sciences*, 15(4), 160–168.
  <https://doi.org/10.1016/j.tics.2011.02.001>
- Levi, D. M. (2008). Crowding—an essential bottleneck for object
  recognition: a mini-review. *Vision Research*, 48(5), 635–654.
  <https://pubmed.ncbi.nlm.nih.gov/18226849/>
- [Triplet rendering](../triplet.md) · [Lateral masking limits](../lateral-masking.md) · [crowding guide](../../crowding/README.md) · [moving_gabor guide](../../moving_gabor/README.md)
