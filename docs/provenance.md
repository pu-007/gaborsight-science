# 来源与迁移差异

Zion Pu 从自己的 [GaborSight](https://github.com/pu-007/gaborsight-archive)（Vue / TypeScript）提取问题和实验需求，在 MoonBit 中重新设计通用库。[基准 f3fd64a](https://github.com/pu-007/gaborsight-archive/tree/f3fd64ad01951869203165294832861a0a6c7bec) 当时没有根许可证。[归档版本](https://github.com/pu-007/gaborsight-archive/blob/4f2a8015618bddd58967801729bee731f097fd1a/LICENSE) 已由作者对原创代码采用 MIT。本库同样采用 MIT。教程视频、字幕、图片、商业软件、旧版目录及生成文件不在迁移范围。参考论文和公开接口用于理解方法，没有移植 PsychoPy 或 Psychtoolbox 源码。

| 原位置与风险 | 本库的处理 | 状态 |
|---|---|---|
| `core/staircase.ts` 连对计数未重置 | 三次正确即清零，连续六次的回归独立于旧测试 | 已实现规则 |
| `core/protocols` 和预览页混用 gapSigma / gapLambda | 分开声明 Degrees、Wavelengths、Sigmas | 已实现换算 |
| `core/engine.ts` 方位摘要与逐试次随机值可能不符 | 每次保存实际方位、随机化层级和原始单位 | 由宿主记录，见[重放清单](zh-CN/tutorials/replay-and-consistency.md#可复现记录清单) |
| `render/shaders.ts` 乘性调制出现交叉项 | 线性叠加、越界检查、独立数值基线 | [多刺激布局与逐点参考](triplet.md#pixel-checks)已实现 |
| `TrainingView.vue` 使用宿主随机，恢复仅有部分状态 | 单题采用显式随机状态和待用计划，时间与持久化由宿主处理 | 单题计划与重放已实现。宿主复验见[固定版本记录](validation.md#lab-隔离源码复验) |
| `render/timeline.ts` 到 `TrainingView.vue` 漏传 invalid | 调用方只提交有效应答，单独记录无效尝试，重试复用计划 | [内存示例](../two_interval/commit.mbt.md)核对游标和阶梯。事件判定与审计由宿主负责 |
| `core/quality.ts` 空数组报错，`engine.ts` 汇总写 0 或复制时刻 | 缺测与全无效显式表示，汇总由逐次记录生成 | [阶梯估计器](../staircase/estimate.mbt)提供缺失原因，完整会话汇总由宿主负责。合成宿主下载已有独立复算，[边界见验证记录](validation.md#lab-隔离源码复验) |
| `core/scoring.ts` 经验分与成长曲线 | 产品策略归调用方，阈值和质量指标保留物理含义 | 库不引入 |

表中相对路径位于旧仓库 `src/` 内，`TrainingView.vue` 在 `src/views/`。测试数据为自建合成算例。新增外部代码、数值夹具或数据集时，先记录作者、固定版本链接、许可证、适用范围、生成步骤与允许分发的依据。

## 历史反例：六次连对下调四次

归档版初始对比度取 0.1，边界取 [0.004, 1]。输入六次连续正确，实测在第 3、4、5、6 次下调，均未触及下限。`correctStreak` 每次答对加一，达到 3 后触发下调且未清零。旧测试核对了第三次正确和含错答的轨迹，漏掉了第三次后继续连对的路径。[旧实现](https://github.com/pu-007/gaborsight-archive/blob/f3fd64ad01951869203165294832861a0a6c7bec/src/core/staircase.ts) · [旧测试](https://github.com/pu-007/gaborsight-archive/blob/f3fd64ad01951869203165294832861a0a6c7bec/tests/unit/staircase.spec.ts)

用支持直接执行 TypeScript 的 Node.js（复验版本 26.15.1）与本地 Archive 克隆可复跑。命令只读取固定提交，并把旧源码写到临时目录。将 `archive` 设为该克隆的路径，在 Bash 中运行：

```bash
out=$(mktemp -d)
git -C "$archive" show f3fd64ad01951869203165294832861a0a6c7bec:src/core/staircase.ts > "$out/staircase.ts" &&
  node --input-type=module - "$out/staircase.ts" <<'JS'
import { pathToFileURL } from 'node:url';
const { Staircase } = await import(pathToFileURL(process.argv[2]).href);
const s = new Staircase(0.1, { minValue: 0.004, maxValue: 1 });
for (let i = 1; i <= 6; i++) {
  const before = s.value;
  s.update(true);
  console.log(i, s.value < before ? 'Decrease' : 'Hold');
}
JS
```

Science 的回归以三下一上规则为判据，预期动作是 `Hold, Hold, Decrease, Hold, Hold, Decrease`，末状态为 `Zero`。在 Science 根运行 `moon test staircase --filter '*six*' --target all --deny-warn`。形式化契约的原生基线从 `739eaa0` 起记录，复查单步转移和六次连对组合用 `moonx validation/prove.mbtx`。[固定证明基线](https://github.com/pu-007/gaborsight-science/tree/739eaa0f8773999604446c161733dd13ecb6e32c/staircase) · [证明范围](proof.md#阶梯规则)
