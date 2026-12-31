# The same bits on ARM: `f64_exp` differs there in the last digit

**Status:** ✅ **CLOSED in 2.9.1** (2026-12-31, see *Closed* at the end).
**Placement:** 2.9.1.
**Discovered:** 2026-12-30, comparing 47 sounds on three targets in kiran (phase 7.1).
**Severity:** Low: nobody hears it. It keeps a program from comparing what it made by its bits.
**Affects:** garjan 2.9.0 (tag `2.9.0`, also `main`), which calls `f64_exp` in 14 places.
**Needed by:** nobody urgently. kiran compares such sounds only on x86_64.

## Summary

Of 47 sounds that kiran makes with garjan, ghurni and naad, 42 have the same bits on x86_64 ELF, x86_64 PE and aarch64. Five differ on aarch64 in the last digit of an f64: rain at its strongest, thunder, two kinds of water, and footsteps on sand. All five go through `f64_exp`, which is another implementation there.

## What would do

`ganita_f64_exp_cr`, which is correctly rounded and so the same everywhere, for what is worked out once for a sound: coefficients, decays, lengths. It takes longer, which matters only where it is called for every sample. naad has the same issue, and garjan's sounds go through both.

## Closed in 2.9.1

Repaired, by [ADR-0017](../../../adr/0017-the-same-bits-on-every-target.md). The 14 calls are gone. 12 of
them are envelopes and run for every sample, so they take the software that the other targets
already had (`garjan_env_exp`), which costs nothing. A mode's radius and a Poisson count's limit
take `ganita_f64_exp_cr`. 85 renders, 9,932,800 samples, have the same bits on x86_64, Windows and
aarch64, where 161,581 samples of 35 renders differed. Those are the ones that move on x86_64, by at
most 6.8e-16 of their render's peak. `tests/portable_bits.tcyr` holds eleven sounds to it, and
`scripts/target-bits-check.sh` keeps such calls out.

The last sentence above was wrong: garjan takes noise, filters and LFOs from naad, and none of those
calls exp or ln. So garjan needs nothing of naad 2.3.8, which repairs the same fault in naad.
