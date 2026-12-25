# `bridge_rain_intensity_from_rate(NaN)` answers `RAIN_INTENSITY_TORRENTIAL`, the loudest rain there is

**Status:** ✅ **CLOSED in 2.9.0** (2026-12-24, see *Closed* at the end). Was 🔴 **OPEN**: wrong result, no diagnostic.
**Filed:** 2026-12-24, from badal's bridge study (rain rates for garjan).
**Placement:** `src/bridge.cyr:15-21`, `bridge_rain_intensity_from_rate`.
**Severity:** **Low to medium**. It needs a NaN rate, which valid weather does not give. When one comes, a missing value
turns into the heaviest downpour, and since the answer is a valid class nothing after it can notice.
**Affects:** garjan 2.8.0, and `rust-old` (`src/bridge.rs:28`), whose chain ends the same way.

## Summary

```cyrius
fmt_int(bridge_rain_intensity_from_rate(0x7FF8000000000000));    # a NaN: 3, RAIN_INTENSITY_TORRENTIAL
```

`RAIN_INTENSITY_TORRENTIAL` sounds at an rms of 0.0248 over the first second at 44.1 kHz, against 0.0008 for
`RAIN_INTENSITY_LIGHT`.

badal, the library this bridge is for, hands out such a rate since 2.0.1: `badal_rain_rate` of a cumulonimbus or a
nimbostratus with a NaN CAPE is a NaN, where it was 0 or 1 mm/h before. badal's own class for a NaN rate,
`badal_classify_intensity`, is "None".

## Cause

Each test of the chain is false for a NaN, `rate <= 0` included, so it falls through to the last `return`.

```cyrius
    if (f64_le(rate_mm_hr, 0) == 1) { return BRIDGE_NO_RAIN; }
    ...
    return RAIN_INTENSITY_TORRENTIAL;
```

## Is it deliberate?

It is Rust's behaviour, but no document admits it, and three decisions here point the other way:
- ADR-0009: a NaN event rate means no events.
- ADR-0006 describes this very pattern, a chain whose bare end "silently selects the last variant's table", and refuses
  it for enum ids.
- ADR-0012 says that in `bridge.cyr` a non-finite input passes through. That holds where the answer is an f64
  (`bridge_wind_speed_normalized(NaN)` is a NaN, for one). Here the answer is an integer, which cannot carry a NaN.

## Suggested fix

Ask whether it rains, not whether it does not:

```cyrius
# Rain rate (mm/hr) -> RainIntensity, or BRIDGE_NO_RAIN if it is not above 0 (a NaN is not).
    if (f64_gt(rate_mm_hr, 0) == 0) { return BRIDGE_NO_RAIN; }
```

Tried on a copy of the 2.8.0 bundle: a NaN gives `BRIDGE_NO_RAIN`; -1, 0.1 and +Inf give what they give today (none,
light, torrential). Every rate that is not a NaN takes the path it took. `tests/bridge.tcyr` passes (18). It departs
from `rust-old`, so it needs an ADR, or a line in ADR-0009, whose reasoning it repeats.

A negative error code would be the other choice. It would tell a missing value from dry weather, but callers test for
`BRIDGE_NO_RAIN`, which is -1 and so already the same number as `GARJAN_ERR_INVALID_PARAMETER`.

`bridge_whoosh_type_from_reynolds(NaN)` answers `WHOOSH_PROJECTILE`, its class for laminar flow. That is the quieter end
and not asked for here.

## Measure / close

`bridge_rain_intensity_from_rate` of a NaN is `BRIDGE_NO_RAIN`, with an assertion in `tests/bridge.tcyr`, and the
bridge's other assertions are unchanged.

Measured on x86_64 Linux with cyrius 6.7.24, on the 2.8.0 bundle (after hisab 3.5.0, goonj 2.3.2 and naad 2.3.5) outside
this repository. aarch64 and PE were not run.

## Closed in 2.9.0

The suggested fix, as given: the first test asks whether the rate is above 0. The reasons are
[ADR-0015](../../../adr/0015-a-nan-rain-rate-means-no-rain.md), an ADR of its own, since the port now differs from
`rust-old` here.

`tests/bridge.tcyr` holds a NaN of either sign to `BRIDGE_NO_RAIN`. It also holds -1 to none, the smallest rate above 0
to light and +Inf to torrential, which is what they gave before. Its older assertions are unchanged and pass, and
`cyrius fuzz` now sends hostile rates through the bridge into `rain_new`.
