# 视觉心理物理方法与约定

角间距、显示几何、光度、Gabor 采样、灰度量化、单帧生成、Tumbling E 掩码和三下一上计数见[组合式设计](composition.md)。以下也记录后续实现的设计基线。任何默认值都不能作为临床处方。

## 从屏幕到视角

从 [geometry 包](../geometry/pkg.generated.mbti) 的 `Display::new` 开始。[输入域与独立复算](geometry.md) 说明角端点、图像边界、局部导数和拒绝条件。[全屏示例](../examples/geometry/main.mbt) 可用 `moon run examples/geometry` 单独执行。

假定平面屏幕、眼睛正对屏幕中心、正方形像素，视距 D 以 mm 计。用已知宽度的物体（如宽 85.60 mm 的 ID-1 卡片）对齐，记录对应的绘图缓冲区像素数 N。密度 ρ = N / 85.60，单位 px/mm。网页需保存 CSS 尺寸与实际缓冲区尺寸的比例，避免重复乘设备像素比。改变缩放、屏幕或观看距离后重新校准。

- 居中、宽度为 P 像素的刺激所张视角为 `2 atan(P / (2ρD)) · 180/π`。其逆为 `2ρD tan(απ/360)`。
- 相对于中心的单侧坐标采用 `atan(x/(ρD)) · 180/π`。离轴两点的角距取两者角坐标之差的绝对值。大视野不能把中心每度像素数当作全屏常量。
- 载频 f 的单位为 cycles/degree（cpd），波长 λ = 1/f 度。σ 是沿指定轴的高斯标准差，独立于 f。`Spacing` 表示从目标中心到一个侧翼中心的距离。`Wavelengths(n)` 返回 n/f，`Sigmas(n)` 返回 nσ，`Degrees(d)` 返回 d。输入频率和 σ 必须有限且为正，间距有限且非负，转换溢出或非零输入下溢为零时抛出错误。
- 例子中 f = 6、σ = 0.7°，则 3λ = 0.5°、3σ = 2.1°。零距离可用于换算，实验协议还须检查重叠、视野截断和采样限制。对局部频率达到或超过 Nyquist 极限的刺激拒绝呈现，并记录可用的像素/周期。

## Gabor 的单点采样

[Gabor::sample](../gabor/pkg.generated.mbti) 接受以刺激中心为原点的角坐标，x 向右，y 向上，单位为度。[示例](../examples/gabor/main.mbt)按网格像素中心取样。θ（`direction_deg`）表示空间频率向量从 x 正轴逆时针旋转的角度，和条纹方向垂直。φ（`phase_deg`）是相加的载波相位。两角以度输入，公式中三角运算用弧度。σu、σv 分别沿载波变化方向和条纹方向定义。

```text
u = x cos θ + y sin θ
v = −x sin θ + y cos θ
e = exp(−0.5 · ((u/σu)² + (v/σv)²))
g = e · cos(2πfu + φ)
L = L0 · (1 + Cg)
```

[读图时](gallery.md)先比较左右两列，固定零相位，只改变 θ。令 f = 2 cpd，θ 从 0° 变为 90°，载波的四分之一周期位移就从沿 x 的 0.125° 转到沿 y 的 0.125°。中列另把 φ 改为 60°，中心 `g = cos(π/3) = 0.5`，故 `L = 0.5 × (1 + 0.4 × 0.5) = 0.6`。

C 是名义载波 Michelson 对比度，范围 [0,1]。有限包络、相位和离散采样会改变实际极值。用实际极值计算的 `(Lmax−Lmin)/(Lmax+Lmin)` 可能与 C 不同。线性背景 L0 必须满足输出范围约束，L0 = 0.5 时单个刺激可覆盖全范围。sRGB 编码值 0.5 对应线性值约 0.214，二者不能混用。

## 从线性光到 8 位灰度

从源码根目录运行 `moon run examples/quantization --target native | python3 validation/quantization.py`。两种量化方式都应报告 `integer mismatches=0`。

