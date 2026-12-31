# Testing Guide

garjan is a Cyrius project. There is no cargo — `cyrius test` auto-discovers
`tests/*.tcyr`.

## Running Tests

```sh
cyrius test                      # all 39 suites
cyrius test tests/fire.tcyr      # one suite
cyrius fuzz                      # tests/garjan.fcyr, under a minute
cyrius bench tests/garjan.bcyr   # 26 benchmarks
cyrius audit                     # fmt / lint / docs / tests / bench
```

**Run `cyrius distlib` first if you have edited `src/`.** The suites include
`src/*.cyr` directly, but `src/main.cyr` and the benchmarks include
`dist/garjan.cyr`, so a stale bundle silently tests old code.

## How the suites are split

- **33 per-module suites** (`tests/<module>.tcyr`) — each includes the `src/`
  modules it needs and tests one module against itself: construction,
  validation, per-variant behaviour, serde round-trips.
- **`tests/naad_failure.tcyr`** replaces what builds a noise generator with one that fails, for
  its whole binary, and checks that every constructor reports the failure. It is a suite of
  its own because no synth can build there.
- **Two suites hold every kind of object to one rule**, over the makers in
  `tests/kinds.cyr`. `tests/allocation.tcyr` refuses each allocation in turn, while an
  object is built, rendered, written and loaded, then writes each document into a
  builder that is refused its growth, at every byte in turn, and expects
  `GARJAN_ERR_ALLOCATION` every time. It also runs each kind 20 times in an arena and
  checks that nothing is left on the global heap, and plays each of the 21 synths, through
  its setters and triggers, where every allocation would be refused.
  `tests/documents.tcyr` puts a number that is no i64 integer in place of every integer of
  every document and expects a refusal, and puts white space around every colon and expects
  none. It also takes each member of the ten small types' documents away, or puts `null`, a
  string or `1e999` in its place. A new synth goes into `each_kind` and `each_player`, and
  both suites cover it.
- **`tests/allocator.tcyr`** holds every form that takes an Allocator, `..._a(al, ...)`, to the one
  without `_a` (ADR-0018): each type of each synth is built, played and rendered out of an
  Allocator whose bytes arrive full of 0x41, with the same bits, nothing taken from `alloc()`,
  and `GARJAN_ERR_ALLOCATION` for each request refused in turn. It does it once more after a
  thread has started. Its first group holds garjan's copies of four naad constructors to
  naad's own, word for word. A new constructor goes in there.
- **`tests/garjan.tcyr` — the cross-module integration suite**, ported from
  `rust-old/tests/integration.rs`. It owns what no per-module suite *can*
  assert: the uniform validation contract across all 21 constructors,
  exhaustive enum-variant sweeps, relative invariants *between* synths (heavier
  rain is louder than light), the uniform silence gates, determinism replay,
  builder-vs-direct equivalence, and the hot-path allocation contract. Since 2.7.0 it
  also carries every `integration.rs` test the port had dropped, named after the Rust
  test, including the check that every enum variant makes sound and not just finite
  samples.

- **`tests/portable_bits.tcyr`** holds garjan to the same bits on every target (ADR-0017): a
  mode's radius and an envelope's exp to values calculated outside garjan, and two seconds of
  eleven sounds to one number each, which x86_64, Windows and aarch64 all have to give. Run it
  with `cyrius test --aarch64` too, which needs qemu. When a sound is meant to change, its
  number changes: take the new one from the failure and check that the targets agree.

Total: **4,244 assertions** in 39 suites.

## The fuzz harness

`tests/garjan.fcyr` attacks the boundaries the suites can only sample. It runs 29,617
cases, each in a forked child under a time and memory limit, so a crash, hang or runaway
allocation fails that case without ending the run.

- **Documents.** Hostile documents derived from each entry point's own `*_to_json` output
  go through all 37 of garjan's loaders: the 21 synths, the voice pool, soorat's three
  fields, the modal bank, the exciter and the ten small types. A document may be refused, or
  accepted and rendered, built from or read. Anything else fails.
- **Malformed numbers and duplicate keys.** These must be refused. The stage also fails
  if its duplicate-key builder stops producing a real `"key":value` pair.
