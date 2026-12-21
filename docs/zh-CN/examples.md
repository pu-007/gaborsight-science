# 示例与科学图版

[简体中文首页](../../README.zh-CN.md) · [文档索引](README.md) · [English](../examples.md) · [← API 参考](api-reference.md) · [下一节：方法与验证 →](methods-and-validation.md)

每个可运行示例只在 `examples/*/main.mbt` 维护一份权威源码，其余文档直接链接到此，不重复粘贴副本。

## 可运行示例

| 示例 | 唯一源码 | 运行与验证命令 | 关键预期输出 |
|---|---|---|---|
| **单目标 Gabor 帧** | [`examples/generate_stimulus/main.mbt`](../../examples/generate_stimulus/main.mbt) | `moon run examples/generate_stimulus --target native \| python3 validation/frame.py` | `Exact gray8 matches: 42461`（`center` 索引 12：`L=0.7 → gray8=218`） |
| **间距单位换算** | [`examples/spacing/main.mbt`](../../examples/spacing/main.mbt) | `moon run examples/spacing \| python3 validation/spacing.py` | `3 wavelengths at 6 cpd = 0.5 deg`（4 行，最大误差 `≤ 1 ULP`） |
| **显示几何与 Nyquist** | [`examples/geometry/main.mbt`](../../examples/geometry/main.mbt) | `moon run examples/geometry \| python3 validation/geometry.py` | 全屏 `3840 px = 42.013578861543714 deg`，36 样本全部通过 |
| **Gabor 角坐标采样** | [`examples/gabor/main.mbt`](../../examples/gabor/main.mbt) | `moon run examples/gabor \| python3 validation/gabor.py` | 2 cpd，4×(129×129) = 66,564 点，最大绝对误差 `2.220446e-16` |
| **Tumbling E 四向掩码** | [`examples/tumbling_e/main.mbt`](../../examples/tumbling_e/main.mbt) | `moon run examples/tumbling_e \| python3 validation/tumbling_e.py` | 5×5 `Right`、`Down`、`Left`、`Up`，100/100 格精确匹配（每向 17 格前景） |
| **sRGB 与 Michelson 光度** | [`examples/photometry/main.mbt`](../../examples/photometry/main.mbt) | `moon run examples/photometry \| python3 validation/photometry.py` | `L=0.5 → s≈0.735357`，786 项核对通过（解码 260、编码 260、调制 86、对比度 152、错误 28） |
| **8 位灰度量化** | [`examples/quantization/main.mbt`](../../examples/quantization/main.mbt) | `moon run examples/quantization --target native \| python3 validation/quantization.py` | `L=0.5 → nearest=188`，`Nearest` 与 `Bayer4` 均报 `integer mismatches=0` |

在 Bash 中从仓库根目录执行管道前请先 `set -o pipefail`。表中列出示例输出及验证器结果。去掉管道和 Python 命令可查看原始输出。用 `moon test --target all --deny-warn` 运行四端测试。

## 科学图版清单

所有图版均使用合成数据，标明坐标、单位、图例、来源提交与重建入口，并采用色盲友好配色与线型/形状编码（不单靠颜色区分）。

| 图版 | 格式 | 原尺寸文件 | 重建入口 |
|---|---|---|---|
| **屏幕尺度与视角几何** | 矢量 SVG | [`docs/images/screen-geometry.svg`](../images/screen-geometry.svg) | `python3 validation/figures.py` |
| **Gabor 方向与二维 FFT 频谱** | 无损 WebP（1233×900） | [`docs/images/gabor.webp`](../images/gabor.webp) | [插图重建指南](../gallery.md) · [专题教程](tutorials/gabor-orientation.md) |
| **线性光与 sRGB 8 位量化** | 矢量 SVG | [`docs/images/srgb-quantization.svg`](../images/srgb-quantization.svg) | `python3 validation/figures.py` |
| **单目标斜纹帧与诊断图** | 无损 WebP（240×176 与 1200×840） | [`frame/images/oblique.webp`](../../frame/images/oblique.webp) · [`frame/images/diagnostics.webp`](../../frame/images/diagnostics.webp) | [`frame/README.mbt.md`](../../frame/README.mbt.md) |
| **两时段迫选（2IFC）时间轴** | 矢量 SVG（规划示意图） | [`docs/images/two-interval-timeline.svg`](../images/two-interval-timeline.svg) | `python3 validation/figures.py` |
| **3-down/1-up 阶梯轨迹与阈值** | 矢量 SVG（合成示意图） | [`docs/images/staircase-trajectory.svg`](../images/staircase-trajectory.svg) | `python3 validation/figures.py` |
| **侧翼间距与 Tumbling E 掩码** | 矢量 SVG + 无损 WebP（1792×448） | [`docs/images/flanker-spacing.svg`](../images/flanker-spacing.svg) · [`docs/images/tumbling-e.webp`](../images/tumbling-e.webp) | `python3 validation/figures.py` · [专题教程](tutorials/tumbling-e-mask.md) |

## 相关设计

多刺激布局、观察者模拟、回放与导出见[实验引擎设计草案](../design.md)。
