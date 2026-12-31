# 独立消费者与 MoonBit 科研工具示例

[首页](../../README.zh-CN.md) · [文档索引](README.md) · [English](../independent-consumers.md)

本页记录两个只依赖 GaborSight Science 公开 API 的独立消费者工具。它们是
`consumers/` 下各自带有 `moon.mod`、依赖声明、README、测试和真实输出的普通
MoonBit 命令行模块，用于说明 Science 不依赖 Lab、Rabbita、浏览器、数据库或
本工作区也能单独使用。它们仍属于**项目提供的示例**，不是外部第三方采用。

## 目录与打包边界

```text
consumers/
  gabor-stimulus-cli/     # 独立模块：刺激批量生成 CLI
  psychophysics-sim/      # 独立模块：实验设计与模拟 CLI
```

Science 根目录 `.moonignore` 将 `/consumers/` 排除在 `moon package` 和
`moon publish` 之外。`moon package --list` 实测没有 `consumers\...` 条目
（只有文档图片文件名含 consumers 字样）。未修改 Science 公开 API、既有性能
目录和根 README；两个消费者模块没有单独发布到 Mooncakes。

## 消费者 A：Gabor 刺激生成器

[独立 README](https://github.com/pu-007/gaborsight-science/blob/28e1445ff5a4e4ab8091cda8f16daba34616f307/consumers/gabor-stimulus-cli/README.md)

- `single`：生成单个目标，支持尺寸、空间频率、方向、相位、对比度、包络
  （`sigma_u_deg`、`sigma_v_deg`）、目标位置、背景线性光、量化模式
  （`nearest`/`bayer4`）、格式（P5 PGM 或原始 `gray8`）和显示/视距参数。
- `batch`：按频率 → 方向 → 相位 → 对比度的确定顺序生成批量文件
  `gabor-000.pgm` ...，并写 `manifest.json`。
- `layout`：读取 JSON 配置，可生成单个或多个定位目标，由
  `frame.generate_layout` 在线性光域合成重叠窗口。

```bash
moon run cmd -- single --output out.pgm
moon run cmd -- batch --width-px 128 --height-px 128 \
  --frequencies 2,4 --directions 0,45 --phases 0 --contrasts 0.4 \
  --output-dir out-batch
moon run cmd -- layout --config samples/two-targets.json
```

默认 256×256 `single` 输出 65,551 字节（15 字节 PGM 头 + 65,536 灰度字节），
中心像素为 218，与 Science 文档的 5×5 中心示例一致。参数清单确定性输出，
不含时间戳或绝对路径，记录显示几何、量化模式、目标参数、请求位置与像素网格
实际中心、窗口、格式和文件大小。

![四个实际 Gabor 输出：2 cpd 0°、2 cpd 45°、4 cpd 0°、4 cpd 45°](../images/independent-consumers-gabor.png)

*来自 `samples/batch/gabor-000..003.pgm` 的真实像素，由模块自带
`moon run tools/sheet -- ...` 拼成 292×292 PNG：左上 2 cpd 0°，右上 2 cpd
45°，左下 4 cpd 0°，右下 4 cpd 45°；相位 0°、对比度 0.4、128×128、最近邻
量化、背景线性光 0.5。*

样例输出位于 `consumers/gabor-stimulus-cli/samples/`；共 7 项黑盒测试。

## 消费者 B：心理物理实验设计与模拟

[独立 README](https://github.com/pu-007/gaborsight-science/blob/28e1445ff5a4e4ab8091cda8f16daba34616f307/consumers/psychophysics-sim/README.md)

可配置、可复用的无界面模拟工具：配置真实 Weibull 阈值、斜率、猜测率、失误
率、阶梯起止与边界、线性/几何步长、最大有效次数、反转停止/丢弃/使用条件、
模拟次数、种子、拟合点数和重复数；输出有效估计率、平均误差、平均绝对误差、
RMSE、平均试次数、失败原因计数、停止原因计数、单次轨迹 CSV 和固定水平拟合
检查，支持 JSON/CSV。

```bash
moon run cmd -- --output summary.json --trajectory trajectory.csv --trajectory-seed 7
moon run cmd -- --format csv --output summary.csv
```

默认样例（真实阈值 `0.4`、斜率 2、猜测率 0.5、失误率 0.02，线性步长 0.05、
4 次反转、最多 30 次有效、丢弃 1 次反转、至少 3 次使用反转，种子 1..200）
真实输出：191/200（95.5%）有效估计，平均误差（对阶梯目标
`0.7937005259840998` 对应水平）`0.0009053106027878677`，平均绝对误差
`0.04850401276138765`，RMSE `0.06230754597924944`，平均有效次数 19.255，
失败原因全部为 `insufficient_reversals: 9`；拟合检查 8 水平×16 次=128 观测，
阈值 `0.3773942685935539`、斜率 4（`at_boundary: true`）；种子 7 的单次轨迹
15 次试次得到阈值 `0.3979057207896392`。结果与 Science 轨道稳健性示例中
`research-linear-30` 的基线数值一致。工具明确区分真实 Weibull 阈值与
3-down/1-up 收敛目标，并同时输出对两者的误差和 RMSE。共 6 项测试。

## 公开 API 复用

只调用公开包：`geometry.Display`（尺度、位置像素转换）；`photometry.LinearLight`；
`frame.generate_layout`、`Target`、`Window`、`PlacedTarget`、`Mode`、
`pixel_limit`；`observer.Curve`、`simulate_session`、`Observer`；
`staircase.SessionConfig`、`StepDomain`、`EstimateReason`；`fit.FitConfig`、
`Observation`、`fit_weibull`。不读取私有实现，不依赖 Lab/Rabbita/浏览器/
数据库。

## 版本边界与干净安装验证

[0.6.1 发布提交](https://github.com/pu-007/gaborsight-science/releases/tag/v0.6.1)中的消费者固定 `0.6.0`，CI 另验本地源码。2026-12-31 发布后，两个独立副本均设置 `MOON_WORK=off`，执行 `moon add --upgrade pu-007/gaborsight-science@0.6.1`，用 `moon tree --json` 确认来源为 registry 0.6.1，测试分别通过 7/7 和 6/6。样例仅 `science_version_tested` 变化。复现 15 次试验的 CSV 时指定 `--trajectory-seed 7`。

Science `9687f4c82bc9e3dfa822293c0aaa899fa19de201` 是已发布 Mooncakes `0.6.0` 的源提交（2026-12-30，注册表 ZIP SHA-256 `3d93a390fec88943ae62afce25046cdbdcfb6a5d40a143d06a079dd14ca64ffc`，362 个文件）。验证日期 2026-12-30，WSL Linux，`moon 0.1.20261218` / `moonc v1.0.0-rc3+59b6157b9`，全新 Moon 主目录与 `MOON_WORK=off`。提交的 `moon.mod` 中没有本地路径，消费者未上传 Mooncakes。

1. **Mooncakes 0.6.0（历史记录）。** 将两个消费者复制到 Science 仓库之外的新目录，固定 `@0.6.0` 并设置 `MOON_WORK=off`，执行 `moon update`、`moon tree --json`、`moon fmt --check`、`moon check --deny-warn`、`moon test --deny-warn` 与样例命令。`moon tree` 中 `pu-007/gaborsight-science` 为 `version: "0.6.0", source.kind: "registry", workspace_member: false`。结果：消费者 A 7/7、消费者 B 6/6 通过；单图/批量/布局 PGM 与提交样例逐字节一致，清单经版本与路径归一后一致；模拟器 JSON/CSV 除 `science_version_tested` 外与样例一致。
2. **Mooncakes 0.5.0 兼容记录（2026-12-29）。** 更早的干净隔离验证使用注册表 `0.5.0`，`moon tree` 显示 `source.kind: "registry"`，消费者 A 7/7、消费者 B 6/6 通过。两个消费者没有调用 `0.6.0` 专有符号，因此该兼容记录继续有效；发布前使用过的临时源码工作区只是验证脚手架，不进入提交。
3. **0.6.0 公开 API 探针与 0.5.0 边界。** 临时消费者从注册表安装 `pu-007/gaborsight-science@0.6.0`（`source.kind: "registry"`、`MOON_WORK=off`），实际调用 geometry、frame、photometry、staircase、observer、fit 与 `photometry.contrast_sensitivity(threshold=0.5)`（输出 `2`，非法阈值 `0`、`-0.1`、`1.0001` 被拒绝）。同一调用固定 `@0.5.0` 时仍因未导出 `contrast_sensitivity` 报 `E4021`。
4. **消费者依赖状态。** 两个消费者的 `moon.mod` 已固定到已发布注册表 `@0.6.1`，提交样例中的 `science_version_tested` 为 `0.6.1`；上面的 0.5.0 记录作为兼容性证据保留。

## Mooncakes 生态调研（2026-12-29）

通过 `moon search <关键词> --limit 8` 查询当前注册表，并在同日用网页检索
交叉核对包页/仓库。版本号与下载量为当日快照，可能变化；这不是性能对比，
也不能据此宣称 Science 唯一、首个或最好。

| 领域 | 实际找到的项目（当日版本） | 与 Science 的区别和潜在合作 |
|---|---|---|
| 科学计算 | [`ks250206/moonScienceCore@0.6.0`](https://mooncakes.io/docs/ks250206/moonScienceCore) | 通用数学数据类型、线性代数、优化、FFT、信号处理、特殊函数、曲线拟合。可与 Science 的视觉视角单位、显示几何、Gabor/光度、帧和会话互补；当前不增加依赖。 |
| 数值优化/拟合 | [`yyyt0807/curvefit@0.2.1`](https://mooncakes.io/docs/yyyt0807/curvefit), [`moonbitstack/moonopt@0.2.4`](https://mooncakes.io/docs/moonbitstack/moonopt), [`Freon793/moonopt@0.6.0`](https://mooncakes.io/docs/Freon793/moonopt) | 通用有界残差/非线性最小二乘、LP/QP/MILP/BO 等。Science `fit` 专注固定比率的确定性 Weibull 最大似然拟合；通用优化器可用于其他模型或独立交叉核对。 |
| 统计 | [`moonbitstack/moonstat@0.2.4`](https://mooncakes.io/docs/moonbitstack/moonstat), [`Quietcatalpa/regdiag@0.4.1`](https://mooncakes.io/docs/Quietcatalpa/regdiag), [`hxiuzheng/robust_stats@0.2.2`](https://mooncakes.io/docs/hxiuzheng/robust_stats) | 分布、假设检验、重采样、GLM、回归诊断、稳健统计。可分析导出的模拟/会话 CSV；消费者 B 自身直接计算确定性集合统计，未引入依赖。 |
| 图像生成/编解码 | [`mizchi/image@0.5.0`](https://mooncakes.io/docs/mizchi/image), [`moonbitstack/moonimage@0.4.2`](https://mooncakes.io/docs/moonbitstack/moonimage), [`walkzzz/image.mbt@0.1.65`](https://mooncakes.io/docs/walkzzz/image.mbt), [`gaato/png@0.1.4`](https://mooncakes.io/docs/gaato/png), [`TryAndRun-TvT/png-moon@0.1.4`](https://mooncakes.io/docs/TryAndRun-TvT/png-moon), [`Nanaloveyuki/image@0.2.3`](https://mooncakes.io/docs/Nanaloveyuki/image) | 纯 MoonBit PNG/BMP/JPEG/WebP/PNM 编解码与图像处理。消费者 A 保持 PGM/gray8 输出和零图像依赖；这些库适合作为可选 PNG 导出候选，而图版工具只用标准库写小 PNG。 |
| 可视化 | [`moonbit-community/moonplot@0.19.0`](https://mooncakes.io/docs/moonbit-community/moonplot), [`moonbitstack/moonplot@0.2.6`](https://mooncakes.io/docs/moonbitstack/moonplot) | 输出 SVG/PNG/PDF 等图表。可读取消费者 B 的 JSON/CSV 或 Science 会话输出作图；Science 当前使用确定性 SVG/WebP 图版与标准库 Python 图脚本。 |
| 实验设计/追踪 | [`pla678889/moon-experiment@0.2.3`](https://mooncakes.io/docs/pla678889/moon-experiment), [`AlexenderSokolov/moontrack@0.1.0`](https://mooncakes.io/docs/AlexenderSokolov/moontrack), [`caassien/moonbit-synthetic-vision@0.3.0`](https://mooncakes.io/docs/caassien/moonbit-synthetic-vision) | A/B 检验与因果分析、机器学习/科研实验追踪、确定性合成视觉夹具。属于互补实验基础设施；在这些检索结果中没有返回显示校准 Gabor 刺激、亮度/sRGB、阶梯观察者和 Weibull 拟合的视觉心理物理流程。合成视觉夹具面向 CV 算法测试而非校准视觉刺激。 |
| 信号/视觉库 | [`hwlxmm/dsp@0.1.0`](https://mooncakes.io/docs/hwlxmm/dsp), [`walkzzz/image.process@0.1.193`](https://mooncakes.io/docs/walkzzz/image.process) | DSP 的 Gabor 变换面向音频时频分析；图像处理的 Gabor 滤波器面向计算机视觉特征。它们不是带显示几何、线性光光度和心理物理实验 API 的刺激生成器。 |
| 直接检索 | `moon search psychophysics` 仅返回 `pu-007/gaborsight-science@0.5.0`；`staircase` 返回 Science 与无关 SSH 包；`stimulus` 返回 Science 与无关项目 | 这些检索结果中未见覆盖相同视觉心理物理流程的其他包；这只是当日检索观察，不是生态范围唯一性结论。`pu-007/gaborsight-lab@0.5.0` 是内部下游，不是外部采用者。 |

## 复现与限制

复现命令见各消费者 README 与英文专题页：消费者 A 7 项测试、消费者 B 6 项
测试；Science 根执行 `moon fmt --check`、`moon check --deny-warn`、
`moon test --deny-warn` 和 `moon package --list`（确认不含 `consumers/`
条目）。

两个工具都是合成、确定性、离线验证，不测量真人表现、显示硬件、浏览器呈现
或临床效度；消费者 A 未接入 PNG 编解码依赖；消费者 B 的拟合检查是固定水平
确定性 API 的粗略核对，不是置信区间或覆盖率研究（样例拟合命中斜率上界并
如实报告 `at_boundary: true`）。这些消费者不是外部第三方采用，也未单独发布。
