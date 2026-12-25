# Dependency Watch

Tracked dependency version constraints, known incompatibilities, and upgrade
paths. Pins live in `cyrius.cyml`; resolved commits in `cyrius.lock`. Current
versions are in [`state.md`](state.md) — this file is the *why* and the
*gotchas*, not the version table.

> Rewritten for the Cyrius port at 2.0.1. The previous revision still described
> the Rust crate graph (serde / thiserror / libm / tracing, "naad pinned to
> 1.x", `#[cfg(feature = "naad-backend")]`) — none of which survived the port.

## The flattened-namespace constraint (read this first)

garjan compiles `dist/garjan.cyr` together with the *monolithic dist bundles*
of naad, hisab and goonj, and the stdlib leaves, sakshi among them. Everything lands in
**one flat namespace**, and in a consumer it shares that namespace with every other
bundle the consumer links.
Two consequences drive every rule below:

1. **Transitive pins must agree.** garjan re-declares hisab and goonj itself, even
   though naad pulls them — because the bundle resolves those symbols from *this*
   manifest. (sakshi was a third until 2.7.0; it is a stdlib leaf now.) If garjan's hisab tag differs from the one
   naad was built against, you get the wrong hisab. On any bump, read each
   dependency's own `cyrius.cyml` and match it:

   ```sh
   for r in naad goonj hisab; do curl -sSL "https://raw.githubusercontent.com/MacCracken/$r/<tag>/cyrius.cyml" | grep -A2 '^\[deps\.'; done
   ```

2. **A duplicate top-level `var` draws NO diagnostic** from cycc or cyrlint —
   it shadows silently. A duplicate `fn` draws only a warning, `duplicate fn 'x' (last
   definition wins)`, and the build still reports `OK`. Re-run the collision audit on
   every dependency bump. Match `const`, `struct` and `enum` too, with an optional
   `pub`/`public` prefix, and every enum member: naad 2.3.4 found that a
   `^(fn|var)` pattern saw only 1,673 of hisab's 2,783 top-level names.

   ```sh
   pat='^(pub(lic)? )?(fn|var|const|struct|enum) [A-Za-z_][A-Za-z0-9_]*'
   grep -hoE "$pat" src/*.cyr | awk '{print $NF}' | sort -u > /tmp/g.txt
   for f in lib/*.cyr; do
     n=$(comm -12 /tmp/g.txt <(grep -hoE "$pat" "$f" | awk '{print $NF}' | sort -u) | wc -l)
     [ "$n" = 0 ] || echo "$f: $n"
   done
   ```

   Expected: no output. At 2.9.0 it is clean across garjan's 578 names and all 41
   vendored files. (The pattern above skips enum members; garjan declares no enums, but
   a dependency's members can still collide with a garjan `var`. Check them too.)

   **Run it against each consumer's `lib/` as well.** It found one collision at 2.7.0:
   prani's `struct DcBlocker` and garjan's. Both derive accessors and a codec, so dhvani's
   build warned nine times and kept prani's functions over garjan's. That was harmless
   only because both structs were three 8-byte words in the same order. garjan's is
   `GarjanDcBlocker` since 2.7.0 (Rust's was `pub(crate)`), and dhvani's closure is clean:
   72 other vendored files plus its own 75 source files, re-checked at 2.9.0.

## naad

**Role:** garjan's DSP backend — noise generators (white/pink/brown), biquad and
state-variable filters, LFOs, delay lines. Not optional; there is no fallback
path in the Cyrius port (the Rust `naad-backend` feature gate is gone).

**Upgrade gotcha — symbol prefixing.** naad has been progressively prefixing its
top-level symbols to keep the flat namespace disjoint from goonj/hisab/sakshi and the
libraries its consumers link. Three waves so far:

- 2.1.3 — error constants took the `NAAD_ERR_` prefix.
- ≤2.2.2 — filter modes took the `NAAD_FILTER_` prefix. This broke garjan at
  2.0.1 (30 call sites, hard compile error). It was a *pure* rename —
  LOWPASS/HIGHPASS/BANDPASS/NOTCH/ALLPASS/LOWSHELF/HIGHSHELF/PEAK are still
  0-7 in that order — but **verify that** rather than assuming it, because a
  reordered enum would silently retune every filter:

  ```sh
  git show HEAD:lib/naad.cyr | grep -E '^var .*FILTER_[A-Z]+'
  grep -E '^var .*FILTER_[A-Z]+' lib/naad.cyr
  ```
- 2.3.4 — `power_spectrum` became `naad_power_spectrum`, because abaco 2.8.0 defines a
  4-argument `power_spectrum` and dhvani links both. garjan never called it.

**naad 2.3.4 returns `NAAD_ERR_ALLOCATION` (-6)** from `noise_new`,
`filter_biquad_with_gain`, `filter_svf_new` and `modulation_lfo_new` on a refused
allocation, where 2.3.3 wrote through the null pointer. garjan's checks already treated
any negative result of `noise_new` as `GARJAN_ERR_ALLOCATION`, so nothing in `src/`
changed, and the constructor sweep went from 312 faults in 650 refusals to none. Since
2.9.0 `garjan_map_naad_error` knows the code too, so a refused filter or LFO is
`GARJAN_ERR_ALLOCATION` and not `GARJAN_ERR_SYNTHESIS_FAILED`.

Expect more prefixing. Budget a rename pass on each minor bump.

## hisab / goonj

**Role:** transitively required by naad's bundle — hisab for `HVec3`/`HComplex`/
FFT/spline, goonj for the `acoustics/*` modules naad ships. garjan calls
neither directly; both are declared solely so naad's bundle resolves.

**Note:** hisab's manifest carries a bundle-size figure quoted against cycc's
`input_buf` cap. That cap moved from 1 MB to 16 MB in cyrius 6.5.22, and the
comment was stale by a wide margin before 2.11.2. Treat any dependency-derived
constant in a comment as a measurement that goes stale silently — re-derive on
toolchain bumps rather than trusting it.

## sakshi

**Role:** structured logging. The one transitive dep garjan *also* calls
directly — `src/logging.cyr` wraps `sakshi_warn`/`info`/`debug`/`error`/`fatal`,
wiring the layer the Rust crate gated behind `tracing`. Always compiled;
gate at runtime with `sakshi_set_level`.

**Note:** as in the Rust era, garjan emits events but installs no subscriber —
that stays the consuming application's job.

**A stdlib leaf since 2.7.0.** It was a `[deps.sakshi]` git package through 2.6.3, pinned
to the tag hisab declared. hisab 3.4.2 dropped that package, because nothing in hisab
calls it, and goonj's `dist/goonj.deps` sidecar names the leaf instead. garjan now lists
`"sakshi"` in `[deps].stdlib` and takes the version the toolchain folds, 2.7.1 at cyrius
6.7.24.

**`dist/garjan.deps` names only `bayan`, and that is enough.** The bundle calls five
`sakshi_*` functions, but `cyrius distlib` leaves out what a dependency's own sidecar
already brings, and `dist/goonj.deps` names sakshi. Checked at 2.9.0: a consumer that
declares garjan, naad, hisab and goonj, and lists neither leaf, gets both vendored,
builds without a warning and runs.

## Cyrius toolchain + vendored stdlib

**Status:** pinned to **6.7.24**
([tag `6.7.24`](https://github.com/MacCracken/cyrius/releases/tag/6.7.24),
2026-12-19), the last release of the 6.7 line. naad 2.3.6, hisab 3.6.0 and goonj 2.4.0
pin it exactly. Check newest over HTTPS, `git ls-remote --tags
https://github.com/MacCracken/<repo>.git`: the `origin` of a local clone is SSH.
The pin tracks published releases only; never pin to
`main` or an unreleased tag, because CI installs the pin through the canonical
upstream installer, which resolves release artifacts
(`cyrius-<version>-<arch>-<os>.tar.gz` + `.sha256`). An unreleased pin makes CI
unresolvable even when it builds locally.

Check whether the pin is behind the newest release:

```sh
curl -s https://api.github.com/repos/MacCracken/cyrius/releases/latest | grep '"tag_name"'
grep '^cyrius = ' cyrius.cyml
```

The `[package].cyrius` pin is the single source of truth; CI reads it and never
hardcodes a version. `cyrius deps` re-vendors `lib/` from that pin, so a
toolchain bump is a stdlib bump too — and stdlib bundles move fast (the 6.3.44
→ 6.5.36 step rewrote ~12,700 lines of `lib/bayan.cyr` alone), so a toolchain
bump always warrants the full upgrade checklist below, not just a rebuild.

**Upgrade gotcha — the `_str` suffix is reserved.** Cyrius routes a call
`X(a, ...)` to `X_str` whenever `a` is Str-typed at the call site and `X_str`
exists (same dispatch that routes `&IDENT` to `_ptr`). A cstr+len function may
therefore never be named `X_str`. bayan hit this and renamed
`bayan_json_v_parse_str(buf, len)` → `bayan_json_v_parse_buf(buf, len)`;
before the rename, every `bayan_json_v_parse(someStr)` in the ecosystem was
silently rewritten into a 1-arg call to the 2-arg function and returned 0 for
valid JSON. garjan's `voice_pool_from_json_str` was updated at 2.0.1.

**Upgrade gotcha — `f64_to` saturates from 6.6.8.** +Inf and anything past 2^63
went from `INT64_MIN` to `INT64_MAX`, and NaN to 0. A floor-only guard (`if (n < 0)`)
in front of a length used to catch the old sentinel by accident and now walks past
it. Passing tests prove nothing here: this reopened `impact_build_naad` at 2.5.3 with
every assertion green. Any new `f64_to` that sizes a buffer or bounds a loop takes
`garjan_validate_sample_count`.

**Upgrade gotcha — `dist/garjan.cyr` compiles under the consumer's toolchain.** A clean
build here proves nothing about an older pin. The deprecation warning on
`bayan_json_v_obj_get` names `bayan_json_v_obj_get_by_cstr`, which first exists at
6.6.13, so following it broke dhvani on 6.6.10 while every local gate stayed green.
That is why `garjan_json_get` went through the Str lookup until 2.7.0, when dhvani's move
to 6.7.18 let it call `_by_cstr`. Before replacing a stdlib call, check that the
replacement exists in the oldest consumer's `~/.cyrius/versions/<pin>/lib/`.

The same goes for syntax. Through 2.6.3, `src/` stayed off 6.7.x features for dhvani's
6.6.10: `const` and `do` stop that build, and a `!` is worse, because before 6.7.3 it
compiled as a silent no-op. Since 2.9.0 the floor below settles both: nothing older than
6.7.23 builds garjan's dependencies, so a call or a form that 6.7.23 has is allowed.

**What garjan still knows of its dependencies' insides.** The state codecs read and write
the word behind `NoiseGenerator_rng` and `Lfo_rng`, naad's generator state, for which naad
has no accessor (ADR-0008). The `garjan_sb_*` helpers call `_sb_owner`, a private name of
the stdlib's `str`. If either moves, `tests/garjan.tcyr`'s restore tests or the build says
so. Two older couplings are gone: `garjan_vec_zeros` wrote `lib/vec.cyr`'s header until
2.9.0, and now hands its buffer to `vec_from_buf`, and whistle's copy of naad's filter
step went at 2.7.0.

**Upgrade gotcha — a consumer's floor can move with no garjan change.** From 2.9.0 the
floor is **cyrius 6.7.23**, and it is hisab's: hisab 3.6.0 returns `f32` from functions,
which 6.7.22 refuses. On 6.7.23 the smoke binary builds and the soorat, whistle and
allocation suites pass. garjan's own source needs 6.7.21, for `vec_with_capacity`,
`vec_from_buf` and `_sb_owner`. Through 2.8.0 the floor was 6.7.2. Measure it at each
bump, because upstream's figure is for its own bundle.

**Upgrade gotcha — the writer has to stay inside what the parser accepts.** bayan 1.11
refuses duplicate keys, leading zeros and malformed numbers, and through 1.11.1 it refused
integers outside i64 too.
`garjan_dsp_node` treats a failed parse as a pre-2.5.0 document with no `"dsp"`, so a
document the tree parser refuses still loads, with its live state silently gone. Compare
the writer's bytes across the bump and round-trip real state, as the checklist below says.

**Upgrade gotcha — a parser that starts to accept is a change too.** bayan 1.11.2 (cyrius
6.7.19) reads an integer outside i64, which 1.11.1 refused with the whole document: as a
`JTAG_UINT` from 2^63 to 2^64 - 1, and as the nearest float beyond. The derived reader
does its own reading and wraps such an integer, so an enum id of 2^64 loaded as id 0 and
an rng word as another word. Every test passed. The old tree beside the new one, over the
fuzz harness's cases, showed it. Since 2.9.0 garjan's own loaders refuse a number that is
not an i64 integer in every integer field. A loader that reads through the derived reader
relies on `garjan_json_int_key` in `src/error.cyr`, which names those fields: add a new one
there, and `tests/documents.tcyr` fails until you do. One that reads every member by hand
uses `garjan_json_read_int`. The derived reader itself, called as `Rng_from_json_str` and
the like, still wraps. `-0` changed in the same release, from the integer 0 to the float
-0.0, so an integer field refuses it and a field read with `garjan_json_read_f64` keeps the
sign.

**Upgrade gotcha — the two readers of one document can disagree about white space.** The
derived reader of cyrius 6.7.18 did not skip a tab or a line break beside a member's colon,
and read an integer behind it as 0. bayan's tree parser did skip it, so `garjan_json_open`
passed the document. The derived reader of 6.7.23 and 6.7.24 skips it too.
`tests/documents.tcyr` puts both around every colon.

**Upgrade gotcha — a whole-bundle dependency can bring new leaves, or drop them.** bayan
1.11.1 pulled `slice`, `hashseed` and `lib/unicode/` into `lib/`, and goonj 2.3.1 `simd`.
`cyrius deps` vendors them, so nothing needs declaring, but check `git status lib`. At
6.7.24 nothing requires `lib/unicode/` any more, and `cyrius deps` refuses to go on over
the stale copies until they are removed.

**Upgrade gotcha — `f64_le` / `f64_ge` left `lib/` at 6.6.13.** They are compiler
builtins now, so a diff of `lib/` alone reports them as removed; compile a call before
treating that as a break. It goes the other way too: `lib/math.cyr` has an `f64_fmod` since
6.7.21, where 6.6.20 to 6.7.20 had none.

**Upgrade gotcha — `cyrius deps` only re-vendors what something still requires.** A
file that lost its last requirer stays in `lib/` at its old version, and the lock
keeps its old hash. `cyrius deps --verify` and `--locked` both pass over it, and from
6.7.18 `cyrius deps` names such files but still does not refresh them. After a bump,
compare `lib/` against the snapshot in `~/.cyrius/versions/<pin>/lib/`.

**Upgrade gotcha — 6.6.20 fails closed on stale lock rows.** Delete `cyrius.lock`
and re-run `cyrius deps` rather than editing it.

**Watch the warnings, not just the errors.** An undefined *variable* is a hard
error. An undefined *function* is a warning — and, since 6.5.36, additionally a
hard error *if the compiler can reach it* from the entry point:

```
warning: undefined function 'foo'
error: refusing to emit binary with 1 reachable undefined function(s) (pass --allow-undef to downgrade)
```

That reachability gate is why an undefined function can still slip through here.
garjan's entry (`src/main.cyr`) is a small smoke harness that does not call most
of the library, so a symbol broken by an upstream rename stays *unreachable*,
degrades to a bare warning, and the build reports `OK` — while every downstream
consumer that actually calls it gets the failure. That is exactly how
`bayan_json_v_parse_str` presented during the 2.0.1 bump: a lone warning next to
a passing build. **So after any bump the build must be warning-CLEAN, not merely
`OK`,** and never reach for `--allow-undef`.

## Upstream defects

**None open.** The 2.6.3 fault sweep refused each allocation in turn, on every construct,
load, synthesize and serialize path, and found crashes and exits in the dependencies. All
of them are fixed, and garjan has the fixes:

| Item | Where | Defect | Fixed |
|---|---|---|---|
| U1 | naad | `noise_new`, `filter_biquad_with_gain`, `filter_svf_new` and `modulation_lfo_new` wrote through a refused allocation | naad 2.3.4 returns `NAAD_ERR_ALLOCATION`; garjan 2.7.0 |
| U1b | naad | `naad_vec_zeros` faulted on a refused or wrapping size | naad 2.3.4 returns 0; garjan 2.7.0 |
| U2 | cyrius | the `#derive(Serialize)` reader memset a refused allocation | the reader answers 0, and garjan 2.9.0's own loaders report that as `GARJAN_ERR_ALLOCATION` |
| U3 | stdlib, bayan | `str_builder` and bayan's builder exit the process on a refused allocation | their `_a` forms report it, and garjan 2.9.0 calls those. The plain forms still exit, by design |
| U4 | bayan | `bayan_json_v_obj_set` stored a null pair, on which the builder faulted | it answers -1 for that, and `bayan_json_v_obj_set_a` reports a refused growth too; garjan 2.9.0 calls that one |

`tests/allocation.tcyr` is that sweep as a test. It refuses every allocation of the 21
synths, the fields, the modal bank, the exciter, the voice pool and the ten small types, one
at a time and with all that follow, while each is built, rendered, written and loaded:
26,895 refusals, every one answered with `GARJAN_ERR_ALLOCATION`. A dependency that goes
back to faulting or exiting ends that suite. It does not call the derived codecs under a
struct's own name, which still exit and answer 0
([threat model](threat-model.md#attack-surface-deserialization)).

`tests/naad_failure.tcyr` still proves that every constructor reports a naad failure it is
handed, `NAAD_ERR_ALLOCATION` among others.

**bayan's strictness depends on the consumer's toolchain.** bayan 1.11, garjan's pin,
refuses duplicate keys, leading zeros and deep nesting. A consumer on an older bayan gets
a parser that accepts them. No consumer has one now, and none can under the floor above.
`garjan_json_open` checks every member it sees, so both copies of a duplicate key go
through the same checks, but a test that expects a refusal on those grounds passes only
under the pin.

## Upgrade checklist

```sh
cyrius deps                              # re-resolve + re-vendor lib/
cyrius distlib                           # regenerate dist/garjan.cyr
cyrius build src/main.cyr build/garjan   # must be WARNING-clean, not just OK
cyrius test                              # all suites green
cyrius fuzz && cyrius bench tests/garjan.bcyr
cyrius lint src/*.cyr && cyrius vet src/main.cyr && cyrius distlib --check
```

Then: run the collision audit above, against garjan's `lib/` and each consumer's, diff the
arity of every library function garjan calls (old bundle vs new), and refresh `state.md` +
`BENCHMARKS.md`.

Then build the bundle under the oldest consumer pin, with that consumer's dependency
tags. **Grep the output for `undefined function`.** `OK` is not enough: an entry that
does not reach a broken symbol still reports it, but only as a warning.

The way that works for dhvani: copy it to a scratch directory, add
`path = "/path/to/garjan"` to the copy's `[deps.garjan]`, and build and test with
`CYRIUS_LOCAL=1`, which resolves into `build/local-deps/lib/` from the working tree.
**Copying `dist/garjan.cyr` over the copy's `lib/garjan.cyr` does not work**: a plain
`cyrius build` re-verifies the lock and restores the tagged bundle, then reports `OK`. Prove
which bundle ran with a canary, such as a call to a function only the new version has.

Then compare behaviour across the two toolchains, because the suite asserts neither
exact samples nor hostile input:

- **Samples.** `scripts/audio-hash.cyr` tells you *that* something moved. Dump the raw
  samples from both builds to measure *how far*, and look for a length, non-finite or
  sign-of-zero change.
- **Round trips.** Compare each synth's `*_to_json` bytes across the two trees. Then dump
  real state at several sample rates and points in a synth's life and check that
  `garjan_json_open` accepts it and `*_from_json_str` restores it.
- **Hostile input.** `cyrius fuzz` covers JSON documents and, since 2.6.3, every
  constructor, setter and synthesize duration with hostile f64 values and ids. Replay
  commands for both are in its header. It checks that nothing crashes or hangs. It does
  not check that an outcome is the same as before, so also build the old tree beside the
  new one, drive both with the same values, and compare outcomes case by case. A case
  that was refused and is now accepted, or the reverse, is a behaviour change to explain.
