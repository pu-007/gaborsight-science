# API 参考

[简体中文首页](../../README.zh-CN.md) · [文档索引](README.md) · [English](../api-reference.md) · [← 用户指南](user-guide.md) · [下一节：示例与图版 →](examples.md)

`pu-007/gaborsight-science` 各包均可脱离浏览器、DOM、系统时钟与数据库独立导入。以下签名与当前提交中编译器生成的 `pkg.generated.mbti` 一致。

除 `pixels_per_cell` 外，函数签名中列出的参数均须传入。

## 1. 根包 — `pu-007/gaborsight-science`

接口：[`pkg.generated.mbti`](../../pkg.generated.mbti) · 示例：[`examples/spacing/main.mbt`](../../examples/spacing/main.mbt)

- `pub(all) enum Spacing { Degrees(Double); Wavelengths(Double); Sigmas(Double) }`
- `pub fn Spacing::degrees(Self, frequency_cpd~ : Double, sigma_deg~ : Double) -> Double raise`
  - **单位与输入域**：`frequency_cpd > 0`（cpd，有限），`sigma_deg > 0`（度，有限），间距值 `>= 0`（有限）。
  - **返回值**：角间距（度）：`Wavelengths(n)` 返回 `n / frequency_cpd`，`Sigmas(n)` 返回 `n * sigma_deg`，`Degrees(d)` 返回 `d`。
  - **异常**：非有限值、非正频率或 `sigma_deg`、负间距、溢出或非零输入下溢为零时抛出错误。

## 2. 显示几何 — `pu-007/gaborsight-science/geometry`

接口：[`geometry/pkg.generated.mbti`](../../geometry/pkg.generated.mbti) · 详述：[`docs/geometry.md`](../geometry.md) · 示例：[`examples/geometry/main.mbt`](../../examples/geometry/main.mbt)

- `type Display` 是不透明类型，由 `Display::new` 构造。
- `pub(all) suberror GeometryError { InvalidInput(String); Unrepresentable; OutsideImage; Undersampled(pixels_per_cycle~ : Double) }`
- `pub fn Display::new(reference_mm~ : Double, reference_px~ : Double, distance_mm~ : Double) -> Self raise GeometryError`
  - **单位与输入域**：三者均为有限正 binary64 正规数（`mm` 与缓冲 `px`）。越界或下溢报 `Unrepresentable`。
- `pub fn Display::px_per_mm(Self) -> Double` — 返回像素密度 `ρ = reference_px / reference_mm`（px/mm）。
- `pub fn Display::width_deg(Self, width_px~ : Double) -> Double raise GeometryError` — 居中全宽 `width_px >= 0`（px）→ 视角（度）。
- `pub fn Display::width_px(Self, width_deg~ : Double) -> Double raise GeometryError` — 居中视角 `[0, 180)` 度 → 缓冲像素。
- `pub fn Display::position_deg(Self, offset_px~ : Double) -> Double raise GeometryError` — 单轴有符号像素坐标（向右/向上为正）→ 角坐标（度）。
- `pub fn Display::offset_px(Self, position_deg~ : Double) -> Double raise GeometryError` — 单轴角坐标 `(-90, 90)` 度 → 缓冲像素坐标。
- `pub fn Display::separation_deg(Self, a_px~ : Double, b_px~ : Double) -> Double raise GeometryError` — 同轴两点角距 `|θ(b) − θ(a)|`（度）。
- `pub fn Display::nyquist_cpd(Self, min_px~ : Double, max_px~ : Double) -> Double raise GeometryError` — 闭区间 `[min_px, max_px]` 上的 binary64 轴向 Nyquist 拒绝阈值 `T`（cpd）。
- `pub fn Display::check_sampling(Self, min_px~ : Double, max_px~ : Double, frequency_cpd~ : Double) -> Double raise GeometryError` — `0 < frequency_cpd < T` 时返回 `pixels_per_cycle`；`frequency_cpd >= T` 报 `Undersampled(pixels_per_cycle~)`。
- `pub fn check_bounds(image_width_px~ : Int32, image_height_px~ : Int32, center_x_px~ : Double, center_y_px~ : Double, width_px~ : Double, height_px~ : Double) -> Unit raise GeometryError` — 校验矩形不超出 `image_width_px × image_height_px` 缓冲范围，越界报 `OutsideImage`。

## 3. 光度 — `pu-007/gaborsight-science/photometry`

