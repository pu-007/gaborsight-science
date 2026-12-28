# 阶梯规则、单帧索引与两时段计划的形式化验证

[English proof summary](methods-and-validation.md#verification-summary--unverified-scope) · [文档目录](README.md) · [数学假设](methods.md) · [数值与模拟](validation.md) · [官方验证说明](https://docs.moonbitlang.com/en/latest/language/verification.html)

## 阶梯规则

`Streak` 只有 Zero、One、Two 三个状态。对每个合法起点和一次有效布尔应答，[可执行代码](../staircase/rule.mbt) 的 `proof_ensure` 要求输出满足 [response_post](../staircase/model.mbtp)。有效但答错返回 `(Zero, Increase)`。正确回答分三种情况。

| 原状态 | 新状态 | 动作 |
|---|---|---|
| Zero | One | Hold |
| One | Two | Hold |
| Two | Zero | Decrease |

`six_hits` 对任意六个中间状态和六个动作作出断言。若从 Zero 出发的六次正确转移全部符合 `six_hit_trace`，动作必为 Hold、Hold、Decrease、Hold、Hold、Decrease，终态为 Zero。第一个证明义务将运行实现连到关系，第二个检查关系的组合。无 `proof_axiomatized` 假设。另有同一轨迹的[可执行黑盒测试](../staircase/rule_test.mbt)。

## 单帧索引

[pixel_at](../frame/index.mbt) 将像素编号拆成从 0 开始的行号和列号。帧宽必须为正，编号须在 `[0, 4194304)` 内。编号除以帧宽，商是行号，余数是列号。契约要求行列非负、列号小于帧宽，按 `row × width + column` 重组后得到原编号。

[pixel_in_buffer](../frame/index.mbtp) 是反向的独立引理，从合法行列推导编号在缓冲区内。前提是宽高为正、乘积不超过 Int32 上限、缓冲区长度等于面积且不超过 4,194,304 个像素。结论为 `0 ≤ row × width ≤ row × width + column < length`。

令 `M = 2147483647`。用正高度的商余分解 `M = height × q + r` 和 `r ≥ 0`，从 `width ≤ q` 推出数学面积在 `[1, M]`。面积乘积在 Int32 中精确，因此原长度等式给出真实面积。随后用乘法单调性与分配律计算行起点、排他的行末和最终索引的数学界。在范围内逐次把数学值对应回机器乘法和加法，仍检查原有五条断言和完整后置条件。证明导入只引用工具链自带的整数投影和 Why3 标准整数运算，辅助引理也由原生证明命令验证。

[渲染器](../frame/render.mbt) 在采样和 Bayer 定位时调用 `pixel_at`。这两项证明不覆盖外层调用链，包括面积检查、数组分配和回调传入的索引。浮点运算和最终灰度码另用[逐点数值对照](../frame/README.mbt.md)检查。

[布局渲染器](../frame/layout.mbt)沿用 `pixel_at` 拆分局部索引。全幅平移的范围来自窗口检查。正宽高和 `left ≤ canvas_width − width`、`top ≤ canvas_height − height` 保证加回行列偏移后处于原画布内，且不会回绕 Int32。这个调用条件、浮点叠加和编码未纳入现有证明，由[布局黑盒测试](../frame/layout_test.mbt)和[逐点参考](triplet.md#pixel-checks)验证。RC3 与 Z3 4.15.4 重新检查默认模型 22 个目标（帧 18、阶梯 2、两时段 2）和机器整数模型 30 个目标（帧 19、阶梯 2、两时段 9），均无失败。

## 两时段计划

[计划契约](../two_interval/model.mbtp)以合法状态 `1..=2147483646` 为前提，验证 [State::plan](../two_interval/plan.mbt) 保存输入状态、按递推计算一个仍在域内的输出状态，并按阈值选择目标时段。`Plan::target_flags` 的后置条件要求两个标志恰有一个为真，并与目标位置相符。默认数学整数模型有 2 个通过目标，独立机器整数模型有 9 个通过目标（包括运算安全性），均无失败。

构造器的非法状态拒绝、版本化重放向量和误重抽反例由[黑盒测试](../two_interval/plan_test.mbt)核对。证明范围限于单次计划的整数转移和结构，随机质量、宿主是否重复抽取或正确存取状态、呈现调度与实际发光均未形式化验证。

[游标与阶梯提交示例](../two_interval/commit.mbt.md)以四端运行测试核对合成内存流程。宿主判定应答是否有效、拒绝过期事件、事务去重和持久化属于宿主行为，库契约不涉及这些步骤。

## 复现

在仓库根使用 MoonBit RC3（`0.1.20261218` / `moonc v1.0.0-rc3`）与 Z3 4.15.4。安装一次即可，示例使用 `uv tool install z3-solver==4.15.4.0`，确保 `z3 --version` 能找到它。

```sh
moon check --deny-warn
moon prove frame --deny-warn
moon prove --deny-warn
cat _build/verif/frame/frame.proof.json
cat _build/verif/staircase/staircase.proof.json
cat _build/verif/two_interval/two_interval.proof.json
moonx validation/prove.mbtx
moon test frame --filter '*bright pixel*' --deny-warn
moon test staircase --filter '*six*' --deny-warn
```

直接 `moon prove` 保留 WhyML 和报告供定位。[CI 脚本](../validation/prove.mbtx) 在 Linux 新建临时目标目录，证明整个模块，只读取该目录内的报告，退出时清理。默认数学整数模型下，[staircase](../staircase/moon.pkg) 至少 2 个有效目标，[frame](../frame/moon.pkg) 至少 7 个，[two_interval](../two_interval/moon.pkg) 至少 2 个。三份报告均须为 `success`，`failures` 为空，`invalid`、`timeout`、`oom`、`step_limit`、`unknown`、`failure` 均为 0。数量只防漏，审核还需对照具体契约。

用独立目标目录检查机器整数模型。命令须成功，报告须含非零个有效目标，且 `failures` 为空。

```sh
out=$(mktemp -d)
MOON_PROVE_PRELUDE_OVERRIDE="$HOME/.moon/lib/prelude_proof_machine_int" moon prove frame --deny-warn --target-dir "$out"
cat "$out/verif/frame/frame.proof.json"
MOON_PROVE_PRELUDE_OVERRIDE="$HOME/.moon/lib/prelude_proof_machine_int" moon prove two_interval --deny-warn --target-dir "$out"
cat "$out/verif/two_interval/two_interval.proof.json"
```

### 当前证明结果

Science `a7e2eb6` 的源码基线使用 MoonBit RC2 和 Z3 4.15.4，默认模型下单帧 18 个、阶梯 2 个、两时段计划 2 个目标通过。机器整数模型下单帧 19 个、两时段计划 9 个目标通过，均无失败。[固定源码基线](https://github.com/pu-007/gaborsight-science/tree/a7e2eb67f425977c47166d312fecab11138bbc31)

历史基线 `1f2ce7c` 的帧包机器整数模型为 6 个通过、5 个超时。旧超时均位于 `pixel_in_buffer`，涉及行起点非负、下一行起点上界、行末上界、索引小于长度和最终后置条件。求解器会拆分命题，计数随模型和拆分结果而变。

## 仅在隔离副本复现的反例

- 将最后一条索引断言的 `column` 改为 `(column + 1)`，或在另一份副本把 `valid_pixel` 的 `row < height` 改为 `row <= height`。各自重跑两个模型的 `moon prove frame --deny-warn`，应非零退出。本次两个模型均在被改断言或严格行界处超时。具体见证取宽、高、长度均为 1。第一种变体从 `(0,0)` 得到索引 1，第二种允许 `(1,0)`，也得到索引 1。原契约只允许索引 0。
- 运行 `moon test frame --filter 'GS-010*' --target all --deny-warn`。白盒测试用精确的 Int64 计算核对 2048×2048 的末像素，行起点为 4,192,256，下一行起点为 4,194,304，最后索引为 4,194,303。65536×65537 的真实面积为 4,295,032,832，若先做 Int32 乘法会回绕为 65,536，原尺寸检查返回 `AreaOverflow`。

- 在 `d3eff90` 的副本将 `frame/moon.pkg` 的 `proof_enabled` 改为 `false`，运行 `moonx validation/prove.mbtx`。旧脚本只见阶梯 2 个目标就返回 0。新脚本即使工作目录留有上次成功的报告，也会因本次缺少 `frame` 报告而失败。向脚本副本本轮输出目录注入空文件，或把成功报告分别改为 `valid=0`、`invalid=1`、`timeout=1`，同样应失败。
- 在另一副本交换 `pixel_at` 返回的商与余数。1×5 帧中，亮点在零基行 1、列 0 时，索引 1 应为 218，黑盒测试读到 188。`moon prove` 有 1 个目标超时，脚本返回非零。还原后亮点测试和默认模型证明均应通过。

2026-12-18 的阶梯基线为 1 个包、2 个目标通过，报告其余计数均为 0。在独立副本把正确转移 `Two => (Zero, Decrease)` 改为 `Two => (Two, Decrease)` 后，证明报告为 `proof_failure`，1 个目标超时。具体反例来自运行测试，第四与第五次动作都错误地变成 Decrease。未在正式代码保留错误版本。

## 扩展顺序

无效尝试不推进阶梯、恢复去重和保存事务取决于宿主事件与状态机。验证这些性质时应先明确宿主的状态域和前提，再把契约接到实际转移。RC2 在本例不接受逻辑体内元组直接 `==` 和带契约函数中的提前 `return`，改用模式匹配和完整表达式。遇到 `E4207` 先缩小复现，禁止把失败目标改成公理。浮点误差、估计偏差和设备表现分别用数值对照、模拟和仪器检查。
