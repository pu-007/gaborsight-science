# 三图检测的两时段帧

[English](../triplet.md) · [用户指南](user-guide.md) · [API 参考](api-reference.md#多-gabor-布局) · [示例](examples.md) · [侧向掩蔽界限](lateral-masking.md)

两个时段都呈现相同的左右侧翼，仅一段加入中心目标。使用已有的 `Plan::target_flags()` 安排两帧顺序，重试复用原计划与刺激参数。用 `Spacing::degrees` 换算由中心到单个侧翼的间距。横向布局、6 cpd、排列轴 σ 为 0.2° 时，`Sigmas(3)` 是 0.6°，`Wavelengths(3)` 是 0.5°，对应双翼跨度 1.2° 和 1.0°。[Workspace 协议](https://github.com/pu-007/gaborsight-workspace/blob/1ddb040650ab76488f2f9b6fac11097d0ed35d24/docs/project/training.md#三图的两个协议) · [Lab 接口需求](https://github.com/pu-007/gaborsight-lab/blob/dc345dfda32f26063424a73ea7831f2a76aafedf/docs/three-target.md)

将两翼和中心写成 `PlacedTarget`，角坐标向右、向上为正，显式提供每个刺激的采样像素窗口。中心可落在子像素位置，必须在各自窗口内部，窗口必须完整落在画布中。用同一输出窗口、背景与量化模式分别调用 `generate_local_layout` 渲染 `[left, right]` 和 `[left, right, center]`。无侧翼基线用 `[center]` 和空布局。完整呈现时输出窗口覆盖所有采样窗口，窗外用 `background_srgb` 按同一模式填充，再按 `LocalFrame.window` 贴图。Bayer4 使用全幅行列相位。窗口重叠时先在线性光域求 `L0·(1+Σ Ci gi)`，检查范围后编码和量化一次。由背景舍入造成的越界与下溢按端点附近的精确检查拒绝。

- 固定 3σ 时仅将中心对比度从 0.4 调到 0.6，两翼对照的字节完全相同。
- 固定中心与侧翼的对比度时，两翼从 ±0.6° 对称移至 ±0.5°。中心的位置及调制贡献不变。协议 ID、阶梯及结果单位独立保存。

运行 `moon run examples/triplet --target js | python3 validation/triplet.py`。亦可分别替换为 `native`、`wasm` 和 `wasm-gc`。每端核对 226,367 个灰度字节，线性光和 sRGB 绝对容差均为 `1e-12`。交换两时段结果逐点对调。示例第 40 行第 90 列的无目标、含目标、增强目标、单图及空白分别为 188、218、231、218、188。用 `--images OUTPUT` 保留各整帧的原始灰度字节、无损 PNG 和截面图。[同一可运行示例](../../examples/triplet/main.mbt) · [独立参考](../../validation/triplet.py)

![两时段灰度帧的侧翼位置一致，第二段多了中心条纹。载频 6 cpd，载波方向 0°（沿水平排列轴、u 轴沿 +x），两段相位均为 0°。下方第 40 行截面对照 Science 与独立参考。](../images/triplet-diagnostics.webp)

图示输入为载波方向 0°（u 轴沿 +x）和相位 0°，与示例中的 `carrier` 一致。

检查 `moon test frame --filter 'Lab 4K locked*' --target all --deny-warn`。此例用 Lab 已记录的 85.6 mm、802 缓冲像素、500 mm，在 3840×2160 画布上只分配 (1664, 824) 起的 512×512 输出窗口。全幅第 1079 行、第 1919 列处，宽间距的无中心对照、含中心、增强中心，及窄间距的无中心对照、含中心依次得 187、217、230、189、218。

多刺激 API 已包含在 `0.2.0` 版本中。`0.1.0` 只支持 Lab 单图，缺少本页布局接口。三图的浏览器联调、作答和恢复、估计方法以及亮度与发光时序仍需分别验证。[源码联调步骤](../triplet.md#4k-lab-fixture-and-package-scope)
