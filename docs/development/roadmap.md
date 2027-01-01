# garjan — Roadmap

> Sequencing for the 2.x line: what ships next, in what order, against what gates.
> Live state is in [`state.md`](state.md); completed detail is in the
> [CHANGELOG](../../CHANGELOG.md). This file carries only what is still open, plus
> enough context to pick each item up cold.

| Release | Theme | Gate |
|---|---|---|
| 2.10.x | Performance that changes samples | A decision, then an ADR |
| 2.x.x | Watch items | Upstream, or a new consumer |
| 3.0.0 | Allocator ownership in the API | Breaking, if it happens |

This sets an order, not a schedule. Every item waits on a decision or on something outside
this repository, so a release ships when its gate opens, even ahead of a lower number.

---

## 2.10.x — Performance that changes samples

**Gate: a decision, then an ADR.** `insect` is the slowest synth. It ran at
~30x real-time on cyrius 6.7.18 and takes 53% fewer CPU cycles on 6.7.24, and
measurement at 2.3.0 says most of what remains is irreducible: per 352,800 voice-calls,
biquad 11.9 ms, `f64_sin` 10.6 ms and noise 7.1 ms. Going further means a recurrence
oscillator in place of a `sin` per voice per sample, which is **not** bit-exact. The first
question is whether `insect` is already fast enough for every consumer.

`whistle` is the other candidate. It re-derives its filter every sample through
`filter_svf_set_params`, which was 89 of its ~231 ns per sample at 2.6.3, as `rust-old`
does. A control-rate update would save about a third, and it changes samples. Since 2.7.0
it uses naad's own `filter_svf_process_sample_into`, which also computes the two outputs
whistle discards. That costs 3.6%, the price of dropping the copied filter step.

2.6.3 measured naad's buffer forms and found nothing worth taking. A synth interleaves
its components per sample, with parameters that change per sample, so the call overhead a
buffer form saves is a few ns against 45 to 700 ns per sample.

---

## 2.x.x — Watch items

- **dhvani moving its garjan pin.** dhvani 2.11.3 pins garjan 2.8.0 on cyrius 6.7.18, and
  2.9.0 needs 6.7.23 (hisab 3.6.0's floor). So dhvani takes 2.9.0 together with cyrius
  6.7.24, naad 2.3.6, hisab 3.6.0 and goonj 2.4.0. Its suites pass on that set, see
  [`state.md`](state.md#consumers), and nothing in its own source has to change.
- **New consumers.** kiran's Rust tree names garjan 1.1, so its port will want the Cyrius
  one, and joshua is expected. soorat's port is done (2.0.1) and does not use garjan's
  field types yet. Each new one adds a pin to the oldest-consumer check in
  [`dependency-watch.md`](dependency-watch.md). soorat may want a flat f32 particle buffer
  rather than a vec of particle pointers: add it then (ADR-0012).
- **ADR-0010's two gaps**, for a consumer that needs a stricter document:
  - **A missing field loads as 0.** The derive reader defaults it. To refuse it,
    `garjan_json_open` needs each synth's list of expected keys, or the reader needs to
    report which fields it found. The three soorat loaders (ADR-0012), the modal bank and
    exciter loaders (ADR-0013) and those of the ten small types already refuse one, because
    they read every member by hand.
  - **Configuration copies are trusted beyond finiteness.** Water's `lfo_rate`, and the
    per-type tables a synth copies at construction, take any finite value from a
    document. Re-deriving them, as 2.6.3 did for bubble, precipitation and foliage, closes
    each one.
- **6.7.x syntax in `src/`** is allowed since 2.7.0: `const` for tables, `bool`, and `!`.
  Adopt it where code is touched anyway. A sweep for its own sake would move nothing a
  consumer can see.
- **Benchmarks are not like-for-like with `rust-old`'s.** Several ops run other settings
  than `rust-old/benches/benchmarks.rs` (thunder at 2 km, not 500 m; an insect swarm of 8
  cicadas, not 5 wing-buzzes; impact through `process_block`). Align them, or keep the
  note in [`BENCHMARKS.md`](../../BENCHMARKS.md), before anyone compares the two tables.

---

## Waiting for a consumer or a pin

- **An Allocator for the loaders and soorat's fields.** Every constructor takes one since 2.9.2,
  `..._a(al, ...)` ([ADR-0018](../adr/0018-constructors-take-an-allocator.md)). The 37
  `*_from_json_str`, the writers and the fields still take `alloc()`. Waits for somebody who
  loads synths beside running threads.
- **naad's parts from naad.** `src/dsp.cyr` builds a noise generator, two filters and an LFO
  itself, because naad 2.3.6 knows no Allocator. When the pin moves to 2.3.9 or later, call its
  `noise_new_a`, `filter_biquad_new_a`, `filter_svf_new_a` and `modulation_lfo_new_a` instead,
  and drop the first group of `tests/allocator.tcyr`.

---

## 3.0.0 — breaking, if it happens

- **The derived codecs under the structs' own names.** `Rng_to_json`, `Rng_from_json_str`
  and those of ten more structs end the process or answer 0 when memory runs out, and check
  no value. garjan's own codecs replace them since 2.9.0
  ([integration guide](integration-guide.md#persistence)), but they are public, so taking
  them out of the bundle waits for a major version.

---

## Shipped

2.0.0 through 2.9.3: the port, three audits and their repairs, hot-path optimization,
parity completion, boundary validation, serde live-state parity, the fuzz harness, the
moves to cyrius 6.7.18, at 2.7.0 the last Rust module (soorat's visualization data,
ungated), the items that waited on dhvani's pins, the newest naad, hisab and goonj, and the
rename of the DC blocker struct that collided with prani's in dhvani's closure, at 2.8.0
the standalone `ModalBank` and `Exciter` codecs, which close the port: every Rust
module, public item and test now has a counterpart, and at 2.9.0 the move to cyrius 6.7.24,
a refused allocation as an error code from every function garjan writes, an impact that
allocates nothing while it plays, codecs of garjan's own for the ten small types that had
only derived ones, `vec_with_capacity` in place of writing a vec's header, and the two
issues badal's bridge study filed (a NaN rain rate, and a thunder that ignored the
temperature its flash was measured at). 2.9.1 gave every target the same bits, and
2.9.2 every constructor a form that takes an Allocator. 2.9.3 renamed `rng_seed`, which is
tyche's name as well, to `rng_reseed`.
All 2.x maturity criteria are met, the last at 2.6.2, when dhvani's environment suite was
run against the bundle. Per-release detail is in the [CHANGELOG](../../CHANGELOG.md).
