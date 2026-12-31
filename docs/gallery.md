# Rebuild the figures · 从样本重建插图

[English](../README.md) · [简体中文](../README.zh-CN.md) · [方法](methods.md) · [验证](validation.md)

两张图取自 `11faeaf4ce55bccee7a2555382edfe8ab77e2633` 的 native 示例。先核对线性光和掩码，再看图。图像只用于检查合成数据，未测量设备亮度、视觉角度或时延。

Both figures use the native examples at the commit above. Check the linear light values and masks before inspecting the figures. These synthetic data do not measure display luminance, visual angle or latency.

## Gabor

[样本与频谱图](images/gabor.webp)取自 [Gabor 示例](../examples/gabor/main.mbt)与[复指数参考](../validation/gabor.py)。每列上方是一个 129×129 网格，间隔 1/64°。向右为 +x，向上为 +y。载频 2 cpd，σu = 0.5°，σv = 0.25°，背景 0.5，名义对比度 0.4。灰度直接取 `round(255 × L)`，中点取偶，未做 sRGB 编码。

The [Gabor figure](images/gabor.webp) pairs each 129×129 grid from the [example](../examples/gabor/main.mbt) with a spectrum computed by the [validator](../validation/gabor.py). Samples are 1/64° apart, +x right and +y up. All three use 2 cpd, σu = 0.5°, σv = 0.25°, background 0.5 and nominal contrast 0.4. Grey levels use `round(255 × L)` with ties to even, without sRGB encoding.

| 从左到右 / Field | 方向 θ / Direction | 相位 φ / Phase | 中心 L / Centre | 频谱峰值格点 / Peak bins (fx, fy) |
|---|---:|---:|---:|---|
| `x` | 0° | 0° | 0.7 | ±(4, 0) |
| `oblique` | 30° | 60° | 0.6 | ±(3, 2) |
| `y` | 90° | 0° | 0.7 | ±(0, 4) |

下排取 `|FFT₂(L − 0.5)| / 129²`，计算前翻转行序。每轴显示以零频为中心的 17 格，每格 64/129 cpd。三列共用 `inferno` 色标，黑到亮黄对应 0 到 0.02。实值输入的正负频率幅值相等。中列双峰在第一、三象限，理论载频向量 `(√3, 1)` cpd 落在格点之间，不能从最亮一格反推精确方向。`flat` 是零对比度对照，全部 16,641 点恰为 0.5，故省略。

The lower row shows `|FFT₂(L − 0.5)| / 129²` after reversing the input rows. Each axis spans the central 17 bins at 64/129 cpd per bin. All panels use `inferno` from black (0) to pale yellow (0.02). Real input gives equal magnitudes at opposite frequencies. The middle peaks lie in quadrants I and III. The theoretical vector `(√3, 1)` cpd falls between bins, so the brightest bin alone cannot recover the exact angle. The omitted zero-contrast control `flat` returns exactly 0.5 at all 16,641 points.

## README comparison

