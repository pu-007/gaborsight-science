# 采样、混叠与显示条件

[简体中文首页](../../../README.zh-CN.md) · [用户指南](../user-guide.md) · [English](../../tutorials/sampling-and-aliasing.md) · [示例与图版](../examples.md) · [多空间频率](multi-spatial-frequency.md)

同一份像素字节在两块屏幕上可能一块看起来粗糙、一块看起来细腻。关键不是字节，而是在实际视距下每 1 度视角覆盖多少像素；而且这个数在屏幕上并不恒定，因为每个像素张的视角随位置变化。当载波达到局部 Nyquist 极限时，采样后的光栅会变成另一个表观频率（混叠）；因此 Science 的帧流水线会拒绝采样不足的轴向载波，而不是画出一个误导性的图案。

本教程使用 `geometry` 包和可运行 `examples/sampling_limits` 的输出，解释严格极限、边界探针以及仍不在模型内的显示条件。

## 局部 Nyquist 极限与严格检查

平面屏幕、方形绘图缓冲像素、视距 `D` mm 时，尺度 `S = ρD` 像素，其中 `ρ = N / M` 是每 mm 校准缓冲像素数。单轴上设 `x` 为屏幕中心起算的带符号像素偏移，局部角采样密度与轴向 Nyquist 拒绝极限为

```text
L(x) = (π / 180) · S · (1 + (x / S)²)        每度像素数
T(x) = L(x) / 2 = π (S² + x²) / (360 S)      cpd
```

`Display::check_sampling(min_px~, max_px~, frequency_cpd~)` 在闭区间内取离零最近的点（`L` 最小处），要求 `0 < f < T`。通过时返回 `pixels_per_cycle = 2T / f`；`f >= T` 时抛出 `GeometryError::Undersampled(pixels_per_cycle~)`，比值至多 `2`。`nyquist_cpd` 返回 binary64 拒绝阈值 `T`；对于极靠近 `T` 的边界，实现使用整数有理数比较，因此会保守分类。

局部极限离屏幕中心越远越高：在 `S = 2500 px`（`85.60 mm = 428 px`，`D = 500 mm`）时，居中极限为 `21.8166 cpd`，`x = 1000 px` 处为 `25.3073 cpd`。同一屏幕上，离轴刺激可以支持比居中更高的载频。检查只针对给定像素区间内的轴向载波；任意二维方向、包络带宽和显示 MTF 不在模型内。

![左图为实际 Display::nyquist_cpd 输出的局部轴向 Nyquist 拒绝极限随缓冲像素偏心距的变化，并标出 16、24、28 cpd 参考线及居中/离轴点。右图为 0.8 周期/样本正弦以 1 样本/px 采样后混叠成 0.2 周期/样本的解析示意。](../../images/sampling-aliasing.svg)

