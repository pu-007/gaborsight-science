# Performance and Benchmarks

[Home](../README.md) · [Docs Index](README.md) · [Methods & Validation](methods-and-validation.md)

This page records repeatable host benchmarks, memory measurements and
correctness audits for Gabor frame generation. It separates five different
claims, because passing one does not prove another:

1. **Schema, probe and statistics validity** — `validation/benchmark.py`
   validates record fields, scenario set, backend name, deterministic probe
   byte, run counts and summary statistics; `validation/benchmark_test.py`
   exercises positive and single-field negative cases.
2. **Sampled-pixel probe equality** — each scenario's probe byte must match
   between the initial render and the measured render.
3. **Whole-frame correctness** — `validation/frame_audit.py` compares every
   pixel (linear light, sRGB code and gray8 byte) of representative full and
   local frames against an independent NumPy analytic reference, and also
   checks local-window versus full-frame crop equality, multi-target overlays,
   phase/direction/contrast/boundary cases and 4K absolute pixel indexing.
4. **Timing** — recorded with `moonbitlang/core/bench`; it measures the render
   call inside the library, not browser presentation, physical display timing,
   process startup or file I/O.
5. **Memory** — process working-set/RSS, theoretical buffer payload and
   JS V8 heap statistics are recorded as different metric kinds and are never
   treated as the same number.

No comparison with PsychoPy, Psychtoolbox or other implementations is claimed
as a software-level parity result; the external baseline below is an
independent NumPy analytic implementation. Results must not be used to claim
superiority over other tools.

## Scenarios and method

`examples/benchmark/main.mbt` defines the six core scenarios and
`examples/benchmark/extended.mbt` adds an extended suite. Both use the same
display (`reference_mm=85.6`, `reference_px=802`, `distance_mm=500`), linear
background `0.5`, nearest quantization unless named otherwise, and target
parameters `frequency_cpd=6`, `sigma_u=sigma_v=0.2°`, direction `0°`, phase
`0°`, contrast `0.4` unless named otherwise.

Each scenario performs one untimed render to record a deterministic probe
byte, then calls `@bench.single_bench(count=5)`. The bench package calibrates
and batches iterations toward a stable timing budget, reports microseconds per
call (`sum`, `mean`, `median`, `min`, `max`, `variance`, `std_dev`,
`std_dev_pct`, `quartiles`, `iqr`, `median_abs_dev`, `median_abs_dev_pct`,
`batch_size`, `runs`), and prints one JSON object per scenario. For the core
suite and fixed extended scenarios the last measured sink byte is also checked
against the initial probe byte. `local_512_1080p_varying` cycles eight parameter
sets and `full_1080p_crop_scan` scans the 512×512 window bytes, so those two do
not check a constant sink; their probe is the deterministic initial value and
their raw summaries remain schema-checked. The extended rows declare
`renders_per_call`; `local_512_1080p_batch4` renders four frames per timed call,
so its per-render time is the reported time divided by four (raw JSON keeps the
unmodified per-call summary).

| Scenario | Render call and canvas | Output pixels | Notes |
|---|---|---:|---|
| `full_1080p` | `generate_stimulus` 1920×1080, 512×512 window | 2,073,600 | core |
| `full_1440p` | `generate_stimulus` 2560×1440, 512×512 window | 3,686,400 | core |
| `local_512_1080p` | `generate_local_stimulus` 512×512 on 1920×1080 | 262,144 | core |
| `local_512_1440p` | same window on 2560×1440 | 262,144 | core |
| `local_512_4k` | same window on 3840×2160 | 262,144 | core |
| `multi_target_local_4k` | `generate_local_layout`, 3 targets, 632×512 on 4K | 323,584 | core |
| `local_128_1080p` | `generate_local_stimulus` 128×128 on 1080p | 16,384 | window series |
| `local_256_1080p` | 256×256 window on 1080p | 65,536 | window series |
| `local_1024_1080p` | 1024×1024 window on 1080p, sigma 0.4° | 1,048,576 | window tail stays representable |
| `local_512_1080p_bayer` | 512×512 window on 1080p, `Bayer4` | 262,144 | dither mode |
| `local_512_1080p_varying` | 512×512 window, eight parameter sets | 262,144 | parameters change per call |
| `local_512_1080p_batch4` | four 512×512 renders per timed call | 262,144 each | `renders_per_call=4` |
| `full_1080p_crop_scan` | full 1080p render plus scanning the 512×512 window bytes | 2,073,600 | full frame + crop read |
| `multi_target_1_local_4k` | 1 target, 768×768 local output on 4K | 589,824 | target-count series |
| `multi_target_3_local_4k` | 3 targets, same 768×768 output | 589,824 | target-count series |
| `multi_target_5_local_4k` | 5 targets, same 768×768 output | 589,824 | target-count series |
| `multi_target_9_local_4k` | 9 targets, same 768×768 output | 589,824 | target-count series |

