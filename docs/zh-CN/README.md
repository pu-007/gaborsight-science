# GaborSight Science 文档索引

[简体中文首页](../../README.zh-CN.md) · [English](../README.md) · [维护入口](maintenance.md)

文档按读者的任务分层组织。实现状态以当前提交的源码、公开 `.mbti` 接口和通过的测试为准。

## 五类核心入口

| 入口 | 读者能完成什么 | 英文对应页 |
|---|---|---|
| [快速上手](quickstart.md) | 从干净源码环境跑通检查、测试与第一张 5×5 / 240×176 帧 | [Quickstart](../quickstart.md) |
| [用户指南](user-guide.md) | 用一个实验贯穿屏幕尺度、视距、视角、频率、对比度、量化与阶梯 | [User Guide](../user-guide.md) |
| [API 参考](api-reference.md) | 按独立包查阅签名、输入域、默认值、单位、错误与可执行示例 | [API Reference](../api-reference.md) |
| [示例与图版](examples.md) | 查看唯一可运行示例源、科学图版与重建命令 | [Examples Gallery](../examples.md) |
| [方法与验证](methods-and-validation.md) | 核对公式、文献、采样极限、误差容差、反例与形式化证明边界 | [Methods & Validation](../methods-and-validation.md) |

## 专题教程与参考页

- **Gabor 方向与频谱**：[为什么 0° 的 Gabor 光栅是竖纹](tutorials/gabor-orientation.md)（[English](../tutorials/gabor-orientation.md)）
- **Tumbling E 视标掩码**：[怎样读 Tumbling E 视标掩码](tutorials/tumbling-e-mask.md)（[English](../tutorials/tumbling-e-mask.md)）
- **三图侧向掩蔽的界限**：[各协议实际测量什么](lateral-masking.md)（[English](../lateral-masking.md)）
- **对比敏感度与 CSF**：[由检测阈值计算](tutorials/contrast-sensitivity.md)（[English](../tutorials/contrast-sensitivity.md)）
- **独立消费者**：[独立 MoonBit 工具与生态调研](independent-consumers.md)（[English](../independent-consumers.md)）
- **心理测量函数**：[Weibull 模型与参数](tutorials/weibull-psychometric.md)（[English](../tutorials/weibull-psychometric.md)）
- **似然与拟合不确定度**：[拟合质量、剖面似然与自助法](tutorials/fit-likelihood.md)（[English](../tutorials/fit-likelihood.md)）
- **模拟观察者与偏差**：[确定性集合与测量偏差](tutorials/simulated-observers.md)（[English](../tutorials/simulated-observers.md)）
- **反转、停止与可靠性**：[阶梯规则与短会话限制](tutorials/staircase-reliability.md)（[English](../tutorials/staircase-reliability.md)）
- **多条件交错**：[宿主组合与独立状态](tutorials/interleaved-conditions.md)（[English](../tutorials/interleaved-conditions.md)）
- **恒定刺激法**：[固定水平、似然拟合与限制](tutorials/constant-stimuli.md)（[English](../tutorials/constant-stimuli.md)）
- **多空间频率实验**：[逐频率采样与 CSF 表](tutorials/multi-spatial-frequency.md)（[English](../tutorials/multi-spatial-frequency.md)）
- **采样与混叠**：[局部 Nyquist 极限与显示条件](tutorials/sampling-and-aliasing.md)（[English](../tutorials/sampling-and-aliasing.md)）
- **多目标、侧向掩蔽与拥挤**：[布局、重叠、相位与字母阵列](tutorials/crowding-and-multitarget.md)（[English](../tutorials/crowding-and-multitarget.md)）
- **重放与数值一致性**：[状态链、容差与后端](tutorials/replay-and-consistency.md)（[English](../tutorials/replay-and-consistency.md)）
- **形式化证明范围**：[证明能解决和不能解决什么](tutorials/proof-scope.md)（[English](../tutorials/proof-scope.md)）
- **主题覆盖矩阵**：[主题覆盖与差距清单](topics.md)（[English](../topics.md)）
- **Python/MoonBit 实现分账**：[实现分账与可复现检查](../moonbit-first.md)
- **组合式边界**：[docs/composition.md](../composition.md)
- **图版重建步骤**：[docs/gallery.md](../gallery.md)
- **显示几何与浮点边界**：[docs/geometry.md](../geometry.md)
- **科学方法与约定**：[docs/methods.md](../methods.md)
- **验证矩阵与参考文献**：[docs/validation.md](../validation.md)
- **性能与内存测量**：[docs/benchmarks.md](../benchmarks.md)（[English](../benchmarks.md)）
- **形式化证明（Z3）**：[docs/proof.md](../proof.md)
- **实验引擎设计草案（规划）**：[docs/design.md](../design.md)
- **来源与迁移差异**：[docs/provenance.md](../provenance.md)
- **构建、验证与发布**：[维护手册](maintenance.md)
