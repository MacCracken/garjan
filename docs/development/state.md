# garjan — Current State

> Refreshed every release. CLAUDE.md is preferences/process/procedures
> (durable); this file is **state** (volatile).

## Version

**2.9.3** (2027-01-01). Per-release detail is in the
[CHANGELOG](../../CHANGELOG.md); this file is current state only.

The 2.x line so far: the Rust→Cyrius port (2.0.0), a toolchain and dependency
refresh (2.0.1), a P-1 security audit and its repairs (2.0.2-2.0.4), hot-path
optimization (2.0.5, 2.3.0), parity completion — integration suite, benchmarks,
examples (2.1.0) — boundary validation (2.2.0, 2.4.0), serde live-state parity
(2.5.0), a second full audit sweep (2.5.1), toolchain moves to cyrius 6.6.3 (2.5.2),
6.6.20 (2.5.3), 6.7.9 (2.6.0) and 6.7.18 (2.6.1), the roadmap's quick repairs (2.6.2), a
third full audit sweep (2.6.3), and port closure (2.7.0, 2.8.0): the last Rust module, the
items that waited on dhvani's pins, the Rust tests the port had dropped, the newest naad,
hisab and goonj, and the standalone `ModalBank` and `Exciter` codecs. 2.9.0 moves to
cyrius 6.7.24, makes running out of memory an error code from every function garjan writes,
stops an impact from allocating while it plays, gives the ten small types that had only
derived codecs their own, and closes the two issues badal's bridge study filed. 2.9.1 gives
every target the same bits, which kiran asked for
([ADR-0017](../adr/0017-the-same-bits-on-every-target.md)), and 2.9.2 gives every constructor a
form that takes an Allocator, so that a synth's memory comes back beside running threads, for
kiran as well ([ADR-0018](../adr/0018-constructors-take-an-allocator.md)). 2.9.3 gives up the
name `rng_seed`, which is tyche's, for `rng_reseed`. The derived
codecs under a struct's own name are the exception to the first, see
[`threat-model.md`](threat-model.md#failure-modes).

## Toolchain

- **Cyrius pin**: `6.7.24` (in `cyrius.cyml [package].cyrius`).
- **Floor**: garjan's dep set builds from cyrius **6.7.23**, measured at 2.9.0. 6.7.22
  fails inside hisab 3.6.0. It was 6.7.2 through 2.8.0, so a consumer on an older pin
  moves its pin first.
- **6.7.x syntax** is allowed in `src/`, up to what 6.7.23 has.

## Source

- Rust reference: 6,186 lines at `rust-old/` (frozen).
- Cyrius port: **33 modules** in `src/*.cyr` — foundations (error, logging,
  dsp, rng, lod, material, modal, contact, aero, creature, voice) + 19
  synthesizers (fire, weather=thunder/rain/wind, water, precipitation, bubble,
  impact, footstep, friction, creak, rolling, foliage, whoosh, whistle, cloth,
  insect, wingflap, underwater, surf, texture) + bridge, builder and soorat (visualization
  data). Entry `src/main.cyr`; distlib bundle `dist/garjan.cyr`, 11,392 lines.

## Tests

- **39 suites** in `tests/*.tcyr`, **4,244 assertions, all green**.
  `tests/garjan.tcyr` is the cross-module integration suite (512 of those),
  ported from `rust-old/tests/integration.rs`. `tests/soorat.tcyr` (90) ports
  `integration/soorat.rs`'s ten tests and pins the port's own choices.
  `tests/naad_failure.tcyr` replaces what builds a noise generator for its whole binary, so it
  is a suite of its own. `tests/allocator.tcyr` (1,691) holds each form with `_a` to the plain
  one, and garjan's copies of four naad constructors to naad's. `tests/allocation.tcyr` (757) and `tests/documents.tcyr` (418) hold
  every kind of object to one rule, over the makers in `tests/kinds.cyr`.
  `tests/portable_bits.tcyr` (19) holds eleven sounds to the same bits on every target. Covers parity
  (incl. bit-exact PCG32), synthesis finiteness, energy and audibility of every enum
  variant, and serde roundtrips. `cyrius test` runs them; each also builds standalone.
- Cleanliness: `cyrius audit` exits 0 (fmt, lint, docs and tests all clean; CI
  does not run it), `cyrius build` warning-free, `cyrius vet` 0 missing (it lists
  `dist/garjan.cyr` as untrusted, as it did on 6.6.3), `cyrius distlib --check` in
  sync, 0 lines > 120 chars in `src/` or `tests/`.
- **Fuzz**: `tests/garjan.fcyr` runs **29,617 cases** over **37 entry points** in about
  10 s on a quiet machine, each in a forked child with a time and memory limit. Hostile
  documents go through all 37 of garjan's `*_from_json_str` loaders (21 synths, the voice
  pool, soorat's three fields, the modal bank, the exciter and the ten small types),
  including malformed numbers and duplicate keys. An API stage feeds hostile f64 values and
  ids through every constructor, setter, synthesize duration, particle count, grid size and
  exciter length. CI runs it, and releases gate on CI.
- **Allocation failure**: `tests/allocation.tcyr` refuses each allocation in turn while
  each of 38 kinds of object is built, rendered, written and loaded, 26,895 refusals, and
  refuses the caller's builder its growth at every byte of each document, 53,362 more.
  Every one ends in `GARJAN_ERR_ALLOCATION`.
- ⚠ **Verify formatting by running the formatter and diffing, not with
  `cyrius fmt --check`** — `--check` has reported a file clean that the
  formatter then rewrote (that false negative is what broke the `cyrius audit`
  fmt gate at 2.0.2). Diff against the toolchain's `cyrfmt <file>`, which prints the
  canonical text: `cyrius fmt <file>` rewrites the file in place and prints
  nothing. Formatting follows the 6.5.36 canon: continuation lines indent 2 spaces per
  open paren, 4 also accepted.
- ⚠ **`cyrius build` does not regenerate `dist/`** — it compiles the stale
  bundle and still reports `OK`. Run `cyrius distlib` after any `src/` edit.
- Benchmarks: **26 ops**, `cyrius bench tests/garjan.bcyr` — see
  [`../../BENCHMARKS.md`](../../BENCHMARKS.md). `insect` (swarm of 8) is the
  slowest, ~30x real-time on 6.7.18. On 2.9.0's pins the ops take 32% to 53% fewer CPU
  cycles, median -44% and `insect` -53%. The times are not re-measured.
- Examples: 5 runnable programs in [`../examples/`](../examples/).
- Every `process_block` allocates nothing, however long the block, pinned for all 21
  synths by `tests/allocation.tcyr`. A `*_synthesize` retains only its buffer and a small
  header (352,824 B per second of 44.1 kHz audio).

## Dependencies

Declared in `cyrius.cyml`:

- **stdlib** — syscalls, string, alloc, str, fmt, vec, io, args, assert, math,
  ganita, bayan, bench, sakshi. bayan 1.11.7 and goonj pull in others, `slice`,
  `hashseed`, `simd` and `chrono` among them, through their bundles. sakshi (logging,
  `src/logging.cyr`) is a stdlib leaf since 2.7.0, the 2.7.1 the toolchain folds.
- **naad** 2.3.6 (noise/filter/LFO via the dist bundle)
- **hisab** 3.6.0, **goonj** 2.4.0 (naad's transitive deps, resolved here)

These tags are what the dependencies themselves pin, so the flattened graph is
consistent: naad 2.3.6 → hisab 3.6.0 + goonj 2.4.0; goonj 2.4.0 → hisab 3.6.0; all three
pin cyrius 6.7.24. `lib/` is 50 files: 47 byte-identical to the 6.7.24 snapshot, plus the
naad, hisab and goonj bundles byte-identical to their tags.
Symbol-collision audit: garjan's 638 top-level names (fn, var, const, struct) intersect
every vendored file at zero, and dhvani's whole closure too: its 72 other vendored files
and its own source. The one collision found there, prani's `struct DcBlocker`, was fixed at
2.7.0 by renaming garjan's to `GarjanDcBlocker`. Re-run both on any dep bump, since Cyrius
gives no diagnostic for a duplicate top-level `var`.

## Consumers

- **dhvani** 2.11.3 pins garjan 2.8.0 on cyrius 6.7.18, naad 2.3.5, hisab 3.5.0 and goonj
  2.3.2, and calls it from `src/environment.cyr`. 2.9.0 does not build on those pins (see
  Floor above). A copy of dhvani with only its pins moved, to cyrius 6.7.24, naad 2.3.6,
  hisab 3.6.0 and goonj 2.4.0, takes the 2.9.0 bundle with no change to its source: its
  main binary builds with no undefined function and no duplicate garjan symbol, and its
  environment (27), bundle (33), bundle_synth (2), integration (41), integration_advanced
  (125), creature (12) and mechanical (23) suites pass.

Expected: kiran, joshua, and any AGNOS component needing environmental audio. soorat's port
is done and does not use the 2.7.0 field types yet.

## Next

The port is closed, no issue is open, and so is no upstream defect garjan knows of.
Everything left waits on a decision (sample-changing performance) or on something outside
this repository: [`roadmap.md`](roadmap.md).

## Port completeness

Re-verified 2026-11-16 by an independent audit of `rust-old/`:

- **Modules:** every one of the 34 `.rs` files has a Cyrius home. 31 map to a `.cyr` of
  the same name, `integration/soorat.rs` included since 2.7.0. `lib.rs` (declarations, a
  prelude) and `integration/mod.rs` are replaced by the flat namespace and the `[lib]`
  list, and `math.rs` by cycc intrinsics plus ganita's `f64_pow` (architecture note 002).
- **Surface:** 161 of 162 `pub` and `pub(crate)` functions outside `math.rs` have a
  counterpart, and the last, `VoicePool::active_voices`, is `voice_pool_next_active` since
  2.7.0. All 34 structs and 27 enums are ported, and all 109 enum variants, **106
  preserving Rust's exact discriminant**. The 3 exceptions are `GarjanError`, remapped
  deliberately (ADR-0005).
- **Tests:** of `integration.rs`'s 134 tests, 26 are not applicable by design (enum serde
  round-trips, since enums are integers). Every other test has a counterpart, the last two,
  `test_serde_roundtrip_modal_bank` and `test_serde_roundtrip_exciter`, since 2.8.0.
- **Serde:** every type Rust serialized serializes here, `ModalBank` and `Exciter` since
  2.8.0 (ADR-0013). The formats are garjan's own, not serde's (ADR-0014).
- **Benches and examples:** 26 of 26 and 5 of 5, though several bench settings differ from
  Rust's (see the roadmap).
- Also dropped deliberately: ~232 lines of non-naad fallback across 19 modules
  (ADR-0002).

Re-run with [the method](../guides/port-completeness.md) — the enum-discriminant check is
the one that matters, since a missing `pub fn` fails the build but a mis-valued
enum variant fails silently.
