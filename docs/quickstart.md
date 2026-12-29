# Quickstart

[Home](../README.md) · [Docs Index](README.md) · [简体中文](zh-CN/quickstart.md) · [Next: User Guide →](user-guide.md)

This guide takes you from a clean checkout to your first verified Gabor frame and numerical cross-checks.

## 1. Prerequisites & Verified Versions

- [MoonBit](https://www.moonbitlang.com/download) — verified with `moon 0.1.20261218` and `moonc v1.0.0-rc3`
- A C compiler (for `--target native`) and Node.js (for `--target js`)
- Python 3.10+ standard library (for independent numerical cross-checks)
- Optional: Z3 `4.15.4` (`z3-solver==4.15.4.0`) on Linux for formal proofs, and `numpy`, `matplotlib`, `Pillow` only if you want to regenerate raster PNG diagnostics

Use Git and Bash for the steps below. The source version in `moon.mod` is `0.6.0` (development candidate on `main`; the latest published package is still `0.5.0`).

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

On Windows, the `native` backend requires an MSVC toolchain (Visual Studio Build Tools with `cl.exe`, `link.exe` and a Windows SDK). MinGW `gcc` or LLVM `clang` alone is not sufficient: `moon run --target native` reports `Currently only MSVC is supported on Windows` until the MSVC environment is available. Verify with `where cl` from a Developer Command Prompt and run `moon test --target native --deny-warn` there; JavaScript, Wasm and Wasm GC targets do not require MSVC (`moon test --target js --deny-warn`). On 2026-12-29 the Windows workspace had MinGW `gcc` and LLVM `clang` but no MSVC `vswhere`, `cl.exe` or `link.exe`, so Windows native verification remained unrun rather than passed.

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

In the first scene, `center` (a 5×5 buffer-pixel frame, 2 cpd Gabor, 0° direction, 0° phase, nominal contrast `0.4`, linear background `0.5`, `Nearest` quantization):

- Zero-based row `2`, column `2` has row-major index `2 × 5 + 2 = 12`.
- Relative linear light at index `12` is `0.5 × (1 + 0.4) = 0.7`.
- Encoding `0.7` once to sRGB gives `~0.854306`; `Nearest` quantization yields 8-bit gray code **`218`**.
- The flat background (`contrast = 0`, linear light `0.5`) encodes to `~0.735357` and quantizes to **`188`** (whereas direct linear scaling `round(255 × 0.5)` would give `128`).

![Oblique Gabor patch right of center on a gray background, encoded with Bayer4](../frame/images/oblique.webp)

*Actual 8-bit `gray8` output of `oblique` (240×176 px, `Bayer4`). [Full-size lossless WebP (240×176 px)](../frame/images/oblique.webp) · [Frame diagnostics](../frame/README.mbt.md)*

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
