# 怎样读 Tumbling E 视标掩码

[简体中文首页](../../../README.zh-CN.md) · [用户指南](../user-guide.md) · [English](../../tutorials/tumbling-e-mask.md) · [包详细说明](../../../tumbling_e/README.md)

`pu-007/gaborsight-science/tumbling_e` 提供 1/5 笔画与空隙宽度的 5×5 二值参考掩码。`Opening` 表示两条白色空隙通向的边：`Right`、`Down`、`Left`、`Up`。

![四个 E 掩码依次向右、下、左、上开口](../../images/tumbling-e.webp)

*[四向掩码示例](../../../examples/tumbling_e/main.mbt)按顺时针顺序输出 `Right`、`Down`、`Left`、`Up`（来源提交 `11faeaf`，每格放大为 64×64 像素并加一格白边）。看两条空隙通向哪一边即可读出朝向；每个方向的笔画都占 25 格中的 17 格。[下载原尺寸无损图（1792×448 像素，WebP）](../../images/tumbling-e.webp)*

[重建四向掩码](../../gallery.md)

## 坐标约定与查询

行号与列号从左上角 0 开始（行向下递增，列向右递增）：

```text
Right 11111 10000 11111 10000 11111
Down  11111 10101 10101 10101 10101
Left  11111 00001 11111 00001 11111
Up    10101 10101 10101 10101 11111
```

- 对 `Opening::Right`，`foreground(row=1, column=0)` 返回 `true`（左侧主干），而同行最右侧 `foreground(row=1, column=4)` 返回 `false`（上方开口空隙）。
- `Opening::clockwise()` 将开口顺时针旋转 90°（`Right → Down → Left → Up → Right`），格点 `(row, column)` 映射至 `(column, 4 − row)`。
- 每格边长由 `pixels_per_cell` 指定（默认 `1`，合法范围 `1..=429496729`），像素中心 `(column + 0.5, row + 0.5)` 永不落在格边上。

## 复核与边界

在仓库根目录运行：

```bash
set -o pipefail
moon test tumbling_e --target all --deny-warn
moon run examples/tumbling_e | python3 validation/tumbling_e.py
```

本包仅覆盖二值几何。非整数缩放、抗锯齿、字体渲染与多视标拥挤阵列不在本包范围内（拥挤阵列见 [crowding 包](../../../crowding/README.md)）。
