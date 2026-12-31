# GaborSight Science

[English](README.md) · [快速上手](docs/zh-CN/quickstart.md) · [文档索引](docs/zh-CN/README.md) · [体验 Lab](https://pu-007.github.io/gaborsight-lab/)

GaborSight 是基于 MoonBit 的跨平台视觉心理物理学实验工具链。**Science** 是其中可复用的计算库。给定屏幕尺度、视距和 Gabor 参数，就能算出每个像素的灰度值。给定阶梯配置和一系列有效作答，就能重放每一步的对比度变化，判断何时可以估计阈值。

[![Science CI](https://github.com/pu-007/gaborsight-science/actions/workflows/ci.yml/badge.svg?branch=main)](https://github.com/pu-007/gaborsight-science/actions/workflows/ci.yml) · [Mooncakes 0.6.1](https://mooncakes.io/docs/pu-007/gaborsight-science@0.6.1) · [变更记录](CHANGELOG.md) · [v0.6.1](https://github.com/pu-007/gaborsight-science/releases/tag/v0.6.1)

## 安装与第一个结果

单图检测实验让观察者在两个时段中选出有条纹的一段。假设测得的 Michelson 对比度检测阈值为 `0.5`，报告里应填多少对比敏感度？

在新的 MoonBit 模块里安装已发布的包。示例使用 `moon 0.1.20261218` 和 `moonc v1.0.0-rc3`，原生构建需要 C 编译器。

```sh
moon add pu-007/gaborsight-science@0.6.1
```

已有依赖可用 `moon add --upgrade pu-007/gaborsight-science@0.6.1` 升级。在 `moon.pkg` 里导入光度包，声明可执行入口。

```text
import {
  "pu-007/gaborsight-science/photometry",
}
pkgtype(kind: "executable")
```

将以下内容保存为 `main.mbt`。

```moonbit
///|
fn main {
  let value = @photometry.contrast_sensitivity(threshold=0.5)
  println(value)
}
```

运行 `moon run . --target native`，输出应为 **`2`**。对比敏感度是检测阈值的倒数，即 `1 / 0.5`。`0.6.0` 首次提供这个函数，同一调用在 `0.5.0` 上编译报错 `E4021`。[光度 API](docs/zh-CN/api-reference.md#3-光度--pu-007gaborsight-sciencephotometry) · [0.6.1 安装复验](docs/zh-CN/maintenance.md#061-发布证据)

## 从源码生成第一帧

先生成一帧条纹（`center`）和一帧空白（`flat`）。在[源码根目录](docs/zh-CN/quickstart.md#2-克隆并在仓库根目录检查)用 Bash 运行以下命令，需要 Python 3.10 或更高版本。

```bash
set -o pipefail
moon run examples/generate_stimulus --target native | python3 validation/frame.py
```

[MoonBit 示例](examples/generate_stimulus/main.mbt)调用 [`generate_stimulus`](docs/zh-CN/api-reference.md#6-单目标灰度帧--pu-007gaborsight-scienceframe) 生成七个合成场景。[Python 参考程序](validation/frame.py)逐点独立复算，最后一行应与下方一致。

```text
Exact gray8 matches: 42461
```

对比两帧 5×5 图像的中心。从 0 开始数，中心在第 2 行第 2 列，按行存储的索引为 12。目标帧的载频为每度 2 个周期（2 cpd），方向与相位均为 0°，名义对比度为 0.4。中心的相对线性光值为 `0.5 × (1 + 0.4) = 0.7`，经一次 sRGB 编码和 `Nearest` 量化得到 **218**。空白帧的线性光值为 0.5，得到 **188**。量化前的光值可从 `frame.samples` 读取。[斜纹帧](frame/images/oblique.webp) · [截面与误差图](frame/README.mbt.md#从斜纹读出方向和截面)

![四幅 examples/gabor 采样网格：A 方向 0° 为竖纹，B 方向 90° 为横纹，C 方向 30°、相位 60° 为斜向且亮峰偏移，D 对比度 0 为均匀对照。](docs/images/readme-comparison.webp)

*对比 A 和 D。两格中心的线性光值分别与上面的目标帧和空白帧相同。B 将载波方向转了 90°。C 把方向改为 30°、相位改为 60°，中心光值降到 0.6。*

图版采用 2 cpd 载频，σu = 0.5°，σv = 0.25°，采样间距为 1/64°。直接用 `round(255 × L)` 映射线性光，所以背景灰度为 128。无损 WebP 用最近邻插值放大 3 倍。运行 `moon run examples/gabor --target native` 可重建四组 129×129 网格，共 66,564 个样本，图源提交为 `c2c074c`。[图版参数与重建步骤](docs/gallery.md#readme-comparison)

## 看它实际运行

**GaborSight Lab 0.6.1** 是交互式实验与教学应用，使用已发布的 Science 0.6.1。打开单图检测，校准屏幕，再选出有条纹的时段。[运行 Lab](https://pu-007.github.io/gaborsight-lab/) · [教学画廊](https://pu-007.github.io/gaborsight-lab/gallery/)

在 Lab 的 2 cpd 合成测试中，设备像素比为 2 时，首题目标和空白的中心读数分别为 218 和 188。下载的会话记录保留了每次对比度变化。

1. Science 决定目标在哪个时段。Lab 共记录 8 次尝试。第 2 次尝试中断，重试时沿用原计划，阶梯停在原处。[两时段重放](docs/zh-CN/user-guide.md#生成并重放两时段计划)
2. 7 次有效作答依次为连对 3 次、答错 1 次、再连对 3 次。这组配置让对比度在连对 3 次后减半，答错 1 次后翻倍。起始值和历次调整结果为 `0.4 → 0.2 → 0.4 → 0.2`。[应答处理](docs/zh-CN/user-guide.md#只提交有效应答)
3. 导出 JSON 和 CSV。用两个反转点复算阈值，得到 `√(0.2 × 0.4) ≈ 0.282843`。按开头的例子取倒数，得到的对比敏感度约为 `3.5355`。另一场会话没有有效作答，导出的阈值为 `null`。[下载并复算两场会话](https://github.com/pu-007/gaborsight-lab/blob/6ef8536578fad01eb49dfc6f2eae13748e142f9d/docs/testing.md#复跑与下载复算)

## MoonBit 设计与跨端使用

[原来的 TypeScript + Vue 应用](https://github.com/pu-007/gaborsight-archive/tree/f3fd64ad01951869203165294832861a0a6c7bec)把计算、交互和存储放在一起。用 MoonBit 写成独立包后，浏览器应用和原生程序能共用同一份计算代码，单位和错误也有明确的类型。载频为 6 cpd、σ = 0.7° 时，`Spacing` 能区分三个波长（0.5°）与三个标准差（2.1°）。运行 `moon run examples/spacing` 可核对波长换算。[单位测试](spacing_test.mbt)

要在自己的程序中复用算法、逐字节核对灰度参考值，或在多个后端复算同一组输入，可以用 **Science**。把生成帧命令里的 `native` 换成 `js`、`wasm` 或 `wasm-gc` 即可。

要用图形界面设计并运行整套实验，可以选 **PsychoPy Builder**。它也能通过 PsychoJS 生成浏览器实验。[PsychoPy Builder 官方文档](https://www.psychopy.org/builder/)

## 验证结果与适用范围

[0.6.1 联验](https://github.com/pu-007/gaborsight-workspace/blob/9f546b7264c67c7bc705a03c0982d64f9dcec7e5/tasks/history/GS-022.md#lab-061-与三仓联验)中，原生、JavaScript、Wasm 和 Wasm GC 各通过 139 项测试。前述七个场景的 42,461 个灰度字节在每个后端都与参考值精确匹配。线性光与 sRGB 的绝对误差上限均为 `1e-12`。另有 11 个场景的 NumPy 文件级核对，覆盖原生和 Wasm。[验证矩阵](docs/validation.md)

只测居中图块容易漏掉抖动原点的偏移。在偏离中心的裁剪测试里，把 Bayer 原点移到图块左上角，888 个字节中有 193 个发生变化。[4K 示例](frame/README.mbt.md#只生成局部窗口)沿用整幅画布的坐标。[离轴对照](https://github.com/pu-007/gaborsight-workspace/blob/main/docs/feedback/01-frame-area.md)

在契约规定的前提下，整数证明覆盖帧索引、阶梯规则与时段计划，数学整数模型通过 22 项，机器整数模型通过 30 项。屏幕实际亮度和发光时刻需要用仪器测量。[证明范围](docs/proof.md)

## 文档导航

### 三条路径

- **生成刺激。** 按[快速上手](docs/zh-CN/quickstart.md)运行示例，从[示例与图版](docs/zh-CN/examples.md)选择一张图重建。
- **设计试次。** 跟着[用户指南](docs/zh-CN/user-guide.md)做一次实验，在 [API 参考](docs/zh-CN/api-reference.md)里查单位和错误。
- **复算结果。** 在[方法与验证](docs/zh-CN/methods-and-validation.md)中查容差与反例。

### 仓库如何组织

各 MoonBit 包实现计算，测试与 `examples/` 调用公开 API。`validation/` 用 Python、NumPy 和 SciPy 独立复算。`consumers/` 下两个命令行工具与 Science 出自同一作者，使用注册表中的包，发布库时排除这两个工具。[消费者示例](docs/zh-CN/independent-consumers.md) · [完整索引](docs/zh-CN/README.md)

## 当前范围与许可

Workspace 汇集[复现证据](https://github.com/pu-007/gaborsight-workspace)，统一维护[长期路线图](https://github.com/pu-007/gaborsight-workspace/blob/main/ROADMAP.md)。跨后端复现页正在开发中。与 PsychoPy 在相同条件下的对照尚在规划中。

原作的原创代码采用 MIT 许可。Science 重新实现了计算方法，不分发旧界面或第三方教程。

[MIT 许可](LICENSE)。仅供研究、教学与训练辅助，未经过医疗器械认证，无诊断、疗效或临床测量保证，不能替代专业诊疗。
