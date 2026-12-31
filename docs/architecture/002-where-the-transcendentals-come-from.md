# 002 — Where the transcendentals come from (and how accurate they are)

garjan's DSP calls seven float functions. **Two** of them are ganita's.

| Call | Uses | Provider |
|---|---|---|
| `garjan_env_exp` | 12 | **stdlib math** (`_f64_exp_polyfill`), since 2.9.1 |
| `ganita_f64_exp_cr` | 2 | **ganita**, since 2.9.1 |
| `f64_sin` | 17 | **cycc intrinsic** |
| `f64_cos` | 2 | **cycc intrinsic** |
| `f64_sqrt` | 2 | **cycc intrinsic** |
| `f64_abs` | 1 | **cycc intrinsic** |
| `f64_pow` | 2 | **ganita** (`f64_pow` → `ganita_f64_pow`) |

Verify rather than trust — none of the intrinsics is defined in `lib/`:

```sh
grep -l '^fn f64_sin(' lib/*.cyr     # no match
grep -l '^fn f64_pow(' lib/*.cyr     # lib/ganita.cyr
```

Of ganita's **445** functions, garjan calls **two**. `f64_exp` had all 14 places through 2.9.0. It is
x87 on x86_64 and software elsewhere, and
[ADR-0017](../adr/0017-the-same-bits-on-every-target.md) says why that ended.

## ganita is still a required dependency — for the deps, not for garjan

Removing it breaks the build, but through the dependency bundles rather than
garjan's own code:

- **hisab** needs 27 ganita symbols — `ganita_f64_hypot`, `_cosh` and `_sinh`, the
  correctly rounded `_cr` forms of `sin`, `cos`, `exp`, `pow`, `atan2` and others, and
  the `ganita_mat_*` linear-algebra family (`mat_lu`, `mat_lu_solve`, `mat_svd`, …)
- **goonj** needs 6, **naad** needs 3

So the entry in `[deps].stdlib` is load-bearing. It is just not load-bearing
for the reason the manifest comment used to give.

## Measured accuracy

Sampled against correctly-rounded libm — 401 trig points over `[0, 4π]` and 241
`exp` points over `[-12, 0]`, which is the range garjan's envelopes actually
evaluate (`exp(-k·t)`, k ∈ {2,3,5,10}, t ∈ [0,1]):

| Function | Max absolute error | Notes |
|---|---|---|
| `f64_exp`, x87 | **0.0** | bit-exact at these 241 points |
| `garjan_env_exp` | 1.1e-16 | the wrong neighbour at 1 of the 241 |
| `ganita_f64_exp_cr` | **0.0** | correctly rounded for every argument |
| `f64_sqrt` | **0.0** | exact |
| `f64_cos` | 1.1e-16 | half of one f64 epsilon at magnitude 1 |
| `f64_sin` | 1.1e-16 | half of one f64 epsilon at magnitude 1 |
| `f64_pow` | ≤ 4 ULP | relative ~6e-16 |

x86 `f64_sin` left x87 `fsin` for fdlibm at cyrius 6.6.9; these figures are
6.7.18's, sampled on 401 evenly spaced trig points against the host libm. Cyrius 6.7.24
gives the same bits on x86_64 at every point sampled, and at 800 of `f64_pow`.

aarch64 has no instruction for exp, so cycc calls `_f64_exp_polyfill` in `lib/math.cyr` for
`f64_exp` there, and since cyrius 6.7.21 that is another algorithm. Of the same 241 points it
rounds 1 the wrong way at 6.7.24 and 19 at 6.7.18, each by at most 1.1e-16. Through 2.9.0 this
was all that separated the two architectures in `scripts/audio-hash.cyr`. Since 2.9.1 every
target takes that function for an envelope, and all 21 hashes are the same on both. A cyrius
release that changes it moves garjan's samples on every target alike.

For scale: one f64 epsilon is 2.2e-16, and a 24-bit audio LSB is 1.2e-7. The
worst trig deviation is roughly **a billion times smaller than the smallest
representable audio step**. It is inaudible and irrelevant to synthesis.

Beware raw ULP counts here. `sin(π)` reports ~2.5e11 ULP of "error", which
looks alarming and means nothing: the true value is 1.2246e-16, so a 4e-21
absolute difference spans an enormous number of exponent-adjusted ULPs. Judge
these functions by absolute error near zeros, relative error elsewhere.

The constants are not the problem either — `F64_PI` and `F64_TAU` are
bit-identical to libm's `pi` and `2*pi`.

## The parity consequence

**The port can never be bit-identical to `rust-old`, and it is not supposed to
be.** Rust computed in `f32`, whose epsilon is 1.2e-7; the port computes in
`f64` at 2.2e-16. The port is roughly nine orders of magnitude more precise
than the oracle it is checked against.

So "parity with Rust" means *structural* parity — same formulas, same
constants, same control flow — never sample-for-sample equality. When a parity
check needs numeric comparison, compare against a tolerance derived from f32
epsilon, not from f64. `GARJAN_EPSILON` in `src/error.cyr` is deliberately
`f32::EPSILON` (2^-23) for exactly this reason.

Bit-exactness *is* required in one direction: garjan-against-itself across
refactors. That is what [`scripts/audio-hash.cyr`](../../scripts/audio-hash.cyr)
enforces.