接口：[`photometry/pkg.generated.mbti`](../../photometry/pkg.generated.mbti) · 可运行指南：[`photometry/README.mbt.md`](../../photometry/README.mbt.md) · 示例：[`examples/photometry/main.mbt`](../../examples/photometry/main.mbt)

- `pub struct LinearLight { value : Double }`、`pub struct Srgb { value : Double }`（`.value` 只读，范围 `[0, 1]`）
- `pub(all) suberror PhotometryError { InvalidSrgb; InvalidLight; InvalidContrast; InvalidSample; ReversedExtrema; ZeroDenominator; OutOfRange; Underflow }`
- `pub fn LinearLight::new(Double) -> Self raise PhotometryError`
- `pub fn LinearLight::encode(Self) -> Srgb raise PhotometryError`
- `pub fn LinearLight::modulate(Self, contrast~ : Double, sample~ : Double) -> Self raise PhotometryError`
- `pub fn Srgb::new(Double) -> Self raise PhotometryError`
- `pub fn Srgb::decode(Self) -> LinearLight raise PhotometryError`
- `pub fn contrast_sensitivity(threshold~ : Double) -> Double raise PhotometryError` — **仅属于 `main` 上的 `0.6.0` 候选接口，已发布的 `0.5.0` 包尚未导出**（在安装 `0.5.0` 的消费者中调用会得到 `E4021`）。检测对比度阈值 `C ∈ (0, 1]` 的倒数对比度 `1/C`（无量纲）；非有限、非正或 `> 1` 抛出 `InvalidContrast`，倒数为无穷时抛出 `OutOfRange`。不直接把辨别任务的相对增量当作检测阈值。
- `pub fn michelson(minimum~ : LinearLight, maximum~ : LinearLight) -> Double raise PhotometryError`
- `pub fn ContrastPair::new(reference~ : Double, relative_increment~ : Double) -> Self raise ContrastPairError` 生成以参考值为几何中心的名义对比度对，返回只读的 `low`、`high`，均为 `Double`。[取值域、失败与可运行示例](contrast-pair.md)

构造值须有限且在 `[0, 1]`。在相对线性光域以 `contrast ∈ [0, 1]`、`sample ∈ [-1, 1]` 调制，越界报 `OutOfRange`，正值下溢报 `Underflow`。`encode` 与 `decode` 在该域与 sRGB 之间转换。Michelson 对比度为 `(maximum − minimum) / (maximum + minimum)`，反序报 `ReversedExtrema`，全黑报 `ZeroDenominator`。

## 4. 8 位灰度量化 — `pu-007/gaborsight-science/quantization`

接口：[`quantization/pkg.generated.mbti`](../../quantization/pkg.generated.mbti) · 可运行指南：[`quantization/README.mbt.md`](../../quantization/README.mbt.md) · 示例：[`examples/quantization/main.mbt`](../../examples/quantization/main.mbt)

- `pub(all) enum Mode { Nearest; Bayer4(x~ : Int32, y~ : Int32) }`
- `pub(all) suberror QuantizationError { NegativePixel(x~ : Int32, y~ : Int32) }`
- `pub fn gray8(@photometry.Srgb, mode~ : Mode) -> Byte raise QuantizationError` — 仅接收已编码的 `Srgb`，返回 `0..=255`；`Bayer4` 坐标为整帧左上角零基坐标，负值报 `NegativePixel`。

## 5. Gabor 单点采样 — `pu-007/gaborsight-science/gabor`

接口：[`gabor/pkg.generated.mbti`](../../gabor/pkg.generated.mbti) · 可运行指南：[`gabor/README.mbt.md`](../../gabor/README.mbt.md) · 示例：[`examples/gabor/main.mbt`](../../examples/gabor/main.mbt)

- `type Gabor` 是不透明类型。错误为 `pub(all) suberror GaborError { InvalidFrequency; InvalidSigmaU; InvalidSigmaV; InvalidDirection; InvalidPhase; InvalidPosition; Unrepresentable; Photometry(@photometry.PhotometryError) }`。
- `pub fn Gabor::new(frequency_cpd~ : Double, sigma_u_deg~ : Double, sigma_v_deg~ : Double, direction_deg~ : Double, phase_deg~ : Double, background~ : @photometry.LinearLight, contrast~ : Double) -> Self raise GaborError`
- `pub fn Gabor::sample(Self, x_deg~ : Double, y_deg~ : Double) -> @photometry.LinearLight raise GaborError` — 载频（cpd）和两轴 σ（度）须有限且为正，方向与相位（度）有限，对比度在 `[0, 1]`。`|fu| ≥ 2^51` 周期报 `Unrepresentable`。输入相对刺激中心的角偏移（`+x` 向右、`+y` 向上，度），返回 `LinearLight`。

