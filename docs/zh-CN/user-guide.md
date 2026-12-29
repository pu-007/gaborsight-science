# 用户指南

[简体中文首页](../../README.zh-CN.md) · [文档索引](README.md) · [English](../user-guide.md) · [← 快速上手](quickstart.md) · [下一节：API 参考 →](api-reference.md)

本指南用一个合成视觉检测实验贯穿全流程：从屏幕校准与视距出发，推导视角、空间频率、线性光对比度、sRGB 编码、8 位量化、单目标帧生成，直到应答驱动的阶梯更新。每一步都显式区分毫米（mm）、CSS 像素、绘图缓冲像素（buffer px）、度（deg）、cycles/degree（cpd）、线性光与 sRGB 码值。

用 `center` 作为目标帧，`flat` 作为空白帧。两时段计划给出顺序，宿主负责呈现和记录应答。[帧示例](../../examples/generate_stimulus/main.mbt) · [两时段计划](#生成并重放两时段计划) · [图版来源与重建](../gallery.md)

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

### 核对两档缓冲校准

宽 85.60 mm 的参照卡在页面上占 428 CSS px，视距取 500 mm。缓冲像素与 CSS 像素之比为 1 时，`reference_px = 428`（5 px/mm），比例为 2 时，`reference_px = 856`（10 px/mm）。将换算后的宽度传给 `Display::new`。Science 测试使用居中 384×384 窗口，2 cpd 时两档的中心右侧像素均为 `218`。水平 Nyquist 界点约为 21.8166 和 43.6332 cpd。检查边界时，以 `nyquist_cpd` 返回的值为准。测试中，界点的前一个 binary64 值通过，界点与后一个值被拒绝。

水平载频欠采样时，整帧接口返回 `SamplingX(Undersampled(...))`，局部接口返回 `Render(SamplingX(Undersampled(...)))`。垂直方向对应 `SamplingY`。错误保留可用的每周期像素数。欠采样可通过降低载频解决，面积超限则需要减小返回缓冲。[运行校准和边界测试](examples.md#可运行示例) · [English](../user-guide.md#check-both-buffer-calibrations)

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

[`generate_local_stimulus`](api-reference.md#6-单目标灰度帧--pu-007gaborsight-scienceframe) 按原画布几何采样，只分配目标窗口。[可运行的 4K 示例](../../frame/README.mbt.md#只生成局部窗口)在 3840×2160 画布上生成 2×2 窗口，返回四个样本和四个灰度字节。读取 `LocalFrame.pixels.gray8` 时，合法局部索引为 `0` 至 `3`。示例使用 `Nearest`，四个字节均为 `218`。2160×2160 窗口报告 `LocalPixelLimit(4665600, 4194304)`，两个数分别为请求面积和上限，单位均为像素。在同一画布上，`generate_stimulus` 按整幅的 8,294,400 像素检查，即使窗口仅为 2×2 仍返回 `PixelLimit`。

将局部缓冲贴到 `LocalFrame.window` 所标位置。2×2 示例的起点是零基第 1919 列、第 1079 行。用同一量化模式将 `background_srgb` 转为灰度码填充其余画布。线性背景 0.5 用 `Nearest` 得到 188。使用 `Bayer4` 时，将 `background_srgb` 传给 `gray8`，以全画布的列和行传入 `Bayer4(x=column, y=row)`，也可从 `(0, 0)` 铺开等价的 4×4 图块。移除或移动目标时，按同一背景相位恢复旧窗口。移动时用新位置重新生成窗口，使几何与抖动采用新的坐标。离轴测试将 888 个像素与合法整帧对照，并能检出抖动原点重置或相位右移一列。[离轴测试](../../frame/local_frame_test.mbt) · [English](../user-guide.md#render-a-22-window-on-a-4k-canvas)

## 6. 试次时间轴与自适应阶梯规则

### 已实现的 3-down/1-up 规则（`staircase`）

`pu-007/gaborsight-science/staircase` 提供纯状态转移 `Streak::respond(correct~)`：

- 从 `Zero` 开始，连续三次有效答对依次返回 `Hold`、`Hold`、`Decrease` 并清零回 `Zero`。
- 任一次有效答错立即清零并返回 `Increase`。
- 只向 `respond` 提交**有效**回答；早按、超时、失焦等无效试次须单独审计，不得推进阶梯。

`Step` 表示刺激强度的调整方向。图中使用 0.40、0.30、0.22 三档对比度。15 次有效回答产生 4 次反转，尚未达到示例的 6 次反转或 40 次有效回答的停止条件。

### 确定性会话与阈值估计（`staircase`）

`SessionConfig::new` 校验一份配置记录：`start_level`、`min_level`、`max_level`、`step_domain`（`Geometric(decrease_ratio~, increase_ratio~)` 为无量纲乘数比，`Linear(decrease_step~, increase_step~)` 为与水平同单位的加性步长）、`target_reversals`、`max_valid_trials`、`discard_initial_reversals` 和 `min_used_reversals`。水平是同一调用方选定单位（例如名义对比度或角度）内的有限正数；几何比值满足 `0 < decrease_ratio < 1` 且 `increase_ratio > 1`；线性步长有限且为正。构造检查拒绝非有限或非正的水平、非法比值或步长、`min_level >= max_level`、起点超出闭区间、非法计数，以及 `discard_initial_reversals + min_used_reversals > target_reversals`，并以明确的 `StaircaseError` 报错。

`Session::new(config)` 从配置起点开始。`Session::respond(correct~)` 只接收有效回答，返回 `(Session, Transition)`。`Transition` 记录请求的 `Step`、`level_before`、`level_after`、`moved` 与 `reversal`。非 `Hold` 请求在 `Geometric` 下按对应乘数比缩放水平、在 `Linear` 下加或减对应步长，再夹到闭区间边界；未夹取目标 `<= min_level` 或 `>= max_level` 时 `bound_hit_count` 加一。只有实际移动才建立方向：夹取后 `moved = false` 的请求不改变方向，也不产生反转。仅实际移动方向发生变化时计为反转，反转水平记录移动前的 `level_before`。每次有效回答后按以下优先级检查停止：反转数达到 `target_reversals` 时 `stop_reason()` 为 `Some(ReversalTarget)`，即使该次回答同时达到 `max_valid_trials` 仍优先；否则有效试次数达到 `max_valid_trials` 时为 `Some(ValidTrialLimit)`。停止后再次调用 `respond` 不改变会话，只返回无操作 `Hold` 转移。访问器提供 `level()`、`valid_count()`、`reversal_count()`、`bound_hit_count()` 与 `stop_reason()`。

`Session::estimate()` 只为已停止会话报告数值阈值。原因优先级为：无有效回答 `NoValidResponses`、尚未停止 `NotStopped`、边界主导 `BoundDominated`（边界命中数至少占有效回答数一半：`bound_hit_count >= valid_count - valid_count / 2`）、可用反转不足 `InsufficientReversals`（丢弃最早的 `discard_initial_reversals` 个反转水平后剩余反转数少于 `min_used_reversals`）、还原后的几何均值不是有限正数 `UnrepresentableThreshold`、已估计 `Estimated`。阈值是所使用反转水平的几何均值：取 log10 均值后再用 `10^x` 还原，单位与会话水平相同。`log10_sd` 是这些 log10 值的样本标准差（分母 n−1），少于两个可用反转时为 `None`。缺失值用 `None`，绝不是 0；反转数不是置信区间。`algorithm_version` 为 `staircase-session-v1`，应与重放记录一起保存。

运行确定性合成示例和独立 Python 复算：

```sh
moon run examples/staircase_session --target js | python3 validation/staircase_session.py
```

示例丢弃首个反转 0.25，使用反转 0.5 与 0.25，报告阈值 `0.3535533905932738` 和 `log10_sd=0.2128603512745581`。`moon test staircase --deny-warn --target js` 运行规则与会话测试。`staircase` 包本身不拟合心理测量函数，不提供置信区间，不模拟观察者，也不跨频率汇总；独立的 `observer` 与 `fit` 包提供确定性模拟与 Weibull 似然拟合。任何包都不作临床解释。无效尝试、去重、持久化与恢复由宿主负责；每个有效回答只提交一次。

![连对六次下调两次，15 次有效应答中有 4 次反转，阈值待估。](../images/staircase-trajectory.svg)

*图版 4 · 阶梯轨迹与阈值报告契约（合成示意图，重建命令：`python3 validation/figures.py`）。图中 15 次有效回答只达到 4 次反转，未达到示例的 6 次反转或 40 次有效回答停止条件，因此不报告阈值。库已实现 `Streak::respond` 以及确定性 `Session`/`Session::estimate` 接口；图中轨迹仅作示意，不是库运行的逐次重放。[原尺寸 SVG](../images/staircase-trajectory.svg) · [形式化证明](../proof.md)*

### 模拟观察者与 Weibull 拟合（`observer`、`fit`）

`observer` 计算 `p(x) = γ + (1 − γ − δ)(1 − exp(−(x/T)^β))`，对严格位于 `(γ, 1 − δ)` 的目标正确率反解曲线，并用显式种子（`1..=2147483646`）以 `(48271 × state) mod 2147483647` 抽取确定性伯努利回答。`simulate_session` 重放 `@staircase.Session` 直到停止，保留逐试次水平、概率、均匀变量、转移与状态链。`fit` 在固定比率下对阈值的斜率最大化伯努利对数似然：先用 33 × 17 的 log10 网格粗搜，再用 8 邻域模式搜索精修（步长减半，步长至多 `1e-10` 或满 256 轮）；似然因子下限 `1e-15`，`at_boundary` 标记距任一界 `1e-9` 以内的拟合。结果为确定性点估计，不提供置信区间或临床解释。

```sh
moon run examples/psychometric --target js | python3 validation/psychometric.py
```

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

按呈现顺序读取 `plan.target_flags()`，`true` 用目标帧，`false` 用空白帧。种子为 1 时，重试若多抽一次，目标仍碰巧在第一时段，但新一题会提前推进到 `1291394886`，目标移到第二时段。[计划接口](api-reference.md#9-两时段计划) · [重放与误重抽测试](../../two_interval/plan_test.mbt) · [English](../user-guide.md#generate-and-replay-a-two-interval-plan-2ifc)

### 只提交有效应答

1. **准备。** 从已提交游标抽取待用 `Plan`，连同会话编号、题号、刺激条件、算法版本、前后状态和目标时段保留。已提交游标仍是 `state_before`。宿主需要重建计划时，先核对记录的算法版本，用 `State::new` 校验前状态，再从该状态生成计划，并核对记录的后状态和目标位置。
2. **重试。** 用独立的尝试编号和原因记录无效尝试。重试同一题时复用待用计划，游标和阶梯连对状态保持原值。
3. **接收。** 核对应答属于当前尝试、同一题尚未提交，再将选择与计划目标比较。答错但有效也要提交计划，并向 `Streak::respond` 传入 `correct=false`。将应答、`state_after` 和更新后的阶梯状态一起提交，并清除待用计划。下一题从已提交的新游标抽取。

运行 `moon test two_interval/commit.mbt.md --target all --deny-warn`。合成示例从连对状态 `Two` 开始。无效尝试后重试同一题时复用计划，游标仍是 `1`，连对状态仍是 `Two`。在本例中，首次有效应答无论答对还是答错，都将游标提交到 `48271`。答对返回 `Decrease`，答错返回 `Increase`。重复投递不再推进游标或阶梯。[可执行示例](../../two_interval/commit.mbt.md) · [English](../user-guide.md#commit-only-a-valid-response)

示例只使用内存。Science 返回计划与阶梯转移，宿主负责持久化、事务去重、会话历史、恢复与导出。库的证明覆盖规定输入下的一次计划抽取和阶梯规则，示例测试核对所演示的内存流程。[证明范围](../proof.md) · [会话与导出设计](../design.md)

### 呈现时间轴

计划指定目标和空白的先后顺序。宿主负责调度、输入、尝试编号和持久化，并分别记录预定时间、软件回调时间和实际发光时刻。

![两时段计划、软件回调与尚未测量的实际发光时刻分三行标示](../images/two-interval-timeline.svg)

*图版 5 · 两时段迫选时间轴（规划协议示意图，重建命令：`python3 validation/figures.py`）。不得将 `requestAnimationFrame` 软件回调当作物理发光时刻；真实亮度和光学时延须外部仪器实测。[原尺寸 SVG](../images/two-interval-timeline.svg) · [引擎设计](../design.md)*
