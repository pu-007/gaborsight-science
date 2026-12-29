# Simulated observer

`pu-007/gaborsight-science/observer` provides a deterministic Weibull
psychometric curve, an explicit-seed Bernoulli observer and a replayable
simulation of a `@staircase.Session`. It never reads the host clock or a
global random source.

## Curve

- `Curve::new(threshold~, slope~, guess_rate~, lapse_rate~)` validates a
  finite positive threshold and slope, finite rates in `[0, 1)` whose sum is
  below one, and rejects each invalid class with a `ObserverError` variant.
- `probability(level~)` evaluates
  `gamma + (1 - gamma - delta) * (1 - exp(-(level / threshold)^slope))` for
  finite non-negative levels in the threshold unit.
- `level_for_accuracy(accuracy~)` inverts the curve for a finite accuracy
  strictly inside `(guess_rate, 1 - lapse_rate)` and returns a positive level.

## Deterministic observer

`Observer::new(curve~, seed~)` accepts seeds `1..=2147483646`. Each
`respond(level~)` evaluates the probability and advances the state exactly
once with `(48271 * state) mod 2147483647`; the uniform variate is
`(state_after - 1) / 2147483646` and a trial is correct when
`uniform < probability`. The returned `Response` carries the level,
probability, uniform draw, outcome and state before/after for independent
replay.

## Session simulation

`simulate_session(curve~, config~, seed~)` runs a `@staircase.Session` from
the configured start level. Every trial draws the observer once at the
session's current level, submits that valid response once, and repeats until
the session stops (`ReversalTarget` or `ValidTrialLimit`). The returned
`Simulation` keeps the curve, configuration, seed, full `SimulatedTrial`
chain, the stopped session's `Estimate` and `stop_reason`, and the final
level.

## Run the checks

```bash
moon test observer --deny-warn
moon run examples/psychometric --target native | python3 validation/psychometric.py
```

The independent Python reference recomputes the curve, inverse, PRNG chain,
linear staircase simulation and estimate without importing MoonBit code. See
[the API reference](../docs/api-reference.md#12-simulated-observer-and-session-simulation--pu-007gaborsight-scienceobserver).
