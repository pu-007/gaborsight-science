# 恒定刺激法

[简体中文首页](../../../README.zh-CN.md) · [用户指南](../user-guide.md) · [English](../../tutorials/constant-stimuli.md) · [示例与图版](../examples.md) · [似然与拟合](fit-likelihood.md)

在**恒定刺激法**中，实验者预先选定一组固定刺激水平，以预定（通常随机）次序对每个水平呈现多次。与自适应阶梯不同，水平不会因为上一次回答而改变。它能直接描绘完整心理测量函数，但会把试次浪费在兴趣区之外，并且强烈依赖水平范围能否跨过过渡区。

Science 不提供恒定刺激调度 API；宿主负责呈现固定水平并记录回答。现有 `observer` 与 `fit` 包可以模拟回答并拟合所得观测。本教程展示这种组合，并区分由宿主负责的设计决策与库调用。

## 设计与似然

选择同一单位（例如名义 Michelson 对比度）的 `K` 个水平 `x₁ < ... < x_K`，每个水平 `n_k` 次试次。记第 `k` 个水平答对 `k_k` 次。固定 `γ`、`δ` 时，Weibull 参数 `(T, β)` 的二项似然为

```text
L(T, β) = Π_k p_k^k_k · (1 − p_k)^(n_k − k_k)
ln L    = Σ_k [ k_k ln p_k + (n_k − k_k) ln(1 − p_k) ]
```

`fit` 包接受逐次 `Observation(level~, correct~)`，不是汇总计数；每次试次给一条记录。确定性优化器见[似然、拟合质量与不确定度](fit-likelihood.md)。目标正确率 `a` 对应的拟合阈值用 `fit.curve.level_for_accuracy(accuracy~ a)` 求得，要求 `γ < a < 1 − δ`。

参数的实际影响：

- **水平范围。** 如果所有水平都在过渡区以下且接近猜测，或以上且接近天花板，拟合会被边界控制并报告 `at_boundary = true`。水平应覆盖预期过渡区两侧。
- **每水平试次数。** 二项噪声按 `1/√n` 缩小；曲线平缓或失误率较小时，需要更多试次才能区分曲线。
- **固定猜测率/失误率。** `FitConfig` 要求提供它们；它们是任务参数，不是拟合值。把 2IFC 的 `γ=0.5` 用于 4AFC 会偏置曲线。
- **次序。** 库不做水平次序随机化或平衡；示例为确定性重放采用固定区组次序。真实宿主应随机化试次次序并审计无效回答。

![恒定刺激法：八个固定对比度水平的观测比例与 Wilson 95% 区间，以及拟合和真实 Weibull 曲线。](../../images/constant-stimuli.svg)

