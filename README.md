# GaborSight Science

[English](README.en.md) · [文档地图](docs/README.md) · [独立调用](docs/composition.md) · [重建插图](docs/gallery.md) · [构建与发布](docs/maintenance.md)

GaborSight Science 是一个纯 MoonBit 视觉心理物理工具库。你可以把论文里的间距换算成视角，按角坐标采样 Gabor 光栅或生成[单目标灰度帧](frame/README.mbt.md)，查询 E 视标的笔画，或根据作答判断下一步该升高还是降低刺激强度。各包都可以在没有屏幕、浏览器或数据库的环境中运行。

## 为什么 0° 的光栅是竖纹？

`direction_deg` 指定空间频率向量的方向。沿这个方向移动，亮暗交替。条纹与它垂直。连接下排两个亮峰可以估计上排光栅的频率轴。有限网格上的峰值位置不能给出精确角度。

![三列 Gabor 样本从左到右是竖纹、向右下倾斜的条纹和横纹。下方对应的频谱双峰分别左右分布、沿左下至右上分布、上下分布。](docs/images/gabor.webp)

*上排为 [2 cpd 的线性光样本](examples/gabor/main.mbt)，下排为[减去背景后的频谱幅值](validation/gabor.py)。中列方向为 30°，相位为 60°，左右两列相位均为 0°。[查看原尺寸图（1233×900 像素）](docs/images/gabor.webp)*

在左图中，中心的相对线性光为 `0.7`。向右移动四分之一周期（`0.125°`），载波过零，读数回到背景 `0.5`。在右图中，向上移动相同角度就能复现这个变化。见[可运行的采样测试](gabor/README.mbt.md)。

## 怎样读 Tumbling E 的方向？

![四个黑色 E 视标，两条白色空隙依次通向右、下、左、上边缘。](docs/images/tumbling-e.webp)

*[四向掩码示例](examples/tumbling_e/main.mbt)按顺时针顺序输出 `Right`、`Down`、`Left`、`Up`。看两条空隙通向哪一边，每个方向的笔画都占 25 格中的 17 格。[查看原尺寸图（1792×448 像素）](docs/images/tumbling-e.webp)*

按[掩码约定](tumbling_e/README.md)，行列从左上角的 0 开始。对 `Right` 调用 `foreground(row=1, column=0)` 返回 `true`，同一行最右侧的 `column=4` 返回 `false`。

两幅图都来自合成样本。[原图生成脚本](validation/gabor.py)直接将 Gabor 线性光乘以 255 取整，背景 `0.5` 得到灰度 128。若先编码为 sRGB 再做就近量化，同一背景得到 188。见[重建步骤与数值对照](docs/gallery.md)。网页缩放后的尺寸和灰度不能用来校准视角、物理亮度或呈现时序。

## 从源码运行

以下命令使用当前仓库的源码。`moon.mod` 中的 `0.1.0` 是源码声明的版本，不能据此判断 Mooncakes 上能否安装这些包。使用 [MoonBit](https://www.moonbitlang.com/download)（验证版本 `moon 0.1.20261207`、`moonc v1.0.0-rc2`）、C 编译器和 Node.js。独立对照另需 Python 3.10+。

```bash
git clone https://github.com/pu-007/gaborsight-science.git
cd gaborsight-science
moon check --deny-warn
moon test --target all --deny-warn
moon run examples/spacing
moon run examples/geometry
set -o pipefail
moon run examples/gabor | python3 validation/gabor.py
moon run examples/tumbling_e | python3 validation/tumbling_e.py
moon run examples/quantization --target native | python3 validation/quantization.py
moon run examples/generate_stimulus | python3 validation/frame.py
```

[间距示例](examples/spacing/main.mbt)的第二行应为 `3 wavelengths at 6 cpd = 0.5 deg`。如果把 3 个波长误读为 3 倍高斯标准差，在 σ = 0.7° 时，中心距就变成了 2.1°。参见[根包导入方式](examples/spacing/moon.pkg)。

最后一条命令逐点核对[七个场景](examples/generate_stimulus/main.mbt)。末行 `Exact gray8 matches: 42461` 表示全部 42,461 个像素的灰度码都与参考值一致。

第一个场景 `center` 在 5×5 像素的帧中生成一个 2 cpd 的 Gabor。中心点的相对线性光为 0.7，经一次 sRGB 编码后就近量化，得到灰度码 218。上方 Gabor 图集直接将线性光乘以 255 取整，灰度值不能与这帧编码后的灰度码直接比较。

## 选择要导入的包

根包 `pu-007/gaborsight-science` 的 [Spacing::degrees](spacing.mbt) 区分波长、标准差和度。载频与 σ 须为有限正数，间距须有限且非负。按需在根包路径后追加子包名，例如 [Gabor 示例的导入配置](examples/gabor/moon.pkg)。

- [geometry](docs/geometry.md) 用已知宽度、缓冲区像素与视距检查轴向载波的采样条件。假设屏幕平坦、像素为正方形、观察者正对中心。
- [photometry](photometry/README.mbt.md) 提供单通道 sRGB 编解码、线性光调制和 Michelson 对比度计算。
- [quantization](quantization/README.mbt.md) 的 `gray8` 将单通道 `Srgb` 量化为 8 位灰度。可选就近取整 `Nearest` 或以整幅缓冲区左上角为固定原点的 4×4 有序抖动 `Bayer4`。
- [frame](frame/README.mbt.md) 的 `generate_stimulus` 在矩形窗口内采样一个 Gabor，窗外填背景，按行返回线性光、sRGB 和 8 位灰度码。
- [gabor](gabor/pkg.generated.mbti) 的 `Gabor::sample` 返回单点相对线性光。以中心为原点，向右、向上为正，输入角度。
- [tumbling_e](tumbling_e/pkg.generated.mbti) 的 `Opening::foreground` 在 5×5 二值掩码上查询笔画。每格边长为整数像素。
- [staircase](staircase/rule.mbt) 从 `@staircase.Zero` 开始，每次有效回答调用 `state.respond(correct=...)`，用返回的新状态继续。连对三次下降，答错一次上升。

调用方决定步长、反转和停止条件。多刺激叠加、侧翼排列、阈值估计、会话回放和 CSV/JSON 导出仍在计划中。[GaborSight Lab](https://github.com/pu-007/gaborsight-lab) 计划使用发布后的包。

## 方法与证据

参阅[科学方法](docs/methods.md)、[验证与参考文献](docs/validation.md)、[实验设计](docs/design.md)和[原作迁移记录](docs/provenance.md)。在 Linux 上安装 Z3 4.15.4 后运行 `moonx validation/prove.mbtx`，可检查[阶梯规则和单帧行优先索引的证明](docs/proof.md)。

[MIT](LICENSE)。仅供研究、教学和训练辅助，未经过医疗器械认证，无诊断、疗效或临床测量保证，不能替代专业诊疗。
