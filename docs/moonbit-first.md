# MoonBit-first implementation ledger

[Documentation index](README.md) · [Full file inventory](moonbit-first-inventory.tsv) · [简体中文摘要](#简体中文摘要)

This note records the Python and MoonBit implementation ledger for
GaborSight Science at commit `17e22c55bc4c6c2b14a7e6e4c665f49654579ce3`.
That commit is the audited baseline `dc0dd313d01a21616919078bc8cda85b620ba326`
plus the staircase-robustness figure correction; the following docs-only
commit adds this note, the index links and the TSV without changing code.
The complete per-file ledger
is [`docs/moonbit-first-inventory.tsv`](moonbit-first-inventory.tsv): 243 rows
covering all 47 Python files and all 196 MoonBit-family files.

All sizes below are **Git blob bytes** read from `git ls-tree -r -l HEAD`
(not working-tree sizes affected by CRLF). SHA-256 values in the TSV are
computed from `git cat-file blob` bytes. The inventory has one row per file
with language, role, disposition, static callers/entry, repository references,
a guarded failure sample, replacement status and notes.

## Figure source correction (part of this audit)

`validation/staircase_robustness_figure.py` previously plotted trajectory
points with `trial - 1`, placed tick labels with `tick`, and clamped the final
tick to the plot edge. That made tick `0` sit under trial 1 and tick `10` sit
at the trial-11 x coordinate (`624.4`), while the trial-10 point was at
`618.0`.

The renderer now uses one 1-based mapping for both points and ticks:
`x = bx0 + bw * (trial - 1) / (max_trial - 1)`. For the 60-trial series the
ticks are `1, 10, 20, 30, 40, 50, 60`; ticks 1, 10 and 60 are `560.0`, `618.0`
and `940.0`, exactly matching the trial-1, trial-10 and trial-60 data points.
Trial 11 remains distinct at `624.4`. Output bytes use LF on every platform.
The plotted values, 200-seed sample scope and the rule that a trial includes
every session entering that valid trial (including sessions that end there)
are unchanged; the same session means are used as before.

`validation/staircase_robustness_figure_test.py` parses generated and committed
SVG coordinates and asserts the alignment plus the 10/11 distinction. It runs
in CI after `validation/benchmark_test.py`, and both input-file and stdout
modes produce identical LF-only SVG bytes.

## Language ledger

### Python — 47 files, 368,946 Git blob bytes

Baseline `dc0dd31` had 46 Python files and 363,834 bytes; this branch adds the
2-test coordinate regression file and the small renderer correction.

| Role group | Files | Bytes | Disposition |
|---|---:|---:|---|
| Independent references, validators and fixture calculators | 28 | 194,701 | keep |
| Figure builders and shared SVG style helper | 13 | 124,467 | keep; I/O dedup candidate only |
| Regression tests (`benchmark_test.py`, `staircase_robustness_figure_test.py`) | 2 | 14,274 | keep |
| Heavy/optional memory and external comparison drivers | 4 | 35,504 | keep (opt-in) |
| **Total** | **47** | **368,946** | |

Python is deliberately the independent-code side of the ledger. Numerical,
pixel, format and negative-control validators stay Python so they can check
MoonBit output without sharing MoonBit implementation code. Shared local
modules are `frame.py` (imported by four validators), `weibull_fit.py` (three),
`numpy_gabor.py` (two), `figure_style.py` (seven figure builders), `figures.py`
(one), `geometry.py` (one), `frame_audit.py` (one) and `benchmark.py` (one test).
Every `.py` file is listed with its static call points, repository
CI/docs/release references, failure sample and `keep` disposition in
[`moonbit-first-inventory.tsv`](moonbit-first-inventory.tsv). No Python file
is deleted, hidden from the count, or merged into MoonBit statistics.

### MoonBit family — 196 files, 580,038 Git blob bytes

| Scope | Files | Bytes | Entry / coverage |
|---|---:|---:|---|
| Published library implementation plus public contract/spec source (`*.mbt`) | 31 | 109,250 | `moon test --target all --deny-warn` |
| Library `moon.pkg` manifests plus generated `pkg.generated.mbti` | 26 | 19,181 | `moon check/build`; `moon info --target all` |
| Core tests (23 black-box, 2 white-box) | 25 | 136,017 | `moon test --target all --deny-warn` |
| Checked package documentation (`*.mbt.md`) | 5 | 35,235 | `moon test --target all --deny-warn` (`mbt check`) |
| Proof models (`*.mbtp`) plus proof helper (`frame/proof_int.mbt`) | 4 | 8,640 | `moonx validation/prove.mbtx` |
| Native MoonBit `.mbtx` scripts | 4 | 43,129 | `moonx scripts/docs.mbtx`, `scripts/release.mbtx`, `validation/prove.mbtx`, `validation/two_interval_figure.mbtx` |
| Runnable examples (`examples/*`: 26 `.mbt`, 25 manifests, 25 `.mbti`) | 76 | 116,391 | `moon run examples/<name>`; CI reference jobs |
| Standalone consumers (`consumers/*`: 12 `.mbt`, 5 manifests, 5 `.mbti`, 2 `moon.mod`) | 24 | 111,826 | isolated consumer CI; excluded by `.moonignore` |
| Root `moon.mod` | 1 | 369 | module metadata |
| **Total** | **196** | **580,038** | |

The 12 `*_spec.mbt` files are production contract/spec source (they declare
public errors/types and real functions), not test fixtures. Generated `.mbti`
files are counted separately from handwritten MoonBit and never edited by hand.
`.mbtx` scripts are real MoonBit automation; `.mbt.md` files are checked docs;
`moon.pkg`/`moon.mod` are toolchain manifests, not MoonBit code.

## GitHub language observation and attribute rule

At baseline `dc0dd31`, `gh api repos/pu-007/gaborsight-science/languages`
returned:

```json
{"Python":363834,"MoonBit":352533,"JavaScript":1797}
```

The local baseline Python Git-blob sum is also 363,834 bytes, so the Python
figure agrees. The local MoonBit-family ledger (580,038 bytes) includes
generated `.mbti`, manifests, tests, examples, consumers, checked docs and
proof models; it is a different denominator from GitHub's language-detection
total and is not substituted for it.

**Integration audit (P62-20261230-01, 2026-12-30).** The MoonBit API figure is
also an exact subset, not only a different denominator. Local `*.mbt` 457,467 +
`moon.mod` 943 + `moon.pkg` 6,413 = 464,823 bytes. Linguist
`documentation.yml` excludes `^[Ee]xamples/`; this repository's `examples/`
holds `.mbt` 108,680 + `.pkg` 3,610 = 112,290 bytes. 464,823 − 112,290 =
352,533, exactly the API value (generated `pkg.generated.mbti`, 28,324 bytes,
is excluded by generated-file detection). The remaining real MoonBit scripts
are 4 `.mbtx` files, 43,129 bytes: `scripts/docs.mbtx`, `scripts/release.mbtx`,
`validation/prove.mbtx`, `validation/two_interval_figure.mbtx`. Upstream
Linguist `languages.yml` defines MoonBit only for `.mbt` plus the `moon.mod`,
`moon.pkg` and `pkg.generated.mbti` filenames and has no `.mbtx` entry, so
GitHub omits these scripts. This is documented omission (not classification as
another language). A narrow root `.gitattributes` rule was therefore added in
the integration commit: `*.mbtx linguist-language=MoonBit` (the same rule as
Lab). `git check-attr linguist-language -- scripts/docs.mbtx README.md` reports
`MoonBit` for `.mbtx` and `unspecified` for other paths. Expected after push at
`ca0bfa3`: MoonBit 352,533 + 43,129 = 395,662; Python 368,946; JavaScript
1,797. The commit was not pushed, so the remote effect is unverified until a
push; no local `github-linguist` run was possible here (no Ruby/gem, Docker
daemon absent).

## Dispositions and candidates

All 47 Python and 196 MoonBit-family files are retained (`keep`). The
independent numerical/pixel references and their negative examples are kept
separate from the MoonBit implementation; no algorithm was rewritten for this
audit.

Candidates — none implemented before release because no verified net benefit
justifies the churn:

1. **Merge only figure I/O helpers.** `crowding_figure.py` and
   `staircase_robustness_figure.py` still duplicate small `read_lines`/SVG I/O
   helpers already present in `figure_style.py`. A future change may share
   those helpers, but only with byte-for-byte SVG/LF comparison on Windows and
   Linux and without sharing independent numerical validators.
2. **Native pilot after release.** Choose one pure-data helper only (for
   example SVG coordinate assertions or inventory summarisation), run it beside
   the Python path on identical inputs, compare outputs, exit codes and costs,
   then switch callers only after regression. No native pilot is selected now.
   `scripts/docs.mbtx` and `scripts/release.mbtx` already use MoonBit; the
   independent references and heavy Python/NumPy/SciPy/Playwright-adjacent
   tools should remain Python.

No file is confirmed obsolete; no file was removed or archived by this task.

## Verification executed at `17e22c5`

Commands were run from the Science worktree root. Windows tool versions:
`moon 0.1.20261218`, `moonc v1.0.0-rc3+59b6157b9`, Python 3.14.5. WSL Linux
proof tool versions: `moon 0.1.20261207`, `moonc v1.0.0-rc2+ca74ebe6d`,
Z3 4.15.4, Python 3.14.10.

- `moon fmt --check`, `moon fmt --check scripts/release.mbtx`,
  `moon check --target all --deny-warn`, `moon build` exited 0.
- `moon test --target all --deny-warn` passed **139/139 on each target**:
  `native`, `js`, `wasm`, `wasm-gc`.
- `moon info --target all` exited 0 and `git diff --exit-code -- '*.mbti'`
  was empty (no public interface drift).
- `moonx scripts/docs.mbtx` reported 0 errors (links, anchors, images, tables,
  fences and 27 translation pairs).
- `python validation/benchmark_test.py`: 23 tests OK, including negative
  fixtures for NaN tokens, boolean/string statistics and duplicate scenarios.
- `python validation/staircase_robustness_figure_test.py`: 2 tests OK.
- Independent frame reference `validation/frame.py` matched exact `gray8`
  byte-for-byte on all four targets (42,461 bytes each), with injected
  corner/down/transpose/central/reset negative controls detected.
- `validation/frame_audit.py --negative-controls` passed on `native` and
  `wasm`: 11 cases matched the NumPy reference within `1e-12` with exact
  `gray8` bytes; `single_pixel_mutation` and `bayer_phase_reset` were detected.
- Independent simulation references matched on all four targets:
  `examples/staircase_robustness` (32 ensembles × 200 seeds, 114 trajectory
  rows), `examples/staircase_session` (max abs error `2.78e-17`) and
  `examples/psychometric` (max abs error `7.22e-16`).
- `moonx validation/prove.mbtx` on WSL Linux proved 3/3 packages and 22/22
  goals (`frame` 18, `staircase` 2, `two_interval` 2), with zero failures.
- The final candidate ZIP built with `moon package --frozen --target-dir`
  contained 365 entries with `testzip()` clean; the corrected SVG, figure
  test, ledger and TSV matched checkout bytes, and `consumers/` plus cache
  entries were absent as required by `.moonignore`.
- WSL Linux `moonx scripts/release.mbtx check` passed formatting, frozen
  four-target check/build/tests, release-script tests and `moon info`; it then
  stopped at the generated-interface diff solely because Linux `moonc` RC2
  emits the older first-line `.mbti` banner in 38 files, while Windows RC3
  `moon info --target all` produced no diff. The remaining release checks
  (proofs, spacing JS, references and ZIP contents) were exercised separately.

## Rebuild and minimal commands

```sh
# Figure source and coordinate regression
moon run examples/staircase_robustness --target js > /tmp/robustness.out
python validation/staircase_robustness_figure.py /tmp/robustness.out docs/images/staircase-robustness.svg
python validation/staircase_robustness_figure_test.py

# Four-target code/test checks and docs/package checks
moon fmt --check
moon check --target all --deny-warn
moon test --target all --deny-warn
moonx scripts/docs.mbtx
python validation/benchmark_test.py
moon package --list

# Independent frame and simulation comparisons
moon run examples/generate_stimulus --target js | python validation/frame.py
moon run examples/staircase_robustness --target js | python validation/staircase_robustness.py
python validation/frame_audit.py --target native --negative-controls

# Formal proofs (Linux/WSL; Windows proof harness limitation is documented in docs/proof.md)
moonx validation/prove.mbtx
```

## Unverified bounds

- No push, remote CI, Pages deployment, registry upload or release was run;
  the new commit is local-only and must not be described as publicly reachable.
- WSL Linux was used for formal proofs; the full four-target test suite was
  run on Windows, not repeated on Linux.
- The opt-in heavy workflow (extended benchmark, SciPy comparison, full memory
  suite, external NumPy baseline) was not run: SciPy is unavailable in the
  local Windows Python environment. The dedicated `frame_audit.py` NumPy
  negative-control audit was run separately on native and wasm.
- Machine-integer proof targets and a complete RC3 release-script pass were
  not executed; the WSL RC2 gate reached only the known `.mbti` banner diff.
  Only the executed default proof harness, separate references and final ZIP
  inspection are claimed here.

## 简体中文摘要

在提交 `17e22c5`（基线 `dc0dd31` 加阶梯图修正）完成 Science 全部 Python
与 MoonBit 文件分账：Python 47 个文件、368,946 字节；MoonBit 家族 196 个
文件、580,038 字节（含实现/契约、测试、示例、独立消费者、生成接口、清单、
文档示例、证明模型和 `.mbtx` 工具）。逐文件哈希、角色、调用点、引用、失败
样本和保留处置见 [`docs/moonbit-first-inventory.tsv`](moonbit-first-inventory.tsv)。

阶梯图改用 1 起始的统一映射，1/10/60 刻度与对应数据点对齐，10 与 11 明确
分开，数值与 200 种子样本口径不变；SVG 已重建并通过坐标回归测试。
（2026-12-30 集成补记：API 数 352,533 = 本地 `.mbt`/`moon.pkg`/`moon.mod`
464,823 − Linguist 文档排除的 `examples/` 112,290，所以 4 个 `.mbtx` 43,129
字节确被 GitHub 漏计；已在集成提交新增根 `.gitattributes`
`*.mbtx linguist-language=MoonBit`，与 Lab 对齐；未推送前效果未远端复核。）
所有 Python 与 MoonBit 文件均为保留；只列出图 I/O 去重和发布后原生试点
候选，未删除文件、未合并独立数值参考、未推送或发布。四端测试 139/139、
文档检查 0 错误、独立帧/模拟对照与负例、WSL 证明 22 目标通过；未运行远端
CI、部署、注册表发布和完整 heavy 工作流。
