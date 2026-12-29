# Methods & Validation

[Home](../README.md) · [Docs Index](README.md) · [简体中文](zh-CN/methods-and-validation.md) · [← Examples Gallery](examples.md)

This hub links the mathematical conventions, numerical cross-checks, negative controls, formal verification boundaries, and literature references behind `pu-007/gaborsight-science`. All checks use synthetic data; code verification does not establish physical display luminance, optical timing, or clinical efficacy.

## Core Reference Documents

| Topic | Document | What It Covers |
|---|---|---|
| **Psychophysical equations & units** | [docs/methods.md](methods.md) | Screen-to-angle formulas, Gabor sampling, W3C sRGB transfer, single-target frame, and 3-down/1-up staircase session and estimator rules |
| **Display geometry & FP bounds** | [docs/geometry.md](geometry.md) | Rational half-width rounding (`m − u/2`), 80-digit decimal inverse bounds, exact `BigInt` Nyquist checks, and 4-backend error table |
| **Validation matrix & literature** | [docs/validation.md](validation.md) | Per-package tolerances, negative controls, figure audit procedure, and PubMed / W3C reading list |
| **Formal verification (Z3)** | [docs/proof.md](proof.md) | Staircase transitions, frame index arithmetic, and two-interval plan structure and state transition |
| **Figure reproduction** | [docs/gallery.md](gallery.md) | Exact commands, commit SHAs, byte sizes, and lossless WebP verification for raster figures |
| **Composable architecture** | [docs/composition.md](composition.md) | Package independence boundaries and Tumbling E / adaptive-method scope |
| **Multi-Gabor layout** | [Three-Gabor rendering](triplet.md) | Shared linear light, two triplet conditions, Bayer crop and 4K tests |
| **Nominal contrast pairs** | [Two-interval discrimination](contrast-pair.md) | Geometric reference, rejected pairs, pixel reference and exact interval swap |
| **Experiment engine design** | [docs/design.md](design.md) | 2IFC scheduling, invalid-trial audit, and JSON/CSV export contracts |
| **Provenance & migration** | [docs/provenance.md](provenance.md) | Origin from `gaborsight-archive`, MIT licensing, and documented bug fixes relative to the prototype |
| **Build & release checklist** | [docs/maintenance.md](maintenance.md) | Full verification sequence (`fmt`, `check`, `build`, `test --target all`, `info`, `prove`, `package`) |

## Frame acceptance criteria

The [independent reference](../validation/frame.py) uses `atan2` for angular separation and a complex exponential for the carrier. Across 42,461 samples in seven scenes, absolute errors for linear light and sRGB must each be at most `1e-12`. Zero-contrast linear values and all bytes must match exactly. In `near_half`, `255s = 1/2 − 2⁻⁵⁷`. Rounding the product to 0.5 first gives the wrong byte.

For the [Gabor reference](../validation/gabor.py), require absolute error ≤ `1e-13` and exact background at zero contrast. At the axial Nyquist limit, reject equality. The ideal equal-step staircase balances when `p³ = 1/2` under independent responses at fixed accuracy. See [Levitt (1971)](https://pubmed.ncbi.nlm.nih.gov/5541744/) and [García-Pérez (1998)](https://pubmed.ncbi.nlm.nih.gov/9797963/) for assumptions and finite-step effects.

## Linear Light vs. Encoded sRGB vs. 8-Bit Bytes

Keep the three photometric representations separate throughout every pipeline:

1. **Relative linear light (`LinearLight`, `0.0..=1.0`)** — physical-ratio space where stimulus modulation `L0 · (1 + Cg)` and Michelson contrast `(Lmax − Lmin) / (Lmax + Lmin)` are defined.
2. **Encoded sRGB (`Srgb`, `0.0..=1.0`)** — obtained by calling `LinearLight::encode()` exactly once (`L = 0.5 → s ≈ 0.735357`, `L = 0.7 → s ≈ 0.854306`).
3. **8-bit grayscale byte (`Byte`, `0..=255`)** — obtained by calling `quantization::gray8(s, mode~)` (`L = 0.5 → 188` in `Nearest`, `187`/`188` in `Bayer4`; `L = 0.7 → 218` in `Nearest`). Direct linear-light inspection plots (`round(255 × L)`) map `0.5 → 128` and must never be compared directly with `gray8`.

## Moving-Gabor, Crowding, and Psychometric Checks

- **Moving Gabor.** The [independent reference](../validation/moving_gabor.py) recomputes each outward-rounded support window, signed angular offset, shared carrier and composite linear light in four conditions (`left 0.8°`, `right 1.5°`, `up 1.0°`, `down 1.2°`). Across 55,097 window pixels, linear light and sRGB must each stay within `1e-12` (measured maxima `1.78e-15` and `1.33e-15`) and every gray8 byte must match exactly. Two mirror pairs must not produce identical byte streams.
- **Crowding array.** The [independent reference](../validation/crowding.py) embeds the four 5×5 E masks directly and recomputes window rounding, nearest-cell lookup, local 5×5 cell indices, nearest quantization and the Michelson foreground relation `Lmin = L0 (1 − C)/(1 + C)`. For `right` at 0.5, `down` at 0.1 and `left` at 0.9, both absent/present buffers match byte for byte (3 × 66,049 bytes), with background code 188 and foreground codes 113, 171 and 45. Geometry and mask failures are raised rather than hidden.
- **Simulated observer and fit.** The [independent reference](../validation/psychometric.py) recomputes the Weibull curve, its inverse, the minstd PRNG chain, a linear 3-down/1-up session simulation and a deterministic grid/pattern-search fit without importing MoonBit code. With seed `12345`, the simulation stops after 7 valid trials with threshold `0.447213595499958` and `log10_sd` from the two reversals; fitting 192 synthetic observations recovers threshold `0.476011108662`, slope `2.26612441613` with 929 evaluations. Curve and simulation terms must agree within `1e-12` (measured maximum `2.78e-17`); fit parameters and log likelihood within `1e-7`. The same reference also repeats the deterministic ensemble reported by the example: four configurations (linear base, linear fine, linear low-start with three reversals, geometric) each simulated over seeds `1..=200`, independently recomputing target level, mean threshold and bias, threshold sample standard deviation, mean `log10_sd`, bound-hit rate, mean valid trials and both stop-reason counts within `1e-9` (measured maximum `7.22e-16`). This checks a fixed seed ensemble, not statistical coverage or clinical validity.

## Verification Summary & Unverified Scope

- **Cross-backend numerical parity (`native`, `js`, `wasm`, `wasm-gc`)**: verified by `moon test --target all --deny-warn` and the Python reference scripts in `validation/`.
- **Formal proofs.** With MoonBit RC3 (`0.1.20261218`) and Z3 `4.15.4`, `moonx validation/prove.mbtx` passes `frame` (18 goals), `staircase` (2), and `two_interval` (2) under the default mathematical-integer model. Separate machine-integer runs pass `frame` (19) and `two_interval` (9). The five machine-integer timeouts belong to the historical frame baseline `1f2ce7c`. Frame proofs cover index arithmetic, and plan proofs cover one transition from a valid state and exactly one target. Allocation, full rendering, and the host's execution of a plan are outside these proofs. [Commands, results, and proof scope](proof.md)
- **Unverified physical/clinical conditions**: browser presentation, compositor scaling, ICC color management, physical display luminance (requires photometer), optical onset latency (requires photodiode), and clinical outcomes are outside the library's verified scope.
