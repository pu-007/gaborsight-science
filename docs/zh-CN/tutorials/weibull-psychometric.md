# 心理测量函数与 Weibull 模型

[简体中文首页](../../../README.zh-CN.md) · [用户指南](../user-guide.md) · [English](../../tutorials/weibull-psychometric.md) · [示例与图版](../examples.md) · [模拟观察者](simulated-observers.md)

检测实验只记录二值回答：答对或答错、看见或没看见。把每次试验的回答按刺激强度汇总，正确概率会随强度升高。把刺激水平映射到正确概率的曲线就是**心理测量函数**。没有明确的曲线，“阈值”就没有唯一的数值含义：有人指 75% 正确率，有人指 82%，而等步长三下一上阶梯的零漂移点约为 79.37%。

本教程使用 `pu-007/gaborsight-science/observer` 中的确定性 Weibull 曲线：

```text
p(x) = γ + (1 − γ − δ) · (1 − exp(−(x / T)^β))
```

下面说明每个参数的含义，为什么曲线参数 `T` 不等于 75% 正确率阈值，以及怎样用独立计算核对实现。

## 曲线与参数

| 符号 | 含义 | 单位 / 有效范围 | 典型 2IFC 对比度实验 |
|---|---|---|---|
| `x` | 刺激水平（例如名义 Michelson 对比度） | 有限，`x >= 0`，与 `T` 同单位 | `0` 到 `1` |
| `p(x)` | 正确回答概率 | `[0, 1]` | 观察到的正确率 |
| `T` | Weibull 尺度参数：Weibull 因子等于 `1 − e⁻¹` 时的 `x` | 有限，`T > 0` | 拟合出的阈值参数 |
| `β` | 斜率（形状）参数 | 有限，`β > 0` | 对比度任务常见约 1–4 |
| `γ` | 猜测率（下渐近线） | 有限，`0 <= γ < 1` | 2IFC 取 `0.5`，4AFC 取 `0.25` |
| `δ` | 失误率（上渐近线为 `1 − δ`） | 有限，`0 <= δ < 1` | 较小，例如 `0.02` |

实现要求 `γ + δ < 1`，`x` 有限且非负，`T`、`β` 有限且为正。模型可达到的正确率严格位于 `γ` 与 `1 − δ` 之间。给定目标正确率 `a`，反解曲线得到

```text
x(a) = T · (−ln(1 − (a − γ) / (1 − γ − δ)))^(1/β)
```

其中 `γ < a < 1 − δ`；范围外 `level_for_accuracy` 抛出 `InvalidAccuracy`。当 `x = T` 时，正确率为 `γ + (1 − γ − δ)(1 − e⁻¹)`；默认 2IFC 曲线约为 `0.8034`，既不是 `0.5` 也不是 `0.75`。`T` 是尺度参数。

![五条 Weibull 曲线共享阈值 T=0.4，但斜率、猜测率和失误率不同。左图为正确概率随水平的变化；右图显示 75% 正确率对应的水平各不相同。](../../images/weibull-curves.svg)

