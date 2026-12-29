# 形式化证明能解决和不能解决什么

[简体中文首页](../../../README.zh-CN.md) · [用户指南](../user-guide.md) · [English](../../tutorials/proof-scope.md) · [示例与图版](../examples.md) · [方法与验证](../methods-and-validation.md)

形式化验证回答一个狭窄但有价值的问题：对前置条件允许的每个输入，实现是否满足声明的契约？它不回答实验是否测量了真实视觉阈值、浮点渲染是否在容差内匹配独立公式，或临床结论是否成立。对 GaborSight Science，`moon prove` 检查三个包中的整数索引与状态转移；其余内容依靠测试、独立参考、模拟与外部测量。

本教程概述已证明范围、精确契约、证据边界和复现方法。详细契约与历史反例见中文技术说明 [docs/proof.md](../../proof.md) 和[方法与验证摘要](../methods-and-validation.md)。

## 证明覆盖了什么

基线 `ddcf32b159a00c14213122f7a21757ea053fb902` 记录的默认数学整数模型通过 **22 个目标**（frame 18、staircase 2、two_interval 2），无失败或超时。独立机器整数模型通过 frame 19 和 two_interval 9 个目标；`docs/proof.md` 中记录的五个机器整数超时属于历史 frame 基线 `1f2ce7c`，不是当前基线。这些计数是 Linux/WSL/CI 的记录证据；生成本文档的 Windows 会话没有重跑，因为 `moon prove` 在 Windows 上因下述 harness 异常停止。

| 包 | 目标数（默认模型） | 检查的契约 | 该契约不覆盖 |
|---|---:|---|---|
| `frame` | 18 | `pixel_at` 把范围内行优先索引拆成行/列并还原 `row × width + column`；`pixel_in_buffer` 在正尺寸、面积 ≤ `4,194,304` 且缓冲长度等于面积的条件下界定合法行列 | 分配、外层渲染调用链、浮点样本、sRGB 编码与最终字节（由测试/参考检查） |
| `staircase` | 2 | `Streak` 转移符合 `response_post`；从 `Zero` 开始的六连对轨迹必为 `Hold, Hold, Decrease, Hold, Hold, Decrease` 并回到 `Zero` | 步长、边界、反转/估计质量、停止可靠性、人类正确率 |
| `two_interval` | 2 | `State::plan` 保持状态在域内、按递推前进一次，`target_flags` 恰有一个真值且与 `target_interval` 一致 | 随机质量、宿主复用待用计划、无效事件过滤、时序与持久化 |

![对比已证明的整数契约（基线 ddcf32b 下 frame 索引 18 个目标、staircase 2 个目标、two_interval 计划 2 个目标）与未证明的浮点渲染、统计估计、宿主调度和物理/临床结论的示意图。](../../images/proof-scope.svg)

