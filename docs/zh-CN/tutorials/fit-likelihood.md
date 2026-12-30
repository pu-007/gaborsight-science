# 似然、拟合质量与不确定度

[简体中文首页](../../../README.zh-CN.md) · [用户指南](../user-guide.md) · [English](../../tutorials/fit-likelihood.md) · [示例与图版](../examples.md) · [Weibull 模型](weibull-psychometric.md)

最大似然拟合返回一条曲线和一个对数似然值。它是点估计，不是“拟合一定接近真值”的证明。一个有限样本给出的阈值 `0.33` 可能与真实阈值 `0.40` 相容；要说明相容程度，必须报告不确定度并检查拟合假设。

`pu-007/gaborsight-science/fit` 用固定猜测率与失误率，在 Weibull 阈值和斜率上执行确定性网格加模式搜索。它有意不返回置信区间，也不返回拟合优度 p 值。本教程区分似然目标、优化器、拟合诊断和不确定度，并说明怎样只用公开的 `observer` 与 `fit` 接口计算剖面似然区间与参数自助法，不新增科学 API。

## 优化器在最大化什么

对独立二值观测 `(x_i, y_i)`（`y_i ∈ {0, 1}`），伯努利对数似然为

```text
ℓ(T, β) = Σ_i [ y_i · ln p_i + (1 − y_i) · ln(1 − p_i) ]
```

其中 `p_i = p(x_i; T, β, γ, δ)` 使用 `FitConfig` 中给定的固定比率。实现先把每个概率因子 `q` 夹到 `[1e-15, 1 − 1e-15]` 再取 `ln`，避免零概率观测产生 `−inf`；这保护了搜索，也意味着报告的 `log_likelihood` 是正则化后的目标值。

搜索先在 `log10` 阈值与斜率边界内评估 `33 × 17` 网格，再用 8 邻域模式搜索精修最佳格点。每轮没有改进就把步长减半，两轴 `log10` 步长都至多 `1e-10` 或满 256 轮时停止。`Fit` 报告：

| 字段 | 含义 |
|---|---|
| `curve` | 拟合的 `threshold`、`slope` 以及固定的 `guess_rate`、`lapse_rate` |
| `log_likelihood` | 最大化后的截断对数似然 |
| `evaluations` | 似然评估次数 |
| `at_boundary` | 拟合参数位于任一边界 `1e-9`（log10）以内时为 true |

`evaluations` 是审计计数，不是精度分数。固定数据与配置下优化器是确定性的；不同数学库实现可能在末位产生稍有不同的步进。

## 本教程使用的诊断

`fit` 包本身只给点估计。可运行示例用公开接口构造三类标准诊断：

- **偏差与 Pearson 拟合优度。** 按水平汇总 `n` 次中答对 `k` 次，计算饱和模型对数似然 `ℓ_sat`、偏差 `D = 2(ℓ_sat − ℓ)` 以及 `X² = Σ (k − n p)²/(n p) + ((n−k) − n(1−p))²/(n(1−p))`。估计两个参数（`T`、`β`）且固定比率时，若各水平期望计数合理，近似自由度是 `levels − 2`。示例只报告统计量与 `df`，不报告 p 值；稀疏格与固定 `γ`/`δ` 使卡方参考只是近似。
- **单参数剖面似然。** 把另一参数固定在最大似然点，在网格上计算 `D_prof(θ) = 2(ℓ̂ − ℓ(θ, β̂))`。满足 `D_prof(θ) <= 3.841458820694124` 的集合是单参数近似 95% 剖面似然区间（`χ²₁,0.95 = 3.841`）。网格决定分辨率；该区间不是对所有设计都成立的覆盖率保证。
- **参数自助法。** 从拟合曲线出发，用确定性种子模拟新数据集，以相同配置逐次重新拟合，再汇总拟合阈值和斜率的离散程度。它估计的是在拟合模型与既定设计条件下的变异性。

![合成似然诊断示例的三个面板：带观测比例的拟合 Weibull 曲线、阈值剖面偏差与 95% 截断线、参数自助法拟合阈值与真值和拟合值。](../../images/likelihood-diagnostics.svg)

