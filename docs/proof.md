# 三下一上规则的形式化验证

[文档目录](README.md) · [数学假设](methods.md) · [数值与模拟](validation.md) · [官方验证说明](https://docs.moonbitlang.com/en/latest/language/verification.html)

## 已证明什么

`Streak` 只有 Zero、One、Two 三个状态。对每个合法起点和一次有效布尔应答，[可执行代码](../staircase/rule.mbt) 的 `proof_ensure` 要求输出满足 [response_post](../staircase/model.mbtp)。任何错误均返回 `(Zero, Increase)`。正确回答分三种情况。

| 原状态 | 新状态 | 动作 |
|---|---|---|
| Zero | One | Hold |
| One | Two | Hold |
| Two | Zero | Decrease |

`six_hits` 对任意六个中间状态和六个动作作出断言。若从 Zero 出发的六次正确转移全部符合 `six_hit_trace`，动作必为 Hold、Hold、Decrease、Hold、Hold、Decrease，终态为 Zero。第一个证明义务将运行实现连到关系，第二个检查关系的组合。无 `proof_axiomatized` 假设。另有同一轨迹的[可执行黑盒测试](../staircase/rule_test.mbt)。

## 复现

在仓库根使用 MoonBit RC2 与 Z3 4.15.4。安装一次即可，示例使用 `uv tool install z3-solver==4.15.4.0`，确保 `z3 --version` 能找到它。

```sh
moon check --deny-warn
moon prove --deny-warn
cat _build/verif/staircase/staircase.proof.json
moonx validation/prove.mbtx
moon test staircase --filter '*six*' --deny-warn
```

`proof_enabled = true` 位于 [staircase/moon.pkg](../staircase/moon.pkg)。直接 `moon prove` 保留 WhyML 和报告供定位。[CI 脚本](../validation/prove.mbtx) 在 Linux 新建临时目标目录，证明整个模块，要求 staircase 报告存在、成功、无失败且至少两个有效目标，读完清理该临时目录。避免未启用证明的包被跳过后读到旧报告。目标数只作防漏检查，审核还需对照契约、谓词与引理本身。

2026-12-18 本地验证结果为 1 个包、2 个目标通过，报告其余计数均为 0。在独立副本把正确转移 `Two => (Zero, Decrease)` 改为 `Two => (Two, Decrease)` 后，证明报告为 `proof_failure`，1 个目标超时。超时表示未完成证明。具体反例来自运行测试，第四与第五次动作都错误地变成 Decrease。未在正式代码保留错误版本。

## 扩展顺序

优先给无效尝试不推进阶梯、计数上界、恢复去重添加可证明契约。先列前提与状态域，再写谓词，最后接到实际函数。RC2 在本例不接受逻辑体内元组直接 `==` 和带契约函数中的提前 `return`，改用模式匹配和完整表达式。遇到 `E4207` 先缩小复现，禁止把失败目标改成公理。浮点误差、估计偏差和设备表现分别用数值对照、模拟和仪器检查。
