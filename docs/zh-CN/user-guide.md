# 用户指南

[简体中文首页](../../README.zh-CN.md) · [文档索引](README.md) · [English](../user-guide.md) · [← 快速上手](quickstart.md) · [下一节：API 参考 →](api-reference.md)

本指南用一个合成视觉检测实验贯穿全流程：从屏幕校准与视距出发，推导视角、空间频率、线性光对比度、sRGB 编码、8 位量化、单目标帧生成，直到应答驱动的阶梯更新。每一步都显式区分毫米（mm）、CSS 像素、绘图缓冲像素（buffer px）、度（deg）、cycles/degree（cpd）、线性光与 sRGB 码值。

以[示例](../../examples/generate_stimulus/main.mbt)的 `center` 与 `flat` 为两个时段的输入。`center` 含目标，`flat` 只有背景。两帧用于核对计算，时段顺序和应答由宿主处理。五张示意图的[公式来源和重建步骤](../gallery.md)共用同一份脚本。

## 1. 屏幕尺度与视角几何

从 `pu-007/gaborsight-science/geometry` 开始。模型假定平面屏幕、正方形缓冲像素、观察者正对屏幕中心。

1. 用已知物理宽度的参照物对齐屏幕（例如宽 `reference_mm = 85.60` mm 的 ID-1 卡片）。
2. 按画布实际缓冲像素与 CSS 像素之比，将 CSS 像素**一次性**换算为缓冲像素（例如 `428 CSS px × (3840 / 1920) = 856` 缓冲像素），之后不得再重复乘 `devicePixelRatio`。
3. 调用 `Display::new(reference_mm~, reference_px~, distance_mm~)` 得到像素密度 `ρ = N / M`（px/mm）与尺度 `S = ρD`（px）。

![两条边缘射线夹出居中全宽视角，单侧射线与中线夹出离轴角。](../images/screen-geometry.svg)

*图版 1 · 屏幕尺度与视角几何（合成矢量示意图，重建命令：`python3 validation/figures.py`）。对照居中全宽 `2 atan(P/(2S))` 与离轴角坐标 `atan(x/S)`：离轴越远每度像素数越大，因此 `check_sampling` 取区间最靠近 `x = 0` 处的局部密度极限。[原尺寸 SVG](../images/screen-geometry.svg) · [可运行示例](../../examples/geometry/main.mbt)*

呈现刺激前依次做两项检查：

- 用 `check_bounds` 确认连续矩形完全落在 `[−W/2, W/2] × [−H/2, H/2]` 缓冲范围内，拒绝静默裁剪。
- 用 `display.check_sampling(min_px~, max_px~, frequency_cpd~)` 确认轴向载频严格小于局部 Nyquist 极限 `nyquist_cpd`；达到或超过时抛出 `Undersampled(pixels_per_cycle~)`。

图中卡片用于说明换算。实际 `center` 示例取 600 mm 对应 5,100 缓冲像素，视距 600 mm，故 `S = 5100 px`。居中 5 px 张角约 0.05617°，中心采样极限约 44.51 cpd，2 cpd 载波通过。

## 2. 显式区分间距单位（`λ`、`σ` 与度）

文献中侧翼中心距常以波长（`3λ`）、高斯标准差（`3σ`）或角度（`0.5°`）给出。根包 `pu-007/gaborsight-science` 用枚举 `Spacing`（`Degrees`、`Wavelengths`、`Sigmas`）强制区分。

![6 cpd、σ 为 0.7° 时，3λ 为 0.5°，3σ 为 2.1°。旁列向右开口的 E。](../images/flanker-spacing.svg)

*图版 2 · 侧翼间距单位与 Tumbling E 5×5 参考掩码（重建命令：`python3 validation/figures.py`）。在 `f = 6 cpd`、`σ = 0.7°` 时，`Wavelengths(3)` 为 `0.5°`，而 `Sigmas(3)` 为 `2.1°`。[原尺寸 SVG](../images/flanker-spacing.svg) · [间距示例](../../examples/spacing/main.mbt) · [Tumbling E 教程](tutorials/tumbling-e-mask.md)*

