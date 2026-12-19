# GaborSight Science

[中文](README.md) · [Methods and evidence index in Chinese](docs/README.md) · [License](LICENSE)

GaborSight Science is a MoonBit toolkit for visual psychophysics. Three independent packages convert centre-to-centre spacing into degrees, calculate display geometry and sampling limits, or advance a three-down one-up response counter. None requires a browser, database, display device or user profile. No package has been published yet.

## Run the examples

Use [MoonBit](https://www.moonbitlang.com/download) 0.1.20261207 with moonc v1.0.0-rc2, a C compiler and Node.js.

```sh
git clone https://github.com/pu-007/gaborsight-science.git
cd gaborsight-science
moon check --deny-warn
moon run examples/spacing
moon run examples/geometry
moon test --target all --deny-warn
```

The [example](examples/spacing/main.mbt) imports the root package [as `@science`](examples/spacing/moon.pkg). `@science.Wavelengths(3.0).degrees(frequency_cpd=6.0, sigma_deg=0.7)` returns 0.5 degrees. Three Gaussian standard deviations at the same settings span 2.1 degrees. Supply finite positive frequency and sigma and a finite nonnegative separation. Invalid values, overflow and a nonzero value rounding to zero raise an error.

The [geometry example](examples/geometry/main.mbt) imports `pu-007/gaborsight-science/geometry`. Supply a known length in millimetres, its extent in drawing-buffer pixels and viewing distance in millimetres. The model assumes a flat display with square pixels viewed head-on at its centre. It converts angles and positions, checks image bounds and rejects axial carriers at or above the local sampling threshold. See [methods and numerical checks](docs/geometry.md).

For a custom task import `pu-007/gaborsight-science/staircase`. Start at `@staircase.Zero` and call `state.respond(correct=true)` once per valid response. The pair contains the next state and a direction for stimulus strength. The caller chooses step size, limits and stopping conditions. See the [six-response test](staircase/rule_test.mbt) and [formal contract](staircase/model.mbtp). With Z3 4.15.4 on PATH, run `moonx validation/prove.mbtx` on Linux to verify the implementation and the six-hit lemma.

Stimulus generation, Tumbling E, observers, threshold estimation, sessions and export are planned. The toolkit supports research and teaching. It provides no clinical diagnosis or assurance of display calibration. Original code is MIT licensed. See [provenance](docs/provenance.md) for the earlier TypeScript project.
