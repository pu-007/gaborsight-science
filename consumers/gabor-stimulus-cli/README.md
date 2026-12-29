# Gabor stimulus CLI

A standalone MoonBit command-line tool that renders deterministic Gabor
stimulus images from display geometry, spatial frequency, orientation, phase,
contrast, Gaussian envelope, and target position. It is an independent
consumer module of `pu-007/gaborsight-science`: it has its own `moon.mod`,
depends only on the published Science package, and does not import Lab,
Rabbita, a browser runtime, or any private Science source.

| | |
|---|---|
| Module | `gaborsight-consumers/gabor-stimulus-cli` (standalone, not published separately) |
| Science requirement | `pu-007/gaborsight-science@0.5.0` (published registry API) |
| Verified toolchain | `moon 0.1.20261218`, `moonc v1.0.0-rc3+59b6157b9` |
| Verified target | `native` on Windows (MSVC; see the Science Quickstart for the MSVC shell) |
| Tests | `moon test --deny-warn` (7 unit tests) |
| Public APIs used | `geometry.Display`, `photometry.LinearLight`, `frame.generate_layout`, `frame.pixel_limit`, `gabor.GaborError` (for error text) |

## What it produces

- Binary P5 PGM (`P5\n<width> <height>\n255\n` followed by row-major 8-bit
  gray codes) or raw `.gray8` bytes with no header.
- A deterministic JSON manifest beside each output with every parameter needed
  to re-run the render: display size and distance, background linear light,
  quantization mode, target parameters, requested and actual target centre,
  per-target pixel window, format, and file byte size.
- One target, a batch sweep over frequency × direction × phase × contrast, or
  a positioned multi-target layout described in JSON.

Gray values are Science's sRGB-encoded 8-bit codes after linear-light
combination and quantization; they are not `round(255 * linear_light)`. Use
the manifest's linear parameters and the public Science API when a downstream
tool needs linear samples rather than encoded bytes.

## Quickstart (under 5 minutes)

From this directory (it is a normal MoonBit module, so `moon` resolves
`pu-007/gaborsight-science@0.5.0` from Mooncakes into `.mooncakes/`):

```bash
moon run cmd -- --help
moon run cmd -- single --output out.pgm
moon run cmd -- single --frequency-cpd 4 --direction-deg 45 --contrast 0.3 --output tilted.pgm
moon run cmd -- batch --width-px 128 --height-px 128 \
  --frequencies 2,4 --directions 0,45 --phases 0 --contrasts 0.4 \
  --output-dir out-batch
```

The first `single` command writes a 256×256 PGM and its manifest:

```text
wrote out.pgm (256x256, pgm, 65551 bytes)
manifest out.pgm.manifest.json
```

