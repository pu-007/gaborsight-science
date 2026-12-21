# 快速上手

[简体中文首页](../../README.zh-CN.md) · [文档索引](README.md) · [English](../quickstart.md) · [下一节：用户指南 →](user-guide.md)

本页带你从干净源码环境跑通工具链检查、全后端测试和第一张经独立参考核对的 Gabor 灰度帧。

## 1. 依赖与验证版本

- [MoonBit](https://www.moonbitlang.com/download)（验证版本：`moon 0.1.20261207`、`moonc v1.0.0-rc2`）
- C 编译器（用于 `--target native`）与 Node.js（用于 `--target js`）
- Python 3.10+ 标准库（用于独立数值复核）
- 可选：Linux 下的 Z3 `4.15.4`（`z3-solver==4.15.4.0`）用于形式化证明；仅在需要重新导出栅格诊断 PNG 时才需要 `numpy`、`matplotlib` 与 `Pillow`

源码版本为 `0.1.0`。请用 Git 和 Bash 按下列步骤复现。

## 2. 克隆并在仓库根目录检查

克隆到新目录后，进入包含 `moon.mod` 的仓库根目录执行检查。

```bash
git clone https://github.com/pu-007/gaborsight-science.git
cd gaborsight-science
moon version --all
moon check --target all --deny-warn
moon test --target all --deny-warn
```

`native`、`js`、`wasm`、`wasm-gc` 四个后端共用同一套黑盒测试与 `.mbt.md` 可执行文档测试。

## 3. 生成并核对第一帧

```bash
set -o pipefail
moon run examples/generate_stimulus --target native | python3 validation/frame.py
```

### 预期输出

验证脚本会逐点核对全部七个合成场景（`center`、`flat`、`dither`、`near_half`、`rank_tie`、`small`、`oblique`），末行应为：

```text
Exact gray8 matches: 42461
```

在第一个场景 `center`（5×5 缓冲像素帧，2 cpd Gabor，方向 0°，相位 0°，名义对比度 `0.4`，线性背景 `0.5`，`Nearest` 量化）中：

- 中心像素位于零基第 2 行、第 2 列，按行优先索引为 `2 × 5 + 2 = 12`。
- 该点相对线性光为 `0.5 × (1 + 0.4) = 0.7`。
- 经一次 sRGB 编码得 `~0.854306`，再就近量化为 8 位灰度码 **`218`**。
- 平场背景（`contrast = 0`，线性光 `0.5`）经一次 sRGB 编码得 `~0.735357`，就近量化为 **`188`**；直接缩放线性光 `round(255 × 0.5)` 则为 `128`，二者不可混用。

![灰色背景中央偏右的斜向 Gabor 斑块，使用 Bayer4 量化](../../frame/images/oblique.webp)

*`oblique` 场景实际输出的 8 位 `gray8` 帧（240×176 缓冲像素，`Bayer4`）。[原尺寸无损 WebP](../../frame/images/oblique.webp) · [诊断图与截面](../../frame/README.mbt.md)*

要保存原始字节和无损图，在独立 Python 环境中安装绘图库，运行以下命令。`oblique.gray8` 应有 42,240 字节，`oblique.png` 是同一帧，`diagnostics.png` 包含第 81 行（从 0 数）的截面。

```bash
python3 -m pip install Pillow numpy matplotlib
out=$(mktemp -d)
moon run examples/generate_stimulus --target native |
  python3 validation/frame.py --images "$out"
ls -l "$out"
```

## 4. 核对间距单位与其他示例

```bash
moon run examples/spacing
moon run examples/geometry
```

`examples/spacing` 第二行应输出：

```text
3 wavelengths at 6 cpd = 0.5 deg
```

若在 `σ = 0.7°` 时误把 3 个波长（`3λ = 0.5°`）当成 3 倍高斯标准差（`3σ = 2.1°`），中心距会被放大 4.2 倍。

## 下一步

- 在[用户指南](user-guide.md)中用一个实验贯通显示几何、光度、量化与阶梯规则。
- 在[API 参考](api-reference.md)中查阅各独立包的精确签名与错误类型。
- 在[示例与图版](examples.md)中运行全部示例并重建科学图版。
