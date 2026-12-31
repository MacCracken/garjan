# Memory that can be given back: constructors that take an Allocator

**Status:** ✅ **CLOSED in 2.9.2** (2026-12-31, see *Closed* at the end).
**Placement:** 2.9.2. The roadmap had it for 3.0.0, as a break. Beside the present names it needs none.
**Discovered:** 2026-12-30, weather in kiran (phase 7.2).
**Severity:** Medium for a program that runs for hours and has threads.
**Affects:** garjan 2.9.1 and all before it.
**Needed by:** kiran 2.0.0. It has a stand-in (`src/mix.cyr`, `_kiran_heap_open`, `UPSTREAM(L33)`, used by `src/sound_made.cyr`).

## Summary

kiran makes one of garjan's synths for each rain, fire, footstep, blow and thunder that somebody hears, and drops it when nobody does. All of it comes from `alloc()`, which keeps everything until the program ends. kiran leads `alloc()` into an arena with `alloc_push`, and gives that back. By the stdlib's design `alloc_push` refuses for good once a program has started a thread, so in most games each footstep stays in memory.

## What would do

`..._new_a(al, ...)` beside the present constructors, which would call them with `default_alloc()`, as ghurni 2.8.2, shravan 2.12.8 and dhvani 2.12.8 have it. What a synth takes later (`impact_synthesize_velocity`, for one) has to come from the same Allocator, and without memory the answer is an error.

First those that kiran calls: `thunder_new`, `rain_new`, `wind_new`, `fire_new`, `water_new`, `texture_new`, `footstep_new` and `impact_new`.

garjan's parts are naad's, which has no such forms yet ([its issue](https://github.com/MacCracken/naad/blob/main/docs/development/issues/2026-12-31-constructors-that-take-an-allocator.md)). ghurni had the same to solve: it builds those parts itself, and a test holds each of them to naad's, word for word (its ADR-013).

## Closed in 2.9.2

Every constructor has the form that was asked for, all 21 synths and not only the eight that kiran
calls ([ADR-0018](../../../adr/0018-constructors-take-an-allocator.md)). A synth keeps its
Allocator, and `*_synthesize` takes its output from it. A refusal is `GARJAN_ERR_ALLOCATION`. No
sample changes. garjan builds naad's four parts itself until its pin of naad moves to 2.3.9.

`tests/allocator.tcyr` builds, plays and renders every type of each synth out of an Allocator whose
bytes arrive full of 0x41, finds the same bits as from the plain form and nothing taken from
`alloc()`, refuses each request in turn, and does it again after a thread has started.

The JSON loaders and writers and soorat's fields still take `alloc()`.
