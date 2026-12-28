# GaborSight Science 维护约定

先读 README、docs/methods.md、docs/design.md 与 docs/validation.md。实现状态以源码、测试和已提交的 `.mbti` 为准。不要依赖父目录、其他 Git 仓库、DOM、数据库或 UI 框架才能构建本库。

- 包配置写在 `moon.pkg`。对外函数和方法显式 `pub`，不透明类型使用 MoonBit 的抽象类型声明。声明用 `///|`，注明单位、方向、取值域、错误、状态变化。只引入实际使用的依赖。
- 同一数字不能隐式兼作 λ、σ、度和像素。用检查过的构造或转换，拒绝非有限值、非法范围和静默剪裁。定义变更同时更新科学文档、实例和回归。
- 算法不读取环境时钟、全局随机数和平台存储。无效事件要能审计。数值夹具注明来源、独立推导和容差。旧实现只供比对。不要提交真实参与者记录或未授权资产。
- 运行 `moon fmt`、`moon fmt --check`、`moon check --deny-warn`、`moon build`、`moon test --deny-warn`、`moon test --target js --deny-warn`、`moon run examples/spacing`、`moon info`。逐项审阅接口差异，补充破坏性变更说明。发布操作走下文固定入口。

## 开发与交接

开发阶段每仓同一时间只有一位作者写入。先查重，核对工作目录、Git 根、远端、分支和工作树状态。从最新 `origin/main` 建独立工作树，不沿用旧分支。先报范围、完整基线 SHA 和失败样本。

按[维护手册](docs/maintenance.md)验收后再查远端。若主线前进，先核对差异，安全接续后重测。只用 `git push origin HEAD:main` 普通快进，不建 PR、不等合并。核实远端 SHA 和该 SHA 的主线 CI，把固定提交交 `gs-lead` 安排独立工程与视觉复核。修复用追加提交并重测。禁止强推、绕过保护、改权限、合并 PR、删分支或改写历史。发布另行授权。

面向读者的文档（`README.md` 与 `docs/`）默认英文，首屏提供“简体中文”切换，中文页（`README.zh-CN.md`、`docs/zh-CN/`）可返回对应英文章节；保留 `README.en.md` 兼容入口。文档按 Quickstart、User Guide、API Reference、Examples Gallery、Methods & Validation 五类任务组织，每个例子只维护一个可运行来源。文档由原作者撰写与更新。需要润色时，由 `gs-lead` 按 [Workspace 写作指南](https://github.com/pu-007/gaborsight-workspace/blob/main/docs/agents/writing.md)直接分派临时 Orca worker（简体中文用 `qu-ai-wei`），原作者核对命令、版本和结论后写回。仅用合成数据，示意图优先矢量，精确像素图保留原始缓冲与无损图，图像离屏生成。

## Mooncakes 发布

在仓库根目录使用 `moonx scripts/release.mbtx`。无参或 `check` 执行本地门禁、打包并校验实包。`verify VERSION` 只读查询并在临时消费者中安装准确版本。`dry-run VERSION SHA` 会把包提交 Mooncakes 预检，`publish VERSION SHA --confirm-publish` 会在预检后正式发布。后两项须先获得维护者对操作、版本和完整 SHA 的授权。

模块固定为 `pu-007/gaborsight-science`。提交远端预检前核对 `moon.mod`、`pu-007` 登录者、干净 HEAD、实时 `origin/main`、同 SHA 的成功主线 push CI 及版本未发布。HTTP 202 表示预检受理。正式请求须返回 HTTP 200，再只读回查与安装。命令失败、读取失败或响应不明立即停止，用 `verify VERSION` 查证，禁止自动重发。离线回归用 `moon test scripts/release.mbtx --deny-warn`。首发证据和操作说明见[维护手册](docs/maintenance.md#mooncakes-release)。

## MoonBit 原生开发路径

基线 `moon 0.1.20261218` / `moonc v1.0.0-rc3`。在本仓根运行 `moon version --all`、`moon tree`，再读 `moon.mod`、目标 `moon.pkg` 和最近的 `pkg.generated.mbti`。当前零外部依赖。怀疑 API 变更时先询问编译器。

```sh
moon ide outline staircase
moon ide doc 'Double::is_finite' --no-registry
moon ide peek-def 'Spacing::degrees' --json
moon ide find-references 'Spacing::degrees' --json
moon ide analyze
moon test staircase --filter '*miss*' --deny-warn
moon explain --diagnostic 0025
```

- 先写能失败的科学算例，再改实现。`*_test.mbt` 从包外调用公开符号，`*_wbtest.mbt` 仅用于私有细节。根包名带连字符，本包黑盒测试在 `moon.pkg` 的 `for "test"` 显式使用别名 `@science`。交互文档示例写在 `///` 的 `mbt check` 代码块或包内 `.mbt.md`，随普通测试运行。
- 同包文件共享命名空间。函数和变量用小写蛇形名，方法写成 `Type::method`。用枚举表达互斥状态和单位。`pub(all)` 会向调用方开放构造，仅在允许外部构造时使用。需保证不变量的类型通过受检构造函数创建。`raise` 保留错误原因，`Option` 表示合理缺失。
- `moon ide hover --loc 文件:行:列` 用 1 起始位置。重命名先预览 `moon ide rename 旧名 新名 --loc 文件:行`，核对测试与下游调用后才用 `--apply`。禁止用全局替换重写公共 API。`moon ide analyze` 统计当前模块的用法，不能推断外部无人使用。
- 算法变更还要跑 `moon check --target all --deny-warn`、`moon test --target all --deny-warn`、`moon info --target all` 和 `moon coverage analyze`。当前稳定版 all 覆盖 native、js、wasm、wasm-gc。覆盖率不能代替独立参考。`moon test --update` 只用于已确认的快照变化，人工审阅差异。
- `moon info` 生成的 `.mbti` 纳入版本控制，禁止手改。数值变更报告后端、容差和失败反例。需要一次性自动化时用 `moonx path/to/task.mbtx`，优先查 `moon ide doc '@process'`。参考 [官方技能](https://github.com/moonbitlang/skills) 和 [语言文档](https://docs.moonbitlang.com/)。

## 证据与官方技能

[文档目录](docs/README.md) → [组合式边界](docs/composition.md) → [可执行证明](docs/proof.md) → [验收顺序](docs/maintenance.md)。先选最小包。新算法不能要求训练用户、设备或宿主时钟。修改间距要重跑 Python 有理数对照。修改阶梯或单帧索引要检查 `.mbtp`、运行 `moonx validation/prove.mbtx`，确认两包本次均有有效目标且无失败，数学整数与机器整数分别记录。刺激变更需保留原始像素、误差、截面和实际查看过的图，审查人标出图上位置、异常与未验证条件。

[官方技能库](https://github.com/moonbitlang/skills/tree/964304f806ba0892f2df26bfa41259e1e8116ce4/skills) 中，优先用 `moonbit-orientation` 核对版本，`moonbit-agent-guide` 写包与脚本，`moonbit-spec-test-development`、`moonbit-extract-spec-test` 明确规范和反例，`moonbit-proof` 编写契约，`moonbit-refactoring` 做符号重构。`moonbit-c-binding` 只用于单独评估原生绑定。技能缺失时使用上列原生命令与本仓测试。当前工具链不接受旧 JSON 清单模板。

交付时附对应 SHA、改动前的失败输入、命令与真实输出、容差、未验证范围。独立复核者须能从文档重新得到结果。已发布接口的行为变化应更新变更记录，禁止自动删除旧基线或重写公开历史。
