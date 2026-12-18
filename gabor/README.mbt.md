# Gabor 角坐标采样

按[方法定义](../docs/methods.md)对单个刺激求相对线性光。导入 `pu-007/gaborsight-science/gabor` 和 `pu-007/gaborsight-science/photometry`。`Gabor::new` 检查固定参数，`sample` 只读，可反复调用。

```mbt check
///|
test "2 cpd 的中心和四分之一周期" {
  let patch = @gabor.Gabor::new(
    frequency_cpd=2,
    sigma_u_deg=0.5,
    sigma_v_deg=0.25,
    direction_deg=0,
    phase_deg=0,
    background=@photometry.LinearLight::new(0.5),
    contrast=0.4,
  )
  assert_eq(patch.sample(x_deg=0, y_deg=0).value, 0.7)
  assert_eq(patch.sample(x_deg=0.125, y_deg=0).value, 0.5)
}
```

## 单位与边界

以刺激中心为原点，有限偏移 `x_deg` 向右、`y_deg` 向上。空间频率向量从 +x 逆时针转 θ，垂直于条纹。`direction_deg` 给出 θ，`phase_deg` 给出相加的余弦相位 φ。两角为有限度数，按 360° 周期处理，三角函数用弧度。正有限载频 f 用 cycles/degree。沿频率向量和条纹方向的高斯标准差 σu 和 σv 分别用正有限度数指定。

```text
u = x cos θ + y sin θ        v = y cos θ − x sin θ
g = exp(−((u/σu)² + (v/σv)²)/2) cos(2πfu + φ)
L = L0 (1 + Cg)
```

- 传入受检的 `LinearLight` 背景 L0。名义 Michelson 对比度 C 和输出 L 均在 `[0,1]` 内。用 [LinearLight::modulate](../photometry/contrast.mbt) 在构造时以零样本检查 C，采样时按实际 g 调制。`Photometry` 保留 `InvalidContrast`、`OutOfRange` 和 `Underflow` 等原因，不做裁剪。零对比度先检查位置，随后直接返回背景。
- 非法几何参数分别返回 `InvalidFrequency`、`InvalidSigmaU`、`InvalidSigmaV`、`InvalidDirection`、`InvalidPhase` 或 `InvalidPosition`。角度余量转弧度、投影乘积、周期数或包络与载波之积出现非有限值或非零乘积舍入到零时返回 `Unrepresentable`。归一化半径平方非有限、正包络下溢为零也拒绝。极小归一化偏移的平方可能舍入为零，此时指数因子可舍入到 1。
- 计算出的 `|fu| ≥ 2⁵¹` 周期时，binary64 间距至少半周期，无法分辨四分之一周期，返回 `Unrepresentable`。较小的值仍可能因大数相消或周期数舍入产生相位误差。光度检查针对已求得的浮点 g，未保证任意实数相位附近的越界分类或极小波谷的相对精度。

## 反例与判据

基线 `056a628` 尚无此包。先加声明和黑盒测试，`moon test gabor -f '*oblique*' --deny-warn` 报三处 `0068` 未实现。上例中 `g(0,0)=1`，沿 x 移动 `1/(4f)=0.125°` 时载波为零。正交用例将同一位移转到 y。取 θ=30°、φ=60° 时，在 `(0.125°,0.25°)` 有 `u=(√3+2)/16`、`v=(2√3−1)/16` 度，得到 `L≈0.4006050608388131`。

开发初版直接把空间偏移加到相位，`L0=1, C=0.4, f=2, θ=0°, φ=90°, x=−1e−20°, y=0°` 时四端都漏报越界。`90−720·10⁻²⁰` 舍入为 90，但余弦应为正。分别拆出两项的整四分之一周期再合并余量，保留这个符号和精确的正交零点。用 `moon test gabor -f '*tiny positive*' --target all --deny-warn` 回归，四端各从 0/1 变为 1/1。

[示例](../examples/gabor/main.mbt)生成四张 129×129 合成网格。每格中心相距 `1/64°`。行列从 0 起，`x=(列−64)/64`、`y=(64−行)/64` 度，左上中心 `(−1°,1°)`，向下行号增大。沿用上例的背景、载频和包络。`x`、`y` 两图用 0°、90° 方向和零相位，`oblique` 用 30° 方向和 60° 相位，`flat` 仅把斜向的 C 改为 0。

