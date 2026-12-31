# Independent consumer modules

These directories are standalone MoonBit modules that consume the published
`pu-007/gaborsight-science@0.6.1` package from Mooncakes. They are excluded
from the Science package archive by the repository root `.moonignore` and do
not modify the library's public API, examples, or performance benchmarks.

| Module | Purpose | README | Tests |
|---|---|---|---|
| `gabor-stimulus-cli/` | Gabor stimulus generator: `single`, `batch`, `layout`; PGM/gray8 + JSON manifest | [README](gabor-stimulus-cli/README.md) | 7 |
| `psychophysics-sim/` | Configurable observer/staircase simulation, JSON/CSV summary, trajectory, fit check | [README](psychophysics-sim/README.md) | 6 |

Run tests inside each module:

```bash
cd gabor-stimulus-cli && moon fmt --check && moon check --deny-warn && moon test --deny-warn
cd ../psychophysics-sim && moon fmt --check && moon check --deny-warn && moon test --deny-warn
```

For clean registry verification, copy a consumer directory outside this
repository and run with `MOON_WORK=off` so an enclosing workspace cannot inject
local sources; never commit local paths. Both consumers are verified against
Mooncakes `0.6.1` (2026-12-31) and `0.6.0` (2026-12-30), each with
7/7 and 6/6 passing tests. The
2026-12-29 verification against registry `0.5.0` (also 7/7 and 6/6) remains
the compatibility record. `photometry.contrast_sensitivity` is available in
`0.6.0`; calling it against `0.5.0` fails with `E4021`.

See [docs/independent-consumers.md](../docs/independent-consumers.md) for the
version matrix, package exclusion check, actual output samples, and dated
Mooncakes ecosystem survey.
