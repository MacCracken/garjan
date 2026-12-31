# Integration Guide

How to use garjan in a game engine or audio application.

## Basic Usage

Consumers include the bundled `dist/garjan.cyr` and declare garjan's deps
(naad / hisab / goonj / sakshi + stdlib) in their own `cyrius.cyml`.

```cyrius
include "dist/garjan.cyr"

fn main() {
    alloc_init();

    # Sample rate is fixed at construction. Returns a pointer or a NEGATIVE
    # GARJAN_ERR_* code -- there is no Result.
    var rain = rain_new(RAIN_INTENSITY_HEAVY, f64_from(44100));
    if (garjan_is_err(rain) == 1) { return 1; }

    # Option A: one-shot. Allocates the output vec.
    var samples = rain_synthesize(rain, f64_from(5));
    if (garjan_is_err(samples) == 1) { return 1; }

    # Option B: streaming into your own buffer. Allocates nothing.
    var buffer = vec_new();
    var i = 0;
    while (i < 512) { vec_push(buffer, 0); i = i + 1; }
    rain_process_block(rain, buffer);
    return 0;
}
```

## Real-Time Audio Callback

Use `process_block` on the audio thread. It performs no allocation, however long the
block, so it is safe in a callback. The setters and triggers allocate nothing either:

```cyrius
# Called ~86 times/sec at 44.1 kHz with 512-sample blocks.
fn audio_callback(wind, rain, scratch, output) {
    wind_process_block(wind, output);

    # Mix other sources additively into the same buffer.
    rain_process_block(rain, scratch);
    var i = 0;
    while (i < vec_len(output)) {
        vec_set(output, i, f64_add(vec_get(output, i),
          f64_mul(vec_get(scratch, i), F64_HALF)));   # rain at 50%
        i = i + 1;
    }
    return 0;
}
```

Allocate `scratch` **once**, outside the callback. The global heap never frees, so an
allocation on the audio thread accumulates for the life of the process.

## Building and dropping synths

Nothing garjan allocates is freed on its own. A program that builds synths in a loop
gives them an arena, and resets the arena when it is done with them. Every constructor has a
form that takes the Allocator first, `..._a(al, ...)`:

```cyrius
var scene = arena_allocator_growable(1 << 20);   # once

var rain = rain_new_a(scene, RAIN_INTENSITY_HEAVY, f64_from(44100));
if (garjan_is_err(rain) == 1) { return rain; }   # also when the arena has nothing left
# ... render it: rain_synthesize takes its buffer from `scene` as well ...
reset_via(scene);                                # rain and its buffers are gone
```

This works beside running threads, each with an arena of its own
([ADR-0018](../adr/0018-constructors-take-an-allocator.md)). `*_to_json`,
`*_from_json_str` and soorat's fields have no such form. For them, and in a program without
threads, `alloc_push` leads everything into an arena (cyrius 6.7.19 or later):

```cyrius
if (alloc_push(scene) == 0) {             # from here every allocation is the arena's
    var rain = rain_new(RAIN_INTENSITY_HEAVY, f64_from(44100));
    # ... render it, save it ...
    alloc_pop();                          # and from here the global heap's again
}
reset_via(scene);                         # rain, its buffers and its documents are gone
```

garjan keeps no pointer of its own between calls, so nothing outlives the reset but what
you hold. Copy a rendered buffer or a document you want to keep before it, to memory from
outside the scope. A second arena beside the first keeps two scenes apart. A synth built
outside the scope can be played inside it, since playing it allocates nothing. (Through
2.8.0 an impact given a block longer than its own sound did.)

The scope belongs to the whole process, and once a thread has been started `alloc_push`
refuses and nothing routes. Such a program uses the forms with `_a`.

## Error handling

Every constructor and `synthesize` returns a pointer/`GARJAN_OK`, or a negative
code. Check with `garjan_is_err` and name it with `garjan_err_name`:

| Code | Meaning |
|---|---|
| `GARJAN_ERR_INVALID_PARAMETER` (-1) | bad sample rate, duration, enum id, or size |
| `GARJAN_ERR_SYNTHESIS_FAILED` (-2) | a naad backend component rejected its params |
| `GARJAN_ERR_COMPUTATION` (-3) | a numeric computation went invalid |
| `GARJAN_ERR_ALLOCATION` (-4) | out of memory ([ADR-0005](../adr/0005-allocation-failure-is-an-error-code-not-an-abort.md)) |

