# 组合式设计

[文档目录](README.md) · [方法定义](methods.md) · [引擎设计](design.md)

选择依赖时，先确定调用方需要从库拿回什么。下层接口不接受 Lab 的页面、训练用户、数据库或冷却配置。每个下层包要有不启动应用即可运行的最小例子。增加依赖前用 `moon tree --package --target native` 与 `--target js` 比较。

| 场景 | 当前入口 | 计划增加 | 独立验收 |
|---|---|---|---|
| 已有渲染器，需要从论文条件布置刺激 | 根包 `Spacing::degrees`、独立的 [geometry](geometry.md) 包 | 侧翼排列 | 调用方拿到单位明确的参数，不初始化实验 |
| 需要按视角求一个点的线性光 | [gabor](../gabor/README.mbt.md) 依赖 [photometry](../photometry/README.mbt.md)，后者也可单独使用 | 通用正弦光栅、Gaussian Blob | [示例](../examples/gabor/main.mbt)输出角坐标和线性光，[频谱](gallery.md)由验证脚本计算 |
| 需要把一个 sRGB 码值转为字节 | [quantization](../quantization/README.mbt.md) 依赖 `photometry`，无需导入 `gabor` | — | `gray8` 对单点就近量化或按绝对像素坐标抖动，调用方检查图像边界 |
| 需要 Gabor 灰度帧 | [frame](../frame/README.mbt.md) 组合 `geometry`、`gabor`、`photometry` 和 `quantization` | 宿主显示与调度 | [整帧示例](../examples/generate_stimulus/main.mbt)含窗外背景。[局部示例](../frame/README.mbt.md#只生成局部窗口)只返回窗口，保留全幅几何与 Bayer 相位。[三图示例](triplet.md)在线性光域合成共享背景上的多个刺激。 |
| 需要判断 E 视标某点是否着色 | [tumbling_e](../tumbling_e/README.md) 的 `Opening::foreground` | — | [示例](../examples/tumbling_e/main.mbt)输出四份格表，无需字体或光度包 |
| 需要生成拥挤字母阵列 | [crowding](../crowding/README.md) 的 `Condition`、`window`、`generate_frames` | 开口方向识别协议组合（应用层另设） | [示例](../examples/crowding_array/main.mbt)与[独立复算](../validation/crowding.py)核对窗口、掩码、对比度公式与逐字节输出 |
| 需要布置移图 Gabor | [moving_gabor](../moving_gabor/README.md) 的 `Condition`、`layout`、`generate_local_frame` | 更多方向与阈值组合示例 | [示例](../examples/moving/main.mbt)与[独立复算](../validation/moving_gabor.py)核对支撑窗、载波与逐点线性光 |
| 已有自己的图像或声音任务，只需要调整强度 | `staircase` 的 `Streak::respond`、`SessionConfig`、`Session` 与 `Session::estimate` | 恒定刺激法与更多加权步长序列 | 自己提交有效回答，不引入 Gabor 类型、计时或会话要求；[示例](../examples/staircase_session/main.mbt)与[独立复算](../validation/staircase_session.py)核对几何与线性步长、反转、停止和阈值 |
| 需要模拟已知曲线的观察者或拟合合成反应 | [observer](../observer/README.md) 的 `Curve`、`Observer`、`simulate_session` 与 [fit](../fit/README.md) 的 `FitConfig`、`fit_weibull` | 多随机种子偏差统计、置信区间 | [示例](../examples/psychometric/main.mbt)与[独立复算](../validation/psychometric.py)核对曲线、PRNG、线性阶梯模拟与网格/模式搜索拟合 |
| 需要单题的目标顺序与重放 | [two_interval](zh-CN/user-guide.md#生成并重放两时段计划) | 多题调度、恒定刺激法、试次有效性、会话恢复和导出 | [示例](../examples/two_interval/main.mbt)从显式种子生成恰一目标，并重用中断的原计划 |

## Tumbling E 的采样边界

E 视标是 5×5 的方形掩码。朝右时，左侧一列和第 1、3、5 行着色，其余单元留空，共 17 个着色单元。`clockwise()` 使开口顺时针转 90°。笔画和间隙均占边长的 1/5。行向下、列向右，从左上角开始计数。每格边长 `pixels_per_cell` 默认为 1，只接受整数像素。[掩码查询](../tumbling_e/pkg.generated.mbti)返回像素中心是否落在笔画内，颜色、非整数缩放和抗锯齿由调用方处理。

[黑盒测试](../tumbling_e/mask_test.mbt)检查四向开口、旋转四次恒等和同面积。`crowding` 在此之上生成居中方形字母阵列并记录中心视标方向、中心距与边缘间隔；`absent`/`present` 仅改变中心视标。不得把中心是否出现的两时段检测和开口方向识别合并统计。拥挤阈值应标明任务、单位、视标大小和基线。

## 自适应方法的复用边界

有效回答驱动方向规则，方向和步长共同决定下一次强度。反转只统计实际移动的方向改变，命中边界而未移动不构成反转。`staircase` 的 `Session` 实现可配置几何或线性步长、边界、反转、显式停止原因和阈值估计；`Streak::respond` 仍保留为只返回方向计数的底层规则。阈值使用所使用反转水平的 log10 几何均值，离散度为 log10 样本标准差，缺失用 `None`。理想等步长 n-down/1-up 的名义点为 `2^(-1/n)`，不适用于任意加权步长。1-down/1-up 的 50% 在两选一检测中等于猜测下限，实验配置应检查目标是否可达。恒定刺激法以预设水平和随机次序采集反应，不随单次回答调整水平。模拟观察者与 Weibull 拟合由独立的 `observer` 与 `fit` 包提供，不依赖 Gabor 或宿主存储；当前 `fit` 只提供固定比率的确定性 Weibull 网格/模式搜索拟合。QUEST 和 Psi 后续独立评估。