对 [0,1] 中的 sRGB 码值 s，s ≤ 0.04045 时解码为 s/12.92，其余取 `((s+0.055)/1.055)^2.4`。编码时，L ≤ 0.0031308 取 12.92L，其余取 `1.055 L^(1/2.4) − 0.055`。[photometry](../photometry/README.mbt.md) 提供单通道编解码和线性域调制。

对 `Gabor::sample` 返回的线性光调用一次 `LinearLight::encode`，再将 `Srgb` 传给 [quantization 的 gray8](../quantization/README.mbt.md)，得到 0 至 255 的 `Byte`。已有 `Srgb` 时直接量化。`Nearest` 将 `255s` 舍入到最近整数，恰好半级时向上取整。`Bayer4(x~, y~)` 以整幅缓冲区左上角为固定原点，x 向右、y 向下，按 4×4 阈值表有序抖动。裁块需加回偏移，负坐标报 `NegativePixel`，实际宽高由调用方检查。

线性光 `0.5` 编码后约为 `0.735357`，就近量化得到 188。[Gabor 教程图](gallery.md)为便于检查线性样本，直接将 `255L` 舍入到最近整数，中点取偶，背景为 128。该图未调用 `gray8`。这两种数值都不能替代光度计实测。

## 单目标灰度帧

用 [generate_stimulus](../frame/README.mbt.md) 在矩形窗口中生成一个 Gabor，窗外填背景。宽、高和窗口位置以缓冲像素为单位。图像左上角是第 0 行、第 0 列，行号向下递增，列号向右递增。采样时取像素中心与窗口中心的角坐标之差，角坐标的 y 轴向上。裁出局部图块时，Bayer 抖动仍用整帧坐标，不能从图块左上角重新计数。

