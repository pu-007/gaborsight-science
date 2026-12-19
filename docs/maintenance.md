# 构建、复核和发布

[文档目录](README.md) · [证明](proof.md) · [CI](https://github.com/pu-007/gaborsight-science/blob/main/.github/workflows/ci.yml)

开发阶段每仓一位作者，在独立工作树中从最新 `origin/main` 开始，不经旧分支。先查 `git worktree list`、`git status -sb` 和 `git remote -v`，再用 `git fetch origin main` 和 `git rev-parse HEAD origin/main` 核对基线。执行 `moon version --all`、`moon tree`，确认模块名和默认目标。先复现最小失败，推送前在根目录按以下顺序验收。

```sh
set -eo pipefail
moon fmt
moon fmt --check
moon check --target all --deny-warn
moon build
moon test --target all --deny-warn
moon info --target all
git diff --exit-code -- '*.mbti'
moon prove frame --deny-warn
moonx validation/prove.mbtx
moon run examples/spacing | python3 validation/spacing.py
moon run examples/spacing --target js | python3 validation/spacing.py
moon run examples/generate_stimulus | python3 validation/frame.py
moon package --list
moon package
```

用 Bash 执行管道时先 `set -o pipefail`。Python 3.10+ 的 [独立参考](../validation/spacing.py) 以 `Fraction(n, 6)` 作精确值，检查输出个数、单位和有限性。对这四个小正数允许最多一个参考浮点值的末位单位，避免统一套用绝对误差。2026-12-18 本机 native 与 JS 各四行最大绝对误差均为 `7.4e-17` 度。此处没有测量用户显示器。

检查文档链接和 `_build/publish` 的实际压缩包。推前用 `git ls-remote origin refs/heads/main` 复查远端。若主线前进，先取回并审阅差异，安全接续后重测。只用 `git push origin HEAD:main` 快进，不建 PR、不等合并。若被拒绝，先查原因，禁止强推、绕过保护、改权限、合并 PR 或删除分支和历史。

推后再查远端，对照 `git rev-parse HEAD`，用 `gh run list --branch main --event push --commit "$(git rev-parse HEAD)"` 核实该提交的 CI。把完整 SHA、失败样本、命令、证据与局限交 `gs-lead` 安排独立工程和视觉复核。修复用追加提交，重测后再快进。

## 发布另行授权

发布前审阅 `git status`（含新增接口文件）、源代码与验证材料、许可证和变更说明。确认 `moon.mod` 版本与 Git 提交，使用 `moon whoami` 和 `moon publish --dry-run` 验证账号与包。实际发布须由维护者确认版本。发布后在空模块执行 `moon add pu-007/gaborsight-science@版本号` 并运行示例，记录解析结果及提交。网络中断后先查询 `moon view pu-007/gaborsight-science --versions`，确认服务端状态再决定是否重试。