A full 3840×2160 canvas exceeds the documented 4,194,304-pixel output limit, so
4K is measured through the local window path. Extended target-count scenarios
use 192×192 target windows on a 3×3 grid in one constant 768×768 local output.

Timing conditions recorded for the run below:

- CPU/OS: Windows 11, AMD64, `platform.processor()` reports
  `Intel64 Family 6 Model 198 Stepping 2, GenuineIntel` (same host as the
  earlier 2026-12-29 WSL2 record); host load not otherwise controlled.
- Toolchain: `moon 0.1.20261218 (6ec65ea)`, `moonc v1.0.0-rc3+59b6157b9`,
  `moonrun 0.1.20261218`; Node.js `v26.15.1` for `js`; Python `3.14.5`,
  NumPy `2.5.5`, psutil `7.2.2`.
- Build: default `moon run`/`moon build` development build (no release mode or
  optimization-level comparison); Windows native built with the installed
  MSVC toolchain described in [Quickstart](quickstart.md#windows-native-builds).
- Backends: `native`, `js`, `wasm`, `wasm-gc` (declared in every record and
  checked by the validator).
- Warm-up/repeats/samples: one untimed render per scenario, then
  `@bench.single_bench(count=5)` (five reported runs per scenario; the bench
  package also performs internal calibration). Raw warm-up is not included in
  the reported per-call mean/median.
- Startup/file I/O: excluded from `@bench` timing; included in the separate
  process-memory measurements where stated.

## Recorded run on Windows (after optimization)

Recorded 2026-12-29 on the host above. Values are median microseconds per
render with recorded min–max range in parentheses; five runs per scenario.
The full summaries (including quartiles, IQR, MAD, sample variance and
standard deviation, batch size and run count) are in `validation/results/`
(`benchmark_p2_windows_{native,js,wasm,wasm-gc}_after.jsonl`).
Before values from the same host/session are in the matching `_before.jsonl`
files. All four targets passed the extended validator (17 scenarios, 5 runs,
probe bytes and statistics checked) and the core validator.

| Scenario | native | js | wasm | wasm-gc |
|---|---:|---:|---:|---:|
| `full_1080p` | 271,980 (270,024–279,538) | 95,480 (90,893–95,919) | 186,014 (184,716–191,124) | 107,734 (103,883–120,732) |
| `full_1440p` | 395,466 (393,211–400,284) | 114,280 (94,183–120,240) | 259,130 (254,462–265,058) | 136,980 (132,174–154,499) |
| `local_512_1080p` | 130,813 (128,071–133,760) | 43,884 (40,242–50,831) | 97,175 (96,013–97,973) | 53,217 (50,161–56,259) |
| `local_512_1440p` | 132,600 (128,184–137,428) | 51,209 (43,926–52,250) | 98,519 (93,521–113,753) | 49,902 (46,333–57,999) |
| `local_512_4k` | 133,457 (129,589–135,600) | 48,315 (44,067–54,973) | 103,948 (93,430–105,096) | 54,621 (48,642–57,694) |
| `multi_target_local_4k` | 235,769 (231,676–253,433) | 71,920 (69,253–76,356) | 226,797 (226,336–228,594) | 94,120 (89,812–99,404) |
| `local_128_1080p` | 7,863 (7,726–8,073) | 2,687 (2,570–2,808) | 5,939 (5,855–6,449) | 2,443 (2,363–2,534) |
| `local_256_1080p` | 34,510 (33,408–34,719) | 13,209 (12,976–15,139) | 23,912 (23,029–25,280) | 11,278 (10,761–12,022) |
| `local_1024_1080p` | 575,079 (561,970–592,028) | 196,551 (174,152–241,687) | 381,381 (367,970–393,212) | 254,242 (229,059–262,300) |
| `local_512_1080p_bayer` | 147,702 (144,010–152,337) | 49,662 (44,069–53,825) | 104,353 (102,028–105,723) | 55,706 (50,409–58,204) |
| `local_512_1080p_varying` | 141,161 (130,820–143,798) | 48,836 (42,128–51,759) | 95,169 (93,297–96,927) | 50,755 (49,435–55,651) |
| `local_512_1080p_batch4` | 540,587 (517,353–543,708) | 198,374 (177,747–210,681) | 385,743 (383,156–395,199) | 214,150 (202,036–219,187) |
| `full_1080p_crop_scan` | 276,198 (269,456–280,017) | 105,304 (101,402–119,979) | 182,431 (174,484–188,662) | 103,434 (100,785–123,427) |
| `multi_target_1_local_4k` | 123,050 (119,044–126,541) | 26,086 (23,304–27,393) | 94,243 (84,094–107,543) | 29,796 (28,668–31,080) |
| `multi_target_3_local_4k` | 149,520 (147,567–161,228) | 36,127 (34,542–40,906) | 111,437 (109,917–117,827) | 42,319 (41,490–43,635) |
| `multi_target_5_local_4k` | 179,976 (177,324–182,933) | 50,152 (45,675–54,533) | 135,487 (133,088–141,663) | 53,946 (53,871–56,285) |
| `multi_target_9_local_4k` | 230,488 (229,537–237,112) | 72,589 (69,164–78,346) | 183,767 (180,618–196,188) | 78,586 (77,249–85,392) |

All four targets produced the same recorded probe bytes:
`full_1080p`/`full_1440p`/`local_512_*`/`local_*` 217,
`multi_target_local_4k` 203, `local_512_1080p_bayer` 218,
`full_1080p_crop_scan` 89, `multi_target_*_local_4k` 188. Probe equality checks
only the sampled byte, not the full output buffer. The largest recorded relative
standard deviation across the 17 scenarios was 3.9% (native), 14.0% (js),
11.6% (wasm) and 9.7% (wasm-gc); per-scenario runs and quartiles are in the raw
JSONL files.

Charts from the recorded data (generated by `validation/benchmark_figures.py`):
[backend comparison](images/benchmark-backends.svg) ·
[window/target scaling](images/benchmark-scaling.svg) ·
[memory comparison](images/benchmark-memory.svg).

## Optimization record

The optimization commit precomputes the separable angular coordinate arrays
once per column and row using the same `signed_gap` calls and canvas
coordinates as `angular_offsets`, reuses the checked background sRGB/Sample
value for all background pixels instead of re-encoding per pixel, and caches
the background sample in layout rendering. The axis precomputation is skipped
for windows whose area is not much larger than their side lengths, and falls
back to the original per-pixel path if either axis raises so error order and
causes are unchanged. The floating-point operations on every sampled value are
unchanged (same inputs and operations, evaluated once); `moon test --target all`
and the full-frame audit/independent validators confirm identical results
within the same tolerances and exact gray8 bytes. `frame/precompute_wbtest.mbt`
asserts bitwise equality between precomputed and per-pixel axis angles.

Before/after median microseconds (same host, 5 runs, before files are retained):

| Scenario | native | js | wasm | wasm-gc |
|---|---:|---:|---:|---:|
| `full_1080p` | 686,163 → 271,980 (2.52×) | 246,629 → 95,480 (2.58×) | 399,563 → 186,014 (2.15×) | 320,111 → 107,734 (2.97×) |
| `full_1440p` | 1,151,519 → 395,466 (2.91×) | 357,792 → 114,280 (3.13×) | 660,724 → 259,130 (2.55×) | 584,031 → 136,980 (4.26×) |
| `local_512_1080p` | 171,119 → 130,813 (1.31×) | 66,211 → 43,884 (1.51×) | 116,285 → 97,175 (1.20×) | 90,178 → 53,217 (1.69×) |
| `local_512_1440p` | 170,656 → 132,600 (1.29×) | 69,332 → 51,209 (1.35×) | 116,695 → 98,519 (1.18×) | 90,691 → 49,902 (1.82×) |
| `local_512_4k` | 167,585 → 133,457 (1.26×) | 73,200 → 48,315 (1.52×) | 116,372 → 103,948 (1.12×) | 91,598 → 54,621 (1.68×) |
| `multi_target_local_4k` | 428,495 → 235,769 (1.82×) | 182,635 → 71,920 (2.54×) | 303,224 → 226,797 (1.34×) | 218,160 → 94,120 (2.32×) |

Across all 17 scenarios the observed median speedups range from 1.26× to
2.91× (native), 1.35× to 3.13× (js), 1.12× to 2.55× (wasm) and 1.51× to 4.26×
(wasm-gc); every scenario improved on every target. Raw before/after JSONL
files are retained in `validation/results/`.

## Memory and allocation measurements

`examples/memory_probe` renders a scenario for a warm-up plus a timed loop and
prints the scene geometry and theoretical payload; `validation/memory_monitor.py`
samples the process externally (Windows `psutil` working set and kernel
`PeakWorkingSetSize`; Linux `/proc` `VmRSS`/`VmHWM` fallback) at 20 ms; Node
runs additionally preload `validation/node_memory_hook.cjs` to print
`process.memoryUsage()` and `v8.getHeapStatistics()` at exit.
`validation/memory_suite.py` runs the matrix and writes the combined summary
`validation/results/memory_p2_windows.json` with raw monitor JSON per run in
`validation/results/memory/`.

Metric meanings are kept separate:

- **Theoretical buffer payload** = 16 bytes per `Sample` (two f64 values) plus
  1 byte per gray8 pixel = 17 bytes × output pixels, excluding array/object
  headers and allocator overhead. It is a lower-bound calculation, not a
  process measurement.
- **Process peak/RSS** is the OS process working set (`peak_wset` on Windows),
  including runtime startup, allocator retention and runtime overhead. For
  `wasm`/`wasm-gc` this is the `moonrun` host process, **not** the wasm linear
  or GC heap: host working set stayed ~16–20 MiB even for the 33.62 MiB full
  frame payload, so it must not be interpreted as the wasm heap size.
- **JS V8 heap statistics** (`heapTotal`, `heapUsed`, `arrayBuffers`,
  `total_allocated_bytes`, `peak_malloced_memory`) are Node runtime statistics
  for `js` only; they are not RSS and are not available for native/wasm host
  processes. The performance-observer hook observed 0 GC entries during the
  synchronous render loops, so GC counts/durations were not captured; V8 heap
  totals and lifetime allocation bytes are reported instead. Exact allocation
  counts/bytes are not exposed by the current MoonBit native wasm toolchains;
  we record that as a limitation rather than fabricating a number.

Recorded Windows run (after optimization; 20 ms sampling, one warm-up render;
`local_512_1080p` 50 iterations, `full_1080p` 10, `local_1024_1080p` 5,
`multi_target_local_4k` 20, varying 30, retain4 20 with the first four frames
held live; values are MiB = 2²⁰ bytes):

| Scenario | Theoretical payload | native peak | js peak (V8 stats) | wasm host peak | wasm-gc host peak |
|---|---:|---:|---:|---:|---:|
| `local_512_1080p` | 4.25 | 36.0 | 528.5 (heapTotal 348.4; alloc 5.40 GB) | 15.8 | 18.9 |
| `full_1080p` | 33.62 | 51.5 | 587.7 (heapTotal 266.4; alloc 2.62 GB) | 18.9 | 18.9 |
| `local_1024_1080p` | 17.00 | 115.5 | 737.4 (heapTotal 632.9; alloc 2.79 GB) | 18.9 | 18.9 |
| `multi_target_local_4k` | 5.25 | 20.7 | 290.1 (heapTotal 215.1; alloc 4.45 GB) | 18.9 | 18.9 |
| `local_512_1080p_varying` | 4.25 | 35.9 | 528.3 (heapTotal 207.6; alloc 3.39 GB) | 18.9 | 18.9 |
| `local_512_1080p_retain4` | 17.00 (4×4.25) | 141.7 | 646.0 (heapTotal 527.9; alloc 2.29 GB) | 18.9 | 18.9 |

Observations and limits:

- Native `local_512_1080p` peak was 36.0 MiB against a 4.25 MiB payload; across
  50 iterations RSS was stable (first/second-half mean 25.4/25.9 MiB, slope
  0.20 MiB/s). Native uses reference counting rather than tracing GC; no
  unbounded growth was observed in the fixed-parameter run.
- Retaining frames has a measured cost much larger than the payload formula:
  holding one, two, four and four frames for 1, 2, 5 and 10 iterations peaked
  at 35.8, 62.3, 141.4 and 141.6 MiB, i.e. about 26 MiB incremental working set
  per retained 512×512 frame (~6× the 4.25 MiB payload) in this development
  native build. This reflects runtime/array representation and allocator
  behavior, not the 16-byte `Sample` arithmetic alone. `wasm`/`wasm-gc` host
  working set did not reflect this retention, another reason not to read their
  host RSS as wasm heap.
- JS/V8 showed high process peaks and allocations in Node: a single
  `local_512_1080p` render allocated about 105 MB of lifetime V8 bytes
  (`15.72 GB / 150` iterations), and a 150-iteration run peaked at 599 MiB
  process working set (heapTotal 308 MiB at exit; half-run means 501/579 MiB).
  The 50-iteration run peaked at 528.5 MiB. This is Node/V8 host behavior and
  not a browser measurement; no claim is made about browser GC timing.
- `js` V8 heap and `wasm`/`wasm-gc` host RSS are separate metric scopes, and
  the theoretical payload is a separate lower bound; they are intentionally
  not combined into one "memory" number.

## Correctness audit separate from performance

`examples/frame_audit` (supported targets: `native` and `wasm`, where core
`moonbitlang/core/async/fs` is available) renders predefined scenes and
compares every pixel against a binary reference written by
`validation/frame_audit.py` using independent NumPy formulas in
`validation/numpy_gabor.py`. `validation/frame_audit.py` checks 11 cases per
target (about 7.45 million pixel comparisons per target), including:

| Case | Coverage | Pixels | max linear error | max sRGB error | gray8 mismatches |
|---|---|---:|---:|---:|---:|
| `full_1080p_nearest` | 1080p full-frame scan, centered 512 window | 2,073,600 | 1.11e-16 | 2.22e-16 | 0 |
| `full_1080p_oblique_bayer` | 1080p full-frame, oblique 33°/57°, Bayer4 | 2,073,600 | 4.44e-15 | 3.44e-15 | 0 |
| `full_local_1080p_bayer` | full frame + local window vs full crop exact | 2,073,600 | 4.44e-16 | 3.33e-16 | 0 (crop mismatches 0/0) |
| small phase/direction/contrast/boundary cases (5) | 0°/33°/90°/135°, 0°/45°/57°/180°/270°, contrast 0–0.62, window touching top-left and bottom-right edges | 12,513 each; 3,072 zero-contrast | ≤6.66e-16 | ≤5.55e-16 | 0 |
| `layout_full_local_640x480_bayer` | 3 overlapping targets, full layout + local crop exact | 307,200 + 86,400 local | 5.55e-16 | 5.55e-16 | 0 (crop mismatches 0/0) |
| `local_4k_center_nearest` | 4K local 512×512, absolute indexing | 262,144 | 1.11e-16 | 2.22e-16 | 0 |
| `local_4k_edge_bayer` | 4K local 512×512 near bottom-right, non-multiple-of-4 origin (exercises absolute Bayer phase) | 262,144 | 4.27e-14 | 2.85e-14 | 0 |

Tolerance is `1e-12` absolute for linear light and sRGB; gray8 bytes must match
exactly, and the reference reports the minimum distance to a quantization
boundary (required > `1e-12`). Native and wasm produced identical error values
in the recorded run. Negative controls are included and detected:
mutating one reference pixel by `1e-6` (and flipping its byte) raises
`observed max_linear_error=1e-6` with 1 byte mismatch at that pixel; resetting
the Bayer phase to local window indices on the 4K edge case produces 1,721
byte mismatches (linear error unchanged at `4.27e-14`).

Because core `async/fs` supports `native` and `wasm` only, the file-based
full-frame audit package is restricted to those targets. `js` and `wasm-gc`
remain covered by the 139 cross-target tests and by the existing independent
Python pixel pipeline: `moon run examples/generate_stimulus --target T |
python validation/frame.py` reports `Exact gray8 matches: 42461` on all four
targets (recorded under `validation/results/` as
`frame_reference_windows_*.txt`);
`examples/triplet`, `examples/moving` and `examples/crowding_array` also run on
all four targets in CI. The 1080p full-frame file-based audit was not run on
`js`/`wasm-gc`; this is a documented coverage limitation.

## Independent external reference (NumPy) comparison

Method alignment was fixed before measurement (also recorded in
`validation/results/external_numpy_windows_native.json` under `method`):

- **Coordinate system**: flat display, square buffer pixels, image centre
  origin, +x right and +y up; angular coordinate `atan(offset_px / scale)` in
  degrees; `scale = (reference_px/reference_mm) * distance_mm`; display
  85.6 mm / 802 px / 500 mm.
- **Sampling positions**: pixel centres `(column+0.5, row+0.5)`; single-target
  centre is the window centre in canvas coordinates; multi-target placement
  centre is `offset_px(position_deg(x_deg/y_deg))` and must lie in its window.
- **Spatial frequency**: cycles per degree along the carrier direction
  `u = x cos θ + y sin θ`, `v = y cos θ − x sin θ`; frequency applies to `u`.
- **Phase**: additive cosine phase in degrees mod 360:
  `cos(2π · frequency_cpd · u + radians(phase_deg))`.
- **Contrast**: linear modulation `background(1 + contrast · envelope · cos)`
  with background linear light 0.5 and no clipping; multi-target sums
  `contrast · carrier` terms in placement order for covered pixels.
- **Envelope**: `exp(-0.5 ((u/σ_u)² + (v/σ_v)²))`.
- **Photometry**: linear light [0,1] encoded with the piecewise sRGB transfer
  (12.92 L below 0.0031308, otherwise 1.055 L^(1/2.4) − 0.055, white kept).
- **Quantization**: Nearest round half up or 4×4 Bayer threshold
  `(rank + 0.5)/16` using absolute canvas pixel coordinates;
  `floor(255·sRGB + 1 − threshold)`.
- **Boundaries**: single-target window mask returns background outside; local
  windows use canvas coordinates; layout cover masks clipped to output; edge
  and 4K absolute-index cases checked.

Recorded run (NumPy 2.5.5, Python 3.14.5, same host; NumPy worker time is the
median of 5 warm calls to `build_reference_arrays`, including float64 array
allocation, analytic evaluation, sRGB encoding, quantization and temporary
arrays, excluding process startup/file I/O; NumPy process peak includes fresh
Python+NumPy import and is measured by the same monitor):

| Case | NumPy median | NumPy process peak | NumPy payload | MoonBit max linear error | gray8 mismatches |
|---|---:|---:|---:|---:|---:|
| `full_1080p_nearest` | 104.412 ms | 179.6 MiB | 33.62 MiB | 1.11e-16 | 0 |
| `local_4k_edge_bayer` | 25.772 ms | 53.9 MiB | 4.25 MiB | 4.27e-14 | 0 |
| `layout_full_local_640x480_bayer` | 19.940 ms | 57.8 MiB | 4.98 MiB | 5.55e-16 | 0 |

The external package comparison is formula-level / NumPy-array-level only:
PsychoPy and Psychtoolbox were not installed or run (recorded in
`tool_availability`), and no software-level parity or speed-superiority claim
is made. The NumPy and MoonBit timings include different work packaging and
runtimes (vectorized float64 arrays in a warm Python process vs a development
MoonBit build measured inside `@bench`); observed values are reported as an
objective reference point, not a controlled cross-language comparison.

## Reproduce

```bash
# Core and extended benchmark schema/statistics/probes
python3 validation/benchmark_test.py
for target in native js wasm wasm-gc; do
  moon run examples/benchmark --target "$target" --backend "$target" \
    | python3 validation/benchmark.py --backend "$target"
  moon run examples/benchmark --target "$target" --backend "$target" \
    --suite extended --count 5 \
    | python3 validation/benchmark.py --backend "$target" --suite extended --runs 5
done

# Memory/stability suite (needs psutil for Windows; /proc fallback on Linux)
python3 validation/memory_suite.py --build \
  --results-dir validation/results/memory \
  --summary validation/results/memory_p2_windows.json

# Whole-frame independent audit (native and wasm)
results_dir=validation/results
for target in native wasm; do
  python3 validation/frame_audit.py --target "$target" --negative-controls \
    --output "$results_dir/frame_audit_windows_${target}.json"
done

# External NumPy reference baseline
python3 validation/external_numpy_gabor.py --target native \
  --output validation/results/external_numpy_windows_native.json

# All-target existing pixel pipeline
for target in native js wasm wasm-gc; do
  moon run examples/generate_stimulus --target "$target" | python3 validation/frame.py
done

# Regenerate the recorded SVG charts
python3 validation/benchmark_figures.py \
  --results-dir validation/results --prefix benchmark_p2_windows --stage after \
  --memory-summary validation/results/memory_p2_windows.json \
  --images-dir docs/images
```

## Earlier recordings and limits

- Earlier WSL2 Linux core means (2026-12-29, before the axis precomputation
  optimization; retained here as a historical record) were: `full_1080p`
  native 398,780 µs / js 278,071 / wasm 348,421 / wasm-gc 294,367; `full_1440p`
  646,191 / 450,435 / 554,337 / 537,853; `local_512_1080p` 111,546 / 76,872 /
  103,922 / 80,808; `local_512_1440p` 111,312 / 77,782 / 102,488 / 81,764;
  `local_512_4k` 113,146 / 73,142 / 103,633 / 79,831;
  `multi_target_local_4k` 277,726 / 191,825 / 270,265 / 237,691. That run had
  the same seven probe values (217/203) as the core suite. The previous Windows
  P1 record and the full core tables are preserved in history and in the
  `_before.jsonl` raw files; this revision did not re-measure WSL2 Linux.
- Timing is from a development build and includes allocation; no release-mode
  or optimization-level comparison is recorded. The optimization is
  behavior-preserving and does not change the public API or floating-point
  operation order.
- The full-frame scenarios render a full canvas with one 512×512 target
  window; a full-canvas carrier support with σ = 0.2° fails explicit envelope
  underflow checks far from the patch centre, which is expected rejection, not
  a benchmark case. The 1024 px window uses σ = 0.4° for the same reason.
- Peak/average memory for native and wasm is process-level only; exact
  allocation counts/bytes and wasm linear/GC heap sizes were not obtainable
  with this toolchain and are not fabricated. JS GC event counts were not
  captured by the synchronous performance observer; V8 heap statistics and
  lifetime allocation bytes are Node-only observations.
- `moon prove` cannot run on Windows with this toolchain (see
  [Windows native builds](quickstart.md#windows-native-builds)); formal proofs
  remain Linux/WSL/CI work.
- No PsychoPy, Psychtoolbox or other implementation software-level comparison
  has been run; no system-level profiler was installed without approval. The
  NumPy comparison is an independent analytic formula implementation, and no
  superiority claim is made.
