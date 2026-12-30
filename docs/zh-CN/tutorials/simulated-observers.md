# 模拟观察者与测量偏差

[简体中文首页](../../../README.zh-CN.md) · [用户指南](../user-guide.md) · [English](../../tutorials/simulated-observers.md) · [示例与图版](../examples.md) · [阶梯可靠性](staircase-reliability.md)

阶梯程序输出一个数，并不代表它完成了好的测量。只有 12 次试次、2 次反转、离散步长和有限范围时，同一观察者可能得不到估计，也可能得到远离 79.37% 目标的阈值。在招募真人之前，可以用已知曲线的**模拟观察者**测试流程，再跨多个随机种子测量偏差、离散程度、完成率和边界命中。

本教程使用确定性 Weibull 观察者和现有的 `examples/staircase_robustness` 集合。它说明模拟能保证什么、不能保证什么，以及怎样阅读三个汇总指标：完成率、偏差和 RMSE。

## 模拟观察者的契约

`pu-007/gaborsight-science/observer` 提供两个确定性组件：

- `Curve::new(threshold~, slope~, guess_rate~, lapse_rate~)` 按[上一篇教程](weibull-psychometric.md)定义 Weibull 曲线。
- `Observer::new(curve~, seed~)` 接受整数种子 `1..=2147483646`。每次 `respond(level~)` 恰好推进一次状态：
  `state_after = (48271 × state_before) mod 2147483647`，
  `uniform = (state_after − 1) / 2147483646`，并返回
  `correct = uniform < p(level)`、前后状态和概率。它不读取宿主时钟或全局随机源。

`simulate_session(curve~, config~, seed~)` 运行真实的 `@staircase.Session`：从配置起点开始，在当前水平抽取一次回答，只提交一次有效回答，直到会话停止。每次试次都保留水平、概率、均匀变量、结果、转移、反转标记和状态链，因此可独立重放。

## 集合统计量

固定曲线和阶梯配置，对种子 `1..=S` 运行，并收集返回 `EstimateReason::Estimated` 的会话。

| 量 | 定义 | 为什么重要 |
|---|---|---|
| `estimated_rate` | 得到估计的会话数 / `S` | 缺失估计不能忽略；它们会改变有效样本并影响汇总 |
| `bias` | 估计阈值均值 − 目标水平 | 相对目标正确率的系统偏移 |
| `variance`、`sd` | 估计阈值的样本方差 / 标准差 | 已完成会话之间的离散程度 |
| `rmse` | `sqrt(mean((estimate − target)²))`（仅已完成会话） | 合并阈值尺度上的偏差与方差 |
| `mean_log10_sd` | 会话内已用反转水平 `log10_sd` 的平均 | 单次会话反转的离散度，**不是**标准误 |
| `mean_valid_trials` | 平均提交的有效试次数 | 配置的测量成本 |
| `bound_hit_rate` | 边界命中数 / 有效试次数 | 截断或边界主导运行的频率 |

目标水平是曲线中与阶梯名义正确率对应的水平。对理想等步长三下一上、独立应答、固定正确率 `p`，漂移平衡条件为 `p³ = 1 − p`，解得 `p ≈ 0.7937005`。对基线曲线（`T=0.4`、`β=2`、`γ=0.5`、`δ=0.02`），目标水平是 `0.3891386692923016`，不是 `0.4`。因此偏差是相对阶梯工作点，不是相对 Weibull 尺度参数 `T`。

![跨八条模拟 Weibull 观察者曲线和四种阶梯配置的 RMSE 与估计率。](../../images/staircase-config-matrix.svg)