## 6. 单目标灰度帧 — `pu-007/gaborsight-science/frame`

接口：[`frame/pkg.generated.mbti`](../../frame/pkg.generated.mbti) · 可运行指南：[`frame/README.mbt.md`](../../frame/README.mbt.md) · 示例：[`examples/generate_stimulus/main.mbt`](../../examples/generate_stimulus/main.mbt)

- `pub(all) struct Window { left_px : Int32; top_px : Int32; width_px : Int32; height_px : Int32 }`
- `pub(all) struct Target { frequency_cpd : Double; sigma_u_deg : Double; sigma_v_deg : Double; direction_deg : Double; phase_deg : Double; contrast : Double }`
- `pub(all) enum Mode { Nearest; Bayer4 }`
- `pub struct Sample { linear : @photometry.LinearLight; srgb : @photometry.Srgb }`
- `pub struct Frame { width_px : Int32; height_px : Int32; samples : ReadOnlyArray[Sample]; gray8 : Bytes }`
- `pub(all) suberror FrameError { InvalidSize; AreaOverflow; PixelLimit; Geometry(@geometry.GeometryError); SamplingX(@geometry.GeometryError); SamplingY(@geometry.GeometryError); Carrier(@gabor.GaborError); Encoding(@photometry.PhotometryError); Quantization(@quantization.QuantizationError) }`
- `pub fn generate_stimulus(display~ : @geometry.Display, width_px~ : Int32, height_px~ : Int32, window~ : Window, target~ : Target, background~ : @photometry.LinearLight, mode~ : Mode) -> Frame raise FrameError` — 帧与窗口宽高须为正，窗口左上角从零计，窗口越界报 `Geometry`，载频按轴检查，不足时报 `SamplingX` 或 `SamplingY`。限制 `width_px * height_px <= 4_194_304`，按行优先 `row * width_px + column` 存储。
- `pub struct LocalFrame { canvas_width_px; canvas_height_px; window : Window; pixels : Frame; background_srgb : @photometry.Srgb }` — `pixels` 仅含目标窗口，按窗口左上角行优先存储；`window` 保留原画布左上角零基位置。
- `pub(all) suberror LocalFrameError { LocalPixelLimit(requested_pixels~ : Int64, limit_pixels~ : Int32); Render(FrameError) }`
- `pub fn pixel_limit() -> Int32` — 当前输出上限为 `4_194_304` 点。
- `pub fn generate_local_stimulus(display~, canvas_width_px~, canvas_height_px~, window~, target~, background~, mode~) -> LocalFrame raise LocalFrameError` — 画布与窗口均以缓冲像素表示。检查画布与窗口尺寸、窗口边界及局部面积，只分配 `window.width_px * window.height_px` 个样本和字节。像素中心、视角及轴向 Nyquist 检查采用原画布。`Bayer4` 使用全幅坐标 `(window.left_px + column, window.top_px + row)`。资源错误报告 Int64 请求面积与上限；几何、载波、采样、编码和量化错误包装在 `Render(FrameError)`。

### 多 Gabor 布局

- `PlacedTarget { x_deg; y_deg; window; target }` 指定角坐标、独立的像素采样窗口与载波。角坐标以画布中心为原点，向右、向上为正，须在 (−90°, 90°) 内，换算后的中心须在窗口内部。
- `generate_layout` 返回 `Frame`；`generate_local_layout` 返回 `LocalFrame`。两者接受有序的 `ReadOnlyArray[PlacedTarget]`，空布局返回背景。局部输出沿用全幅坐标，像素上限按输出窗口计算，光度范围仅检查输出像素。
- `LayoutError` 包含 `Output(LocalFrameError)`、零基布局索引的 `Placement(index~, cause~)` 和全幅行列的 `CompositeLight(row~, column~, cause~)`。沿载波有效轴的采样检查覆盖每个刺激窗口。`Gabor::carrier_sample` 单独求 [−1, 1] 内的高斯载波值，可在公共背景上线性叠加后编码量化。[调用与回归](triplet.md)

## 7. Tumbling E 视标掩码 — `pu-007/gaborsight-science/tumbling_e`

接口：[`tumbling_e/pkg.generated.mbti`](../../tumbling_e/pkg.generated.mbti) · 包说明：[`tumbling_e/README.md`](../../tumbling_e/README.md) · 示例：[`examples/tumbling_e/main.mbt`](../../examples/tumbling_e/main.mbt)

