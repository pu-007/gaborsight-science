# 两时段对比度辨别

[English](../contrast-pair.md) · [API 参考](api-reference.md#3-光度--pu-007gaborsight-sciencephotometry) · [示例](examples.md)

归档 Vue 的「清晰图像训练」在两个时段都呈现单个中心 Gabor，要求选择对比度较高的一段。载频、包络、方向、相位、背景、位置和曝光均相同。对比度是施加在线性光上的无量纲名义载波 Michelson 对比度。有限窗口中的实际极值和灰度码由渲染决定。[原版协议](https://github.com/pu-007/gaborsight-archive/blob/4f2a8015618bddd58967801729bee731f097fd1a/src/core/protocols/index.ts#L170-L209) · [原版测试](https://github.com/pu-007/gaborsight-archive/blob/4f2a8015618bddd58967801729bee731f097fd1a/tests/unit/protocols.spec.ts#L92-L149)

## 计算两个对比度

给定参考对比度 C 与相对增量 Δ，取 k = 1 + Δ，低值 C/k，高值 C·k。实数模型下两值的几何中心为 C，高低比为 k²。`@photometry.ContrastPair::new(reference~, relative_increment~)` 接受有限的 C ∈ (0, 1]、Δ > 0，按 binary64 计算，要求 0 < low < C < high ≤ 1。高值越界报 `HighContrastOutOfRange`，低值舍入为零或任一值舍入后与参考相同报 `UnrepresentablePair`。非法输入分别报 `InvalidReference`、`InvalidRelativeIncrement`。构造器拒绝越界，不做裁剪。

| C | Δ | 低值 | 计算高值（binary64） | 结果 |
| --- | --- | --- | --- | --- |
| 0.4 | 0.6 | 0.25 | 0.6400000000000001 | 归档默认，名义高值 0.64，绝对容差 2e-16 |
| 0.4 | 0.25 | 0.32 | 0.5 | 归档测试 |
| 0.5 | 1 | 0.25 | 1 | 精确上界，通过 |
| 0.75 | 0.6 | — | 1.2000000000000002 | 名义高值 1.2，拒绝 |
| 0.95 | 0.25 | — | 1.1875 | 归档测试，拒绝 |

Science 基线 `db05214ff70e81e715b5ec2ae1057fed5aa64835` 缺少受检构造器。先加声明与测试时，严格检查报 `[0068] declaration_unimplemented`。当前回归覆盖高值超过 1、端点两侧、非有限输入、舍入后对比度相等和低值舍入为零。[黑盒测试](../../photometry/contrast_pair_test.mbt)

原版引擎传入 log₁₀(C)，默认参考 0.4。有单图阈值记忆时，将阈值乘二并在对数域限制参考值到 [0.2, 0.5]。原版清晰阶梯默认 Δ = 0.6，取值域 [0.04, 1]。参考来源与步长范围由应用设定。保存参考值、增量、两个实际名义对比度、高对比度时段及共同渲染条件。用 `Plan::target_flags()` 选高对比时段，重试复用已保存的计划。[原版参考值来源](https://github.com/pu-007/gaborsight-archive/blob/4f2a8015618bddd58967801729bee731f097fd1a/src/core/engine.ts#L203-L248) · [可运行调用](../../examples/contrast_pair/main.mbt)

Lab 单图四题演示在 [0.1, 0.9] 内以线性步长 ±0.1 调整目标对比度。清晰图像四题演示固定 C = 0.4，在 [0.04, 1] 内以线性步长 ±0.1 调整 Δ。归档清晰阶梯调整的是 log₁₀(Δ)，初始步长为 0.16，第一次反转起用 0.08，第四次反转起用 0.04。`ContrastPair` 单独检查每次请求的配对，更新规则由应用决定。[Lab 单图步长](https://github.com/pu-007/gaborsight-lab/blob/dc345dfda32f26063424a73ea7831f2a76aafedf/cmd/web/single_training.mbt#L39-L55) · [归档阶梯](https://github.com/pu-007/gaborsight-archive/blob/4f2a8015618bddd58967801729bee731f097fd1a/src/core/staircase.ts)

`ContrastPair` 已包含在 `0.2.0` 版本中；`0.1.0` 不提供此构造器。

## 复算两帧

原版着色器以缓冲区中心为原点，纵坐标向下，方向与相位用弧度。第 4 档为 6 cpd、σ = 0.7°（再乘 0.7、1 或 1.4 的等向缩放系数）、160 ms 曝光与 400 ms 时段间隔。用每度像素数乘 σ 得包络宽度，除以 cpd 得波长。缓冲像素密度取决于校准和呈现 DPR 上限。背景由 sRGB 灰度码 160 解码，输出经 sRGB 编码与 Bayer 抖动。[原版档位](https://github.com/pu-007/gaborsight-archive/blob/4f2a8015618bddd58967801729bee731f097fd1a/src/core/schedule.ts#L17-L44) · [原版单位](https://github.com/pu-007/gaborsight-archive/blob/4f2a8015618bddd58967801729bee731f097fd1a/src/core/units.ts#L1-L64) · [原版着色器](https://github.com/pu-007/gaborsight-archive/blob/4f2a8015618bddd58967801729bee731f097fd1a/src/render/shaders.ts#L93-L140)

Science 合成示例取 85.6 mm 对应 428 缓冲像素、视距 500 mm，321×241 缓冲上居中输出 181×151 窗口。选缩放系数 1、方向 −45°（等价于原版纵轴向下的 +π/4）、相位 0° 和最近舍入。用同一参数分别调用 `generate_local_stimulus`，只改对比度。Science 在像素中心计算角偏移，检查采样窗口内各有效轴的严格 Nyquist 边界。按原版一度换算，本例中心约为每周期 7.27 缓冲像素。有限窗口、光线夹角采样与最近舍入定义本例的像素预期。[单帧接口](../../frame/pkg.generated.mbti)

`generate_local_stimulus` 返回窗口像素、窗口位置和已编码的背景 `LocalFrame.background_srgb`。以最近舍入组装整幅画布时，由调用方将该背景量化成灰度字节，填好画布后贴入窗口。`generate_stimulus` 直接返回整帧，窗外已渲染为背景。[局部渲染](../../frame/local_frame.mbt) · [整帧渲染](../../frame/render.mbt)

从仓库根运行 `moon run examples/contrast_pair --target js | python3 -B validation/contrast_pair.py`，并将 JS 换成 native、wasm 和 wasm-gc 分别复跑。每端核对两种时段顺序共 109,324 个精确灰度字节。线性光与 sRGB 容差均为 1e-12，最大绝对误差分别为 1.22e-15、9.99e-16。换序只对调两个完整窗口。全幅第 120 行、第 160 列的高低对比度灰度码是 200、177，两个 27,331 像素窗口共有 20,273 处不同。[独立像素参考](../../validation/contrast_pair.py)

![几何相同的高、低对比度 Gabor 与第 120 行截面。高对比度曲线峰更高、谷更深。](../images/contrast-pair.webp)

第 160 列为两图中心峰，相邻的两个波谷在高对比度图中更深。在当前绘图尺度下，Science 截面与独立参考重合。验证命令加 `--images _build/contrast-pair-evidence` 可保留行优先原始灰度、无损 PNG 及截面图，需 Pillow 和 Matplotlib。[完整复跑命令](../contrast-pair.md#rebuild-the-two-frames)

既有整数证明覆盖单帧索引和唯一高对比度标志。浮点配对和帧由四端测试及独立复算覆盖。极小的名义对比度差仍可能映射为相同灰度码。浏览器实际呈现、实机亮度、人能否辨别以及依据有效反应估计阈值均需各自验证。
