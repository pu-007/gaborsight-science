# 线性光、sRGB 与 Michelson 对比度

只需导入 `pu-007/gaborsight-science/photometry`。`Srgb` 表示单通道归一化码值，`LinearLight` 表示相对线性光。两者都在 `[0,1]` 内，构造时拒绝非有限值和越界值。`.value` 只读。按[方法定义](../docs/methods.md)在线性域调制，再编码。

```mbt check
///|
test "从码值还原线性光" {
  let light = @photometry.Srgb::new(0.5).decode()
  assert_true((light.value - 0.21404114048223244).abs() <= 1.0e-15)
  let code = @photometry.LinearLight::new(0.5).encode()
  assert_true((code.value - 0.7353569830524495).abs() <= 1.0e-15)
}
```

`modulate` 对单个样本计算 `L0(1+Cg)`。名义对比度 `C` 取 `[0,1]`，带符号样本 `g` 取 `[-1,1]`。例如名义对比度为 1，若实际只采到 ±0.5，极值给出的 Michelson 对比度便只有 0.5。

```mbt check
///|
test "从采样极值计算对比度" {
  let background = @photometry.LinearLight::new(0.5)
  let minimum = background.modulate(contrast=1.0, sample=-0.5)
  let maximum = background.modulate(contrast=1.0, sample=0.5)
  assert_eq(@photometry.michelson(minimum~, maximum~), 0.5)
}
```

`michelson` 计算 `(maximum−minimum)/(maximum+minimum)`，极值反序和全黑分别抛出 `ReversedExtrema` 和 `ZeroDenominator`。`0.6.0` 起提供的接口 `contrast_sensitivity`（更早的 `0.5.0` 尚未导出）在检测对比度阈值 `C` 于 `(0,1]` 内时返回无量纲倒数对比度 `1/C`；非有限、非正或大于 1 的阈值抛出 `InvalidContrast`，极小阈值导致倒数溢出时抛出 `OutOfRange`。它只换算检测阈值，不把辨别任务的相对增量 Δ 直接当作对比度阈值。

```mbt check
///|
test "从检测阈值计算对比敏感度" {
  assert_eq(@photometry.contrast_sensitivity(threshold=0.5), 2.0)
  try @photometry.contrast_sensitivity(threshold=0.0) catch {
    InvalidContrast => ()
    _ => fail("wrong error")
  } noraise {
    _ => fail("accepted zero threshold")
  }
}
```

正码值解码或正调制结果下溢为零会抛出 `Underflow`。调制超过 1 抛出 `OutOfRange`，包括 `L0=0.75, C=g=1`。若浮点乘积 `L0·C·g` 接近剩余空间 `1−L0`，用二进制有效数和指数精确比较，避免舍入掩盖越界。以 `L0=0.75, g=1` 为例，`C=0.33333333333333337` 的精确结果超过 1 达 `2⁻⁵⁵`，直接用双精度计算却会得到 1。

## 调制下溢边界

令 `u = 2⁻¹⁰⁷⁴` 为 binary64 最小正数。用输入的精确二进制值计算 `L = L0(1+Cg)`，按最终一次舍入到最近值、中点取偶数的规则判定是否下溢。`L = 0` 返回黑色，`0 < L ≤ u/2` 抛出 `Underflow`，其中正好半格时偶数端为零。`u/2 < L ≤ 1` 返回正值。这项精确保证限于分类。普通正值的计算允许中间舍入，未保证每个结果都等于精确公式一次舍入的末位。

最小正因子为 `2⁻⁵³`，故只有 `0 < L0 ≤ 2⁻¹⁰²²` 且 `C ≥ 0.5, g ≤ −0.5` 时可能下溢。此时令 `L0 = n·u`，把 `C·|g|` 写成 `m/2ᵏ`，比较整数 `n(2ᵏ−m)` 和 `2ᵏ⁻¹` 即可。若精确值高于半格而分步舍入给出零，正确的最近值是 `u`。

在 `1999f17` 上先添加下列黑盒回归，再运行 `moon test photometry -f '*half-step*' --target all --deny-warn`。四端均复现两次误拒与一次漏报，修复后各 4/4 通过，含半格与真零测试。

| n | C | g | 精确的 L/u − 1/2 | 修复前 | 预期与修复后 |
|---:|---:|---:|---:|---|---|
| 1 | 0.49999999999999994 | −1 | 2⁻⁵⁴ | `Underflow` | `u` |
| 1 | 0.6666666666666666 | −0.75 | 2⁻⁵⁵ | `Underflow` | `u` |
| 193 | 0.9987029831387808 | −0.9987046632124352 | −365077790805/2⁹⁸ | `u` | `Underflow` |

## 独立复算

在仓库根用 MoonBit RC2、Python 3.10+ 和 Bash 运行。第一条管道故意把码值当成线性光，预期非零退出并报告 `abs error 0.285959 > 1E-15`。基线 `e91d2d3` 没有光度包。

```sh
set -o pipefail
printf 'decode 0.5 0.5\n' | python3 validation/photometry.py
moon test photometry --target all --deny-warn
for backend in native js wasm wasm-gc; do
  echo "$backend"
  moon run examples/photometry --target "$backend" | python3 validation/photometry.py || exit 1
done
```

[参考脚本](../validation/photometry.py)独立生成输入并逐行核对[示例](../examples/photometry/main.mbt)。按 binary64 输入与最接近阈值的 binary64 常量比较，等于阈值走线性段。每个方向各取 257 个等距点，另取阈值和左右相邻值。用 80 位十进制精度计算有理形式的系数与指数 `12/5`、`5/12`。标准常数使两段在接点略有差异，`0.04045` 解码再编码约为 `0.04044997040812201`。两个方向分别验算，黑盒测试另查往返值。

调制和极值用 `Fraction` 对输入的精确二进制值做有理运算。取 `n = 1, 2, 2¹⁰, 2³², 2⁵²`，分别移动 `C` 或 `|g|` 到半格对应的参数及其两侧邻值，另查乘积、真零和最小正规数的后继。先精确区分真零、正值、下溢与越界，再检查数值误差。真零、最小正数样本、白点与错误分类不设容差。

在归一化尺度上按绝对误差验收，避免零附近的相对误差失真。幂函数及其前后运算预留 `1e-15`，基础乘加与比值预留 `3e-16`，约为 1 处的 4.5 和 1.35 个双精度间距。每端 786 行。下表为本地四端各自的最大绝对误差和两类预期错误的匹配数。

| 后端 | 解码 260 | 编码 260 | 调制 86 | Michelson 152 | 越界 | 下溢 |
|---|---:|---:|---:|---:|---:|---:|
| native | 3.97558e-16 | 2.0534e-16 | 9.71445e-17 | 5.22458e-17 | 9/9 | 19/19 |
| js | 3.563e-16 | 2.0534e-16 | 9.71445e-17 | 5.22458e-17 | 9/9 | 19/19 |
| wasm | 3.97558e-16 | 2.0534e-16 | 9.71445e-17 | 5.22458e-17 | 9/9 | 19/19 |
| wasm-gc | 3.97558e-16 | 2.0534e-16 | 9.71445e-17 | 5.22458e-17 | 9/9 | 19/19 |

最大误差出现在解码 `0.90234375`（JS 为 `0.87109375`）、编码 `0.86328125`、调制 `(0.75, 0.3, −1)` 和极值 `(0.125, 0.9375)`。这些合成标量样本未覆盖所有浮点输入、多刺激叠加、像素量化、显示器响应或物理亮度校准。
