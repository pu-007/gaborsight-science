# 主题覆盖与差距清单

[简体中文首页](../../README.zh-CN.md) · [文档索引](README.md) · [English](../topics.md) · [方法与验证](methods-and-validation.md) · [性能与基准](../benchmarks.md)

本页把 20 个常见心理物理研究主题映射到仓库中的权威入口，并同时记录实现状态与文档状态。它是导航索引，不是公式的第二份副本。每个链接页在适用处列出输入、单位、错误、可运行检查和限制。

## 如何阅读状态列

**实现状态**区分库代码、宿主职责与仅背景内容：

- **已实现** — 公开包完成计算/渲染，并有测试与独立参考。
- **部分实现（宿主组合）** — 已有构件，但完整流程/调度器/数据格式由宿主负责或仍在规划；对应教程明确说明今天可直接运行的部分。
- **未实现（背景/规划）** — 没有公开 API；列出以明确范围边界。

**文档状态**使用六类：

| 标签 | 含义 |
|---|---|
| **独立完整教程** | 在一个入口内给出问题、图、数学/单位、可运行示例与真实输出、验证、常见错误与边界（注明中英文） |
| **分散在多个页面** | 完整内容分布在若干页面；本矩阵列出入口 |
| **仅 API 说明** | 签名/输入域文档与可能示例；没有端到端教学路径 |
| **仅有索引或概念** | 只有主题索引或概念提及 |
| **已有实现但缺文档** | 代码存在但尚无充分说明 |
| **暂无实现/背景规划** | 只有通用背景或未来计划 |

## 20 个主题

