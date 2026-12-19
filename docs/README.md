# Science 文档索引

[中文首页](../README.md) · [English](../README.en.md) · [维护入口](../AGENTS.md)

| 要解决的问题 | 从哪里开始 | 如何核实 |
|---|---|---|
| 代码如何独立调用 | [组合式设计](composition.md) | [间距示例](../examples/spacing/main.mbt)、[阶梯测试](../staircase/rule_test.mbt) |
| 论文中的量对应哪个参数 | [科学方法](methods.md) | [单位测试](../spacing_test.mbt)、[验证与论文](validation.md) |
| 如何读出 Gabor 方向、检查 E 开口并重建插图 | [样本与频谱](gallery.md) | [Gabor 对照](../gabor/README.mbt.md)、[四向格表](../tumbling_e/README.md) |
| 如何把线性光转为 8 位灰度 | [单通道量化与 Bayer 阈值表](https://github.com/pu-007/gaborsight-science/blob/d0e4b6bdee57310647d2d6bb7e9df34d21dc4b40/quantization/README.mbt.md) | [示例](https://github.com/pu-007/gaborsight-science/blob/d0e4b6bdee57310647d2d6bb7e9df34d21dc4b40/examples/quantization/main.mbt)、[独立对照](validation.md) |
| 阶梯清零是否正确 | [证明和反例](proof.md) | [模型](../staircase/model.mbtp)、[运行代码](../staircase/rule.mbt) |
| 哪些状态可以回放 | [引擎设计](design.md) | 当前是接口规划，尚未实现会话引擎 |
| 如何核对原作和版权 | [来源与行为差异](provenance.md) | [MIT](../LICENSE) |
| 如何复现或发布 | [维护手册](maintenance.md) | [检查流程](https://github.com/pu-007/gaborsight-science/blob/main/.github/workflows/ci.yml) |

阅读时以源码、公开接口和本次提交的测试为准。方法说明中的计划项会在接口稳定后补调用示例。
