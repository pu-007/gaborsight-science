# 多空间频率实验

[简体中文首页](../../../README.zh-CN.md) · [用户指南](../user-guide.md) · [English](../../tutorials/multi-spatial-frequency.md) · [示例与图版](../examples.md) · [对比敏感度](contrast-sensitivity.md) · [采样与混叠](sampling-and-aliasing.md)

对比敏感度不是一个数。在同一块屏幕上，4 cycles/degree（cpd）的光栅容易看见，16 cpd 可能完全看不见；敏感度随空间频率变化的曲线就是对比敏感度函数（CSF）。测量多个频率，意味着用各频率对应的刺激和采样检查重复阈值流程，再在换算前分别报告每个频率的阈值。

Science 没有多频率实验容器 API。频率列表、试次顺序和存储由宿主负责；`geometry`、`photometry`、`gabor`、`frame`、`staircase`、`observer`、`fit` 提供确定性组件。0.6.0 正式发布提供 `photometry.contrast_sensitivity` 做有效的倒数换算。本教程说明怎样检查某块显示上每个频率是否可呈现，以及怎样在不混用单位的前提下把逐频率检测阈值整理成 CSF 表。

## 采样与频率定义

设空间频率为 `f` cpd，波长 `λ = 1 / f` 度。Gabor 包络宽度是独立参数：`σu`、`σv` 是以度为单位的高斯标准差，与 `f` 无关。固定 `σ` 扫描频率会改变包络内的周期数（`f · σu`）；每个频率都应记录 `σ` 与支持半径。

对实测像素密度 `ρ = N / M`（每 mm 缓冲像素）和视距 `D` mm 的显示，尺度 `S = ρD` 像素。单轴局部角采样密度为

```text
L(x) = (π / 180) · S · (1 + (x / S)²)   每度像素数
T(x) = L(x) / 2 = π (S² + x²) / (360 S)  cpd
```

其中 `x` 是屏幕中心起算的带符号缓冲像素偏移。`T(x)` 是严格的轴向 Nyquist 拒绝阈值；`Display::check_sampling` 在 `[min_px, max_px]` 区间内取离零最近的点（`L` 最小处），仅当 `f < T` 时通过。示例显示（`85.60 mm = 428 px`，视距 `500 mm`，`S=2500 px`）居中窗口极限为 `21.8166 cpd`；在 `x=1000 px` 处为 `25.3073 cpd`。因此 24 cpd 在居中窗口被拒绝，在离轴窗口却通过，即使刺激参数相同。该检查只覆盖轴向载波，不是通用二维频谱或显示 MTF 检查。

CSF 换算只使用相同对比度定义（线性光 Michelson 对比度）下 `(0, 1]` 内的有效检测阈值 `C(f)`：

```text
S(f) = 1 / C(f)
```

相对增量 `Δ`、以波长为单位的间距或开口阈值都不是检测对比度，不能这样取倒数。

## 运行多频率示例

在本版源码仓库根目录运行：

```bash
set -o pipefail
moon run examples/multi_frequency --target js | python3 validation/multi_frequency.py
moon test geometry photometry --target all --deny-warn
```

独立验证器输出：

```text
6 synthetic frequency rows; contrast sensitivity = 1/threshold; max abs err=0
```

示例完整实际输出：

```text
multi-frequency-v1 synthetic_teaching_data=true
display reference_mm=85.60 reference_px=428 distance_mm=500 window_min_px=-256 window_max_px=256 nyquist_cpd=21.81661564992912
frequency value=1 sampling_ok=true pixels_per_cycle=43.63323129985824 threshold=0.018 sensitivity=55.55555555555556
frequency value=2 sampling_ok=true pixels_per_cycle=21.81661564992912 threshold=0.008 sensitivity=125
frequency value=4 sampling_ok=true pixels_per_cycle=10.90830782496456 threshold=0.005 sensitivity=200
frequency value=8 sampling_ok=true pixels_per_cycle=5.45415391248228 threshold=0.009 sensitivity=111.11111111111111
frequency value=16 sampling_ok=true pixels_per_cycle=2.72707695624114 threshold=0.022 sensitivity=45.45454545454546
frequency value=24 sampling_ok=false pixels_per_cycle=1.81805130416076 threshold=0.06 sensitivity=16.666666666666668
```

这些阈值（`0.018`、`0.008`……）是**合成教学数据**，用来展示带通 CSF 形状；它们不是人类测量值。该表展示两个实际检查：

1. 1–16 cpd 通过居中窗口严格采样检查，每周期 `2.727`–`43.63` 像素；24 cpd 只有 `1.818` 像素/周期，被标为 `sampling_ok=false`。虽然仍打印了其合成阈值的倒数，但在该显示居中窗口内，真实实验无法采集 24 cpd 阈值。应先改显示或窗口几何，不能静默换算不可呈现条件。
2. 敏感度随频率非单调变化（本合成表中 4 cpd 最高）。报告 `S(f)` 时应同时给出 `(f, C(f))`、校准显示、包络 `σ`、相位、呈现时长与协议。只有分别生成并校验每个频率的观测和阈值，单次会话才构成多频率曲线。