Default parameters are `--width-px 256 --height-px 256 --frequency-cpd 2
--direction-deg 0 --phase-deg 0 --contrast 0.4 --sigma-u-deg 0.25
--sigma-v-deg 0.5 --x-deg 0 --y-deg 0 --background 0.5 --mode nearest
--format pgm --reference-mm 600 --reference-px 5100 --distance-mm 600`.
The 255-byte `bytes` count difference from `256*256 = 65536` is the 15-byte
PGM header for a 256-pixel width. The centre pixel of the default 256×256
frame is 218 when nearest quantization is used (the same documented centre
value as Science's own 5×5 example).

To use the module from a clean copy outside the Science checkout:

```bash
cp -r consumers/gabor-stimulus-cli ~/my-gabor-cli
cd ~/my-gabor-cli
MOON_WORK=off moon test --deny-warn
MOON_WORK=off moon run cmd -- single --output clean.pgm
```

There is no local path in `moon.mod`; `MOON_WORK=off` prevents an enclosing
workspace manifest from changing dependency resolution.

## Commands and options

### `single`

Renders one target. If `--x-deg` or `--y-deg` is non-zero, the target window is
the largest integer rectangle centred on the requested pixel position that
fits inside the canvas; the manifest records both the requested and actual
(rounded to the pixel-centre grid) position. A target centre outside the
canvas is rejected with a message naming the canvas.

| Option | Default | Meaning |
|---|---:|---|
| `--output`, `-o` | required | Stimulus file path |
| `--manifest` | `<output>.manifest.json` | Manifest path |
| `--width-px`, `--height-px` | `256` | Canvas size in buffer pixels; area must not exceed `frame.pixel_limit() = 4194304` |
| `--frequency-cpd` | `2` | Spatial frequency in cycles/degree, finite and > 0 |
| `--direction-deg` | `0` | Carrier direction counterclockwise from +x; finite degrees |
| `--phase-deg` | `0` | Additive cosine phase; finite degrees |
| `--contrast` | `0.4` | Nominal Michelson contrast in `[0, 1]` |
| `--sigma-u-deg`, `--sigma-v-deg` | `0.25`, `0.5` | Gaussian envelope standard deviations along and perpendicular to the carrier |
| `--x-deg`, `--y-deg` | `0`, `0` | Target centre offset from image centre, right/up positive, abs(angle) < 90 |
| `--background` | `0.5` | Linear background light in `[0, 1]` |
| `--mode` | `nearest` | `nearest` or `bayer4` |
| `--format` | `pgm` | `pgm` (P5 header) or `gray8` (raw bytes) |
| `--reference-mm`, `--reference-px`, `--distance-mm` | `600`, `5100`, `600` | Display geometry: a physical reference span and its buffer pixels at a viewing distance |

### `batch`

Renders the Cartesian product in the fixed order frequency → direction → phase
→ contrast, with zero-padded names `gabor-000.pgm`, `gabor-001.pgm`, ... and
`manifest.json` inside the output directory. Each item keeps the single target
position, envelope, display, size, background, mode, and format. At most 4096
items are accepted per invocation.

| Option | Default | Meaning |
|---|---:|---|
| `--output-dir`, `-O` | required | Directory for images and default `manifest.json` |
| `--manifest` | `<output-dir>/manifest.json` | Manifest path |
| `--frequencies`, `--directions`, `--phases`, `--contrasts` | `2`, `0`, `0`, `0.4` | Comma-separated sweep values |
| `--sigma-u-deg`, `--sigma-v-deg`, `--x-deg`, `--y-deg` | as above | Fixed envelope and position for every item |
| image/display options | as above | Same as `single` |

### `layout`

Reads a small JSON configuration. It supports one or many positioned targets;
targets are composited in linear light by `frame.generate_layout` where their
windows overlap.

```json
{
  "width_px": 256,
  "height_px": 256,
  "background": 0.5,
  "mode": "bayer4",
  "format": "pgm",
  "display": { "reference_mm": 600, "reference_px": 5100, "distance_mm": 600 },
  "targets": [
    { "frequency_cpd": 2, "direction_deg": 0, "phase_deg": 0, "contrast": 0.5,
      "sigma_u_deg": 0.25, "sigma_v_deg": 0.25, "x_deg": -0.75, "y_deg": 0.5 },
    { "frequency_cpd": 4, "direction_deg": 90, "phase_deg": 90, "contrast": 0.35,
      "sigma_u_deg": 0.2, "sigma_v_deg": 0.4, "x_deg": 0.75, "y_deg": -0.5 }
  ],
  "output": "samples/two-targets.pgm",
  "manifest": "samples/two-targets.manifest.json"
}
```

Only `targets` is required. Every target field falls back to the `single`
defaults. `output` in the file can be overridden by `--output`; `manifest` can
be overridden by `--manifest`. Unknown fields are ignored so a config can
carry notes. Invalid JSON types, missing targets, non-finite values, or
out-of-canvas positions are reported as errors.

## Samples and actual output

All sample files in `samples/` were produced by the committed commands:

```bash
cd consumers/gabor-stimulus-cli
moon run cmd -- single --output samples/minimal.pgm --manifest samples/minimal.manifest.json
moon run cmd -- batch --width-px 128 --height-px 128 \
  --frequencies 2,4 --directions 0,45 --phases 0 --contrasts 0.4 \
  --output-dir samples/batch
moon run cmd -- layout --config samples/two-targets.json
```

| File | Size | Contents |
|---|---:|---|
| `samples/minimal.pgm` | 65,551 B | 256×256 default centred Gabor, nearest quantization |
| `samples/minimal.manifest.json` | 1,105 B | Replayable default manifest |
| `samples/batch/gabor-000.pgm` | 16,399 B | 2 cpd, 0°, phase 0, contrast 0.4 |
| `samples/batch/gabor-001.pgm` | 16,399 B | 2 cpd, 45°, phase 0, contrast 0.4 |
| `samples/batch/gabor-002.pgm` | 16,399 B | 4 cpd, 0°, phase 0, contrast 0.4 |
| `samples/batch/gabor-003.pgm` | 16,399 B | 4 cpd, 45°, phase 0, contrast 0.4 |
| `samples/batch/manifest.json` | 2,945 B | Batch parameter manifest |
| `samples/two-targets.pgm` | 65,551 B | 256×256 two-target layout, Bayer4 |
| `samples/two-targets.manifest.json` | 1,657 B | Per-target windows and centres |

Example of the manifest entry for the default single render (the committed
file is identical apart from its `file` path):

```json
{
  "schema": "gabor-stimulus-manifest-v1",
  "consumer": "gabor-stimulus-cli",
  "consumer_version": "0.1.0",
  "science_module": "pu-007/gaborsight-science",
  "science_version_tested": "0.5.0",
  "image": {
    "width_px": 256, "height_px": 256, "background_linear": 0.5,
    "mode": "nearest", "format": "pgm",
    "display": { "reference_mm": 600, "reference_px": 5100, "distance_mm": 600,
                 "px_per_mm": 8.5, "scale_px": 5100 }
  },
  "entries": [{
    "index": 0, "file": "samples/minimal.pgm", "format": "pgm", "bytes": 65551,
    "targets": [{
      "frequency_cpd": 2, "sigma_u_deg": 0.25, "sigma_v_deg": 0.5,
      "direction_deg": 0, "phase_deg": 0, "contrast": 0.4,
      "requested_x_deg": 0, "requested_y_deg": 0,
      "center_x_deg": 0, "center_y_deg": 0,
      "window_px": { "left_px": 0, "top_px": 0, "width_px": 256, "height_px": 256 }
    }]
  }]
}
```

The manifest is deterministic (two runs produce byte-identical JSON) and
contains no absolute paths or timestamps.

### Stimulus plate

![Four actual Gabor outputs: 2 cpd 0°, 2 cpd 45°, 4 cpd 0°, 4 cpd 45°](../../docs/images/independent-consumers-gabor.png)

*Actual `samples/batch/gabor-000..003.pgm` pixels, assembled by the module's
standard-library-only contact-sheet tool (292×292 PNG, four 128×128 panels on a
12 px border). The panel order is left-to-right, top-to-bottom:*

| Panel | File | Frequency | Direction | Phase | Contrast |
|---|---|---:|---:|---:|---:|
| Top-left | `gabor-000.pgm` | 2 cpd | 0° | 0° | 0.4 |
| Top-right | `gabor-001.pgm` | 2 cpd | 45° | 0° | 0.4 |
| Bottom-left | `gabor-002.pgm` | 4 cpd | 0° | 0° | 0.4 |
| Bottom-right | `gabor-003.pgm` | 4 cpd | 45° | 0° | 0.4 |

Rebuild the plate from the PGM samples with the included MoonBit tool:

```bash
cd consumers/gabor-stimulus-cli
moon run tools/sheet -- ../../docs/images/independent-consumers-gabor.png \
  samples/batch/gabor-000.pgm samples/batch/gabor-001.pgm \
  samples/batch/gabor-002.pgm samples/batch/gabor-003.pgm
```

The same tool can be used as a quick visual inspection helper for any P5
gray8 PGM files produced by the CLI.

## Errors

Invalid inputs exit with status 2 and write `error: ...` to standard error
without creating partial output files. Representative cases:

| Input | Actual message |
|---|---|
| `single --frequency-cpd 0 --output bad.pgm` | `error: frequency_cpd must be greater than 0, got 0` |
| `single --contrast 1.5 --output bad.pgm` | `error: contrast must lie in [0, 1], got 1.5` |
| `single --background -0.1 --output bad.pgm` | `error: background must lie in [0, 1], got -0.1` |
| `single --width-px 4096 --height-px 1025 ...` | `error: image area 4198400 pixels exceeds the Science frame limit 4194304` |
| `single --width-px 64 --height-px 64 --x-deg 40 ...` | `error: x_deg position lies outside the 64px canvas; use a larger canvas or a smaller offset` |
| `single --mode gaussian ...` | `error: unknown quantization mode 'gaussian' (expected nearest or bayer4)` |
| `batch --frequencies 2,,4 ...` | `error: --frequencies contains an empty value` |
| high frequency beyond Nyquist, e.g. `--frequency-cpd 100` at the default display | `error: render: target 0: horizontal sampling: stimulus is undersampled at the requested display (...)` |
| layout JSON without targets | `error: config.targets is required` |
| layout JSON with `"frequency_cpd": "fast"` | `error: targets[0].frequency_cpd must be a JSON number` |

[Argparse](https://docs.moonbitlang.com/) also rejects unknown options and
missing required options with its standard usage text and exit status 2.

## Tests

```bash
moon fmt --check
moon check --deny-warn
moon test --deny-warn
```

The 7 tests cover the documented 5×5 centre byte (218), PGM/raw byte identity,
deterministic batch order and names, manifest JSON fields, field-specific
validation errors, off-centre window bounds, and JSON layout parsing
(including invalid inputs). The contact-sheet package has no tests; its output
is checked by reading the generated plate.

## Science API and version boundary

This module imports only `@geometry`, `@photometry`, `@frame`, and `@gabor`
message types from `pu-007/gaborsight-science@0.5.0`. It uses the public
`Display`, `LinearLight`, `generate_layout`, `PlacedTarget`, `Target`,
`Window`, `Mode`, and `pixel_limit` API; it never reads private Science
modules or package internals.

- Verified against the **published Mooncakes 0.5.0** package in a clean copied
  directory with `MOON_WORK=off` (`moon tree --json` reports
  `source.kind = "registry"`, tests 7/7).
- Also compiled and tested against the **0.6.0 candidate source** through a
  temporary `moon.work` workspace whose Science member was a source copy
  (`source.kind = "local"`, version 0.6.0, tests passed). No 0.6.0-only symbol
  is called, so after 0.6.0 is published the switch is just:

  ```bash
  moon add pu-007/gaborsight-science@0.6.0
  moon test --deny-warn
  ```

- Until a release is published, source isolation is explicit: create a
  temporary `moon.work` listing a local Science source copy and this module as
  members, run there, and never commit the local path or call `moon add` with
  a file path. A `MOON_WORK=off` run must resolve the registry version; it
  cannot silently use the local source.

See [docs/independent-consumers.md](../../docs/independent-consumers.md)
for the verification log and the broader ecosystem survey.