## 3. Gabor 方向、空间频率与相位

`pu-007/gaborsight-science/gabor` 在以刺激中心为原点的角坐标 `(x_deg, y_deg)`（`+x` 向右、`+y` 向上）上求相对线性光 `L = L0 · (1 + Cg)`：

- `direction_deg`（θ）为**空间频率向量**从 `+x` 逆时针旋转的角度，条纹与它**垂直**（0° 为竖纹，90° 为横纹）。
- `sigma_u_deg` 沿频率向量方向，`sigma_v_deg` 沿条纹方向。
- `phase_deg`（φ）为相加的余弦相位（度）。

详见专题教程[为什么 0° 的 Gabor 光栅是竖纹](tutorials/gabor-orientation.md)。

两帧取 `σu = 0.25°`、`σv = 0.5°`、`θ = φ = 0°`，背景 0.5。目标对比度 0.4 时中心线性光为 0.7，对照对比度 0 时为 0.5。

## 4. 线性光、sRGB 编码与 8 位量化

所有对比度调制均在**相对线性光**（`photometry::LinearLight`，`[0, 1]`）中完成，随后调用一次 `LinearLight::encode()` 得到 `photometry::Srgb`，再用 `quantization::gray8` 按 `Nearest` 或 `Bayer4(x~, y~)` 量化。

![线性光 0.5 直接缩放为 128，编码后就近量化为 188，Bayer 按秩取 187 或 188。](../images/srgb-quantization.svg)

*图版 3 · 线性光与 sRGB 编码及 8 位灰度量化（重建命令：`python3 validation/figures.py`）。对照虚线线性缩放（`L = 0.5 → 128`）与实线 sRGB 编码（`L = 0.5 → 188`，`center` 峰值 `L = 0.7 → 218`）。`Bayer4` 以整幅缓冲左上角 `(0, 0)` 为固定原点，裁块不重置抖动相位。[原尺寸 SVG](../images/srgb-quantization.svg) · [光度说明](../../photometry/README.mbt.md) · [量化说明](../../quantization/README.mbt.md)*

## 5. 生成单目标灰度帧

`pu-007/gaborsight-science/frame` 的 `generate_stimulus` 将 `geometry`、`gabor`、`photometry` 与 `quantization` 组合在一起：

- 帧宽高与 `Window` 使用左上角零基缓冲像素坐标（行向下、列向右）。
- 窗口内取像素中心相对窗口中心的角坐标偏移（`+y` 向上），在线性域采样、编码一次并按整帧 `(column, row)` 量化；窗外填背景。
- 核对线性光与 sRGB 请读 `frame.samples`，不要用 `frame.gray8 / 255` 反推。

### 核对 5×5 帧的中心