*图：[examples/constant_stimuli/main.mbt](../../../examples/constant_stimuli/main.mbt) 的确定性输出（`constant-stimuli-v1`）：8 个固定水平 × 20 次试次，种子 2025，真值 `T=0.4`、`β=2`、`γ=0.5`、`δ=0.02`。点为观测比例与计算的 Wilson 95% 区间；曲线为拟合和真实 Weibull 函数。[原尺寸 SVG](../../images/constant-stimuli.svg) · [重建方法](../../gallery.md#tutorial-figures)*

## 运行示例并阅读输出

在 `0.6.0` 源码仓库根目录运行：

```bash
set -o pipefail
moon run examples/constant_stimuli --target js | python3 validation/constant_stimuli.py
moon test fit --target all --deny-warn
```

独立 Python 校验不导入 MoonBit 代码，重放确定性观察者与网格/模式搜索拟合：

```text
160 fixed-level trials; fit threshold=0.393159911697 slope=1.87333297455
evaluations=977; max abs err=0
```

`moon run examples/constant_stimuli --target js` 的完整实际输出：

```text
constant-stimuli-v1 observer-weibull-minstd-v1 weibull-fit-grid-v1
config seed=2025 trials_per_level=20 levels=0.1,0.2,0.25,0.4,0.5,0.6,0.75,0.9 truth_threshold=0.4 truth_slope=2 guess_rate=0.5 lapse_rate=0.02
observations count=160 final_state=1321910917
level value=0.1 trials=20 correct=13 proportion=0.65 model_probability=0.5290817298495316
level value=0.2 trials=20 correct=11 proportion=0.55 model_probability=0.6061756241257257
level value=0.25 trials=20 correct=15 proportion=0.75 model_probability=0.6552157538423701
level value=0.4 trials=20 correct=15 proportion=0.75 model_probability=0.8034178682377077
level value=0.5 trials=20 correct=17 proportion=0.85 model_probability=0.879386534167473
level value=0.6 trials=20 correct=19 proportion=0.95 model_probability=0.929408372210305
level value=0.75 trials=20 correct=20 proportion=1 model_probability=0.9657299761346438
level value=0.9 trials=20 correct=19 proportion=0.95 model_probability=0.9769617365948069
fit threshold=0.39315991169722325 slope=1.8733329745540759 guess_rate=0.5 lapse_rate=0.02 log_likelihood=-67.99431796764296 evaluations=977 at_boundary=false
threshold75 true=0.3430934088504159 fit=0.3337453137888604 abs_error=0.009348095061555484
```

每水平 20 次试次时，观测比例有二项波动（例如水平 `0.4` 观测 `0.75`、模型 `0.803`）；拟合得到 `T=0.393`（真值 `0.4`）、`β=1.873`（真值 `2`）。75% 正确率水平为 `0.3337`（真值 `0.3431`，绝对误差 `0.00935`）。单个数据集不能确立偏差或覆盖率，应使用 `likelihood_diagnostics` 与稳健性集合做重复种子检查。

调用模式很简单：

```moonbit
let observation = @fit.Observation::new(level~, correct~)
let fit = @fit.fit_weibull(observations, config~)
let p75 = fit.curve.level_for_accuracy(accuracy=0.75)
```

完整观察者循环与固定配置见[示例源码](../../../examples/constant_stimuli/main.mbt)。

## 常见错误

- **把汇总计数当成每水平一次试次。** `fit_weibull` 统计每条 `Observation`；某水平 20 次试次就需要 20 条记录。由于 `correct` 是 `Bool`，不能只传一个比例值。
- **固定水平没覆盖过渡区。** 检查观测比例与 `at_boundary`；若全部回答接近猜测或天花板，数据无法识别 `T` 与 `β`。
- **用错猜测率或失误率。** 2IFC 检测取 `guess_rate=0.5`；4AFC 取 `0.25`。不要沿用其他任务的默认值。
- **把原始 75% 插值比例当作拟合阈值。** 观测比例是二项估计；报告模型阈值时用拟合曲线，并说明模型/区间限制。
- **忽略试次次序。** 固定次序会把时间/适应与水平混合；随机化次序是实验设计要求，不是 `fit` 包的功能。
- **把辨别相对增量当作检测对比度。** 这里的水平单位就是宿主呈现的量；`1/C` 换算只适用于 `(0,1]` 的有效检测阈值，见[对比敏感度](contrast-sensitivity.md)。

## 边界与版本说明

恒定刺激法是宿主层实验设计，不是新的公开 API。合成示例使用固定区组次序和每水平 20 次试次，不测量人类知觉。拟合返回点估计，不含置信区间；基于公开 API 的诊断见[似然与拟合](fit-likelihood.md)。`observer` 与 `fit` 已包含在 Mooncakes `0.6.0`（及更早的 `0.5.0`）中；示例命令从 `0.6.0` 源码树运行。

## 重建与参考资料

```bash
moon run examples/constant_stimuli --target js | python3 validation/constant_stimuli.py
moon run examples/constant_stimuli --target js > /tmp/constant.out
python3 validation/constant_stimuli_figure.py /tmp/constant.out docs/images/constant-stimuli.svg
```

- Kingdom, F. A. A. & Prins, N. (2016). *Psychophysics: A Practical
  Introduction* (2nd ed.). Academic Press.
- Macmillan, N. A. & Creelman, C. D. (2005). *Detection Theory: A User's
  Guide* (2nd ed.). Lawrence Erlbaum.
- Wichmann, F. A. & Hill, N. J. (2001). The psychometric function: I.
  Fitting, sampling, and goodness of fit. *Perception & Psychophysics*,
  63(8), 1293–1313. <https://doi.org/10.3758/BF03194544>
- Green, D. M. & Swets, J. A. (1966). *Signal Detection Theory and
  Psychophysics*. Wiley.
