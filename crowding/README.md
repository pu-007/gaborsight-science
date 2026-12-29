# Crowding letter array

`pu-007/gaborsight-science/crowding` lays out and renders a centered square
array of Tumbling E letters. All letters share one opening, edge length and
nominal Michelson contrast against a uniform background.

## Geometry and contrast

- `grid_n` is a positive odd integer; `5` is the protocol default. Letter
  centers are spaced by `letter_size_deg * gap_ratio` (center-to-center) with
  a clear edge gap of `letter_size_deg * (gap_ratio - 1)`. `gap_ratio` must be
  strictly greater than one.
- The square half-extent is `((grid_n - 1) / 2) * center_spacing + letter_size / 2`.
  `window` rounds that extent outward to global canvas buffer pixels and
  rejects canvases where the array would be clipped.
- `contrast_definition` records `Lmin = L0 * (1 - contrast) / (1 + contrast)`:
  the uniform background remains the maximum and only the letters darken.
  `Condition::foreground_light` computes that minimum linear light.
- `opening_for_trial` cycles `Right, Down, Left, Up` for trial ids `1, 2, 3, 0`
  modulo 4.

## Frames

`generate_frames` returns nearest-quantized `gray8` buffers for two frames of
the same window: `absent` hides only the central letter while outer letters
remain visible, and `present` shows the central letter too. The background
and foreground levels are returned once as bytes. Failures (invalid
condition, clipping, pixel limit, geometry, mask, photometry, quantization)
are reported through `CrowdingError` without partial buffers.

## Run the checks

```bash
moon test crowding --deny-warn
moon run examples/crowding_array --target native | python3 validation/crowding.py
```

The independent Python reference embeds the four 5x5 E masks directly and
recomputes the window, cell lookup, half-up rounding, byte levels and
Michelson contrast. See [the API reference](../docs/api-reference.md#10-crowding-letter-array--pu-007gaborsight-sciencecrowding).
