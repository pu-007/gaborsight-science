# Quickstart

[Home](../README.md) · [Docs Index](README.md) · [简体中文](zh-CN/quickstart.md) · [Next: User Guide →](user-guide.md)

This guide takes you from a clean checkout to your first verified Gabor frame and numerical cross-checks.

## 1. Prerequisites & Verified Versions

- [MoonBit](https://www.moonbitlang.com/download) — verified with `moon 0.1.20261218` and `moonc v1.0.0-rc3`
- A C compiler (for `--target native`; on Windows this must be an MSVC toolchain, see [Windows native builds](#windows-native-builds)) and Node.js (for `--target js`)
- Python 3.10+ standard library (for independent numerical cross-checks)
- Optional: Z3 `4.15.4` (`z3-solver==4.15.4.0`) on Linux for formal proofs, and `numpy`, `matplotlib`, `Pillow` only if you want to regenerate raster PNG diagnostics

| Environment | Status in this project |
|---|---|
| Linux / WSL | Verified with RC3: four targets, proofs, independent Python references, and CI |
| Windows x64 | Verified native build and 139 tests with MSVC `14.52`/Windows SDK `10.0.26100.0`; JS/Wasm/Wasm GC runs also recorded. `moon prove` is Linux/WSL-only here because the Windows harness reports a `mkdir` anomaly before goals. |
| macOS | Not verified in this project. No pass is claimed; use the Linux/WSL commands as a starting point and report the actual result. |

Use Git and Bash for the source instructions in section 2. In a separate module, install [Mooncakes 0.6.1](https://mooncakes.io/docs/pu-007/gaborsight-science@0.6.1) with the following command.

```sh
moon add pu-007/gaborsight-science@0.6.1
```

The [README example](../README.md#install-and-first-result) also works with the published `0.6.0`, which introduced `photometry.contrast_sensitivity`. A threshold of 0.5 returns 2. With `0.5.0` the same call fails to compile with `E4021`.

## 2. Clone and Verify the Toolchain

Clone into a fresh directory, then run the checks from the root containing `moon.mod`.

```bash
git clone https://github.com/pu-007/gaborsight-science.git
cd gaborsight-science
moon version --all
moon check --target all --deny-warn
moon test --target all --deny-warn
```

All four backends (`native`, `js`, `wasm`, `wasm-gc`) share the same black-box tests and executable `.mbt.md` checks.

### Windows native builds

On Windows, the `native` backend requires an MSVC toolchain (Visual Studio Build Tools with `cl.exe`, `link.exe` and a Windows SDK). MinGW `gcc` or LLVM `clang` alone is not sufficient: `moon run --target native` reports `Currently only MSVC is supported on Windows` until the MSVC environment is loaded. Open a Developer Command Prompt, or run `call "<Visual Studio>\VC\Auxiliary\Build\vcvars64.bat"` in the same `cmd` session before `moon`; `where cl.exe` and `where link.exe` must resolve. Then run:

```bat
moon build --target native
moon test --target native --deny-warn
```

JavaScript, Wasm and Wasm GC targets do not require MSVC (`moon test --target js --deny-warn`). Verified on 2026-12-30 with Visual Studio Build Tools 2026 `18.13.2`, MSVC `14.52.37025` (x64) and Windows SDK `10.0.26100.0`: `moon fmt --check`, `moon check --deny-warn`, `moon build --target native` and `moon test --target native --deny-warn` passed (139 tests); `examples/generate_stimulus` matched the 42,461-byte frame reference and `examples/spacing` printed the expected four bearings. The earlier 2026-12-29 Windows run also checked all example validation pipelines (`frame`, `geometry`, `gabor`, `photometry`, `quantization`, `spacing`, `tumbling_e`, `two_interval`, `contrast_pair`, `triplet`, `crowding`, `moving_gabor`, `staircase_session`, `psychometric`, `benchmark`). `moon prove` does not run on Windows with this toolchain: it stops with the harness anomaly `Unix.Unix_error(Unix.EINVAL, "mkdir", "\\\\?")` before attempting a goal, so proofs stay a Linux/WSL step (`z3-solver==4.15.4.0`).

## 3. Generate and Verify Your First Frame

```bash
set -o pipefail
moon run examples/generate_stimulus --target native | python3 validation/frame.py
```

### Expected Output

The validator checks all seven synthetic scenes (`center`, `flat`, `dither`, `near_half`, `rank_tie`, `small`, `oblique`) pixel by pixel against an independent Python reference and finishes with:

```text
Exact gray8 matches: 42461
```

To see the raw output, replace `| python3` with `| tee frame.txt | python3` in the command above. In `frame.txt`, compare the rows starting with `2 2` in the first two scenes, `center` and `flat`. The columns are row, column, relative linear light, encoded sRGB and the 8-bit gray code.

The [frame example](../examples/generate_stimulus/main.mbt) uses 5×5 buffer pixels for each scene in this pair. Both use 2 cycles per degree (cpd), direction and phase 0°, σu = 0.25°, σv = 0.5°, a linear background of 0.5 and `Nearest` quantization. The nominal contrast is 0.4 for `center` and 0 for `flat`.

- Zero-based row `2`, column `2` has row-major index `2 × 5 + 2 = 12`.
- In `center`, relative linear light at index `12` is `0.5 × (1 + 0.4) = 0.7`.
- Encoding `0.7` once to sRGB gives `~0.854306`; `Nearest` quantization yields 8-bit gray code **`218`**.
- The flat background (`contrast = 0`, linear light `0.5`) encodes to `~0.735357` and quantizes to **`188`** (whereas direct linear scaling `round(255 × 0.5)` would give `128`).

![Oblique Gabor patch right of center on a gray background, encoded with Bayer4](../frame/images/oblique.webp)

*The image shows the seventh scene, `oblique`, from the [native example at `1a518e6`](https://github.com/pu-007/gaborsight-science/blob/1a518e6f68e2abc4984459f72b05a9c89c8a3273/examples/generate_stimulus/main.mbt). The 240×176 buffer uses a 4.5 cpd carrier at 33°, phase 57°, σu = 0.24°, σv = 0.33° and contrast 0.82. `Bayer4` dithering gives background codes 187 and 188. [Lossless WebP](../frame/images/oblique.webp) · [Frame diagnostics](../frame/README.mbt.md#从斜纹读出方向和截面)*

To save the frame, run these commands in a Python virtual environment. Look for the 42,240-byte `oblique.gray8`, its lossless `oblique.png` and the row 81 profile (zero-based) in `diagnostics.png`.

```bash
python3 -m pip install Pillow numpy matplotlib
out=$(mktemp -d)
moon run examples/generate_stimulus --target native |
  python3 validation/frame.py --images "$out"
ls -l "$out"
```

## 4. Check Spacing Units and Other Examples

```bash
moon run examples/spacing
moon run examples/geometry
```

The second line of `examples/spacing` must print:

```text
3 wavelengths at 6 cpd = 0.5 deg
```

Mistaking 3 wavelengths (`3λ = 0.5°`) for 3 Gaussian standard deviations (`3σ = 2.1°` when `σ = 0.7°`) changes the stimulus spacing by a factor of `4.2`.

## Next Steps

- Follow the [User Guide](user-guide.md) from display geometry to a local frame and a single-trial plan with an in-memory response commit.
- Look up exact signatures and error types in the [API Reference](api-reference.md).
- Run all examples and rebuild the scientific plates in the [Examples Gallery](examples.md).
