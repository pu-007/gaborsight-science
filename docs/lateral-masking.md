# Three-Gabor Lateral Masking: What the Protocols Measure

[Home](../README.md) · [Docs Index](README.md) · [简体中文](zh-CN/lateral-masking.md) · [Triplet rendering](triplet.md) · [Lab protocols](https://github.com/pu-007/gaborsight-lab/blob/main/docs/three-target.md)

This note separates the physical stimulus facts of the Lab three-Gabor task
from the psychophysical interpretation of its adaptive spacing protocol. The
implementation is unchanged; saved records keep their protocol IDs and
meaning. The spacing condition is explicitly an **exploratory estimate**, not
a standard psychophysical threshold.

## The three conditions

| Condition | What changes between trials | What it can support | What it cannot support |
|---|---|---|---|
| Fixed spacing, center contrast | Nominal center Michelson contrast (`0.4` start, linear `0.1` step, `0.1–0.9` in the full mode); flanker centers fixed at `3σ = 0.6°` (`3.6λ` at 6 cpd) | Contrast detection threshold in the presence of collinear flankers at one fixed spacing; comparison with the matched unflanked control under the same timing and calibration | A claim about how threshold varies with spacing, or a clinical/visual-acuity measure |
| Fixed contrasts, spacing | Center `0.4`, each flanker `0.2`; center-to-flanker distance adapts from `3λ` in `0.5λ` steps over `2–8λ` (full mode) | An exploratory description of the observer's responses under this particular display family; teaching and interface validation | A monotonic "spacing threshold", a retinal receptive-field size, or a contrast sensitivity value |
| Matched unflanked control | No flankers; same center contrast staircase, timing, geometry and calibration | Isolated center contrast threshold and a matched baseline for the fixed-spacing condition | Any statement about flanker overlap or lateral interaction without the flanked condition |

All three use a two-interval forced-choice task: both intervals contain the same
flankers in the flanked conditions, and exactly one interval adds the center
Gabor. The observer chooses interval 1 or 2. The center target is a horizontal
6 cpd Gabor with `phase = 0°`, `direction = 0°`, `sigma_u = sigma_v = 0.2°` and
a `0.75°` support radius. The renderer sums each Gabor's linear-light
modulation and quantizes once; it does not compute a single scalar "effective
contrast" for the composite.

## Physical overlap and carrier phase

Run `python3 validation/lateral_masking.py` to print the complete table. At
`6 cpd`, `λ = 1/6°`, `sigma = 0.2°`, `support radius = 0.75°` and flanker
contrast `0.2`:

| Center distance | Envelope per flanker at center | Sum of two flanker modulations at center | Support overlap width | Notes |
|---:|---:|---:|---:|---|
| `2.0λ` (`0.333°`) | `0.24935` | `+0.09974` | `1.1667°` | Same carrier phase; the absent interval is not a blank background at the target center |
| `2.5λ` (`0.417°`) | `0.11416` | `-0.04566` | `1.0833°` | Phase flips; flanker tails subtract at the target center |
| `3.0λ` (`0.500°`) | `0.04394` | `+0.01757` | `1.0000°` | Canonical facilitation distance in the literature; still overlapping |
| `3.5λ` (`0.583°`) | `0.01421` | `-0.00569` | `0.9167°` | Phase flips again |
| `4.0λ` (`0.667°`) | `0.00387` | `+0.00155` | `0.8333°` | Tail contribution is small but nonzero |
| `5.0λ` (`0.833°`) | `0.00017` | `+0.00007` | `0.6667°` | Support windows still overlap geometrically |
| `8.0λ` (`1.333°`) | `2.2e-10` | `~0` | `0.1667°` | Support windows touch only in the extreme tail |

Key consequences:

- The support radius is `4.5λ` at 6 cpd, so the support windows overlap for
  every distance below `9λ`. At `8λ` the overlap is in the extreme Gaussian
  tail (envelope at the support edge is `0.000884`); at `2–4λ` it is large.
- Because all three carriers use phase `0°`, a flanker at distance `d`
  contributes `cos(2π f d) = cos(2π d/λ)` at the target center. A `0.5λ`
  spacing step changes this term between `+1` and `-1`. At `2λ` the composite
  center modulation with the target present is about `0.5` (`0.4 + 0.0997`)
  instead of the nominal `0.4`; at `2.5λ` it is about `0.354`.
- The fixed `3σ = 0.6°` condition is `3.6λ` at 6 cpd: the phase cosine at the
  target center is `-0.809` and the two flanker tails sum to about `-0.0036`,
  small relative to the center contrast. Its support windows still overlap,
  so rendered pixels are not simply a center Gabor pasted on independent
  flankers; pixel-level validation is in [Triplet rendering](triplet.md).
- `plan.contrast` and exported clear/center contrast fields are the requested
  nominal Gabor contrast, not a measured effective composite contrast. A
  record without the spacing, phase, geometry and calibration cannot by
  itself tell the effective contrast at the target center.

## What the literature supports, and where this task differs

Classic lateral-masking work with foveal Gabor targets and two high-contrast
collinear flankers reported suppression at separations below about `2λ` and
facilitation at larger separations, maximal around `3λ` and detectable out to
roughly `8–12λ` depending on condition; the effect is tuned for orientation,
spatial frequency and relative phase, and its magnitude is not a universal
constant.[^1][^2][^3][^4] A follow-up showed that test-flanker overlap at
short separations (`≤3λ`) can turn the task into contrast increment detection
rather than contrast detection, and that stimulus size/overlap must be
controlled.[^5] The phase of the two flankers also changes the interaction,
so all-in-phase and opposite-phase configurations are not interchangeable.[^3]

The current Lab protocols differ from those studies in ways that matter for
interpretation:

- Flanker contrast is fixed at `0.2`, not necessarily the "high contrast"
  flanker used in the classic reports; the flanker/target contrast ratio
  therefore changes across the center-contrast staircase.
- Presentation is centered on the screen without independent control of
  retinal eccentricity; eccentricity and practice affect lateral interactions.
- The adaptive spacing condition changes spacing in `0.5λ` steps, which also
  flips the carrier phase at the target, and uses only 2 reversals with at
  most 12 valid trials (4 trials in the demo).
- The 3-down/1-up spacing rule decreases spacing after three correct answers
  and increases it after an error. That assumes "closer is harder", but
  masking at close range, facilitation near `3λ`, and the approach to the
  unflanked threshold farther out do not define a single monotonic difficulty
  order. The resulting value is therefore not a monotonic spacing threshold.

## Interpretation and recommendations

1. **Primary interpretable measurements.** Use the fixed-spacing center
   contrast condition together with the matched unflanked control. Report each
   threshold with its session, calibration, protocol ID and `log10_sd`, and
   only compare ratios from matched conditions (same frequency, phase,
   geometry, calibration and enough reversals). Do not convert a discrimination
   relative increment or a spacing estimate directly into contrast sensitivity;
   `photometry.contrast_sensitivity` requires a valid detection contrast
   threshold in `(0,1]`.
2. **Spacing condition.** Keep it as an exploratory protocol in the UI and
   documentation; do not describe its result as a standard threshold,
   receptive-field size or clinical measure. Any future research spacing
   protocol should be a new versioned protocol ID, not a reinterpretation of
   saved `triplet_flanker_spacing_2ifc_full_v1` records. It should at least
   control target-flanker phase (or randomize it across trials), reduce or
   measure overlap, use more reversals/trials and report uncertainty.
3. **Threshold reliability.** The 12-trial/2-reversal configuration is a
   complete-flow and teaching configuration, not a validated research
   measurement. With discrete levels and few reversals the log10 geometric
   mean is coarse, and `2` reversals can be reached before convergence.
   Simulated-observer comparisons and longer configurable runs are needed
   before treating any setting as a reliable threshold; missing reasons
   (`no_valid_responses`, `not_stopped`, `insufficient_reversals`,
   `bound_dominated`) must remain visible rather than forced into a number.
4. **Saved data.** No existing protocol ID, storage key, CSV column or stored
   attempt is rewritten. The exploratory label is documentation/UI guidance
   about interpretation, not a data migration.

## Reproduce

```bash
python3 validation/lateral_masking.py
moon run examples/triplet --target native | python3 validation/triplet.py
```

The first script prints the nominal geometric overlap table without simulating
an observer; the second checks rendered pixels against the independent
reference. Neither establishes human detection thresholds or clinical effect.
The simulated-observer example and independent Python reference provide
bias/variance evidence for staircase configs separately.

[^1]: Polat, U. & Sagi, D. (1993). Lateral interactions between spatial
    channels: suppression and facilitation revealed by lateral masking
    experiments. *Vision Research*, 33(7), 993–999.
    <https://pubmed.ncbi.nlm.nih.gov/8506641/>
[^2]: Polat, U. & Sagi, D. (1994). The architecture of perceptual spatial
    interactions. *Vision Research*, 34(1), 73–78.
    <https://pubmed.ncbi.nlm.nih.gov/8116270/>
[^3]: Zenger, B. & Sagi, D. (1996). Isolating excitatory and inhibitory
    nonlinear spatial interactions involved in contrast detection. *Vision
    Research*, 36(16), 2497–2513.
    <https://pubmed.ncbi.nlm.nih.gov/8917811/>
[^4]: Polat, U. & Sagi, D. (1994). Spatial interactions in human vision: from
    near to far via experience-dependent cascades of connections. *PNAS*,
    91(4), 1206–1209. <https://doi.org/10.1073/pnas.91.4.1206>
[^5]: Woods, R. L., Nugent, A. K. & Peli, E. (2002). Lateral interactions:
    size does matter. *Vision Research*, 42(6), 733–745.
    <https://pubmed.ncbi.nlm.nih.gov/11888539/>
