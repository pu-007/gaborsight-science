# 多条件交错实验设计

[简体中文首页](../../../README.zh-CN.md) · [用户指南](../user-guide.md) · [English](../../tutorials/interleaved-conditions.md) · [示例与图版](../examples.md) · [恒定刺激法](constant-stimuli.md)

许多视觉实验要在一次会话中比较多个条件：三个空间频率、有侧翼与无侧翼、两种方向。按条件分块跑完所有试次（区组设计）会把条件效应和时间混在一起：适应、疲劳、练习和判断标准漂移可能在区组间不同。逐试次交错条件能分散这些影响，让观察者在各条件上面临更可比的判断任务。

Science 没有多条件调度 API。现有的确定性组件 `staircase.Session`、`observer.Observer`、`two_interval.State` 可以由宿主组合，每个条件各用独立状态。本教程展示这种宿主模式，区分已实现与仍由宿主负责的部分，并检查一个合成三条件运行。

## 设计：独立状态交错

示例使用三个合成条件 `A`、`B`、`C`，Weibull 阈值分别为 `0.25`、`0.40`、`0.65`。每个条件各有一个独立的 `staircase.Session`、一个带独立种子的 `observer.Observer` 和一个带独立种子的 `two_interval.State`。调度按 `A, B, C` 轮转，跳过已停止的条件。

宿主必须明确保持以下不变量：

- **每个条件一套状态。** 不要跨条件共享 `Session`、`two_interval.State` 或 `Observer`；共享会混合适应历史，并使某条件的重放依赖其他条件的过去。
- **一次有效回答 = 一次提交。** 对当前活动条件读取待用 `Plan`，评估一次回答，然后只提交一次：`plan.state_after` 成为该条件的计划游标，`session.respond(correct~)` 推进该条件的阶梯。无效试次、超时、失焦和重复事件不能推进任一状态。
- **独立确定性种子。** 记录每个条件的计划种子与观察者种子。相同种子复现相同安排与回答；若所有条件共用同一种子，它们的时段顺序会相关，除非这是刻意的配对设计。
- **相等或有记录的暴露。** 统计每个条件的有效试次数。所有条件都活跃时轮转近似等暴露；提前停止会改变计数，因此应报告实际有效数，而不是假设平衡。
- **每次试次都记录条件身份。** 协议 ID、条件标签、单位、水平、目标时段、回答、有效性、转移、停止原因与校准必须一起保存。

条件顺序随机化、平衡拉丁方、顺序效应控制、跨会话交错和跨条件停止规则不是库 API；它们属于宿主职责或[实验引擎设计](../../design.md)中的未来规划。

![三条件交错运行：上方条带标出每个全局试次的条件与请求步进；下方画出三条独立阶梯水平随全局试次的变化及其 79.37% 目标。](../../images/interleaved-design.svg)

