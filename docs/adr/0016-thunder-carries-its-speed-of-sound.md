# 0016 — Thunder carries its speed of sound

**Status**: Accepted
**Date**: 2026-12-24

## Context

`bridge_thunder_distance_from_flash` turns the seconds between a flash and its thunder into
a distance, at the speed of sound for a temperature, 331.3 + 0.606 T. `thunder_process_block`
turns the distance back into a wait, at 343 m/s whatever the temperature. The two agree at
19.3 °C and nowhere else. A thunder counted as 5 s after its flash sounded after 4.83 s at
0 °C and after 4.65 s at -20 °C. `rust-old` has the same two speeds.

343 is Rust's constant, and `thunder_new` takes no temperature. The distance also sets the
loudness, the filter and the decay, so handing `thunder_new` a distance bent to give the
right wait makes the rest wrong.

## Decision

**A `Thunder` holds the speed of sound that turns its distance into its wait. It starts at
343 m/s, and `thunder_set_speed_of_sound` changes it.**

- `bridge_speed_of_sound(temperature_celsius)` is the bridge's formula as a function of its
  own, and `bridge_thunder_distance_from_flash` calls it, so the formula is in one place.
- The setter refuses a speed that is not finite or not above 0 with
  `GARJAN_ERR_INVALID_PARAMETER` and leaves the old one. The other setters clamp, but there
  is no speed to clamp these to.
- The wait counts from the synth's first sample, so the setter belongs before the first
  block. A later call is allowed and moves a strike that is under way.
- A document carries the speed as `speed_of_sound`. One without it, from 2.8.0 or earlier,
  loads at 343, the speed those versions played it at. One with a speed the setter refuses
  is refused ([ADR-0010](0010-a-document-restores-only-states-the-api-can-produce.md)).
  2.8.0 loads a document that has the member, and ignores it.

## Consequences

- **Positive** — a flash and its thunder keep the time that was counted between them, to
  within a sample, at any temperature.
- **Negative** — `Thunder` has a member and a setter that `rust-old` has not, and a caller
  who never calls the setter still hears 343 m/s.
- **Neutral** — nothing moves for a caller that does not call it: on x86_64 the
  audio hashes are those of 2.8.0. On aarch64 they are those of the 2.8.0 source on 2.9.0's
  pins: cyrius's new `f64_exp` moves seven of them there, and this does not.

## Alternatives considered

- **Document the mismatch and tell the caller to pass t × 343 as the distance.** It gives
  the right wait and the wrong thunder: 0.3 dB too quiet at 0 °C, with a filter and a decay
  for the wrong distance.
- **Change 343 to another speed.** Any fixed speed is wrong at every other temperature.
- **A temperature argument on `thunder_new`.** It breaks every caller.
