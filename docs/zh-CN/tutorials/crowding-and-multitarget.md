# 多目标刺激、侧向掩蔽与拥挤

[简体中文首页](../../../README.zh-CN.md) · [用户指南](../user-guide.md) · [English](../../tutorials/crowding-and-multitarget.md) · [示例与图版](../examples.md) · [侧向掩蔽界限](../lateral-masking.md)

许多视觉任务会呈现多个项目：中心目标两侧有侧翼（侧向掩蔽），目标周围有相似字母阵列（拥挤），或三个 Gabor 之间只差一个位移（方向任务）。科学问题取决于任务和精确的物理刺激。判断中心小图是否出现的检测任务，与辨认被其他字母包围的字母开口，是不同测量。库为这些布局提供确定性渲染和几何检查；它不会把布局自动变成阈值、临床评分或神经机制结论。

![实际 gray8 拥挤帧：左图隐藏中心字母而保留外围侧翼；右图显示中心字母。两图均为 5×5 网格、朝右的 Tumbling E、对比度 0.5、背景灰度 188、前景灰度 113。](../../images/crowding-array.webp)

*图：[examples/crowding_array/main.mbt](../../../examples/crowding_array/main.mbt) 的精确 8 位 `gray8` 输出（`right_05`，257×257 窗口，5×5 Tumbling E 阵列；原始缓冲的最近邻显示，无损 WebP）。背景码 188，前景码 113；absent 与 present 的外围 24 个字母逐字节相同。[原尺寸 WebP](../../images/crowding-array.webp) · [重建方法](../../gallery.md#tutorial-figures)*

## 共享的线性光布局规则

`frame.generate_layout` 与 `frame.generate_local_layout` 按顺序叠加若干 `PlacedTarget`。每个 `PlacedTarget` 带有相对画布中心的角坐标 `(x_deg, y_deg)`（`+x` 向右、`+y` 向上）、自己的像素采样窗口和 `Target` 载波（频率、`σu`、`σv`、方向、相位、对比度）。在各自支持窗内，贡献为

```text
L = L0 · (1 + Σ_i C_i · g_i)
```

其中 `g_i` 是 `[-1, 1]` 内的带符号高斯载波采样，`L0` 是共享线性光背景。渲染器检查叠加范围，再做**一次** sRGB 编码和**一次**量化。因此重叠支持窗先在线性光域相加再编码；不能先分别渲染再粘贴或用 alpha 混合编码图像。局部渲染器对像素中心、角采样和 `Bayer4(x~, y~)` 使用全画布坐标，裁窗口不会重置抖动相位。角度、距离始终以度为单位；布局位置、窗口与像素是不同单位。

## 侧向掩蔽：间距单位与相位

三图侧向掩蔽试次中，两个时段都显示侧翼，只在目标时段叠加中心目标。中心到单侧侧翼的间距可以用波长（`nλ = n / f`）、高斯标准差（`nσ`）或度（`d`）表示。根包用 `Spacing::Wavelengths(n)`、`Sigmas(n)`、`Degrees(d)` 区分，并用 `Spacing::degrees(frequency_cpd~, sigma_deg~)` 换算。在 6 cpd（`λ = 1/6°`）、`σ = 0.7°` 时，`3λ` 是 `0.5°`，`3σ` 是 `2.1°`，相差 4.2 倍。[侧翼间距图版](../user-guide.md#核对两档缓冲校准)与 [`examples/spacing`](../../../examples/spacing/main.mbt)让这一区别可直接检查。

物理布局有几项常被忽略的后果：

- 支持窗可能重叠。6 cpd、`σ = 0.2°`、支持半径 `0.75°`（`4.5λ`）时，所有小于 `9λ` 的间距都有支持矩形重叠；`2λ` 处两个侧翼调制在目标中心之和约为 `+0.0997`，`0.5λ` 步长把中心载波相位 `cos(2πd/λ)` 翻成 `2.5λ` 处的约 `−0.0457`。名义中心对比度不是叠加后的中心调制。完整表由 [`validation/lateral_masking.py`](../../../validation/lateral_masking.py) 计算，并在[侧向掩蔽：各协议实际测量什么](../lateral-masking.md)中讨论。
- 由于相位翻转，按 `0.5λ` 步进的自适应间距协议并不具有单调“越近越难”关系。Lab 的间距条件是**探索性估计**，不是标准阈值、感受野大小或对比敏感度。固定间距的中心对比度条件与匹配无侧翼对照才是可主要解释的比较；协议表与已保存记录说明见[侧向掩蔽界限](../lateral-masking.md)。
- 对比度配对任务的相对增量 `Δ` 不是检测阈值。报告比值时必须分开单位与协议定义，见[对比敏感度](contrast-sensitivity.md)与[两时段对比度辨别](../contrast-pair.md)。

![三图试次诊断图：两个时段帧含相同侧翼，第二时段叠加中心光栅，以及第 40 行线性光截面与独立参考。](../../images/triplet-diagnostics.webp)

*图：[examples/triplet/main.mbt](../../../examples/triplet/main.mbt) 与 [validation/triplet.py](../../../validation/triplet.py) 的既有诊断输出：四端 226,367 个字节精确匹配，第 40 行截面在该尺度重合。中心峰只出现在第二时段，侧翼峰保持固定。[原尺寸 WebP](../../images/triplet-diagnostics.webp) · [三图渲染](../triplet.md)*

## 拥挤阵列：几何与对比度

`pu-007/gaborsight-science/crowding` 生成居中奇数 `grid_n × grid_n`（默认 `5`）的 Tumbling E 阵列，所有字母共享同一开口、边长 `letter_size_deg` 以及相对均匀背景 `L0` 的名义 Michelson 对比度 `C`。几何关系：

```text
中心距 = letter_size_deg · gap_ratio
边缘间隙 = letter_size_deg · (gap_ratio − 1)
半宽 = ((grid_n − 1) / 2) · 中心距 + letter_size_deg / 2
Lmin = L0 · (1 − C) / (1 + C)
```

`Condition::new` 校验 `letter_size_deg > 0`、`gap_ratio > 1`、奇数网格与对比度范围；`window` 把半宽向外取整到全幅缓冲像素，并拒绝被裁剪画布。`generate_frames` 返回同一窗口的 `absent`（只隐藏中心字母、保留外围）与 `present`（显示中心）两份 `gray8` 缓冲，以及背景/前景字节。题号 `1, 2, 3, 0` 对 4 取模依次循环 `Right, Down, Left, Up`。前景使字母相对最大背景变暗，所以对比度定义明确，并记录在 `crowding.contrast_definition`。

![拥挤阵列输出：实际 gray8 帧，朝右开口，对比度 0.5，5×5 网格，字母 0.75 度，gap_ratio 1.7，窗口 257×257 位于 (32,32)，背景 188，前景 113。](../../images/crowding-array.webp)

*图再次全宽展示，便于读数：字母间隙与只有中心不同的差异；由 [validation/crowding_figure.py](../../../validation/crowding_figure.py) 根据 [examples/crowding_array/main.mbt](../../../examples/crowding_array/main.mbt) 生成。5×5 掩码是合成的，图不是人类测量。[原尺寸 WebP](../../images/crowding-array.webp)*

在 `0.6.0` 源码候选的仓库根目录运行：

```bash
set -o pipefail
moon run examples/crowding_array --target js | python3 validation/crowding.py
moon run examples/triplet --target js | python3 validation/triplet.py
moon test frame crowding moving_gabor --target all --deny-warn
```

拥挤示例实际表头（每组后接两行十六进制缓冲）：

```text
right_05 right 0.5 0.75 1.7 5 0.5 321 321 32 32 257 257 188 113
down_01 down 0.1 0.75 1.7 5 0.5 321 321 32 32 257 257 188 171
left_09 left 0.9 0.75 1.7 5 0.5 321 321 32 32 257 257 188 45
```

独立 Python 校验摘要：

```text
right_05: 66049 exact gray8, 17472 outer and 777 center foreground pixels, bg=188 fg=113
down_01: 66049 exact gray8, 17472 outer and 777 center foreground pixels, bg=188 fg=171
left_09: 66049 exact gray8, 17472 outer and 777 center foreground pixels, bg=188 fg=45
3 crowding arrays matched, maximum absolute byte/contrast error 0
```

在该固定场景中，`absent` 与 `present` 只在 777 个中心字母前景像素上不同，外围 24 个字母与背景逐字节相同。三图示例的独立参考在四端核对 226,367 个精确字节，并检查时段交换对称性；移图示例检查四个方向共 `55,097` 个精确字节，线性光/sRGB 最大误差 `1.78e-15` / `1.33e-15`。这些都是合成像素检查，不是知觉阈值。

## 移图 Gabor 方向布局

`moving_gabor` 组合两个固定参考 Gabor（在垂直于位移轴的 `±gap_deg` 对称放置）与一个位移 Gabor。`Direction::axis`、`carrier_direction_deg` 和 `target_interval` 把 `Left/Down` 映射到第一时段、`Right/Up` 映射到第二时段；题号 `1, 2, 3, 0` 依次循环 `Left, Right, Up, Down`。`layout` 把每个目标中心加 `support_radius_deg` 转成向外取整方形窗口，拒绝被裁剪支持窗并取三者并集；`generate_local_frame` 用共享背景和指定量化模式渲染并集。这里的运动是**离散步四方向位移**，不是连续运动能量，见 [moving_gabor 说明](../../../moving_gabor/README.md)。

## 常见错误与边界

- **混用 `λ`、`σ` 与度。** 使用 `Spacing`，记录 `frequency_cpd` 与 `sigma_deg`；绝不要把裸 `3.0` 当成一种单位。
- **粘贴已编码目标。** 先在线性光域叠加调制，再编码/量化一次；重叠支持会改变像素与合成对比度。
- **裁块时重置 Bayer 原点。** 在 `generate_local_layout` 中使用全画布坐标；只测居中 patch 会漏掉离轴相位错误。
- **把探索性间距估计解释为单调阈值。** `0.5λ` 相位翻转、`2–4λ` 重叠以及远离侧翼时接近无侧翼阈值，并不构成单一难度顺序。
- **把拥挤叫检测阈值或混合任务。** 拥挤识别、2IFC 检测、对比度辨别和移图方向是不同任务，单位和分析不同。
- **把 `absent`/`present` 与开口方向识别当成同一任务。** 中心出现检测与 E 开口识别不能混入同一分析；时序、有效性与阈值策略由宿主负责。
- **临床或机制宣称。** 这些合成布局不能建立视力、感受野大小、临床缺陷或神经机制。

## 版本、重建与参考资料

布局 API 与示例包含在 `0.2.0`；拥挤与移图包包含在 `0.4.0`；均已包含在已发布 `0.5.0` 包中。命令从 `0.6.0` 候选源码树运行。时序、回答有效性、持久化和阈值估计由宿主负责；Science 提供经过检查的布局/渲染与确定性试次辅助函数。

重建拥挤图：

```bash
moon run examples/crowding_array --target js > /tmp/crowding.out
python3 validation/crowding_figure.py --input /tmp/crowding.out --output docs/images/crowding-array.webp
python3 validation/lateral_masking.py
```

参考资料：

- Polat, U. & Sagi, D. (1993). Lateral interactions between spatial
  channels: suppression and facilitation revealed by lateral masking
  experiments. *Vision Research*, 33(7), 993–999.
  <https://pubmed.ncbi.nlm.nih.gov/8506641/>
- Polat, U. & Sagi, D. (1994). The architecture of perceptual spatial
  interactions. *Vision Research*, 34(1), 73–78.
  <https://pubmed.ncbi.nlm.nih.gov/8116270/>
- Woods, R. L., Nugent, A. K. & Peli, E. (2002). Lateral interactions:
  size does matter. *Vision Research*, 42(6), 733–745.
  <https://pubmed.ncbi.nlm.nih.gov/11888539/>
- Bouma, H. (1970). Interaction effects in parafoveal letter recognition.
  *Nature*, 226, 177–178.
  <https://pubmed.ncbi.nlm.nih.gov/5436947/>
- Whitney, D. & Levi, D. M. (2011). Visual crowding: a fundamental limit on
  conscious perception and object recognition. *Trends in Cognitive
  Sciences*, 15(4), 160–168.
  <https://doi.org/10.1016/j.tics.2011.02.001>
- Levi, D. M. (2008). Crowding—an essential bottleneck for object
  recognition: a mini-review. *Vision Research*, 48(5), 635–654.
  <https://pubmed.ncbi.nlm.nih.gov/18226849/>
- [三图渲染](../triplet.md) · [侧向掩蔽界限](../lateral-masking.md) · [crowding 说明](../../../crowding/README.md) · [moving_gabor 说明](../../../moving_gabor/README.md)