整帧的像素上限为 4,194,304。[局部输出](../frame/README.mbt.md#只生成局部窗口)按实际窗口面积检查同一上限。在 3840×2160 画布上可以生成合法的目标窗口，仍使用全画布几何和 Bayer 相位。调用方按相同量化模式填充窗外背景。

运行 `moon run examples/generate_stimulus | python3 validation/frame.py`，七个场景的 42,461 个灰度码应全部匹配。`center` 的 5×5 帧按行存储，中心点的零基行号和列号都是 2。前两行各有 5 个像素，所以中心点的索引为 `2 × 5 + 2 = 12`。该点的相对线性光为 0.7，经一次 sRGB 编码后就近量化得 218。`samples` 保留量化前的线性光与 sRGB，不能用 `gray8 / 255` 还原线性光。

## 多刺激叠加

[多刺激布局](triplet.md)在共享背景上叠加窗口内的调制量 `L0 · (1 + Σ Ci gi)`。每个刺激的角坐标与像素采样窗口独立输入。先检查叠加光量范围，再做一次 sRGB 编码和量化。越界与下溢显式失败。复现时独立保存目标与侧翼的对比度、位置、相位、方向、包络和窗口。

## 移图与拥挤协议

`moving_gabor` 用两个固定参考 Gabor（水平位移时位于 `(0, ±gap_deg)`，垂直位移时位于 `(∓gap_deg, 0)`）和一个沿四方向偏移 `shift_deg` 的中心 Gabor 组成一帧。载波方向随位移轴取 0° 或 90°，每个目标的支撑窗为角中心 ± `support_radius_deg` 向外取整的方形窗口，三者窗口取并集后共享背景叠加。`Direction::target_interval` 把 Left/Down 对应第一时段、Right/Up 对应第二时段；题号 1,2,3,0 对 4 取模依次为 Left、Right、Up、Down。

`crowding` 生成居中 `grid_n × grid_n`（奇数格）的 Tumbling E 阵列。中心距为 `letter_size_deg × gap_ratio`，边缘间隙为 `letter_size_deg × (gap_ratio − 1)`，方形半宽为 `((grid_n − 1)/2) × 中心距 + 边长/2`，窗口相对画布中心向外取整。背景保持最大线性光 `L0`，字母取 `Lmin = L0 (1 − C)/(1 + C)`，满足 `(L0 − Lmin)/(L0 + Lmin) = C`。`absent` 隐藏中心字母而保留外围阵列，`present` 显示中心字母；两者由最近邻量化产生 8 位灰度。题号 1,2,3,0 对 4 取模依次为 Right、Down、Left、Up。

## 检测、辨别与估计（部分实现）

单目标检测使用两个时段的迫选任务（2IFC）。[计划接口](zh-CN/user-guide.md#生成并重放两时段计划)从显式状态确定一个目标时段，另一时段显示背景。算法将合法后继状态均分给两个时段，给定种子时顺序确定。证明核对每题恰一目标，跨题抽样质量另需验证。侧向掩蔽任务在两个时段均显示相同侧翼，仅在目标时段叠加中心光栅。固定每个条件的间距、侧翼对比度和朝向，改变中心对比度，另测无侧翼基线。条件间保持曝光与时段间隔一致。记录各自阈值及其比值，不能把调整间距得到的阈值混入对比度结果。多频率测量按频率独立估计阈值 T，只有 T 有效且在 `(0,1]` 内时才通过 `@photometry.contrast_sensitivity(threshold=t)`（`t` 为阈值 T） 报告敏感度 1/T（该函数自 `0.6.0` 发布起可用，更早的 `0.5.0` 尚无）；相对增量 Δ 需结合参考对比度换算，不能直接当作检测阈值。

`Streak::respond` 只消费有效回答。对、对、对分别产生 Hold、Hold、Decrease，第三次后清零。任一次错误都清零并 Increase。方向指物理刺激强度，检测任务中调低目标对比度通常会使任务更难。连续六次正确恰好执行两次下降。该规则不包含首次反转前的特殊策略。

在固定答对概率 p、独立应答、等步长且无边界的理想模型下，每组在首次错误或第三次正确结束，下调概率 p³，上调概率 1−p³，零漂移名义点为 2^(−1/3) ≈ 0.7937。实际强度会随答题改变。有限步长、上下界、猜测、失误和停止规则均会影响估计。不能承诺某个短会话达到该正确率。

`SessionConfig` 与 `Session` 在 `Streak::respond` 之上实现可重放的 3-down/1-up 会话。构造时显式声明步长域（`StepDomain::Geometric(decrease_ratio~, increase_ratio~)` 提供无量纲乘数比，`StepDomain::Linear(decrease_step~, increase_step~)` 提供与水平同单位的加性步长）、起点、闭区间上下界、目标反转数、有效试次上限、丢弃的初始反转数和最少可用反转数。检查拒绝非有限或非正的水平、`min_level >= max_level`、起点越界、非法比值（`0 < decrease_ratio < 1`、`increase_ratio > 1`）或非法线性步长（两者有限且为正），以及非法或互相矛盾的计数。水平单位由调用方选定（例如线性对比度或角度），乘数比无量纲，加性步长与水平同单位，同一数字不能兼作两种量。

有效回答由宿主筛选，每个有效回答只提交一次 `Session::respond(correct~)`。方向规则沿用 `Streak::respond`：三次连续正确请求 `Hold`、`Hold`、`Decrease`，一次错误请求 `Increase`。`Geometric` 下 `Decrease` 将水平乘 `decrease_ratio`（0 < r < 1）、`Increase` 乘 `increase_ratio`（> 1）；`Linear` 下 `Decrease` 减 `decrease_step`、`Increase` 加 `increase_step`；结果再夹到闭区间边界。非 `Hold` 请求的未夹取目标 `<= min_level` 或 `>= max_level` 时记一次边界命中；若夹取后水平未变则不产生移动，也不建立方向。只有实际移动才更新方向；实际移动方向与上次不同才计为反转，反转水平记录改变方向前的水平。上下界、步长和反转均不读取时钟或宿主随机数。

每次有效回答后先检查停止：反转数达到 `target_reversals` 时停止原因为 `ReversalTarget`，即使同一次回答也达到 `max_valid_trials` 仍优先返回该项；否则有效试次数达到 `max_valid_trials` 时停止为 `ValidTrialLimit`。停止后的 `respond` 不再改变状态，返回原会话和无移动、无反转的 `Hold` 转移。会话公开当前水平、有效数、反转数、边界命中数和显式停止原因。

`Session::estimate` 仅在会话停止后返回数值阈值。原因优先级为：无有效回答 `NoValidResponses`、尚未停止 `NotStopped`、边界主导 `BoundDominated`、可用反转不足 `InsufficientReversals`、几何均值还原后不是有限正数 `UnrepresentableThreshold`、已估计 `Estimated`。边界主导的精确规则是边界命中数至少为有效回答数的一半（`bound_hit_count >= valid_count - valid_count / 2`）。估计前丢弃最早的 `discard_initial_reversals` 个反转水平；若剩余反转数少于 `min_used_reversals` 则返回 `InsufficientReversals`。`threshold` 为所使用反转水平的几何均值，即先在 log10 域取均值再以 10 的幂还原，单位与会话水平相同；`log10_sd` 为这些 log10 值的样本标准差（分母 n−1），少于两个可用反转时缺失。缺失阈值和离散度用 `None`，不用 0 补缺，反转数也不是置信区间。实现常量 `algorithm_version = "staircase-session-v1"` 应随会话记录保存。该估计量只描述给定有效回答序列的反转水平，不拟合心理测量函数，不提供置信区间、跨频率汇总或临床解释；无效尝试、去重、持久化和恢复由宿主负责。

[示例](../examples/staircase_session/main.mbt)与[独立复算](../validation/staircase_session.py)核对 3-down/1-up 步进、反转、首次反转丢弃和估计值；黑盒测试另覆盖六次连对、边界夹取、全部配置错误与估计失败原因（包括无法表示的阈值）。

### 模拟观察者与心理测量拟合

`observer` 用 Weibull 曲线 `p(x) = γ + (1 − γ − δ)(1 − exp(−(x/T)^β))`，其中 `T > 0` 为阈值、`β > 0` 为斜率、猜测率 `γ` 与失误率 `δ` 有限且位于 `[0, 1)`、`γ + δ < 1`。`Curve::probability` 对有限非负水平求值；`Curve::level_for_accuracy` 对严格位于 `(γ, 1 − δ)` 的正确率反解 `T·(−ln(1 − (a − γ)/(1 − γ − δ)))^(1/β)`。`Observer` 以 `1..=2147483646` 的显式种子初始化，每次 `respond` 都用 `(48271 × state) mod 2147483647` 在 Int64 中推进一次，`uniform = (state_after − 1) / 2147483646`，`uniform < p` 判为正确；不读取时钟或宿主随机源。`simulate_session` 在当前水平抽取一次并提交一次有效回答，直到会话停止，保留逐试次水平、概率、均匀变量、转移和状态链。

`fit` 在固定猜测率与失误率下最大化伯努利对数似然：先在 log10 域以 33 × 17 的确定性网格粗搜阈值与斜率，再以 8 邻域模式搜索精修；每轮无改进才将两轴 log10 步长减半，两轴步长均不超过 `1e-10` 或满 256 轮时停止。每项似然因子 `q` 在取自然对数前夹到 `[1e-15, 1 − 1e-15]`；拟合曲线沿用配置的固定比率；`evaluations` 为似然评估次数，`at_boundary` 标记拟合点落在任一 log10 边界 `1e-9` 范围内。该拟合是确定性点估计，不提供置信区间或临床解释，也不替代独立样本验证。固定种子的合成示例与独立 Python 参考见 [`examples/psychometric`](../examples/psychometric/main.mbt) 与 [`validation/psychometric.py`](../validation/psychometric.py)。
