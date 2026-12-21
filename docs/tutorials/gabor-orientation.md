# Why a 0° Gabor Has Vertical Stripes

[Home](../../README.md) · [User Guide](../user-guide.md) · [简体中文](../zh-CN/tutorials/gabor-orientation.md) · [Rebuild](../gallery.md)

`direction_deg` (θ) specifies the direction of the **spatial frequency vector**, measured counter-clockwise from the positive horizontal axis (`+x`, right). Luminance alternates between light and dark as you move along that vector, so the visible stripes run **perpendicular** to it:

- `direction_deg = 0°` → frequency vector points right (`+x`) → **vertical stripes**.
- `direction_deg = 30°` → frequency vector points 30° above `+x` → stripes tilt down-right (perpendicular to 30°).
- `direction_deg = 90°` → frequency vector points up (`+y`) → **horizontal stripes**.

![Three linear Gabor fields above their spectra, with paired peaks rotating from horizontal to vertical](../images/gabor.webp)

*Top row: [2 cpd linear samples](../../examples/gabor/main.mbt) (`129×129` grid, `1/64°` step, `σu = 0.5°`, `σv = 0.25°`, `L0 = 0.5`, `C = 0.4`, source commit `11faeaf`). Bottom row: [2D Fourier magnitude after background subtraction](../../validation/gabor.py) (`inferno` scale, 0 to 0.02, 17 central bins at `64/129 cpd` per bin). Middle column uses `θ = 30°`, `φ = 60°`; outer columns use `φ = 0°`. [Full size (1233×900 WebP)](../images/gabor.webp)*

## Reading the Samples and Spectrum

- **Quarter-cycle check (`0°` vs `90°`)**: In the left column (`θ = 0°`, `φ = 0°`), relative linear light at the center `(0°, 0°)` is `0.7`. Moving one quarter cycle (`1 / (4 × 2 cpd) = 0.125°`) along `+x` reaches a carrier zero crossing and returns `0.5`. In the right column (`θ = 90°`), moving `0.125°` along `+y` gives the same result. See the executable check in [Gabor tests](../../gabor/README.mbt.md).
- **Phase shift (`30°`, `φ = 60°`)**: At the center of the middle column, `g = cos(60°) = 0.5`, so `L = 0.5 × (1 + 0.4 × 0.5) = 0.6`.
- **Spectral peaks estimate the frequency axis only**: Joining the two bright peaks in each lower panel aligns with the frequency vector of the patch above. Because the grid is finite (`64/129 cpd` per bin), the theoretical vector `(√3, 1)` cpd at `30°` falls between bins (`±(3, 2)`), so the brightest bin alone cannot recover an exact angle.
- **Linear vs. sRGB grey values**: To inspect linear samples directly, [the plotting script](../../validation/gabor.py) renders `round(255 × L)` (ties to even), mapping background `0.5` to gray `128`. By contrast, single-pass sRGB encoding plus `Nearest` quantization in [frame](../../frame/README.mbt.md) maps `0.5` to `188` and `0.7` to `218`.