关键调用也见 [examples/multi_frequency/main.mbt](../../../examples/multi_frequency/main.mbt)：

```moonbit
let (accepted, pixels_per_cycle) = sampling_ok(
  display, -256.0, 256.0, frequency,
)
let sensitivity = @photometry.contrast_sensitivity(threshold~)
```

![对数坐标上的合成对比敏感度函数（1–24 cpd）。五个可呈现频率呈带通形状；24 cpd 为空心点，标注为不可呈现，因为它超过示例显示的居中轴向 Nyquist 极限。](../../images/csf-synthetic.svg)

*图：根据 [examples/multi_frequency/main.mbt](../../../examples/multi_frequency/main.mbt) 的实际输出绘制。数据明确为合成教学值；竖直虚线是居中轴向 Nyquist 极限 `21.82 cpd`。[原尺寸 SVG](../../images/csf-synthetic.svg) · [重建方法](../../gallery.md#tutorial-figures) · [CSF 背景](contrast-sensitivity.md#从单个阈值到对比敏感度函数csf)*

## 多频率协议必须记录什么

| 项目 | 为什么重要 |
|---|---|
| 频率列表与顺序 | 条件身份；频率顺序和交错会影响适应/判断标准 |
| 阈值单位与定义 | `(0,1]` 的检测对比度 `C` 不是相对增量或间距 |
| 包络 `σu`、`σv`、支持半径与窗口 | 固定 `σ` 时，频率变化会改变包络内周期数；每个频率都要检查支持与 Nyquist |
| 校准、视距与缓冲比例 | `T(x)` 与视角大小依赖它们；改变后比较失效 |
| 背景、时长、相位与任务 | Michelson 对比度与阈值解释需要同一参考 |
| 逐频率估计与缺失原因 | 不能用 0 补缺失阈值，也不能把不同频率直接平均 |

示例使用合成阈值并检查采样；宿主仍须为每个频率真正生成帧，并以相同的时序与有效性规则呈现。频率随机化/交错是宿主设计选择，见[多条件交错设计](interleaved-conditions.md)。

## 常见错误

- **固定一个 `σ` 却不检查包络内的周期数。** 1 cpd 时 `σ=0.2°` 只跨不到一个周期；16 cpd 时同 `σ` 跨数个周期。记录 `f` 与 `σ`。
- **假设全屏 `T` 相同。** 居中窗口极限低于离轴；检查实际窗口区间和两轴。
- **把 `f = T` 当通过。** 检查是严格 `f < T`；等号抛出 `Undersampled`。见采样示例的边界探针。
- **换算对象错误。** 辨别对的 `1/Δ` 不是对比敏感度；`1/间距` 不是敏感度；`C > 1` 或非有限值会报错。见[对比敏感度](contrast-sensitivity.md)。
- **在 0.5.0 消费者中调用 0.6.0 API。** Mooncakes `0.5.0` 未导出 `contrast_sensitivity`；调用会得到 `E4021`。升级到 `0.6.0`（或更高版本）即可使用公开调用；本页使用的几何采样 API 在 `0.5.0` 中已有。
- **把不同频率混在一起拟合约一条 Weibull 曲线。** 不同频率是不同条件；只有含频率因子的显式模型才能合并。

## 边界与版本说明

本教程不新增多频率 API、CSF 拟合模型或临床常模。示例阈值是合成的，显示检查只覆盖轴向载波；实际可见 CSF 还受光学模糊、适应、亮度、时间呈现与观察者状态影响。`contrast_sensitivity` 已在 `0.6.0` 正式发布中提供，更早的 `0.5.0` 未导出。示例可从本版源码树运行。安装步骤见[快速上手](../quickstart.md)。

## 重建与参考资料

```bash
moon run examples/multi_frequency --target js | python3 validation/multi_frequency.py
moon run examples/multi_frequency --target js > /tmp/multi.out
python3 validation/csf_figure.py /tmp/multi.out docs/images/csf-synthetic.svg
```

- Campbell, F. W. & Robson, J. G. (1968). Application of Fourier analysis
  to the visibility of gratings. *Journal of Physiology*, 197(3), 551–566.
  <https://pubmed.ncbi.nlm.nih.gov/5666169/>
- Pelli, D. G. & Bex, P. (2013). Measuring contrast sensitivity. *Vision
  Research*, 90, 10–14. <https://doi.org/10.1016/j.visres.2013.04.015>
- Graham, N. V. S. (1989). *Visual Pattern Analyzers*. Oxford University
  Press.
- Kingdom, F. A. A. & Prins, N. (2016). *Psychophysics: A Practical
  Introduction* (2nd ed.). Academic Press.
- [采样与混叠](sampling-and-aliasing.md) · [对比敏感度](contrast-sensitivity.md) · [几何技术说明](../../geometry.md)
