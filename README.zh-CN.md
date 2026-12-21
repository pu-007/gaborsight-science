# GaborSight Science

[English](README.md) · [快速上手](docs/zh-CN/quickstart.md) · [用户指南](docs/zh-CN/user-guide.md) · [API 参考](docs/zh-CN/api-reference.md) · [示例与图版](docs/zh-CN/examples.md) · [方法与验证](docs/zh-CN/methods-and-validation.md)

**GaborSight Science** 是一个面向视觉心理物理学的 MoonBit 工具库。你可以把视角换算为屏幕像素、生成 Gabor 刺激，并使用应答规则调整刺激强度。

当实验从本地笔记或脚本迁移到浏览器时，两套程序对像素尺度或对比度编码的解释稍有不同，就会改变实际呈现的刺激。本库在原生程序（native）、JavaScript 与 WebAssembly 上共用同一套计算。

## 从源码生成第一帧

在仓库根目录用 Bash 运行。需要 MoonBit（`moon 0.1.20261207`、`moonc v1.0.0-rc2`）、C 编译器和 Python 3.10+。环境准备和保存原始像素及 PNG 的命令见[快速上手](docs/zh-CN/quickstart.md)。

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

现有各包均不依赖屏幕、浏览器或数据库：根包 `pu-007/gaborsight-science`（间距单位）、`geometry`、`photometry`、`quantization`、`gabor`、`frame`、`tumbling_e` 与 `staircase`。多刺激叠加、侧翼排列、阈值估计、会话回放与 CSV/JSON 导出仍在规划中，见[实验引擎设计草案](docs/design.md)。

[MIT 许可](LICENSE)。仅供研究、教学与训练辅助，未经过医疗器械认证，无诊断、疗效或临床测量保证，不能替代专业诊疗。
