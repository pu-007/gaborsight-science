# 构建、复核和发布

[文档目录](README.md) · [证明](proof.md) · [CI](https://github.com/pu-007/gaborsight-science/blob/main/.github/workflows/ci.yml)

检出 `main`，执行 `moon version --all`、`moon tree`，确认模块名和默认目标。开发用 `moon test staircase --deny-warn` 先复现最小情况。合并前在根目录按以下顺序验收。

```sh
moon fmt --check
moon check --target all --deny-warn
moon build
moon test --target all --deny-warn
moon info --target all
git diff --exit-code -- '*.mbti'
moonx validation/prove.mbtx
moon run examples/spacing | python3 validation/spacing.py
moon run examples/spacing --target js | python3 validation/spacing.py
moon package --list
```

用 Bash 执行管道时先 `set -o pipefail`。Python 3.10+ 的 [独立参考](../validation/spacing.py) 以 `Fraction(n, 6)` 作精确值，检查输出个数、单位和有限性。对这四个小正数允许最多一个参考浮点值的末位单位，避免统一套用绝对误差。2026-12-18 本机 native 与 JS 各四行最大绝对误差均为 `7.4e-17` 度。此处没有测量用户显示器。

发布前审阅 `git status`（含新增接口文件）、源代码与验证材料、许可证和变更说明。确认 `moon.mod` 版本与 Git 提交，使用 `moon whoami` 和 `moon publish --dry-run` 验证账号与包。实际发布须由维护者确认版本。发布后在空模块执行 `moon add pu-007/gaborsight-science@版本号` 并运行示例，记录解析结果及提交。网络中断后先查询 `moon view pu-007/gaborsight-science --versions`，确认服务端状态再决定是否重试。
