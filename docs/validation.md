# 研究依据与验证

所有测试使用人工算例或合成数据。代码测试可以验证实现，不能证明疗效。每个结果应记录配置、软件版本、目标后端、随机种子、误差定义和失败案例。

| 检查项 | 判定方法 | 进度 |
|---|---|---|
| 间距 | 3λ 在 6 cpd 下恰为 0.5°，3σ 在 σ=0.7° 时为 2.1°，绝对误差小于 10⁻¹² 度。拒绝非有限值、负间距、溢出及非零间距下溢为零 | [已有测试](../spacing_test.mbt) |
| 显示几何 | 全宽与正负单侧坐标、逆算、两点角距、表示极限、图像贴边和越界、局部 Nyquist 等号与两侧 | [黑盒测试](../geometry/angles_test.mbt) · [边界](../geometry/sampling_test.mbt) · [错误](../geometry/errors_test.mbt) · [独立数值对照](geometry.md) |
| 计数 | 连对六次下降两次，0、1、2 连对后答错都上调并清零 | [已有测试](../staircase/rule_test.mbt) |
| 刺激 | 零对比度整帧等于背景。中心零相位为 L0(1+C)，四分之一周期载波过零。核对旋转、左右对称、量化前误差、越界及背景。用独立公式生成小尺寸参考，区分浮点容差与输出码值 | 待做 |
| 实验 | 同一输入流连续运行和中断恢复逐项比较。注入丢帧、失焦、全无效、重复事件和意外版本，核对记录与汇总 | 待做 |
| 阈值 | 固定种子，用有已知心理测量函数的观察者跨多次模拟。分开报告目标点、偏差、离散程度、边界命中率和有效试次数，比较起点、步长和停止条件 | 待做 |
| 后端 | native、JS、Wasm 和 Wasm GC 共用相同规则用例。采样实现完成后用相同输入比对数值与图像，新增后端前先记录容差 | 现有用例覆盖四端 |
| 设备 | 记录浏览器、系统、刷新率、缩放与帧间隔。物理亮度需光度计，实际显示延迟需光电传感器等外部测量 | 未验证 |

模拟可从两选一模型 `p(x) = γ + (1−γ−δ) F(x)` 开始，γ 取 0.5，δ 表示上渐近线离 1 的距离。明确 F 的自变量和尺度。用 `p(x)=目标正确率` 的解当基准，目标不可达时显式拒绝。F 的中点不必对应 3-down/1-up 名义点。先定偏差和精度容忍范围，再用独立种子集检验。不能根据一次运行调宽标准。

## 阅读顺序

1. [Polat & Sagi, 1993](https://pubmed.ncbi.nlm.nih.gov/8506641/) 用高对比侧翼改变中心检测条件，说明为何需要分别控制参数。不同条件下可能抑制也可能易化。
2. [Lateral modulation of contrast discrimination, 2002](https://pubmed.ncbi.nlm.nih.gov/12678649/) 讨论基底对比度和侧翼方向。辨别与检测要记录不同的自变量。
3. [Dichoptic Spatial Contrast Sensitivity, 2020](https://pubmed.ncbi.nlm.nih.gov/32931571/) 展示多空间频率测量。双眼分视需要额外硬件和验证，超出当前范围。
4. [Perceptual learning and foveal crowding, 2017](https://pubmed.ncbi.nlm.nih.gov/28800339/) 使用了 2、3、4、8λ 等间距。示例只借用条件表示法，未复现实验结果。
5. [Levitt, 1971](https://pubmed.ncbi.nlm.nih.gov/5541744/) 与 [García-Pérez, 1998](https://pubmed.ncbi.nlm.nih.gov/9797963/) 分别提供变换阶梯法基础与有限步长偏差证据。对照 [PsychoPy StairHandler](https://www.psychopy.org/api/data.html#psychopy.data.StairHandler) 时先对齐初始规则、步长、反转及停止条件。
6. [The timing mega-study, 2020](https://pubmed.ncbi.nlm.nih.gov/33005482/) 讨论设备和浏览器组合的时序差异。[W3C sRGB 转换参考](https://www.w3.org/TR/css-color-4/#color-conversion-code) 用于核对传递函数。