A `*_to_json` that returns a negative code may have written part of a document. Discard
the builder. The functions a derive makes under a struct's own name report none of these
codes ([Persistence](#persistence)).

Accepted input ranges: sample rate 1 Hz–768 kHz, duration ≤ 600 s, buffer
≤ 44.1 M samples, and enum ids strictly within their variant range
([ADR-0007](../adr/0007-bounded-duration-and-sample-rate.md),
[ADR-0006](../adr/0006-out-of-range-enum-ids-are-rejected.md)).

## Physical units

`bridge.cyr` turns the numbers a weather or physics library has into garjan's
parameters. Two of its answers are worth a word.

- **`bridge_rain_intensity_from_rate`** answers a `RAIN_INTENSITY_*` id, or
  `BRIDGE_NO_RAIN` when the rate is not above 0. A NaN is not, so a missing rate is
  silence ([ADR-0015](../adr/0015-a-nan-rain-rate-means-no-rain.md)). Test for
  `BRIDGE_NO_RAIN` before you call `rain_new`.
- **`bridge_thunder_distance_from_flash`** counts the distance at the speed of sound for
  the temperature you give it, and a thunder waits at 343 m/s unless you say otherwise.
  Give it the same air, before its first block, and it sounds as long after the flash as
  was counted ([ADR-0016](../adr/0016-thunder-carries-its-speed-of-sound.md)):

```cyrius
# A flash 5 s before its thunder, at 0 degrees C
var th = thunder_new(bridge_thunder_distance_from_flash(f64_from(5), 0), f64_from(44100));
if (garjan_is_err(th) == 1) { return th; }
var e = thunder_set_speed_of_sound(th, bridge_speed_of_sound(0));   # refuses NaN, Inf and 0
if (garjan_is_err(e) == 1) { return e; }
```

## Persistence

`<type>_to_json(p, sb)` / `<type>_from_json_str(json)` round-trip a
synthesizer's parameters, RNG and DC-blocker state.

**Since 2.5.0 this is a full session snapshot**, not just parameter
persistence: biquad and SVF memory, noise-generator position, LFO phase, modal
resonators and exciters all travel, so a synth saved mid-stream resumes
sample-identically. Documents written before 2.5.0 have no `"dsp"` member and
still load, restoring parameters only. See
[ADR-0008](../adr/0008-serde-carries-live-dsp-state.md).

A `ModalBank` or `Exciter` you drive yourself saves the same way, through
`modal_bank_to_json` / `modal_bank_from_json_str` and `exciter_to_json` /
`exciter_from_json_str` (since 2.8.0, [ADR-0013](../adr/0013-modal-bank-and-exciter-serialize-standalone.md)).
None of these documents is the Rust crate's format
([ADR-0014](../adr/0014-garjan-documents-are-not-rust-old-documents.md)).

The small types have codecs of the same kind since 2.9.0. Each loader refuses a missing
member, a number of the wrong kind and an id out of range:

| Type | Codec |
|---|---|
| `Rng` | `rng_to_json`, `rng_from_json_str` |
| `GarjanDcBlocker` | `garjan_dcblocker_to_json`, `garjan_dcblocker_from_json_str` |
| `MaterialProperties` | `material_properties_to_json`, `material_properties_from_json_str` |
| `MaterialModeConfig` | `material_mode_config_to_json`, `material_mode_config_from_json_str`, at most 1,000 modes |
| `ModeSpec` | `modal_modespec_to_json`, `modal_modespec_from_json_str` |
| `VoiceSlot` | `voice_slot_to_json`, `voice_slot_from_json_str` |
| `PrecipitationBuilder` | `precipitation_builder_to_json`, `precipitation_builder_from_json_str` |
| `FootstepBuilder` | `footstep_builder_to_json`, `footstep_builder_from_json_str` |
| `FrictionBuilder` | `friction_builder_to_json`, `friction_builder_from_json_str` |
| `PrecipitationParticle` | `precipitation_particle_to_json`, `precipitation_particle_from_json_str` |

**Do not use the functions a derive makes under a struct's own name**, `Rng_to_json` and
`Rng_from_json_str` for one. They are there for each type of the table and for
`FireEmitter`, and were the only codec of the table's types through 2.8.0. They write the
same bytes and report nothing:

- a save that runs out of memory ends the process;
- a load that runs out of memory, or is given text that is no JSON object, answers 0, which
  `garjan_is_err` takes for a pointer;
- a load checks no value: it takes a missing member as 0, 1.5 in an integer field as 1, and
  an id of 2^64 as id 0.

They stay because removing them would break a caller that has them. To move such a caller,
change the name and check the answer.

## Visualization data for soorat

Since 2.7.0 garjan also builds what a renderer draws beside a sound, from the same
physical inputs. Each constructor returns a pointer or a negative `GARJAN_ERR_*` code, and
each type has `*_to_json` / `*_from_json_str`.

```cyrius
# 500 raindrops in a 10 x 20 x 10 m box, moderate rain, 2 m/s wind along x
var rain = precipitation_field_rain(500, 0, 0, 0, f64_from(10), f64_from(20), f64_from(10),
  F64_HALF, f64_from(2), 0);
if (garjan_is_err(rain) == 1) { return rain; }
var i = 0;
while (i < precipitation_field_len(rain)) {
    var p = precipitation_field_particle(rain, i);
    # PrecipitationParticle_position_x/_y/_z, _velocity_x/_y/_z, _size, _life
    i = i + 1;
}

var fire = fire_emitter_from_intensity(0, 0, 0, F64_HALF);   # FireEmitter_flame_height, ...
var wind = wind_field_gradient(8, 8, 0, 0, 0, F64_ONE, F64_ONE, f64_from(12), F64_ONE);
# point (x, z) is index z * nx + x: wind_field_vx(wind, i), wind_field_vz(wind, i)
```

`precipitation_field_snow` takes the same arguments as `_rain`. A field holds at most
`GARJAN_MAX_FIELD_POINTS` (2^20) points, and a negative or larger count is refused
([ADR-0012](../adr/0012-soorat-visualization-data-is-ported-ungated.md)).

## Where garjan stops

garjan produces raw mono sources. Propagation is **goonj**, mixing and
scheduling **dhvani**, mechanical sound **ghurni**, vocal **prani/svara**.
See [ADR-0003](../adr/0003-scope-boundaries.md).

Runnable programs: [`docs/examples/`](../examples/).
