# 构建、复核和发布

[English](../maintenance.md) · [文档目录](README.md) · [证明](../proof.md) · [CI 工作流](https://github.com/pu-007/gaborsight-science/blob/main/.github/workflows/ci.yml)

开发阶段每仓一位作者，在独立工作树中从当前 `origin/main` 开始。先查 `git worktree list`、`git status -sb` 和 `git remote -v`。获取 `origin main` 后用 `git rev-parse HEAD origin/main` 核对基线，记录完整 SHA 和最小失败输入。运行 `moon version --all` 与 `moon tree` 核实工具链和模块。

推送前在仓库根目录运行以下命令。需要 `moon 0.1.20261218`、`moonc v1.0.0-rc3`、原生 C 编译器、Node.js、Python 3.10+、Z3、`unzip` 和 `sha256sum`。

```sh
moon fmt
moon fmt scripts/release.mbtx
moonx scripts/docs.mbtx
moonx scripts/release.mbtx check
```

`check` 运行格式检查、四端检查和测试、原生构建、发布脚本离线回归及生成接口差异检查。它检查新生成的证明报告，在 native 和 JS 上用[有理数参考](../../validation/spacing.py)核对间距，用[独立参考](../../validation/frame.py)核对合成帧。它把临时 ZIP 解包，与 Git 跟踪的分发文件逐字节比较，排除仓库元数据、协作指令与独立消费者。解包后检查文档链接，并核对英中 README 和快速上手的安装命令与 `moon.mod` 版本一致。发布前继续审阅候选包的文档链接、图片、许可证和接口变化。

`moonx scripts/docs.mbtx` 是独立的文档检查门禁：核对本地链接与 Markdown 标题锚点、图片路径、示例/命令路径词元（`examples/`、`validation/`、`docs/images/`、`scripts/`、`two_interval/`）、GitHub 风格 Markdown 表格列数、代码围栏是否闭合，以及 [`docs/translations.tsv`](../translations.tsv) 中的中英文对应页（两页必须存在且互相链接）。它只用 MoonBit 标准库，任何缺失目标都会非零退出。修改 Markdown 或翻译对应后运行；本地布局限制不作为门禁条件，CI 工作流会在每次推送时运行它。

间距参考用 `Fraction(n, 6)` 复算四个有限值，容差为对应参考浮点结果的一个末位单位。2026-12-18，native 与 JS 的最大绝对误差均为 `7.4e-17` 度。这里使用合成输入。

RC3 对 `Display` 和 `Gabor` 的旧声明报告 `pub_struct_all_private`。再生接口将它们表示为抽象类型。包外仍可引用类型名并调用原有构造器和方法。字段仅在包内可访问。其余生成接口的变化来自工具链的文件头文本。

推送前用 `git ls-remote origin refs/heads/main` 复查远端。若主线前进，取回并审阅差异，安全接续后重测。用 `git push origin HEAD:main` 快进。推送后核对远端完整 SHA，并用 `gh run list --workflow ci.yml --branch main --event push --commit SHA` 核实同一提交的 Science 主线 push CI。把 SHA、失败输入、命令、结果和范围交 `gs-lead` 安排独立复核。修复用追加提交并重测。

## Mooncakes 发布

在仓库根目录运行脚本。模块固定为 `pu-007/gaborsight-science`。发布操作者须有权用 GitHub CLI 查询 Science CI，登录 Mooncakes 的 `pu-007`，并获维护者对操作、版本和完整 40 位 Git SHA 的授权。需要登录时由维护者交互运行 `moon login`。

```sh
moonx scripts/release.mbtx
moonx scripts/release.mbtx check
moonx scripts/release.mbtx verify VERSION
moonx scripts/release.mbtx dry-run VERSION SHA
moonx scripts/release.mbtx publish VERSION SHA --confirm-publish
```

- 前两条命令执行相同的本地检查并审查临时目录中的 ZIP 实包。
- `verify` 读取 Mooncakes 的实时版本列表与指定版本元数据，在全新的临时模块执行 `moon add pu-007/gaborsight-science@VERSION`。确认解析结果指向指定的注册表版本，然后将发布包自带的间距示例作为消费者代码运行，调用已安装的公开包。MoonBit 可复用源码缓存。
- `dry-run` 检查 ZIP 实包后向 Mooncakes 提交预检。脚本核对清单版本、干净工作树、预期 HEAD 和实时 `origin/main`、同 SHA 成功的 Science 主线 push 工作流、登录者及实时列表里的版本缺失。已发布版本（包括弃用版本）会阻止提交。HTTP 202 表示预检受理。
- `publish` 要求显式确认标志，完成同样的预检后复查 ZIP 校验和、HEAD 和实时 `origin/main`，发送一次正式请求。收到 HTTP 200 后才核对已发布包的校验和，并执行 `verify` 的安装检查。任一非零退出或异常响应立即停止。断网、状态不明或回查失败后，先用 `verify VERSION` 核实，再决定后续行动。脚本不会重发发布请求。读不到版本列表时，版本是否缺失仍未确认。

脚本收集认证和注册表命令输出，仅显示核验过的发布元数据和固定状态信息。Git 标签、GitHub Release、权限调整及 Lab 依赖更新属于独立操作。

### 首发证据

Mooncakes 上的 `pu-007/gaborsight-science@0.1.0` 于 2026-12-23 首发，对应 [`1c5ae7764b2d479d2c2916fbb76e544935b936f0`](https://github.com/pu-007/gaborsight-science/commit/1c5ae7764b2d479d2c2916fbb76e544935b936f0)，[同提交主线 push CI](https://github.com/pu-007/gaborsight-science/actions/runs/51251706664) 通过。`moonx scripts/release.mbtx verify 0.1.0` 确认注册表来源及 SHA-256 `3e3f28d787801c1f2297cbf00a82730370e8aa13855a20d00ccdf3d081c9b314`。临时消费者的公开示例输出四行，native 最大绝对误差 `7.4e-17` 度。此次安装核验覆盖新消费者中的间距换算。Lab 另有[隔离源码复验](../validation.md#lab-隔离源码复验)。

### 0.2.0 发布证据

`pu-007/gaborsight-science@0.2.0` 于 2026-12-29 01:38（北京时间，注册表 `created_at` 为 `2026-12-28T17:38:15Z`）发布，源提交为 [`f2a2544f77ebb99cfb21debd5b038f1bfaa41a6a`](https://github.com/pu-007/gaborsight-science/commit/f2a2544f77ebb99cfb21debd5b038f1bfaa41a6a)，[同提交主线 push CI](https://github.com/pu-007/gaborsight-science/actions/runs/52346547076) 通过。预检返回 HTTP 202

### 0.3.0 发布证据

`pu-007/gaborsight-science@0.3.0` 于 2026-12-29 01:54（北京时间，注册表 `created_at` 为 `2026-12-28T17:54:14Z`）发布，源提交为 [`af3f6548466c13a05e175d522f3a68bdeac87b43`](https://github.com/pu-007/gaborsight-science/commit/af3f6548466c13a05e175d522f3a68bdeac87b43)，[同提交主线 push CI](https://github.com/pu-007/gaborsight-science/actions/runs/52351510576) 通过。预检返回 HTTP 202，正式上传返回 HTTP 200，`moon view` 核对 SHA-256 `b2720daf8f7039d9089de9b42853895a8cc9546b0e77491ce6d83daa5cf19596`、MIT 与 173 个文件。此版本新增确定性几何阶梯会话、显式停止原因与阈值估计；四端各通过 116 项测试，发布脚本在临时消费者中安装并运行间距示例。，正式上传返回 HTTP 200；`moon view` 报告 SHA-256 `303d302d0f223dbb4fcb281a8a37b4fec3660b8e5371053ef3f9a33703cde689`、MIT 和 166 个文件。本版新增多目标布局与 `ContrastPair`。发布脚本在临时消费者中安装并运行间距示例（四行，最大绝对误差 `7.4e-17` 度）。

### 0.4.0 发布证据

`pu-007/gaborsight-science@0.4.0` 于 2026-12-29 12:19（北京时间，注册表 `created_at` 为 `2026-12-29T04:19:32Z`）发布，源提交为 [`b7f30bc2f9174d14f38c116fab7249360beae834`](https://github.com/pu-007/gaborsight-science/commit/b7f30bc2f9174d14f38c116fab7249360beae834)，[同提交主线 push CI](https://github.com/pu-007/gaborsight-science/actions/runs/52447443974) 通过。预检返回 HTTP 202，正式上传返回 HTTP 200，`moon view` 核对 SHA-256 `f4b89570c5fea6a2f45fb04edc95724c27c3df6e3f1f67155501f0470b0404f6`、MIT 与 191 个文件。此版本新增 `crowding` 5×5 Tumbling E 阵列包与 `moving_gabor` 三 Gabor 方向包，包含受检布局、渲染器、可运行示例与独立 Python 参考；四端各通过 126 项测试，发布脚本用独立参考核对两个新示例并在临时消费者中安装包。

### 0.5.0 发布证据

`pu-007/gaborsight-science@0.5.0` 于 2026-12-29 14:09（北京时间，注册表 `created_at` 为 `2026-12-29T06:09:23Z`）发布，源提交为 [`542278472aa2fcfddd4bd92305ab70de95037bfb`](https://github.com/pu-007/gaborsight-science/commit/542278472aa2fcfddd4bd92305ab70de95037bfb)，[同提交主线 push CI](https://github.com/pu-007/gaborsight-science/actions/runs/52461557658) 通过。预检返回 HTTP 202，正式上传返回 HTTP 200，`moon view` 核对 SHA-256 `44739b47b25f5a021ca83d9e1c8a21d313e17820ea76297964e2ee13eadfa869`、MIT 与 205 个文件。此版本新增线性阶梯步长域（`StepDomain::Linear` 正加性步长）、确定性模拟观察者与会话模拟（`observer`）以及确定性 Weibull 似然拟合（`fit`），附可运行 `examples/psychometric` 与独立 Python 参考；四端各通过 134 项测试，发布脚本用独立参考核对阶梯会话与心理测量示例，验证 22 个形式化证明目标，并在临时消费者中安装包。

### 0.6.0 发布证据

[发布源 README 第 11 行](https://github.com/pu-007/gaborsight-science/blob/9687f4c82bc9e3dfa822293c0aaa899fa19de201/README.md#L11) 在打包时仍指向 `0.5.0`。安装指引在发布后的 [14b5a68](https://github.com/pu-007/gaborsight-science/commit/14b5a68033bdd9eaa85b5d14ef9ef6cadb8faf5c) 才更新。`0.6.0` 已导出 `contrast_sensitivity`，阈值 0.5 返回 2。`0.5.0` 编译同一调用报 `E4021`。

`pu-007/gaborsight-science@0.6.0` 于 2026-12-30 11:27（北京时间，注册表 `created_at` 为 `2026-12-30T03:27:32Z`）发布，源提交为 [`9687f4c82bc9e3dfa822293c0aaa899fa19de201`](https://github.com/pu-007/gaborsight-science/commit/9687f4c82bc9e3dfa822293c0aaa899fa19de201)，[同提交主线 push CI](https://github.com/pu-007/gaborsight-science/actions/runs/52651553376) 通过。预检返回 HTTP 202，正式上传返回 HTTP 200，`moon view` 核对 SHA-256 `3d93a390fec88943ae62afce25046cdbdcfb6a5d40a143d06a079dd14ca64ffc`、MIT、362 个文件与 961,355 字节。此版本新增 `photometry.contrast_sensitivity`、双语教程与验证文档、帧/内存基准和独立消费者示例；四端各通过 139 项测试，核对 22 个形式化证明目标、独立帧/示例参考与两个项目自带消费者；`moonx scripts/release.mbtx verify 0.6.0` 在临时消费者中安装注册表包并运行间距示例（最大绝对误差 `7.4e-17` 度）。不可发布的 `consumers/` 示例不进入归档。

### 0.6.1 发布证据

[Mooncakes 0.6.1](https://mooncakes.io/docs/pu-007/gaborsight-science@0.6.1) 于 2026-12-31 11:53:55（北京时间）发布。[发布源](https://github.com/pu-007/gaborsight-science/releases/tag/v0.6.1) 为 `248ecf95255b91c4d6a0b6ed0cbfb8f075c48acf`，[主线 CI](https://github.com/pu-007/gaborsight-science/actions/runs/52894801362) 通过。预检 HTTP 202，正式上传 HTTP 200。MIT 归档共 364 个文件、1,012,115 字节，SHA-256 为 `d6a63f908ab72ed85bbd9bf7fa32321c81e66c66c8a26d11174b011db6d270ed`。解包文件逐项匹配发布源。独立安装的首页示例输出 2，[消费者](independent-consumers.md)通过 7/7 和 6/6。

用 `moon test scripts/release.mbtx --deny-warn` 复现离线回归。样本覆盖错误参数和缺确认、已发或已弃用版本、注册表不可读、预检失败、正式响应 HTTP 202、响应含糊，以及从预检到 HTTP 200 和回查的顺序。测试使用内存响应，不访问端点或凭据；真实预检与发布由已授权发布操作单独验证。
