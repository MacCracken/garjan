# A thunder set 5 s after its flash at 0 °C sounds after 4.83 s: the bridge and the synth use different speeds of sound

**Status:** ✅ **CLOSED in 2.9.0** (2026-12-24, see *Closed* at the end). Was 🔴 **OPEN**: two functions of the library
disagree.
**Filed:** 2026-12-24, from badal's bridge study (weather for garjan's thunder).
**Placement:** `src/weather.cyr:356`, `thunder_process_block` (distance / 343), against `src/bridge.cyr:91`,
`bridge_thunder_distance_from_flash` (331.3 + 0.606 T).
**Severity:** **Low**. The thunder comes 3.4 % early at 0 °C and 7 % early at -20 °C. That is heard only against a flash
whose time is known, which is what the bridge is for.
**Affects:** garjan 2.8.0, and `rust-old` (`src/weather.rs:242`, `src/bridge.rs:115`), which has the same two speeds.

## Summary

`bridge_thunder_distance_from_flash` turns the time between flash and thunder into the distance that `thunder_new` takes.
`thunder_process_block` turns that distance back into a wait. The first uses the speed of sound at the given temperature
and the second always 343 m/s, so the wait that comes out is not the time that went in.

```cyrius
var d: f64 = bridge_thunder_distance_from_flash(5.0, 0.0);              # 5 s at 0 °C: 1656.50 m
var v = thunder_synthesize(thunder_new(d, 44100.0), 7.0);
var k = 0;
while (vec_get(v, k) == 0) { k = k + 1; }
fmt_float(f64_from(k) / 44100.0, 4);                                    # 4.8294
```

The first sound, for a flash 5 s and 15 s before:

| Temperature | Distance for 5 s | Wait, should be 5 s | Wait, should be 15 s |
|---|---|---|---|
| -20 °C | 1595.90 m | 4.6528 s | 13.9583 s |
| 0 °C | 1656.50 m | 4.8294 s | 14.4883 s |
| 20 °C | 1717.10 m | 5.0061 s | 15.0184 s |
| 35 °C | 1762.55 m | 5.1386 s | 15.4159 s |

The two agree at 19.3 °C, where 331.3 + 0.606 T is 343. The suites check the bridge at 20 °C only, and no test compares
the wait with the time.

## Is it deliberate?

343 is Rust's, and `thunder_new` takes no temperature. The comment inside `thunder_process_block` (`:355`) has the
formula with the 343. The comments of the two public functions, the guides and the ADRs do not say that the synth assumes
air of 19.3 °C, or that the bridge's distance does not give back its time.

## Suggested fix

**Smaller: say it, and say what to do.** At `thunder_new`: "The wait before the first sound is distance / 343, the speed
in air of 19.3 °C." At the bridge: "For a wait of exactly t seconds, give `thunder_new` t × 343." That works today:
`thunder_new(5 × 343, 44100)` sounds after 5.0000 s. The distance also sets the loudness, the filter and the decay, so
at 0 °C this makes the thunder 0.3 dB quieter than the true distance would. No sample of any existing caller moves.

**Full: the speed as a value of the synth.** A member with 343 as its default and a setter,
`thunder_set_speed_of_sound(self, c)`, to be called before the first block. The caller passes the speed the bridge used;
a bridge function that returns 331.3 + 0.606 T would keep that formula in one place. With the default, samples and
`scripts/audio-hash.cyr` do not change. Two things to mind:
- the JSON document needs the member too, and a missing field loads as 0 (ADR-0010, "Two gaps remain"), so the loader has
  to read 0 as 343 for documents written before;
- it adds to what Rust has, and by this repository's rule needs an ADR.

Changing 343 itself does not help: any fixed speed is wrong at the other temperatures.

## Measure / close

- Smaller: both comments are there, and `dist/garjan.cyr` is regenerated.
- Full: the program above, with the speed set, prints 5.0000 at -20, 0 and 35 °C to within a sample, with a test for it;
  the audio hashes of the default are unchanged.

Measured on x86_64 Linux with cyrius 6.7.24, on the 2.8.0 bundle outside this repository. The program includes
`lib/hisab.cyr` (3.5.0), `lib/goonj.cyr` (2.3.2), `lib/naad.cyr` (2.3.5) and `dist/garjan.cyr`, and calls `alloc_init()`
first. aarch64 and PE were not run. The full fix was thought through, not tried.

## Closed in 2.9.0

The full fix. A `Thunder` holds its speed of sound, 343 m/s unless `thunder_set_speed_of_sound(self, speed_ms)` changes
it, and `bridge_speed_of_sound(temperature_celsius)` has the bridge's formula, which
`bridge_thunder_distance_from_flash` now calls. The reasons are
[ADR-0016](../../../adr/0016-thunder-carries-its-speed-of-sound.md), and the
[integration guide](../../integration-guide.md) shows the calls.

With the speed set, a flash 5 s or 15 s before gives a first sound at 5 s or 15 s, to within one sample at 44.1 kHz, at
-20, 0, 20 and 35 °C (`tests/bridge.tcyr`). Without it nothing moved: on x86_64 the audio hashes are those
of 2.8.0, and on aarch64 those of the 2.8.0 source on 2.9.0's pins.

Two choices the issue left open:
- **The setter refuses a speed that is not finite or not above 0**, and leaves the old one.
- **The loader tells a missing member from a 0.** A document without `speed_of_sound` loads at 343, and one with a 0 is
  refused, so 0 is not a second spelling of 343.
