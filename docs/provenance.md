# 来源与迁移差异

Zion Pu 从自己的 [GaborSight](https://github.com/pu-007/gaborsight-archive)（Vue / TypeScript）提取问题和实验需求，在 MoonBit 中重新设计通用库。[基准 f3fd64a](https://github.com/pu-007/gaborsight-archive/tree/f3fd64ad01951869203165294832861a0a6c7bec) 当时没有根许可证。[归档版本](https://github.com/pu-007/gaborsight-archive/blob/4f2a8015618bddd58967801729bee731f097fd1a/LICENSE) 已由作者对原创代码采用 MIT。本库同样采用 MIT。教程视频、字幕、图片、商业软件、旧版目录及生成文件不在迁移范围。参考论文和公开接口用于理解方法，没有移植 PsychoPy 或 Psychtoolbox 源码。

| 原位置与风险 | 本库的处理 | 状态 |
|---|---|---|
| `core/staircase.ts` 连对计数未重置 | 三次正确即清零，连续六次的回归独立于旧测试 | 已实现规则 |
| `core/protocols` 和预览页混用 gapSigma / gapLambda | 分开声明 Degrees、Wavelengths、Sigmas | 已实现换算 |
| `core/engine.ts` 方位摘要与逐试次随机值可能不符 | 每次保存实际方位、随机化层级和原始单位 | 待做 |
| `render/shaders.ts` 乘性调制出现交叉项 | 线性叠加、越界检查、独立数值基线 | 待做 |
| `TrainingView.vue` 使用宿主随机，恢复仅有部分状态 | 显式时钟、随机状态和待呈现计划 | 待做 |
| `render/timeline.ts` 到 `TrainingView.vue` 漏传 invalid | 有效性进入核心事件，保留无效尝试，禁止污染估计 | 待做 |
| `core/quality.ts` 空数组报错，`engine.ts` 汇总写 0 或复制时刻 | 统计缺测与全无效显式表示，汇总由逐次记录生成 | 待做 |
| `core/scoring.ts` 经验分与成长曲线 | 产品策略归调用方，阈值和质量指标保留物理含义 | 库不引入 |

表中相对路径位于旧仓库 `src/` 内，`TrainingView.vue` 在 `src/views/`。测试数据为自建合成算例。新增外部代码、数值夹具或数据集时，先记录作者、固定版本链接、许可证、适用范围、生成步骤与允许分发的依据。
