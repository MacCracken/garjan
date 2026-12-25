# 0015 — A NaN rain rate means no rain

**Status**: Accepted
**Date**: 2026-12-24

## Context

`bridge_rain_intensity_from_rate` turns a rain rate in mm/h into a rain class through a
chain of comparisons: at most 0, below 2.5, below 7.5, below 50, and torrential for
whatever is left. Every one of those tests is false for a NaN, so a NaN rate fell through
to `RAIN_INTENSITY_TORRENTIAL`, the loudest rain there is. `rust-old/src/bridge.rs` ends
its chain the same way.

The rate comes from a weather library, and a missing value reaches it as a NaN: badal's
rain rate of a cumulonimbus with a NaN CAPE is one since badal 2.0.1. The answer is a
valid class, so nothing after the bridge can notice.

[ADR-0012](0012-soorat-visualization-data-is-ported-ungated.md) says that in `bridge.cyr` a
non-finite input passes through. That holds for most bridges that answer with an f64, which
can carry a NaN on. This answer is an integer.

## Decision

**A rate that is not above 0 gives `BRIDGE_NO_RAIN`, and a NaN is not above 0.** The first
test asks whether it rains, not whether it does not.

Only this function changes. +Inf is above 0 and stays torrential. What the rest of the
bridges do with a NaN stays as it was, and as `rust-old` has it:

- Those that answer with an f64 pass it on, but for two that take a `max` of their input.
  `bridge_wind_speed_raw` answers 0, still air, and `bridge_snow_amplitude_scale` answers 1,
  snow at full level.
- `bridge_whoosh_type_from_reynolds` answers its laminar class, the quieter one, and
  `bridge_is_bare_season` answers that it is not.
- `thunder_new` takes a NaN distance as its nearest, 10 m, through a `max` of its own.

## Consequences

- **Positive** — a missing rate is silence, as a NaN event rate is
  ([ADR-0009](0009-a-nan-event-rate-means-no-events.md)), instead of the heaviest downpour.
- **Negative** — the port differs from `rust-old` on this input, and a caller that passes a
  NaN hears a dry day and gets no diagnostic.
- **Neutral** — every rate that is not a NaN takes the path it took.

## Alternatives considered

- **A negative error code.** It would tell a missing value from dry weather, but callers
  test for `BRIDGE_NO_RAIN`, which is -1 and so already the number of
  `GARJAN_ERR_INVALID_PARAMETER`.
- **Keep Rust's answer and document it.** The answer is one nobody would ask for, and a
  caller cannot tell it from a real storm.
