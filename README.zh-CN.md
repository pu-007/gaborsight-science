# GaborSight Science

[English](README.md) · [快速上手](docs/zh-CN/quickstart.md) · [用户指南](docs/zh-CN/user-guide.md) · [API 参考](docs/zh-CN/api-reference.md) · [示例与图版](docs/zh-CN/examples.md) · [方法与验证](docs/zh-CN/methods-and-validation.md)

**GaborSight Science** 是一个面向视觉心理物理学的 MoonBit 工具库。你可以把视角换算为屏幕像素、生成 Gabor 刺激，并使用应答规则调整刺激强度。

[GaborSight Workspace](https://github.com/pu-007/gaborsight-workspace) 记录项目架构、跨仓验证和开发进度。

[GaborSight Lab](https://github.com/pu-007/gaborsight-lab) 是基于 MoonBit 和 Rabbita 的网页应用，提供预览和全屏校准，单图流程在[隔离源码组合](docs/validation.md#lab-隔离源码复验)中复验。

在使用方模块运行 `moon add pu-007/gaborsight-science@0.1.0`，从 Mooncakes 安装 Science 0.1.0。[首发记录](docs/zh-CN/maintenance.md#首发证据)列出源码提交与安装后的间距示例结果。

## 从源码生成第一帧

在仓库根目录用 Bash 运行。需要 MoonBit（`moon 0.1.20261218`、`moonc v1.0.0-rc3`）、C 编译器和 Python 3.10+。环境准备和保存原始像素及 PNG 的命令见[快速上手](docs/zh-CN/quickstart.md)。

```bash
set -o pipefail
moon run examples/generate_stimulus --target native | python3 validation/frame.py
```

七个合成场景的预期末行：

```text
Exact gray8 matches: 42461
```

![灰色背景中央偏右的斜向 Gabor 斑块，使用 Bayer4 量化](frame/images/oblique.webp)

*`oblique` 场景实际输出的 8 位 `gray8` 帧（240×176 缓冲像素，`Bayer4` 抖动，来源提交 `1a518e6`，由 `examples/generate_stimulus/main.mbt` 与 `validation/frame.py` 重建）。[下载原尺寸无损图（240×176 像素，WebP）](frame/images/oblique.webp) · [诊断图与截面](frame/README.mbt.md)*

### 从 `center` 场景理解灰度值 `218`

先看第一个 `center` 场景（5×5 缓冲像素帧，2 cpd Gabor，方向 0°，相位 0°，名义对比度 `0.4`，线性背景 `0.5`，`Nearest` 量化）：

- 行号与列号从左上角 0 开始。中心像素位于第 2 行、第 2 列，按行优先存储的索引为 `2 × 5 + 2 = 12`。
- 中心点的相对线性光为 `0.5 × (1 + 0.4) = 0.7`。
- 将 `0.7` 经一次 sRGB 传递函数编码得 `~0.854306`，再对 `255 × 0.854306` 就近量化得到 8 位灰度码 **`218`**。
- **区分两种编码**：直接缩放线性光的示意图（`round(255 × L)`）会把背景 `0.5` 映射为 `128`；而经一次 sRGB 编码再做就近量化的输出灰度帧会把同一背景 `0.5` 映射为 **`188`**。切勿用 `gray8 / 255` 反推线性光，请直接读取 `frame.samples`。

整帧输出上限为 4,194,304 像素。在 3840×2160 画布上，[可运行的 4K 示例](frame/README.mbt.md#只生成局部窗口)用 `generate_local_stimulus` 仅分配 2×2 窗口。几何与 Bayer 相位仍以全幅为准，窗外背景由调用方填充。

## 从浏览器原型到独立库

[归档的 TypeScript + Vue 原型](https://github.com/pu-007/gaborsight-archive/tree/f3fd64ad01951869203165294832861a0a6c7bec)将实验逻辑、呈现和会话管理放在同一网页应用中。Science 把刺激计算和应答规则提取成独立 MoonBit 包，供 native、JavaScript、Wasm 和 Wasm GC 共用。呈现时序、输入和存储由应用负责。这样可以脱离浏览器复核数值计算，并在宿主测试中单独检查浏览器行为。

TypeScript 的 `number` 本身不带物理单位。Science 的 `Spacing` 用 `Wavelengths(3.0)` 和 `Sigmas(3.0)` 将单位保留到换算时。载频为 6 cycles/degree（cpd）、σ = 0.7° 时，两者分别为 3λ = 0.5° 与 3σ = 2.1°。[间距回归测试](spacing_test.mbt) · [方法与单位](docs/methods.md#从屏幕到视角)

在归档版 `f3fd64a` 中，第一次下调后连对计数仍为 3。连续答对六次会下调四次，比设计多两次。MoonBit 枚举 `Streak` 只有 `Zero`、`One`、`Two` 三个状态，第三次答对返回 `Zero` 和 `Decrease`。黑盒测试按规则检查六次作答轨迹，形式化契约检查单步转移和六次正确转移的组合。独立数值参考在四个后端核对指定合成样本，其中七组帧场景每端精确匹配 42,461 个灰度字节。[历史反例](docs/provenance.md#历史反例六次连对下调四次) · [阶梯测试](staircase/rule_test.mbt) · [验证范围](docs/zh-CN/methods-and-validation.md#验证摘要与未验证范围)

## 文档导航

| 入口 | 读者能完成什么 | 对应页面 |
|---|---|---|
| **Quickstart / 快速上手** | 从干净源码环境跑通检查、测试与第一张经核对的帧 | [快速上手](docs/zh-CN/quickstart.md) · [English](docs/quickstart.md) |
| **User Guide / 用户指南** | 用一个实验贯穿屏幕尺度、视距、视角、空间频率、对比度、量化与阶梯 | [用户指南](docs/zh-CN/user-guide.md) · [English](docs/user-guide.md) |
| **API Reference / API 参考** | 按独立包查阅公开签名、输入域、默认值、单位、错误与可执行示例 | [API 参考](docs/zh-CN/api-reference.md) · [English](docs/api-reference.md) |
| **Examples Gallery / 示例与图版** | 查看唯一可运行示例源、参数、科学图版与重建命令 | [示例与图版](docs/zh-CN/examples.md) · [English](docs/examples.md) |
| **Methods & Validation / 方法与验证** | 核对公式、文献、采样极限、误差容差、反例与形式化证明边界 | [方法与验证](docs/zh-CN/methods-and-validation.md) · [English](docs/methods-and-validation.md) |

专题教程：[为什么 0° 的 Gabor 是竖纹](docs/zh-CN/tutorials/gabor-orientation.md) · [怎样读 Tumbling E 视标掩码](docs/zh-CN/tutorials/tumbling-e-mask.md) · [完整文档索引](docs/zh-CN/README.md)

## 当前范围与许可

库提供带版本的两时段目标计划与同计划重放。多刺激渲染、观察者模拟和阈值估计仍在规划中。会话存储、历史和导出由宿主负责。现有验证使用合成数据，覆盖计算、指定状态转移和文档记录的输入用例。物理亮度、发光时延和临床结果需要另行验证。[API 参考](docs/zh-CN/api-reference.md) · [宿主试次与会话设计](docs/design.md#宿主试次与会话设计)

[MIT 许可](LICENSE)。仅供研究、教学与训练辅助，未经过医疗器械认证，无诊断、疗效或临床测量保证，不能替代专业诊疗。
