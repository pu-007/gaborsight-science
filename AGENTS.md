# GaborSight Science 维护约定

先读 README、docs/methods.md、docs/design.md 与 docs/validation.md。实现状态以源码、测试和已提交的 `.mbti` 为准。不要依赖父目录、其他 Git 仓库、DOM、数据库或 UI 框架才能构建本库。

- 包配置写在 `moon.pkg`。对外接口显式 `pub`，声明用 `///|`，注明单位、方向、取值域、错误、状态变化。只引入实际使用的依赖。
- 同一数字不能隐式兼作 λ、σ、度和像素。用检查过的构造或转换，拒绝非有限值、非法范围和静默剪裁。定义变更同时更新科学文档、实例和回归。
- 算法不读取环境时钟、全局随机数和平台存储。无效事件要能审计。数值夹具注明来源、独立推导和容差。旧实现只供比对。不要提交真实参与者记录或未授权资产。
- 运行 `moon fmt`、`moon fmt --check`、`moon check --deny-warn`、`moon build`、`moon test --deny-warn`、`moon test --target js --deny-warn`、`moon run examples/spacing`、`moon info`。逐项审阅接口差异，补充破坏性变更说明。发布另行核对包名、版本、许可证、内容和 `moon publish --dry-run`。
