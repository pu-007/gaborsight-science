# 研究依据与验证

所有测试使用人工算例或合成数据。代码测试可以验证实现，不能证明疗效。每个结果应记录配置、软件版本、目标后端、随机种子、误差定义和失败案例。

| 检查项 | 判定方法 | 进度 |
|---|---|---|
| 间距 | 3λ 在 6 cpd 下恰为 0.5°，3σ 在 σ=0.7° 时为 2.1°，绝对误差小于 10⁻¹² 度。拒绝非有限值、负间距、溢出及非零间距下溢为零 | [已有测试](../spacing_test.mbt) |
| 显示几何 | 全宽与正负单侧坐标、逆算、两点角距、表示极限、图像贴边和越界、局部 Nyquist 等号与两侧 | [黑盒测试](../geometry/angles_test.mbt) · [边界](../geometry/sampling_test.mbt) · [错误](../geometry/errors_test.mbt) · [独立数值对照](geometry.md) |
| 计数 | 连对六次下降两次，0、1、2 连对后答错都上调并清零 | [已有测试](../staircase/rule_test.mbt) |
| 阶梯会话与阈值 | 检查几何与线性步长、六次连对、边界夹取与无移动不产生方向、实际移动后的反转、首次反转丢弃、停止优先级、全部估计原因和非法配置。使用时反转水平 0.5 与 0.25 的几何均值 `0.3535533905932738` 和样本 log10 标准差 `0.2128603512745581`，由独立 Python 脚本复算；空值用 `None`，不以 0 补缺，反转数不当作置信区间 | [黑盒测试](../staircase/session_test.mbt) · [可运行示例](../examples/staircase_session/main.mbt) · [独立参考](../validation/staircase_session.py) |
| 光度 | 用高精度十进制数检查 sRGB，用有理数检查调制与 Michelson 对比度。绝对容差分别为 `1e-15` 和 `3e-16`，越界和下溢分类须完全一致 | [参考与反例](../photometry/README.mbt.md) |
| 对比敏感度 | 检测阈值 `C ∈ (0,1]` 取 `1/C`；非正、非有限、`>1` 抛出 `InvalidContrast`，`1e-309` 与最小次正规数因倒数溢出抛出 `OutOfRange`；独立 Python 重算 15 个用例，最大相对误差 0 | [边界示例](../examples/contrast_sensitivity/main.mbt) · [独立参考](../validation/contrast_sensitivity.py) · [教程](tutorials/contrast-sensitivity.md) |
| 8 位灰度量化 | 按实际 sRGB 输入的精确分数核对 `Nearest` 和 `Bayer4`，整数输出须逐点匹配。相对 `255s` 的绝对误差上限分别为 1/2 和 31/32 码级，仅恒定输入的完整 4×4 抖动块适用均值误差上限 1/32 码级 | [独立参考](../validation/quantization.py) · [复算与错位反例](../quantization/README.mbt.md) |
| Gabor | 在 4 个 129×129 网格上用复指数独立复算。线性光绝对误差上限 `1e-13`，零对比度须精确返回背景。另查中心、四分之一周期和极端输入 | [黑盒测试](../gabor/gabor_test.mbt) · [逐点对照](../validation/gabor.py) |
| Tumbling E | 四份独立格表逐格核对，每向 17 格前景，共 100 格，误差容限为 0。另查整数缩放、旋转和越界 | [黑盒测试](../tumbling_e/mask_test.mbt) · [格表对照](../validation/tumbling_e.py) |
| 单目标灰度帧 | 七个场景共 42,461 点。线性光和 sRGB 绝对误差各不超过 `1e-12`，零对比度线性光和所有灰度码须精确匹配。另查窗口边界、采样和行优先索引 | [黑盒测试](../frame/frame_test.mbt) · [逐点对照](../validation/frame.py) · [截面与误差图](../frame/README.mbt.md) · [整数证明范围](proof.md) |
| 多刺激叠加 | 四端各核 226,367 个字节。独立复算线性光与 sRGB 容差各 `1e-12`，最大误差分别 `9.99e-16` 和 `8.88e-16`。核对时段对调、两独立协议、重叠与局部 Bayer 相位 | [复跑与读图](triplet.md) · [独立参考](../validation/triplet.py) · [4K 与错误测试](../frame/layout_test.mbt) |
| 拥挤阵列 | 嵌入独立 5×5 E 格表，核对向外取整窗口、最近单元索引、最近邻灰度与 Michelson 前景公式。三组条件各 66,049 字节精确匹配；非法条件、越界与超像素上限均拒绝 | [黑盒测试](../crowding/crowding_test.mbt) · [示例](../examples/crowding_array/main.mbt) · [独立参考](../validation/crowding.py) |
| 移图 Gabor | 独立复算支撑窗、有符号角差、共用载波与叠加线性光。四组共 55,097 个字节精确匹配，线性光/sRGB 容差 `1e-12`，实测最大 `1.78e-15`/`1.33e-15` | [黑盒测试](../moving_gabor/moving_gabor_test.mbt) · [示例](../examples/moving/main.mbt) · [独立参考](../validation/moving_gabor.py) |
| 单题计划与内存提交 | 固定种子复算前后状态和目标时段。中断复用计划，只有首个有效应答提交新游标和阶梯状态 | [已知向量与误重抽反例](../two_interval/plan_test.mbt) · [内存示例](../two_interval/commit.mbt.md) |
| 完整会话 | 注入丢帧、失焦、全无效、重复事件和意外版本，核对持久化、恢复、记录及导出汇总 | Science 无完整会话接口。[Lab 隔离源码复验](#lab-隔离源码复验)覆盖有限的单图恢复与导出场景 |
| 模拟观察者与拟合 | 曲线值与反解、PRNG 推进、线性阶梯模拟和 192 条合成观测的网格/模式搜索拟合由独立 Python 复算。固定种子 12345 得 7 次模拟试次、阈值 `0.447213595499958`；拟合阈值 `0.476011108662`、斜率 `2.26612441613`、`evaluations=929`，曲线/模拟最大误差 `2.78e-17`，集合逐项容差 `1e-9`，拟合容差 `1e-7` | [观察者测试](../observer/observer_test.mbt) · [拟合测试](../fit/fit_test.mbt) · [示例](../examples/psychometric/main.mbt) · [独立参考](../validation/psychometric.py) |
| 阈值模拟 | 固定种子，用有已知心理测量函数的观察者跨多次模拟，分开报告目标点、偏差、离散程度、边界命中率和有效试次数，比较起点、步长和停止条件 | [示例](../examples/psychometric/main.mbt)对 4 组配置（线性基础、线性细步长、低起点三反转、几何）各用种子 1..=200 模拟，报告目标点、平均阈值与偏差、阈值样本标准差、平均 `log10_sd`、边界命中率、平均有效试次数与两类停止数；[独立参考](../validation/psychometric.py)逐项复算 |
| 阶梯稳健性与配置比较 | 8 个 Weibull 观察者 × 4 个配置（短线性/短几何/30/60 试次）× 200 种子；报告估计率、缺失原因计数、偏差、方差、RMSE、平均试次、反转数、边界命中与 114 行基线轨迹。79.37% 目标由三下一上规则计算；极阈值 0.95 超出 0.1–0.9 界时显示大偏差与不可估计率 | [示例](../examples/staircase_robustness/main.mbt) · [独立 Python 重放](../validation/staircase_robustness.py) · [阶梯说明](../staircase/README.md) · [图](images/staircase-robustness.svg) |
| 外部 SciPy 对照 | 读取 `examples/psychometric` 的 192 条观测，用 SciPy 1.18.1 L-BFGS-B 在同一 Weibull 似然目标上优化。MoonBit 确定性拟合约阈值 `0.476011108661556`、斜率 `2.266124416131`、logL `-89.121829010256`；SciPy 为 `0.476011012460032`、`2.266122815435`、`-89.121829010259`，差 `-9.62e-8`、`-1.6e-6`、`-2.94e-12`。属于公式/目标同口径外部库对照，不是 PsychoPy 或显示时序对照 | [可选脚本](../validation/external_scipy_fit.py)（需 scipy；未加入默认 CI） |
| 三图侧向掩蔽重叠 | `2–8λ` 名义表显示 2–4λ 支持重叠明显、0.5λ 步长翻转中心载波相位（2λ 同相 +0.0997，2.5λ 反相 -0.0457）；固定 3σ = 3.6λ 尾部约 -0.0036。仅物理/几何推导，不证明人类阈值 | [脚本](../validation/lateral_masking.py) · [侧向掩蔽说明](lateral-masking.md) |
| 帧级独立审计 | 用独立 NumPy 解析参考逐像素核对 11 个场景（约 745 万像素/端：1080p 全帧 Nearest/Bayer、全帧与局部裁剪逐位一致、多目标叠加、0°/33°/90°/135° 与 0°/45°/57°/180°/270°、对比度 0–0.62、贴边窗口、4K 局部窗口绝对索引与 Bayer 相位）。线性光/sRGB 绝对容差 `1e-12`，实测最大 `4.27e-14`/`2.85e-14`，gray8 全匹配；单像素突变与 Bayer 相位重置负例分别命中 1 像素与 1,721 字节；native 与 wasm 结果相同。JS/Wasm GC 受核心 `async/fs` 目标限制未跑文件参考版，由四端 139 项测试和 `examples/generate_stimulus` 四端 42,461 字节逐点复算覆盖 | [审计脚本](../validation/frame_audit.py) · [独立 NumPy 参考](../validation/numpy_gabor.py) · [示例](../examples/frame_audit/main.mbt) · [基准与内存专题](benchmarks.md) |
| 外部 NumPy 基线 | 用 NumPy 2.5.5 按同一文档坐标系与解析式独立实现 Gabor、sRGB 与量化，对照 3 个代表性场景（1080p 全帧、4K 局部、3 目标叠加）；全部 gray8 精确一致，最大线性误差 `4.27e-14`。记录 NumPy 进程内存与热进程耗时，并明确为公式/数组实现级对照；PsychoPy/Psychtoolbox 未安装未运行，不作软件级或速度优越性声明 | [外部对照脚本](../validation/external_numpy_gabor.py) · [结果](benchmarks.md#independent-external-reference-numpy-comparison) |
| 性能与内存测量 | 17 个场景（核心 6 + 窗口尺寸 128/256/512/1024、Bayer、参数变化、4 次批量、全帧裁剪扫描、1/3/5/9 目标）四端各 5 次运行，中位数与四分位/极差/标准差保存在 JSONL；优化后全场景提速 native 1.26–2.91×、js 1.35–3.13×、wasm 1.12–2.55×、wasm-gc 1.51–4.26×。另记录进程峰值工作集、理论 17 字节/像素载荷、JS V8 堆/累计分配与保留帧增量（native 每帧约 26 MiB），并区分各类指标不能互换 | [性能专题](benchmarks.md) · [基准示例](../examples/benchmark/extended.mbt) · [内存探针](../examples/memory_probe/main.mbt) · [内存监控](../validation/memory_monitor.py) |
| 后端 | native、JS、Wasm 和 Wasm GC 共用测试用例。Gabor 每端 66,564 点最大绝对误差 `2.220446e-16`，E 每端 100 格全部匹配 | [采样结果与复现命令](../gabor/README.mbt.md) · [四向掩码](../tumbling_e/README.md) |
| 设备 | 记录浏览器、系统、刷新率、缩放与帧间隔。物理亮度需光度计，实际显示延迟需光电传感器等外部测量 | 未验证 |

模拟可从两选一模型 `p(x) = γ + (1−γ−δ) F(x)` 开始，γ 取 0.5，δ 表示上渐近线离 1 的距离。明确 F 的自变量和尺度。用 `p(x)=目标正确率` 的解当基准，目标不可达时显式拒绝。F 的中点不必对应 3-down/1-up 名义点。先定偏差和精度容忍范围，再用独立种子集检验。不能根据一次运行调宽标准。

## Lab 隔离源码复验

公开的验收记录以 Science `1c4b910` 搭配固定 Lab 版本。Lab `5e4321f` 的四题单图对照使用 Science 计划和阶梯，第三题失焦后重试同一计划。Lab `843a08f` 核对同源临时配置下关闭浏览器后重启并恢复待重试题，另有全新配置的对照。Lab `d334fd3` 的两组合成会话实际下载 JSON 和 CSV，逐次尝试及当时的校准可独立复算。各版本及修订证据见 [Workspace 的固定复验记录](https://github.com/pu-007/gaborsight-workspace/blob/b52170af5e323a59a329f8ef7494c5428e88b93f/tasks/active/GS-012.md)。

这些结果来自当时的隔离源码组合。后续 Lab 接入 Science 0.6.0 的记录见 [Workspace GS-016](https://github.com/pu-007/gaborsight-workspace/blob/2bf2265e87c639a6103f844c95ea317f0194f437/tasks/active/GS-016.md)。两组会话各只有四次有效作答，末次对比度 0.4，下载文件中的 `threshold` 为 `null`。这两组会话中，JSON 导入、跨标签并发、实机光度与发光时序均未验证。导出复算入口为固定 Lab 提交中的 `moonx tests/recompute_history.mbtx OUTPUT`，输入目录与文件名见同一复验记录。[Lab 固定复算入口](https://github.com/pu-007/gaborsight-lab/blob/d334fd322a4b3e0a7fcdae05124c049ff0e05f43/tests/recompute_history.mbtx)

## 如何复查插图

按[插图重建步骤](gallery.md)生成原始数据。先看 `samples.txt` 和 `masks.txt`，再核对 `diagnostics.png` 中的中心截面、双峰和误差色标。斜向样本中心行的最高点偏向左侧，两个频谱亮区在右上和左下。有限网格边缘仍有调制。误差来自浮点对照，不能用灰度图的舍入误差替代。E 掩码需同时核对主干所在边与两条空隙。

后续复核功能时，可推荐已实际查看的合成图和放置位置，说明读者能据此判断什么。原始样本、未压缩图和误差记录单独保存。入库前优先用无损 WebP，比较字节数与解码像素，并在正文宽度下检查文字、边缘和关键差异。补齐双语替代文本、简短图注、相对链接、来源版本、重建步骤和未验证条件。

## 阅读顺序

1. [Polat & Sagi, 1993](https://pubmed.ncbi.nlm.nih.gov/8506641/) 用高对比侧翼改变中心检测条件，说明为何需要分别控制参数。不同条件下可能抑制也可能易化。
2. [Lateral modulation of contrast discrimination, 2002](https://pubmed.ncbi.nlm.nih.gov/12678649/) 讨论基底对比度和侧翼方向。辨别与检测要记录不同的自变量。
3. [Dichoptic Spatial Contrast Sensitivity, 2020](https://pubmed.ncbi.nlm.nih.gov/32931571/) 展示多空间频率测量。双眼分视需要额外硬件和验证，超出当前范围。
4. [Perceptual learning and foveal crowding, 2017](https://pubmed.ncbi.nlm.nih.gov/28800339/) 使用了 2、3、4、8λ 等间距。示例只借用条件表示法，未复现实验结果。
5. [Levitt, 1971](https://pubmed.ncbi.nlm.nih.gov/5541744/) 与 [García-Pérez, 1998](https://pubmed.ncbi.nlm.nih.gov/9797963/) 分别提供变换阶梯法基础与有限步长偏差证据。对照 [PsychoPy StairHandler](https://www.psychopy.org/api/data.html#psychopy.data.StairHandler) 时先对齐初始规则、步长、反转及停止条件。
6. [The timing mega-study, 2020](https://pubmed.ncbi.nlm.nih.gov/33005482/) 讨论设备和浏览器组合的时序差异。[W3C sRGB 转换参考](https://www.w3.org/TR/css-color-4/#color-conversion-code) 用于核对传递函数。
