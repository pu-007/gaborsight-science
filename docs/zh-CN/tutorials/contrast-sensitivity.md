# 由检测阈值计算对比敏感度

[简体中文首页](../../../README.zh-CN.md) · [用户指南](../user-guide.md) · [English](../../tutorials/contrast-sensitivity.md) · [光度指南](../../../photometry/README.mbt.md) · [示例](../../../examples/contrast_sensitivity/main.mbt)

对比敏感度是检测对比度阈值的倒数：

```text
S = 1 / C,      0 < C <= 1
```

其中 `C` 是无量纲的 **Michelson 对比度检测阈值**（观察者刚好能检测目标的最小对比度），`S` 是无量纲倒数对比度：阈值 `0.5` 对应 `S = 2`，阈值 `0.1` 对应 `S = 10`。阈值越低，敏感度越高。该换算不测量屏幕物理亮度、视力或临床结果。

## 版本说明

`@photometry.contrast_sensitivity(threshold~ C)` 属于 `main` 上的 `0.6.0` 候选接口。最新 Mooncakes 发布 `0.5.0` 尚未导出该函数；安装 `0.5.0` 后调用会得到 `E4021`。请从当前源码检出或包含该接口的后续版本运行示例，见 [API 参考](../api-reference.md) 和[快速上手](../quickstart.md)。

## 输入范围与错误

| 输入 `C` | 结果 |
|---|---|
| 有限、`0 < C <= 1` 且 `1/C` 有限 | `1/C` |
| `0`、负数、`> 1`、`NaN`、`+inf`、`-inf` | 抛出 `InvalidContrast` |
| 正有限数但太小导致 `1/C` 溢出为无穷 | 抛出 `OutOfRange` |

已入库示例（binary64）的实际结果：

| 输入 `C` | 结果 |
|---:|---:|
| `1.0` | `1.0` |
| `0.5` | `2.0` |
| `0.125` | `8.0` |
| `0.1` | `10.0`（binary64 近似） |
| `0.9999999999999999` | `1.0000000000000002` |
| `2.2250738585072014e-308`（最小正规数） | `4.49423283715579e+307` |
| `1e-308` | `1e+308` |
| `1e-309` | `OutOfRange` |
| `5e-324`（最小次正规数） | `OutOfRange` |
| `0`、`-0.1`、`1.0000000000000002`、`NaN`、`±Infinity` | `InvalidContrast` |

核对命令：

```bash
moon run examples/contrast_sensitivity --target js | python3 validation/contrast_sensitivity.py
moon test photometry --target all --deny-warn
```

独立 Python 参考仅用标准库重算 `1/C` 与所有边界，不导入 MoonBit 代码。

## 哪些量可以换算

只有相同对比度定义（这里是线性光 Michelson 对比度）下、位于 `(0,1]` 的**有效检测对比度阈值**才能取倒数：

- 单图或匹配无侧翼对照的检测对比度阈值可报告为 `1/C`，同时保留校准、空间频率、呈现时间、背景与协议。
- 对比度辨别的相对增量 `Δ` **不是**检测阈值。对 `high = R(1+Δ)`、`low = R/(1+Δ)` 的两档定义，两档间的 Michelson 对比度为 `((1+Δ)^2 - 1) / ((1+Δ)^2 + 1) = (2Δ + Δ^2) / (2 + 2Δ + Δ^2)`，不是 `Δ`。必须先结合参考值换算，不能直接取 `1/Δ`。
- 间距阈值（波长）、移图偏移（度）或拥挤开口阈值的单位和含义不同，取倒数不会得到对比敏感度；三图探索性间距条件也不能这样换算。
- 阈值不在 `(0,1]`、会话没有有效估计（`threshold = null`）或来自不同对比度定义时，应拒绝或保持未换算，不能截断到范围内。

## 从单个阈值到对比敏感度函数（CSF）

单个 `S = 1/C` 只是一个点。在多个空间频率 `f` 上重复检测测量，得到**对比敏感度函数**

```text
CSF: f -> S(f) = 1 / C(f),      0 < C(f) <= 1
```

其中每个 `C(f)` 是在相同 Michelson 线性光定义下分别估计的检测对比度阈值。把 `S(f)` 画在对数频率轴上，并同时报告阈值对 `(f, C(f))`、校准显示、包络 `σ`、呈现时长、背景与协议。[多空间频率教程](multi-spatial-frequency.md)给出逐频率采样检查与可运行合成表。

![对数坐标上的 1–24 cpd 合成对比敏感度函数。五个可呈现频率呈带通形状；24 cpd 空心点在示例显示上不可呈现，因为超过居中轴向 Nyquist 极限。](../../images/csf-synthetic.svg)

*图：[examples/multi_frequency/main.mbt](../../../examples/multi_frequency/main.mbt) 的实际输出（`synthetic_teaching_data=true`，**不是**人类测量）。竖直虚线是居中轴向 Nyquist 极限 `21.82 cpd`；空心点未通过 `Display::check_sampling`，因此标出而不是作为有效测量呈现。[原尺寸 SVG](../../images/csf-synthetic.svg) · [重建方法](../../gallery.md#tutorial-figures)*

运行合成表与检查：

```bash
set -o pipefail
moon run examples/multi_frequency --target js | python3 validation/multi_frequency.py
```

验证器独立重算显示极限、采样分类和每个 `1/C(f)`（`max abs err=0`）。输出中的 24 cpd 行 `sampling_ok=false`、`1.818 px/cycle`，在该显示上不能算作可呈现的 CSF 点。Science 不提供多频率调度器、CSF 曲线拟合模型或临床常模；宿主采集逐频率观测，每个频率分别分析。不要把相对增量 `Δ` 换算成 CSF 点，也不要把不同频率合并为一个阈值。

## Lab 展示指引

Lab 只能对已估计、有限且位于 `(0,1]` 的单图或匹配对照**对比度检测**阈值显示 `S = 1/C`，同时保留原阈值、协议 ID、单位和校准。清晰图像的相对增量、三图间距的波长、移图的度数和拥挤开口阈值不能换算。界面标签应写“对比敏感度（`1/C`）”并保留原阈值可见。Lab 目前记录原阈值；该展示换算属于可选呈现层，不改变导出记录。

## 边界

- 这里的敏感度基于指定 Michelson 定义和线性光背景；屏幕伽马、环境光、观看距离、光学模糊、适应、练习和观察者标准是其他因素。
- 反转很少或阶梯很短的阈值仍是有限估计，不自动可靠；应同时报告阶梯会话的 `log10_sd` 与缺失原因，见[自适应阶梯](../../../staircase/README.md)。
- 倒数在 `0` 处无定义，也不是概率或临床评分；该数值本身不构成诊断或疗效结论。

## 参考资料

- Campbell, F. W. & Robson, J. G. (1968). Application of Fourier analysis
  to the visibility of gratings. *Journal of Physiology*, 197(3), 551–566.
  <https://pubmed.ncbi.nlm.nih.gov/5666169/>
- Pelli, D. G. & Bex, P. (2013). Measuring contrast sensitivity. *Vision
  Research*, 90, 10–14. <https://doi.org/10.1016/j.visres.2013.04.015>
- Kingdom, F. A. A. & Prins, N. (2016). *Psychophysics: A Practical
  Introduction* (2nd ed.). Academic Press.
- [光度包中的 sRGB 说明](../../../photometry/README.mbt.md) · [API 参考](../api-reference.md#3-光度--pu-007gaborsight-sciencephotometry)
