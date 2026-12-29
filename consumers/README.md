# Independent consumer modules

These directories are standalone MoonBit modules that consume the published
`pu-007/gaborsight-science@0.5.0` package from Mooncakes. They are excluded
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
local sources. For verifying against an unpublished candidate source, use an
explicit temporary `moon.work` workspace with a source copy; never commit local
paths. Both consumers were verified against Mooncakes `0.5.0` (registry, tests
7/7 and 6/6) and against the `0.6.0` candidate source through a temporary
workspace (tests passed). A 0.6.0-only `photometry.contrast_sensitivity` probe
was verified separately and fails against 0.5.0 with `E4021`.

See [docs/independent-consumers.md](../docs/independent-consumers.md) for the
version matrix, package exclusion check, actual output samples, and dated
Mooncakes ecosystem survey.