- **The API.** 9 hostile f64 values (±Inf, NaN, ±MAX, 1e20, the smallest denormal, -1 and -3) go through every f64
  argument of every constructor, setter and synthesize duration, and 5 hostile ids through
  every enum argument, particle count, grid size and field index. A call may refuse or succeed. A crash or hang fails.

The run also fails if any entry point stops exercising documents, so it cannot pass by
reaching nothing.

The run is deterministic. A failure prints what it needs to replay in one process,
where a debugger can reach it:

```sh
cyrius build tests/garjan.fcyr build/fuzz && ./build/fuzz <entry> '<document>'
./build/fuzz api <stage> <slot> <value>     # a failed API case
```

CI runs the harness on every push and pull request, and releases gate on CI.

## What the suite does NOT check

**Exact sample values.** Assertions cover finiteness, energy ordering, silence
gates and JSON round-trips — never the waveform itself. An optimization can pass
every suite while changing the audio.

Bit-exactness is enforced separately, by
[`scripts/audio-hash.cyr`](../../scripts/audio-hash.cyr):

```sh
cyrius build scripts/audio-hash.cyr build/audio-hash && ./build/audio-hash > before.txt
# change something, then: cyrius distlib && rebuild
./build/audio-hash > after.txt && diff before.txt after.txt
```

It folds the raw f64 bit patterns of every synth over three successive blocks,
so any last-ulp or ±0.0 change shows up. Three blocks, not one, because a broken
filter/RNG carry-over only appears from block 2.

## Writing a new test

Follow an existing suite. The shape is (a template — `my_synth` is a stand-in, so this does not compile as written):

```cyrius
include "src/error.cyr"
include "src/logging.cyr"
include "src/dsp.cyr"
include "src/rng.cyr"
include "src/my_synth.cyr"

fn main() {
    alloc_init();
    sakshi_set_level(SK_ERROR);      # lower = quieter; SK_TRACE(5) is loudest

    test_group("my_synth_new");
    var s = my_synth_new(MY_TYPE_A, f64_from(44100));
    assert(garjan_is_err(s) == 0, "constructs");
    assert(garjan_is_err(my_synth_new(MY_TYPE_A, 0)) == 1, "rejects sr=0");
    assert(garjan_is_err(my_synth_new(99, f64_from(44100))) == 1, "rejects bad id");

    return assert_summary();
}
var exit_code = main();
syscall(SYS_EXIT, exit_code);
```

Three things that have caused real defects here:

- **Pass enum ids, not floats.** `surf_new` and `underwater_new` take
  `SURF_*` / `UNDERWATER_DEPTH_*` ids. An f64's *bit pattern* is a huge integer,
  so before 2.2.0 passing `F64_HALF` silently selected the last variant — the
  benchmark suite and the hash oracle both did this for three releases.
- **Excite event-driven synths before asserting.** whoosh, whistle, cloth,
  friction, creak, rolling, foliage, insect, wingflap and bubble take a silent
  fast-path until their driving parameter is set. An unexcited synth outputs
  silence, so the test passes vacuously.
- **`sakshi_set_level` is a verbosity ceiling** — it emits when
  `event_level <= configured`, so **lower is quieter**. `SK_ERROR` (1)
  suppresses the validator warnings a deliberately-bad-input test provokes.

## Coverage areas

- Per-synth: all variants finite, zero-intensity silence, energy ordering,
  deterministic replay, serde round-trip
- Validation: sample rate (0, negative, NaN, inf, out of 1 Hz–768 kHz),
  duration (0, negative, NaN, inf, over 600 s), sample count over 44.1 M,
  out-of-range enum ids
- Deserialization: every kind of state ADR-0010 refuses, each through a real document
  edited one value at a time
- Infrastructure: DC blocker, modal bank (impulse response, Nyquist guard,
  reset), voice pool (allocation, stealing, priority, aging), LOD scaling,
  bridge conversions, `garjan_alloc` failure detection, a failing `noise_new`
- Memory: every allocation refused in turn while each kind of object is built, rendered,
  written and loaded, and each kind built and dropped in a caller's arena
- Streaming: empty buffers, multi-block continuity, no allocation in any synth's
  `process_block`, a block longer than an impact's own sound