*图：由 [validation/proof_scope_figure.py](../../../validation/proof_scope_figure.py) 按 [docs/proof.md](../../proof.md) 描述的范围生成的示意图；不是证明报告。计数和包名对应基线 `ddcf32b` 的默认模型记录。[原尺寸 SVG](../../images/proof-scope.svg) · [重建方法](../../gallery.md#tutorial-figures)*

## 契约的直白解释

证明携带代码本身是可执行的 MoonBit，带有 `proof_require`、`proof_ensure`、`proof_assert` 标注；模型谓词位于 `.mbtp` 文件，由 Z3 通过 `moon prove` 检查。重要逻辑形状是 Hoare 式三元组：

```text
{ 前置条件 }  实现  { 后置条件 }
```

例如 `pixel_at(index, width)` 假设 `width > 0` 且 `0 <= index < 4_194_304`，保证行列非负、`column < width` 且 `row * width + column == index`。这是关于声明边界内数学整数的陈述。它能在模型允许的所有整数输入上抓住差一与溢出公式问题，这是固定样例做不到的。但它不证明调用方计算了正确像素中心、浮点 Gabor 求和精确，或合成范围检查永远通过。

六连对阶梯契约同样是局部的：它把转移表与轨迹性质联系起来。它不证明三下一上会话偏差低、短会话已收敛，或反转水平估计具有置信区间覆盖率。这些是统计问题，由确定性模拟检查，而不是 Z3。

## 证据分层：不能互相替代

| 层 | 回答的问题 | 本仓证据 |
|---|---|---|
| 形式化证明 | 对所有模型输入，代码是否满足声明契约？ | `moon prove` / `validation/prove.mbtx`：frame、staircase、two_interval |
| 单元/黑盒测试 | 具体合法与非法例子在四端是否按规格工作？ | `moon test --target all --deny-warn` |
| 独立数值参考 | 公式是否在声明容差/字节内匹配独立实现？ | frame、geometry、photometry、Gabor、quantization、triplet、crowding、moving Gabor、staircase、observer/fit 的 Python 验证器 |
| 模拟 | 在已知合成模型下程序行为如何？ | `examples/staircase_robustness`、`examples/likelihood_diagnostics` |
| 物理/临床测量 | 显示器实际发出什么光、人类观察者如何反应？ | 需要光度计、光电二极管、校准显示与人类研究；代码不能建立 |

证明通过不说明后面几行任何内容。反过来，独立数值参考在固定场景匹配也不能替代对全部整数输入的证明。报告与复核时必须分开这些层。

## 在 Linux/WSL 或 CI 复现

证明设计在 Linux/WSL 与 CI 上运行，工具链为 MoonBit `0.1.20261218` / `moonc v1.0.0-rc3` 和 Z3 `4.15.4`。安装一次 Z3（例如 `uv tool install z3-solver==4.15.4.0`），然后在仓库根目录运行：

```bash
moon check --deny-warn
moonx validation/prove.mbtx
moon prove frame --deny-warn
moon prove staircase --deny-warn
moon prove two_interval --deny-warn
```

`validation/prove.mbtx` 创建临时证明目标目录，要求三个包各自有非零有效目标，要求 `success` 且无 failure/invalid/timeout/oom/step_limit/unknown，并在退出时清理。默认模型预期报告 frame 18、staircase 2、two_interval 2 个目标。机器整数模型使用 `MOON_PROVE_PRELUDE_OVERRIDE="$HOME/.moon/lib/prelude_proof_machine_int"`，记录基线预期 frame 19 与 two_interval 9 个目标；精确命令与 JSON 报告路径见 [`docs/proof.md`](../../proof.md)。

**Windows 说明。** 在本仓使用的 Windows 工具链上，`moon prove` 在任何目标开始前就报 harness 错误 `Unix.Unix_error(Unix.EINVAL, "mkdir", "\\\\?")`，结果 `result=harness_error`、0 目标。这是工具链/harness 限制，不是证明成功或失败。Windows 证明运行应记为未验证，并在 WSL/Linux/CI 执行。

## 常见错误与误读

- **“库已形式化验证。”** 只有这三个包在各自前置条件下的整数契约被验证。浮点、渲染调用链、统计、宿主时序和临床结论不在内。
- **“证明了所有输入，所以不需要测试。”** 证明覆盖契约模型，不覆盖周边宿主、分配或物理行为；测试与独立参考覆盖不同层。
- **为了通过而放宽前置条件。** 把失败输入假设掉的契约没有用处。应保持输入域诚实并报告失败。
- **把失败目标改成公理。** `proof_axiomatized` 会隐藏缺口；默认证明没有使用。应报告超时/失败并缩小反例。
- **混用默认模型与机器整数模型。** 两者计数与语义不同；应分别报告，历史超时只能连同其基线提交一起报告。
- **把 Windows harness 错误当作验证结果。** 那是环境失败；证明根本没有运行。
- **用代码正确性宣称临床疗效。** 刺激帧中的整数索引正确，不是视觉改善、诊断或治疗的证据。

## 边界与版本说明

证明不覆盖外层渲染调用链、数组分配、浮点精度、Bayer/sRGB 算术、统计估计偏差/覆盖率、宿主有效性/提交行为、浏览器合成器缩放、物理亮度或发光时序，也不覆盖新增教程示例；后者由独立 Python 参考与测试检查。证明基线为 `ddcf32b`；`docs/proof.md` 记录契约文件、证明目标与历史反例。这里提到的包 API 存在于已发布 `0.5.0` 包中；证明脚本和 `.mbtp` 文件是仓库源码/CI 工具，不是安装的公开运行时 API。

## 重建与参考资料

```bash
moonx validation/prove.mbtx
python3 validation/proof_scope_figure.py docs/images/proof-scope.svg
```

- Hoare, C. A. R. (1969). An axiomatic basis for computer programming.
  *Communications of the ACM*, 12(10), 576–580.
  <https://doi.org/10.1145/363235.363259>
- Woodcock, J., Larsen, P. G., Bicarregui, J. & Okamoto, S. (2009). Formal
  methods: practice and experience. *ACM Computing Surveys*, 41(4), 1–36.
  <https://doi.org/10.1145/1592434.1592436>
- MoonBit 语言文档中的验证说明：
  <https://docs.moonbitlang.com/en/latest/language/verification.html>
- [docs/proof.md（契约、命令与反例）](../../proof.md) · [方法与验证](../methods-and-validation.md) · [验证矩阵](../../validation.md)