The [four-panel WebP](images/readme-comparison.webp) uses the native [Gabor example at c2c074c](https://github.com/pu-007/gaborsight-science/blob/c2c074c17ac230c81a52fa0fcb8cfc0e813a9f5c/examples/gabor/main.mbt). Save the [composition script](https://github.com/pu-007/gaborsight-workspace/blob/96359a341ec8d9b730d7beed63885c5cbc075159/tools/readme/make-science-comparison.py) as `/tmp/make-science-comparison.py`. It uses Pillow, Matplotlib and DejaVu Sans. Verify all 66,564 samples before composing the image.

首页四格按左上、右上、左下、右下依次显示 `x`、`y`、`oblique`、`flat`。将上方链接的拼图脚本保存到下列路径。先用复指数参考核对原始样本，再将线性光按 `round(255 × L)` 映射为灰度，以最近邻放大 3 倍。字体和栅格化版本可能影响文字像素。

```sh
moon run examples/gabor --target native > /tmp/gabor.txt
python3 validation/gabor.py < /tmp/gabor.txt
python3 /tmp/make-science-comparison.py /tmp/gabor.txt /tmp/readme-comparison.webp
```

## Tumbling E

[四向图](images/tumbling-e.webp)按[示例](../examples/tumbling_e/main.mbt)顺序排放[验证器](../validation/tumbling_e.py)的四张 320×320 图。每格放大为 64×64 像素，四周各留一格白边。右、下、左、上开口的主干依次在左、上、右、下。逐格核对可发现单看前景总数会漏掉的镜像错误。

The [four masks](images/tumbling-e.webp) follow the [example order](../examples/tumbling_e/main.mbt). Each 320×320 [validation image](../validation/tumbling_e.py) uses 64×64 pixels per cell, with one cell of white margin added on all sides here. The solid stems run along the left, top, right and bottom edges respectively. Comparing each cell catches reflections that preserve the foreground count.

## 在仓库根复现 · Reproduce from the repository root

在同一 Bash 会话中运行。绘图环境如下，依赖仅用于离屏复查。使用新目录保存原始浮点数、截面、完整频谱、误差和掩码。

Run both blocks in the same Bash session. The following versions were used for offscreen inspection. A fresh directory keeps the raw samples, profiles, full spectra, errors and masks separate from the repository.

| MoonBit | Python | NumPy | Matplotlib | Pillow | ImageMagick |
|---|---|---|---|---|---|
| 0.1.20261207 | 3.14.10 | 2.5.5 | 3.11.2 | 13.0.0 | 7.1.2-38 |

```bash
set -eo pipefail
out=$(mktemp -d)
echo "$out"
export MPLBACKEND=Agg MPLCONFIGDIR="$out/mpl"
moon run examples/gabor --target native | python3 validation/gabor.py --images "$out/native"
moon run examples/tumbling_e --target native | python3 validation/tumbling_e.py --images "$out/masks"
```

用 `.npz` 中的幅值着色，沿纵轴从正频率读向负频率。上排、下排分别用最近邻放大 3 倍和 21 倍。最后比较无损压缩前后的 RGB 字节。字体栅格化和压缩器版本可能改变文件大小。

Map `.npz` magnitudes to colour, reading positive vertical frequencies first. Enlarge the upper and lower rows by 3× and 21× using nearest neighbours. Compare decoded RGB bytes before and after lossless compression. Font rasterisation and encoder versions can affect file sizes.

```bash
(
  cd "$out/native"
  python3 -c 'import matplotlib as mpl, numpy as np
for key in ("x", "oblique", "y"):
    m = np.load(key + ".npz")["magnitude"]
    palette = mpl.colormaps["inferno"]
    rgb = palette(m[72:55:-1, 56:73] / 0.02, bytes=True)
    rgb[:, :, :3].tofile(key + ".rgb")'
  font=$(python3 -c 'from matplotlib.font_manager import findfont; print(findfont("DejaVu Sans"))')
  for pair in x:0 oblique:30 y:90; do
    key=${pair%:*}
    angle=${pair#*:}
    magick -background '#101826' -fill white -font "$font" -pointsize 51 \
      -size 387x90 -gravity center label:"θ = $angle°" \
      \( "$key.png" -sample 300% \) \
      \( -depth 8 -size 17x17 "rgb:$key.rgb" -sample 2100% -bordercolor '#000004' -border 15 \) \
      -append -bordercolor '#101826' -border 9 "$key-column.png"
  done
  magick x-column.png oblique-column.png y-column.png +append \
    -bordercolor '#101826' -border 9 -depth 8 -type TrueColor ../gabor.png
  magick ../masks/{Right,Down,Left,Up}-64x.png -bordercolor white -border 64 +append ../tumbling-e.png
  for name in gabor tumbling-e; do
    magick "../$name.png" -depth 8 "rgb:../$name.rgb"
    magick "../$name.png" -strip -define webp:lossless=true -define webp:method=6 "../$name.webp"
    magick "../$name.webp" -depth 8 rgb:- | cmp - "../$name.rgb"
  done
)
```

| 图 / Figure | px | RGB (bytes) | PNG (bytes) | WebP (bytes) |
|---|---:|---:|---:|---:|
| Gabor | 1233×900 | 3,329,100 | 30,352 | 15,726 |
| Tumbling E | 1792×448 | 2,408,448 | 764 | 130 |

## 矢量示意图版 · Vector Schematic Plates

[Science eb4e1d139105bd9a44e5cb1c2fec2a01187f93f5](https://github.com/pu-007/gaborsight-science/tree/eb4e1d139105bd9a44e5cb1c2fec2a01187f93f5) supplies the formulas and API conventions. Use the script alongside this page for the synthetic scenarios. 五张图以该提交的公式和接口为依据，合成情景与本页同版脚本一同维护。

以下五张矢量 SVG 图版仅使用 Python 3.10+ 标准库由 [`validation/figures.py`](../validation/figures.py) 确定性重建，配色采用色盲友好调色板并配合线型与形状标记：

The five vector SVG plates below are rebuilt deterministically with the Python 3.10+ standard library via [`validation/figures.py`](../validation/figures.py), using a colorblind-safe palette paired with distinct line styles and markers:

```bash
python3 validation/figures.py
```

| 图版 / Plate | 文件 / File | 主题 / Subject |
|---|---|---|
| Screen Geometry | [`images/screen-geometry.svg`](images/screen-geometry.svg) | Flat-screen scale `S = ρD`, centered vs. off-axis angles, CSS-to-buffer px, axial Nyquist |
| sRGB & Quantization | [`images/srgb-quantization.svg`](images/srgb-quantization.svg) | Linear `round(255L)` vs. sRGB `gray8` (`0.5 → 128 vs 188`, `0.7 → 218`), 4×4 Bayer ranks |
| 2IFC Timeline (planned) | [`images/two-interval-timeline.svg`](images/two-interval-timeline.svg) | Planned schedule vs. software `rAF` callbacks vs. unverified physical emission |
| Staircase Trajectory | [`images/staircase-trajectory.svg`](images/staircase-trajectory.svg) | `Streak::respond` trace + `Session`/`Session::estimate` audit fields and explicit failure reasons (schematic) |
| Flanker Spacing & E Mask | [`images/flanker-spacing.svg`](images/flanker-spacing.svg) | `Wavelengths(3) = 0.5°` vs. `Sigmas(3) = 2.1°` at `6 cpd, σ = 0.7°` + 5×5 `Opening::Right` |

## Staircase robustness

[Panel A](images/staircase-robustness.svg) rounds 199/200 to 100% (exactly 99.5%). Panel B uses the same one-based x coordinate for ticks and data points. The [independent replay](../validation/staircase_robustness.py) checks 32 ensembles and 114 trajectory rows. The [SVG test](../validation/staircase_robustness_figure_test.py) checks the generated and committed coordinates.

A 图最右柱按整数显示百分比，199/200 的准确值为 99.5%。B 图刻度和折线共用从 1 开始的试次坐标。用下列命令复算并比较图源。

```sh
moon run examples/staircase_robustness --target js > /tmp/robustness.out
python3 validation/staircase_robustness.py < /tmp/robustness.out
python3 validation/staircase_robustness_figure.py /tmp/robustness.out /tmp/robustness.svg
cmp /tmp/robustness.svg docs/images/staircase-robustness.svg
python3 validation/staircase_robustness_figure_test.py
```

## Tutorial figures

Every tutorial figure below is produced from deterministic synthetic data or
exact example output. No AI-drawn plot replaces scientific data. Commands
assume the repository root of this source checkout and Bash with
`set -o pipefail`; `python3` on Linux/macOS can be replaced by `python` on
Windows. The independent validators listed with each source check the
numbers; the figure scripts only draw them.

| Figure / file | Source data | Key parameters | Rebuild command |
|---|---|---|---|
| Weibull curves [`images/weibull-curves.svg`](images/weibull-curves.svg) | [`examples/weibull_curves`](../examples/weibull_curves/main.mbt) | 5 curves, `T=0.4`; `β` 1.2/2/4, `γ` 0.25/0.5, `δ` 0.02/0.1; 101 levels | `moon run examples/weibull_curves --target js \| python3 validation/weibull_curves_figure.py > docs/images/weibull-curves.svg` |
| Constant stimuli [`images/constant-stimuli.svg`](images/constant-stimuli.svg) | [`examples/constant_stimuli`](../examples/constant_stimuli/main.mbt) | 8 levels × 20 trials, seed 2025, truth `T=0.4, β=2`, fixed `γ=0.5, δ=0.02`; Wilson 95% intervals computed by the figure script | `moon run examples/constant_stimuli --target js \| python3 validation/constant_stimuli_figure.py > docs/images/constant-stimuli.svg` |
| Likelihood diagnostics [`images/likelihood-diagnostics.svg`](images/likelihood-diagnostics.svg) | [`examples/likelihood_diagnostics`](../examples/likelihood_diagnostics/main.mbt) | 8 levels × 20 trials, seed 4242; 24 bootstrap refits seeded 5001–5024; profile grid 0.15–0.65 step 0.005 | `moon run examples/likelihood_diagnostics --target js \| python3 validation/likelihood_diagnostics_figure.py > docs/images/likelihood-diagnostics.svg` |
| Interleaved conditions [`images/interleaved-design.svg`](images/interleaved-design.svg) | [`examples/interleaved_conditions`](../examples/interleaved_conditions/main.mbt) | 3 conditions `A/B/C` targets 0.25/0.40/0.65, seeds 1001/2002/3003 and 101/202/303; 44 global trials | `moon run examples/interleaved_conditions --target js \| python3 validation/interleaved_conditions_figure.py > docs/images/interleaved-design.svg` |
| Sampling & aliasing [`images/sampling-aliasing.svg`](images/sampling-aliasing.svg) | [`examples/sampling_limits`](../examples/sampling_limits/main.mbt) + analytic panel B in `validation/sampling_figure.py` | display 85.60 mm / 428 px / 500 mm (`S=2500 px`); 9 point probes; centered/off-axis windows ±256 and 1000–1256 px; alias illustration 0.8 cycles/sample sampled at 1/px | `moon run examples/sampling_limits --target js \| python3 validation/sampling_figure.py > docs/images/sampling-aliasing.svg` |
| Synthetic CSF [`images/csf-synthetic.svg`](images/csf-synthetic.svg) | [`examples/multi_frequency`](../examples/multi_frequency/main.mbt) | synthetic teaching thresholds `[0.018,0.008,0.005,0.009,0.022,0.06]` at 1/2/4/8/16/24 cpd; centered Nyquist 21.8166 cpd | `moon run examples/multi_frequency --target js \| python3 validation/csf_figure.py > docs/images/csf-synthetic.svg` |
| Staircase config matrix [`images/staircase-config-matrix.svg`](images/staircase-config-matrix.svg) | existing [`examples/staircase_robustness`](../examples/staircase_robustness/main.mbt) output (reused; no new measurements) | 8 curves × 4 configs × 200 seeds; baseline target 0.3891 at 79.37% | `moon run examples/staircase_robustness --target js \| python3 validation/staircase_matrix_figure.py > docs/images/staircase-config-matrix.svg` |
| Crowding array [`images/crowding-array.webp`](images/crowding-array.webp) | [`examples/crowding_array`](../examples/crowding_array/main.mbt) | case `right_05`: 5×5 E array, right opening, contrast 0.5, letter 0.75°, gap_ratio 1.7; exact 257×257 gray8 buffers | `moon run examples/crowding_array --target js \| python3 validation/crowding_figure.py --output docs/images/crowding-array.webp` |
| Proof scope schematic [`images/proof-scope.svg`](images/proof-scope.svg) | [docs/proof.md](proof.md) scope at baseline `ddcf32b` | default model counts frame 18, staircase 2, two_interval 2 (recorded, not re-run on Windows) | `python3 validation/proof_scope_figure.py docs/images/proof-scope.svg` |

The SVG figures declare `<title>` and `<desc>` for assistive text; the
markdown image lines carry matching alternative text. The crowding WebP
is a lossless render of actual example buffers (Pillow + Matplotlib needed
for `crowding_figure.py`); all others use Python standard-library SVG
generation. Independent data checks are in `validation/*_curves.py`,
`constant_stimuli.py`, `likelihood_diagnostics.py`,
`interleaved_conditions.py`, `sampling_limits.py` and `multi_frequency.py`.

## Two-interval replay output · 两时段重放输出

The SVG renders the three rows printed by the seed-1 example. They show the pending plan's before and after states for the draw and retry, followed by the next trial. The host's committed cursor is checked separately by the in-memory example. [Replay SVG file](images/two-interval-replay.svg) · [Example source](../examples/two_interval/main.mbt) · [In-memory commit](../two_interval/commit.mbt.md)

SVG 取自种子 1 的示例输出。前两行显示抽取和重试时同一待用计划的前后状态，第三行是下一题。宿主何时提交游标见[中文流程与可执行示例](zh-CN/user-guide.md#只提交有效应答)。

```sh
moonx validation/two_interval_figure.mbtx > docs/images/two-interval-replay.svg
```