- `pub(all) enum Opening { Right; Down; Left; Up }`、`pub(all) suberror MaskError { InvalidScale(Int32); OutOfBounds(row~ : Int32, column~ : Int32) }`
- `pub fn Opening::clockwise(Self) -> Self` — 顺时针转 90°。
- `pub fn Opening::foreground(Self, row~ : Int32, column~ : Int32, pixels_per_cell? : Int32) -> Bool raise MaskError` — `pixels_per_cell` 默认 `1`（范围 `1..=429496729`），行列范围 `0..<(5 * pixels_per_cell)`。

## 8. 三下一上阶梯规则、会话与阈值估计 — `pu-007/gaborsight-science/staircase`

接口：[`staircase/pkg.generated.mbti`](../../staircase/pkg.generated.mbti) · 实现：[`rule.mbt`](../../staircase/rule.mbt)、[`session.mbt`](../../staircase/session.mbt)、[`estimate.mbt`](../../staircase/estimate.mbt) · 证明：[`docs/proof.md`](../proof.md) · 示例：[`examples/staircase_session/main.mbt`](../../examples/staircase_session/main.mbt) · 独立复算：[`validation/staircase_session.py`](../../validation/staircase_session.py)

- `pub(all) enum Streak { Zero; One; Two }` 与 `pub(all) enum Step { Hold; Increase; Decrease }`（`#derive(Eq, @debug.Debug)`）。
- `pub fn Streak::respond(Self, correct~ : Bool) -> (Self, Step)` — 连对三次依次返回 `Hold`、`Hold`、`Decrease` 并清零，有效但答错返回 `(Zero, Increase)`。宿主判定有效性并仅提交一次。`Step` 只给调整方向，可用于自定义步长规则，或改用下方受检会话。
- `pub let algorithm_version : String` 为 `staircase-session-v1`，应随会话与重放记录保存。
- `pub(all) enum StepDomain { Geometric(decrease_ratio~ : Double, increase_ratio~ : Double); Linear(decrease_step~ : Double, increase_step~ : Double) }` 选择步长域。`Geometric` 将正水平乘以无量纲比值（`0 < decrease_ratio < 1`、`increase_ratio > 1`）；`Linear` 在水平同单位下加减正增量（`decrease_step > 0`、`increase_step > 0`）。
- `pub(all) enum StopReason { ReversalTarget; ValidTrialLimit }` 在停止后以 `Some(reason)` 返回；`None` 表示仍在进行。
- `pub(all) suberror StaircaseError { InvalidStartLevel; InvalidMinLevel; InvalidMaxLevel; InvalidBounds; StartOutsideBounds; InvalidDecreaseRatio; InvalidIncreaseRatio; InvalidDecreaseStep; InvalidIncreaseStep; InvalidTargetReversals; InvalidMaxValidTrial; InvalidDiscardReversals; InvalidMinUsedReversals; IncompatibleReversalCounts }` 标明被拒绝的配置类别。
- `pub struct SessionConfig { start_level; min_level; max_level; step_domain; target_reversals; max_valid_trials; discard_initial_reversals; min_used_reversals }`（水平为 `Double`，计数为 `Int32`；比值或步长位于 `step_domain` 内）。
- `pub fn SessionConfig::new(start_level~, min_level~, max_level~, step_domain~, target_reversals~, max_valid_trials~, discard_initial_reversals~, min_used_reversals~) -> Self raise StaircaseError`
  - **单位与输入域**：`start_level`、`min_level`、`max_level` 为同一调用方单位下的有限正水平，满足 `min_level <= start_level <= max_level` 且 `min_level < max_level`。`Geometric` 比值为有限数，`0 < decrease_ratio < 1`、`increase_ratio > 1`；`Linear` 步长为水平同单位的有限正数（分别以 `InvalidDecreaseRatio`、`InvalidIncreaseRatio`、`InvalidDecreaseStep`、`InvalidIncreaseStep` 拒绝）。计数满足 `target_reversals >= 1`、`max_valid_trials >= 1`、`discard_initial_reversals >= 0`、`min_used_reversals >= 1`，且 `discard_initial_reversals + min_used_reversals <= target_reversals`。
