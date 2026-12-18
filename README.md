# GaborSight Science

A MoonBit toolkit for visual psychophysics, stimulus generation, and reproducible vision science experiments.

当一篇论文写“两侧的光栅距离中心目标 3 个波长”时，该在屏幕上留多宽的间距？以 6 cpd 的光栅为例，3 个波长对应 0.5°。如果误把它写成高斯包络标准差的 3 倍，在 σ = 0.7° 时，间距就变成了 2.1°。这两组刺激看起来都像三个光栅，测量条件却差了四倍多。

GaborSight Science 希望让视觉科学研究者和实验软件开发者能直接核对这些决定。库用纯 MoonBit 表达实验条件和运算，独立于浏览器、图形界面和存储。

## 从源码运行

当前是早期开发版，尚未发布到 Mooncakes。使用 [MoonBit](https://www.moonbitlang.com/download)（验证版本 `moon 0.1.20261207`、`moonc v1.0.0-rc2`），native 目标需要 C 编译器，JS 测试需要 Node.js。

```sh
git clone https://github.com/pu-007/gaborsight-science.git
cd gaborsight-science
moon check --deny-warn
moon test --deny-warn
moon test --target js --deny-warn
moon run examples/spacing
```

[间距示例](examples/spacing/main.mbt) 将 2、3、4、8 个波长换算为视角。第二行应为 `3 wavelengths at 6 cpd = 0.5 deg`。示例的 [moon.pkg](examples/spacing/moon.pkg) 展示了如何导入包。

| 现有接口 | 输入和输出 | 限制 |
|---|---|---|
| [Spacing::degrees](spacing.mbt) | 带单位的中心距、载频和 σ → 视角 | 只做角度换算，尚未绑定物理屏幕 |
| [Streak::respond](staircase/rule.mbt) | 连对状态、一次有效应答 → 新状态和刺激强度方向 | 仅实现 3-down/1-up 计数，不输出阈值 |

下一步将接入显示几何、线性光 Gabor 采样、侧翼排列、阈值估计、可回放的试次及 CSV/JSON 导出。研究者可以分别测量多频率检测阈值、比较侧翼条件，或用合成观察者评估实验方法。[GaborSight Lab](https://github.com/pu-007/gaborsight-lab) 是计划使用发布包的 Rabbita 应用，目前只有协议预览。

## 方法与证据

- [科学模型与参数约定](docs/methods.md) 给出坐标、方位、单位、亮度、任务、估计量和时序边界。
- [验证计划和参考文献](docs/validation.md) 区分已有回归、待验证的预测和需要实机测量的部分。
- [软件设计与记录格式](docs/design.md) 解释应用如何提供时钟、随机状态和审计事件。
- [来源和迁移差异](docs/provenance.md) 记录与本人原作 [GaborSight](https://github.com/pu-007/gaborsight-archive) 的关系。

[MIT](LICENSE)。仅供研究、教学和训练辅助，未经过医疗器械认证，无诊断、疗效或临床测量保证，不能替代专业诊疗。
