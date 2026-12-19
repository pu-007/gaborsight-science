# 从单个 Gabor 到灰度缓冲

导入 `pu-007/gaborsight-science/frame`、`pu-007/gaborsight-science/geometry` 和 `pu-007/gaborsight-science/photometry`。`generate_stimulus` 不读设备状态。返回 `width_px`、`height_px`、每点的受检线性光与 sRGB，以及没有文件头、行填充或透明通道的 `Bytes`。索引 `r * width_px + c`，从左上角第 0 行、第 0 列起。

```mbt check
///|
test "中心亮峰" {
  let frame = @frame.generate_stimulus(
    display=@geometry.Display::new(
      reference_mm=100,
      reference_px=850,
      distance_mm=600,
    ),
    width_px=5,
    height_px=5,
    window={ left_px: 0, top_px: 0, width_px: 5, height_px: 5, },
    target={
      frequency_cpd: 2,
      sigma_u_deg: 0.25,
      sigma_v_deg: 0.5,
      direction_deg: 0,
      phase_deg: 0,
      contrast: 0.4,
    },
    background=@photometry.LinearLight::new(0.5),
    mode=Nearest,
  )
  assert_eq(frame.samples[12].linear.value, 0.7)
  assert_eq(frame.gray8[12].to_int(), 218)
}
```

## 哪些点会被采样？

- 帧宽高 `W,H` 是正的 Int32 缓冲像素数。分配前先用除法检查乘积，再限制为 4,194,304 点（仅两个 binary64 值和一个字节的有效数据已达 68 MiB，另有后端对象开销）。分别报 `InvalidSize`、`AreaOverflow` 或 `PixelLimit`。上限不保证宿主有足够内存。
- `Window` 从左上角向右、向下数整像素。左、上为首个有效列、行，右、下为开端点；宽高均为正。先在双精度下计算边界，调用 [check_bounds](../geometry/sampling.mbt) 拒绝越界，不先做可能回绕的整数加法。矩形可贴边。目标中心是两条对边的中点，偶数跨度时在像素之间。窗外为背景，即明确截去无限高斯尾部，不归一化，不对窗内下溢作相同处理。窗口太小可产生可见跳变。
- 两轴分别使用[平面方形像素模型](../docs/geometry.md)。以图中心为原点，向右、向上为正，像素中心为 `(c+0.5−W/2, H/2−r−0.5)`。尺度 `S = distance_mm × reference_px / reference_mm`，单位 px。对像素坐标 `p` 和同轴窗口中心 `q`，偏移角为 `180/π × (atan(p/S) − atan(q/S))`，不是 `180/π × atan((p−q)/S)`。实现用 `Display::separation_deg` 的稳定角差，再按 `p−q` 恢复符号。
- 同一 `Target.frequency_cpd` 构造[载波](../gabor/README.mbt.md)并检查采样。方向为从右逆时针量的频率向量角，而非条纹角。令 `a = left_px − W/2`、`b = H/2 − top_px`。水平方向（模 180° 为 0°）查 x 闭区间 `[a,a+窗口宽]`；垂直方向查 y 闭区间 `[b−窗口高,b]`。其他方向在两轴都查**完整**载频，较投影检查保守，可能拒绝本可通过的斜纹。零对比度也校验。取区间离零最近的 `p`，导数给出的局部阈值为 `π(S²+p²)/(360S)` cpd。以 `Display::nyquist_cpd` 的可表示阈值为准，达到或超过即拒绝，`SamplingX/Y` 保留底层错误及欠采样时的 px/周期。只限制载波，不保证高斯、矩形截断、量化或显示链无混叠。
- 先在线性域取 `L = L0 (1 + Cg)`。每个点（含背景）只[编码](../photometry/README.mbt.md)一次，再按[就近半值进一或 Bayer4](../quantization/README.mbt.md)量化。Bayer 的坐标是整帧 `(c,r)`，原点不随窗口移动。`Geometry`、`Carrier`、`Encoding`、`Quantization` 保留错误来源。白点正调制等越界直接失败，不裁切、不返回部分帧。设备亮度、物理时延、浏览器呈现、刺激叠加和临床用途不在此模型内。

## 反例与复算

`d0e4b6b` 没有此包。先加声明和[黑盒测试](frame_test.mbt)，`moon test frame --deny-warn` 报 `0068` 缺实现，非旧算法算错。上例中心 `g=1`，线性光 `0.5×1.4=0.7`；零对比度全帧 0.5，就近 188，Bayer 交替 188/187。[轴向测试](sampling_test.mbt) 在 `[5,10]` px 及其镜像取几何阈值的 binary64 前驱、等号、后继，要求通过、拒绝、拒绝。

[示例](../examples/generate_stimulus/main.mbt)逐帧输出参数和 `row column linear srgb gray8`。独立 [Python 对照](../validation/frame.py) 固定七组参数，逐点用 `atan2` 角差、复数旋转和复指数求线性场，分段传递函数求 sRGB。两者预设绝对差均不超过 `1e−12`：普通算例中角坐标约 1°、相位量级数十弧度，为双精度几何、投影和超越函数的舍入留余量，不推广到极端输入。零对比度线性值必须精确。普通样例用独立 sRGB 比较字节，所有样例还从实际 binary64 sRGB 转精确分数，与由 2×2 种子展开的 Bayer 阈值或 1/2 比较。临界 `near_half` 的 `255s=1/2−2⁻⁵⁷`，不能按舍入后的乘积进一；`rank_tie` 的 `255s=7+31/32` 恰好在第 15 秩进一。

`small` 的 12×8 帧中窗口从 `(3,1)` 开始，跨度 8×6，中心为 `(1,0)` px。初版手算夹具误取 `(1,1)`，首个窗内点误写为 0.6524321838050962，按边界重算为 0.6422767836776544，未放宽容差。另在参考端刻意注入取角点、y 反号、交换轴、先减像素再转角四种错误，各有 48 点不符；重置 Bayer 原点有 10 点不符。这些是验证灵敏度的负对照，不是实测实现缺陷。

在 Science 根目录运行。数值对照只需 Python 3.10+ 标准库（去掉 `--images` 及目录参数）。离屏图环境为 Python 3.14.10、Pillow 13.0.0、NumPy 2.5.5、Matplotlib 3.11.2。

```sh
set -eo pipefail
out=$(mktemp -d)
git rev-parse HEAD | tee "$out/commit.txt"
moon test frame --target all --deny-warn
for backend in native js wasm wasm-gc; do
  moon run examples/generate_stimulus --target "$backend" > "$out/$backend.txt"
  python3 validation/frame.py --images "$out/$backend" < "$out/$backend.txt" | tee "$out/$backend.log"
done
```

Moon 0.1.20261207、moonc v1.0.0-rc2 四端每端 42,461 点，字节全部匹配。各端最大线性绝对差 `8.882e−16` 在 `oblique` 第 75 行 125 列，最大 sRGB 差 `7.772e−16` 在第 57 行 161 列。`.gray8` 和同名 PNG 是原字节及原尺寸图。`diagnostics.png` 左上橙线标出第 81 行，右上截面与参考重合；左下为相对线性光的绝对误差伪彩，右下为减背景后二维 DFT 模长除以像素数，显示中心 ±0.1 cycles/px。240×176 图中斜纹中心偏右上（列 149.5、行 80.5），双峰在约 ±(0.042,0.028) cycles/px。不是设备测量。
