# 阶梯规则与单帧索引的形式化验证

[文档目录](README.md) · [数学假设](methods.md) · [数值与模拟](validation.md) · [官方验证说明](https://docs.moonbitlang.com/en/latest/language/verification.html)

## 阶梯规则

`Streak` 只有 Zero、One、Two 三个状态。对每个合法起点和一次有效布尔应答，[可执行代码](../staircase/rule.mbt) 的 `proof_ensure` 要求输出满足 [response_post](../staircase/model.mbtp)。任何错误均返回 `(Zero, Increase)`。正确回答分三种情况。

| 原状态 | 新状态 | 动作 |
|---|---|---|
| Zero | One | Hold |
| One | Two | Hold |
| Two | Zero | Decrease |

`six_hits` 对任意六个中间状态和六个动作作出断言。若从 Zero 出发的六次正确转移全部符合 `six_hit_trace`，动作必为 Hold、Hold、Decrease、Hold、Hold、Decrease，终态为 Zero。第一个证明义务将运行实现连到关系，第二个检查关系的组合。无 `proof_axiomatized` 假设。另有同一轨迹的[可执行黑盒测试](../staircase/rule_test.mbt)。

## 单帧索引

[pixel_at](../frame/index.mbt) 将像素编号拆成从 0 开始的行号和列号。帧宽必须为正，编号须在 `[0, 4194304)` 内。编号除以帧宽，商是行号，余数是列号。契约要求行列非负、列号小于帧宽，按 `row × width + column` 重组后得到原编号。

[pixel_in_buffer](../frame/index.mbtp) 是反向的独立引理，从合法行列推导编号在缓冲区内。前提是宽高为正、乘积不超过 Int32 上限、缓冲区长度等于面积且不超过 4,194,304 个像素。结论为 `0 ≤ row × width ≤ row × width + column < length`。

[渲染器](../frame/render.mbt) 在采样和 Bayer 定位时调用 `pixel_at`。这两项证明不覆盖外层调用链，包括面积检查、数组分配和回调传入的索引。浮点运算和最终灰度码另用[逐点数值对照](../frame/README.mbt.md)检查。

## 复现

在仓库根使用 MoonBit RC2 与 Z3 4.15.4。安装一次即可，示例使用 `uv tool install z3-solver==4.15.4.0`，确保 `z3 --version` 能找到它。

```sh
moon check --deny-warn
moon prove frame --deny-warn
moon prove --deny-warn
cat _build/verif/frame/frame.proof.json
cat _build/verif/staircase/staircase.proof.json
moonx validation/prove.mbtx
moon test frame --filter '*bright pixel*' --deny-warn
moon test staircase --filter '*six*' --deny-warn
```

直接 `moon prove` 保留 WhyML 和报告供定位。[CI 脚本](../validation/prove.mbtx) 在 Linux 新建临时目标目录，证明整个模块，只读取该目录内的两份报告，退出时清理。默认数学整数模型下，[staircase](../staircase/moon.pkg) 至少 2 个有效目标，[frame](../frame/moon.pkg) 至少 7 个。两份报告均须为 `success`，`failures` 为空，`invalid`、`timeout`、`oom`、`step_limit`、`unknown`、`failure` 均为 0。数量只防漏，审核还需对照具体契约。

2026-12-20 用 RC2 和 Z3 4.15.4 复测，默认模型下阶梯 2 个、单帧 7 个目标通过。另用独立目录检查机器整数模型，预期命令返回非零：

```sh
out=$(mktemp -d)
MOON_PROVE_PRELUDE_OVERRIDE="$HOME/.moon/lib/prelude_proof_machine_int" moon prove frame --deny-warn --target-dir "$out"
cat "$out/verif/frame/frame.proof.json"
```

机器整数模型下，单帧索引有 6 个目标通过，另有 5 个目标超时，未完成证明。5 个超时目标都在 `pixel_in_buffer`：行起点非负、下一行起点上界、行末上界、索引小于长度和最终后置条件。`pixel_at` 没有失败目标。两套模型生成的目标不同，不能把数学整数模型的结果当成机器整数模型的证明。

## 仅在隔离副本复现的反例

- 在 `d3eff90` 的副本将 `frame/moon.pkg` 的 `proof_enabled` 改为 `false`，运行 `moonx validation/prove.mbtx`。旧脚本只见阶梯 2 个目标就返回 0。新脚本即使工作目录留有上次成功的报告，也会因本次缺少 `frame` 报告而失败。向脚本副本本轮输出目录注入空文件，或把成功报告分别改为 `valid=0`、`invalid=1`、`timeout=1`，同样应失败。
- 在另一副本交换 `pixel_at` 返回的商与余数。1×5 帧中，亮点在零基行 1、列 0 时，索引 1 应为 218，黑盒测试读到 188。`moon prove` 有 1 个目标超时，脚本返回非零。还原后亮点测试和默认模型证明均应通过。

2026-12-18 的阶梯基线为 1 个包、2 个目标通过，报告其余计数均为 0。在独立副本把正确转移 `Two => (Zero, Decrease)` 改为 `Two => (Two, Decrease)` 后，证明报告为 `proof_failure`，1 个目标超时。具体反例来自运行测试，第四与第五次动作都错误地变成 Decrease。未在正式代码保留错误版本。

## 扩展顺序

优先给无效尝试不推进阶梯、计数上界、恢复去重添加可证明契约。先列前提与状态域，再写谓词，最后接到实际函数。RC2 在本例不接受逻辑体内元组直接 `==` 和带契约函数中的提前 `return`，改用模式匹配和完整表达式。遇到 `E4207` 先缩小复现，禁止把失败目标改成公理。浮点误差、估计偏差和设备表现分别用数值对照、模拟和仪器检查。
