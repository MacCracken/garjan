# 0017 — The same bits on every target

**Status**: Accepted
**Date**: 2026-12-31

## Context

garjan is deterministic ([ADR-0004](0004-deterministic-synthesis.md)): the same calls give the
same samples, on one kind of machine. kiran compared 47 sounds on x86_64, Windows and aarch64
and filed
[`2026-12-30-the-same-bits-on-arm`](../development/issues/archived/2026-12-30-the-same-bits-on-arm.md):
rain, thunder, water and footsteps had other last digits on aarch64.

The whole cause is `f64_exp`, which garjan called in 14 places. It is an x87 instruction on
x86_64 and table-driven software elsewhere. Both are within 1 ulp and neither is always right,
so now and then they land on different neighbours
([architecture note 002](../architecture/002-where-the-transcendentals-come-from.md)). Of 85
renders of every type of every synth, 9,932,800 samples, 35 differed, in 161,581 samples.

The issue proposes ganita's correctly rounded `ganita_f64_exp_cr` for what is worked out once,
and warns that it takes longer. 12 of the 14 calls are an envelope's, and run for every sample
of every drop, flap and bubble.

## Decision

- **An envelope takes `garjan_env_exp`**, which is the software that the other targets already
  use, `_f64_exp_polyfill` in the stdlib. It is f64 arithmetic and nothing else, so its bits do
  not depend on the target, and cyrius's guide offers it for exactly this.
- **What is worked out once takes `ganita_f64_exp_cr`**: the radius of a mode, whose error a
  resonance repeats on every sample, and the limit of a Poisson count.

`scripts/target-bits-check.sh`, which CI runs, fails when `src/` calls a builtin whose bits
depend on the target.

## Consequences

- **Positive** — all 85 renders have the same bits on x86_64, Windows and aarch64, and so have
  the 21 hashes of `scripts/audio-hash.cyr`.
- **Positive, and not looked for** — rain, thunder and a splash take 4% to 15% fewer cycles.
  The other synths stay within the noise of a busy machine.
- **Negative, a changed sound on x86_64** — the samples that differed from aarch64's now have
  its bits: 161,581 of the 9,932,800. None moves by more than 6.8e-16 of its render's peak. On
  aarch64 none of them moves. A mode's radius can, at 4 of 11,920 decay times and rates tried.
- **Negative** — on x86_64 an envelope's exp is wrong in the last bit more often than x87's: at
  11 of 12,001 arguments from -12 to 0, where x87 is at 9. Both keep within 1 ulp.
- **Negative** — the software may change with a cyrius release, as it did in 6.7.21. Then the
  samples move with the pin, on all targets alike. `tests/portable_bits.tcyr` fails when they do.
- **Neutral** — the noise, the filters and the LFOs garjan takes from naad have no exp in them
  and had the same bits before.

## Alternatives considered

- **`ganita_f64_exp_cr` in all 14 places**, as naad does for its own since 2.3.8. It would be
  exact and stay the same with every cyrius. But naad makes one such call a sample at the most,
  and garjan one for every sounding drop: heavy rain takes 25% more cycles, a splash about 20%,
  thunder about 15%. `garjan_env_exp` is the one line to change if that is wanted.
- **The envelope as a product**, one multiplication a sample instead of an exp. Faster, and it
  moves the samples by far more than a last bit.
- **Leave it, as nobody hears it.** A program that compares what it made, for a replay or a
  test, then needs a set of numbers for each target.
