# Threat Model

## Trust Boundaries

garjan operates at the **library boundary**. It trusts the calling application
to:

- handle negative error codes rather than dereferencing them as pointers
- mix and spatialize the raw mono output it produces
- not call `alloc_reset()` while any garjan object is still live — that
  invalidates every pointer the allocator has ever handed out

garjan does NOT trust:

- **sample rate** — validated in every constructor: rejects ≤ 0, NaN, infinity,
  and anything outside 1 Hz – 768 kHz
- **duration** — validated in every `synthesize`: rejects ≤ 0, NaN, infinity,
  and anything over 600 s
- **the resulting sample count** — checked separately, because two individually
  legal inputs can still imply an illegal buffer (600 s at 768 kHz is 461 M
  samples). Capped at 44.1 M
- **enum ids** — validated at 21 constructors and 10 table dispatchers. Ported
  Rust enums are plain integers, so an unvalidated id would fall through an
  `if`/`elif` chain's final `else` and silently select the last variant
- **deserialized JSON** — the highest-risk surface; see below. Since 2.5.1 the
  deserialize path validates *everything the constructor validates*: sample
  rate, enum ids, and the size of any buffer it implies (one buffer was missed
  until 2.5.3, below). It no longer relies on
  a downstream naad component happening to reject bad input. Since 2.6.3 it also
  refuses any state the public API cannot produce
  ([ADR-0010](../adr/0010-a-document-restores-only-states-the-api-can-produce.md)), and
  since 2.9.0 any number that is no i64 integer where an integer belongs. All of this is
  garjan's own loaders; the derived readers check nothing, see below
- **visualization field sizes** — since 2.7.0, a particle count or wind grid is refused
  when negative or past `GARJAN_MAX_FIELD_POINTS` (2^20 points), and `nx * nz` is tested
  without forming a product that could wrap
  ([ADR-0012](../adr/0012-soorat-visualization-data-is-ported-ungated.md))

## Attack surface: deserialization

garjan's 37 `*_from_json_str` loaders are the only entry points meant for fully
attacker-controlled input. Three defects were found and fixed here in 2.0.2 (see
[the audit](../audit/2026-08-30-audit.md)):

- `*_from_json_str` discarded `*_build_naad`'s error code at 20 of 21 sites, so
  a document with `"sample_rate":0.0` returned a **non-negative pointer** whose
  naad component fields were never assigned — the caller's `garjan_is_err`
  check passed and the first `process_block` dereferenced null. Reproduced as a
  SIGSEGV.
- `voice_pool_from_json_str` sized the pool from the `max_voices` scalar rather
  than the `slots` array, so a ~40-byte document could exhaust memory.
- `insect_from_json_str` restored `swarm_count` without its 1..8 clamp, making
  one `process_block` unbounded.

All three are pinned by regression tests driving genuinely hostile documents.

The 2.5.3 toolchain move found one more. `impact_build_naad` sized its excitation
buffer from the document's `prop_decay` with only a `< 0` floor. Past 2^63 samples
`f64_to` used to return `INT64_MIN`, so the floor caught it by accident; from cyrius
6.6.8 it saturates to `INT64_MAX`, and the sizing loop ran until the process died.
It now takes `garjan_validate_sample_count`, as every other vector-sizing path does.

The first real fuzz harness, also at 2.5.3, found three more, all fixed and all
older than that release:

- **any non-object document crashed all 21 synths.** The derived reader returns 0 for
  `""`, `null`, `[]` or `not json`, and every `*_from_json_str` read a field through it.
- **an out-of-range `steal_policy` crashed `voice_pool_from_json_str`**, which
  dereferenced `voice_pool_new`'s error return.
- **a JSON `null` could hang synthesis forever.** It restores as NaN, and
  `rng_poisson` never returned on a NaN rate
  ([ADR-0009](../adr/0009-a-nan-event-rate-means-no-events.md)).

The lesson is that a claim about what JSON can spell is not a claim about what
deserialization produces. `cyrius fuzz` now holds this surface, and CI runs it.

The 2.5.1 sweep found two more of the same shape, both now fixed:

- **no deserialize path validated `sample_rate`.** They relied on
  `*_build_naad` failing — which `bubble`'s cannot, since it only calls
  `noise_new`. A document with `"sample_rate":0.0` constructed a bubble that
  silently synthesized an empty buffer.
- **no deserialize path re-validated enum ids**, so a hostile document could
  restore an out-of-range id that the constructor rejects, reaching the
  wrong-table behaviour ADR-0006 exists to prevent.

The 2.5.0 `"dsp"` state loaders were tested against twelve hostile documents
(type confusion, over-length arrays, truncation, malformed JSON) with no crash
and no non-finite output. That test was too narrow, as the 2.6.3 sweep found.

The 2.6.3 sweep ([the audit](../audit/2026-11-07-audit-3.md)) asked a different
question: can a document set a state that no public call reaches? Eleven kinds could,
and some of them break a synth:

