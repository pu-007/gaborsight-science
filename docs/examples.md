# Examples Gallery

[Home](../README.md) · [Docs Index](README.md) · [简体中文](zh-CN/examples.md) · [← API Reference](api-reference.md) · [Next: Methods & Validation →](methods-and-validation.md)

Each example links to its source, either a runnable package or an executable test.

## Runnable Examples

| Example | Source | Run & Verify Command | Key Expected Output |
|---|---|---|---|
| **Two-interval contrast discrimination** | [Contrast pair example](../examples/contrast_pair/main.mbt) | `moon run examples/contrast_pair \| python3 -B validation/contrast_pair.py` | 109,324 exact gray bytes. The center codes are 200 and 177. [Methods and frames](contrast-pair.md) |
| **Three-Gabor detection** | [Triplet example](../examples/triplet/main.mbt) | `moon run examples/triplet \| python3 validation/triplet.py` | 226,367 exact gray8 matches. The two wide frames exchange places exactly. [Methods and frames](triplet.md) |
| **Crowding 5×5 letter arrays** | [Crowding example](../examples/crowding_array/main.mbt) | `moon run examples/crowding_array \| python3 validation/crowding.py` | 3 conditions × 66,049 exact gray8 bytes. Background 188; foreground codes 113, 171 and 45. |
| **Moving-Gabor four directions** | [Moving-Gabor example](../examples/moving/main.mbt) | `moon run examples/moving \| python3 validation/moving_gabor.py` | 4 cases × outward-rounded union windows, max abs linear/sRGB error 1.78e-15/1.33e-15. |
| **Two calibrations, area and Bayer checks** | [Frame tests](../frame/local_frame_test.mbt) | `moon test frame/local_frame_test.mbt --target all --deny-warn` | 2 cpd gives 218 in both calibrations. The Nyquist boundary is rejected. The off-axis Bayer phase matches a legal full frame. |
| **2×2 local output on 4K** | [Executable frame guide](../frame/README.mbt.md#只生成局部窗口) | `moon test frame/README.mbt.md --filter '4K target window*' --deny-warn` | Four samples and four bytes, each byte 218 |
| **Two-interval plan and retry** | [`examples/two_interval/main.mbt`](../examples/two_interval/main.mbt) | `moon run examples/two_interval` | Trial 1 draws `1 → 48271` once and keeps it on retry. Trial 2 advances to `182605794`. |
| **Commit one two-interval response** | [In-memory example](../two_interval/commit.mbt.md) | `moon test two_interval/commit.mbt.md --target all --deny-warn` | Retry leaves the cursor and streak unchanged. A valid response commits once and returns a staircase step. |
| **Staircase session and estimate** | [`examples/staircase_session/main.mbt`](../examples/staircase_session/main.mbt) | `moon run examples/staircase_session --target js \| python3 validation/staircase_session.py` | 8 trials, 3 reversals, first discarded, 2 used; threshold `0.3535533905932738`, `log10_sd=0.2128603512745581` |
| **Weibull observer, linear staircase and likelihood fit** | [`examples/psychometric/main.mbt`](../examples/psychometric/main.mbt) | `moon run examples/psychometric --target js \| python3 validation/psychometric.py` | 7 simulated trials, 192 observations; fit threshold `0.476011108662`, slope `2.26612441613`, `evaluations=929`; four 200-seed ensemble summaries; max abs err `7.22e-16` |
| **Staircase robustness across observers and configs** | [`examples/staircase_robustness/main.mbt`](../examples/staircase_robustness/main.mbt) | `moon run examples/staircase_robustness --target js \| python3 validation/staircase_robustness.py` | 32 ensembles × 200 seeds, estimate rate/bias/variance/RMSE/mean trials, and 114 baseline trajectory rows; independent Python replay matches |
| **Contrast sensitivity boundary cases** | [`examples/contrast_sensitivity/main.mbt`](../examples/contrast_sensitivity/main.mbt) | `moon run examples/contrast_sensitivity --target js \| python3 validation/contrast_sensitivity.py` | 15 cases: `1/0.5=2`, `1/0.125=8`, below-one/min-normal/tiny finite values, `OutOfRange` for `1e-309` and min subnormal, `InvalidContrast` for non-positive/non-finite/`>1` |
| **Single-target Gabor frame** | [`examples/generate_stimulus/main.mbt`](../examples/generate_stimulus/main.mbt) | `moon run examples/generate_stimulus --target native \| python3 validation/frame.py` | `Exact gray8 matches: 42461` (`center` index 12: `L=0.7 → gray8=218`) |
| **Spacing unit conversion** | [`examples/spacing/main.mbt`](../examples/spacing/main.mbt) | `moon run examples/spacing \| python3 validation/spacing.py` | `3 wavelengths at 6 cpd = 0.5 deg` (4 lines, max abs err `≤ 1 ULP`) |
| **Display geometry & Nyquist** | [`examples/geometry/main.mbt`](../examples/geometry/main.mbt) | `moon run examples/geometry \| python3 validation/geometry.py` | Fullscreen `3840 px = 42.013578861543714 deg`, 36 samples pass |
| **Gabor angular sampling** | [`examples/gabor/main.mbt`](../examples/gabor/main.mbt) | `moon run examples/gabor \| python3 validation/gabor.py` | 2 cpd, 4 × (129×129) = 66,564 samples, max abs err `2.220446e-16` |
| **Tumbling E 4-way masks** | [`examples/tumbling_e/main.mbt`](../examples/tumbling_e/main.mbt) | `moon run examples/tumbling_e \| python3 validation/tumbling_e.py` | 5×5 `Right`, `Down`, `Left`, `Up`, 100/100 cells exact (17 foreground each) |
| **sRGB & Michelson photometry** | [`examples/photometry/main.mbt`](../examples/photometry/main.mbt) | `moon run examples/photometry \| python3 validation/photometry.py` | `L=0.5 → s≈0.735357`, 786 checks pass (260 decode, 260 encode, 86 modulate, 152 michelson, 28 errors) |
| **8-bit grayscale quantization** | [`examples/quantization/main.mbt`](../examples/quantization/main.mbt) | `moon run examples/quantization --target native \| python3 validation/quantization.py` | `L=0.5 → nearest=188`, `integer mismatches=0` for both `Nearest` and `Bayer4` |
| **Weibull curve parameters** | [Weibull curves example](../examples/weibull_curves/main.mbt) | `moon run examples/weibull_curves --target js \| python3 validation/weibull_curves.py` | 5 curves × 101 levels + 20 inverse cases; baseline 75% level `0.3430934088504159`; `lapsehigh` 0.9/0.95 `InvalidAccuracy`; max abs err `1.11e-16` |
| **Constant stimuli + fit** | [Constant stimuli example](../examples/constant_stimuli/main.mbt) | `moon run examples/constant_stimuli --target js \| python3 validation/constant_stimuli.py` | 160 fixed-level trials; fit `T=0.39316`, `β=1.87333`, `evaluations=977`; 75% level error `0.00935` |
| **Likelihood diagnostics** | [Likelihood diagnostics example](../examples/likelihood_diagnostics/main.mbt) | `moon run examples/likelihood_diagnostics --target js \| python3 validation/likelihood_diagnostics.py` | fit `0.33216`/`1.23615`; profile 95% threshold `[0.245,0.460]`; GoF deviance `6.199` (`df=6`); bootstrap 24/24; max err `2.97e-8` |
| **Interleaved three conditions** | [Interleaved conditions example](../examples/interleaved_conditions/main.mbt) | `moon run examples/interleaved_conditions --target js \| python3 validation/interleaved_conditions.py` | 3 conditions, 44 global trials; thresholds `0.297/0.483/0.563`; max err `6.94e-18` |
| **Sampling limits & boundary** | [Sampling limits example](../examples/sampling_limits/main.mbt) | `moon run examples/sampling_limits --target js \| python3 validation/sampling_limits.py` | centered Nyquist `21.8166 cpd`; 24 cpd rejects centered / passes off-axis; equality rejected; max err `7.11e-15` |
| **Multi-frequency synthetic CSF** | [Multi-frequency example](../examples/multi_frequency/main.mbt) | `moon run examples/multi_frequency --target js \| python3 validation/multi_frequency.py` | 6 synthetic rows; `1/C` sensitivity; 24 cpd `sampling_ok=false`; max abs err `0` |
| **Frame generation benchmark** | [`examples/benchmark/main.mbt`](../examples/benchmark/main.mbt) | `moon run examples/benchmark --target js --backend js \| python3 validation/benchmark.py --backend js` | 6 scenarios, deterministic probe bytes 217/203, validated summary statistics; timings and limits in [Performance and Benchmarks](benchmarks.md) |

Run pipelines in Bash with `set -o pipefail` from the repository root. The table includes values from the source stream and the validator. Remove the pipe and Python command to see the stream. Run `moon test --target all --deny-warn` for the four-backend test suite.

## Scientific Figure Plates

All figures use synthetic data, explicit coordinates and units, colorblind-safe styling, and deterministic rebuild entry points.

| Plate | Type | Full-Size Asset | Rebuild Entry |
|---|---|---|---|
| **Screen scale & visual angle** | Vector SVG | [`docs/images/screen-geometry.svg`](images/screen-geometry.svg) | `python3 validation/figures.py` |
| **Gabor orientation & 2D FFT spectrum** | Lossless WebP (1233×900) | [`docs/images/gabor.webp`](images/gabor.webp) | [Figure reproduction guide](gallery.md) · [Tutorial](tutorials/gabor-orientation.md) |
| **Linear light vs. sRGB quantization** | Vector SVG | [`docs/images/srgb-quantization.svg`](images/srgb-quantization.svg) | `python3 validation/figures.py` |
| **Single-target oblique frame & diagnostics** | Lossless WebP (240×176 & 1200×840) | [`frame/images/oblique.webp`](../frame/images/oblique.webp) · [`frame/images/diagnostics.webp`](../frame/images/diagnostics.webp) | [`frame/README.mbt.md`](../frame/README.mbt.md) |
| **Two-interval forced-choice timeline** | Vector SVG (planned schematic) | [`docs/images/two-interval-timeline.svg`](images/two-interval-timeline.svg) | `python3 validation/figures.py` |
| **Two-interval plan and replay** | SVG (actual synthetic output) | [Replay figure SVG file](images/two-interval-replay.svg) | `moonx validation/two_interval_figure.mbtx > docs/images/two-interval-replay.svg` |
| **3-down/1-up staircase & threshold** | Vector SVG (synthetic schematic) | [`docs/images/staircase-trajectory.svg`](images/staircase-trajectory.svg) | `python3 validation/figures.py` · [Session example](user-guide.md#deterministic-session-and-threshold-estimate-staircase) |
| **Flanker spacing & Tumbling E mask** | Vector SVG + Lossless WebP (1792×448) | [`docs/images/flanker-spacing.svg`](images/flanker-spacing.svg) · [`docs/images/tumbling-e.webp`](images/tumbling-e.webp) | `python3 validation/figures.py` · [Tutorial](tutorials/tumbling-e-mask.md) |
| **Weibull curves & 75% levels** | Vector SVG | [`docs/images/weibull-curves.svg`](images/weibull-curves.svg) | `moon run examples/weibull_curves --target js \| python3 validation/weibull_curves_figure.py > docs/images/weibull-curves.svg` |
| **Constant stimuli + fit** | Vector SVG | [`docs/images/constant-stimuli.svg`](images/constant-stimuli.svg) | `moon run examples/constant_stimuli --target js \| python3 validation/constant_stimuli_figure.py > docs/images/constant-stimuli.svg` |
| **Likelihood diagnostics** | Vector SVG | [`docs/images/likelihood-diagnostics.svg`](images/likelihood-diagnostics.svg) | `moon run examples/likelihood_diagnostics --target js \| python3 validation/likelihood_diagnostics_figure.py > docs/images/likelihood-diagnostics.svg` |
| **Interleaved conditions** | Vector SVG | [`docs/images/interleaved-design.svg`](images/interleaved-design.svg) | `moon run examples/interleaved_conditions --target js \| python3 validation/interleaved_conditions_figure.py > docs/images/interleaved-design.svg` |
| **Sampling limits & aliasing** | Vector SVG | [`docs/images/sampling-aliasing.svg`](images/sampling-aliasing.svg) | `moon run examples/sampling_limits --target js \| python3 validation/sampling_figure.py > docs/images/sampling-aliasing.svg` |
| **Synthetic contrast sensitivity function** | Vector SVG | [`docs/images/csf-synthetic.svg`](images/csf-synthetic.svg) | `moon run examples/multi_frequency --target js \| python3 validation/csf_figure.py > docs/images/csf-synthetic.svg` |
| **Staircase config matrix** | Vector SVG | [`docs/images/staircase-config-matrix.svg`](images/staircase-config-matrix.svg) | `moon run examples/staircase_robustness --target js \| python3 validation/staircase_matrix_figure.py > docs/images/staircase-config-matrix.svg` |
| **Crowding array frames** | Lossless WebP | [`docs/images/crowding-array.webp`](images/crowding-array.webp) | `moon run examples/crowding_array --target js \| python3 validation/crowding_figure.py --output docs/images/crowding-array.webp` |
| **Formal proof scope** | Vector SVG (schematic) | [`docs/images/proof-scope.svg`](images/proof-scope.svg) | `python3 validation/proof_scope_figure.py docs/images/proof-scope.svg` |

## Related design

The [two-interval planner](user-guide.md#generate-and-replay-a-two-interval-plan-2ifc) replays the target order for a single trial. The [host trial and session design](design.md#宿主试次与会话设计) describes session records, replay, and export. Simulated observers and the deterministic Weibull fit are implemented in `observer` and `fit`; host session storage remains planned. [Validation matrix](validation.md)
