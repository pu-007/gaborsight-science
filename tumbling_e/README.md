# 四向 Tumbling E 参考掩码

在 `moon.pkg` 中导入 `"pu-007/gaborsight-science/tumbling_e"`，用 `@tumbling_e.Right.foreground(row=1, column=0)` 查询右开口的左侧笔画。调用方需处理或传播 `MaskError`。见[可运行示例](../examples/tumbling_e/main.mbt)和[接口](pkg.generated.mbti)。

## 几何与采样

`Opening` 表示两个空隙通向的边。按[几何约定](../docs/composition.md)，5×5 正方形分成三个笔画带与两个空隙带，宽度各为边长的 1/5。开口对边用一格宽的主干封住两个空隙，因此前景共 `3×5 + 2 = 17` 格。下表每行从上到下列出五个水平截面，每个截面从左到右读，1 为笔画，0 为空隙。

```text
Right 11111 10000 11111 10000 11111
Down  11111 10101 10101 10101 10101
Left  11111 00001 11111 00001 11111
Up    10101 10101 10101 10101 11111
```

原点在左上角，列向右、行向下，从 0 编号。`foreground` 采样像素中心 `(column + 0.5, row + 0.5)`，单位为像素。每格边长 `k = pixels_per_cell` 默认为 1，限正整数且 `5k` 须可用 `Int32` 表示，超出 `1..=429496729` 抛 `InvalidScale`。随后检查行列均在 `[0, 5k)`，越界抛 `OutOfBounds`。格边缘位于 `k` 的整数倍，像素中心永远不在边缘，整除即可得到所在格。`clockwise()` 返回顺时针旋转 90° 的新方向，参考格 `(row, column)` 移至 `(column, 4 − row)`。

本包仅提供二值几何。非整数缩放、抗锯齿、字体、拥挤阵列、显示和计时均不在范围内。图像使用合成数据，无法据此推断设备表现、视力或临床结果。

## 在模块根目录复查

黑盒测试用四份独立格表对照 `k = 1, 2, 3, 8`，另查每一步旋转、四次复原、边界和比例上限。[Python 对照](../validation/tumbling_e.py)直接读取示例，按开口对边和三条笔画独立列出四份预期，要求每向 25 格、17 格前景。逐格绝对误差容限为 0，缺失、重复或错格均以非零码退出。仅对照需要 Python 3.10+，导出 PNG 另需 Pillow 9.1+。

```bash
set -o pipefail
moon test tumbling_e --target all --deny-warn
moon run examples/tumbling_e | python3 validation/tumbling_e.py
work=$(mktemp -d)
moon run examples/tumbling_e | python3 validation/tumbling_e.py --images "$work/images"
```

新目录内的 `masks.txt` 保存未缩放输出。每向一张 5×5 灰度 PNG 和一张最近邻放大 64 倍的 320×320 PNG。图名采用方向和可选的 `-64x` 后缀。8 位灰度前景 0、背景 255，无透明度、边距或平滑。核对主干所在边、两条空隙和正交截面，放大后各带宽 64 像素。

可故意把向左的开口标为向右，保持前景数不变。以下命令应退出 1，并报告 `Right row=1 column=0 expected 1, got 0`。

```bash
moon run examples/tumbling_e | sed 's/^Right .*/Right 11111 00001 11111 00001 11111/' | python3 validation/tumbling_e.py
```
