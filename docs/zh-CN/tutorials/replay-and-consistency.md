# 数据重放与数值一致性

[简体中文首页](../../../README.zh-CN.md) · [用户指南](../user-guide.md) · [English](../../tutorials/replay-and-consistency.md) · [示例与图版](../examples.md) · [证明边界](proof-scope.md)

中断的试次不一定能从可见结果看出。两个不同的伪随机抽取都可能把目标放在第一时段；重复看到“1”并不能证明复用了同一计划。可靠重放需要显式记录抽取前后的随机状态、待用计划，以及“状态只前进一次且只提交一次”的规则。数值一致性同理：只有独立参考能以声明容差或精确字节复算同一结果，结论才可信。

本教程讲解确定性两时段提交模式、实际重放输出，以及 native、JavaScript、Wasm、Wasm GC 四端共用的数值参考策略。

## 两时段状态与提交契约

`pu-007/gaborsight-science/two_interval` 在 `Int64` 中实现非密码学 C++ `std::minstd_rand` 递推：

```text
state_after = (48271 × state_before) mod 2147483647
```

`State::new(value)` 接受 `1..=2147483646`，其他值抛出 `InvalidState`。`State::plan()` 返回不可变 `Plan`，含 `state_before`、`state_after` 与 `target_interval`；`state_after` 小于等于 `1073741823` 分配给 `First`，更大分配给 `Second`。`Plan::target_flags()` 按呈现顺序返回两个标志，不推进状态。`algorithm_version` 为 `minstd-rand-2ifc-v1`，必须随会话记录保存。

宿主生命周期必须明确：

1. 从当前游标生成待用计划，呈现期间保持该计划。中断重试用保存的计划，不能重新抽取状态。
2. 按计划顺序呈现两个时段。
3. 收到活动尝试的**有效**回答后，用 `Streak::respond`（或 `Session::respond`）计算阶梯结果，把 `plan.state_after` 提交为新游标，清除待用计划，并记录试次、尝试、有效性和状态链。无效回答、超时、失焦或重复投递时不能推进状态，也不能以允许二次提交的方式清除计划。
4. 新试次再从已提交游标抽取一次。即使下一题目标时段相同，下一状态也不同。

`two_interval/commit.mbt.md` 是可执行内存示例；运行：

```bash
moon test two_interval/commit.mbt.md --target all --deny-warn
moon run examples/two_interval --target js
```

`moon run examples/two_interval --target js` 的实际输出：

```text
minstd-rand-2ifc-v1
Trial	Attempt	Action	State before	State after	Target interval
1	1	Draw	1	48271	1
1	2	Reuse saved plan	1	48271	1
2	1	Draw	48271	182605794	1
```

第 1 题与第 2 题都指向第一时段，但状态不同（`48271` 对 `182605794`）。重试行重复 `1 → 48271`，因为它复用保存的计划，不能重新抽取。只保存 `target_interval` 不足以重放。

![两时段重放输出：种子 1 示例产生的三行，显示抽取、重试和下一题的前后状态。](../../images/two-interval-replay.svg)

