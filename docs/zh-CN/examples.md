# 示例与科学图版

[简体中文首页](../../README.zh-CN.md) · [文档索引](README.md) · [English](../examples.md) · [← API 参考](api-reference.md) · [下一节：方法与验证 →](methods-and-validation.md)

每个示例链接到对应的可运行包或可执行测试。

## 可运行示例

| 示例 | 唯一源码 | 运行与验证命令 | 关键预期输出 |
|---|---|---|---|
| **两时段对比度辨别** | [可运行示例](../../examples/contrast_pair/main.mbt) | `moon run examples/contrast_pair \| python3 -B validation/contrast_pair.py` | 109,324 个灰度字节精确匹配，中心码为 200 和 177。[方法与帧](contrast-pair.md) |
| **两档校准、面积与 Bayer 对照** | [帧测试](../../frame/local_frame_test.mbt) | `moon test frame/local_frame_test.mbt --target all --deny-warn` | 2 cpd 时两档均得到 218。达到 Nyquist 界点即拒绝。离轴 Bayer 相位与合法整帧一致。 |
| **三图检测** | [可运行示例](../../examples/triplet/main.mbt) | `moon run examples/triplet \| python3 validation/triplet.py` | 226,367 个灰度字节精确匹配，两幅宽间距帧随时段交换对调。[方法与帧](triplet.md) |
| **拥挤 5×5 字母阵列** | [拥挤示例](../../examples/crowding_array/main.mbt) | `moon run examples/crowding_array \| python3 validation/crowding.py` | 3 组条件各 66,049 个精确灰度字节。背景 188，前景码 113、171 与 45。 |
| **移图 Gabor 四方向** | [移图示例](../../examples/moving/main.mbt) | `moon run examples/moving \| python3 validation/moving_gabor.py` | 4 组向外取整并集窗口，线性光/sRGB 最大绝对误差 1.78e-15/1.33e-15。 |
| **4K 上的 2×2 局部输出** | [可执行帧说明](../../frame/README.mbt.md#只生成局部窗口) | `moon test frame/README.mbt.md --filter '4K target window*' --deny-warn` | 四个样本和四个字节，每字节均为 218 |
| **两时段计划与重试** | [`examples/two_interval/main.mbt`](../../examples/two_interval/main.mbt) | `moon run examples/two_interval` | 第 1 题只抽一次 `1 → 48271`，重试保持原计划，第 2 题推进到 `182605794`。 |
| **提交一次两时段应答** | [内存示例](../../two_interval/commit.mbt.md) | `moon test two_interval/commit.mbt.md --target all --deny-warn` | 重试保持游标和连对状态，有效应答只提交一次并返回阶梯方向。 |
| **阶梯会话与阈值估计** | [`examples/staircase_session/main.mbt`](../../examples/staircase_session/main.mbt) | `moon run examples/staircase_session --target js \| python3 validation/staircase_session.py` | 8 次有效试次、3 次反转，丢弃首次后使用 2 次；阈值 `0.3535533905932738`，`log10_sd=0.2128603512745581` |
| **Weibull 观察者、线性阶梯与似然拟合** | [`examples/psychometric/main.mbt`](../../examples/psychometric/main.mbt) | `moon run examples/psychometric --target js \| python3 validation/psychometric.py` | 7 次模拟试次、192 条观测；拟合阈值 `0.476011108662`、斜率 `2.26612441613`、`evaluations=929`；4 组 200 种子集合摘要；最大误差 `7.22e-16` |
| **阶梯在不同观察者与配置下的稳健性** | [`examples/staircase_robustness/main.mbt`](../../examples/staircase_robustness/main.mbt) | `moon run examples/staircase_robustness --target js \| python3 validation/staircase_robustness.py` | 32 组 × 200 种子，给出估计率、偏差、方差、RMSE、平均试次与 114 行基线轨迹；独立 Python 重放通过 |
| **对比敏感度边界用例** | [`examples/contrast_sensitivity/main.mbt`](../../examples/contrast_sensitivity/main.mbt) | `moon run examples/contrast_sensitivity --target js \| python3 validation/contrast_sensitivity.py` | 15 个用例：`1/0.5=2`、`1/0.125=8`、低于 1/最小正规数/极小有限值，`1e-309` 与最小次正规数报 `OutOfRange`，非正/非有限/`>1` 报 `InvalidContrast` |
| **单目标 Gabor 帧** | [`examples/generate_stimulus/main.mbt`](../../examples/generate_stimulus/main.mbt) | `moon run examples/generate_stimulus --target native \| python3 validation/frame.py` | `Exact gray8 matches: 42461`（`center` 索引 12：`L=0.7 → gray8=218`） |
| **间距单位换算** | [`examples/spacing/main.mbt`](../../examples/spacing/main.mbt) | `moon run examples/spacing \| python3 validation/spacing.py` | `3 wavelengths at 6 cpd = 0.5 deg`（4 行，最大误差 `≤ 1 ULP`） |
| **显示几何与 Nyquist** | [`examples/geometry/main.mbt`](../../examples/geometry/main.mbt) | `moon run examples/geometry \| python3 validation/geometry.py` | 全屏 `3840 px = 42.013578861543714 deg`，36 样本全部通过 |
| **Gabor 角坐标采样** | [`examples/gabor/main.mbt`](../../examples/gabor/main.mbt) | `moon run examples/gabor \| python3 validation/gabor.py` | 2 cpd，4×(129×129) = 66,564 点，最大绝对误差 `2.220446e-16` |
| **Tumbling E 四向掩码** | [`examples/tumbling_e/main.mbt`](../../examples/tumbling_e/main.mbt) | `moon run examples/tumbling_e \| python3 validation/tumbling_e.py` | 5×5 `Right`、`Down`、`Left`、`Up`，100/100 格精确匹配（每向 17 格前景） |
| **sRGB 与 Michelson 光度** | [`examples/photometry/main.mbt`](../../examples/photometry/main.mbt) | `moon run examples/photometry \| python3 validation/photometry.py` | `L=0.5 → s≈0.735357`，786 项核对通过（解码 260、编码 260、调制 86、对比度 152、错误 28） |
| **8 位灰度量化** | [`examples/quantization/main.mbt`](../../examples/quantization/main.mbt) | `moon run examples/quantization --target native \| python3 validation/quantization.py` | `L=0.5 → nearest=188`，`Nearest` 与 `Bayer4` 均报 `integer mismatches=0` |
| **Weibull 曲线参数** | [`examples/weibull_curves/main.mbt`](../../examples/weibull_curves/main.mbt) | `moon run examples/weibull_curves --target js \| python3 validation/weibull_curves.py` | 5 条曲线 × 101 水平 + 20 反解；基线 75% 水平 `0.3430934088504159`；`lapsehigh` 0.9/0.95 报 `InvalidAccuracy`；最大误差 `1.11e-16` |
| **恒定刺激法与拟合** | [`examples/constant_stimuli/main.mbt`](../../examples/constant_stimuli/main.mbt) | `moon run examples/constant_stimuli --target js \| python3 validation/constant_stimuli.py` | 160 条固定水平试次；拟合 `T=0.39316`、`β=1.87333`、`evaluations=977`；75% 水平误差 `0.00935` |
| **似然诊断** | [`examples/likelihood_diagnostics/main.mbt`](../../examples/likelihood_diagnostics/main.mbt) | `moon run examples/likelihood_diagnostics --target js \| python3 validation/likelihood_diagnostics.py` | 拟合 `0.33216`/`1.23615`；剖面 95% 阈值 `[0.245,0.460]`；GoF 偏差 `6.199`（`df=6`）；自助 24/24；最大误差 `2.97e-8` |
| **三条件交错** | [`examples/interleaved_conditions/main.mbt`](../../examples/interleaved_conditions/main.mbt) | `moon run examples/interleaved_conditions --target js \| python3 validation/interleaved_conditions.py` | 3 条件、44 全局试次；阈值 `0.297/0.483/0.563`；最大误差 `6.94e-18` |
| **采样极限与边界** | [`examples/sampling_limits/main.mbt`](../../examples/sampling_limits/main.mbt) | `moon run examples/sampling_limits --target js \| python3 validation/sampling_limits.py` | 居中 Nyquist `21.8166 cpd`；24 cpd 居中被拒绝、离轴通过；等号被拒绝；最大误差 `7.11e-15` |
| **多频率合成 CSF** | [`examples/multi_frequency/main.mbt`](../../examples/multi_frequency/main.mbt) | `moon run examples/multi_frequency --target js \| python3 validation/multi_frequency.py` | 6 个合成行；`1/C` 敏感度；24 cpd `sampling_ok=false`；最大绝对误差 `0` |
| **帧生成基准** | [`examples/benchmark/main.mbt`](../../examples/benchmark/main.mbt) | `moon run examples/benchmark --target js --backend js \| python3 validation/benchmark.py --backend js` | 6 个场景，确定性探针字节 217/203，校验统计摘要；耗时与限制见[性能与基准](../benchmarks.md) |

在 Bash 中从仓库根目录执行管道前请先 `set -o pipefail`。表中列出示例输出及验证器结果。去掉管道和 Python 命令可查看原始输出。用 `moon test --target all --deny-warn` 运行四端测试。

## 科学图版清单

所有图版均使用合成数据，标明坐标、单位、图例、来源提交与重建入口，并采用色盲友好配色与线型/形状编码（不单靠颜色区分）。

| 图版 | 格式 | 原尺寸文件 | 重建入口 |
|---|---|---|---|
| **屏幕尺度与视角几何** | 矢量 SVG | [`docs/images/screen-geometry.svg`](../images/screen-geometry.svg) | `python3 validation/figures.py` |
| **Gabor 方向与二维 FFT 频谱** | 无损 WebP（1233×900） | [`docs/images/gabor.webp`](../images/gabor.webp) | [插图重建指南](../gallery.md) · [专题教程](tutorials/gabor-orientation.md) |
| **线性光与 sRGB 8 位量化** | 矢量 SVG | [`docs/images/srgb-quantization.svg`](../images/srgb-quantization.svg) | `python3 validation/figures.py` |
| **单目标斜纹帧与诊断图** | 无损 WebP（240×176 与 1200×840） | [`frame/images/oblique.webp`](../../frame/images/oblique.webp) · [`frame/images/diagnostics.webp`](../../frame/images/diagnostics.webp) | [`frame/README.mbt.md`](../../frame/README.mbt.md) |
| **两时段迫选（2IFC）时间轴** | 矢量 SVG（时序示意图） | [`docs/images/two-interval-timeline.svg`](../images/two-interval-timeline.svg) | `python3 validation/figures.py` |
| **两时段计划与重放** | SVG（合成示例的实际输出） | [重放图 SVG 文件](../images/two-interval-replay.svg) | `moonx validation/two_interval_figure.mbtx > docs/images/two-interval-replay.svg` |
| **3-down/1-up 阶梯轨迹与阈值** | 矢量 SVG（合成示意图） | [`docs/images/staircase-trajectory.svg`](../images/staircase-trajectory.svg) | `python3 validation/figures.py` · [会话示例](user-guide.md#确定性会话与阈值估计staircase) |
| **侧翼间距与 Tumbling E 掩码** | 矢量 SVG + 无损 WebP（1792×448） | [`docs/images/flanker-spacing.svg`](../images/flanker-spacing.svg) · [`docs/images/tumbling-e.webp`](../images/tumbling-e.webp) | `python3 validation/figures.py` · [专题教程](tutorials/tumbling-e-mask.md) |
| **Weibull 曲线与 75% 水平** | 矢量 SVG | [`docs/images/weibull-curves.svg`](../images/weibull-curves.svg) | `moon run examples/weibull_curves --target js \| python3 validation/weibull_curves_figure.py > docs/images/weibull-curves.svg` |
| **恒定刺激法与拟合** | 矢量 SVG | [`docs/images/constant-stimuli.svg`](../images/constant-stimuli.svg) | `moon run examples/constant_stimuli --target js \| python3 validation/constant_stimuli_figure.py > docs/images/constant-stimuli.svg` |
| **似然诊断** | 矢量 SVG | [`docs/images/likelihood-diagnostics.svg`](../images/likelihood-diagnostics.svg) | `moon run examples/likelihood_diagnostics --target js \| python3 validation/likelihood_diagnostics_figure.py > docs/images/likelihood-diagnostics.svg` |
| **多条件交错** | 矢量 SVG | [`docs/images/interleaved-design.svg`](../images/interleaved-design.svg) | `moon run examples/interleaved_conditions --target js \| python3 validation/interleaved_conditions_figure.py > docs/images/interleaved-design.svg` |
| **采样极限与混叠** | 矢量 SVG | [`docs/images/sampling-aliasing.svg`](../images/sampling-aliasing.svg) | `moon run examples/sampling_limits --target js \| python3 validation/sampling_figure.py > docs/images/sampling-aliasing.svg` |
| **合成对比敏感度函数** | 矢量 SVG | [`docs/images/csf-synthetic.svg`](../images/csf-synthetic.svg) | `moon run examples/multi_frequency --target js \| python3 validation/csf_figure.py > docs/images/csf-synthetic.svg` |
| **阶梯配置矩阵** | 矢量 SVG | [`docs/images/staircase-config-matrix.svg`](../images/staircase-config-matrix.svg) | `moon run examples/staircase_robustness --target js \| python3 validation/staircase_matrix_figure.py > docs/images/staircase-config-matrix.svg` |
| **拥挤阵列帧** | 无损 WebP | [`docs/images/crowding-array.webp`](../images/crowding-array.webp) | `moon run examples/crowding_array --target js \| python3 validation/crowding_figure.py --output docs/images/crowding-array.webp` |
| **形式化证明范围** | 矢量 SVG（示意） | [`docs/images/proof-scope.svg`](../images/proof-scope.svg) | `python3 validation/proof_scope_figure.py docs/images/proof-scope.svg` |

## 相关设计

Science 0.6.1 可以[重放单题计划](user-guide.md#生成并重放两时段计划)，用 `observer` 模拟观察者，用 `fit` 拟合 Weibull 曲线。Lab 0.6.1 在[单图检测](../../README.zh-CN.md#看它实际运行)中保存尝试记录并导出会话。[宿主设计](../design.md#宿主试次与会话设计) · [验证清单](../validation.md)
