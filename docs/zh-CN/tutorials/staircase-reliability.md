# 反转、停止规则与阈值可靠性

[简体中文首页](../../../README.zh-CN.md) · [用户指南](../user-guide.md) · [English](../../tutorials/staircase-reliability.md) · [示例与图版](../examples.md) · [模拟观察者](simulated-observers.md)

阶梯会话是一个小型确定性状态机：每次有效回答更新连对计数，某一步可能改变刺激水平，真正改变移动方向时才记录一次反转。宿主停止会话后，`Session::estimate()` 把已记录的反转水平转成阈值，或给出明确的缺失原因。规则很容易混淆：**反转**不是每次回答改变，`log10_sd` 不是置信区间，到达停止规则也不代表短会话达到科研可靠性。

本教程用可运行会话示例和现有稳健性集合，逐步解释 `pu-007/gaborsight-science/staircase` 的精确规则。

## 规则、反转与停止优先级

- `Streak::respond(correct~)` 有 `Zero`、`One`、`Two` 三个状态。连续三次正确产生 `Hold`、`Hold`、`Decrease` 并回到 `Zero`；任何有效错误回答回到 `Zero` 并给出 `Increase`。是否有效由宿主决定；无效尝试不能调用 `Session::respond`。
- 步进方向指物理刺激强度。`Geometric(decrease_ratio~, increase_ratio~)` 乘正水平；`Linear(decrease_step~, increase_step~)` 加减与水平同单位的正增量。结果夹到 `[min_level, max_level]`。
- 非 `Hold` 请求的目标 `<= min_level` 或 `>= max_level` 时计一次边界命中。若夹取后水平没变，转移的 `moved = false`，不会建立方向，也不会产生反转。
- 只有实际移动后才存在**方向**。只有实际移动改变上次方向时才记录一次**反转**；反转水平记录改变方向前的水平。因此仅仅从答对变答错本身不构成反转；水平必须真的向相反方向移动。
- 每次有效回答后先检查停止。达到 `target_reversals` 返回 `ReversalTarget`，即使同一回答也达到 `max_valid_trials`；否则达到 `max_valid_trials` 返回 `ValidTrialLimit`。停止后再调用 `respond` 返回原会话与无移动的 `Hold` 转移。

估计原因优先级如下：

| 优先级 | 原因 | 精确条件 |
|---:|---|---|
| 1 | `NoValidResponses` | `valid_count == 0` |
| 2 | `NotStopped` | `stop_reason` 为 `None` |
| 3 | `BoundDominated` | `bound_hit_count >= valid_count − valid_count / 2` |
| 4 | `InsufficientReversals` | 丢弃 `discard_initial_reversals` 个反转水平后，剩余少于 `min_used_reversals` |
| 5 | `UnrepresentableThreshold` | 还原后的几何均值不是有限正 `Double` |
| 6 | `Estimated` | 其他情况；有 `threshold` |

`Estimated` 时阈值是已用反转水平的几何均值，在 log10 域计算：

```text
threshold = 10 ^ ( mean(log10(level_i)) )
log10_sd  = log10(level_i) 的样本标准差（分母 n − 1；n < 2 时为 None）
```

缺失字段为 `None`/`null`，绝不用 0 补缺。反转数是审计计数，不是置信区间。`log10_sd` 描述单次会话内反转水平的离散程度，不是标准误，也不衡量会话间偏差。

## 运行会话示例

在本版源码仓库根目录运行：

```bash
set -o pipefail
moon run examples/staircase_session --target js | python3 validation/staircase_session.py
moon test staircase --target all --deny-warn
```

独立重放摘要：

```text
staircase-session-v1: 8 trials, 3 reversals, 2 used;
threshold=0.3535533905932738 log10_sd=0.2128603512745581;
max abs err=2.78e-17
```

`moon run examples/staircase_session --target js` 的实际输出：

```text
staircase-session-v1
config start=0.5 min=0.125 max=1 domain=geometric decrease_ratio=0.5 increase_ratio=2 target_reversals=3 max_valid_trials=30 discard_initial_reversals=1 min_used_reversals=2
trial	correct	step	before	after	moved	reversal	valid	reversals	bound_hits	stop
1	true	Hold	0.5	0.5	false	false	1	0	0	none
2	true	Hold	0.5	0.5	false	false	2	0	0	none
3	true	Decrease	0.5	0.25	true	false	3	0	0	none
4	false	Increase	0.25	0.5	true	true	4	1	0	none
5	true	Hold	0.5	0.5	false	false	5	1	0	none
6	true	Hold	0.5	0.5	false	false	6	1	0	none
7	true	Decrease	0.5	0.25	true	true	7	2	0	none
8	false	Increase	0.25	0.5	true	true	8	3	0	ReversalTarget
estimate reason=Estimated threshold=0.3535533905932738 log10_sd=0.21286035127455813 valid=8 reversals=3 used=2 bound_hits=0
```

第 3 次试次第一次 `Decrease`；第 4 次 `0.25 → 0.5`（`Increase`）记录反转水平 `0.25`。第 7 次记录 `0.5`；第 8 次记录 `0.25` 并因 3 次反转停止。`discard_initial_reversals = 1` 丢弃首次反转水平 `0.25`，留下 `0.5` 与 `0.25`。几何均值为 `sqrt(0.5 × 0.25) = 0.3535533905932738`；log10 样本标准差（分母 `2 − 1 = 1`）为 `0.21286035127455813`。独立 Python 脚本不导入 MoonBit 代码，逐行复算全部转移与估计。

