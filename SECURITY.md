# Security Policy

## Scope

garjan is a pure sound-synthesis library. It performs no I/O and no network
access, and all synthesis is deterministic from seeded PRNG state.

It is written in **Cyrius**, which is unsafe by default: there is no borrow
checker, raw `load64`/`store64` are ordinary operations, and an out-of-range
index is not caught for you. The guarantees below come from validation the code
performs explicitly, not from the language.

## Trust boundary

garjan validates every caller-supplied value that can reach an allocation, a
division, or a table lookup. It does **not** defend against a compromised host
process; it defends against malformed **data**.

The highest-risk surface is garjan's `*_from_json_str` loaders, the only entry points
meant for fully attacker-controlled input. Three audits have focused there:
[2.0.2](docs/audit/2026-08-30-audit.md),
[2.5.1](docs/audit/2026-08-30-audit-2.md) and
[2.6.3](docs/audit/2026-11-07-audit-3.md). `cyrius fuzz` drives hostile documents
through all 37 of them (the 21 synths, the voice pool, soorat's three visualization
fields, the modal bank, the exciter and the ten small types), and hostile values through
every constructor and setter.

**The derived readers are not one of them.** A struct with a derived codec also has a
`T_from_json_str` under its own name, `Rng_from_json_str` for one, which makes none of the
checks below. Do not give it text you did not write. The
[integration guide](docs/development/integration-guide.md#persistence) names the function
to use in its place.

## Attack surface

| Area | Risk | Mitigation |
|---|---|---|
| Sample rate | Division by zero, NaN propagation, absurd buffer sizes | Rejected unless finite and within 1 Hz – 768 kHz, in **every constructor and every deserialize path** ([ADR-0007](docs/adr/0007-bounded-duration-and-sample-rate.md)) |
| Duration | Unbounded allocation — 1e8 s once implied a 4.4-trillion-sample buffer | Rejected unless finite, positive and ≤ 600 s |
| Sample count | Two individually legal inputs can still imply an illegal buffer (600 s at 768 kHz = 461 M) | Checked separately at all 21 `*_synthesize` sites; capped at 44.1 M |
| Enum ids | Ported Rust enums are plain integers, so an invalid id would fall through an `if`/`elif` chain and silently select the last variant's table | `garjan_enum_invalid` at 21 constructors, 10 table dispatchers, and — since 2.5.1 — every deserialize path ([ADR-0006](docs/adr/0006-out-of-range-enum-ids-are-rejected.md)) |
| Deserialized JSON | Crafted documents reaching allocation loops, hangs or wild pointers | A document restores only states the public API can produce ([ADR-0010](docs/adr/0010-a-document-restores-only-states-the-api-can-produce.md)): wrong JSON types, non-finite numbers, a number that is no i64 integer in an integer field, negative former-unsigned fields and even rng increments are refused, and clamped or derived fields are re-clamped or re-derived. Errors from component construction are propagated; collection sizes come from the array present, never from a scalar |
| Serialized DSP state (`"dsp"`) | Type confusion, over-length arrays, and states that freeze a generator or poison a filter | Every loader checks the tag and length, and writes are bounded by the destination's own length. Since 2.6.3 they refuse non-finite values, a zero generator state, a negative position and an even rng increment, and since 2.9.0 a number that is no i64 integer |
| Allocation failure | `alloc` returns `0`, and `0` is `GARJAN_OK` — a failure would pass every error check and be written through as a null pointer | All allocation goes through `garjan_alloc`, mapping `0` to `GARJAN_ERR_ALLOCATION` ([ADR-0005](docs/adr/0005-allocation-failure-is-an-error-code-not-an-abort.md)). **Invariant: no raw `alloc(` in `src/` outside `garjan_alloc`**, and whatever grows does it through a form that reports a refusal. `tests/allocation.tcyr` refuses every allocation in turn |
| Poisson distribution | Near-infinite loop on a large rate | Rate clamped to 0–30 |
| Modal bank coefficients | Numerical instability if radius ≥ 1 | Radius clamped to [0.0, 0.9999] |
| DC blocker coefficient | Oscillation at very low sample rates | R clamped to [0.9, 0.9999] |
| Real-time setters | Out-of-range intensity/velocity/pressure | Clamped on assignment |
| Hot-path allocation | Unbounded growth in a long-running stream, since the global heap never frees | `process_block` allocates nothing, however long the block, pinned by test for all 21 synths. The last exceptions were `whistle`, until 2.6.2, and an impact given a block longer than its own sound, until 2.9.0 |
| Visualization fields | A particle count or wind grid large enough to exhaust memory, or an `nx * nz` that wraps | Refused when negative or past 2^20 points, with the product tested by division; a loaded wind field must carry exactly `nx * nz` velocities ([ADR-0012](docs/adr/0012-soorat-visualization-data-is-ported-ungated.md)) |

## Known issues

- **The global heap never frees.** `alloc_reset()` invalidates *every* outstanding
  pointer, so it is only usable at a clean epoch boundary. A caller that constructs and
  discards synths in a loop grows memory unless it builds them in an arena of its own
  and resets that ([integration guide](docs/development/integration-guide.md)). Since 2.9.2
  every constructor has a form that takes the arena, `..._a(al, ...)`, which works beside
  running threads as well. The JSON loaders and writers have none.

## Failure behaviour

garjan's own code never panics or aborts. Every failure it detects is a negative
`GARJAN_ERR_*` code returned to the caller. Rust's allocator aborted on OOM, and the
port deliberately does not.

**Running out of memory is one of those codes since 2.9.0.** Through 2.8.0 a `*_to_json`
that ran out of memory ended the host process, because the stdlib's plain appends do.
garjan now uses the forms that report a refusal, and `tests/allocation.tcyr` refuses every
allocation of 38 kinds of object in turn while each is built, rendered, written and loaded.
Each refusal is `GARJAN_ERR_ALLOCATION`. A `*_to_json` that returns it may leave part of a
document in the caller's builder.

**One set of functions still ends the process**: the derived writers under a struct's own
name, `Rng_to_json` for one, and their readers answer 0 when memory runs out. The compiler
generates them, and removing them would break a caller. garjan calls neither the plain
writers nor a reader without checking its answer.

## Dependencies

| Dependency | Purpose | Notes |
|---|---|---|
| `naad` | DSP primitives — noise, filters, LFOs | Consumed as a single dist bundle; no I/O |
| `hisab`, `goonj` | naad's transitive maths/acoustics deps | Resolved from this manifest so the flat namespace stays consistent |
| `sakshi` | Structured logging | A stdlib leaf since 2.7.0. Always compiled, gated at runtime; garjan installs no sink |
| Cyrius stdlib | `alloc`, `vec`, `str`, `bayan` (JSON), … | Vendored into `lib/` from the toolchain pin |

Pinned versions are in `cyrius.cyml`; resolved commits in `cyrius.lock`. See
[`docs/development/dependency-watch.md`](docs/development/dependency-watch.md)
for the upgrade gotchas, including the flat-namespace symbol-collision audit.

## Reporting vulnerabilities

Report security issues to the repository maintainer via GitHub Security
Advisories. Do not file public issues for security vulnerabilities.
