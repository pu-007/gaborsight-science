# GaborSight Science

[快速上手](docs/zh-CN/quickstart.md) · [示例与图版](docs/zh-CN/examples.md) · [English](README.md)

**GaborSight Science** 是一个面向视觉心理物理学的 MoonBit 基础库。用 MoonBit 生成 Gabor 刺激、设计并运行自适应心理物理实验；同一套受检的单位、试次计划和规则可以在 native、JavaScript、WebAssembly 与 Wasm GC 上运行。 [在线体验 GaborSight Lab](https://pu-007.github.io/gaborsight-lab/)

[![Science CI](https://github.com/pu-007/gaborsight-science/actions/workflows/ci.yml/badge.svg?branch=main)](https://github.com/pu-007/gaborsight-science/actions/workflows/ci.yml) · [Mooncakes 0.6.0](https://mooncakes.io/docs/pu-007/gaborsight-science@0.6.0) · [MIT](LICENSE)

![四幅 examples/gabor 采样网格：A 方向 0° 为竖纹，B 方向 90° 为横纹，C 方向 30°、相位 60° 为斜向且亮峰偏移，D 对比度 0 为均匀对照。](docs/images/readme-comparison.webp)

*A 为竖纹（0°），B 为横纹（90°），C 为斜纹（30°，相位 60°），D 为零对比度的均匀灰对照。四格中心的线性光值依次为 0.7、0.7、0.6、0.5。*

运行 `moon run examples/gabor --target native` 可重建四格数据（源提交 `c2c074c`）。每格载频 2 cpd，σu 0.5°，σv 0.25°，背景线性光值 0.5，按 1/64° 间距采样 129×129 点。全部 66,564 个样本均与 `validation/gabor.py` 一致。无损 WebP 用 sRGB 编码前的线性光值按 `round(255 × 线性光值)` 映射灰度，再以最近邻放大 3 倍。

## 安装与第一个结果

使用 MoonBit（`moon 0.1.20261218`、`moonc v1.0.0-rc3`）在新模块中安装。[0.6.0 包内 README 第 11 行](https://github.com/pu-007/gaborsight-science/blob/9687f4c82bc9e3dfa822293c0aaa899fa19de201/README.md#L11) 仍推荐 `0.5.0`，称 `0.6.0` 尚未发布。运行下方 `contrast_sensitivity` 示例请安装 `0.6.0`。

```sh
moon add pu-007/gaborsight-science@0.6.0
```

在 `moon.pkg` 中声明导入：

```text
import {
  "pu-007/gaborsight-science/photometry",
}
pkgtype(kind: "executable")
```

在 `main.mbt` 中调用已发布 API：

```moonbit
///|
fn main {
  let value = @photometry.contrast_sensitivity(threshold=0.5)
  println(value)
}
```

运行 `moon run . --target native`。在独立模块中用 `MOON_WORK=off` 实测， `0.6.0` 输出 `2`，即 Michelson 对比度阈值的倒数（`1 / 0.5`）。同一示例在 `0.5.0` 上编译报错 `E4021`。[发布 CI 与注册表校验和](docs/zh-CN/maintenance.md#060-发布证据) · [变更记录](CHANGELOG.md)

## 三条路径

| 你想做什么 | 从哪里开始 | 能得到什么 |
|---|---|---|
| **生成刺激** | [快速上手](docs/zh-CN/quickstart.md) · [示例与图版](docs/zh-CN/examples.md) | 显示几何、线性光与 sRGB 编码、Gabor/Tumbling E/拥挤/移图帧、可运行命令与预期字节 |
| **设计实验** | [用户指南](docs/zh-CN/user-guide.md) · [API 参考](docs/zh-CN/api-reference.md) | 受检单位、确定性两时段计划、几何/线性阶梯、模拟观察者与 Weibull 拟合 |
| **验证结果** | [方法与验证](docs/zh-CN/methods-and-validation.md) · [验证矩阵](docs/validation.md) | 独立 Python/NumPy/SciPy 参考、反例与 Z3 证明边界 |

库的用法和独立验证是两条路径：MoonBit 实现位于各公开包和 `examples/`；`validation/` 用 Python 另行实现数值、像素、格式与阶梯核对，不共享 MoonBit 实现代码。独立 Python 参考不削弱 MoonBit 定位，它是外部检查而不是生产路径（见 [Workspace 决策 0003](https://github.com/pu-007/gaborsight-workspace/blob/main/docs/decisions/0003-moonbit-first.md)）。

## 看它实际运行

[GaborSight Lab](https://pu-007.github.io/gaborsight-lab/) 是使用已发布 `0.6.0` 包的 MoonBit + Rabbita 应用：在浏览器里完成校准、练习、正式作答、恢复、历史和 JSON/CSV 导出。[视觉科学画廊](https://pu-007.github.io/gaborsight-lab/gallery/)展示刺激与科学图版及来源。[Lab 源码](https://github.com/pu-007/gaborsight-lab) · [Workspace 证据](https://github.com/pu-007/gaborsight-workspace)

## 仓库如何组织

| 层 | 位置 | 实现 | 职责 |
|---|---|---|---|
| 生产库 | 根包（`geometry`、`photometry`、`gabor`、`frame`、`quantization`、`tumbling_e`、`crowding`、`moving_gabor`、`two_interval`、`staircase`、`observer`、`fit`） | MoonBit | 刺激生成、单位、试次状态与估计，四端共享 |
| 可运行规格与示例 | `*_test.mbt`、`*.mbt.md`、`examples/`、`consumers/` | MoonBit | 受检契约与独立工具；`consumers/` 不进入发布归档 |
| 独立参考与回归 | `validation/*.py`、`scripts/*.mbtx` | Python/NumPy/SciPy；MoonBit 脚本 | 外部数值/像素核对、图版、文档与发布工具 |
| 真实应用与浏览器检查 | Lab 仓（独立克隆） | MoonBit + Rabbita；测试边界的 Playwright | 使用已发布包；不作为 Science 的构建依赖 |

## 从源码生成第一帧

在源码检出根目录用 Bash、MoonBit 和 Python 3.10+；native 目标需要 C 编译器。各目标的环境准备见[快速上手](docs/zh-CN/quickstart.md)。

```bash
set -o pipefail
moon run examples/generate_stimulus --target native | python3 validation/frame.py
```

七个合成场景的预期末行：

```text
Exact gray8 matches: 42461
```

先看第一个 `center` 场景（5×5 缓冲像素，2 cpd，方向 0°，相位 0°，名义对比度 0.4，线性背景 0.5，`Nearest` 量化）：中心是第 2 行第 2 列，按行优先索引为 12。中心相对线性光 `0.5 × (1 + 0.4) = 0.7` 经一次 sRGB 传递函数编码得 `~0.854306`，`255 × 0.854306` 就近量化为 8 位灰度码 **`218`**；同一个背景 `0.5` 则编码为 **`188`**。不要用 `gray8 / 255` 反推线性光，应读取 `frame.samples`。现有 [oblique 帧](frame/images/oblique.webp)也是这条路径的真实输出（[640 字节输出与截面](frame/README.mbt.md)）。

## MoonBit 设计与跨端使用

[原作的 TypeScript + Vue 应用](https://github.com/pu-007/gaborsight-archive/tree/f3fd64ad01951869203165294832861a0a6c7bec)把刺激生成、交互和存储混在一起。把计算拆成独立包后，研究者可以先核对数值再打开浏览器；Lab 再检查浏览器实际画了什么、接受了哪些作答。

- **单位跟随参数。** 6 cpd 时三个波长是 `3 / 6 = 0.5°`；σ = 0.7° 时三个高斯标准差是 `3 × 0.7 = 2.1°`。`Spacing` 用 `Wavelengths` 与 `Sigmas` 两个独立分支；不透明的显示与 Gabor 类型通过受检构造函数创建。可运行 `moon run examples/spacing`；见[间距回归](spacing_test.mbt)与[方法与单位](docs/methods.md#从屏幕到视角)。
- **4K 画布上的局部渲染。** 1920×1080 页面在 DPR 2 下对应 3840×2160 绘图缓冲。`generate_local_stimulus` 只计算请求的窗口，同时保持全幅坐标与 Bayer 相位；[可运行的 4K 示例](frame/README.mbt.md#只生成局部窗口)只需 2×2 窗口。偏离中心的测试抓住了只测中心会漏掉的相位原点错误（[Lab 跨仓复测](https://github.com/pu-007/gaborsight-workspace/blob/main/docs/feedback/01-frame-area.md)）。
- **中断后重放同一题。** 两次抽题都可能把目标放在第一段；[计划示例](examples/two_interval/main.mbt)打印抽题前后的状态。`moon test two_interval/commit.mbt.md --target all --deny-warn` 与 `moon test staircase --deny-warn` 核对重试沿用原计划、重复提交只计一次（[宿主恢复记录](https://github.com/pu-007/gaborsight-lab/blob/main/docs/application.md#单图恢复记录)）。
- **证明与规模。** `moon prove` 验证帧索引 18 个、阶梯 2 个、两时段计划 2 个共 22 个目标；结论只覆盖指定前提和程序行为，不证明浮点精度或实验假设。[形式化契约](docs/proof.md) · [宿主试次与会话设计](docs/design.md#宿主试次与会话设计)

## 验证结果与适用范围

- **数值。** 独立参考程序按约定容差比较线性光样本；七组合成场景在每个后端都精确匹配 42,461 个灰度字节。比较对象是原始缓冲，不是截图。
- **行为。** 原生、JavaScript、Wasm 和 Wasm GC 四端各通过 139 项测试（2026-12-30；Windows 原生使用 MSVC，Linux 在 CI 运行）。benchmark 校验器 23 项正负例通过。[验证范围](docs/zh-CN/methods-and-validation.md#验证摘要与未验证范围)
- **性能与内存。** 可重复帧生成基准覆盖 17 个场景（核心 6 个，另有窗口尺寸、Bayer、参数变化、批量、裁剪和多目标），四端各运行 5 次。进程工作集、JS 堆/分配和理论像素载荷分开记录，不能互换（[性能专题](docs/benchmarks.md)）。
- **独立参考。** NumPy 文件级审计在 native/wasm 逐像素核对 11 个场景并含负例；另有 NumPy 公式/数组参考覆盖 3 个代表场景。这些是公式级对照，不等同于 PsychoPy/Psychtoolbox 或显示时序对照。JS/Wasm GC 受 `async/fs` 限制未跑文件级审计，由四端 139 项测试和四端 42,461 字节生成器复算覆盖。
- **独立消费者。** `consumers/` 下两个独立 MoonBit 模块使用已发布 0.6.0 包，并从库发布包中排除；它们是项目提供的示例，不是第三方采用（[独立消费者](docs/zh-CN/independent-consumers.md)）。
- **限制与复核。** 所有示例只使用合成输入；物理亮度、发光时延和临床结果需另行验证。[Workspace 的复核流程](https://github.com/pu-007/gaborsight-workspace/blob/main/docs/collaboration.md)把实现、数值复算和实际读图分开；另见 [Python/MoonBit 实现分账](docs/moonbit-first.md)。

## 文档导航

| 入口 | 读者能完成什么 | 对应页面 |
|---|---|---|
| **Quickstart / 快速上手** | 从干净源码环境跑通检查、测试与第一张经核对的帧 | [快速上手](docs/zh-CN/quickstart.md) · [English](docs/quickstart.md) |
| **User Guide / 用户指南** | 用一个实验贯穿屏幕尺度、视距、视角、空间频率、对比度、量化与阶梯 | [用户指南](docs/zh-CN/user-guide.md) · [English](docs/user-guide.md) |
| **API Reference / API 参考** | 按独立包查阅公开签名、输入域、默认值、单位、错误与可执行示例 | [API 参考](docs/zh-CN/api-reference.md) · [English](docs/api-reference.md) |
| **Examples Gallery / 示例与图版** | 查看唯一可运行示例源、参数、科学图版与重建命令 | [示例与图版](docs/zh-CN/examples.md) · [English](docs/examples.md) |
| **Methods & Validation / 方法与验证** | 核对公式、文献、采样极限、误差容差、反例与形式化证明边界 | [方法与验证](docs/zh-CN/methods-and-validation.md) · [English](docs/methods-and-validation.md) |
| **Performance / 性能与内存** | 复现四端帧生成耗时、内存测量及限制 | [性能与内存](docs/benchmarks.md) · [基准示例](examples/benchmark/main.mbt) · [内存探针](examples/memory_probe/main.mbt) |
| **Independent Consumers / 独立消费者** | 构建并测试使用已发布包的独立 MoonBit 工具 | [独立消费者](docs/zh-CN/independent-consumers.md) · [English](docs/independent-consumers.md) · [CLI 消费者](consumers/gabor-stimulus-cli/README.md) · [模拟消费者](consumers/psychophysics-sim/README.md) |
| **Topics & Plates / 专题与图版** | 查阅 20 主题覆盖矩阵与科学图版重建命令 | [主题覆盖](docs/zh-CN/topics.md) · [图版](docs/gallery.md) · [English](docs/topics.md) |
| **Implementation ledger / 实现分账** | 按 Git blob 字节、逐文件角色与处置审计 Python/MoonBit 分账 | [MoonBit 优先分账](docs/moonbit-first.md) · [逐文件清单](docs/moonbit-first-inventory.tsv) |

专题教程：[为什么 0° 的 Gabor 是竖纹](docs/zh-CN/tutorials/gabor-orientation.md) · [怎样读 Tumbling E 视标掩码](docs/zh-CN/tutorials/tumbling-e-mask.md) · [独立消费者](docs/zh-CN/independent-consumers.md) · [完整文档索引](docs/zh-CN/README.md)

## 当前范围与许可

当前源码已支持[多 Gabor 布局和三图渲染](docs/zh-CN/triplet.md)、支持几何或线性步长且带显式停止与失败原因的[阶梯会话和估计](staircase/estimate.mbt)、[确定性模拟观察者与阶梯模拟](observer/README.md)、[确定性 Weibull 似然拟合](fit/README.md)以及 `photometry.contrast_sensitivity`。置信区间和宿主会话存储仍在规划中。尝试记录、历史和导出由应用负责。示例只使用合成输入，物理亮度、发光时延和临床结果需另行验证。

原作的原创代码采用 MIT 许可。Science 重新实现了计算方法，不分发旧界面或第三方教程。

[MIT 许可](LICENSE)。仅供研究、教学与训练辅助，未经过医疗器械认证，无诊断、疗效或临床测量保证，不能替代专业诊疗。