- `type Session` 不透明。`Session::new(config : SessionConfig) -> Session` 从 `start_level` 与 `Zero` 连对状态开始，计数清零。
  - `Session::level(Self) -> Double` 返回当前水平。
  - `Session::valid_count(Self) -> Int32`、`Session::reversal_count(Self) -> Int32`、`Session::bound_hit_count(Self) -> Int32` 与 `Session::stop_reason(Self) -> StopReason?` 提供审计状态。
  - `pub struct Transition { step : Step; level_before : Double; level_after : Double; moved : Bool; reversal : Bool }`。
  - `Session::respond(Self, correct~ : Bool) -> (Self, Transition)` 消费一次有效回答。`Hold` 保持水平；`Decrease` 在 `Geometric` 下乘 `decrease_ratio`、在 `Linear` 下减 `decrease_step`；`Increase` 乘 `increase_ratio` 或加 `increase_step`；结果夹到 `[min_level, max_level]`。非 `Hold` 请求的未夹取目标 `<= min_level` 或 `>= max_level` 记一次边界命中。只有实际移动才建立方向；夹取后未移动的请求不改变方向，也不产生反转。仅实际移动方向变化时计为反转，记录的水平为 `level_before`。每次有效回答后检查停止：达到 `target_reversals` 返回 `ReversalTarget`，即使同一次回答也达到 `max_valid_trials` 仍优先；否则达到 `max_valid_trials` 返回 `ValidTrialLimit`。停止后 `respond` 返回原会话和无操作 `Hold` 转移。
- `pub(all) enum EstimateReason { Estimated; NoValidResponses; NotStopped; InsufficientReversals; BoundDominated; UnrepresentableThreshold }`（`#derive(Eq, @debug.Debug)`）。
- `pub struct Estimate { reason; threshold : Double?; log10_sd : Double?; valid_count; reversal_count; used_reversal_count; bound_hit_count }`。
- `Session::estimate(Self) -> Estimate` — 优先级：零有效回答返回 `NoValidResponses`；会话尚未停止返回 `NotStopped`；边界命中至少占有效回答半数（`bound_hit_count >= valid_count - valid_count / 2`）返回 `BoundDominated`；丢弃最早的 `discard_initial_reversals` 个反转水平后，剩余少于 `min_used_reversals` 返回 `InsufficientReversals`；还原后的几何均值不是有限正数返回 `UnrepresentableThreshold`；否则返回 `Estimated`。`threshold` 为所使用反转水平的几何均值（log10 均值经 `10^x` 还原），单位与水平相同。`log10_sd` 为这些 log10 值的样本标准差（分母 n−1），少于两个可用反转时为 `None`。缺失值用 `None`，绝不以 0 补缺；反转数不是置信区间。估计量不代表临床有效性，不做心理测量函数拟合或跨频率汇总；模拟观察者与独立的 Weibull 拟合见第 12、13 节。无效尝试、去重、存储与恢复由宿主负责。

[可运行测试](../../staircase/rule_test.mbt) · [会话测试](../../staircase/session_test.mbt) · [可运行示例](../../examples/staircase_session/main.mbt) · `moon test staircase --deny-warn`

## 9. 两时段计划

导入 `pu-007/gaborsight-science/two_interval`。

- `algorithm_version : String` 当前为 `minstd-rand-2ifc-v1`。保存计划时记录此版本，重建前核对。
- `pub(all) enum Interval { First; Second }` 按呈现顺序表示目标或宿主记录的选择。
- `pub(all) suberror StateError { InvalidState(Int64) }` 保留被拒绝的原始状态。
- `State::new(value : Int64) -> State raise StateError` 接受 `1` 至 `2147483646`（含端点）的无量纲种子或已记录状态，其他输入抛出 `InvalidState(value)`。构造不抽样，原整数可从 `State.value` 读取。
- `State::plan(Self) -> Plan` 返回不可变字段 `state_before`、`state_after` 和 `target_interval`。用 Int64 计算一次 `(48271 × state_before.value) mod 2147483647`。结果小于等于 `1073741823` 取 `First`，更大则取 `Second`。v1 将合法输出域等分，短序列仍可连续出现同一目标位置。
- `Plan::target_flags(Self) -> (Bool, Bool)` 按呈现顺序返回两个目标标志。重试读取同一 `Plan`，调用此方法不抽样。题号、尝试号、条件、版本核验和时序由宿主维护。