*图：复用 [examples/staircase_robustness/main.mbt](../../../examples/staircase_robustness/main.mbt) 的确定性输出（8 条曲线 × 4 种配置 × 200 个种子，由 [validation/staircase_robustness.py](../../../validation/staircase_robustness.py) 独立重放）；绘图没有生成新测量。左图为相对各曲线 79.37% 目标的 RMSE，右图为返回估计的种子比例。[原尺寸 SVG](../../images/staircase-config-matrix.svg) · [重建方法](../../gallery.md#tutorial-figures)*

## 阅读真实集合输出

在 `0.6.0` 源码仓库根目录运行：

```bash
set -o pipefail
moon run examples/staircase_robustness --target js | python3 validation/staircase_robustness.py
moon test observer --target all --deny-warn
```

独立 Python 重放输出：

```text
32 ensembles (200 seeds each) and 114 trajectory rows match independent Python replay
```

MoonBit 输出中的基线观察者行（每行还有更多审计字段，这里列出关键值）：

```text
curve label=baseline threshold=0.4 slope=2 guess=0.5 lapse=0.02 target=0.3891386692923016
ensemble curve=baseline config=lab-short-linear seeds=200 estimated=158 estimated_rate=0.79 insufficient_reversals=42 mean_threshold=0.38281228826676605 bias=-0.006326381025535566 rmse=0.06666439932565638 mean_valid_trials=9.74
ensemble curve=baseline config=lab-short-geometric seeds=200 estimated=177 estimated_rate=0.885 insufficient_reversals=23 mean_threshold=0.3772858933787526 bias=-0.011852775913548996 rmse=0.11148368183655771 mean_valid_trials=9.205
ensemble curve=baseline config=research-linear-30 seeds=200 estimated=191 estimated_rate=0.955 insufficient_reversals=9 mean_threshold=0.3900439798950895 bias=0.0009053106027878677 rmse=0.06230754597924944 mean_valid_trials=19.255
ensemble curve=baseline config=research-linear-60 seeds=200 estimated=199 estimated_rate=0.995 insufficient_reversals=1 mean_threshold=0.39193542906844675 bias=0.00279675977614513 rmse=0.04195341629405163 mean_valid_trials=29.765
```

可以看到四点：

1. 即使观察者表现良好，短 12 试次线性配置也只有 `158/200`（79%）得到估计，缺失原因全部是 `insufficient_reversals`（42 次）。演示会话可以正常结束却没有阈值；报告出的阈值是“已完成”条件下的结果。
2. 它的偏差很小（`−0.0063`），但 RMSE（`0.0667`）大于偏差，因为会话间噪声更大。短几何步长完成率稍好（`177/200`），但 RMSE（`0.1115`）和反转离散度大得多。
3. 更长 30/60 试次配置把 RMSE 降到 `0.0623` 和 `0.0420`，完成率升到 `191/200` 和 `199/200`，代价是平均有效试次增加约 2–3 倍（`19.3`、`29.8` 对 `9.7`）。
4. 极端观察者（`T=0.95`，超出配置的 `0.1–0.9` 边界）在完整输出中即使完成也显示不可避免的大偏差：决定上限的是边界而不是观察者。配置范围必须覆盖希望测量的观察者范围。

## 模拟能说明与不能说明什么

它是确定性性质检查：相同种子和配置给出相同回答链，独立 Python 重放核对算术与状态转移。它**不是**人类观察者遵循该 Weibull 曲线的证据，也不能把这里的数字直接迁移到实验室。它也不检验试次顺序随机化、无效试次、显示时序、适应、练习或判断标准变化；这些属于宿主协议。

示例通过或模拟完成率 100% 都不能证明阈值具有科研可靠性。应同时报告观察者曲线、种子集、配置、估计率、偏差、RMSE、平均试次、边界命中和缺失原因。精确的会话停止与反转规则见[阶梯可靠性](staircase-reliability.md)。

## 常见错误

- **只看完成的会话。** 如果多数种子没达到 `min_used_reversals`，少数完成阈值的均值就是选择后的子集。始终报告 `estimated_rate` 与缺失原因。
- **用 `T` 而不是工作点算偏差。** 阶梯目标是约 79.37% 正确率；基线曲线对应水平是 `0.3891`，不是 `0.4`。
- **把 `log10_sd` 当置信区间或标准误。** 它是单次会话已用反转水平的样本标准差。
- **只挑一个好看的种子。** 示例使用 `1..=200`；单条轨迹可能因与程序无关的原因看起来收敛或发散。
- **忽略观察者的失误率/猜测率/斜率。** 相同 `T` 下 4AFC 猜测率或高失误率会改变目标水平与难度；集合专门包含这些情况。
- **用合成运行宣称人类可靠性。** 模拟只验证模型假设下的算法，不验证视觉科学结果。

## 版本、复算与参考资料

`observer` 包已包含在 Mooncakes `0.6.0`（及更早的 `0.5.0`）中；命令从 `0.6.0` 源码树运行。复算摘要运行上面的两条命令。从保存的输出重建图：

```bash
moon run examples/staircase_robustness --target js > /tmp/robustness.out
python3 validation/staircase_matrix_figure.py /tmp/robustness.out docs/images/staircase-config-matrix.svg
```

参考资料：

- Levitt, H. (1971). Transformed up-down methods in psychoacoustics.
  *Journal of the Acoustical Society of America*, 49(2B), 467–477.
  <https://pubmed.ncbi.nlm.nih.gov/5541744/>
- García-Pérez, M. A. (1998). Forced-choice staircases with fixed step
  sizes: asymptotic and small-sample properties. *Vision Research*,
  38(12), 1861–1881. <https://pubmed.ncbi.nlm.nih.gov/9797963/>
- Treutwein, B. (1995). Adaptive psychophysical procedures. *Vision
  Research*, 35(17), 2503–2522.
  <https://pubmed.ncbi.nlm.nih.gov/8593923/>
- [observer 说明](../../../observer/README.md) · [staircase 说明](../../../staircase/README.md)