![阶梯稳健性图：四个确定性模拟观察者配置的估计率柱状图与基线收敛轨迹。](../../images/staircase-robustness.svg)

*图：[examples/staircase_robustness/main.mbt](../../../examples/staircase_robustness/main.mbt) 的既有确定性输出，由 `validation/staircase_robustness_figure.py` 重建。基线观察者 `T=0.4`、`β=2`、`γ=0.5`、`δ=0.02`；79.37% 目标水平为 `0.3891`。短线性配置 158/200 种子完成、RMSE `0.0667`；短几何配置 177/200 完成、RMSE `0.1115`；较长的线性配置提高完成率、降低 RMSE，代价是试次增加。A 图百分比取整，最右柱的 100% 对应 199/200（99.5%），有一次未能估计。B 图横轴从第 1 次试验起算。[原尺寸 SVG](../../images/staircase-robustness.svg) · [模拟观察者](simulated-observers.md) · [重建方法](../../gallery.md#staircase-robustness)*

## 为什么短会话完成也不代表可靠

12 试次 / 2 反转配置用于跑通流程和教学，不是经过验证的科研阈值。三个机制使它粗糙：

1. **反转水平少。** 只有两个反转（且 `discard = 0`）时，几何均值由两个离散水平决定；`log10_sd` 只有一个自由度，跨会话抽样变异很大。
2. **离散步长与有限范围。** 在 `[0.1, 0.9]` 上用 `0.1` 线性步长会量化可能估计值；几何步长 `×0.5 / ×2` 跳动很大，容易来回反弹。
3. **未收敛即停止与边界。** 一到 `target_reversals` 就停止，轨迹未必稳定。如果许多回答命中边界，`BoundDominated` 会拒绝报告数值，而不是把边界当阈值。

稳健性表（见[模拟观察者](simulated-observers.md)）给出基线观察者的后果：短线性完成 79%、RMSE `0.0667`；短几何完成 88.5%、RMSE `0.1115`；30 试次 4 反转（丢弃 1 次）完成 95.5%、RMSE `0.0623`；60 试次 6 反转（丢弃 1 次）完成 99.5%、RMSE `0.0420`。集合还覆盖低/高阈值、范围外阈值、4AFC 猜测率、高失误率和浅/陡斜率。范围外曲线的大误差是设计警告，不应靠隐藏报告来掩盖。

因此短会话通过只证明软件流程与算术跑完。科研可靠性需要明确目标正确率、足够反转/试次、覆盖观察者的水平范围、显式缺失原因，以及与估计一起报告的不确定度。本包不对反转水平估计量声称置信区间覆盖率。

## 常见错误

- **把每次答错都当反转。** 反转需要实际水平移动并改变方向；只有 `Decrease` 后第一次 `Increase` 才有前方向可反转。
- **把被夹取的请求当反转。** 夹取后没有移动（`moved = false`）不会建立方向，也不计反转；边界命中仍然计数。
- **把无效试次提交给 `respond`。** 早按、超时、失焦和重复事件由宿主有效性过滤；直接传入会改变阶梯状态。
- **把 `log10_sd` 当置信区间**，或把反转数当精度度量。
- **把相对增量或间距当对比度阈值。** 估计量保持调用方的水平单位；它不知道数字是 Michelson 对比度、相对增量 `Δ`、度还是波长。只能按对应协议定义换算，见[对比敏感度](contrast-sensitivity.md)。
- **忽略优先级规则。** `NoValidResponses` 优先于 `NotStopped`；`BoundDominated` 与 `InsufficientReversals` 即使在停止后也可能返回 `None`；同一回答同时达到两个停止条件时 `ReversalTarget` 优先。

## 边界、版本与参考资料

会话不读时钟也不存储：有效性、去重、持久化、恢复与导出由宿主负责。估计量不拟合心理测量函数，不跨频率汇总，也不提供临床解释。本页使用的包接口已包含在 Mooncakes `0.6.0`（及更早的 `0.5.0`）中；命令从本版源码树运行。重建图：

```bash
moon run examples/staircase_robustness --target js > /tmp/robustness.out
python3 validation/staircase_robustness_figure.py /tmp/robustness.out docs/images/staircase-robustness.svg
python3 validation/staircase_matrix_figure.py /tmp/robustness.out docs/images/staircase-config-matrix.svg
```

参考资料：

- Levitt, H. (1971). Transformed up-down methods in psychoacoustics.
  *Journal of the Acoustical Society of America*, 49(2B), 467–477.
  <https://pubmed.ncbi.nlm.nih.gov/5541744/>
- García-Pérez, M. A. (1998). Forced-choice staircases with fixed step
  sizes: asymptotic and small-sample properties. *Vision Research*,
  38(12), 1861–1881. <https://pubmed.ncbi.nlm.nih.gov/9797963/>
- Wetherill, G. B. & Levitt, H. (1965). Sequential estimation of points
  on a psychometric function. *British Journal of Mathematical and
  Statistical Psychology*, 18, 1–10.
  <https://pubmed.ncbi.nlm.nih.gov/5857534/>
- [staircase 包说明](../../../staircase/README.md) · [`examples/staircase_session`](../../../examples/staircase_session/main.mbt) · [独立参考](../../../validation/staircase_session.py)
