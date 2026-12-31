# Contributing to GaborSight Science

[Home](README.md) · [Quickstart](docs/quickstart.md) ·
[Maintenance](docs/maintenance.md) · [Documentation map](docs/README.md)

Science is a standalone MoonBit library. Changes should keep the calculation
packages independent of a browser, DOM, database, host clock, or application
state. Please open an issue with a minimal synthetic reproduction before
proposing a large API change; this repository is maintained with direct
fast-forward pushes to `main`, so coordinate with the maintainer rather than
opening an unsolicited pull request.

## Development setup

Use the verified toolchain (`moon 0.1.20261218`, `moonc v1.0.0-rc3`), a native
C compiler, Node.js, Python 3.10+, and (on Linux/WSL for proofs)
`z3-solver==4.15.4.0`. Follow [docs/quickstart.md](docs/quickstart.md) for the
first checkout and frame check.

```sh
moon fmt --check
moon check --target all --deny-warn
moon build
moon test --target all --deny-warn
moonx scripts/docs.mbtx
moonx validation/prove.mbtx
```

Windows native builds require the MSVC x64 environment described in
[the Quickstart](docs/quickstart.md#windows-native-builds). Proofs and the
Linux/WSL checks remain Linux-side. macOS is not currently verified.

## What to include

- Keep units and domains explicit (`Spacing`, checked constructors, typed
  errors); do not let one number silently stand for λ, σ, degrees, or pixels.
- Add a black-box regression or executable `.mbt.md` example for public
  behavior. Numerical changes need an independent reference, stated tolerance,
  and a failing counterexample where applicable.
- Update the Chinese and English documentation together when a public symbol or
  example changes, and keep generated `.mbti` files reviewed through `moon info`.
- Use synthetic inputs only. Do not attach real participant records, personal
  data, credentials, or unlicensed third-party assets.
- Preserve the boundary between software checks and clinical/device claims.

## Issue reports

Use [the issue template](https://github.com/pu-007/gaborsight-science/blob/main/.github/ISSUE_TEMPLATE.md) or provide: repository
commit, toolchain, target, command, smallest synthetic input, expected result,
actual result, and which published version (`0.6.0`, `0.5.0`, ...) or `main`
source commit the issue affects. See [docs/provenance.md](docs/provenance.md) for source and
third-party material rules.

## Release and compatibility

Maintainers run `moonx scripts/release.mbtx check` locally and update
[CHANGELOG.md](CHANGELOG.md) before any authorized release. `dry-run` and
`publish` require explicit maintainer authorization for the version and full
commit SHA; see [docs/maintenance.md](docs/maintenance.md#mooncakes-release).
