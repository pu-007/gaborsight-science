# Build, Review, and Release

[简体中文](zh-CN/maintenance.md) · [Documentation](README.md) · [Proofs](proof.md) · [CI workflow](https://github.com/pu-007/gaborsight-science/blob/main/.github/workflows/ci.yml)

Use one writer per repository and start in an independent worktree based on current `origin/main`. Check `git worktree list`, `git status -sb`, and `git remote -v`. Fetch `origin main`, compare `git rev-parse HEAD origin/main`, and record the full baseline SHA and the smallest failing input. Run `moon version --all` and `moon tree` to confirm the toolchain and module.

Before pushing, run these commands from the repository root with `moon 0.1.20261218` and `moonc v1.0.0-rc3`, a native C compiler, Node.js, Python 3.10+, Z3, `unzip`, and `sha256sum`.

```sh
moon fmt
moon fmt scripts/release.mbtx
moonx scripts/docs.mbtx
moonx scripts/release.mbtx check
```

`check` runs formatting, four-backend checks and tests, the native build, offline release tests, and the generated interface diff. It checks fresh proof reports, compares native and JS spacing against [the rational reference](../validation/spacing.py), and compares the synthetic frames with [the independent frame reference](../validation/frame.py). It compares the extracted ZIP byte for byte with tracked distribution files. Repository metadata, agent instructions and standalone consumers are excluded. It checks links in the extracted documentation and requires the install command in both languages of the README and Quickstart to match `moon.mod`. Review the candidate's documentation links, images, license, and interface changes before release.

`moonx scripts/docs.mbtx` is the standalone documentation gate: it checks local
links and Markdown heading anchors, image paths, example/command path tokens
(`examples/`, `validation/`, `docs/images/`, `scripts/`, `two_interval/`),
GitHub-Flavored Markdown table column counts, balanced code fences, and the
English/Chinese pairs in [`docs/translations.tsv`](translations.tsv) (both
files must exist and link to each other). It uses only the MoonBit standard
library and exits nonzero on any missing target. Run it after editing
Markdown or translation pairs; local layout limitations do not require it,
while the CI workflow runs it on every push.

The spacing reference compares four finite values against `Fraction(n, 6)`. Each value may differ by at most one unit in the last place of its reference double. On 2026-12-18, native and JS each reported a maximum absolute error of `7.4e-17` degrees. These are synthetic inputs.

RC3 reports `pub_struct_all_private` for the former declarations of `Display` and `Gabor`. Their generated interfaces now declare abstract types. External callers can name both types and use the existing constructors and methods. Fields remain package-private. The other generated interface changes are the toolchain's header text.

Before pushing, use `git ls-remote origin refs/heads/main` to check the live ref. If main advanced, fetch and review the changes, then incorporate them and repeat the checks. Push with `git push origin HEAD:main`. Confirm the full remote SHA and the Science push workflow for that exact commit with `gh run list --workflow ci.yml --branch main --event push --commit SHA`. Hand the SHA, failing input, commands, results, and limits to `gs-lead` for independent review. Use follow-up commits for fixes and repeat the checks.

## Mooncakes Release

Run the release script from the repository root. The module is `pu-007/gaborsight-science`. A release author needs GitHub CLI access to Science CI, a Mooncakes login as `pu-007`, and maintainer authorization for the operation, version, and full 40-character Git SHA. A maintainer can complete `moon login` interactively if the account needs to be set up.

```sh
moonx scripts/release.mbtx
moonx scripts/release.mbtx check
moonx scripts/release.mbtx verify VERSION
moonx scripts/release.mbtx dry-run VERSION SHA
moonx scripts/release.mbtx publish VERSION SHA --confirm-publish
```

- The first two commands run the same local checks and inspect the generated ZIP in a temporary directory.
- `verify` reads the live versions and exact metadata from Mooncakes. It runs `moon add pu-007/gaborsight-science@VERSION` in a new temporary module, checks that MoonBit resolved that exact registry dependency, and runs the installed archive's spacing example as consumer code against the public package. MoonBit may reuse its source cache.
- `dry-run` checks the candidate ZIP before submitting it to Mooncakes for preflight. The script checks the manifest version, clean worktree, expected HEAD and live `origin/main`, the successful Science main push workflow for that SHA, the logged-in account, and the absence of the requested version from the live version list. Any existing version, including a deprecated version, blocks submission. HTTP 202 means the preflight was accepted.
- `publish` requires the confirmation flag and runs preflight before rechecking the ZIP checksum, HEAD, and live `origin/main`. It sends the formal request once and requires HTTP 200 before checking the published checksum and performing the `verify` installation. Any nonzero exit or unexpected response stops the operation. After a network failure, unexpected status, or failed readback, use `verify VERSION` to investigate before considering any further action. The script never retries a publication request. An unavailable registry response leaves absence unconfirmed.

The script suppresses raw authentication and registry command output. Only reviewed release metadata and fixed status messages are printed for those commands. Git tags, GitHub Releases, permission changes, and Lab dependency updates are separate operations.

### First Release Evidence

Mooncakes lists `pu-007/gaborsight-science@0.1.0`, first published on 2026-12-23 from [`1c5ae7764b2d479d2c2916fbb76e544935b936f0`](https://github.com/pu-007/gaborsight-science/commit/1c5ae7764b2d479d2c2916fbb76e544935b936f0). The [first release's main push CI](https://github.com/pu-007/gaborsight-science/actions/runs/51251706664) passed. `moonx scripts/release.mbtx verify 0.1.0` confirmed the registry source and SHA-256 `3e3f28d787801c1f2297cbf00a82730370e8aa13855a20d00ccdf3d081c9b314`. The installed public example produced four native results with a maximum absolute error of `7.4e-17` degrees. This installation check covers spacing in a fresh consumer module. See [Lab’s isolated source builds](validation.md#lab-隔离源码复验) for the separate Lab evidence.

### 0.2.0 Release Evidence

`pu-007/gaborsight-science@0.2.0` was published on 2026-12-29 01:38 Beijing time (registry `created_at` `2026-12-28T17:38:15Z`) from [`f2a2544f77ebb99cfb21debd5b038f1bfaa41a6a`](https://github.com/pu-007/gaborsight-science/commit/f2a2544f77ebb99cfb21debd5b038f1bfaa41a6a). The [same-commit main push CI](https://github.com/pu-007/gaborsight-science/actions/runs/52346547076) passed. Preflight returned HTTP 202, the formal upload returned HTTP 200, and `moon view` reported SHA-256 `303d302d0f223dbb4fcb281a8a37b4fec3660b8e5371053ef3f9a33703cde689`, MIT, and 166 files. This release added multi-target layout and `ContrastPair`. The release script installed the package in a temporary consumer and ran the spacing example (four rows, maximum absolute error `7.4e-17` degrees).

### 0.3.0 Release Evidence

`pu-007/gaborsight-science@0.3.0` was published on 2026-12-29 01:54 Beijing time (registry `created_at` `2026-12-28T17:54:14Z`) from [`af3f6548466c13a05e175d522f3a68bdeac87b43`](https://github.com/pu-007/gaborsight-science/commit/af3f6548466c13a05e175d522f3a68bdeac87b43). The [same-commit main push CI](https://github.com/pu-007/gaborsight-science/actions/runs/52351510576) passed. Preflight returned HTTP 202, the formal upload returned HTTP 200, and `moon view` reported SHA-256 `b2720daf8f7039d9089de9b42853895a8cc9546b0e77491ce6d83daa5cf19596`, MIT, and 173 files. This release added the deterministic geometric staircase session, explicit stop reasons and threshold estimate. Four backends each passed 116 tests, and the release script installed the package in a temporary consumer and ran the spacing example.

### 0.4.0 Release Evidence

`pu-007/gaborsight-science@0.4.0` was published on 2026-12-29 12:19 Beijing time (registry `created_at` `2026-12-29T04:19:32Z`) from [`b7f30bc2f9174d14f38c116fab7249360beae834`](https://github.com/pu-007/gaborsight-science/commit/b7f30bc2f9174d14f38c116fab7249360beae834). The [same-commit main push CI](https://github.com/pu-007/gaborsight-science/actions/runs/52447443974) passed. Preflight returned HTTP 202, the formal upload returned HTTP 200, and `moon view` reported SHA-256 `f4b89570c5fea6a2f45fb04edc95724c27c3df6e3f1f67155501f0470b0404f6`, MIT, and 191 files. This release added the `crowding` five-by-five Tumbling E array package and the `moving_gabor` three-Gabor direction package with checked layouts, renderers, runnable examples and independent Python references. Four backends each passed 126 tests; the release script compared both new examples with the independent references and installed the package in a temporary consumer.

### 0.5.0 Release Evidence

`pu-007/gaborsight-science@0.5.0` was published on 2026-12-29 14:09 Beijing time (registry `created_at` `2026-12-29T06:09:23Z`) from [`542278472aa2fcfddd4bd92305ab70de95037bfb`](https://github.com/pu-007/gaborsight-science/commit/542278472aa2fcfddd4bd92305ab70de95037bfb). The [same-commit main push CI](https://github.com/pu-007/gaborsight-science/actions/runs/52461557658) passed. Preflight returned HTTP 202, the formal upload returned HTTP 200, and `moon view` reported SHA-256 `44739b47b25f5a021ca83d9e1c8a21d313e17820ea76297964e2ee13eadfa869`, MIT, and 205 files. This release added the linear staircase step domain (`StepDomain::Linear` with positive additive steps), the deterministic simulated observer and session simulation (`observer`), and the deterministic Weibull likelihood fit (`fit`), with the runnable `examples/psychometric` and its independent Python reference. Four backends each passed 134 tests; the release script compared both staircase/psychometric examples with independent references, verified 22 formal proof goals, and installed the package in a temporary consumer.

### 0.6.0 Release Evidence

[Line 11 of the release source README](https://github.com/pu-007/gaborsight-science/blob/9687f4c82bc9e3dfa822293c0aaa899fa19de201/README.md#L11) still pointed to `0.5.0` at packaging time. The installation instructions changed after publication in [14b5a68](https://github.com/pu-007/gaborsight-science/commit/14b5a68033bdd9eaa85b5d14ef9ef6cadb8faf5c). The archived `0.6.0` API returns 2 for `contrast_sensitivity(threshold=0.5)`. Version `0.5.0` fails to compile that call with `E4021`.

`pu-007/gaborsight-science@0.6.0` was published on 2026-12-30 11:27 Beijing time (registry `created_at` `2026-12-30T03:27:32Z`) from [`9687f4c82bc9e3dfa822293c0aaa899fa19de201`](https://github.com/pu-007/gaborsight-science/commit/9687f4c82bc9e3dfa822293c0aaa899fa19de201). The [same-commit main push CI](https://github.com/pu-007/gaborsight-science/actions/runs/52651553376) passed. Preflight returned HTTP 202, the formal upload returned HTTP 200, and `moon view` reported SHA-256 `3d93a390fec88943ae62afce25046cdbdcfb6a5d40a143d06a079dd14ca64ffc`, MIT, 362 files and 961,355 bytes. This release added `photometry.contrast_sensitivity`, bilingual tutorials and validation documentation, frame/memory benchmarks and independent consumers. Four backends each passed 139 tests; 22 formal proof goals, the independent frame/demo references and the two project consumers were checked; `moonx scripts/release.mbtx verify 0.6.0` installed the registry package in a temporary consumer and ran the spacing example (maximum absolute error `7.4e-17` degrees). The non-publishable `consumers/` examples are excluded from the archive.

### 0.6.1 Release Evidence

[Mooncakes 0.6.1](https://mooncakes.io/docs/pu-007/gaborsight-science@0.6.1) was published on 2026-12-31 at 03:53:55 UTC from [`248ecf95255b91c4d6a0b6ed0cbfb8f075c48acf`](https://github.com/pu-007/gaborsight-science/releases/tag/v0.6.1) after [main push CI](https://github.com/pu-007/gaborsight-science/actions/runs/52894801362). Preflight returned HTTP 202 and publication returned HTTP 200. The MIT archive contains 364 files (1,012,115 bytes), SHA-256 `d6a63f908ab72ed85bbd9bf7fa32321c81e66c66c8a26d11174b011db6d270ed`. Every extracted file matched the release source. A fresh install printed 2 for the README example. The [consumers](independent-consumers.md) passed 7/7 and 6/6.

Run `moon test scripts/release.mbtx --deny-warn` to reproduce the offline release regression. The fixtures cover argument and confirmation errors, existing and deprecated versions, unavailable metadata, failed preflight, a formal response of HTTP 202, ambiguous responses, and the order through HTTP 200 and readback. The fixtures use in-memory responses and run without endpoints or credentials. The offline fixtures do not call real endpoints; authorized releases exercise those paths separately.
