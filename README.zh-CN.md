# GaborSight Science

[English](README.md) · [在线 Demo](https://pu-007.github.io/gaborsight-lab/) · [快速上手](docs/zh-CN/quickstart.md) · [用户指南](docs/zh-CN/user-guide.md) · [API 参考](docs/zh-CN/api-reference.md) · [示例与图版](docs/zh-CN/examples.md) · [方法与验证](docs/zh-CN/methods-and-validation.md) · [贡献指南](CONTRIBUTING.md) · [版本变更](CHANGELOG.md)

**GaborSight Science** 是一个面向视觉心理物理学的 MoonBit 基础库。研究者和实验开发者可以把论文中的视角、空间频率和对比度换算成可复现的视觉刺激，用于对比度检测、侧向掩蔽和视觉拥挤研究。

把同一幅条纹图放到两块屏幕上，像素值可以完全相同，人在其中一块屏幕上看到的条纹却可能更密。每度视角内有多少个条纹周期，取决于像素密度和观察距离。Science 从这些条件出发检查采样，既能计算一个点的相对线性光强，也能生成 4K 画布上的一小块刺激。

**科研脚本和网页共用同一套计算。** 在原生程序中逐点核对参考值后，同一组 MoonBit 包可以编译为 JavaScript 或 WebAssembly。计算不依赖显示器、浏览器或数据库。已有实验程序可以保留计时和输入系统，按需导入几何、渲染或试次计划模块。

- **安装使用。** 在使用方模块运行 `moon add pu-007/gaborsight-science@0.6.0`，从 Mooncakes 安装（最新已发布版本，2026-12-30）。本版新增 `photometry.contrast_sensitivity`；更早的 `0.5.0` 包尚未导出该函数（安装 `0.5.0` 后调用会得到 `E4021`）。[发布证据与安装记录](docs/zh-CN/maintenance.md#060-发布证据)
- **体验应用。** 直接打开 [GaborSight Lab 在线 Demo](https://pu-007.github.io/gaborsight-lab/)（GitHub Pages 静态站点，由 Lab `main` 构建并解析已发布 Science `0.6.0` 包；页脚与 `version.json` 记录实际部署提交和 Science 摘要），或查看 [Lab 源码](https://github.com/pu-007/gaborsight-lab)。Lab 用 MoonBit 和 Rabbita 处理校准、呈现、输入和恢复。当前 Lab 构建解析已发布的 Science 包；0.3.0 提供多目标布局、`ContrastPair` 与阶梯会话和估计，0.4.0 新增拥挤阵列与移图 Gabor 协议，0.5.0 新增线性阶梯步长、模拟观察者与确定性 Weibull 拟合，0.6.0 新增 `photometry.contrast_sensitivity`，[单图演示](https://github.com/pu-007/gaborsight-lab/blob/main/docs/testing.md#重建隔离单图演示)仍是固定源码记录。
- **核对证据。** [GaborSight Workspace](https://github.com/pu-007/gaborsight-workspace) 记录失败样本、独立复算和 Lab 实际使用后推动的库改动。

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

## 应用领域与模块

MoonBit 生态中已有用于分析图像的[滤波器](https://mooncakes.io/docs/walkzzz/image.process)和用于分析信号的 [Gabor 变换](https://mooncakes.io/docs/hwlxmm/dsp)。Science 从实验条件出发，生成观察者要看的图像，同时保留能独立核对的参数和目标顺序。

- **对比度检测。** 生成一组从中心向边缘逐渐淡出的条纹。实验程序在一个时段显示条纹，另一个时段只显示背景。采集作答前，可以先对照不同空间频率下的像素输出。
- **侧向掩蔽。** 先把文献里的侧翼间距换成视角，再换成屏幕坐标。实验程序据此核对中心目标和干扰图案的位置，再组合画面。
- **视觉拥挤。** 把四个方向的 Tumbling E 排成居中 5×5 阵列，统一开口、视标大小与名义 Michelson 对比度，比较去掉与保留中心视标的两份缓冲。
- **移图方向。** 用两个固定参考 Gabor 和一个沿上下左右偏移的中心 Gabor 组成一帧，把方向与两时段目标及共用载波轴对应起来。

| 用途 | 可单独调用的包 | 可以核对的结果 |
|---|---|---|
| 刺激间距 | [根包](spacing.mbt) | 把角度、波长倍数或高斯标准差倍数统一换算为角度。 |
| 显示尺度 | [显示几何](geometry/) | 根据参照物和视距换算视角、大小与偏移，分别检查水平和垂直方向的局部采样。 |
| 对比度与编码 | [光度](photometry/) · [量化](quantization/) | 计算 Michelson 对比度，转换线性光与 sRGB，对照就近量化和有序抖动。 |
| 刺激生成 | [Gabor](gabor/) · [帧](frame/) | 指定频率、方向、相位、双轴包络、背景与对比度，读取单点样本、整帧或局部窗口。 |
| 视标生成 | [Tumbling E](tumbling_e/) | 生成开口朝上、下、左、右的视标掩码。 |
| 拥挤阵列 | [拥挤](crowding/) | 校对视标大小、中心距与间隙，渲染居中窗口中不带/带中心视标的最近邻量化缓冲。 |
| 移图方向 | [移图 Gabor](moving_gabor/) | 推导方向顺序、两时段目标、载波轴、向外取整的支撑布局与一次局部帧合成。 |
| 试次重放 | [两时段计划](two_interval/) | 记录目标时段与抽题前后的随机状态。 |
| 自适应对比度 | [阶梯](staircase/) | 三下一上规则返回连对状态和调整方向；受检几何或线性会话补充上下限、反转计数、停止原因和几何均值阈值估计。[规则测试](staircase/rule_test.mbt) · [会话测试](staircase/session_test.mbt) · [示例](examples/staircase_session/main.mbt) · [历史反例](docs/provenance.md) |
| 模拟观察者与拟合 | [观察者](observer/) · [拟合](fit/) | 计算与反解 Weibull 曲线，抽取确定性观察者回答，重放阶梯模拟，并以确定性似然网格与模式搜索拟合阈值和斜率。[观察者说明](observer/README.md) · [拟合说明](fit/README.md) · [示例](examples/psychometric/main.mbt) |

## MoonBit 设计与跨平台复用

[TypeScript + Vue 初版](https://github.com/pu-007/gaborsight-archive/tree/f3fd64ad01951869203165294832861a0a6c7bec)把刺激生成、交互和存储放在同一个应用中。将计算拆成独立的包后，研究者不用打开网页就能核对数值。Lab 则可以单独检查浏览器实际画出的图像和接收的作答。

### 在实验参数中保留单位

载频为每度 6 个周期（cpd）时，**三个波长**是 `3 / 6 = 0.5°`。若高斯包络的 σ 为 0.7°，**三个标准差**却是 `3 × 0.7 = 2.1°`。初版的协议和预览代码混用了这两个单位。两张图都可能看起来合理，单看 TypeScript 的 `number` 也分不出实验者想要哪一种。

Science 用 `Spacing` 保存单位，让 `Wavelengths(3.0)` 和 `Sigmas(3.0)` 走不同的换算分支。运行 `moon run examples/spacing` 可核对波长换算。[间距回归测试](spacing_test.mbt) · [方法与单位](docs/methods.md#从屏幕到视角)

MoonBit 编译器检查模式匹配是否覆盖每个单位。显示条件和 Gabor 参数通过抽象类型对外提供，调用方须经构造函数检查输入。原生程序和网页使用相同的检查逻辑。[API 参考](docs/zh-CN/api-reference.md)

### 4K 画布上的局部输出

1920×1080 的页面在设备像素比为 2 时，绘图缓冲可达 **3840×2160**。Lab 只想画一小块条纹，旧接口却请求了 8,294,400 个像素，超过整帧上限 4,194,304。单纯提高上限，仍然要为大片背景生成像素。

Science 新增 `generate_local_stimulus`，只计算指定窗口。几何和 Bayer 抖动仍用全幅坐标，应用绘制背景后将窗口贴到原位置。[可运行的 4K 示例](frame/README.mbt.md#只生成局部窗口)只需 2×2 的窗口。

在 [Lab 复测](https://github.com/pu-007/gaborsight-workspace/blob/main/docs/feedback/01-frame-area.md)中，中心四点均为 **218**，其余为 **188**，移除目标后全幅恢复为 188。只看中心还不够。把窗口移到偏离中心的位置，在其中一档 37×24 的对照中，若从窗口左上角重新计算 Bayer 相位，888 个字节中就有 193 个不同。[早期 Lab 隔离源码复验](docs/validation.md#lab-隔离源码复验)

### 中断后重放同一题

两次抽题都可能把目标放在第一段。只看画面，无法确认程序重试了原题还是抽了新题。[计划示例](examples/two_interval/main.mbt)把抽题前后的状态都打印出来，便于区分这两种情况。

~~~bash
moon run examples/two_interval
moon test two_interval/commit.mbt.md --target all --deny-warn
moon test staircase --deny-warn
~~~

第 1 题两次尝试都显示 `1 → 48271`。第 2 题虽然也抽到第一段，却从 `48271` 开始。[内存测试](two_interval/commit.mbt.md)检查重试是否沿用原计划、重复提交是否被忽略。[Lab 的浏览器恢复记录](https://github.com/pu-007/gaborsight-lab/blob/main/docs/application.md#单图恢复记录)补上了纯计算无法观察的一环：窗口失焦前，程序有没有完整呈现这道题。

[形式化契约](docs/proof.md) · [宿主试次与会话设计](docs/design.md#宿主试次与会话设计)

## 验证结果与适用范围

- **数值。** 独立参考程序按约定容差比较线性光样本。七组合成场景在每个后端都有 42,461 个灰度字节精确匹配。比较对象是原始缓冲，不是截图。
- **行为。** 原生、JavaScript、Wasm 和 Wasm GC 四端各通过 139 项测试；benchmark 校验器 23 项正负例通过。[验证范围](docs/zh-CN/methods-and-validation.md#验证摘要与未验证范围)
- **性能与内存。** 可重复帧生成基准覆盖 17 个场景（核心 6 个，另有窗口尺寸、Bayer、参数变化、批量、裁剪和多目标），四端各运行 5 次。进程工作集、JS 堆/分配和理论字节点载荷分开记录，不能互换。[方法、平台与限制](docs/benchmarks.md)。
- **独立参考。** NumPy 文件级审计在 native/wasm 逐像素核对 11 个场景并含负例；另有 NumPy 公式/数组参考覆盖 3 个代表场景。这些是公式级对照，不等同于 PsychoPy/Psychtoolbox 或显示时序对照。JS/Wasm GC 受 `async/fs` 限制未跑文件级审计，由四端 139 项测试和四端 42,461 字节生成器复算覆盖。[性能专题](docs/benchmarks.md)。
- **独立消费者。** `consumers/` 下两个独立 MoonBit 模块（`gabor-stimulus-cli`、`psychophysics-sim`）使用已发布 0.6.0 包，并从库发布包中排除；它们是项目提供的示例，不是第三方采用。[独立消费者](docs/zh-CN/independent-consumers.md)。
- **契约。** 默认模型下，`moon prove` 和 Z3 验证了帧索引 18 个、阶梯 2 个、两时段计划 2 个证明目标。结论只覆盖指定前提和程序行为，不证明浮点精度或实验假设。
- **复核。** [Workspace 的分工](https://github.com/pu-007/gaborsight-workspace/blob/main/docs/collaboration.md)把实现、数值复算和实际读图分开。MoonBit 官方 Skills、自动生成的 `.mbti` 接口和可执行反例，让低成本模型也能重复核对一条规则，无须重新理解整个应用。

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

专题教程：[为什么 0° 的 Gabor 是竖纹](docs/zh-CN/tutorials/gabor-orientation.md) · [怎样读 Tumbling E 视标掩码](docs/zh-CN/tutorials/tumbling-e-mask.md) · [独立消费者](docs/zh-CN/independent-consumers.md) · [完整文档索引](docs/zh-CN/README.md)

## 当前范围与许可

当前源码已支持[多 Gabor 布局和三图渲染](docs/zh-CN/triplet.md)、支持几何或线性步长且带显式停止与失败原因的[阶梯会话和估计](staircase/estimate.mbt)、[确定性模拟观察者与阶梯模拟](observer/README.md)，以及[确定性 Weibull 似然拟合](fit/README.md)。置信区间和宿主会话存储仍在规划中。尝试记录、历史和导出由应用负责。示例只使用合成输入，物理亮度、发光时延和临床结果需另行验证。

原作的原创代码采用 MIT 许可。Science 重新实现了计算方法，不分发旧界面或第三方教程。

[MIT 许可](LICENSE)。仅供研究、教学与训练辅助，未经过医疗器械认证，无诊断、疗效或临床测量保证，不能替代专业诊疗。
