# GaborSight Science

[中文](README.md) · [Documentation](docs/README.md) · [Package guide](docs/composition.md) · [Rebuild the figures](docs/gallery.md) · [Build and release](docs/maintenance.md)

GaborSight Science is a pure MoonBit toolkit for visual psychophysics. Convert spacing from a paper into degrees, sample a Gabor patch at angular coordinates or [render it into a greyscale frame](frame/README.mbt.md), query the strokes of a Tumbling E or decide which way to adjust stimulus strength after a response. The packages run without a screen, browser or database.

## Why does a 0° Gabor have vertical stripes?

`direction_deg` sets the direction of the spatial frequency vector. Light and dark bands alternate as you move in that direction. The stripes run perpendicular to it. Joining the two bright peaks in each lower panel estimates the frequency axis of the patch above. The peak bins on a finite grid cannot give the exact angle.

![Gabor stripes run vertically, diagonally down to the right and horizontally. The corresponding spectral peaks align left to right, lower left to upper right and bottom to top.](docs/images/gabor.webp)

*[Linear light samples at 2 cycles per degree](examples/gabor/main.mbt) above their [spectral magnitudes after background subtraction](validation/gabor.py). The middle patch has direction 30° and phase 60°. Both outer patches have zero phase. [View at full size (1233×900 pixels)](docs/images/gabor.webp)*

On the left, relative linear light is `0.7` at the centre. Move a quarter cycle (`0.125°`) to the right and the carrier crosses zero, returning the sample to the background `0.5`. On the right, move the same distance upwards for the same result. See the [executable sampling test](gabor/README.mbt.md).

## Which way does the Tumbling E open?

![Four black E masks with two white gaps opening to the right, down, left and up in turn.](docs/images/tumbling-e.webp)

*The [mask example](examples/tumbling_e/main.mbt) prints `Right`, `Down`, `Left`, `Up` in clockwise order. Follow the two gaps to the open edge. The strokes occupy 17 of 25 cells in every orientation. [View at full size (1792×448 pixels)](docs/images/tumbling-e.webp)*

The [mask](tumbling_e/README.md) uses zero-based rows and columns from the top left. For `Right`, `foreground(row=1, column=0)` returns `true`. At the right edge of the same row, column index 4 returns `false`.

Both figures use synthetic samples. The [original Gabor script](validation/gabor.py) multiplies linear light by 255 and rounds, so the `0.5` background appears as grey level 128. Encoding the same background as sRGB before nearest quantisation gives 188. See the [reproduction guide](docs/gallery.md). Web page dimensions and grey levels cannot establish visual angle, physical luminance or presentation timing.

## Run from source

These commands use the current checkout. The version `0.1.0` in `moon.mod` does not establish which packages are available on Mooncakes. Use [MoonBit](https://www.moonbitlang.com/download) 0.1.20261207 with moonc v1.0.0-rc2, a C compiler and Node.js. The independent checks also require Python 3.10+.

```bash
git clone https://github.com/pu-007/gaborsight-science.git
cd gaborsight-science
moon check --deny-warn
moon test --target all --deny-warn
moon run examples/spacing
moon run examples/geometry
set -o pipefail
moon run examples/gabor | python3 validation/gabor.py
moon run examples/tumbling_e | python3 validation/tumbling_e.py
moon run examples/quantization --target native | python3 validation/quantization.py
moon run examples/generate_stimulus | python3 validation/frame.py
```

The second line of the [spacing example](examples/spacing/main.mbt) should read `3 wavelengths at 6 cpd = 0.5 deg`. Mistaking three wavelengths for three Gaussian standard deviations would give a centre-to-centre spacing of 2.1° at σ = 0.7°. See [how to import the root package](examples/spacing/moon.pkg).

The last command checks every pixel in [seven scenes](examples/generate_stimulus/main.mbt). The final line, `Exact gray8 matches: 42461`, means the grey levels of all 42,461 pixels match the reference exactly.

In the first scene, `center`, a single 2 cpd Gabor occupies a 5×5 pixel frame. The centre sample has relative linear light 0.7. Encoding it once as sRGB and rounding to the nearest 8-bit level gives 218. The Gabor gallery above multiplies linear light directly by 255 and rounds, so its grey levels cannot be compared directly with those of the sRGB-encoded frame.

## Choose a package

The root package `pu-007/gaborsight-science` provides [Spacing::degrees](spacing.mbt) for wavelengths, standard deviations and degrees. Frequency and σ must be finite and positive, spacing finite and nonnegative. Append a package name to the root path as in the [Gabor imports](examples/gabor/moon.pkg).

- [geometry](docs/geometry.md) checks axial carrier sampling using a known width, buffer pixels and viewing distance. It assumes a flat screen with square pixels viewed head-on at its centre.
- [photometry](photometry/README.mbt.md) provides single-channel sRGB transfer functions, linear light modulation and Michelson contrast.
- [quantization](quantization/README.mbt.md) provides `gray8` to convert a single `Srgb` channel to 8-bit greyscale. Choose `Nearest` for rounding to the nearest level or `Bayer4` for 4×4 ordered dithering anchored at the top left of the full buffer.
- [frame](frame/README.mbt.md) provides `generate_stimulus` to sample one Gabor inside a rectangular window and fill the rest with background. It returns linear light, sRGB and 8-bit grey levels in row-major order.
- [gabor](gabor/pkg.generated.mbti) provides `Gabor::sample` for relative linear light at a point. Supply offsets in degrees from the centre, positive right and up.
- [tumbling_e](tumbling_e/pkg.generated.mbti) provides `Opening::foreground` to query strokes on a binary 5×5 mask with an integer number of pixels per cell edge.
- In [staircase](staircase/rule.mbt), start at `@staircase.Zero`. Call `state.respond(correct=...)` per valid response and carry forward the returned state. Three consecutive hits decrease intensity, one miss increases it.

The caller chooses step size, reversal and stopping rules. Combining multiple stimuli, flanker layouts, threshold estimation, session replay and CSV/JSON export are planned. [GaborSight Lab](https://github.com/pu-007/gaborsight-lab) plans to use the published packages.

## Methods and evidence

See the [methods](docs/methods.md), [validation and references](docs/validation.md), [experiment design](docs/design.md) and [provenance](docs/provenance.md). With Z3 4.15.4 on Linux, run `moonx validation/prove.mbtx` to check the [staircase and row-major frame indexing proofs](docs/proof.md).

[MIT](LICENSE). For research, teaching and training support. The toolkit has no medical device certification and offers no assurance of diagnosis, treatment efficacy or clinical measurement. It cannot replace professional care.
