# `rng_seed` is also tyche's name, so a program can't have both

**Status:** ✅ **CLOSED in 2.9.3** (2027-01-01, see *Closed* at the end). Verified before that against garjan 2.9.2 and tyche 1.2.3, cyrius 6.7.24, x86_64: the repro didn't build.
**Filed:** 2027-01-01, by joshua's Rust → Cyrius port (`joshua/docs/development/joshua-port-plan.md` §7, K15). tyche's roadmap has it since 2026-12-22 (*`rng_seed` is also defined by garjan*), found with jalwa.
**Severity:** Medium for a program that needs both: it doesn't compile. Nothing is wrong in either library by itself.
**Affects:** garjan 2.9.2 and before, `src/rng.cyr:97`.

## Summary

garjan defines `rng_seed(self, seed)`, and tyche `rng_seed(s)`. The compiler refuses a program with both:

```
error:dist/garjan.cyr:1223:1: duplicate fn 'rng_seed' disagrees about arity: this one takes 2, the one in <source> takes 1
```

tyche's four functions are frozen since its 1.0.0, and eight repositories build on them, so the name that can move is garjan's.

**Who meets it:** joshua will take its random numbers from tyche, and runs beside kiran. kiran's sound brings garjan. So every game with joshua and sound would be one of these programs. jalwa met it first, with dhvani and amuzesh.

## Reproduction

[`repros/2027-01-01-rng-seed-is-also-tyches-name.cyr`](repros/2027-01-01-rng-seed-is-also-tyches-name.cyr), from the garjan root. It has a function of tyche's name and argument in the place of tyche:

```sh
cyrius build docs/development/issues/archived/repros/2027-01-01-rng-seed-is-also-tyches-name.cyr build/two-seeds
```

It was tried in a copy with `rng_seed` renamed throughout `dist/garjan.cyr`: the repro builds and ends with 0, and so does a program with `dist/tyche.cyr` itself. No other name of the two is the same.

## Ask

Another name for `rng_seed`, which is garjan's to choose. `rng_reseed` would say what it does: it begins a generator anew that is there already.

- **In garjan:** `rng_new` in `src/rng.cyr`, `src/modal.cyr:359`, and the group `rng_seed` in `tests/rng.tcyr`.
- **Outside:** kiran calls it once, `src/sound_made.cyr:28`. dhvani declares garjan and doesn't call it.

It is a public name, so the change belongs into a release that says so. An alias of the old name would keep the clash.

## Closed in 2.9.3

The function is `rng_reseed`. No alias stays behind, which would keep the clash. The repro builds and ends with 0. A program with
garjan 2.9.3 and tyche 1.2.4 itself, in which both draw and both are seeded in turn, has the right numbers from each, on x86_64 and
aarch64. No sound changes: the 42 lines of `scripts/audio-hash.cyr` are 2.9.2's.
