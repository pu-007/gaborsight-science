# 方法与验证

[简体中文首页](../../README.zh-CN.md) · [文档索引](README.md) · [English](../methods-and-validation.md) · [← 示例与图版](examples.md)

本页汇总 `pu-007/gaborsight-science` 的数学约定、独立数值参考、负对照、形式化证明边界与文献列表。所有测试仅使用合成数据，代码通过测试不能替代物理亮度测量、光学时延测量或临床疗效验证。

## 核心参考文档

| 专题 | 文档 | 覆盖内容 |
|---|---|---|
| **心理物理公式与单位** | [docs/methods.md](../methods.md) | 屏幕到视角换算、Gabor 采样、W3C sRGB 传递函数、单目标帧与三下一上会话和估计规则 |
| **显示几何与浮点边界** | [docs/geometry.md](../geometry.md) | 有理数半宽舍入（`m − u/2`）、80 位十进制逆算边界、`BigInt` 精确 Nyquist 与四端误差表 |
| **验证矩阵与参考文献** | [docs/validation.md](../validation.md) | 各包容差、负对照、读图验收步骤与 PubMed / W3C 文献阅读顺序 |
| **形式化证明（Z3）** | [docs/proof.md](../proof.md) | 阶梯转移、单帧索引算术、两时段计划的结构与状态转移 |
| **图版重建步骤** | [docs/gallery.md](../gallery.md) | 栅格图版的精确命令、来源提交、字节数与无损 WebP 校验 |
| **组合式边界** | [docs/composition.md](../composition.md) | 各下层包独立调用边界、Tumbling E 与自适应方法范围 |
| **多 Gabor 布局** | [三图渲染](triplet.md) | 共享背景的线性光叠加、两种三图协议、Bayer 裁块与 4K 测试 |
| **名义对比度配对** | [两时段辨别](contrast-pair.md) | 几何中心、越界反例、逐像素参考与时段对调 |
| **实验引擎设计草案** | [docs/design.md](../design.md) | 2IFC 调度、无效试次审计与 JSON/CSV 导出 |
| **来源与迁移差异** | [docs/provenance.md](../provenance.md) | 自 `gaborsight-archive` 的迁移记录、MIT 许可与行为修正 |
| **构建与发布清单** | [docs/maintenance.md](../maintenance.md) | 完整验收顺序（`fmt`、`check`、`build`、`test --target all`、`info`、`prove`、`package`） |

## 专题教程（中英文同步）

| 主题 | 简体中文 | English |
|---|---|---|
| Weibull 心理测量模型 | [weibull-psychometric](tutorials/weibull-psychometric.md) | [English](../tutorials/weibull-psychometric.md) |
| 似然、拟合质量与不确定度 | [fit-likelihood](tutorials/fit-likelihood.md) | [English](../tutorials/fit-likelihood.md) |
| 模拟观察者与偏差 | [simulated-observers](tutorials/simulated-observers.md) | [English](../tutorials/simulated-observers.md) |
| 反转、停止与可靠性 | [staircase-reliability](tutorials/staircase-reliability.md) | [English](../tutorials/staircase-reliability.md) |
| 多条件交错 | [interleaved-conditions](tutorials/interleaved-conditions.md) | [English](../tutorials/interleaved-conditions.md) |
| 恒定刺激法 | [constant-stimuli](tutorials/constant-stimuli.md) | [English](../tutorials/constant-stimuli.md) |
| 多空间频率与 CSF | [multi-spatial-frequency](tutorials/multi-spatial-frequency.md) · [contrast-sensitivity](tutorials/contrast-sensitivity.md) | [English](../tutorials/multi-spatial-frequency.md) · [English](../tutorials/contrast-sensitivity.md) |
| 采样、混叠与显示 | [sampling-and-aliasing](tutorials/sampling-and-aliasing.md) | [English](../tutorials/sampling-and-aliasing.md) |
| 多目标、掩蔽与拥挤 | [crowding-and-multitarget](tutorials/crowding-and-multitarget.md) | [English](../tutorials/crowding-and-multitarget.md) |
| 重放与数值一致性 | [replay-and-consistency](tutorials/replay-and-consistency.md) | [English](../tutorials/replay-and-consistency.md) |
| 形式化证明范围 | [proof-scope](tutorials/proof-scope.md) | [English](../tutorials/proof-scope.md) |
| 主题覆盖与差距清单 | [topics](topics.md) | [English](../topics.md) |

## 单帧判据

[独立参考](../../validation/frame.py)用 `atan2` 求角差，复指数求载波。七个场景的 42,461 个点逐一核对，线性光和 sRGB 绝对误差各至多 `1e-12`，零对比度线性光和所有灰度字节须精确匹配。`near_half` 中 `255s = 1/2 − 2⁻⁵⁷`，先把乘积舍入成 0.5 会误进一。