*图：来自 [examples/likelihood_diagnostics/main.mbt](../../../examples/likelihood_diagnostics/main.mbt) 的实际输出（`likelihood-diagnostics-v1`）：8 个固定水平 × 20 次试次，种子 4242，真值 `T=0.4`、`β=2`、`γ=0.5`、`δ=0.02`；24 次自助重拟合。面板 B 的阴影是网格计算的 95% 剖面集合。[原尺寸 SVG](../../images/likelihood-diagnostics.svg) · [重建方法](../../gallery.md#tutorial-figures)*

## 运行示例并解读数字

在 `0.6.0` 源码仓库根目录运行：

```bash
set -o pipefail
moon run examples/likelihood_diagnostics --target js | python3 validation/likelihood_diagnostics.py
moon test fit --target all --deny-warn
```

独立验证器不导入 MoonBit 代码，重新计算伪随机回答、确定性拟合、剖面网格、拟合优度统计量与全部 24 次自助重拟合。输出摘要：

```text
fit threshold=0.332158228922 slope=1.2361462548 evaluations=945;
bootstrap 24/24 success; max abs err=2.97e-08
```

MoonBit 示例的实际输出节选：

```text
likelihood-diagnostics-v1 observer-weibull-minstd-v1 weibull-fit-grid-v1
config seed=4242 trials_per_level=20 levels=0.1,0.2,0.25,0.3,0.4,0.5,0.65,0.8 truth_threshold=0.4 truth_slope=2 guess_rate=0.5 lapse_rate=0.02 bootstrap_replications=24 bootstrap_seed_base=5000
fit threshold=0.33215822892227215 slope=1.236146254797646 guess_rate=0.5 lapse_rate=0.02 log_likelihood=-71.78385568560454 evaluations=945 at_boundary=false
check log_likelihood_mle=-71.78385568560454 fit_log_likelihood=-71.78385568560454 abs_delta=0
profile95 parameter=threshold low=0.245 high=0.45999999999999996 mle_log_likelihood=-71.78385568560454 chi_square_95=3.841458820694124
profile95 parameter=slope low=0.65 high=2.0500000000000003 mle_log_likelihood=-71.78385568560454 chi_square_95=3.841458820694124
gof levels=8 trials=160 pearson=5.716588762124677 deviance=6.199452173522166 df=6 saturated_log_likelihood=-68.68412959884373 deviance_from_ll=6.199452173521621
bootstrap replications=24 successes=24 failures=0 at_boundary=0 mean_threshold=0.34060151551045575 sd_threshold=0.06079318898120555 mean_slope=1.2554340001102717 sd_slope=0.48329391555137335
```

建议按下面的顺序读结果：

1. 点拟合（`T=0.332`、`β=1.236`）与生成真值（`0.4`、`2.0`）有差距。每个水平只有 20 次试次时这很常见；`T` 的剖面区间在该网格上约为 `[0.245, 0.460]`，包含 `0.4`。如果不报告不确定度，点估计会显得比实际更精确。
2. 剖面网格步长为 `0.005`，区间端点取网格值。斜率区间 `[0.65, 2.05]` 刚好包含真值 `2.0`；自助法斜率离散也很大（`SD ≈ 0.48`）。
3. 拟合优度偏差约 `6.20`、`df = 6`；饱和一致性检查 `deviance_from_ll` 与公式在 `5e-13` 内一致。这不能证明模型正确，只是按水平概括残差的不一致程度。
4. 自助法平均阈值 `0.341` 接近点拟合，样本 `SD ≈ 0.061` 小于剖面半宽，因为自助法以拟合曲线为条件且只做了 24 次重复。它是诊断，不是覆盖率保证。

## 最小 API 用法

核心调用模式见 [examples/likelihood_diagnostics/main.mbt](../../../examples/likelihood_diagnostics/main.mbt)：

```moonbit
let config = @fit.FitConfig::new(
  guess_rate=0.5, lapse_rate=0.02,
  threshold_min=0.05, threshold_max=2.0,
  slope_min=0.25, slope_max=8.0,
)
let fit = @fit.fit_weibull(
  ReadOnlyArray::from_iter(observations.iter()), config~,
)
let p = fit.curve.probability(level~)
```

若需为剖面或自助步计算候选对数似然，可构造候选 `@observer.Curve::new(...)`，对每条观测调用 `curve.probability(level~)`，并按文档应用 `[1e-15, 1−1e-15]` 截断。不要调用私有辅助函数或手改 `.mbti`。

## 常见错误

- **把 `log_likelihood` 当作绝对拟合度量。** 只有相同数据、相同固定比率下更大的对数似然才更好；饱和模型通过偏差提供参考。
- **忽略 `at_boundary`。** 拟合停在配置边界上意味着决定估计的是边界而不是数据；应放宽边界或报告边界状态。
- **使用被网格边缘截断的剖面区间。** 如果集合碰到网格边缘，应扩展网格；示例把阈值网格设为 `0.15–0.65`，覆盖整个接受区域。
- **把自助法 SD 当作置信区间覆盖率结论。** 自助法把拟合曲线当真值并假设设计不变；模型错设、失误率变化和场间差异不在这项模拟内。
- **把固定猜测率/失误率不同的拟合当作嵌套似然比较。** 保持比率固定并记录，或在满足似然比条件时有意比较模型。
- **直接计算 `ln(0)`。** 包的截断是文档约定；复算自定义目标时必须保持一致，否则似然会分歧。

## 边界与版本说明

示例使用合成二值观测和 24 次自助重复以控制运行时间。它不在公共 API 中实现置信区间，也不检验重复实验的覆盖率。`fit` 包只返回确定性点估计；本页诊断是用公开 `@observer.Curve` 与 `@fit.fit_weibull` 构建的教学代码。

`observer` 与 `fit` 包已包含在 Mooncakes `0.6.0`（及更早的 `0.5.0`）中。示例命令从 `0.6.0` 源码树运行；消费者模块执行 `moon add pu-007/gaborsight-science@0.6.0` 后可用相同的公开调用。`validation/likelihood_diagnostics.py` 是源码树的独立校验，不是已发布包 API。

## 重建与参考资料

```bash
moon run examples/likelihood_diagnostics --target js | python3 validation/likelihood_diagnostics.py
moon run examples/likelihood_diagnostics --target js > /tmp/likelihood.out
python3 validation/likelihood_diagnostics_figure.py /tmp/likelihood.out docs/images/likelihood-diagnostics.svg
```

- Wichmann, F. A. & Hill, N. J. (2001). The psychometric function: I.
  Fitting, sampling, and goodness of fit. *Perception & Psychophysics*,
  63(8), 1293–1313. <https://doi.org/10.3758/BF03194544>
- Pawitan, Y. (2001). *In All Likelihood: Statistical Modelling and
  Inference Using Likelihood*. Oxford University Press.
- Efron, B. & Tibshirani, R. J. (1993). *An Introduction to the Bootstrap*.
  Chapman & Hall.
- [fit 包说明](../../../fit/README.md) · [observer 包说明](../../../observer/README.md)
