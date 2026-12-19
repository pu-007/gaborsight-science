# 8 位 sRGB 灰度量化

按[光度约定](../docs/methods.md)在线性光域完成调制，最后调用一次 `LinearLight::encode`。已有归一化 sRGB 值时用 `Srgb::new`，两种受检构造均拒绝非有限值和 [0,1] 以外的输入。包导入见[示例配置](../examples/quantization/moon.pkg)，下例使用默认包名。`gray8` 只接收 `Srgb`，不再编码，输出为 0 至 255 的 `Byte`。

```mbt check
///|
test {
  let s = @photometry.LinearLight::new(0.5).encode()
  assert_eq(@quantization.gray8(s, mode=Nearest).to_int(), 188)
  let half = @photometry.Srgb::new(0.5)
  assert_eq(@quantization.gray8(half, mode=Nearest).to_int(), 128)
  assert_eq(@quantization.gray8(half, mode=Bayer4(x=1, y=0)).to_int(), 127)
}
```

## 阈值和位置

令 `c = 255s`，单位为编码域的一个码级。输出 `floor(c)`，若小数部分 **大于或等于** 阈值则再加一。`Nearest` 的阈值为 1/2。`Bayer4` 使用下表中的秩 `r`，阈值为 `(2r+1)/32`。黑白端点在两种模式下始终为 0 和 255。

| y mod 4 ↓ / x mod 4 → | 0 | 1 | 2 | 3 |
|---|---|---|---|---|
| 0 | 0 | 8 | 2 | 10 |
| 1 | 12 | 4 | 14 | 6 |
| 2 | 3 | 11 | 1 | 9 |
| 3 | 15 | 7 | 13 | 5 |

整幅缓冲的左上角为 `(0,0)`，x 向右，y 向下，单位为像素索引，均为 0 至 2147483647 的整数。任一负值抛出保留两个输入的 `NegativePixel`。调用方校验实际宽高，裁块先加回左上角偏移。帧号、遍历顺序和刺激中心不参与计算。每个方向平移 4 像素结果相同。

就近误差上限为 1/2 级。抖动逐点误差上限为 31/32 级。对于**恒定输入**的完整 4×4 块，16 个阈值将进位数舍入到最接近 `16 × frac(c)` 的整数，故块均值的误差上限为 1/32 级。`s=0.5` 时 8 个格点为 127，另 8 个为 128。渐变或残块不适用此均值界。

## 如何处理浮点分界

以传入的 binary64 值代表的精确有理数为准。`s=fl(1/510)` 的精确积为 `1/2 − 2⁻⁵⁷`，直接用浮点乘法会得到 0.5，误报为 1。理想有理数 `1/510` 本身恰在分界上，才应输出 1。

[实现](gray8.mbt)取 `n = trunc(fl(255s))`，比较 `256s − (n + 阈值) ≥ s`，成立返回 `n+1`，否则返回 `n`。`256s` 与 `n + 阈值` 都能精确表示。靠近分界时减法两端在彼此的 1/2 至 2 倍内，由 Sterbenz 引理可知差值精确。更远时差值为负或至少为 `128s`，舍入不改变分类。若第一步乘法恰从整数下方舍入到整数，误差至多 `2⁻⁴⁶` 级，远小于上一个阈值距该整数的最小距离 1/32，此时直接返回该整数仍正确。`s=1` 时比较不成立，输出不会溢出。

## 独立复算和读图

在仓库根运行。数值部分仅需 Python 3.10+ 标准库，离屏 PNG 另需 Pillow 10.1+，本次使用 13.0.0。

```sh
set -o pipefail
out=$(mktemp -d)
moon run examples/quantization --target native | python3 validation/quantization.py --images "$out/visual"
moon run examples/quantization --target js | python3 validation/quantization.py
moon run examples/quantization --target wasm | python3 validation/quantization.py
moon run examples/quantization --target wasm-gc | python3 validation/quantization.py
```

[示例](../examples/quantization/main.mbt)的原始输出保存在 `visual/samples.txt`。前 13262 行依次记录来源、s、浮点积、就近值及按行展开的 16 个抖动值。覆盖线性光 0.5、256 个码级，以及 255 个相邻码级区间内各 17 个阈值的最近 binary64 值及其上下邻值。后两幅 129×24 合成场逐像素记录场名、x、y、s、浮点积、就近值和抖动值。`gray` 固定 s=7/16，`ramp` 使用 s=x/128。

[独立参考](../validation/quantization.py)用 80 位十进制核对线性光 0.5 的编码，沿用光度验证的绝对容差 10⁻¹⁵。用 2×2 种子递推秩，对实际 s 的精确分数做整数除法，同时逐步复算浮点比较，两项均要求整数零偏差。另计两种假设造成的分类差异，分别为先舍入乘积以及使用输入舍入前的理想比例。两侧邻值已是浮点数，理想比例取邻值本身。

原尺寸灰度 PNG 直接写入输出码，不再做传递函数转换，不嵌入设备配置。`-8x` 为最近邻放大。`-errors` 上下两栏分别显示就近和抖动的 `输出 − 255s`，色标从蓝色 −1 级经白色 0 到红色 +1 级。灰场首行前四格抖动应为 112、112、112、111，渐变的两端应无误差。以下两条人为注入分别将灰场采样右移一格和转置，均应退出 1，首个错误分别在 `(2,0)` 和 `(1,0)`。

```sh
python3 validation/quantization.py --inject shift < "$out/visual/samples.txt"
python3 validation/quantization.py --inject transpose < "$out/visual/samples.txt"
```

只验证合成码值。没有生成 Gabor 帧、测量设备亮度或评估临床效果。现有形式化证明只覆盖阶梯规则。