*图：左图使用 [examples/sampling_limits/main.mbt](../../../examples/sampling_limits/main.mbt) 的实际输出；右图是 [validation/sampling_figure.py](../../../validation/sampling_figure.py) 计算的明确标注解析示意，不是帧输出。帧 API 会拒绝该采样不足频率而不是渲染。[原尺寸 SVG](../../images/sampling-aliasing.svg) · [重建方法](../../gallery.md#tutorial-figures)*

## 运行采样示例并阅读边界

在 `0.6.0` 源码仓库根目录运行：

```bash
set -o pipefail
moon run examples/sampling_limits --target js | python3 validation/sampling_limits.py
moon test geometry --target all --deny-warn
```

独立 Python 参考重算显示公式与严格分类，输出：

```text
7 frequencies x 2 regions + 3 boundary probes; max abs err=7.11e-15
```

实际输出节选：

```text
sampling-limits-v1
display reference_mm=85.60 reference_px=428 distance_mm=500 px_per_mm=5
nyquist x_px=0 frequency_cpd=21.81661564992912
nyquist x_px=1000 frequency_cpd=25.30727415391778
region region=centered min_px=-256 max_px=256 nyquist_cpd=21.81661564992912
region region=offaxis min_px=1000 max_px=1256 nyquist_cpd=25.30727415391778
check region=centered min_px=-256 max_px=256 frequency_cpd=20 result=pass pixels_per_cycle=2.181661564992912
check region=centered min_px=-256 max_px=256 frequency_cpd=24 result=reject pixels_per_cycle=1.81805130416076
check region=offaxis min_px=1000 max_px=1256 frequency_cpd=24 result=pass pixels_per_cycle=2.1089395128264816
check region=offaxis min_px=1000 max_px=1256 frequency_cpd=28 result=reject pixels_per_cycle=1.8076624395655558
check region=boundary min_px=-256 max_px=256 frequency_cpd=21.816615649929116 result=pass pixels_per_cycle=2.0000000000000004
check region=boundary min_px=-256 max_px=256 frequency_cpd=21.81661564992912 result=reject pixels_per_cycle=2
check region=boundary min_px=-256 max_px=256 frequency_cpd=21.816615649929123 result=reject pixels_per_cycle=1.9999999999999998
```

最后三个探针是 `T` 的紧邻 binary64 数：前驱略大于 2 px/周期，通过；等号及后继被拒绝。注意 `24 cpd` 在离轴以 `2.109 px/周期` 通过，在居中以 `1.818 px/周期` 失败——同一频率在同一屏幕上并非普遍有效或无效。`28 cpd` 在两个区域都被拒绝。

图右半部分演示混叠：连续正弦为 `0.8 周期/样本`，每像素采样一次后表现成 `0.2 周期/样本`（`1 − 0.8`），因为采样率为 1 样本/px。帧 API 通过抛出 `SamplingX` / `SamplingY`（`Undersampled`）阻止这种隐蔽替换。若宿主调整尺寸、用 CSS 变换缩放或绕过帧 API，必须针对新的绘图缓冲几何重新检查采样。

## 应记录的显示条件

- **缓冲像素，不是 CSS 像素。** 用实际缓冲/CSS 比例把 CSS 换算成绘图缓冲像素一次；不要重复乘 `devicePixelRatio`。记录实测卡片宽度 `M`、其缓冲宽度 `N`、视距 `D` 以及所用比例。
- **窗口边界。** `check_sampling` 检查刺激窗口覆盖的区间；区间内最小密度控制结果。两轴分别检查；`generate_local_stimulus` 会报告 `SamplingX` 或 `SamplingY`。
- **屏幕位置与方形像素。** 离轴极限高于居中。几何模型假设平面屏幕、方形缓冲像素、正对中心观察；非方形像素或曲面屏需另行验证。
- **模型外的物理条件。** 显示亮度、伽马、ICC 色彩管理、合成器缩放、浏览器刷新与光学模糊都需要实测或单独测试。`photometry` 定义编码关系，不是校准显示。

## 常见错误

- **把居中每度像素数当全屏常量。** 大视野会改变全屏密度；`check_sampling` 使用实际区间。
- **认为 `f == T` 可以通过。** 检查是严格不等号，等号被拒绝。可复现上面的边界探针。
- **把一套校准/窗口/显示器的 `T` 拿到另一套用。** 换屏幕、缩放、缓冲尺寸或视距后必须重建 `Display`。
- **混淆 λ、σ 与度。** 空间频率 `f`（cpd）、波长 `λ = 1/f`（度）、高斯 `σ`（度）与像素偏移是不同量，见[用户指南](../user-guide.md#核对两档缓冲校准)。
- **把解析混叠面板当渲染刺激。** 它是采样定理的教学示意；`frame` 会拒绝该采样不足载波，不能当作库输出。
- **假设轴向检查能验证所有图案。** 斜向光栅、包络带宽、锐利边缘和文字需要各自的采样分析。

## 边界与版本说明

模型是几何的、轴向的；不能替代光度、物理亮度测量、显示配置测量或浏览器时序测试。示例使用合成 85.60 mm / 428 px / 500 mm 校准。本页使用的几何 API 均包含在 Mooncakes `0.6.0`（及更早的 `0.5.0`）中；示例命令从 `0.6.0` 源码树运行。浮点舍入与精确边界的细节见[几何技术说明](../../geometry.md)。

## 重建与参考资料

```bash
moon run examples/sampling_limits --target js | python3 validation/sampling_limits.py
moon run examples/sampling_limits --target js > /tmp/sampling.out
python3 validation/sampling_figure.py /tmp/sampling.out docs/images/sampling-aliasing.svg
```

- Nyquist, H. (1928). Certain topics in telegraph transmission theory.
  *Transactions of the AIEE*, 47(2), 617–644.
  <https://doi.org/10.1109/T-AIEE.1928.5055024>
- Shannon, C. E. (1949). Communication in the presence of noise.
  *Proceedings of the IRE*, 37(1), 10–21.
  <https://doi.org/10.1109/JRPROC.1949.232969>
- Pelli, D. G. & Bex, P. (2013). Measuring contrast sensitivity. *Vision
  Research*, 90, 10–14. <https://doi.org/10.1016/j.visres.2013.04.015>
- Wandell, B. A. (1995). *Foundations of Vision*. Sinauer Associates.
- [几何技术说明](../../geometry.md) · [屏幕几何图版](../user-guide.md#1-屏幕尺度与视角几何)
