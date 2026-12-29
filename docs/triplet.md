# Render a Three-Gabor Detection Trial

[简体中文](zh-CN/triplet.md) · [User Guide](user-guide.md) · [API Reference](api-reference.md#multi-gabor-layout) · [Examples](examples.md) · [Lateral masking limits](lateral-masking.md)

In a two-interval detection trial, show two flankers in both intervals. Add a center target in exactly one interval. The participant chooses the interval with the center. Use the same two prepared layouts in either order, chosen by `Plan::target_flags()`. Retrying a trial uses the saved plan and stimulus parameters. [Workspace protocol](https://github.com/pu-007/gaborsight-workspace/blob/1ddb040650ab76488f2f9b6fac11097d0ed35d24/docs/project/training.md#三图的两个协议) · [Lab handoff](https://github.com/pu-007/gaborsight-lab/blob/dc345dfda32f26063424a73ea7831f2a76aafedf/docs/three-target.md)

## Render the two intervals

1. Resolve a positive center-to-one-flanker distance with `Spacing::degrees`. Use the carrier frequency associated with λ and the Gaussian standard deviation along the layout axis for σ. For the horizontal synthetic case, direction 0° aligns the carrier's u axis with the layout. At 6 cpd and σu = 0.2°, `Sigmas(3)` resolves to 0.6° and `Wavelengths(3)` to 0.5°. The full flank-to-flank spans are 1.2° and 1.0°.
2. Build three `PlacedTarget` records with angular centers `(-d, 0)`, `(0, 0)` and `(+d, 0)`. Each record has its own carrier and integer sampling rectangle. Choose the rectangle explicitly and keep the center in its interior. The renderer samples the Gaussian inside the rectangle and cuts it off at its edges. It rejects a rectangle crossing the canvas edge. The example rounds the support placement to pixels and retains the requested angular center at subpixel precision. Its supports, carrier parameters and horizontal axis are synthetic inputs.
3. Call `generate_local_layout` twice with the same background, canvas, output rectangle and mode, once with `[left, right]` and once with `[left, right, center]`. For the matched unflanked control use `[center]` and an empty layout. Both render functions allow overlapping supports.
4. For a complete stimulus, choose an output rectangle covering all supports. Fill its exterior with `LocalFrame.background_srgb` quantized in the same mode, then paste `LocalFrame.pixels.gray8` at `LocalFrame.window`. With `Nearest`, background 0.5 maps to 188. For `Bayer4`, quantize exterior pixels at their global column and row. Prepare both buffers before beginning presentation. For replay, retain both layouts, original spacing and resolved degrees, axis, calibration, quantization, and interval plan alongside the host's protocol and attempt record.

| Protocol | Change between trials | Invariant |
| --- | --- | --- |
| Fixed spacing, vary center contrast | Center contrast 0.4 → 0.6 in `wide_first` → `strong_first` | The flankers-only frame is byte-identical. The center's location, frequency, envelope, phase and direction stay fixed. |
| Fixed contrasts, vary spacing | Both flankers move symmetrically from ±0.6° to ±0.5° in `wide_first` → `close_first` | All three contrast values and other carrier parameters stay fixed. The center's contribution at every pixel stays fixed. |

Use distinct protocol IDs, staircase state and result units. Science provides spatial rendering and the existing order plan. Lab owns timing, preparation of both intervals as a trial, validity, response handling, replay records and estimation policy.

## Pixel checks

`generate_layout` and `generate_local_layout` evaluate a pixel center at `(column + 0.5, row + 0.5)` in the full buffer. On each screen axis, take the signed difference between the sample and stimulus-center ray angles. For contributors inside their supports, sum the signed Gaussian-carrier modulations in linear light, `L = L0 · (1 + Σ Ci gi)`. Check the composite range before one sRGB encoding and one quantization. Reject negative light, excess white, and positive light that rounds to black. The ordinary overlap sum uses binary64 in input order with an exact check and rounding near gamut endpoints. An overlapping output pixel may change when the target is added while the flanker terms stay identical.

Run from the repository root with Bash.

~~~sh
set -o pipefail
for target in native js wasm wasm-gc; do
  moon run examples/triplet --target "$target" | python3 validation/triplet.py
done
moon test frame --filter 'Lab 4K locked*' --target all --deny-warn
~~~

The [MoonBit example](../examples/triplet/main.mbt) contains the calls for both protocols and dumps full and local linear samples, sRGB values and bytes. The [independent reference](../validation/triplet.py) uses the flat-display ray equation, complex exponentials and `fsum` for each pixel, then resolves the sRGB code with a rational quantization threshold. It checks 226,367 exact bytes per backend with tolerance `1e-12` for each pre-quantization sample. At row 40, column 90 the wide conditions give center-absent 188, present 218, and stronger 231. The single-target and empty controls give 218 and 188. The swapped trials' full outputs are identical in reverse order. The crop matches the full frame exactly, while resetting the Bayer phase and shifting its column by one change 1,840 and 4,431 bytes respectively.

![Two grayscale interval frames with identical flankers and a center grating in the second interval. Carriers use 6 cpd, direction 0° along the horizontal layout axis (u along +x), and phase 0° in both intervals. The line plots compare row 40 linear-light samples against an independent reference.](images/triplet-diagnostics.webp)

The figure uses carrier direction 0° and phase 0°, matching `carrier` in the example. The flanker peaks sit near columns 64 and 116. The second interval adds a peak near column 90 and changes the overlapping modulation between those locations. The plotted sample and reference traces coincide at this scale. To inspect the exact bytes and lossless PNGs, use `moon run examples/triplet | python3 validation/triplet.py --images OUTPUT` with Pillow and Matplotlib installed. Each full frame produces a row-major `.gray8` file and its 181×81 PNG. The diagnostic PNG includes the center-row profiles. The checked-in diagnostic WebP decodes to the same pixels as that PNG.

### 4K Lab fixture and package scope

The [4K test](../frame/layout_test.mbt) uses the Lab calibration of 85.6 mm, 802 buffer px and 500 mm on a 3840×2160 canvas, with a 512×512 output starting at (1664, 824). The fixture uses 127×127 supports, σu = σv = 0.2°, flanker contrast 0.2 and center contrast 0.4 or 0.6. At global row 1079, column 1919, nearest codes for wide flanker-only, wide target-present, wide stronger, close flanker-only and close target-present are `187, 217, 230, 189, 218`. The output has 262,144 bytes. Quantized background outside the supports is 188. A full 4K allocation exceeds the 4,194,304-pixel limit. A 2×2 local output also passes with the earlier 218-per-pixel single-target input.

The layout API and example are included in version `0.2.0`. Version `0.1.0` provided only the single-target APIs used by Lab and lacked the layout symbols. For source integration, archive the intended Lab and Science SHAs to temporary sibling directories, and write a local `moon.work` with those two members. Keep Lab's version constraint and confirm that `moon tree` resolves Science to the local member. Import `frame`, build two `LocalFrame` buffers through the layout example's call pattern, and check JS under `--deny-warn`. Verify the registry-only single-target build separately. Browser timing, physical luminance, human detection, retries, session transitions and threshold estimates need their own evidence.

### Baseline counterexamples

At Science `0b9924071357c73d8d44bb3274f80f2dfb5fb084`, render a 101×9 canvas with a 9×9 window at (46, 0), calibration 85.6 mm / 428 px at 500 mm, a 2 cpd target with sigmas (0.25°, 0.5°), zero phase and direction, contrast 0.4, linear background 0.5 and `Nearest`. The center at (row 4, column 50) reads 218. The candidate flankers at columns 28 and 72 read 188. The initial strict native test failed at the first flanker with `188 != 218`. Separately, sending `[target, target]` to `generate_local_stimulus` with Lab's 4K settings fails JS type checking with `[4014] Array[Target]` where `Target` is required. This is the same missing layout capability in the published package. [Lab's minimal external caller](https://github.com/pu-007/gaborsight-lab/blob/dc345dfda32f26063424a73ea7831f2a76aafedf/docs/three-target.md#最小合成用例)