*图：[examples/interleaved_conditions/main.mbt](../../../examples/interleaved_conditions/main.mbt) 的实际确定性输出（`interleaved-conditions-v1`）：3 个条件、轮转安排、44 个全局试次、独立种子。上方标记显示每个条件自身试次请求的步进；下方虚线是各条件的 79.37% 目标。[原尺寸 SVG](../../images/interleaved-design.svg) · [重建方法](../../gallery.md#tutorial-figures)*

## 运行示例并阅读输出

在本版源码仓库根目录运行：

```bash
set -o pipefail
moon run examples/interleaved_conditions --target js | python3 validation/interleaved_conditions.py
moon test staircase two_interval --target all --deny-warn
```

独立 Python 重放复算轮转安排、各条件的 two_interval 计划状态、观察者伪随机链、阶梯转移、停止原因与估计。输出摘要：

```text
3 interleaved conditions, 44 global trials; max abs err=6.94e-18
```

实际输出节选：

```text
interleaved-conditions-v1 staircase-session-v1 observer-weibull-minstd-v1 minstd-rand-2ifc-v1
design schedule=round-robin(A,B,C) start=0.45 min=0.1 max=0.9 decrease_step=0.05 increase_step=0.05 target_reversals=3 max_valid_trials=30 discard_initial_reversals=0 min_used_reversals=2 max_global_trials=90
condition label=A threshold=0.25 slope=2 guess_rate=0.5 lapse_rate=0.02 target_79=0.2432116683076885 observer_seed=1001 plan_seed=101
condition label=B threshold=0.4 slope=2 guess_rate=0.5 lapse_rate=0.02 target_79=0.3891386692923016 observer_seed=2002 plan_seed=202
condition label=C threshold=0.65 slope=2 guess_rate=0.5 lapse_rate=0.02 target_79=0.6323503375999902 observer_seed=3003 plan_seed=303
ended global_trials=44
summary condition=A valid=19 reversals=3 used=3 bound_hits=0 stop=ReversalTarget estimate_reason=Estimated threshold=0.2971960976381565 log10_sd=0.0731493280655861
summary condition=B valid=10 reversals=3 used=3 bound_hits=0 stop=ReversalTarget estimate_reason=Estimated threshold=0.48274469230281486 log10_sd=0.026418099492647548
summary condition=C valid=15 reversals=3 used=3 bound_hits=0 stop=ReversalTarget estimate_reason=Estimated threshold=0.5633115856672879 log10_sd=0.057677322555802574
```

每个条件都因 `ReversalTarget` 停止；有效试次数分别是 `19`、`10`、`15`，因为各条件的回答与反转不同。估计值（`0.297`、`0.483`、`0.563`）是短会话反转水平几何均值，不是 `0.25`、`0.40`、`0.65` 的无偏估计，也不是条件间显著性检验。科学比较条件需要更长会话、不确定度（见[似然与不确定度](fit-likelihood.md)）以及宿主层统计计划。

## 最小宿主组合模式

示例主循环（见 [examples/interleaved_conditions/main.mbt](../../../examples/interleaved_conditions/main.mbt)）按条件索引保存数组：

```moonbit
let plan = plan_states[cursor].plan()
let (next_observer, response) = observers[cursor].respond(
  level=level_before,
)
let (next_session, transition) = sessions[cursor].respond(
  correct=response.correct,
)
plan_states[cursor] = plan.state_after
observers[cursor] = next_observer
sessions[cursor] = next_session
```

真实宿主在替换数组前应先经过试次/尝试有效性检查，并持久化待用计划直到有效回答提交。库函数都是纯转移：不读时钟、不打开存储，也不检查回答是否有效。

## 常见错误

- **跨条件共用一个状态。** 用同一个 `Session` 跑三个条件会破坏条件历史，使估计无法解释。即使共享调度，也要为每个条件保留独立状态。
- **无目的复用种子。** 跨条件相同种子会让目标时段与观察者均匀变量序列完全相同；除非刻意做配对设计，应记录不同种子。
- **在无效试次上推进。** 漏答或重复按键不能调用 `respond` 或提交计划，否则暴露和停止会偏离记录。
- **隐藏不平衡。** 条件提前停止后轮转并不完全平衡。应报告每条件试次数、停止原因和缺失估计，不要把“恰好完成的会话均值”当作干净比较。
- **混淆条件与水平单位。** 本例三个条件都用名义对比度；真实多频率或多间距研究必须记录每个条件的单位及到刺激的映射。
- **忽略顺序效应。** 交错能减少区组漂移，但不能消除适应或练习；平衡顺序与休息安排是宿主设计决策。

## 边界与版本说明

调度器、条件随机化、平衡、无效试次审计、持久化与导出在 Science 中**尚未实现**，属于 [docs/design.md](../../design.md) 与[组合式设计](../../composition.md)描述的宿主/引擎规划。示例只展示用公开 API 做确定性宿主组合。它使用合成观察者，短会话可靠性限制与单阶梯相同，不证明人类表现。

本页使用的库包（`staircase`、`observer`、`two_interval`）均已包含在 Mooncakes `0.6.0`（及更早的 `0.5.0`）中。示例命令从本版源码树运行；消费者模块按[快速上手](../quickstart.md)安装后可使用相同的公开调用。

## 重建与参考资料

```bash
moon run examples/interleaved_conditions --target js | python3 validation/interleaved_conditions.py
moon run examples/interleaved_conditions --target js > /tmp/interleaved.out
python3 validation/interleaved_conditions_figure.py /tmp/interleaved.out docs/images/interleaved-design.svg
```

- Kingdom, F. A. A. & Prins, N. (2016). *Psychophysics: A Practical
  Introduction* (2nd ed.). Academic Press.
- Macmillan, N. A. & Creelman, C. D. (2005). *Detection Theory: A User's
  Guide* (2nd ed.). Lawrence Erlbaum.
- Pelli, D. G. & Bex, P. (2013). Measuring contrast sensitivity. *Vision
  Research*, 90, 10–14. <https://doi.org/10.1016/j.visres.2013.04.015>
- [两时段计划](../api-reference.md#9-两时段计划) · [实验引擎设计草案](../../design.md)
