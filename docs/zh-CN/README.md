# GaborSight Science 文档索引

[简体中文首页](../../README.zh-CN.md) · [English](../README.md) · [维护入口](maintenance.md)

初次使用 Science 0.6.1，可以先[把检测阈值 0.5 换算为对比敏感度 2](../../README.zh-CN.md#安装与第一个结果)。想知道阈值是怎样估出来的，跟着[单图检测实验](../../README.zh-CN.md#看它实际运行)从 Lab 下载 JSON 和 CSV，逐次核对作答。

## 五类核心入口

| 从这里开始 | 可以核对什么 |
|---|---|
| [快速上手](quickstart.md) | 生成 5×5 帧，再将 240×176 斜纹帧与参考值对照。 |
| [用户指南](user-guide.md) | 设定视距，安排两个时段，跟踪三下一上阶梯。 |
| [API 参考](api-reference.md) | 查各包的签名、单位、输入范围、错误和测试。 |
| [示例与图版](examples.md) | 运行示例，核对结果，重建图版。 |
| [方法与验证](methods-and-validation.md) | 查公式、容差、反例和证明前提。 |

## 专题教程与参考页

### 刺激

- 看懂[为什么 0° 的 Gabor 光栅是竖纹](tutorials/gabor-orientation.md)，检查[采样与混叠](tutorials/sampling-and-aliasing.md)。
- 读懂 [Tumbling E 视标掩码](tutorials/tumbling-e-mask.md)，对照[拥挤与多目标布局](tutorials/crowding-and-multitarget.md)。
- 区分[三图检测](triplet.md)、[侧向掩蔽](lateral-masking.md)和[对比度辨别](contrast-pair.md)。

### 试次与估计

- 比较[阶梯停止规则](tutorials/staircase-reliability.md)与[恒定刺激法](tutorials/constant-stimuli.md)。
- [交错安排多个条件](tutorials/interleaved-conditions.md)，按[空间频率](tutorials/multi-spatial-frequency.md)分别计算[对比敏感度](tutorials/contrast-sensitivity.md)。
- 用 [Weibull 模型](tutorials/weibull-psychometric.md)研究[模拟观察者的测量偏差](tutorials/simulated-observers.md)与[拟合不确定度](tutorials/fit-likelihood.md)。

### 复现与适用范围

- 检查[跨后端重放](tutorials/replay-and-consistency.md)、[证明范围](tutorials/proof-scope.md)与[基准测试条件](../benchmarks.md)。
- [重建图版](../gallery.md)，或运行 [Science 作者编写的两个独立工具](independent-consumers.md)。[20 个主题的索引](topics.md)标明哪些步骤由宿主应用负责。
- 查阅 [MoonBit 与 Python 实现记录](../moonbit-first.md)或以下技术说明。

| 问题 | 技术说明 |
|---|---|
| 各包如何配合？ | [组合式边界](../composition.md) · [宿主会话设计](../design.md) · [来源与迁移](../provenance.md) |
| 具体怎么算？ | [显示几何](../geometry.md) · [方法与单位](../methods.md) |
| 哪些情况已经验证？ | [验证矩阵与参考文献](../validation.md) · [证明契约](../proof.md) |