- **an even rng increment** can freeze the generator on one repeated draw. Where that
  draw is the maximum, `rng_poisson` hangs, and `rust-old` hangs on the same document;
- **a NaN or infinite value in filter memory**, spelled as raw bits inside `"dsp"`,
  makes output non-finite from then on;
- **a negative position** in a field that was unsigned in Rust does the same;
- **an unclamped intensity or a stale derived field** makes one call run for hours at the
  600 s cap.

All eleven are refused or re-clamped now. The rule is ADR-0010: a document restores
only states the public API can produce. Two gaps remain, and the ADR names them.
Configuration copies are trusted beyond finiteness, and a missing field loads as 0.

Strictness about duplicate keys and leading zeros comes from bayan 1.11, garjan's pin.
Both copies of a duplicate key are checked too, so nothing bypasses the rule.

Integers past i64 were bayan 1.11's to refuse as well, until bayan 1.11.2 began to read
them. The derived reader wraps such an integer, so an enum id of 2^64 loads as id 0. That is
what garjan's loaders did through 2.6.2. 2.6.3 refused such a document because it refused
all that the tree parser refused, and 2.9.0, the first on a bayan that reads it, refuses the
number itself. The lesson is the one above: a check that lives in a dependency is only as
good as the pin.

**The derived readers are outside this boundary.** `#derive(Serialize)` gives a struct a
`T_from_json_str` under its own name, and those of eleven public structs can be called:
`Rng`, `GarjanDcBlocker`, `MaterialProperties`, `MaterialModeConfig`, `ModeSpec`,
`VoiceSlot`, the three builders, `PrecipitationParticle` and `FireEmitter`. They check no
value, and never did: a terrain of 2^64 loads as terrain 0 in 2.8.0 and in 2.9.0. Through
2.8.0 all of them but `FireEmitter` had no other loader, so the rule above did not hold for
them. Since 2.9.0 each has one of garjan's own, which `cyrius fuzz` drives with the rest.
The derived ones stay, because removing them would break a caller that has them.

## Attack surface: resource exhaustion

- **The global heap never frees.** Nothing is reclaimed until `alloc_reset()`, which
  invalidates every outstanding pointer. A long-running consumer builds the synths of one
  epoch in an arena of its own and resets that
  ([integration guide](integration-guide.md)). Each constructor takes the arena as an argument
  since 2.9.2, so this works beside running threads, which `alloc_push` does not
  ([ADR-0018](../adr/0018-constructors-take-an-allocator.md)). `tests/allocation.tcyr` builds, renders,
  saves and loads each kind of object 20 times that way and finds the global heap where
  it was.
- `process_block` allocates nothing, however long the block. `tests/allocation.tcyr` plays
  all 21 synths, a short block and one of a second, where every allocation would be refused.
  The last exceptions were `whistle`, until 2.6.2, and `impact`, until 2.9.0: a block
  longer than the material's whole sound grew a buffer of its own. In a caller's arena that
  was worse than growth, because the synth then wrote into memory the arena had given to
  something else.
- `*_synthesize` retains its output buffer and a small header, and nothing more.

## Failure modes

- **Allocation failure is detectable.** `alloc` returns `0` on exhaustion and
  `0` is `GARJAN_OK`, so a raw `alloc` failure would pass every error check and
  be written through as a null pointer. All allocation goes through
  `garjan_alloc`, which maps it to `GARJAN_ERR_ALLOCATION`
  ([ADR-0005](../adr/0005-allocation-failure-is-an-error-code-not-an-abort.md)).
  **Invariant: `src/*.cyr` contains no raw `alloc(`, and no `alloc_via(` outside
  `garjan_alloc_a` and the four naad parts in `src/dsp.cyr`, which check it themselves.**
- **garjan's own code neither panics nor aborts.** Failures are returned as codes.
  Rust's allocator aborted on OOM, and the port deliberately does not.
- **Running out of memory is a code since 2.9.0.** The 2.6.3 fault sweep
  refused each allocation in turn and found that its dependencies could still end the
  process: the stdlib's `str_builder` and bayan's builder exited, so a `*_to_json` took
  the host with it, and the `#derive` reader and naad's constructors faulted. The faults
  are fixed upstream, and garjan calls the forms that report a refusal instead of the ones
  that exit ([`dependency-watch.md`](dependency-watch.md)). `tests/allocation.tcyr` is that
  sweep, run by `cyrius test`: 26,895 refusals over 38 kinds of object, each one
  `GARJAN_ERR_ALLOCATION`. **The derived codecs of the eleven structs above are the
  exception.** A save through `Rng_to_json` still ends the process when its builder cannot
  grow, and a load through `Rng_from_json_str` answers 0, which `garjan_is_err` takes for a
  pointer. `rng_to_json` and `rng_from_json_str` report both.
- garjan emits log events through sakshi but installs no sink; verbosity is a
  runtime setting (`sakshi_set_level`), not a build feature.

## Non-goals

garjan does not sandbox the caller, authenticate input, or defend against a
hostile *host*. It defends against malformed **data** — bad parameters and
hostile JSON — not against a compromised process.
