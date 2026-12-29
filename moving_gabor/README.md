# Moving Gabor direction

`pu-007/gaborsight-science/moving_gabor` composes two fixed reference Gabors
with one displaced Gabor for a four-direction comparison. The references sit
symmetrically at `gap_deg` on the axis perpendicular to the displacement.
The displaced Gabor moves `shift_deg` left, right, up or down.

## Condition and protocol helpers

- `Direction` has four variants: `Left`, `Right`, `Up`, `Down`.
  `Direction::axis` reports `Horizontal` or `Vertical`; the carrier direction
  is `0°` for horizontal displacement and `90°` for vertical displacement so
  the carrier varies along the motion axis.
- `Direction::target_interval` maps `Left` and `Down` to `@two_interval.First`
  and `Right` and `Up` to `@two_interval.Second`.
- `direction_for_trial` cycles `Left, Right, Up, Down` for trial ids
  `1, 2, 3, 0` modulo 4.
- `Condition::new` validates shift, gap and support radius in `(0, 90)`,
  positive frequency and sigmas, contrast in `[0, 1]` and finite phase.

## Layout and frame

`layout` turns each target center plus `support_radius_deg` into an outward
rounded square pixel window, rejects supports crossing the canvas, and unions
the three windows. `generate_local_frame` renders that union through
`frame.generate_local_layout` with the shared background and the requested
quantization mode; frame placement, sampling and composite errors are retained
in `MovingGaborError`. The composite order is `reference_a`, `reference_b`,
`shifted`.

## Run the checks

```bash
moon test moving_gabor --deny-warn
moon run examples/moving --target native | python3 validation/moving_gabor.py
```

The independent Python reference recomputes each support window, signed
angular offset, shared carrier and composite linear light, then compares
linear light, sRGB and exact gray8 bytes. See
[the API reference](../docs/api-reference.md#11-moving-gabor-direction--pu-007gaborsight-sciencemoving_gabor).