运行 `moon run examples/generate_stimulus`，对照[帧示例](../../examples/generate_stimulus/main.mbt)中的两幅 5×5 帧 `center` 和 `flat`。两帧的零基行 2、列 2 均对应字节索引 `12`。使用 `Nearest` 时，目标帧为 `218`，空白帧为 `188`。另见 [5×5 中心测试](../../frame/README.mbt.md#先核对-55-的中心点)和 [240×176 斜纹诊断图](../../frame/README.mbt.md#从斜纹读出方向和截面)。

### 在 4K 画布上生成 2×2 窗口

[`generate_local_stimulus`](api-reference.md#6-单目标灰度帧--pu-007gaborsight-scienceframe) 按原画布几何采样，只分配目标窗口。[可运行的 4K 示例](../../frame/README.mbt.md#只生成局部窗口)在 3840×2160 画布上生成 2×2 窗口，返回四个样本和四个灰度字节。读取 `LocalFrame.pixels.gray8` 时，合法局部索引为 `0` 至 `3`。示例使用 `Nearest`，四个字节均为 `218`。2160×2160 窗口超过局部面积上限，报告 `LocalPixelLimit(4665600, 4194304)`。

将局部缓冲贴到 `LocalFrame.window` 所标位置，用同一量化模式将 `background_srgb` 转成灰度码填充其余画布。使用 `Bayer4` 时，背景像素按全画布的列和行取相位，与目标窗口共用全幅原点 `(0, 0)`。

## 6. 试次时间轴与自适应阶梯规则

### 已实现的 3-down/1-up 规则（`staircase`）

`pu-007/gaborsight-science/staircase` 提供纯状态转移 `Streak::respond(correct~)`：

- 从 `Zero` 开始，连续三次有效答对依次返回 `Hold`、`Hold`、`Decrease` 并清零回 `Zero`。
- 任一次有效答错立即清零并返回 `Increase`。
- 只向 `respond` 提交**有效**回答；早按、超时、失焦等无效试次须单独审计，不得推进阶梯。

图中宿主选用 0.40、0.30、0.22 三档对比度。15 次有效回答产生 4 次反转，尚未达到 6 次反转或 40 次有效回答的停止条件，阈值待估。

![连对六次下调两次，15 次有效应答中有 4 次反转，阈值待估。](../images/staircase-trajectory.svg)

*图版 4 · 阶梯轨迹与阈值报告契约（合成示意图，重建命令：`python3 validation/figures.py`）。区分已实现的 `Streak::respond` 状态转移与规划中的反转/停止/阈值估计器，后者须报告有效试次数、停止规则和未估计原因，禁止以 0 补缺。[原尺寸 SVG](../images/staircase-trajectory.svg) · [形式化证明](../proof.md)*

### 生成并重放两时段计划

在仓库根运行以下命令。

```sh
moon run examples/two_interval
```

示例从种子 1 开始。每题恰有一个目标时段和一个空白时段。

- **第 1 题，第 1 次尝试。** 生成计划，状态从 `1` 推进到 `48271`，目标在第一时段。
- **第 1 题，第 2 次尝试。** 重用已保存的计划，后继状态仍为 `48271`。
- **第 2 题，第 1 次尝试。** 从 `48271` 抽取，状态推进到 `182605794`。目标仍在第一时段。

![第 1 题第 2 次尝试沿用已保存的计划。第 2 题从状态 48271 推进到 182605794。这个种子的三行输出都把目标放在第一时段，使用其他种子时目标也可以在第二时段。](../images/two-interval-replay.svg)

*合成计划的实际输出。在仓库根运行 `moonx validation/two_interval_figure.mbtx > docs/images/two-interval-replay.svg` 重建。* 如需放大，在 GitHub 文件页点 **Raw** 单独打开 SVG，或下载后在本地打开，再放大查看。窄屏上可点 **Preview** 栏的 **…** 菜单，选择 **View** 或 **Download**。[重放图 SVG 文件](../images/two-interval-replay.svg) · [示例源码](../../examples/two_interval/main.mbt)

随计划记录算法版本和前后两个状态。中断后保留题号，下一次尝试读取原计划。需要重建已丢失的计划时，确认记录的版本与 `algorithm_version` 一致，用 `State::new` 校验保存的前状态，再从该前状态调用 `plan`，比对记录的后状态与目标位置。只有开始新题才从后状态抽取。详见[计划接口](api-reference.md#9-两时段计划)和 [English](../user-guide.md#generate-and-replay-a-two-interval-plan-2ifc)。

### 呈现时间轴

计划指定目标和空白的先后顺序。宿主负责调度、输入、尝试编号和持久化，并分别记录预定时间、软件回调时间和实际发光时刻。

![两时段计划、软件回调与尚未测量的实际发光时刻分三行标示](../images/two-interval-timeline.svg)

*图版 5 · 两时段迫选时间轴（规划协议示意图，重建命令：`python3 validation/figures.py`）。不得将 `requestAnimationFrame` 软件回调当作物理发光时刻；真实亮度和光学时延须外部仪器实测。[原尺寸 SVG](../images/two-interval-timeline.svg) · [引擎设计](../design.md)*