| # | 主题 | 实现状态 | 文档状态 | 权威入口 | 差距 / 注意 |
|---:|---|---|---|---|---|
| 1 | 入门 | 工具链检查与示例已实现 | 独立完整教程 | [快速上手](quickstart.md) · [Quickstart](../quickstart.md) | Windows 原生需要 MSVC；2026-12-29 用 VS Build Tools 2026 / MSVC `14.52` 验证；见[Windows 原生构建](../quickstart.md#windows-native-builds)。 |
| 2 | 视角与显示校准 | 已实现（`geometry`） | 独立完整教程 | [用户指南](user-guide.md) · [几何技术说明](../geometry.md) · [采样教程](tutorials/sampling-and-aliasing.md) · [屏幕几何图版](../images/screen-geometry.svg) | 物理显示亮度与光学距离仍需单独实测。 |
| 3 | 空间频率 | 换算与采样检查已实现；多频率调度由宿主负责 | 独立完整教程 | [多空间频率实验](tutorials/multi-spatial-frequency.md) · [English](../tutorials/multi-spatial-frequency.md) · [`examples/spacing`](../../examples/spacing/main.mbt) | 没有多频率实验容器 API；需记录 `f`、`σ`、校准与逐频率采样。 |
| 4 | Gabor 刺激生成 | 已实现（`gabor`、`frame`） | 独立完整教程 | [Gabor 方向教程](tutorials/gabor-orientation.md) · [`gabor` 指南](../../gabor/README.mbt.md) · [`frame` 指南](../../frame/README.mbt.md) | 全画布小 σ 支持窗会因包络下溢被拒绝；局部窗口是受支持路径。 |
| 5 | 光度与对比度 | 已实现（`photometry`、`quantization`）；`contrast_sensitivity` 自 0.6.0 起可用 | 独立完整教程 | [对比敏感度教程](tutorials/contrast-sensitivity.md) · [`photometry` 指南](../../photometry/README.mbt.md) · [方法](../methods.md#从线性光到-8-位灰度) | `0.6.0` 导出 `contrast_sensitivity`，更早的 `0.5.0` 没有该函数（`E4021`）；相对增量需参考对比度；间距/度数/开口阈值不能换算。 |
| 6 | 采样与混叠 | 轴向采样检查已实现（`geometry`、`frame`）；斜向/MTF 未建模 | 独立完整教程 | [采样、混叠与显示条件](tutorials/sampling-and-aliasing.md) · [English](../tutorials/sampling-and-aliasing.md) · [几何技术说明](../geometry.md) | 严格 `f < T` 轴向检查；离轴极限不同于居中；浏览器缩放与光学 MTF 不在范围。 |
| 7 | 线性光与 sRGB | 已实现（`photometry`、`quantization`） | 分散在多个页面 | [快速上手](quickstart.md) · [用户指南](user-guide.md) · [`photometry` 指南](../../photometry/README.mbt.md) · [方法与验证](methods-and-validation.md#区分线性光srgb-编码值与-8-位字节) | 没有单独教程页；可运行指南与 sRGB 图版合起来覆盖 `L=0.5→128 vs 188`、`0.7→218`；显示 ICC 配置不在范围。 |
| 8 | 多目标布局 | 已实现（`frame` 布局、`crowding`、`moving_gabor`） | 独立完整教程 | [多目标、侧向掩蔽与拥挤](tutorials/crowding-and-multitarget.md) · [三图渲染](../triplet.md) · [拥挤说明](../../crowding/README.md) | 布局是调用方指定位置与共享线性光叠加；没有自动布局引擎或拥挤阈值协议。 |
| 9 | 侧向掩蔽与侧翼 | 物理布局已实现；自适应间距阈值属探索性/宿主负责 | 独立完整教程 | [侧向掩蔽界限](../lateral-masking.md) · [中文](lateral-masking.md) · [多目标教程](tutorials/crowding-and-multitarget.md) | 2–4λ 支持窗重叠、0.5λ 步长翻转载波相位；自适应间距估计是探索性的，不是单调阈值。 |
| 10 | 对比度辨别 | 已实现配对构造器（`photometry.ContrastPair`） | 独立完整教程 | [两时段辨别](../contrast-pair.md) · [中文](contrast-pair.md) · [`examples/contrast_pair`](../../examples/contrast_pair/main.mbt) | 配对规则 `high = R(1+Δ)`、`low = R/(1+Δ)`；没有外部阈值数据库；`Δ` 不是检测对比度。 |
| 11 | 运动与拥挤 | 已实现（`moving_gabor`、`crowding`）；阈值/协议分析由宿主负责 | 分散在多个页面 | [多目标/拥挤教程](tutorials/crowding-and-multitarget.md) · [`moving_gabor` 指南](../../moving_gabor/README.md) · [`crowding` 指南](../../crowding/README.md) | 拥挤已有带真实帧图版的教程；运动仍是包指南+示例：离散步四方向位移，不是连续运动能量。 |
| 12 | 试次计划与可复现性 | 单题计划/提交辅助已实现；宿主会话存储/导出规划中 | 独立完整教程 | [重放与数值一致性](tutorials/replay-and-consistency.md) · [用户指南](user-guide.md#生成并重放两时段计划) · [设计](../design.md) | 存储、历史、有效性、去重与导出由宿主负责；重放需要前后状态，不仅是时段标签。 |
| 13 | 自适应阶梯 | 已实现（`staircase` 规则/会话，几何/线性步长） | 独立完整教程 | [阶梯可靠性](tutorials/staircase-reliability.md) · [`staircase` 指南](../../staircase/README.md) | 仅三下一上与几何/线性步长；恒定刺激法和多阶段加权步长序列未实现。 |
| 14 | 阈值估计 | 已实现反转几何均值估计与显式缺失原因 | 独立完整教程 | [阶梯可靠性](tutorials/staircase-reliability.md) · [`staircase` 指南](../../staircase/README.md) · [稳健性示例](../../examples/staircase_robustness/main.mbt) | 12 试次/2 反转配置用于教学/流程，不是已验证科研阈值；没有置信区间或覆盖率声明。 |
| 15 | 模拟观察者 | 已实现确定性 Weibull 观察者与会话模拟 | 独立完整教程 | [模拟观察者与偏差](tutorials/simulated-observers.md) · [`observer` 指南](../../observer/README.md) · [`examples/staircase_robustness`](../../examples/staircase_robustness/main.mbt) | 仅合成验证（8 曲线 × 4 配置 × 200 种子）；确定性 minstd 种子；不是人类表现证据。 |
| 16 | 心理测量函数拟合 | 已实现确定性网格/模式 Weibull 拟合；诊断/不确定度为示例层 | 独立完整教程 | [Weibull 心理测量模型](tutorials/weibull-psychometric.md) · [似然、拟合质量与不确定度](tutorials/fit-likelihood.md) · [`fit` 指南](../../fit/README.md) | 固定猜测/失误率，仅点估计；剖面似然/拟合优度/自助法在公开 API 教学示例中演示，无内置 CI/GoF API。 |
| 17 | 数值验证 | 已实现独立 Python 参考与四端测试 | 分散在多个页面 | [重放与一致性](tutorials/replay-and-consistency.md) · [方法与验证](methods-and-validation.md) · [验证矩阵](../validation.md) · [`validation/`](../../validation/) | 参考覆盖固定合成场景，不是连续参数覆盖；精确字节与声明容差按结果类型记录。 |
| 18 | 形式化证明 | 已实现 frame/staircase/two_interval 契约证明 | 独立完整教程 | [形式化证明能解决和不能解决什么](tutorials/proof-scope.md) · [证明说明](../proof.md) | 记录基线：默认模型 22 个目标（frame 18、staircase 2、two_interval 2）；只证明整数契约，不证明浮点/统计/临床；Windows `moon prove` harness 失败。 |
| 19 | 性能与基准 | 已实现四端基准示例 | 仅 API 说明 | [性能与基准](../benchmarks.md) · [`examples/benchmark`](../../examples/benchmark/main.mbt) | 专门性能报告与重建命令；尚无内存指标或外部实现对比；不是教学教程。 |
| 20 | 跨平台集成 | 已实现多后端构建/测试；宿主接入手册齐全 | 分散在多个页面 | [首页](../../README.zh-CN.md) · [组合式边界](../composition.md) · [重放与一致性](tutorials/replay-and-consistency.md) · [CI 工作流](../../.github/workflows/ci.yml) | 四端共用测试；Windows 原生（MSVC）构建/测试已验证，`moon prove` 仅 Linux/WSL。 |

## 未实现或由宿主负责的部分（明确范围）

- **多条件交错调度器：** 无 API；[多条件交错教程](tutorials/interleaved-conditions.md)展示每个条件独立状态的确定性宿主组合。随机化/平衡/导出属于未来规划。
- **恒定刺激法调度器：** 无 API；[恒定刺激法教程](tutorials/constant-stimuli.md)展示固定水平宿主呈现与 `observer`/`fit` 组合。
- **把自适应间距作为标准阈值：** Lab 间距协议是探索性的；没有单调阈值 API 或临床常模。
- **CSF 模型/临床常模：** 只有逐频率检测阈值与 `1/C` 换算；没有多频率拟合模型或常模数据库。
- **宿主会话存储/JSON/CSV 导出：** 见[实验引擎设计](../design.md)；库只提供纯转移与确定性检查。

## 验证入口

```bash
moon test --target all --deny-warn
moonx validation/prove.mbtx
for target in native js wasm wasm-gc; do
  moon run examples/benchmark --target "$target" --backend "$target" | python3 validation/benchmark.py --backend "$target"
done
moonx scripts/docs.mbtx
```

每个新教程示例都有独立 Python 验证器；见[示例与图版](examples.md)与[方法与验证](methods-and-validation.md)。未验证的物理与临床条件见[方法与验证](methods-and-validation.md#验证摘要与未验证范围)。
