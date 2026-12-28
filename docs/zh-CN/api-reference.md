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

## 8. 三下一上阶梯规则 — `pu-007/gaborsight-science/staircase`

接口：[`staircase/pkg.generated.mbti`](../../staircase/pkg.generated.mbti) · 实现：[`staircase/rule.mbt`](../../staircase/rule.mbt) · 证明：[`docs/proof.md`](../proof.md)

- `pub(all) enum Streak { Zero; One; Two }`、`pub(all) enum Step { Hold; Increase; Decrease }`
- `pub fn Streak::respond(Self, correct~ : Bool) -> (Self, Step)` — 连对三次依次返回 `Hold`、`Hold`、`Decrease` 并清零，有效但答错返回 `(Zero, Increase)`。宿主判定有效性并仅提交一次。`Step` 只给调整方向，宿主应用步长、上下限并处理反转、停止和估计。


[可运行测试](../../staircase/rule_test.mbt) · `moon test staircase --deny-warn`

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
