# 0018 — Constructors take an Allocator

**Status**: Accepted
**Date**: 2026-12-31

## Context

Everything garjan allocated came from `alloc()`, which keeps it until the program ends. kiran
makes a synth for each rain, fire, footstep, blow and thunder that somebody hears, and drops it
when nobody does. It built each one inside `alloc_push(its_arena)` and reset the arena
afterwards, as the [integration guide](../development/integration-guide.md) said to. That scope
covers the whole process, and `alloc_push` refuses for good once a thread has started, by the
stdlib's design. kiran has a job pool, so in most games each footstep stayed in memory. It filed
[the issue](../development/issues/archived/2026-12-31-constructors-that-take-an-allocator.md).

The roadmap had an allocator argument for 3.0.0, as a break. Beside the present names it is none.

garjan's synths are made of naad's parts, and the constructors of naad 2.3.6, which garjan pins,
only know `alloc()`. ghurni 2.8.2 had the same to solve (its ADR-013).

## Decision

**Every constructor has a form `..._a(al, ...)` that takes all it needs from the Allocator `al`.**
The name without `_a` calls it with `default_alloc()`, so `alloc_push` works on it as before. The
stdlib, hisab, naad, ghurni, shravan and dhvani name theirs so.

- The 21 synths (`rain_new_a`, `impact_new_a` and so on), `insect_new_swarm_a`,
  `impact_new_interaction_a`, `ambient_texture_new_a`, and the three builders with their `build`.
- What they are made of: `rng_new_a`, `garjan_dcblocker_new_a`, `garjan_noise_new_a`,
  `exciter_new_a`, `modal_bank_new_a`, `modal_modespec_new_a`, `generate_modes_a`, the material
  and preset tables, `voice_pool_new_a` and `voice_slot_new_a`.
- `garjan_alloc_a`, `garjan_vec_push_a`, `garjan_vec_zeros_a` and `garjan_synth_buffer_a`.

**What a synth asks for later comes from the same one.** It keeps its Allocator in a new last
field, `al`, and every `*_synthesize` takes its output from it. A `process_block` asks for
nothing, as before. No global holds an Allocator.

**A refused allocation is `GARJAN_ERR_ALLOCATION`** from all of them, as
[ADR-0005](0005-allocation-failure-is-an-error-code-not-an-abort.md) has it for the plain names.

**garjan builds naad's four parts itself**: a noise generator, a biquad, a state variable filter
and an LFO, field for field as naad 2.3.6 does, in `src/dsp.cyr`. `tests/allocator.tcyr` holds
each to what naad's own constructor makes, word for word, at every type and at refused arguments,
so a naad that adds a field or changes a value fails there when the pin moves. naad 2.3.9 has
such forms of its own. With that pin the copies go.

## Consequences

- **Positive** — a program can give a synth's memory back, with threads or without. Ten of
  each synth built, played and rendered in one arena leave nothing on the global heap.
- **Positive** — no sample changes, from the plain names or from the new ones.
- **Negative** — a second copy of four naad constructors, until the pin moves.
- **Negative** — nothing is freed one by one. What a constructor needs on the way (the modes of a
  material, a preset) stays in `al` until the reset, as it stayed on the heap, and one that is
  refused half way leaves what it had taken. An arena is what this is for.
- **Neutral** — a synth has one field more.
- **Neutral** — the loaders (`*_from_json_str`) and writers still take `alloc()`, and so does what
  a loaded synth renders. So do soorat's fields (`precipitation_field_*`, `fire_emitter_*`,
  `wind_field_*`) and `texture_band_mix`. Nobody has asked for them.

## Alternatives considered

- **Wait for 3.0.0, or for naad's pin.** kiran's games keep every sound until then.
- **A module-wide "current Allocator", set around a call.** Two threads would share it, which is
  what stops `alloc_push`.
- **An Allocator argument on `synthesize`.** The caller would have to name again what the synth
  already knows, on 21 functions. Whoever wants the samples elsewhere fills a vec of their own
  with `process_block`.