*图：来自 [examples/weibull_curves/main.mbt](../../../examples/weibull_curves/main.mbt) 的合成曲线（`observer-weibull-minstd-v1`）。五条曲线都取 `T = 0.4`；`β` 为 1.2、2 或 4，`γ` 为 0.25 或 0.5，`δ` 为 0.02 或 0.10。右图画出 `level_for_accuracy(0.75)`。[原尺寸 SVG](../../images/weibull-curves.svg) · [重建方法](../../gallery.md#tutorial-figures)*

## 参数如何影响实验

- **猜测率 `γ`** 由任务与备选项数量决定，本包不把它作为自由参数拟合。两时段迫选（2IFC）检测每次只有一个目标时段，盲猜正确率为 50%，所以 `γ = 0.5`；四选一时 `γ = 0.25`。
- **失误率 `δ`** 表示高水平下偶尔答错。忽略失误率会把拟合斜率压低，并可能把 `T` 向下拉。
- **斜率 `β`** 决定 `p(x)` 上升的快慢。曲线越平缓，需要的试次或水平范围越大；曲线越陡，阶梯步长越容易越过阈值。斜率也会改变相同 `T` 下的 `level_for_accuracy(a)`。
- **阈值 `T`** 缩放横轴。`β`、`γ`、`δ` 不变时，`T` 加倍会让曲线水平右移一倍。

对基线曲线（`T=0.4`、`β=2`、`γ=0.5`、`δ=0.02`），75% 正确率对应水平 `0.3430934088504159`，90% 对应 `0.5354264796183402`。三下一上阶梯常说的零漂移正确率是 `2^(-1/3) ≈ 0.7937`，在线上对应约 `0.3891`。这是不同问题，不能互换阈值。阶梯实际水平统计的行为见[阶梯可靠性](staircase-reliability.md)。

## 运行示例并阅读输出

在 `0.6.0` 源码仓库根目录运行：

```bash
set -o pipefail
moon run examples/weibull_curves --target js | python3 validation/weibull_curves.py
moon test observer --target all --deny-warn
```

验证器对 5 条曲线 × 101 个水平以及 20 个反解算例逐项核对，参考公式由独立 Python 实现。其摘要为：

```text
5 curves x 101 levels, 20 inverse checks; max abs err=1.11e-16
```

`moon run examples/weibull_curves --target js` 的实际输出节选（共 532 行）：

```text
weibull-curves-v1 observer-weibull-minstd-v1
curve label=baseline threshold=0.4 slope=2 guess_rate=0.5 lapse_rate=0.02
curve label=shallow threshold=0.4 slope=1.2 guess_rate=0.5 lapse_rate=0.02
curve label=steep threshold=0.4 slope=4 guess_rate=0.5 lapse_rate=0.02
curve label=guess4afc threshold=0.4 slope=2 guess_rate=0.25 lapse_rate=0.02
curve label=lapsehigh threshold=0.4 slope=2 guess_rate=0.5 lapse_rate=0.1
accuracy label=baseline accuracy=0.75 level=0.3430934088504159
accuracy label=shallow accuracy=0.75 level=0.309728115878499
accuracy label=steep accuracy=0.75 level=0.37045561615417083
accuracy label=guess4afc accuracy=0.75 level=0.4298772336784987
accuracy label=lapsehigh accuracy=0.75 level=0.39614729644650637
accuracy label=lapsehigh accuracy=0.9 InvalidAccuracy
accuracy label=lapsehigh accuracy=0.95 InvalidAccuracy
```

五条曲线的 `T` 都是 `0.4`，但 75% 水平从 `0.3097`（浅斜率）到 `0.4299`（4AFC 猜测率）不等。`lapsehigh` 的上限是 `1 − δ = 0.9`，所以 0.9 和 0.95 不可达，API 抛出 `InvalidAccuracy`，而不是返回哨兵值。输出另含 505 行 `curve_probability`，用于绘制插图。

## 自己复算

- `validation/weibull_curves.py` 不导入 MoonBit 代码，按公式重算所有概率与反解，绝对误差容限为 `1e-12`。
- `moon test observer --target all --deny-warn` 检查合法值、非法输入、反解和曲线边界。
- 公开接口见 [`observer/README.md`](../../../observer/README.md) 与 [API 参考](../api-reference.md#12-模拟观察者与会话模拟--pu-007gaborsight-scienceobserver)。
- 要用观测数据拟合曲线，请继续阅读[似然、拟合质量与不确定度](fit-likelihood.md)。

## 常见错误

1. **把 `T` 叫作“75% 阈值”或“50% 阈值”**。`T` 是 Weibull 尺度参数；要报告某个正确率，应写明该正确率，并用 `level_for_accuracy` 换算。
2. **用错猜测率**。2IFC 与 4AFC 曲线不能互换；4AFC 在 `x=0` 附近的概率应接近 `0.25`，不是 `0.5`。
3. **请求不可达的正确率**。`a <= γ` 或 `a >= 1 − δ` 在模型内不可能，API 会拒绝，不会静默截断。
4. **混用水平单位**。`x` 与 `T` 必须使用同一单位（例如 Michelson 对比度）。不要把辨别任务的相对增量 `Δ` 当作检测阈值，见[对比敏感度](contrast-sensitivity.md)。
5. **把拟合曲线当作机制证明**。Weibull 拟合得好说明这条曲线能描述数据，本身不能证明神经通道、临床缺陷或因果过程。

## 边界与版本说明

该曲线是合成观察者的参数模型。固定 `γ` 与 `δ` 时，小样本容易在斜率与失误率之间权衡；`fit` 包要求调用方提供这两个比率。真实观察者可能出现非 Weibull 行为、判断标准变化、适应和不恒定失误。本教程不证明人类正确率或可靠性。

`observer` 包及其 `Curve` 接口已包含在已发布 `0.6.0`（及更早的 `0.5.0`）中。上面的命令从 `0.6.0` 源码仓库运行示例；消费者模块执行 `moon add pu-007/gaborsight-science@0.6.0` 后也可以使用相同的公开调用。本页独立校验同样使用源码树中的 Python 验证器。

## 重建与参考资料

```bash
moon run examples/weibull_curves --target js | python3 validation/weibull_curves.py
python3 validation/weibull_curves_figure.py <saved-output> docs/images/weibull-curves.svg
```

模型与解释的参考资料：

- Macmillan, N. A. & Creelman, C. D. (2005). *Detection Theory: A User's Guide* (2nd ed.). Lawrence Erlbaum.
- Kingdom, F. A. A. & Prins, N. (2016). *Psychophysics: A Practical Introduction* (2nd ed.). Academic Press.
- Wichmann, F. A. & Hill, N. J. (2001). The psychometric function: I.
  Fitting, sampling, and goodness of fit. *Perception & Psychophysics*,
  63(8), 1293–1313. <https://doi.org/10.3758/BF03194544>
- Quick, R. F. (1974). A vector-magnitude model of contrast detection.
  *Kybernetik*, 16(2), 65–67. <https://doi.org/10.1007/BF00271628>
