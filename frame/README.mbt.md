# 从单个 Gabor 到灰度缓冲

[English user guide](../docs/user-guide.md#5-rendering-a-single-target-grayscale-frame) · [简体中文用户指南](../docs/zh-CN/user-guide.md#5-生成单目标灰度帧)

![灰色背景上，明暗条纹从左上斜向右下，包络中心在画面中心的右上方。](images/oblique.webp)

**图 1 · [打开 240×176 原尺寸帧](images/oblique.webp)**。这是 `oblique` 场景实际输出的 8 位灰度码。背景的相对线性光恒为 0.5，Bayer 抖动后却有 187、188 两种码值。要核对亮度，请读 `samples`，直接用 `gray8 / 255` 得不到线性光。

## 先核对 5×5 的中心点

导入 `pu-007/gaborsight-science/frame`、`pu-007/gaborsight-science/geometry` 和 `pu-007/gaborsight-science/photometry`。`generate_stimulus` 不读设备状态。返回 `width_px`、`height_px`、每点的受检线性光与 sRGB，以及没有文件头、行填充或透明通道的 `Bytes`。索引 `r * width_px + c`，从左上角第 0 行、第 0 列起。

```mbt check
///|
test "中心亮峰" {
  let frame = @frame.generate_stimulus(
    display=@geometry.Display::new(
      reference_mm=100,
      reference_px=850,
      distance_mm=600,
    ),
    width_px=5,
    height_px=5,
    window={ left_px: 0, top_px: 0, width_px: 5, height_px: 5, },
    target={
      frequency_cpd: 2,
      sigma_u_deg: 0.25,
      sigma_v_deg: 0.5,
      direction_deg: 0,
      phase_deg: 0,
      contrast: 0.4,
    },
    background=@photometry.LinearLight::new(0.5),
    mode=Nearest,
  )
  assert_eq(frame.samples[12].linear.value, 0.7)
  assert_eq(frame.gray8[12].to_int(), 218)
}
```

这里和图 1 的尺度都是 5100 px。小图的频率为 2 cycles/degree（cpd），方向和相位均为 0°，两轴高斯标准差为 0.25° 和 0.5°。中心在零基行 2、列 2，索引 `2 × 5 + 2 = 12`。用[示例](../examples/generate_stimulus/main.mbt)开头的三个场景对照：

- `center`：零相位中心的线性光为 `0.5 × (1 + 0.4) = 0.7`，经一次 sRGB 编码约为 0.854306，就近量化得 **218**。
- `flat`：名义对比度改为 0，25 点的线性光均为 0.5，编码约为 0.735357，就近量化全帧 **188**。若直接对 `0.5 × 255` 取整，会误得 128。
- `dither`：同一平场改用 `Bayer4`，从左上角的 188 起，**188 与 187 交替**。裁出窗口时仍按整帧行列查阈值。

## 从斜纹读出方向和截面

图 1 用 600 mm 对应 5100 px，视距 600 mm。窗口从零基列 69、行 11 起，宽 162 px、高 140 px，中心在列 149.5、行 80.5。载频 4.5 cpd，频率向量从正右逆时针转 33°，条纹与它垂直。相位 57°，沿频率向量和条纹的标准差分别是 0.24°、0.33°，名义对比度 0.82，背景 0.5。

**图 2 · [打开 1200×840 诊断图：斜纹和橙线、线性光截面、绝对误差与对称双峰](images/diagnostics.webp)**。窄栏请打开原尺寸图查看色标。下文行列号均从 0 起。

- **左上和右上**：橙线是**第 82 行（零基 81）**。沿线从左到右取 240 点，蓝色实线为程序输出的线性光，橙色虚线为独立参考，两线重合。列 146 处峰值约 **0.904768**（码 244），列 158 处谷值约 **0.116475**（码 95）。
- **左下**：伪彩显示相对线性光的绝对差 `|L − Lref|`，色标乘 **10⁻¹⁶**。最大差 `8.882e−16` 在行 75、列 125。亮色表示差值较大，不表示该处刺激更亮。
- **右下**：从线性光减去背景 0.5，再取二维 DFT 模长除以 42,240。向右、向上为正，两轴显示 ±0.1 cycles/px。双峰约在 **±(0.04167, 0.02841) cycles/px**。这里每格的单位是周期/缓冲像素，不能把峰坐标当作 cpd。

两图来自 [Science 1a518e6 的 native 示例](https://github.com/pu-007/gaborsight-science/blob/1a518e6f68e2abc4984459f72b05a9c89c8a3273/examples/generate_stimulus/main.mbt)与[离屏验证程序](../validation/frame.py)。`oblique.png`（7,438 B）和 `diagnostics.png`（163,831 B）转为无损 WebP 后分别为 5,360 B 和 65,500 B，解码为 RGBA 后逐字节一致。

## 哪些点会被采样？

- 帧宽高 `W,H` 是正的 Int32 缓冲像素数。分配前先用除法检查乘积，再限制为 4,194,304 点（仅两个 binary64 值和一个字节的有效数据已达 68 MiB，另有后端对象开销）。分别报 `InvalidSize`、`AreaOverflow` 或 `PixelLimit`。上限不保证宿主有足够内存。
- `Window` 从左上角向右、向下数整像素。左、上为首个有效列、行，右、下为开端点；宽高均为正。先在双精度下计算边界，调用 [check_bounds](../geometry/sampling.mbt) 拒绝越界，不先做可能回绕的整数加法。矩形可贴边。目标中心是两条对边的中点，偶数跨度时在像素之间。窗外为背景，即明确截去无限高斯尾部，不归一化，不对窗内下溢作相同处理。窗口太小可产生可见跳变。
- 两轴分别使用[平面方形像素模型](../docs/geometry.md)。以图中心为原点，向右、向上为正，像素中心为 `(c+0.5−W/2, H/2−r−0.5)`。尺度 `S = distance_mm × reference_px / reference_mm`，单位 px。对像素坐标 `p` 和同轴窗口中心 `q`，偏移角为 `180/π × (atan(p/S) − atan(q/S))`，不是 `180/π × atan((p−q)/S)`。实现用 `Display::separation_deg` 的稳定角差，再按 `p−q` 恢复符号。
- 同一 `Target.frequency_cpd` 构造[载波](../gabor/README.mbt.md)并检查采样。方向为从右逆时针量的频率向量角，而非条纹角。令 `a = left_px − W/2`、`b = H/2 − top_px`。水平方向（模 180° 为 0°）查 x 闭区间 `[a,a+窗口宽]`；垂直方向查 y 闭区间 `[b−窗口高,b]`。其他方向在两轴都查**完整**载频，较投影检查保守，可能拒绝本可通过的斜纹。零对比度也校验。取区间离零最近的 `p`，导数给出的局部阈值为 `π(S²+p²)/(360S)` cpd。以 `Display::nyquist_cpd` 的可表示阈值为准，达到或超过即拒绝，`SamplingX/Y` 保留底层错误及欠采样时的 px/周期。只限制载波，不保证高斯、矩形截断、量化或显示链无混叠。
- 先在线性域取 `L = L0 (1 + Cg)`。每个点（含背景）只[编码](../photometry/README.mbt.md)一次，再按[就近半值进一或 Bayer4](../quantization/README.mbt.md)量化。Bayer 的坐标是整帧 `(c,r)`，原点不随窗口移动。`Geometry`、`Carrier`、`Encoding`、`Quantization` 保留错误来源。白点正调制等越界直接失败，不裁切、不返回部分帧。设备亮度、物理时延、浏览器呈现、刺激叠加和临床用途不在此模型内。

## 只生成局部窗口

generate_stimulus 会为整幅缓冲分配样本与灰度码，因此仍先应用全幅 4,194,304 点上限。要在 4K 画布里只请求局部刺激，用 generate_local_stimulus。画布尺寸和窗口位置仍以全幅左上角零基缓冲像素给出，角坐标仍相对全画布与窗口中心计算，Bayer 仍从全画布原点取相位。只有 window.width_px × window.height_px 个样本和字节被分配。返回 LocalFrame.window 是贴图位置，LocalFrame.pixels 是紧密的行优先局部帧。其余画布由调用方填背景。

局部输出沿用同一面积上限。LocalPixelLimit 携带 Int64 请求面积和 Int32 上限。整数检查先验证窗口正尺寸与边界，再把两个正 Int32 窗口尺寸扩宽后相乘，超限时不会分配数组。原有全帧接口和 FrameError 行为保留。

在仓库根运行 `moon test frame/README.mbt.md --filter '4K target window*' --deny-warn`，核对局部缓冲索引 `0` 至 `3` 的四个字节。

```mbt check
///|
test "4K target window allocates four pixels in full-canvas coordinates" {
  let crop = @frame.generate_local_stimulus(
    display=@geometry.Display::new(
      reference_mm=85.6,
      reference_px=856,
      distance_mm=500,
    ),
    canvas_width_px=3840,
    canvas_height_px=2160,
    window={ left_px: 1919, top_px: 1079, width_px: 2, height_px: 2, },
    target={
      frequency_cpd: 2,
      sigma_u_deg: 0.25,
      sigma_v_deg: 0.5,
      direction_deg: 0,
      phase_deg: 0,
      contrast: 0.4,
    },
    background=@photometry.LinearLight::new(0.5),
    mode=@frame.Nearest,
  )
  assert_eq(crop.pixels.samples.length(), 4)
  assert_eq(crop.pixels.gray8.length(), 4)
  for i in 0..<4 {
    assert_eq(crop.pixels.gray8[i].to_int(), 218)
  }
  assert_eq(@frame.pixel_limit(), 4194304)
}
```

填充窗外时，宿主对 `background_srgb` 使用与窗口相同的量化模式。用 `Bayer4(x=column, y=row)` 时，行列取全画布坐标。此例的 0.5 线性光背景若用 Bayer4，可从全画布原点铺开由 187 和 188 组成的 4×4 图块。移动目标后也要按原相位恢复旧窗口区域的背景。误差与边界样例见[局部帧黑盒测试](local_frame_test.mbt)。

## 反例与复算

`d0e4b6b` 没有此包。先加声明和[黑盒测试](frame_test.mbt)，`moon test frame --deny-warn` 报 `0068` 缺实现，非旧算法算错。[轴向测试](sampling_test.mbt) 在 `[5,10]` px 及其镜像取局部 Nyquist 阈值的 binary64 前驱、等号、后继，要求通过、拒绝、拒绝。恰好 2 px/周期也拒绝。

[示例](../examples/generate_stimulus/main.mbt)逐帧输出参数和 `row column linear srgb gray8`。独立 [Python 对照](../validation/frame.py) 固定七组参数，逐点用 `atan2` 角差、复数旋转和复指数求线性场，分段传递函数求 sRGB。两者预设绝对差均不超过 `1e−12`：普通算例中角坐标约 1°、相位量级数十弧度，为双精度几何、投影和超越函数的舍入留余量，不推广到极端输入。零对比度线性值必须精确。普通样例用独立 sRGB 比较字节，所有样例还从实际 binary64 sRGB 转精确分数，与由 2×2 种子展开的 Bayer 阈值或 1/2 比较。临界 `near_half` 的 `255s=1/2−2⁻⁵⁷`，不能按舍入后的乘积进一；`rank_tie` 的 `255s=7+31/32` 恰好在第 15 秩进一。

`small` 的 12×8 帧中窗口从 `(3,1)` 开始，跨度 8×6，中心为 `(1,0)` px。初版手算夹具误取 `(1,1)`，首个窗内点误写为 0.6524321838050962，按边界重算为 0.6422767836776544，未放宽容差。另在参考端刻意注入取角点、y 反号、交换轴、先减像素再转角四种错误，各有 48 点不符；重置 Bayer 原点有 10 点不符。这些是验证灵敏度的负对照，不是实测实现缺陷。

### 重建两张图和 240 点截面

在 Science 根目录用 Bash 运行。数值对照只需 Python 3.10+ 标准库（去掉 `--images` 及目录参数）。离屏图使用 Python 3.14.10，预先在独立环境安装 `python3 -m pip install Pillow==13.0.0 numpy==2.5.5 matplotlib==3.11.2`。

```sh
set -eo pipefail
out=$(mktemp -d)
export MPLBACKEND=Agg MPLCONFIGDIR="$out/mpl"
git rev-parse HEAD | tee "$out/commit.txt"
moon test frame --target all --deny-warn
for backend in native js wasm wasm-gc; do
  moon run examples/generate_stimulus --target "$backend" > "$out/$backend.txt"
  python3 validation/frame.py --images "$out/$backend" < "$out/$backend.txt" | tee "$out/$backend.log"
done
awk '$1=="oblique" {inside=1; next} NF==16 {inside=0} inside && $1==81' \
  "$out/native.txt" > "$out/row81.txt"
wc -l "$out/row81.txt"
echo "$out"
```

每端应输出 `Exact gray8 matches: 42461`（七个场景合计）。`native/oblique.gray8` 是原始字节，`native/oblique.png` 和 `native/diagnostics.png` 对应图 1、图 2。`row81.txt` 应有 240 行，依次为行号、列号、线性光、sRGB 和灰度码。Moon 0.1.20261207、moonc v1.0.0-rc2 四端实得字节全部匹配；最大线性光差见图 2，最大 sRGB 绝对差为 `7.772e−16`（零基行 57、列 161）。

**实机未验**：离屏重建未测浏览器呈现、设备色彩管理、物理亮度、真实观察角或光学时延。

**临床未验**：仅使用合成单帧，无参与者数据，不能推断检测阈值、训练效果或疗效。

## 行优先索引的证明边界

[渲染器](render.mbt)按索引遍历，而非先遍历行列再乘加。`checked_area` 先拒绝非正宽高，在做 Int32 乘法前检查 `width ≤ 2147483647 / height`，再检查 `count = width × height ≤ 4194304`。两次 `makei` 使用同一 `count`。这里依赖标准库按指定长度构造数组并只传入 `0 ≤ index < count` 的索引；黑盒测试还检查返回的 `samples.length()` 和 `gray8.length()`。

- [pixel_at](index.mbt) 是采样和 Bayer 定位共用的私有运行时函数。前提是宽度为正、索引非负且小于资源上限。契约 `row_major` 验证商、余数给出的行列非负、列小于宽度，且 `0 ≤ row × width ≤ index`、`row × width + column = index`。因此在上述遍历范围内，重组的索引小于实际长度。
- [pixel_in_buffer](index.mbtp) 从另一方向验证合法坐标。给定上述尺寸检查、长度等于面积、`0 ≤ row < height` 和 `0 ≤ column < width`，先证下一行起点不超过长度，再证 `0 ≤ row × width ≤ row × width + column < length`。中间乘积和最终和都在 Int32 正范围内或等于零。

```sh
moon test frame --filter '*bright pixel*' --target all --deny-warn
moon prove frame --deny-warn
cat _build/verif/frame/frame.proof.json
```

历史基线 `1f2ce7c` 的默认数学整数模型通过 7 个 `frame` 目标，机器整数模型通过 6 个，另有 5 个 `pixel_in_buffer` 目标超时。引理修订后，MoonBit RC2 与 Z3 4.15.4 的默认数学整数模型通过 18 个 `frame` 目标，独立机器整数模型通过 19 个，均无失败。阶梯规则在默认模型下另有 2 个目标通过。详见[当前证明结果](../docs/proof.md#当前证明结果)和[复现命令](../docs/proof.md#复现)。

证明覆盖 `pixel_at` 的索引拆分契约，以及 `pixel_in_buffer` 在合法坐标和面积前提下的索引界。未形式化覆盖 `checked_area`、局部窗口边界与 Int64 面积检查、局部到全幅的坐标换算、标准库分配及回调索引、调用方满足契约前提、完整渲染流程或浮点运算。局部帧的坐标、面积、Bayer 相位和输出由[黑盒测试](local_frame_test.mbt)核对。

负对照仅在副本交换 `pixel_at` 的商和余数。1×5 帧把单点亮窗移到零基行 1、列 0 时，索引 1 应为 218，实际为 188。此时 `pixel_at'vc` 后置条件超时；具体反例来自运行测试，超时只说明未证成。
