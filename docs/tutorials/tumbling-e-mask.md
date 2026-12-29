# Reading the Tumbling E Optotype Mask

[Home](../../README.md) · [User Guide](../user-guide.md) · [简体中文](../zh-CN/tutorials/tumbling-e-mask.md) · [Package Details](../../tumbling_e/README.md)

The `pu-007/gaborsight-science/tumbling_e` package defines a binary 5×5 optotype mask with 1/5 stroke and gap widths. `Opening` names the side toward which the two white gaps open: `Right`, `Down`, `Left`, or `Up`.

![Four E masks opening right, down, left and up](../images/tumbling-e.webp)

*The [Tumbling E example](../../examples/tumbling_e/main.mbt) outputs `Right`, `Down`, `Left`, `Up` in clockwise order (source commit `11faeaf`, 64×64 px per cell plus a 1-cell white margin). Follow the two open gaps to read the orientation; every orientation occupies 17 of 25 cells. [Download full-size lossless image (1792×448 px, WebP)](../images/tumbling-e.webp)*

[Rebuild all four masks](../gallery.md)

## Coordinate Convention and Queries

Rows and columns are zero-based from the top-left corner (`row` increases downward, `column` increases rightward):

```text
Right 11111 10000 11111 10000 11111
Down  11111 10101 10101 10101 10101
Left  11111 00001 11111 00001 11111
Up    10101 10101 10101 10101 11111
```

- For `Opening::Right`, `foreground(row=1, column=0)` returns `true` (the solid stem on the left), while `foreground(row=1, column=4)` returns `false` (the upper open gap on the right).
- `Opening::clockwise()` rotates the opening 90° clockwise (`Right → Down → Left → Up → Right`), mapping cell `(row, column)` to `(column, 4 − row)`.
- Integer cell scaling is controlled by `pixels_per_cell` (default `1`, valid range `1..=429496729`). Pixel centers `(column + 0.5, row + 0.5)` never fall on cell boundaries.

## Verification & Scope

Run from the repository root:

```bash
set -o pipefail
moon test tumbling_e --target all --deny-warn
moon run examples/tumbling_e | python3 validation/tumbling_e.py
```

The package covers binary geometry only. Non-integer scaling, anti-aliasing, font rendering, and multi-item crowding arrays are outside `tumbling_e` (crowding arrays are implemented in the [crowding package](../../crowding/README.md)).
