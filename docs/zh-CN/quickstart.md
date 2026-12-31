# 快速上手

[简体中文首页](../../README.zh-CN.md) · [文档索引](README.md) · [English](../quickstart.md) · [下一节：用户指南 →](user-guide.md)

本页带你从干净源码环境跑通工具链检查、全后端测试和第一张经独立参考核对的 Gabor 灰度帧。

## 1. 依赖与验证版本

- [MoonBit](https://www.moonbitlang.com/download)（验证版本：`moon 0.1.20261218`、`moonc v1.0.0-rc3`）
- C 编译器（用于 `--target native`；Windows 上须为 MSVC 工具链，见下文 Windows 原生构建）与 Node.js（用于 `--target js`）
- Python 3.10+ 标准库（用于独立数值复核）
- 可选：Linux 下的 Z3 `4.15.4`（`z3-solver==4.15.4.0`）用于形式化证明；仅在需要重新导出栅格诊断 PNG 时才需要 `numpy`、`matplotlib` 与 `Pillow`

第 2 节从源码运行，需要 Git 和 Bash。在独立模块中安装 [Mooncakes 0.6.1](https://mooncakes.io/docs/pu-007/gaborsight-science@0.6.1) 可执行以下命令。

```sh
moon add pu-007/gaborsight-science@0.6.1
```

`0.6.0` 也可运行[首页示例](../../README.zh-CN.md#安装与第一个结果)。该版首次提供 `photometry.contrast_sensitivity`，阈值 0.5 返回 2。用 `0.5.0` 编译同一调用会报 `E4021`。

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

### Windows 原生构建

Windows 的 `native` 后端需要 MSVC 工具链（Visual Studio Build Tools，含 `cl.exe`、`link.exe` 与 Windows SDK）。仅安装 MinGW `gcc` 或 LLVM `clang` 不够：未载入 MSVC 环境时 `moon run --target native` 会报 `Currently only MSVC is supported on Windows`。请在 Developer Command Prompt 中运行，或先在同一 `cmd` 里执行 `call "<Visual Studio>\VC\Auxiliary\Build\vcvars64.bat"`，并确认 `where cl.exe` 与 `where link.exe` 能解析：

```bat
moon build --target native
moon test --target native --deny-warn
```

JavaScript、Wasm 与 Wasm GC 不需要 MSVC（`moon test --target js --deny-warn`）。2026-12-30 在 Visual Studio Build Tools 2026 `18.13.2`、MSVC `14.52.37025`（x64）与 Windows SDK `10.0.26100.0` 上复跑：`moon fmt --check`、`moon check --deny-warn`、`moon build --target native`、`moon test --target native --deny-warn` 通过（139 项）；`examples/generate_stimulus` 对 42,461 字节帧参考通过，`examples/spacing` 打印四个预期结果。2026-12-29 的 Windows 记录还检查了全部示例的独立 Python 复核流水线（`frame`、`geometry`、`gabor`、`photometry`、`quantization`、`spacing`、`tumbling_e`、`two_interval`、`contrast_pair`、`triplet`、`crowding`、`moving_gabor`、`staircase_session`、`psychometric`、`benchmark`）。`moon prove` 在当前 Windows 工具链上停在 harness 异常 `Unix.Unix_error(Unix.EINVAL, "mkdir", "\\\\?")`，尚未尝试任何目标，因此形式化证明仍在 Linux/WSL 上运行（`z3-solver==4.15.4.0`）。macOS 在本项目中尚未验证，不作通过声明。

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

要查看原始输出，把上面命令中的 `| python3` 换成 `| tee frame.txt | python3`。在 `frame.txt` 的前两个场景 `center` 和 `flat` 下，分别找到以 `2 2` 开头的行。五列依次为行号、列号、相对线性光值、sRGB 编码值和 8 位灰度码。

[帧示例](../../examples/generate_stimulus/main.mbt)中，这两帧各有 5×5 个缓冲像素。载频均为每度 2 个周期（2 cpd），方向和相位均为 0°，σu = 0.25°，σv = 0.5°，背景线性光值为 0.5，采用 `Nearest` 量化。`center` 的名义对比度为 0.4，`flat` 为 0。

- 中心像素位于零基第 2 行、第 2 列，按行优先索引为 `2 × 5 + 2 = 12`。
- `center` 在该点的相对线性光为 `0.5 × (1 + 0.4) = 0.7`。
- 经一次 sRGB 编码得 `~0.854306`，再就近量化为 8 位灰度码 **`218`**。
- 平场背景（`contrast = 0`，线性光 `0.5`）经一次 sRGB 编码得 `~0.735357`，就近量化为 **`188`**；直接缩放线性光 `round(255 × 0.5)` 则为 `128`，二者不可混用。

![灰色背景中央偏右的斜向 Gabor 斑块，使用 Bayer4 量化](../../frame/images/oblique.webp)

*图中是[原生示例 `1a518e6`](https://github.com/pu-007/gaborsight-science/blob/1a518e6f68e2abc4984459f72b05a9c89c8a3273/examples/generate_stimulus/main.mbt)的第七个场景 `oblique`。这帧有 240×176 个缓冲像素，载频为 4.5 cpd，载波方向为 33°，相位为 57°，σu = 0.24°，σv = 0.33°，对比度为 0.82。经 `Bayer4` 抖动，背景有 187 和 188 两种灰度码。[原尺寸无损 WebP](../../frame/images/oblique.webp) · [诊断图与截面](../../frame/README.mbt.md#从斜纹读出方向和截面)*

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

- 按[用户指南](user-guide.md)从显示几何和局部帧走到单题计划与内存应答提交。
- 在[API 参考](api-reference.md)中查阅各独立包的精确签名与错误类型。
- 在[示例与图版](examples.md)中运行全部示例并重建科学图版。
