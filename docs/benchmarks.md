# Performance and Benchmarks

[Home](../README.md) · [Docs Index](README.md) · [Methods & Validation](methods-and-validation.md)

This page records a repeatable host benchmark of Gabor frame generation. It
measures work inside the Science library with `moonbitlang/core/bench`; it is
not a claim about browser presentation, physical display timing or another
implementation. Timing changes with CPU, compiler mode, runtime and host load.

## Scenarios and method

`examples/benchmark/main.mbt` uses the same display (`reference_mm=85.6`,
`reference_px=802`, `distance_mm=500`), linear background `0.5`, nearest
quantization, and one 6 cpd target with `sigma_u = sigma_v = 0.2°`, direction
and phase `0°`, contrast `0.4`. Each scenario renders once to record a
deterministic probe byte, then calls `@bench.single_bench(count=5)`. The
core benchmark calibrates and batches iterations toward 100 ms, reports
microseconds per call (`mean`, `median`, standard deviation, min/max) and
prints one JSON object per scenario. The probe must equal the direct render
and is checked independently by `validation/benchmark.py`. Each record declares its `backend`; the validator checks the declared scenario set and backend, duplicate or missing records, finite numeric types, positive run counts, quartiles/median/IQR, sample variance/std-dev/percentage consistency, sample sum/mean, median absolute deviation percentage and the deterministic probe byte. `validation/benchmark_test.py` exercises valid records plus single-field corruptions (string or boolean `variance`, non-finite numbers, negative variance, inconsistent statistics, duplicates, missing scenarios and mismatched backends), and CI runs both the validator tests and all four targets. Schema/statistics validation, sampled-pixel probe equality, whole-frame pixel equality and timing performance are separate claims; passing this validator does not prove any of the others.

| Scenario | Render call and canvas | Output pixels |
|---|---|---:|
| `full_1080p` | `generate_stimulus` 1920×1080, 512×512 target window | 2,073,600 |
| `full_1440p` | `generate_stimulus` 2560×1440, 512×512 target window | 3,686,400 |
| `local_512_1080p` | `generate_local_stimulus` 512×512 window on 1920×1080 canvas | 262,144 |
| `local_512_1440p` | same window on 2560×1440 canvas | 262,144 |
| `local_512_4k` | same window on 3840×2160 canvas | 262,144 |
| `multi_target_local_4k` | `generate_local_layout`, 3 targets, 632×512 window on 3840×2160 canvas | 323,584 |

A 3840×2160 full frame exceeds the documented 4,194,304-pixel output limit,
so 4K is measured through the local window path. Full-frame scenarios still
allocate the whole canvas; local scenarios allocate only the requested window.

## Recorded run

Recorded 2026-12-29 in WSL2 Linux (`6.18.58.1-microsoft-standard-WSL2`,
x86_64), Intel Core Ultra 7 255HX with 20 logical CPUs and 15 GiB visible RAM,
MoonBit `0.1.20261218`, `moonc v1.0.0-rc3+59b6157b9`, using the default
`moon run` development build. Values are mean microseconds per render with
relative standard deviation in parentheses; 5 reported runs per scenario.
Reproduce with:

```bash
for target in native js wasm wasm-gc; do
  moon run examples/benchmark --target "$target" --backend "$target" | python3 validation/benchmark.py --backend "$target"
done
```

| Scenario | native | js | wasm | wasm-gc |
|---|---:|---:|---:|---:|
| `full_1080p` | 398,780 µs (0.8%) | 278,071 µs (7.7%) | 348,421 µs (3.0%) | 294,367 µs (11.5%) |
| `full_1440p` | 646,191 µs (1.1%) | 450,435 µs (20.1%) | 554,337 µs (1.6%) | 537,853 µs (11.2%) |
| `local_512_1080p` | 111,546 µs (1.1%) | 76,872 µs (10.8%) | 103,922 µs (4.8%) | 80,808 µs (1.3%) |
| `local_512_1440p` | 111,312 µs (1.1%) | 77,782 µs (16.4%) | 102,488 µs (2.8%) | 81,764 µs (4.7%) |
| `local_512_4k` | 113,146 µs (2.0%) | 73,142 µs (2.3%) | 103,633 µs (1.5%) | 79,831 µs (6.0%) |
| `multi_target_local_4k` | 277,726 µs (1.5%) | 191,825 µs (6.3%) | 270,265 µs (2.1%) | 237,691 µs (2.5%) |

All four targets produced the same probe byte: `217` for the single-target
scenarios and `203` for the multi-target composite. Probe equality checks the
sampled byte only, not the full output buffer.

### Windows

Recorded 2026-12-29 on the same machine under Windows, with MSVC `14.52.37025`
(Visual Studio Build Tools 2026 `18.13.2`) and Windows SDK `10.0.26100.0` for
`native`, Node.js `v26.15.1` for `js`, and the same MoonBit toolchain and
development build for all four targets. Run from a Developer Command Prompt
(`vcvars64.bat` loaded):

```bat
for %t in (native js wasm wasm-gc) do @moon run examples/benchmark --target %t --backend %t | python validation/benchmark.py --backend %t
```

| Scenario | native (Windows) | js (Windows) | wasm (Windows) | wasm-gc (Windows) |
|---|---:|---:|---:|---:|
| `full_1080p` | 686,800 µs (1.2%) | 247,721 µs (8.4%) | 361,318 µs (1.8%) | 319,037 µs (7.0%) |
| `full_1440p` | 1,150,816 µs (0.6%) | 388,188 µs (7.6%) | 602,301 µs (0.7%) | 544,944 µs (12.4%) |
| `local_512_1080p` | 163,790 µs (1.9%) | 65,486 µs (7.1%) | 111,233 µs (1.7%) | 76,434 µs (5.5%) |
| `local_512_1440p` | 163,389 µs (1.5%) | 64,034 µs (6.0%) | 111,556 µs (3.9%) | 99,795 µs (20.3%) |
| `local_512_4k` | 162,251 µs (1.8%) | 63,765 µs (8.9%) | 104,257 µs (2.8%) | 93,432 µs (4.9%) |
| `multi_target_local_4k` | 396,476 µs (0.6%) | 170,854 µs (5.7%) | 275,445 µs (2.7%) | 227,894 µs (2.6%) |

All four targets produced the same probe bytes as the Linux run (`217`
single-target, `203` multi-target). Windows native means are about 1.4–1.8× the
WSL2 Linux native means above; Windows `js` means are lower than the WSL2 Linux
`js` means (for example 247,721 µs vs 278,071 µs on `full_1080p`); `wasm` is
within about 10% of the Linux values and `wasm-gc` varies from -5% to +22%.
The OS, runtime and host load differ, so these are observations rather than a
controlled comparison.

## Limits and unmeasured items

- Timing is from a development build and includes allocation; no release-mode
  or optimization-level comparison is recorded.
- The full-frame scenarios render a full canvas with one 512×512 target
  window. A full-canvas carrier support with σ = 0.2° fails explicit envelope
  underflow checks far from the patch center; that is expected rejection, not
  a benchmark case.
- Peak/average memory or allocation counts were not measured.
- Windows is recorded above for all four targets on 2026-12-29; `moon prove`
  cannot run on Windows with this toolchain (see
  [Windows native builds](quickstart.md#windows-native-builds)).
- No comparison with PsychoPy, Psychtoolbox or other implementations has been
  run. Results must not be used to claim superiority over them.