*图：[examples/two_interval/main.mbt](../../../examples/two_interval/main.mbt) 的实际文本输出，由 `moonx validation/two_interval_figure.mbtx > docs/images/two-interval-replay.svg` 渲染。宿主提交游标另由[内存提交示例](../../../two_interval/commit.mbt.md)检查。[原尺寸 SVG](../../images/two-interval-replay.svg) · [重建方法](../../gallery.md#two-interval-replay-output--两时段重放输出)*

## 确定性观察者与会话重放

`observer.Observer` 的模拟回答使用同一递推。固定 `Curve`、种子与水平序列时，完整链 `state_before → state_after`、`probability`、`uniform`、`correct` 都可复现。`observer.simulate_session` 返回带每次 `SimulatedTrial` 链、停止会话的 `Estimate`、`stop_reason` 与最终水平的 `Simulation`。`staircase` 会话不读时钟或宿主随机源；`algorithm_version`（`staircase-session-v1`）、配置与有序有效回答历史足以重算状态。

宿主仍负责纯函数看不到的部分：哪些事件有效、按试次/尝试去重、回答+游标+阶梯状态的原子持久化、恢复时检查版本/配置/显示条件，以及导出。这些在[宿主试次/会话设计](../../design.md)中描述，尚不是 Science 的公开会话 API。截图或重复的时段标签不能证明重放；应比较记录中连续的状态链与版本。

## 跨后端数值一致性

同一套 MoonBit 包编译到 `native`、`js`、`wasm`、`wasm-gc`。测试在四端运行，独立 Python 参考不导入 MoonBit 代码即可重算公式。使用两类判据：

| 结果类型 | 参考判据 | 例子 |
|---|---|---|
| 结构/整数/字节 | 精确匹配 | 单帧八位字节 `42,461`；Tumbling E 格；量化 gray8 阵列；目标标志；阶梯计数 |
| 浮点样本 | 声明绝对容差，线性光/sRGB/Gabor 常用 `1e-12`–`1e-13` | 帧样本 `<=1e-12`；Gabor `<=1e-13`；三图 `<=1e-12`，实测最大 `9.99e-16`/`8.88e-16` |
| 独立几何 | 高精度十进制/有理数参考并核对精确错误类别 | [几何](../../geometry.md)中的角度/逆算/Nyquist 边界夹具 |

单帧示例展示精确字节与浮点值的区别：

```bash
set -o pipefail
moon run examples/generate_stimulus --target native | python3 validation/frame.py
moon run examples/generate_stimulus --target native | python3 validation/frame.py --images /tmp/frame-evidence
```

验证器预期末行：

```text
Exact gray8 matches: 42461
```

线性光与 sRGB 样本按 `1e-12` 检查，量化后的 `gray8` 字节精确比较；`near_half`（`255s = 1/2 − 2⁻⁵⁷`）能抓出量化前舍入问题。新教程示例的独立参考也报告实测误差，例如 `weibull_curves` `1.11e-16`、`interleaved_conditions` `6.94e-18`、`sampling_limits` `7.11e-15`、`multi_frequency` `0`；全部由 Python 公式或重放计算，不是从 MoonBit 输出搬运。

容差只对已测试的合成场景构成契约，不是对所有输入的证明。形式化证明另行覆盖整数契约，见[形式化证明能解决和不能解决什么](proof-scope.md)。不要跨后端比较截图；应比较原始缓冲、状态和独立参考。物理亮度、显示时序与合成器缩放不在这些检查内。

## 可复现记录清单

每次试次/会话保存：

- `algorithm_version` 字符串（`minstd-rand-2ifc-v1`、`staircase-session-v1`、`observer-weibull-minstd-v1`、`weibull-fit-grid-v1`，以及适用的渲染器/协议标识）和包版本（已发布 `0.6.0`；旧 `0.5.0` 记录仍有效）；
- 条件/协议 ID、单位、校准（`reference_mm`、`reference_px`、`distance_mm` 或观察者 `Display` 输入）、量化模式与背景；
- 每次随机抽取的种子与完整 `state_before`/`state_after`、待用计划身份、尝试 ID 与有效性；
- 回答、阶梯转移（`level_before`、`level_after`、`moved`、`reversal`、停止原因）、缺失估计原因，以及 null/`None`；
- 导出表：JSON 作为无损事实来源，CSV 作为带单位和转义的派生分析视图；汇总从记录重算，不手改总数。

## 常见错误

- **中断后重新抽取而不是复用保存计划。** 时段可能看起来相同但状态已前进，重放失败。
- **在超时、失焦或重复投递时提交。** 无效事件不能推进游标、阶梯或估计。
- **使用挂钟时间、宿主随机源或未记录种子。** 库不读时钟；宿主引入外部随机必须记录，否则记录不可重放。
- **只保存 `target_interval` 不保存状态链。** 同一侧结果可能来自不同抽取。
- **假设浮点跨数学库/后端逐位相同。** 整数/量化规则匹配时字节输出精确；浮点比较使用声明容差。独立示例运行可见微小 libm 相关差异（例如自助拟合的 `evaluations` 可能不同，而参数仍在容差内）。
- **用短教程通过证明可靠性或有效性。** 重放与一致性验证算术/状态；统计与临床结论需要单独证据。

## 边界与版本说明

Science 提供确定性纯转移与独立数值检查；不提供完整会话存储、数据库、导出校验器或浏览器时序记录器。四端测试共用固定合成场景，不证明任意浮点输入或物理显示交付。本仓示例从 `0.6.0` 源码运行；本页使用的 `two_interval`、`staircase`、`observer`、`fit` 接口均包含在已发布 `0.6.0` 包中（更早的 `0.5.0` 也已包含）。本教程不新增 API。

## 重建与参考资料

```bash
moon run examples/two_interval --target js
moon test two_interval/commit.mbt.md --target all --deny-warn
moonx validation/two_interval_figure.mbtx > docs/images/two-interval-replay.svg
moon run examples/generate_stimulus --target native | python3 validation/frame.py
```

- C++ 草案标准 `std::minstd_rand` 引擎参数：
  <https://eel.is/c++draft/rand.predef>
- IEEE 754-2019, *IEEE Standard for Floating-Point Arithmetic*.
- Sandve, G. K., Nekrutenko, A., Taylor, J. & Hovig, E. (2013). Ten simple
  rules for reproducible computational research. *PLOS Computational
  Biology*, 9(10), e1003285.
  <https://doi.org/10.1371/journal.pcbi.1003285>
- [用户指南：生成并重放两时段计划](../user-guide.md#生成并重放两时段计划) · [方法与验证](../methods-and-validation.md) · [验证矩阵](../../validation.md)