将 `state_after` 保留在待用计划内，宿主接收有效应答时才将其提交为下一游标。`State::plan` 和 `Streak::respond` 只返回计算值，宿主负责筛选事件、原子提交、持久化与导出。[提交流程](user-guide.md#只提交有效应答) · [可运行的内存示例](../../two_interval/commit.mbt.md)

递推来自 C++ 的非密码伪随机生成器 `std::minstd_rand`。本接口显式拒绝零和越界状态。[算法规范](https://eel.is/c++draft/rand.predef) · [生成接口](../../two_interval/pkg.generated.mbti) · [已知向量测试](../../two_interval/plan_test.mbt) · [重放示例](user-guide.md#生成并重放两时段计划)

## 10. 拥挤字母阵列 — `pu-007/gaborsight-science/crowding`

接口：[`crowding/pkg.generated.mbti`](../../crowding/pkg.generated.mbti) · 包说明：[`crowding/README.md`](../../crowding/README.md) · 示例：[`examples/crowding_array/main.mbt`](../../examples/crowding_array/main.mbt) · 独立核对：[`validation/crowding.py`](../../validation/crowding.py)

- `pub let algorithm_version : String` 为 `crowding-letter-array-v1`；`pub let contrast_definition : String` 记录 `Lmin = L0 * (1 - contrast) / (1 + contrast)`。
- `pub fn opening_for_trial(trial_id~ : Int32) -> @tumbling_e.Opening` 按题号 `1, 2, 3, 0` 对 4 取模循环 `Right, Down, Left, Up`；负题号按同一周期回绕。
- `pub(all) suberror CrowdingError { InvalidLetterSize; InvalidGapRatio; InvalidGridSize; InvalidContrast; Clipped; PixelLimit(requested_pixels~ : Int64, limit_pixels~ : Int32); Geometry(@geometry.GeometryError); Photometry(@photometry.PhotometryError); Quantization(@quantization.QuantizationError); Mask(@tumbling_e.MaskError) }`。
- `pub struct Condition { opening; letter_size_deg; gap_ratio; grid_n; contrast }` 由 `Condition::new(opening~, letter_size_deg~, gap_ratio~, grid_n~, contrast~) -> Self raise CrowdingError` 校验构造。
  - **输入域。** 视标边长须有限且为正，中心距比须有限且 `> 1`，`grid_n` 须为正奇整数，对比度须有限且位于 `[0, 1]`；拒绝时抛出对应构造错误。
  - `Condition::center_spacing_deg(Self) -> Double` 返回 `letter_size_deg * gap_ratio`；`edge_gap_deg(Self) -> Double` 返回 `letter_size_deg * (gap_ratio - 1)`；`extent_deg(Self) -> Double` 返回方形半边长 `((grid_n - 1) / 2) * center_spacing + letter_size / 2`。
  - `Condition::foreground_light(Self, background~ : @photometry.LinearLight) -> @photometry.LinearLight raise CrowdingError` 返回压暗后的最小线性光 `L0 * (1 - contrast) / (1 + contrast)`。
- `window(display~, canvas_width_px~, canvas_height_px~, condition~) -> @frame.Window raise CrowdingError` 把角半宽换算为缓冲像素，相对画布中心向外对称取整；越界报 `Clipped`，几何失败报 `Geometry`。
- `pub struct ArrayFrames { window : @frame.Window; absent : Bytes; present : Bytes; background_gray8 : Byte; foreground_gray8 : Byte }`。
- `generate_frames(display~, canvas_width_px~, canvas_height_px~, condition~, background~) -> ArrayFrames raise CrowdingError` 以最近邻量化生成同一窗口的两份 gray8 缓冲：`absent` 只隐藏中心视标并保留外围阵列，`present` 显示全部视标。窗口超过 `frame.pixel_limit()` 报 `PixelLimit`；几何、掩码、光度与量化错误均显式传播，不返回部分帧。

## 11. 移图 Gabor 方向 — `pu-007/gaborsight-science/moving_gabor`

接口：[`moving_gabor/pkg.generated.mbti`](../../moving_gabor/pkg.generated.mbti) · 包说明：[`moving_gabor/README.md`](../../moving_gabor/README.md) · 示例：[`examples/moving/main.mbt`](../../examples/moving/main.mbt) · 独立核对：[`validation/moving_gabor.py`](../../validation/moving_gabor.py)

- `pub let algorithm_version : String` 为 `moving-gabor-direction-v1`。
- `pub(all) enum Direction { Left; Right; Up; Down }` 与 `pub(all) enum Axis { Horizontal; Vertical }` 派生 `Eq` 和 `Debug`。
- `pub fn direction_for_trial(trial_id~ : Int32) -> Direction` 按题号 `1, 2, 3, 0` 对 4 取模循环 `Left, Right, Up, Down`；负题号按同一周期回绕。
- `Direction::axis(Self) -> Axis` 把左右方向映射为 `Horizontal`、上下方向映射为 `Vertical`；`Direction::carrier_direction_deg(Self) -> Double` 在水平轴为 `0.0`、垂直轴为 `90.0`；`Direction::target_interval(Self) -> @two_interval.Interval` 把 `Left`/`Down` 映射为 `First`，`Right`/`Up` 映射为 `Second`。
- `pub(all) suberror MovingGaborError { InvalidShift; InvalidGap; InvalidSupportRadius; InvalidFrequency; InvalidSigmaU; InvalidSigmaV; InvalidContrast; InvalidPhase; Clipped; Geometry(@geometry.GeometryError); Layout(@frame.LayoutError) }`。
- `pub struct Condition { direction; shift_deg; gap_deg; support_radius_deg; frequency_cpd; sigma_u_deg; sigma_v_deg; contrast; phase_deg }` 由 `Condition::new(direction~, shift_deg~, gap_deg~, support_radius_deg~, frequency_cpd~, sigma_u_deg~, sigma_v_deg~, contrast~, phase_deg~) -> Self raise MovingGaborError` 校验构造。偏移、间隔与支撑半径须有限且位于 `(0, 90)` 度，频率与两轴 σ 须有限且为正，对比度须有限且位于 `[0, 1]`，相位须有限。
- `Condition::target(Self) -> @frame.Target` 返回共用载波，其 `direction_deg` 由位移轴推导。
- `pub struct Layout { reference_a : @frame.PlacedTarget; reference_b : @frame.PlacedTarget; shifted : @frame.PlacedTarget; window : @frame.Window }`。
- `layout(display~, canvas_width_px~, canvas_height_px~, condition~) -> Layout raise MovingGaborError` 在水平位移时把两参考置于 `(0, ±gap)`、垂直位移时置于 `(∓gap, 0)`，偏移目标置于所选方向 `shift_deg` 处。每个支撑为角中心 ± 支撑半径向外取整的方形窗口，并返回并集窗口；越过画布报 `Clipped`。
- `generate_local_frame(display~, canvas_width_px~, canvas_height_px~, condition~, background~, mode~ : @frame.Mode) -> @frame.LocalFrame raise MovingGaborError` 通过 `frame.generate_local_layout` 渲染 `[reference_a, reference_b, shifted]`；帧布局、采样与合成错误包在 `Layout` 中。

## 12. 模拟观察者与会话模拟 — `pu-007/gaborsight-science/observer`

接口：[`observer/pkg.generated.mbti`](../../observer/pkg.generated.mbti) · 包说明：[`observer/README.md`](../../observer/README.md) · 示例：[`examples/psychometric/main.mbt`](../../examples/psychometric/main.mbt) · 独立核对：[`validation/psychometric.py`](../../validation/psychometric.py)

- `pub let algorithm_version : String` 为 `observer-weibull-minstd-v1`。
- `pub(all) suberror ObserverError { InvalidThreshold; InvalidSlope; InvalidGuessRate; InvalidLapseRate; InvalidRates; InvalidLevel; InvalidAccuracy; InvalidSeed; Unrepresentable }`（`#derive(Eq, @debug.Debug)`）。
- `pub struct Curve { threshold; slope; guess_rate; lapse_rate }` 使用 Weibull 曲线 `p(x) = gamma + (1 - gamma - delta) * (1 - exp(-(x / threshold)^slope))`。
  - `Curve::new(threshold~, slope~, guess_rate~, lapse_rate~) -> Self raise ObserverError` 要求 `threshold` 与 `slope` 有限且为正，猜测率与失误率有限且位于 `[0, 1)` 并满足 `guess_rate + lapse_rate < 1`；拒绝时分别报 `InvalidThreshold`、`InvalidSlope`、`InvalidGuessRate`、`InvalidLapseRate`、`InvalidRates`。
  - `Curve::probability(level~) -> Double raise ObserverError` 接收与阈值同单位的有限非负水平（`InvalidLevel`），结果离开 `[0, 1]` 时报 `Unrepresentable`。
  - `Curve::level_for_accuracy(accuracy~) -> Double raise ObserverError` 对严格位于 `(guess_rate, 1 - lapse_rate)` 内的有限目标正确率反解曲线，使用 `-ln(1 - fraction)`，返回有限正水平；目标不可达报 `InvalidAccuracy`，结果非有限或非正报 `Unrepresentable`。
- `pub struct Observer { curve; state }` 是确定性伯努利观察者，由 `Observer::new(curve~, seed~) -> Self raise ObserverError` 构造；种子须满足 `1 <= seed <= 2147483646`（`InvalidSeed`）。`Observer::state() -> Int64` 与 `Observer::curve() -> Curve` 暴露状态与曲线。
- `Observer::respond(level~) -> (Observer, Response) raise ObserverError` 计算 `probability(level)`，并始终以 `(48271 * state_before) mod 2147483647` 在 `Int64` 中推进一次状态；`uniform = (state_after - 1) / 2147483646`，`correct = uniform < probability`。`Response` 记录 `level`、`correct`、`probability`、`uniform`、`state_before` 和 `state_after`。不读取宿主时钟或全局随机源；后继状态越域时报 `Unrepresentable`。
- `pub struct SimulatedTrial { index; level_before; probability; uniform; correct; step : @staircase.Step; level_after; moved; reversal; state_before; state_after }` 与 `pub struct Simulation { curve; config; seed; trials : Array[SimulatedTrial]; estimate : @staircase.Estimate; stop_reason : @staircase.StopReason?; final_level }`。
- `simulate_session(curve~, config~, seed~) -> Simulation raise ObserverError` 从 `config` 启动 `@staircase.Session`，在当前水平抽取一次观察者回答并提交一次有效回答，直到 `Session::stop_reason()` 非 `None`。每条记录保留水平、概率、均匀变量、转移标志与状态链以供独立重放；`estimate` 与 `stop_reason` 为停止会话的值。

[可运行示例](../../examples/psychometric/main.mbt) · [测试](../../observer/observer_test.mbt) · `moon test observer --deny-warn`

## 13. Weibull 似然拟合 — `pu-007/gaborsight-science/fit`

接口：[`fit/pkg.generated.mbti`](../../fit/pkg.generated.mbti) · 包说明：[`fit/README.md`](../../fit/README.md) · 示例：[`examples/psychometric/main.mbt`](../../examples/psychometric/main.mbt) · 独立核对：[`validation/psychometric.py`](../../validation/psychometric.py)

- `pub let algorithm_version : String` 为 `weibull-fit-grid-v1`。
- `pub(all) suberror FitError { InvalidGuessRate; InvalidLapseRate; InvalidRates; InvalidThresholdBounds; InvalidSlopeBounds; InvalidLevel; NoObservations; NonFiniteLikelihood; UnrepresentableCurve }`（`#derive(Eq, @debug.Debug)`）。
- `pub struct FitConfig { guess_rate; lapse_rate; threshold_min; threshold_max; slope_min; slope_max }` 由 `FitConfig::new(guess_rate~, lapse_rate~, threshold_min~, threshold_max~, slope_min~, slope_max~) -> Self raise FitError` 构造。固定比率遵循与 `Curve` 相同的 `[0, 1)` 与和小于 1 的规则；阈值与斜率界须有限、为正且严格 `min < max`（`InvalidThresholdBounds`、`InvalidSlopeBounds`）。
- `pub struct Observation { level; correct }` 由 `Observation::new(level~, correct~) -> Self raise FitError` 构造；`level` 须有限且非负（`InvalidLevel`）。
- `pub struct Fit { curve : @observer.Curve; log_likelihood : Double; evaluations : Int32; at_boundary : Bool }`。
- `fit_weibull(observations : ReadOnlyArray[Observation], config~) -> Fit raise FitError` 在固定猜测率与失误率下最大化伯努利对数似然：先在配置界内用 33 个 log10 阈值 × 17 个 log10 斜率的确定性网格粗搜，再以 8 邻域模式搜索精修；每轮无改进才把两轴 log10 步长减半，两轴步长均不超过 `1e-10` 或满 256 轮时停止。每项似然因子 `q` 在取 `ln` 前夹到 `[1e-15, 1 - 1e-15]`；`evaluations` 统计每次似然评估；拟合的 log10 阈值或斜率距任一边界不超过 `1e-9` 时 `at_boundary` 为真。空观测报 `NoObservations`，非有限和报 `NonFiniteLikelihood`，最终曲线无法通过 `Curve::new` 报 `UnrepresentableCurve`。拟合是确定性点估计，不提供置信区间，也不作临床声明。

[可运行示例](../../examples/psychometric/main.mbt) · [测试](../../fit/fit_test.mbt) · `moon test fit --deny-warn`