[Python 参考](../validation/gabor.py)按既定顺序独立生成坐标，用 `z=(x+iy)exp(−iθ)`、角度的根式值及复指数计算 `0.5 + 0.5 C Re[exp(iφ) exp(−2 Re(z)² − 8 Im(z)² + 4πi Re(z))]`。逐行核对字段、有限性、范围和绝对误差，缺漏或多行也失败。先定线性光绝对容差 `1e−13`。网格中 `|u|,|v|≤√2`，相位幅值小于 19 弧度，高斯指数绝对值不超过 20，给双精度投影、乘加、三角与指数函数以及独立参考的舍入留出数十倍 `20 × 2⁻⁵²` 的余量。零对比度要求精确相等。此预算只适用于这些合成样本。

## 从本提交重建

在新检出的 Science 根目录用 Bash 执行。数值检查只依赖 Python 标准库，去掉 `--images` 参数即可独立运行。图表环境为 Python 3.14.10、NumPy 2.5.5、Matplotlib 3.11.2、Pillow 13.0.0。工具链为 moon 0.1.20261207、moonc v1.0.0-rc2、Node.js 26.15.0。

```sh
set -eo pipefail
unset DISPLAY WAYLAND_DISPLAY WAYLAND_SOCKET PWDEBUG BROWSER CHROMIUM_PATH
out=$(mktemp -d)
export MPLBACKEND=Agg MPLCONFIGDIR="$out/mpl"
python3 -m venv "$out/env"
"$out/env/bin/python" -m pip install numpy==2.5.5 matplotlib==3.11.2 Pillow==13.0.0
git rev-parse HEAD | tee "$out/commit.txt"
moon version --all
moon test gabor --target all --deny-warn
for backend in native js wasm wasm-gc; do
  moon run examples/gabor --target "$backend" |
    "$out/env/bin/python" validation/gabor.py --images "$out/$backend" |
    tee "$out/$backend.log"
done
echo "$out"
```

每端 `samples.txt` 保存原始线性浮点值及角坐标，`parameters.json` 保存参数与版本。各图 `.npz` 保存坐标、MoonBit 计算值、参考、绝对误差及完整频谱。原尺寸 PNG 仅用于查看，直接把线性值乘 255 按就近舍入、中点取偶数转换到 8 位灰度，未编码 sRGB。`diagnostics.png` 从左到右为线性灰度、中心行与列截面、频谱和绝对误差。频谱先减背景、翻转行使正 y 向上，取二维 FFT 幅值除以 129²，频率步长 `64/129 cpd`，展示 ±5 cpd。误差色标读数需乘 `10⁻¹⁶`，不含 PNG 舍入。零对比度图单独保存。

| 后端 | 样本 | 最大绝对误差 | 首个最大处 (x°, y°) | 计算值 / 参考值 |
|---|---:|---:|---|---|
| native | 66564 | 2.220446e−16 | oblique (0.34375, 0.46875) | 0.5088103138463533 / 0.5088103138463536 |
| js | 66564 | 2.220446e−16 | 同上 | 同上 |
| wasm | 66564 | 2.220446e−16 | 同上 | 同上 |
| wasm-gc | 66564 | 2.220446e−16 | 同上 | 同上 |

四端各有 16641 个零对比度点精确返回 0.5。图中正交两组中心都是亮峰，斜向截面最亮处向负偏移移动，频谱双峰在第一和第三象限。有限窗口使边缘仍有调制。未验证屏幕换算、实机 Nyquist 条件、物理亮度、帧量化、训练效果或 Lab 接入。

用以下命令单点注入 y 反号、相位反号、方向和相位互换的错误值，三次均应退出 1，绝对误差约 0.17123、0.05369、0.00835。这是验证器负对照，与初版白点缺陷分开记录。

```sh
for wrong in 0.5718328341796122 0.4542910020522483 0.3922565933854246; do
  if sed "s/^oblique 0.125 0.25 .*/oblique 0.125 0.25 $wrong/" "$out/native/samples.txt" |
    python3 validation/gabor.py; then exit 1; fi
done
```