[Gabor 对照](../../validation/gabor.py)的线性光绝对误差上限为 `1e-13`，零对比度时须精确返回背景。轴向载频达到 Nyquist 极限即拒绝。固定正确率、独立应答、等步长且无边界时，三下一上阶梯的零漂移条件为 `p³ = 1/2`。参见 [Levitt（1971）](https://pubmed.ncbi.nlm.nih.gov/5541744/) 与 [García-Pérez（1998）](https://pubmed.ncbi.nlm.nih.gov/9797963/)。

## 区分线性光、sRGB 编码值与 8 位字节

在所有流水线中保持三类光度表示分离：

1. **相对线性光（`LinearLight`，`0.0..=1.0`）**：调制公式 `L0 · (1 + Cg)` 与 Michelson 对比度 `(Lmax − Lmin) / (Lmax + Lmin)` 均定义在此域。
2. **sRGB 编码值（`Srgb`，`0.0..=1.0`）**：仅调用一次 `LinearLight::encode()` 获得（`L = 0.5 → s ≈ 0.735357`，`L = 0.7 → s ≈ 0.854306`）。
3. **8 位灰度字节（`Byte`，`0..=255`）**：由 `quantization::gray8(s, mode~)` 生成（`L = 0.5` 在 `Nearest` 下得 `188`、`Bayer4` 下交替 `187`/`188`；`L = 0.7` 在 `Nearest` 下得 `218`）。直接缩放线性光的检查图（`round(255 × L)`）把 `0.5` 映为 `128`，不可与 `gray8` 直接比较。

## 移图、拥挤与心理测量对照

- **移图 Gabor。** [独立参考](../../validation/moving_gabor.py)在四个条件（`left 0.8°`、`right 1.5°`、`up 1.0°`、`down 1.2°`）下重新计算向外取整的支撑窗、有符号角差、共用载波与叠加线性光。四组共 55,097 个窗口像素，线性光与 sRGB 绝对误差各不超过 `1e-12`（实测最大 `1.78e-15` 与 `1.33e-15`），所有 gray8 字节须精确匹配；两对镜像条件不得产生相同字节流。
- **拥挤阵列。** [独立参考](../../validation/crowding.py)直接嵌入四份 5×5 E 格表，重新推导窗口取整、最近单元、本格 5×5 索引、最近邻量化与 Michelson 前景关系 `Lmin = L0 (1 − C)/(1 + C)`。`right` 0.5、`down` 0.1 与 `left` 0.9 三组各 66,049 个 absent/present 字节逐字节匹配，背景 188，前景 113、171、45。几何与掩码错误显式抛出，不被吞掉。
- **模拟观察者与拟合。** [独立参考](../../validation/psychometric.py)在不导入 MoonBit 代码的情况下重新计算 Weibull 曲线、反解、minstd 伪随机链、线性 3-down/1-up 会话模拟与确定性网格/模式搜索拟合。种子 `12345` 时模拟经 7 次有效回答停止，阈值 `0.447213595499958` 与由两个反转得到的 `log10_sd` 被核对；对 192 条合成观测的拟合恢复阈值 `0.476011108662`、斜率 `2.26612441613`，共 929 次评估。曲线与模拟各项误差至多 `1e-12`（实测最大 `2.78e-17`），拟合参数与对数似然容差 `1e-7`。同一参考还复算示例的确定性集合：4 组配置（线性基础、线性细步长、线性低起点三反转、几何）各用种子 `1..=200`，独立重算目标水平、平均阈值与偏差、阈值样本标准差、平均 `log10_sd`、边界命中率、平均有效试次数与两类停止原因计数，容差 `1e-9`（实测最大 `7.22e-16`）。这核对固定种子集合，不覆盖统计覆盖率或临床有效性。
- **教程示例验证器。** 新教学示例各有独立 Python 参考（仅标准库；共享公式在 [`validation/weibull_fit.py`](../../validation/weibull_fit.py)，不导入 MoonBit）：`weibull_curves.py`（5 曲线 × 101 概率 + 20 反解，容差 `1e-12`，实测最大 `1.11e-16`）；`constant_stimuli.py`（160 试次与拟合阈值 `0.393159911697`、斜率 `1.87333297455`、977 次评估；最大误差 `0`）；`likelihood_diagnostics.py`（拟合、剖面网格、偏差/Pearson 拟合优度、24 次自助重拟合；拟合容差 `1e-7`，实测最大 `2.97e-08`，来源是自助评估次数受 libm 末位差异影响；主拟合评估次数精确 945）；`interleaved_conditions.py`（44 试次与三个估计；最大误差 `6.94e-18`）；`sampling_limits.py`（7 频率 × 2 窗口 + 3 边界探针；最大误差 `7.11e-15`）；`multi_frequency.py`（6 合成行，`1/C`；最大误差 `0`）。来源与重建命令见[图版指南](../gallery.md#tutorial-figures)。

## 验证摘要与未验证范围

- **跨后端数值一致性（`native`、`js`、`wasm`、`wasm-gc`）**：由 `moon test --target all --deny-warn` 与 `validation/` 下的 Python 独立参考核对。
- **形式化证明。** MoonBit RC3（`0.1.20261218`）和 Z3 `4.15.4` 下，`moonx validation/prove.mbtx` 的默认数学整数模型通过 `frame` 18 项、`staircase` 2 项、`two_interval` 2 项。`28e1445` 在机器整数模型下通过 `frame` 19 项、`staircase` 2 项和 `two_interval` 9 项，共 30 项。单帧证明覆盖索引算术，计划证明覆盖合法状态的一次转移和恰一目标。分配、全程渲染和宿主执行计划均在这些证明的范围之外。[复现命令、结果与证明范围](../proof.md)
- **未验证的实机与临床条件**：浏览器实际呈现、合成器缩放、ICC 色彩管理、物理亮度（需光度计）、光学发光时延（需光电传感器）与临床疗效均不在本库已验证范围内。
