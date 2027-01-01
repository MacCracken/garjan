# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [2.9.3] - 2027-01-01 - A name that was tyche's

`rng_seed` is `rng_reseed` now. tyche, which has the random numbers of the stack, has a function of
the old name, and a program with both did not compile. No sample changes, and no pin moves: cyrius
6.7.24, naad 2.3.6, hisab 3.6.0 and goonj 2.4.0.

### Breaking

- **`rng_seed(self, seed)` is `rng_reseed(self, seed)`** (`src/rng.cyr`,
  [issue](docs/development/issues/archived/2027-01-01-rng-seed-is-also-tyches-name.md)). It does what
  it did: it begins a generator anew that is there already, as `rng_new(seed)` would.
  **Migration:** rename the call. kiran has one, in `src/sound_made.cyr`; dhvani has none. In a
  program that has tyche as well, a call that is forgotten is a compile error, because tyche's
  `rng_seed` takes one argument.

  tyche's four names are frozen since its 1.0.0, and eight repositories build on them, so garjan's
  was the one to move. There is no alias, which would keep the clash.

### Verified

- The 42 lines of `scripts/audio-hash.cyr` are the same as 2.9.2's.
- 39 suites, 4,244 assertions on x86_64, and `rng`, `modal`, `impact` and `portable_bits` on aarch64
  under qemu. `cyrius fuzz` passes.
- garjan and tyche 1.2.4 in one program, each with the right numbers, on both.

## [2.9.2] - 2026-12-31 - Synths in the memory of the caller

Every constructor takes an `Allocator`, so a synth's memory can come back, also in a program that
has started threads. That closes the issue kiran filed. No sample changes, no name goes, no
signature changes, and no pin moves: cyrius 6.7.24, naad 2.3.6, hisab 3.6.0 and goonj 2.4.0, with
cyrius 6.7.23 as a consumer's floor.

### Added

- **`..._a(al, ...)` beside every constructor**
  ([ADR-0018](docs/adr/0018-constructors-take-an-allocator.md),
  [issue](docs/development/issues/archived/2026-12-31-constructors-that-take-an-allocator.md)). All
  a synth needs comes from the Allocator `al`, then and later, and comes back when that is reset.
  `alloc()` keeps everything until the program ends, and `alloc_push`, which can lead it elsewhere,
  refuses for good once a thread has started. The plain names pass `default_alloc()`.
  - synths: `fire_new_a`, `thunder_new_a`, `rain_new_a`, `wind_new_a`, `water_new_a`,
    `precipitation_new_a`, `bubble_new_a`, `impact_new_a`, `impact_new_interaction_a`,
    `footstep_new_a`, `friction_new_a`, `creak_new_a`, `rolling_new_a`, `foliage_new_a`,
    `whoosh_new_a`, `whistle_new_a`, `cloth_new_a`, `insect_new_a`, `insect_new_swarm_a`,
    `wingflap_new_a`, `underwater_new_a`, `surf_new_a`, `texture_new_a`, `ambient_texture_new_a`
  - builders: `precipitation_builder_new_a`, `footstep_builder_new_a`, `friction_builder_new_a`,
    and `..._builder_build_a(al, b)` of each
  - parts: `rng_new_a`, `garjan_dcblocker_new_a`, `garjan_noise_new_a`, `exciter_new_a`,
    `modal_bank_new_a`, `modal_modespec_new_a`, `generate_modes_a`, `material_properties_new_a`,
    `material_properties_a`, `material_mode_config_new_a`, `material_mode_config_a`,
    `terrain_noise_config_a`, `movement_config_a`, `aero_whoosh_config_a`, `aero_whistle_config_a`,
    `aero_cloth_config_a`, `creature_insect_config_a`, `creature_bubble_config_a`,
    `stone_size_config_a`, `voice_slot_new_a`, `voice_pool_new_a`
  - helpers: `garjan_alloc_a`, `garjan_vec_push_a`, `garjan_vec_zeros_a`, `garjan_synth_buffer_a`
- **A synth keeps its Allocator** in a new last field, `al`, and `*_synthesize` takes its output from
  it. A synth that was loaded from a document belongs to the global heap, as before.
- `tests/allocator.tcyr`, 1,691 assertions. Every type of each synth is built, played and rendered
  out of bytes that arrive full of 0x41, while `alloc_used()` stands still, and has the bits of the
  plain form. Each request is refused in turn, alone and with all after it, 6,846 refusals, and each
  is `GARJAN_ERR_ALLOCATION`. Then ten of each are built in one arena after a thread has started.

### Changed

- **garjan builds naad's four parts itself**: the noise generator, the biquad, the state variable
  filter and the LFO, because the constructors of naad 2.3.6 only know `alloc()`. The suite holds
  each to naad's own, word for word. naad 2.3.9 has such forms, and with that pin the copies go.
- `tests/naad_failure.tcyr` replaces garjan's builder of a noise generator, where it replaced naad's.
  It asks for the same as before.
- The tests take `thread` from the stdlib, through `[test] stdlib`. The library and its bundle don't.

### Verified

- The sound of every type of every synth, 151 renders and 20,744,457 samples from blocks and
  `*_synthesize`, is 2.9.1's, bit for bit.
- 39 suites, 4,244 assertions, on x86_64 and on aarch64 under qemu, and `tests/allocator.tcyr` on
  Windows under wine. `cyrius fuzz` and `cyrius audit` pass, and the build prints no warning.
- `tests/allocator.tcyr` was tried on 378 copies of garjan with one use or check of an Allocator
  undone in each. It fails on all but five, in which the change can't be seen (a filter's
  coefficient set to 0 just before it is worked out).
- **What still takes `alloc()`**: the loaders and writers (`*_from_json_str`, `*_to_json`), soorat's
  fields, and `texture_band_mix`.

## [2.9.1] - 2026-12-31 - The same bits on every target

A sound has the same bits on x86_64, Windows and aarch64. **On x86_64 the last digits of some
samples move for it**, on aarch64 none did in 85 renders. That closes the issue kiran filed. No
name goes, no signature changes, and no pin moves: cyrius 6.7.24, naad 2.3.6, hisab 3.6.0 and
goonj 2.4.0, with cyrius 6.7.23 as a consumer's floor.

### Changed

- **`f64_exp` is gone from garjan** ([ADR-0017](docs/adr/0017-the-same-bits-on-every-target.md),
  [issue](docs/development/issues/archived/2026-12-30-the-same-bits-on-arm.md)). It is an x87
  instruction on x86_64 and software elsewhere, and the two differ now and then in the last bit.
  The 12 envelopes take `garjan_env_exp`, which is that software on every target. A mode's radius
  and a Poisson count's limit, worked out once, take ganita's correctly rounded
  `ganita_f64_exp_cr`.
- **What moved.** Every type of every synth, 85 renders of 2.3 to 9.3 seconds at 44.1 kHz,
  9,932,800 samples:

  | | 2.9.0 | 2.9.1 |
  |---|---:|---:|
  | samples that differ between x86_64 and aarch64 | 161,581, in 35 renders | 0 |
  | between x86_64 and Windows | not compared | 0 |

  | From 2.9.0 to 2.9.1 | samples that move | the largest move, as a part of its render's peak |
  |---|---:|---:|
  | x86_64 | 161,581 | 6.8e-16 |
  | aarch64 | 0 | |

  They are rain, thunder, drip, splash, bubbles, shallow water, cloth, hail, snow, rain on a
  surface, most footsteps, wing flaps and surf. The largest move in samples is 6.2e-15, in a hail
  whose peak is 9.1. Of the 21 hashes of `scripts/audio-hash.cyr`, thunder, rain, bubble and
  wingflap change on x86_64, and all 21 equal aarch64's.
  - A document saved after such a render can hold a state that moved with it.
  - A sound can move on aarch64 too, where the old exp missed a mode's radius: 4 of 11,920 decay
    times and rates tried do.

### Added

- `garjan_env_exp(x)`, e^x for an envelope.
- `tests/portable_bits.tcyr`, 19 assertions: a mode's radius and an envelope's exp against values
  calculated outside garjan, and two seconds of eleven sounds, each held to one number that every
  target has to give. With 2.9.0's calls put back, 17 fail on x86_64 and 3 on aarch64.
- `scripts/target-bits-check.sh`, which CI runs: it fails when `src/` calls a builtin whose bits
  depend on the target.

### Performance

- **Rain, thunder and a splash take fewer cycles, and nothing measurably more.** Cycles a sample
  on x86_64, a Ryzen 7 5800H busy with other work (load 20 to 26), least of 9 to 25 alternated
  runs. The spread between two measurements of one row was up to 30%, so read a difference below
  10% as none:

  | | 2.9.0 | 2.9.1 |
  |---|---:|---:|
  | torrential rain | 292 | 248 |
  | thunder, 10 m away | 412 | 371 |
  | splash | 334 | 288 |
  | pouring | 146 | 138 |
  | sail | 94 | 100 |
  | wing flap | 151 | 136 |
  | surf in a storm | 744 | 718 |
  | small hail on metal | 245 | 235 |

### Verified

- 38 suites, 2,553 assertions, on x86_64 and on aarch64 under qemu, and
  `tests/portable_bits.tcyr` on Windows under wine. `cyrius fuzz` and `cyrius audit` pass, and the
  build prints no warning.

## [2.9.0] - 2026-12-25 - Out of memory is an answer

cyrius **6.7.24**, with naad 2.3.6, hisab 3.6.0 and goonj 2.4.0. Running out of memory is
`GARJAN_ERR_ALLOCATION` from every function garjan writes, where a save used to end the
process. A long block no longer makes an impact allocate on the audio thread. Ten small
types that had only the codec a derive makes, which can report nothing, have one of
garjan's own. The two issues badal's bridge study filed are closed.

**On x86_64 the toolchain and the dependencies move no sample and no document.** All 21
audio hashes match 2.8.0, and so do the documents, except that a thunder's has one member
more. **On aarch64 seven of the 21 hashes move**: thunder, rain, cloth, precipitation,
bubble, footstep and wingflap. No sample behind them moves by more than 1.5e-15, where full
scale is 1.0. The cause is cyrius's new `f64_exp` for aarch64, see Changed.

**A consumer needs cyrius 6.7.23 or later.** hisab 3.6.0 does not compile on 6.7.22.
Through 2.8.0 the floor was 6.7.2.

### Added

- **`thunder_set_speed_of_sound(self, speed_ms)`**
  ([ADR-0016](docs/adr/0016-thunder-carries-its-speed-of-sound.md)): the speed of sound
  that turns a thunder's distance into its wait. It is 343 m/s, Rust's constant, unless
  set. A speed that is not finite or not above 0 is refused and leaves the old one. The
  document carries it as `speed_of_sound`. One without it loads at 343, and 2.8.0 loads one
  with it and ignores it.
- **`bridge_speed_of_sound(temperature_celsius)`**, 331.3 + 0.606 T, the formula
  `bridge_thunder_distance_from_flash` had inside it and now calls.
- **Codecs for the ten small types**: `rng_to_json` and `rng_from_json_str`, and the same
  pair for `garjan_dcblocker`, `material_properties`, `material_mode_config`,
  `modal_modespec`, `voice_slot`, `precipitation_builder`, `footstep_builder`,
  `friction_builder` and `precipitation_particle`. A writer gives the bytes the derived one
  gave and reports a refused allocation. A loader refuses a missing member, a number of the
  wrong kind, and an id, a sample rate, a generator's increment, a DC blocker's coefficient
  or a slot's member out of its range. A mode configuration may name at most 1,000 modes.
  - **The derived pair under the struct's own name is still there** (`Rng_to_json`,
    `Rng_from_json_str`, and `FireEmitter`'s). Out of memory, the save ends the process and
    the load answers 0, which `garjan_is_err` takes for a pointer. The load checks no value:
    an id of 2^64 is id 0. Change the name to move a caller to the new pair
    ([integration guide](docs/development/integration-guide.md#persistence)).
- **`tests/allocation.tcyr`** refuses every allocation in turn while each of 38 kinds of
  object is built, rendered, written and loaded: 26,895 refusals. It writes each document
  into a builder that is refused its growth, at every byte in turn: 53,362 more. It builds,
  renders, saves and loads each kind 20 times in an arena, and finds nothing left on the
  global heap and the same document every time. And it plays a short and a long block of
  each of the 21 synths, through its setters and triggers, and counts no request for memory.
- **`tests/documents.tcyr`** replaces every integer of each kind's document by 2^64, 2^63,
  -2^63 - 1, 1.5, 1.0 and -0, and takes each member of the ten small types' documents away,
  and expects a refusal each time. It also puts white space around every colon, and expects
  none.
- **`LICENSE`**, the notice the other GPL-3.0-only repositories carry. The license is the
  one the manifest and the README always named.
- [ADR-0015](docs/adr/0015-a-nan-rain-rate-means-no-rain.md) and
  [ADR-0016](docs/adr/0016-thunder-carries-its-speed-of-sound.md).

### Fixed

- **A flash and its thunder keep their time.** `bridge_thunder_distance_from_flash` counts
  the distance at the speed of sound for a temperature, and the synth waited at 343 m/s
  whatever the temperature, so a thunder 5 s after its flash sounded after 4.83 s at 0 °C
  and 4.65 s at -20 °C. With `thunder_set_speed_of_sound` it sounds within a sample of the
  5 s, and of 15 s, at -20, 0, 20 and 35 °C.
- **`bridge_rain_intensity_from_rate` answers a NaN with `BRIDGE_NO_RAIN`**, not
  `RAIN_INTENSITY_TORRENTIAL` ([ADR-0015](docs/adr/0015-a-nan-rain-rate-means-no-rain.md)).
  `rust-old` has the same fault. Every other rate gives what it gave.
- **`impact_process_block` allocates nothing, however long the block.** An impact kept its
  excitation in a buffer as long as its material's whole sound, and a longer block grew it:
  more than 3,087 samples of fabric at 44.1 kHz, or 6,615 of stone. The README said no
  `process_block` allocates, but the tests played short blocks. For a caller who builds a
  scene in an arena it was worse than growth. An impact from outside the arena, played
  inside it, moved its buffer there, and after the reset it wrote over whatever the arena
  held next. The excitation is now built in the caller's block, and the modal bank runs over
  it in place. The repair moves no sample: on x86_64, 156 impacts, of every material and type
  at four rates from 8 to 192 kHz, render the same bits as 2.8.0 in blocks of 0 to 150,000
  samples. An impact is smaller too: 1,192 bytes for metal at 44.1 kHz, where 2.8.0's took
  1,078,120.
- **A refused allocation is an error code.** Of the 25,666 refusals the same sweep makes in
  the 2.8.0 source, built with 6.7.24, 448 ended the process, 174 were reported as success
  and 20,598 as some other error. That is without the ten small types, whose derived codecs
  are described above. Now all 26,895 are `GARJAN_ERR_ALLOCATION`. The writers, the modal
  bank, the fields and the voice pool use the stdlib forms that report a refused grow, or
  take a vec's whole room first. A refused filter or LFO in naad is reported as an
  allocation failure too. A `*_to_json` that fails may leave part of a document in the
  caller's builder, so discard the builder.
- **A document with a tab or a line break beside a colon loads as it is written.** 2.8.0
  read an integer behind one as 0. So it refused the documents of all 21 synths when every
  colon had one, and with a tab before a single integer it loaded some with that integer 0.
  The toolchain's derived reader skips both now. A document with a space after the colon
  always loaded, indented or not.
- `docs/examples/weather_scene.cyr` and `forest_ambience.cyr` no longer print a NUL byte
  after `peak =` and `rms =`: they gave `print` a length of 10 for 9 characters.

### Changed

- **On aarch64 some samples move, by rounding.** Since cyrius 6.7.21 `f64_exp`, which
  garjan's envelopes and modes call, is another algorithm there: a table-driven one, where
  it was fdlibm's. x86_64 does not use it. 2.8.0 on its own pins against 2.9.0, on aarch64
  Linux under qemu, in samples where full scale is 1.0:
  - At the settings of `scripts/audio-hash.cyr`, 12,288 samples of each synth, the seven
    synths named above move. Precipitation moves most, by at most 1.5e-15, and the other
    six by at most 3.4e-16.
  - Over 287 longer renders at 44.1 kHz, of every type of each synth for 3 to 15 seconds,
    seven more move: surf, water, foliage, friction, impact, underwater and creak. The
    largest difference is 4.2e-14, in three seconds of a hail whose peak is 8.7, and none is
    over 4.8e-15 of its own render's peak. In hail it grows with the length: ten seconds of
    large hail reach 8.6e-14, 6.9e-15 of their peak. For scale, a 24-bit step is 1.2e-7. Fire,
    wind, texture, rolling, whoosh, insect and whistle do not move in any of them.
  - A document saved after such a render can hold a state that moved with it.
  - `f64_exp` is the whole cause. With the old one put back, 2.9.0 gives 2.8.0's samples and
    documents in all of these renders, a thunder's new member aside.
  - The new `f64_exp` is the more accurate one. Of 241 arguments from -12 to 0, the
    old one rounded 19 the wrong way and the new one rounds 1. And 17 of the 21 hashes now
    equal x86_64's, where 14 did.
- **garjan's loaders refuse a number that is not an i64 integer in every integer field**,
  and in the state arrays under `"dsp"`. No garjan writer writes one, so no saved document
  is affected.
  - A fraction or a float, `1.5` or `1.0`: 2.8.0 took its whole part in the enum ids, the
    generator words, the state arrays and a voice slot's members. In a voice slot it also
    read anything that is no number, such as a string, `true` or `null`, as 0.
  - `-0`, which 2.8.0 took as 0 in all of those and the other integer fields. The parser
    reads it as the float -0.0 since bayan 1.11.2, as serde_json does. In an f64 field, the
    three field types, the modal bank and the exciter now keep its sign, which 2.8.0
    dropped.
  - An integer past i64 is still refused. The parser did that until bayan 1.11.2, which
    reads such numbers, and the derived reader would then load an enum id of 2^64 as id 0.
  - In an f64 field, an integer of 2^63 or more, or below -2^63, is now read as the nearest
    double, and then has to pass the field's own checks. 2.8.0 refused the document.
- `1e999` under `"dsp"` or in a voice slot is refused by the parser, with the document.
  2.8.0 read it as the largest i64 and refused it only where that is no valid state.
- `Impact_excitation_buf` and `Impact_set_excitation_buf`, the accessors the derive made for
  an impact's buffer, are gone with the buffer. The field was private in Rust.
- **`garjan_vec_zeros` no longer writes `lib/vec.cyr`'s header.** It hands its buffer to
  `vec_from_buf`, so the stdlib may change a vec's layout.
- `lib/unicode/` left `lib/`: nothing requires it at 6.7.24.
- The integration guide shows how to build and drop synths in an arena (`alloc_push`), and
  how to use the two bridges above.
- The workflows download the installer to a file and then run it. In `curl … | sh` a failed
  download is an empty script, which succeeds.
- The suites, the harnesses, the smoke program and the guides' examples end with
  `syscall(SYS_EXIT, …)`, not a literal 60, which is exit on x86_64 Linux only.
- `cyrius fuzz` drives the new setter, both bridges and the ten new loaders: 37 entry
  points, 27 f64 slots, 29,617 cases, up from 27,611.

### Verified

- 37 suites, 2,534 assertions, up from 35 and 1,149, and `cyrius fuzz` passes. Edits
  that take out or turn round a new check or step, one at a time, each make a suite fail:
  163 in the ten new codecs, 6 in the impact repair, and 65 elsewhere, made before that
  repair. The checks that all 21 synths repeat were edited in all of them at once.
- On x86_64 all 21 audio hashes match 2.8.0's, built with its own pins. On aarch64, under
  qemu, 14 do, and Changed says why the other seven do not. The 2.8.0 source on the new pins
  gives all 21 of 2.9.0's there.
- On x86_64, 2.8.0's fuzz harness ran on both trees with a hash of everything each case
  renders and writes. Except for thunder, whose documents have the new member, every case
  gets the same verdict and the same output, but for the numbers named under Changed. A
  thunder document from 2.9.0 loads in 2.8.0 and plays at 343 m/s.
- On x86_64, 1,046 numbers in the documents of 28 kinds of object were each replaced by 48
  spellings, `-0`, `1.0`, 2^64, `01`, `null` and a tab before a 1 among them. 2.8.0 and
  2.9.0 give all 50,208 the same verdict and write the same document back, except
  where Fixed and Changed say otherwise. A thunder's new member was left out of the
  comparison.
- **The new pins cut the work by almost half**: the 26 benchmarks take 32% to 53% fewer CPU
  cycles than 2.8.0 on its own pins, median -44%, and the median op 47% fewer instructions.
  The 2.8.0 source on the new pins runs the same number to 0.3%, but for the three impacts,
  which run 2% to 5% fewer in 2.9.0. So the repairs above cost a render nothing. See
  [`BENCHMARKS.md`](BENCHMARKS.md).
- A copy of dhvani 2.11.3 with its pins moved to the ones above takes this bundle with no
  change to its source: it builds with no undefined function and no duplicate garjan
  symbol, and its seven suites that reach garjan pass.
- The smoke program passes on aarch64 under qemu. It builds for agnos and Windows, and was
  not run there.

## [2.8.0] - The last two codecs

`ModalBank` and `Exciter` serialize on their own, as they did in Rust, which closes the
port: every Rust module, public item and `integration.rs` test now has a counterpart. No
toolchain or dependency change. **All 21 audio hashes and every synth's document match
2.7.0**, and the 26 benchmarks are flat (median +0.1%).

### Added

- **`modal_bank_to_json` and `modal_bank_from_json_str`**
  ([ADR-0013](docs/adr/0013-modal-bank-and-exciter-serialize-standalone.md)). A bank's
  document carries its sample rate, its modes (frequency, amplitude and decay) and its
  resonator state as raw bit patterns under `"dsp":{"mb":..}`. It does not carry the
  coefficients, as Rust's did. A load rebuilds the bank through `modal_bank_new`, so every
  coefficient is re-derived bit for bit and a pole no constructor builds cannot load. A
  restored bank continues sample for sample. The loader refuses a mode the constructor
  would drop, a state that is missing, not two integers per mode, or not finite, and a
  missing or non-finite member.
- **`exciter_to_json` and `exciter_from_json_str`**, a flat document of the type, duration,
  amplitude, position, active flag and Rng. The loader refuses a missing member, an
  out-of-range type, a negative duration or position, an even Rng increment, and an active
  exciter past its duration. That includes an impulse active after its first sample,
  which would otherwise report active forever.
- **`ModalBank_frequency` and `ModalBank_decay`**: each surviving mode's inputs, as given,
  kept beside `ModalBank_amplitude` so the writer has them.
- **`test_serde_roundtrip_modal_bank` and `test_serde_roundtrip_exciter`**, the last two
  unported `integration.rs` tests, in `tests/garjan.tcyr`. `tests/modal.tcyr` gains the
  codecs' own tests (25 → 48 assertions): byte-identical round trips, bit-identical
  coefficients, sample-for-sample continuation of a ringing bank and of an exciter in each
  of three types at four points in its life, `-0.0` amplitude and floored decay, 22 hostile
  bank documents and 13 hostile exciter documents.
- **`cyrius fuzz` drives both loaders**: 27 entry points, 25 f64 slots (a bank's sample rate
  and each mode field, an exciter's amplitude) and 40 id slots (exciter lengths). The run
  grows from 26,927 cases to 27,611.
- [ADR-0013](docs/adr/0013-modal-bank-and-exciter-serialize-standalone.md), and
  [ADR-0014](docs/adr/0014-garjan-documents-are-not-rust-old-documents.md), which states for
  the first time that garjan's documents are not `rust-old`'s, with the table of
  differences.

### Changed

- **`exciter_new` and `exciter_reset` refuse a negative duration**, a `usize` in Rust, with
  `GARJAN_ERR_INVALID_PARAMETER`, so the API builds nothing the loader refuses. Every synth
  computes its duration from positive inputs, so no synth changes.
- **The JSON read and splice helpers moved to `src/error.cyr`** as `garjan_json_read_f64`,
  `garjan_json_read_int` and `garjan_emit_array_head`, shared by the soorat and modal
  codecs. soorat's private copies are gone.
- `garjan_json_open` accepts an array under `modes`. The soorat loaders drop their own
  array-tag checks, which repeated `garjan_json_open`'s.
- The "a non-object document is refused by every deserializer" group in
  `tests/garjan.tcyr` counts all 27 deserializers. It had stayed at 22 through 2.7.0.
- The roadmap drops 2.8.0. What remains waits on a decision (2.9.x) or on something
  outside this repository.

### Verified

- **Bit-identical**: all 21 audio hashes, and every synth's `*_to_json` bytes and the block
  each restored synth renders, against 2.6.3's baseline. The bank's new fields never
  reach a synth's document.
- **Revert proof**: each of the codecs' guards, reverted alone, fails `tests/modal.tcyr`.
  Five did not on the first run. Three were redundant and were removed: a check for a
  missing `"dsp"`, which leaves no `"mb"` either; a null check on `"mb"`, which bayan's
  tag check already covers; and a check that `modes` is an array, which
  `garjan_json_open` already makes. The other two needed sharper tests: an exciter with
  no `amplitude`, and an empty bank whose state is not an array.
- **dhvani**, on its own pins with this bundle: environment, bundle, bundle_synth,
  integration, integration_advanced, creature and mechanical pass, and its main binary
  builds with no undefined function and no duplicate garjan symbol.
- **Symbol collisions**: none across garjan's 540 names, the 45 vendored files and
  dhvani's closure.
- `cyrius audit` exits 0, the build has no warnings, and the suite is 35 suites and
  1,149 assertions, up from 1,120.

## [2.7.0] - Port closure

The port's last Rust module, the three items that waited on dhvani's pins, the Rust tests
the port had dropped, the newest naad, hisab and goonj, and a rename that clears garjan's
one name collision in dhvani. cyrius stays **6.7.18**, still
its newest release. **All 21 audio hashes match 2.6.3**, and so does every synth's
serialized document and its restored output. dhvani can take this bundle without moving
anything else.

### Added

- **`src/soorat.cyr`: visualization data for soorat**
  ([ADR-0012](docs/adr/0012-soorat-visualization-data-is-ported-ungated.md)). It ports
  `rust-old/src/integration/soorat.rs`, the last unported module, without waiting on soorat:
  the module is plain data and never called soorat.
  - `precipitation_field_rain` and `_snow` build a field of `PrecipitationParticle`s,
    `fire_emitter_from_intensity` a `FireEmitter`, and `wind_field_uniform` and `_gradient`
    a `WindField`. Accessors: `precipitation_field_len` / `_particle`, `wind_field_len` /
    `_vx` / `_vz`, and the derived `Type_field` ones.
  - Each type has `*_to_json` and `*_from_json_str`. The loaders refuse a missing member, a
    non-finite number, an `is_snow` other than 0 or 1, and a wind field whose velocity count
    is not `nx * nz`.
  - A field holds at most `GARJAN_MAX_FIELD_POINTS` (2^20) points. A negative count or grid
    size, or a larger one, is refused, and `nx * nz` is tested without forming a product
    that could wrap. Rust had no bound.
  - `[f32; N]` fields and arguments are flattened (`position_x`/`_y`/`_z`, `nx`/`nz`), so
    the JSON shape differs from Rust's.
- **`voice_pool_next_active(p, start)`**, the port of `VoicePool::active_voices`. Rust
  returned an iterator; this returns the next active slot index, or `VOICE_NONE`, and
  allocates nothing.
- **The Rust tests the port had dropped or weakened.** An independent audit of `rust-old/`
  matched every `integration.rs` test by name and found 11 with no counterpart and about
  15 weakened. `tests/garjan.tcyr` now ports them, 413 → 506 assertions:
  - the modal bank's Nyquist guard, reset and impulse decay; the half-sine exciter;
    impact velocity, shatter debris and determinism; `MaterialModeConfig` serde; a
    triggered footstep; the voice pool's ageing, stealing and active-voice walk;
  - deterministic replay of all nine synths `integration.rs` replays, where the port
    replayed two;
  - **every variant of friction, creak, rolling, whoosh, whistle, insect, wingflap,
    underwater and surf makes sound**, as `integration.rs` asserted. `renders_ok` only
    checked finiteness, so a variant gone silent would have passed;
  - the bridge's edge cases: wind at 0, 10, 20 and 40 m/s, fire at 500 and 3000 K, threat
    levels 0 and 5, and the distance-gain clamp.

  All of them pass: the port had not regressed, it was under-tested. Only
  `test_serde_roundtrip_modal_bank` and `test_serde_roundtrip_exciter` remain, because
  the port has no standalone codec for either. The roadmap's 2.8.0 decides.
- `tests/soorat.tcyr` (90 assertions): Rust's ten soorat tests, plus exact values, the size
  limits, f32::signum's zero and NaN cases, byte- and bit-identical round trips, and 25
  hostile documents.
- **`cyrius fuzz` covers the three soorat loaders and constructors**: 25 entry points, 20
  f64 slots and 37 id slots. The run grows from 25,672 cases to 26,927.
- `tests/naad_failure.tcyr` also checks naad's real `NAAD_ERR_ALLOCATION` code.

### Changed

- **`garjan_json_get` calls `bayan_json_v_obj_get_by_cstr`**, no longer allocating a `Str`
  per lookup. It went through the Str lookup because `_by_cstr` does not exist before cyrius
  6.6.13, and dhvani was on 6.6.10.
- **`whistle` calls naad's `filter_svf_process_sample_into`**, with its output on the
  stack, and `whistle_svf_band_pass`, the copy of naad's filter step, is gone with its
  parity test. naad has had the `_into` form since 2.3.2. Output is bit-identical, and the
  benchmark is 3.6% slower, because naad's step also computes the two outputs whistle
  discards.
- **6.7.x syntax is allowed in `src/`**: `const` for tables, `bool`, and `!`. It was held
  back for dhvani's 6.6.10. Nothing is converted for its own sake.
- `garjan_json_open` accepts an array under `particles` and `velocities`, as it did under
  `slots`, through the new `garjan_json_array_key`.
- **The internal `DcBlocker` struct is `GarjanDcBlocker`**, and its derived functions
  `GarjanDcBlocker_*`. prani declares a `DcBlocker` too, so in dhvani, which links both,
  cycc kept prani's nine derived functions over garjan's, with a warning. That was harmless
  only while both structs had the same three 8-byte fields in the same order. Rust's
  `DcBlocker` was `pub(crate)`, so no public name of the port changes, and documents do not
  change either: synths carry the blocker as flattened `dcb_*` fields. Code outside garjan
  that called `DcBlocker_*` on a garjan blocker should use `GarjanDcBlocker_*`.
- The roadmap is reorganized around what each item waits on: 2.8.0 (a decision), 2.9.x
  (performance that changes samples), watch items and 3.0.0. The soorat gate is gone.

### Dependencies

- **naad 2.3.3 → 2.3.5, hisab 3.4.1 → 3.5.0, goonj 2.3.1 → 2.3.2**, each its project's
  newest tag, and each pinning the others' versions. None of the 12 dependency functions
  garjan calls changed signature, and no audio hash moved.
  - naad 2.3.4 fixes upstream items U1 and U1b: its constructors return
    `NAAD_ERR_ALLOCATION` on a refused allocation instead of writing through it. garjan's
    checks already handled a negative result, so nothing in `src/` changed. Refusing each
    allocation of every synth constructor in turn, 650 cases, faulted 312 times against
    naad 2.3.3 and never against 2.3.5.
  - naad 2.3.4 renamed `power_spectrum` to `naad_power_spectrum`. garjan never called it.
- **sakshi is a stdlib leaf**, no longer a `[deps.sakshi]` package, because hisab 3.4.2
  dropped its package. The bytes are the same 2.5.10. The lock drops sakshi's row.
- The floor for garjan's dep set is still cyrius 6.7.2, re-measured.

### Verified

- **Bit-identical across the bump**: all 21 audio hashes, every synth's `*_to_json`
  bytes, and the block each restored synth renders.
- **dhvani**, on its own pins (cyrius 6.7.18, naad 2.3.3, hisab 3.4.1, goonj 2.3.1) with
  this bundle: environment 10/10, bundle, bundle_synth, integration 41/41,
  integration_advanced 125/125 and creature 12/12 pass, and its main binary builds with no undefined
  function. A canary proved the 2.7.0 bundle was the one under test.
- **Symbol collisions**: none across garjan's 534 names and the 45 vendored files, and,
  after the `GarjanDcBlocker` rename, none across dhvani's closure: 69 other bundles and
  dhvani's own source. dhvani's build no longer warns about a duplicate garjan function,
  and its creature suite, which uses prani's `DcBlocker`, passes.
- **Revert proof**: each of the soorat module's 10 guards, reverted alone, fails
  `tests/soorat.tcyr`. Three entries first added to `garjan_json_open`'s shared key lists
  were caught by nothing, because the soorat loaders already refuse those values, and were
  removed.
- `cyrius audit` exits 0, the build has no warnings, `cyrius distlib --check` is in sync,
  and the suite is 35 suites and 1,120 assertions, up from 34 and 936. The 26 benchmarks
  are flat, median -0.2%.

## [2.6.3] - The P(-1) sweep

Audit, hardening and refactor release, with no toolchain or dependency change. It is the
third full audit, written up in
[`docs/audit/2026-11-07-audit-3.md`](docs/audit/2026-11-07-audit-3.md): 32 defects fixed,
each with a test shown to fail without its fix. **All 21 audio hashes match 2.6.2.** The
one deliberate exception is water's Stream LFO for intensity outside 0..1, which now
matches `rust-old` ([ADR-0011](docs/adr/0011-water-stream-lfo-follows-the-raw-intensity.md)).

### Fixed

- **A document can no longer restore a state that no public call reaches**
  ([ADR-0010](docs/adr/0010-a-document-restores-only-states-the-api-can-produce.md)).
  Before, `*_from_json_str` accepted:
  - an even rng increment, which can freeze PCG and hang `rng_poisson`. The audit's `cloth`
    document hangs, and `rust-old` hangs on it too;
  - a NaN or infinite value in `"dsp"` filter memory, which made output non-finite from
    then on, and a zero noise or LFO generator state, which is stuck;
  - a negative value in a field that was unsigned in Rust, such as `sample_position`,
    `decay_samples` or the exciter's position, and a `bool` field of 2;
  - voice slots outside their Rust types: `active` 2, priority 256, a negative age, or a
    tag above 2^32;
  - intensities, speeds and distances outside the range their setters clamp to, and
    derived fields that disagreed with their source. bubble's decay time, precipitation's
    `decay_samples` and foliage's event length could make one call run for hours;
  - `null`, `1e999`, a string or a bool where a number belongs;
  - a `"dsp"` that is not an object, and a document the tree parser refuses but the field
    reader accepts. Both loaded without their live state, and the caller was not told.
- **Out-of-range ids fell through to the last variant** in `exciter_new`,
  `exciter_reset`, `generate_modes`, `texture_band_mix` and `underwater_apply_config`.
  `impact_synthesize` reset the synth before refusing a bad impact type, then returned a
  silent buffer. All of these now refuse first
  ([ADR-0006](docs/adr/0006-out-of-range-enum-ids-are-rejected.md)).
- **`voice_pool_tick`'s age wrapped** where Rust saturates, so the pool stole the wrong
  voice. `voice_pool_allocate` now refuses a priority outside 0..255 and a tag outside
  32 bits.
- **A refused allocation is reported, not written through**
  ([ADR-0005](docs/adr/0005-allocation-failure-is-an-error-code-not-an-abort.md)). Before,
  unchecked `vec_new` and `str_builder_new` results reached a write, 72 `"dsp"` puts
  could hand bayan a null node, `modal_bank_new`'s failure surfaced as
  `SYNTHESIS_FAILED`, and `garjan_vec_zeros(n)` could wrap. All 28 `noise_new` results are
  now checked too, ready for the day naad's constructor can fail.
- **`generate_modes` seeds as Rust's `as u64` does** for a negative resonance. The
  difference was not audible.
- **The audio oracle and the fuzz harness passed `MATERIAL_WOOD` to `rolling_new` and
  `creak_new`.** They now pass `ROLLING_WHEEL` and `CREAK_HINGE`, which have the same
  value, so no hash moves.

### Changed

- **Water's Stream LFO follows the raw intensity, as in `rust-old`.** Intensity 1.5 now
  gives Rust's 3.5 Hz where 2.6.2 gave 2.5 Hz. An intensity below -0.25, or one that is not
  finite, now returns `GARJAN_ERR_SYNTHESIS_FAILED` and logs an error, as Rust returns
  `Err`. Water documents gain an `lfo_rate` member, and older documents load as they did.
- **Documents that 2.6.2 loaded can now be refused**, for the reasons under Fixed.
  garjan's own documents still load, with one exception: a NaN stored through the API is
  written as `null`, which no longer loads.
- **The three copied families share their openings.**
  - Every deserializer starts with `garjan_json_open`.
  - Every synth buffer comes from `garjan_synth_buffer`.
  - Every `"dsp"` member goes through `garjan_dsp_put`.
  - Every generator restore goes through `rng_restore`.

  `garjan_dsp_node` is removed. The bundle still compiles under dhvani's cyrius 6.6.10 and
  tags.
- **`lib/boxed.cyr`, `lib/callback.cyr` and `lib/tagged.cyr` are removed.** Nothing
  included them, and `cyrius deps` does not re-create them. The lock has 45 entries.
- The roadmap drops the finished 2.6.3 section. Its leftovers are filed under 2.8.x and
  2.x.x.

### Added

- **`cyrius fuzz` drives the API as well as documents.** A malformed stage feeds malformed
  numbers and duplicate keys, which 2.6.1 checked by hand. An API stage feeds 9 hostile
  f64 values through 31 constructor, setter and duration slots, and 5 hostile ids through
  32 enum slots. The run grows from 19,603 cases to 25,672.
- `tests/naad_failure.tcyr`, which makes `noise_new` fail and checks that all 21
  constructors report it.
- [ADR-0010](docs/adr/0010-a-document-restores-only-states-the-api-can-produce.md) and
  [ADR-0011](docs/adr/0011-water-stream-lfo-follows-the-raw-intensity.md).

### Verified

- **Revert proof:** 30 guards were reverted one at a time, and every one now fails a test
  or the harness. Four were not caught on the first run, and their tests were added or
  tightened.
- **Fault injection:** 9,238 refused allocations across every construct, load, synthesize
  and serialize path. 8,584 end cleanly. Every remaining crash or exit traces to naad, the
  derive reader, the stdlib builder or bayan, and the audit lists each for filing
  upstream.
- **An independent review** found seven defects, all fixed or recorded. It also checked
  1,078 synth states for bit-identical continuation and dhvani's `tests/environment.tcyr`
  under dhvani's pins.
- `cyrius audit` exits 0, the build has no warnings, and the suite is 34 suites and
  936 assertions, up from 847.

## [2.6.2] - The roadmap's quick repairs

Maintenance release, with no toolchain or dependency change. Two items the roadmap listed
as blocked upstream turned out to be fixable here, and one known bug and the benchmark it
was hiding are fixed. **All 258,048 raw samples match 2.6.1.**

### Fixed

- **`whistle` no longer allocates per sample.** naad's `filter_svf_process_sample` returns a
  heap `SvfOutput`, which cost 5 GB/hour in a continuous stream and emptied the 2 GiB arena
  in about 25 minutes. Every `process_block` now allocates nothing. naad's allocation-free
  `_into` form is missing from dhvani's naad 2.2.4, so `whistle_svf_band_pass` copies the
  seven-line filter step, and a test holds it to naad's own filter bit for bit over 20,000
  samples, denormal flush included. If naad changes that step, CI goes red.
- **`*_synthesize` retains only what it returns.** Growing a buffer by pushes kept every
  outgrown copy in an arena that never frees. All 21 paths and impact's excitation buffer
  now build it in one allocation, through `garjan_vec_zeros`, which returns
  `GARJAN_ERR_ALLOCATION` where a push aborted the process.

  | One second at 44.1 kHz | 2.6.1 | 2.6.2 |
  |---|---:|---:|
  | `fire_synthesize` retains | 1,048,472 B | **352,952 B** |
  | `whistle_synthesize` retains | 2,459,672 B | **352,952 B** |
  | `whistle` streaming retains | 1,411,200 B | **0 B** |

- **`surface` was bounded by the wrong enum.** It is a `Terrain` in `rust-old/`, but
  `precipitation_new` and `precipitation_from_json_str` checked it against
  `MATERIAL_CERAMIC`, so hail and snow accepted the two ids past `TERRAIN_WET`.
  [ADR-0006](docs/adr/0006-out-of-range-enum-ids-are-rejected.md) says these are refused,
  and now they are.
- **The hail benchmark measured gravel.** `tests/garjan.bcyr`, `scripts/audio-hash.cyr` and
  `tests/garjan.tcyr` passed `MATERIAL_*` ids as the surface. `MATERIAL_METAL` is 0, and 0
  is `TERRAIN_GRAVEL`, which has no resonant modes, so "hail/metal" never ran the modal
  bank. Fixed in all three. The benchmark row rises from 1.36 to 1.86 ms, and the oracle's
  `precipitation` hash moves, because both now measure what they say.

### Changed

- **The roadmap is reorganized.** Completed items are gone, the 2.6.3 P(-1) sweep is
  scheduled next with its method and open items, and later work is grouped into 2.7.x to
  2.x.x by gate. The port-completeness method moves to
  [`docs/guides/port-completeness.md`](docs/guides/port-completeness.md).
- **The last 2.x maturity criterion is met.** The roadmap said garjan had no downstream
  consumer. dhvani calls it from `src/environment.cyr`, and its `tests/environment.tcyr`
  passes all 10 on this bundle under dhvani's own pins.
- [`BENCHMARKS.md`](BENCHMARKS.md) is refreshed. The suite is 847 assertions, up from 825.

### Verified

- **The three repairs move no sample.** 21 synths and 258,048 raw samples match 2.6.1 on
  the old fixtures. Applying the surface guard and correcting the callers were kept as
  separate steps: the guard moved no hash, and the correction moved exactly one.
- **All 21 synthesize paths use the helper**, and all 22 deserializers refuse before their
  first read, each counted by measurement rather than by trusting the rollout.
- Each repair's test failed before its fix. `cyrius audit` exits 0, the build has no
  warnings, `cyrius fuzz` passes all 19,603 documents, and the hostile sweep shows no crash
  or hang, with one change: an out-of-range `surface` is now refused.
- `dist/garjan.cyr` builds under dhvani's cyrius 6.6.10 and tags with no undefined function
  from garjan, and all 21 synths round-trip there. The collision audit is zero across 426
  symbols.

## [2.6.1] - Newest cyrius and dependencies

Toolchain and dependency release. `cyrius` 6.7.9 -> **6.7.18**, `naad` 2.3.0 -> **2.3.3**,
`hisab` 3.4.0 -> **3.4.1**, `goonj` 2.1.0 -> **2.3.1**, `sakshi` 2.5.8 -> **2.5.10**, and
bayan 1.5.13 -> **1.11.1** from the snapshot; ganita stays 1.2.15. Each is its project's
newest tag, checked against GitHub, and they agree: naad, hisab and goonj pin exactly 6.7.18,
and hisab's sakshi 2.5.10 is the copy 6.7.18 folds. **No garjan source or test changes, no
sample moves, and the consumer floor stays cyrius 6.7.2.**

### Changed

- **The JSON parsers are stricter.** bayan 1.11 refuses duplicate keys, leading zeros,
  integers outside i64 and malformed numbers such as `1.` and `-`, and it caps nesting at
  128. Of 5,835 documents built to hit these, 60 that used to load are now refused, and
  nothing moved the other way. garjan's writer emits none of them. A document the tree
  parser refuses but the field reader accepts loads without its `"dsp"` live state, as a
  pre-2.5.0 document does; that path needs a hostile document.
- **Noise-driven synths are faster**, with no output change: rain -28%, footstep -14%,
  whoosh, wind, rolling, water and foliage about -11%, median -3.9%, and nothing slower
  than whistle's +1.3%. [`BENCHMARKS.md`](BENCHMARKS.md) is refreshed on a quiet machine,
  which closes the gap 2.6.0 left. naad reports the pink-noise and biquad work behind this.
- `lib/` grows to 48 files: bayan and goonj bring `slice`, `hashseed`, `simd`, `chrono` and
  seven `lib/unicode/` files through their bundles, and `cyrius deps` vendors them. The
  smoke binary grows from 3.19 to 4.32 MB, and hisab's ganita demand falls from 18 to 15.
- `cyrius deps` now names `lib/boxed.cyr`, `lib/callback.cyr` and `lib/tagged.cyr` as outside
  the declared footprint. They are kept, and match the snapshot only because their bytes
  did not change this time: the tool reports them but does not refresh them.
- **`whistle` is no longer blocked upstream.** naad 2.3.2 added the allocation-free
  `filter_svf_process_sample_into`, but dhvani's naad 2.2.4 does not have it, so calling it
  would break dhvani's build. It stays a roadmap item until dhvani moves.

### Verified

- **Audio output is bit-identical to 2.6.0.** 21 synths and 258,048 samples over three
  blocks, compared raw, show no difference, every `scripts/audio-hash.cyr` hash matches, and
  trig and `exp` output is unchanged.
- **The writer stays inside the stricter parser.** All 21 documents are byte-identical to
  2.6.0, and 715 round trips of real state at 8, 44.1, 192 and 768 kHz, up to 200 blocks in,
  each parse in the tree parser, keep `"dsp"` and restore, on both toolchains.
- **Hostile input.** 4,628 cases across 6.7.9 and 6.7.18 change no outcome, and 5,835
  duplicate-key and malformed-number documents give no crash or hang.
- **`cyrius fuzz` passes all 19,603 documents in about 12 s**, and against an unmutated
  control on 6.7.18 the same seven mutants are each caught.
- **The consumer floor is measured, not inherited.** With this dep set, 6.7.2, 6.7.5, 6.7.9,
  6.7.10, 6.7.14, 6.7.16, 6.7.17 and 6.7.18 build and run, and 6.7.1 and 6.6.20 fail at
  compile time. dhvani's cyrius 6.6.10 and its own tags build this bundle with no undefined
  function, reachable or not, and all 21 synths round-trip there. `dist/garjan.cyr` differs
  from 2.6.0 only in its version line.
- **The language changes do not reach garjan.** It has no narrow struct field, typed struct
  local, enum or `Str` field, so 6.7.10's packed layout and handle rules miss it.
- No arity change across the 49 library fns garjan calls, none of them is gone, and naad's
  filter and noise enums and the four structs garjan restores are unchanged. The collision
  audit is zero across 424 symbols and all 48 vendored files.
- `lib/`: 45 of 48 files byte-identical to the 6.7.18 snapshot, the other three byte-identical
  to their tags' `dist/`. `cyrius deps --verify` and `--locked` both pass.
- `cyrius audit` exits 0, the build has no warnings, all 33 suites pass, 825 assertions, and
  the five examples run.

### Known issues

Still open from 2.5.3 and recorded in [`state.md`](docs/development/state.md):
`precipitation_new` and `precipitation_from_json_str` bound `surface` with the wrong enum.

## [2.6.0] - Onto the cyrius 6.7.x language minor

Toolchain and dependency release. `cyrius` 6.6.20 -> **6.7.9**, `naad` 2.2.5 -> **2.3.0**,
`hisab` 3.3.7 -> **3.4.0**, `goonj` 2.0.6 -> **2.1.0**, `sakshi` 2.5.7 -> **2.5.8**, with
bayan 1.5.13 and ganita 1.2.15 from the snapshot. This is the matched set for 6.7.9: naad
2.3.0, hisab 3.4.0 and goonj 2.1.0 pin it exactly, sakshi 2.5.8 is the copy 6.7.9 folds, and
the next tag of each dependency needs 6.7.18. **No garjan source or test changes, and no
sample moves.** It is a minor because the floor moves for consumers who adopt this dep set.

### Changed

- ⚠ **Adopting this dep set needs cyrius 6.7.2 or later.** sakshi 2.5.8 declares its syscall
  numbers `const`, which arrives at 6.7.2, and goonj pulls sakshi in. Measured with a
  consumer of this bundle on these tags: 6.7.2 and 6.7.9 build and run, 6.7.1 and 6.6.20
  fail at compile time. The failure is loud, not silent.
- **A consumer on older tags is unaffected.** `dist/garjan.cyr` differs from 2.5.3 only in
  its version line, and it does not carry the dependencies. It builds under dhvani's cyrius
  6.6.10 with dhvani's own naad, hisab, goonj and sakshi tags, with no undefined function,
  reachable or not, and all 21 synths round-trip through JSON there.
- `lib/` and `cyrius.lock` are regenerated. `lib/boxed.cyr` and `lib/tagged.cyr` are refreshed
  by hand from the snapshot again: nothing requires them, so `cyrius deps` left them at
  their 6.6.20 bytes, and both `--verify` and `--locked` pass over that.
- hisab's ganita demand falls from 20 symbols to 18, and the smoke binary grows from 2.85
  to 3.19 MB with the dependency bundles.

### Verified

- **Audio output is bit-identical to 2.5.3.** 21 synths and 258,048 samples over three
  blocks, compared raw, show no difference, and every `scripts/audio-hash.cyr` hash matches.
  The same comparison moved 71,426 samples at the last bump, so it can see a change.
- **Hostile sweep, 6.6.20 against 6.7.9.** 4,628 cases, each in its own process, change
  no outcome, with no crash or hang.
- **`cyrius fuzz` passes all 19,603 documents, and the harness still fails when it should.**
  Against an unmutated control on 6.7.9, the same seven mutants as 2.5.3 are each caught.
- **The language changes do not reach garjan.** `src/`, `tests/`, `scripts/` and the examples
  have no lone `!`, which was a no-op until 6.7.3 and so would have flipped, no `~`, no unary
  `-`, and no name 6.7.x reserves. 6.7.7's arity check on forward calls finds nothing.
- No arity change across the 49 library fns garjan calls, none of them is gone, and naad's
  filter and noise enums are unchanged. The collision audit is zero across 424 symbols
  and all 37 vendored files. Trig and `exp` accuracy against libm is unchanged.
- `lib/`: 34 of 37 files byte-identical to the 6.7.9 snapshot, the other three byte-identical
  to their tags' `dist/`. `cyrius deps --verify` passes all 37.
- `cyrius audit` exits 0, the build has no warnings, and all 33 suites pass, 825 assertions.
- Benchmarks are flat: median -1.2% across the 26 ops over three interleaved pairs, with
  ranges overlapping on 23. The machine was at a load average near 25, so
  [`BENCHMARKS.md`](BENCHMARKS.md) keeps 6.6.20's figures until a quiet run replaces them.

### Known issues

Still open from 2.5.3 and recorded in [`state.md`](docs/development/state.md):
`precipitation_new` and `precipitation_from_json_str` bound `surface` with the wrong enum.

## [2.5.3] - cyrius 6.6.20, and the buffer a saturating `f64_to` stopped bounding

Toolchain and dependency release, plus the one regression that move exposed. `cyrius`
6.6.3 -> **6.6.20**, `naad` 2.2.2 -> **2.2.5**, `hisab` 2.11.2 -> **3.3.7**, `goonj`
2.0.4 -> **2.0.6**, `sakshi` 2.4.11 -> **2.5.7**, with bayan 1.5.12 and ganita 1.2.14
from the snapshot. This is the matched set for 6.6.20: naad 2.2.5, hisab 3.3.7 and
goonj 2.0.6 pin it exactly, and the next tag of each needs cyrius 6.7.x.

### Fixed

- **A hostile `prop_decay` killed `impact_from_json_str`.** Cyrius 6.6.8 made `f64_to`
  saturate: +Inf and anything past 2^63 went from `INT64_MIN` to `INT64_MAX`.
  `impact_build_naad` sized its excitation buffer behind a `< 0` floor, which had been
  catching the old sentinel by accident. **All 803 assertions stayed green**; only
  driving hostile documents through both toolchains found it.

  | `"prop_decay"` | 2.5.2 on 6.6.3 | Unguarded on 6.6.20 | 2.5.3 |
  |---|---|---|---|
  | Past 2^63 samples: `9.3e18`, `1e19`, `9223372036854775807`, `1e308`, `1e999` | built, then `synthesize` refused | aborts, `vec: capacity overflow` | refused at load |
  | Inside i64, past `GARJAN_MAX_SAMPLES`: `1e10` | aborts, `vec: capacity overflow` | aborts, `vec: capacity overflow` | refused at load |

  The second row was never bounded, on any toolchain. The aborts were measured under a
  6 GB address-space limit.

  It now takes `garjan_validate_sample_count`, as every other vector-sizing path does.
  2.5.1's *"every function that builds a vector must have the guard"* check covered
  the synthesize paths and missed this constructor helper. Table materials sit far
  below the cap: the longest decay reaches 2.3 M samples at 768 kHz, against 44.1 M.

The next three are older than this release and fail on 6.6.3 as well. The new fuzz
harness found all of them.

- **Any non-object document crashed all 21 synths.** `""`, `null`, `1`, `true`, `"x"`,
  `[]`, `[` and `not json` were each a SIGSEGV: the derived reader returns 0 for them,
  and every `*_from_json_str` read a field through that 0. They now return
  `GARJAN_ERR_INVALID_PARAMETER`. All 22 entry points refuse before their first read,
  checked by measurement rather than by trusting the rollout.
- **A bad `steal_policy` crashed `voice_pool_from_json_str`**, which dereferenced the error
  `voice_pool_new` returned. It now returns that error. A document with no `slots` array
  is refused as well, where it used to come back as a default pool.
- **A JSON `null` could hang synthesis forever.** The derived reader stores `null` as NaN,
  and `rng_poisson` never returned on a NaN rate. Infinity times zero gets there too, as
  in `"wind_speed":1e999` with `"base_flap_rate":0`, which no per-field check can see.
  This hung `fire`, `bubble`, `cloth`, `precipitation` and `underwater`, and the same
  inputs through their constructors and setters. A NaN rate now gives no events, and
  valid rates stay bit-identical. Rust hangs on this input, so this is a deliberate
  divergence: [ADR-0009](docs/adr/0009-a-nan-event-rate-means-no-events.md).

### Changed

- **`tests/garjan.fcyr` is a real harness.** It was a scaffold stub that ignored its input,
  so `cyrius fuzz` exercised no garjan code and "fuzz passes" in earlier entries meant
  nothing. It now drives 19,603 hostile documents through all 22 deserializers in 13 to
  31 s: each number against 20 hostile values, every pair of root fields against
  zero-and-infinity combinations, dropped keys, truncation, corrupted `dsp` nodes,
  garbage, 100,000-deep nesting, and 3,000 seeded random edits. Every case gets its own
  forked child with a time and memory limit, and a failure prints the document to replay.
  CI now runs it, so a release gates on it too.
- **The build is warning-clean: 92 warnings to 0.** The upgrade checklist requires it.
  - The 80 `bayan_json_v_obj_get` calls moved to a new `garjan_json_get`, one helper in
    `src/error.cyr`. It cannot be the obvious `bayan_json_v_obj_get_by_cstr`: that fn
    first exists at cyrius 6.6.13, and `dist/garjan.cyr` compiles under the consumer's
    toolchain, so renaming to it broke dhvani on 6.6.10. The helper takes the Str lookup,
    whose null, non-object and key handling match on 6.6.3, 6.6.10 and 6.6.20, at the
    cost of one `Str` per lookup on the deserialize path only.
  - 12 `#inline` markers the compiler was ignoring are gone. The 5 it honours stay.
- **`dist/garjan.deps` shrinks to `bayan`.** `cyrius distlib` 6.6.18 and later names only
  what the fold needs beyond its named deps, and the bundle now opens with a generated
  `include "lib/bayan.cyr"`. A consumer that received another leaf through garjan's
  sidecar must declare it.
- **`cyrius.lock` is regenerated**, and `lib/boxed.cyr`, `lib/callback.cyr` and
  `lib/tagged.cyr` are refreshed by hand from the snapshot. Nothing requires them any
  more, so `cyrius deps` left them at their 6.6.3 versions.
- **12 of 21 synths change value, inaudibly** (see *Verified*). x86 `f64_sin` left x87
  `fsin` for fdlibm at cyrius 6.6.9, which is the expected source; this was not
  attributed synth by synth.
- **`cyrius audit` passes again.** It exited 1 on 6.6.3 as well. All 81 undocumented
  public fns have doc comments: 43 in `src/` and 38 in `tests/`, 35 of those test entry
  points. The 55 lint warnings in `tests/` are gone: 39 lines re-wrapped, 7 blank runs
  collapsed, and 9 long JSON documents moved onto a `json_doc` join helper. Every doc
  comment was written from the fn's body.
- Stale figures re-measured: the suite entered this release at **803 assertions**, not
  836, which had counted the 33-suite summary line, and it now has **825**; the
  integration suite is 364, up from 354, not 288; ganita
  demand is hisab 20, goonj 6, naad 3; `surf`'s real-time factor was understated by half.

### Verified

- `lib/`: 34 of 37 files byte-identical to the 6.6.20 snapshot, the other three
  byte-identical to their tags' `dist/`. `cyrius deps --verify` passes all 37.
- **Value sweep, 6.6.3 against 6.6.20.** 21 synths, 258,048 samples over three blocks:
  71,426 differ, none by more than 8.85e-13 of peak (-241 dB, `impact`), with no length,
  non-finite or sign-of-zero change. Nine synths are bit-identical. The fix and the
  warning cleanup leave every `scripts/audio-hash.cyr` hash unchanged.
- **Hostile sweep, 6.6.3 against 6.6.20.** 4,628 cases, each in its own process: nine
  values through every f64 setter and non-sample-rate constructor argument, ten through
  each numeric field of all 21 JSON documents (the first three of an array). The only
  change is the first row above, now refused. The new test fails on the unguarded code
  with `vec: capacity overflow`.
- No arity change across the 52 library fns garjan calls, and naad's filter and noise
  enums are unchanged. `f64_le` and `f64_ge` left `lib/` as compiler builtins, and
  `f64_fmod` left it too; a compiled call to each returns the right answer.
- The collision audit is zero across 424 symbols and all 37 vendored files.
- The 2.5.3 bundle builds under cyrius 6.6.10 with naad 2.2.4, hisab 2.11.2, goonj 2.0.5
  and sakshi 2.5.2, the pins of dhvani, garjan's only consumer: no undefined function,
  reachable or not, and all 21 synths round-trip through JSON there.
- Benchmarks are flat: median +0.8% across the 26 ops against 6.6.3, built and run back
  to back. `cyrius audit`, `cyrius fuzz` and `cyrius distlib --check` are clean.
- **The harness can fail.** Against an unmutated control, seven mutants were each built
  and caught: the `impact_build_naad` guard, the non-object guards, the `steal_policy`
  check and the NaN check removed in turn, the coverage check sabotaged, and two older
  guards removed, 2.0.2's `max_voices` clamp and the `swarm_count` clamp. Without the
  impact guard it fails with `vec: alloc failed` under its 2 GiB limit, which is the same
  doubling that reports `vec: capacity overflow` under 6 GiB.
- **The audit cleanup changes no code.** With comments and whitespace removed and each
  `json_doc` call expanded back to its literal, all 68 files in `src/` and `tests/` match
  their earlier form exactly. Every suite's assertion count and every
  `scripts/audio-hash.cyr` hash is unchanged.

### Known issues

This is older than this release and is recorded in
[`state.md`](docs/development/state.md).

- `precipitation_new` and `precipitation_from_json_str` bound `surface` with
  `MATERIAL_CERAMIC` (9), but it is a terrain id (`TERRAIN_WET` is 7). Hail and snow accept
  the invalid ids 8 and 9; surface rain rejects them further in.

## [2.5.2] - Unblocked by cyrius 6.6.3

Toolchain-pin release. `cyrius` 6.6.2 -> **6.6.3**; no source change.

6.6.2 could not compile this project. `#inline` became a real directive at cyrius
v6.5.63, which taught the compiler's PASS 2 to arm the directive — but PASS 1, the
declaration-collection scan, was never taught to CONSUME the token. An unconsumed
directive there falls through to the catchall and **terminates the scan**, so every
declaration after the first `#inline` went unregistered and the next `#derive`d
struct reached the parser as an unknown top-level token. The error named the struct,
which was innocent, hundreds of lines from the real trigger.

cyrius 6.6.3 closes both halves in all seven per-target compiler forks. Re-vendored
and rebuilt against it; tests green.

## [2.5.1]

Full audit sweep of everything added since 2.0.2. **Three defects fixed, one
hardening change** — write-up in
[`docs/audit/2026-08-30-audit-2.md`](docs/audit/2026-08-30-audit-2.md). All
three share the root cause the 2.0.2 audit found: **the deserialize path did
not enforce what the constructor enforces.**

### Fixed — `*_from_json_str` never validated `sample_rate`

None of the 21 deserialize entry points validated the JSON-supplied
`sample_rate`. The 2.0.2 fix made them propagate `*_build_naad`'s error, which
*looked* like validation because most `build_naad`s construct a naad component
that rejects a bad rate — but `bubble_build_naad` only calls `noise_new`, which
cannot fail. So `bubble_from_json_str` with `"sample_rate":0.0` **constructed
successfully**, stored 0, and `bubble_synthesize` then returned an **empty
buffer with no error**. All 21 now validate directly, as `*_new` does.

### Fixed — `*_from_json_str` never re-validated enum ids

2.2.0 rejected out-of-range enum ids at 21 constructors and 10 dispatchers, but
not on deserialize. `bubble_new(99, sr)` was rejected while
`bubble_from_json_str` with `"bubble_type":99` was **accepted and stored 99** —
reaching exactly the silent wrong-table behaviour
[ADR-0006](docs/adr/0006-out-of-range-enum-ids-are-rejected.md) exists to
prevent. 26 restored ids across 18 synths are now checked against the same
named bounds the constructors use.

### Fixed — `impact_synthesize_velocity` had no sample-count guard

2.4.0 applied `garjan_validate_sample_count` at 20 sites by matching
`f64_mul(<Type>_sample_rate(self), duration)`. This one computes it with the
**operands reversed**, so the scripted rollout skipped it silently. 21 of 21
guarded now. The check that caught it was "every function that builds a vector
must have the guard" — not "every match of the pattern was rewritten".

### Hardened — insect stack buffers had zero margin

`insect_process_block` indexes two 64-byte stack buffers (8 f64 slots) by
`swarm_count`. All three writers clamp to 1..8, so it was correct — but with no
margin, and a future cap raised without resizing them would corrupt the stack
silently. Now bounded at the point of use.

### Verified clean

The 2.5.0 `"dsp"` loaders stood up to twelve hostile documents — `dsp` as
null/number/string/array, wrong-typed component values, empty arrays, arrays of
objects, a 40-element octave array against a 16-slot vector, truncated arrays,
malformed JSON — with no crash and no non-finite output.

Also confirmed: no raw `alloc(` outside `garjan_alloc`; no unguarded
pointer-returning helper results across ~160 call sites; all 3 stack buffers
correctly sized in bytes; all 8 runtime setters clamp; `process_block` allocates
nothing on 20 of 21 synths (`whistle` remains the documented, upstream-blocked
exception).

**836 assertions** across 33 suites (was 825). Lint 0 warnings, 0 lines over 120
chars, audio bit-identical to 2.5.0.

## [2.5.0]

Closes the last outstanding parity divergence: serde now carries the live DSP
state, so a restored synth resumes exactly where it left off. See
[ADR-0008](docs/adr/0008-serde-carries-live-dsp-state.md).

### Fixed — a restored synth resumed with zeroed filter memory

Rust derived `Serialize`/`Deserialize` over **all** fields, naad components
included; the `#[cfg]` gated whether a field *existed*, not whether it was
serialized. So a Rust save/restore round-tripped the live DSP state. The port
dropped those fields and rebuilt the components from scalars, so a synth saved
mid-stream resumed with **zeroed biquad memory, reset noise position and reset
LFO phase** — audible as a discontinuity.

**The gap survived three releases of serde testing because every serde test
checked JSON round-trip idempotence** — serialize, deserialize, re-serialize,
compare strings. That passes perfectly while every filter is silently zeroed.
The check that detects it is to warm a synth, snapshot, restore, run **both**
forward, and compare sample for sample. That is now done for all 21 synths.

### How it is carried

A `"dsp"` member is spliced into the existing `#derive(Serialize)` params
object rather than flattening state into named fields, which works because:

- the derive-generated parser **ignores unknown keys**, so
  `*Params_from_json_str` still reads the scalars from the combined document;
- bayan's value tree reads `"dsp"` from that same document and supports nested
  arrays — so pink noise's 16 octave values are an array, not 16 named fields;
- state is stored as raw **i64 bit patterns**, not JSON floats. In Cyrius an f64
  *is* an i64 bit pattern, so the round-trip is exact by construction.

| Component | State carried |
|---|---|
| `BiquadFilter` | `z1`, `z2` |
| `StateVariableFilter` | `ic1eq`, `ic2eq` |
| `Lfo` | `phase`, `sh_value`, xorshift word |
| `NoiseGenerator` | rng word, `brown_prev`, `pink_counter`, `pink_running_sum`, + 16 octaves for pink |
| `ModalBank` | `state_re`/`state_im` per surviving resonator |
| `Exciter` | `position`, `active`, `Rng` state + inc |

**Backward compatible** — a document written before 2.5.0 has no `"dsp"`
member; the synth resumes without live state exactly as it did before.

### Found while doing it

- **`foliage` holds a modal bank named `snap_modal`**, which a grep for
  `modal_bank` misses. It was caught only because the per-synth parity check
  failed on foliage alone while the other 20 passed — a reminder that the
  per-synth check is what has teeth, not the aggregate.
- **bayan's object API is asymmetric by design**: `bayan_json_v_obj_set` takes
  its key as a **`Str`**, `bayan_json_v_obj_get` takes a **cstring**. Passing a
  cstring to `obj_set` builds a tree that segfaults when serialized. There is a
  banner in `lib/bayan.cyr` saying so; it cost a debugging round anyway.

### Verified

- All 21 synths resume sample-identically, including every component type:
  pink noise (wind, texture, surf, underwater), SVF (wind, whistle), LFO
  (water, texture, underwater, foliage, whistle), modal banks and exciters
  (impact, footstep, creak, rolling, cloth, friction, precipitation, foliage),
  and the null-modal-bank case (footstep on non-resonant terrain).
- Synthesis itself is unchanged — `scripts/audio-hash.cyr` bit-identical.
- **825 assertions** across 33 suites (was 797), warning-clean.

## [2.4.0]

Bounds the size parameters that drive allocation. See
[ADR-0007](docs/adr/0007-bounded-duration-and-sample-rate.md).

### Fixed — unbounded duration / sample rate

`rust-old/src/dsp.rs:39` validated a duration as **positive and finite** and
nothing more, and the port copied that faithfully — so `1e8` seconds passed
validation, then sized a **4.4-trillion-sample** buffer and killed the process
allocating it. The 2.0.2 audit found this and deliberately left it, because
capping is a divergence from the oracle rather than a bug fix.

Three bounds now, in `src/dsp.cyr`:

```cyrius
var GARJAN_MIN_SAMPLE_RATE_HZ = 1;          # below this is not audio
var GARJAN_MAX_SAMPLE_RATE_HZ = 768000;     # highest standard hi-res rate
var GARJAN_MAX_DURATION_S     = 600;        # 10 minutes per synthesize call
var GARJAN_MAX_SAMPLES        = 44100000;   # 1000 s at 44.1 kHz
```

**The sample count is the binding constraint, and it needs its own check** —
neither input alone is sufficient. 600 s is unremarkable at 44.1 kHz (26.5 M
samples) and ruinous at 768 kHz (461 M), so a pair of individually-legal inputs
could still produce an illegal buffer. A new `garjan_validate_sample_count` is
applied at all 20 `*_synthesize` sites right after the count is computed;
`garjan_validate_sample_rate` and `garjan_validate_duration` gained range checks
so every constructor and synthesize inherits them.

`GARJAN_MAX_SAMPLES` was chosen against the allocator rather than by taste:
44.1 M f64 samples is ~353 MB ideally and ~1.05 GB as actually built, because
`*_synthesize` grows its vector by doubling from capacity 16 (~3x overhead,
measured — blocked on a missing stdlib `vec_with_capacity`). That leaves
headroom inside `ALLOC_MAX` (2 GiB).

Deliberately generous — real calls are seconds, not minutes. The bounds are
named constants and the tests reference the names, not literals, so tightening
them later is a one-line change.

**12 new assertions** (791 total), including the composite case: 600 s at
768 kHz is rejected although both inputs are individually in range.

## [2.3.0]

Performance: the `insect` hot spot the 2.1.0 benchmark expansion exposed.
**Bit-identical output** — verified across all 21 synths and, additionally, all
3 insect types at every swarm count 1..8.

### Changed — insect per-sample loop

`insect_process_block` runs its inner loop once per swarm voice: 352,800 times
per second of audio at swarm 8. Three layers of redundant work removed, all of
it pure hoisting — no floating-point reassociation.

- **Per-voice invariants hoisted out of the sample loop.** `freq` and
  `phase_offset` depend only on the voice index, yet were recomputed every
  sample — including an 8-branch `insect_detune` chain. Worse, the CicadaDrone
  branch never reads `freq` at all, so that was pure waste on the slowest type.
  Now computed once per block into two 8-slot stack buffers.
- **The insect type is branched on once, outside the loop**, into three
  specialized loops. This removes a per-voice-per-sample function call and lets
  each branch hoist its own accessor reads (`insect_type`, `mod_rate`,
  `chirp_rate`, `noise_gen`, `shape_filter`).
- **`TAU * mod_rate * t` is voice-invariant** but was rebuilt for all 8 voices
  every sample; likewise `chirp_rate * t` in the cricket branch. Computed once
  per sample now.

| type (swarm 8) | before | after | change |
|---|---|---|---|
| wing buzz | 36.4 ms | 27.4 ms | −24.7% |
| cricket chirp | 24.3 ms | 18.4 ms | −24.3% |
| cicada drone | 49.6 ms | 42.5 ms | −14.3% |

Cicada gains least because it is the type dominated by naad rather than by
garjan's arithmetic.

### Measured, not guessed

The first attempt — hoisting per-voice invariants alone — bought only 2-3%, so
the components were profiled directly before going further. Per 352,800 calls,
against an empty-loop baseline of 0.88 ms: **biquad 11.9 ms, `f64_sin`
10.6 ms, noise 7.1 ms, one accessor read 0.54 ms, and constant construction
~0 ms.**

Two things fell out of that:

- **cycc already constant-folds** `f64_div(f64_from(6), f64_from(10))` — it
  costs the same as an empty loop. Hoisting constants for speed is pointless;
  hoisting accessor reads and invariant sub-expressions is not. This is recorded
  in `BENCHMARKS.md` so the next optimization pass does not repeat it.
- ~30 of the remaining 42.6 ms is per-voice DSP the algorithm genuinely
  requires. Further gains need an algorithmic change (a recurrence oscillator
  rather than a `sin` per voice per sample), which would not be bit-exact.

## [2.2.0]

First of the deliberate-divergence items: out-of-range enum ids are now
rejected instead of silently absorbed. See
[ADR-0006](docs/adr/0006-out-of-range-enum-ids-are-rejected.md).

### Fixed — an invalid enum id silently selected the last variant

Rust's enums made an invalid variant **unrepresentable**; the port carries them
as module-prefixed integers and dispatches with `if`/`elif` chains ending in a
bare `else`. So an out-of-range id did not fail — it returned the **last
variant's table**. `material_properties(99)` returned Ceramic.
`surf_new(0.5)` returned Storm. No error, no log, quietly wrong audio.

**This was live in this repository's own harnesses.** The 2.1.0 benchmark suite,
the `scripts/audio-hash.cyr` bit-exactness oracle and the cross-module
integration suite all passed an f64 where `surf_new` / `underwater_new` expect
an enum id (`F64_HALF`, and a depth in metres). An f64's *bit pattern* is a huge
integer, so every call fell through:

- the "surf renders at every intensity" sweep tested **Storm four times**;
- the "underwater renders at every depth" sweep tested **Shallow three times**;
- the published `surf` and `underwater` benchmark figures measured the wrong
  configuration. Corrected in `BENCHMARKS.md`.

The per-module suites (`tests/surf.tcyr`, `tests/underwater.tcyr`) had it right
all along — the defect was confined to harnesses added during 2.0.5/2.1.0.

### Added

- **`garjan_enum_invalid(id, max_id)`** in `src/error.cyr`, applied at
  **21 public constructors and entry points** and **10 pointer-returning table
  dispatchers**. Bounds are written as the *named* maximum variant
  (`MATERIAL_CERAMIC`, not `9`) so adding a variant cannot silently narrow the
  accepted range. All 30 dispatcher call sites already checked `garjan_is_err`
  (a consequence of the 2.0.3 allocation guard), so no caller changes were
  needed.
- Regression tests pinning the contract, including the specific
  f64-where-an-id-belongs case. **779 assertions** across 33 suites (was 764).

Deliberately not covered: dispatchers returning a bare `f64`
(`lod_mode_factor`, `rain_intensity_amplitude`, `impact_type_force`,
`friction_filter_freq`, `creak_shape_filter_freq`) — a negative return is a
valid value there, so an error code would be ambiguous, and they are reachable
only through an already-validated constructor.

### Verified

`scripts/audio-hash.cyr` shows **19 of 21 synths bit-identical**; the two that
changed are `surf` and `underwater`, which now receive the configuration they
were always labelled with. The guards altered no valid-path behavior.

## [2.1.0]

Parity completion — everything Rust shipped that the port had not. Additive
only: no behavior change to any existing API, and `scripts/audio-hash.cyr`
confirms every synthesizer's output is bit-identical to 2.0.5.

### Added — cross-module integration suite

`tests/garjan.tcyr` was a **two-assertion placeholder** (`assert(1, "true is
true")`) standing in for Rust's 134 integration tests. It is now a real suite:
**2 → 288 assertions**, taking the project from 478 to **764**.

Scoped deliberately rather than transcribing all 134. Many of Rust's tests are
per-type serde round-trips and per-synth constructor checks that the 33
per-module suites already cover; re-porting those would duplicate, not add.
This file owns what no per-module suite *can* assert:

- the **uniform validation contract** across all 21 constructors — a synth that
  forgets `garjan_validate_sample_rate` is invisible to its own module suite if
  that suite only tests the happy path;
- **exhaustive enum variant sweeps** — all 10 materials, all 32 terrain ×
  movement pairs, every intensity / type / size. This is the highest-value part:
  Rust enums became module-prefixed ints, so a dropped variant produces **no
  compile error**, it silently falls into the final `else`;
- **cross-synth relative invariants** — heavier rain louder than light, closer
  thunder louder than distant;
- uniform silence gates, empty-buffer and multi-block streaming, determinism
  replay, builder-vs-direct equivalence, bridge→synth wiring, LOD monotonicity,
  and voice-pool stealing.

### Added — benchmarks, 5 → 26

`tests/garjan.bcyr` now mirrors `rust-old/benches/benchmarks.rs` in full. The
expanded set **overturns the previous optimization priority**:

- **`insect` (swarm of 8) is the hot spot at 50.3 ms/s of audio (~20x
  real-time)** — five times slower than the next-worst synth. The old
  five-benchmark set named `wind` as the worst target; `wind` is mid-table.
- **The old `cloth` figure was measuring near-silence.** Cloth takes a silent
  fast-path until `cloth_set_wind_speed` is called, which the previous harness
  never did — 1.02 ms was an early return, not synthesis. With wind blowing it
  is 2.02 ms. The harness now sets every event-driven synth's driving parameter
  before timing.

See [`BENCHMARKS.md`](BENCHMARKS.md) for the full table.

### Added — examples and audit write-up

- **Five runnable examples** in `docs/examples/`, which previously held only
  `.gitkeep` while `CLAUDE.md` advertised it: `weather_scene`,
  `forest_ambience`, `combat_impacts`, `error_handling`, `logging`, plus a
  README. All build and run.
- **[`docs/audit/2026-08-30-audit.md`](docs/audit/2026-08-30-audit.md)** — the
  2.0.2/2.0.3 sweep written up, satisfying a maturity criterion. It records the
  **refuted** findings too (no undersized stack buffers exist; zero symbol
  collisions with the dependency bundles; no API drift across the 2.0.1 bump),
  since "we checked and it was fine" is worth keeping.

### Fixed — log level semantics were inverted

`sakshi_set_level` is a verbosity **ceiling**: sakshi emits when
`event_level <= configured_level`, and the levels run `SK_FATAL=0` … `SK_TRACE=5`,
so **lower is quieter**. Four call sites used `sakshi_set_level(5)` intending
"quiet" and were in fact selecting the *loudest* setting. Corrected to
`SK_ERROR` in `tests/garjan.tcyr`, `tests/garjan.bcyr`,
`scripts/audio-hash.cyr` and the `error_handling` example; the `logging`
example, which had the semantics backwards in its narrative, was rewritten to
demonstrate them correctly.

Also fixed: `scripts/audio-hash.cyr` passed a `MATERIAL_*` id where
`footstep_new` takes a `TERRAIN_*`. Only the footstep hash changes; the other
20 synths are unaffected.

### Fixed — the math-library attribution was wrong

The port audit recorded that `rust-old/src/math.rs` (an f32 `sin/cos/exp/sqrt/
powf` shim) was "superseded by ganita's f64 transcendentals". That was asserted
from reading `math.rs`'s surface, never verified, and is **wrong**: five of the
six float functions garjan calls — `f64_sin`, `f64_cos`, `f64_exp`, `f64_sqrt`,
`f64_abs` — are **cycc intrinsics**, defined nowhere in `lib/`. ganita supplies
only `f64_pow`, one of its 133 functions.

ganita is still a required dependency, but for the *deps*: hisab needs 19 of its
symbols (including the whole `mat_*` linear-algebra family), goonj 5, naad 2.
Dropping it breaks the build through them, not through garjan.

Accuracy is now measured rather than assumed — 401 trig points over `[0, 4π]`
and 241 `exp` points over `[-12, 0]`, against correctly-rounded libm:
**`f64_exp` and `f64_sqrt` are bit-exact**, `f64_cos` 1.4e-20, `f64_sin`
2.8e-17, `f64_pow` ≤4 ULP. The worst deviation is ~4 billion times smaller than
a 24-bit audio LSB. Recorded in architecture note
[002](docs/architecture/002-where-the-transcendentals-come-from.md), along with
the parity consequence it makes explicit: **the port can never be bit-identical
to `rust-old`**, because Rust computed in f32 (epsilon 1.2e-7) and the port in
f64 (2.2e-16). Parity with the oracle is structural, not sample-for-sample —
which is why `GARJAN_EPSILON` is deliberately `f32::EPSILON`.

Corrected in `cyrius.cyml`, `docs/development/roadmap.md` and
`docs/development/state.md`.

### Fixed — port-audit claims re-verified

Prompted by the ganita finding, every claim in the port audit was re-checked.
Most held; three did not.

- **Enum parity is now verified by VALUE, not just by name.** The original check
  only confirmed a constant existed whose name ended with the variant name — it
  never compared discriminants, and for five enums with colliding variant names
  (`Small`/`Medium`/`Large`, `Moderate`/`Heavy`) it could have matched the wrong
  family entirely. Re-checked: **all 106 variants ported, 103 preserving Rust's
  exact discriminant**; the 3 exceptions are `GarjanError`, deliberately
  remapped to negative codes. `StoneSize`, `UnderwaterDepth`, `BirdSize`,
  `SurfIntensity`, `RainIntensity` and `Material` were pinned by exact prefix.
- **The item-level audit silently skipped `integration/`.** Its extractor used
  `glob('*.rs')` rather than `rglob`, so the reported "219 public items checked"
  never covered `integration/soorat.rs`. Actual coverage is ~223 of 242; soorat
  was known to be unported only from a separate file-existence check.
- **The module count omitted the dropped fallback.** Beyond the 4 unported
  files, **~232 lines of `#[cfg(not(feature = "naad-backend"))]` fallback across
  19 ported modules** were also dropped — deliberately
  ([ADR-0002](docs/adr/0002-dual-code-paths.md)), but "30 of 34 modules" implied
  more completeness than that.
- **`VoicePool::active_voices` is a genuine API-shape gap**, not the clean
  equivalence originally implied: Rust returned an iterator of active
  `(index, &VoiceSlot)` pairs and Cyrius has no iterators. Reachable by looping
  `voice_pool_slot` + `VoiceSlot_active`. (`slot_mut` *is* properly covered —
  `voice_pool_slot` is bounds-checked and returns 0, matching `.get_mut()`'s
  `None`.)

Confirmed sound on re-check: `lib.rs` contains no behavior (module declarations,
a prelude, and a `#[cfg(test)]` Send+Sync assertion); `integration/mod.rs` is 7
trivial lines; soorat is genuinely absent from the port; there are no
`pub const`/`static`/`trait`, no manual trait impls and no `Default` derive, so
the behavioural surface really is fns/structs/enums; and `DcBlocker`'s ported
formula and clamp bounds are bit-exact (`0x3FECCCCCCCCCCCCD` == 0.9,
`0x3FEFFF2E48E8A71E` == 0.9999).

The [verification recipe](docs/development/roadmap.md#port-completeness) was
rewritten around the checks that actually caught these.

### Deferred — output-vector pre-sizing is blocked upstream

Every `*_synthesize` builds its output by pushing from capacity 16. Measured:
**1,048,472 bytes retained to produce one second of audio, against an ideal of
352,824** — ~3x overhead, ~695 KB wasted per call, permanently (the arena never
frees). That growth *is* the entire allocation cost of a `synthesize`.

It is **not fixed here**, because it cannot be fixed cleanly from garjan. The
Cyrius stdlib has no `vec_with_capacity` or `vec_reserve` — `lib/vec.cyr`
exposes only `vec_new()`, which hardcodes capacity 16. The alternative is to
hand-construct the vector header from garjan, which means coupling to
`lib/vec.cyr`'s private `[data][len][cap]` layout; an upstream layout change
would then corrupt silently, and `CLAUDE.md` forbids modifying `lib/`. The
right fix is a stdlib addition. Recorded with the measurement so the case for
it is concrete.

## [2.0.5]

Per-sample hot-path optimization. **Every change is bit-exactness-preserving**,
verified by diffing a raw-bit hash of every synthesizer's output before and
after — not inferred from the suite passing.

### Changed — loop-invariant work hoisted out of per-sample loops

Only hoisting and redundant-pass elimination. **No floating-point
reassociation**, which would have changed results.

- **`wind_process_block`, `texture_process_block`** — folded the second
  DC-blocking pass into the generation loop. Both write each index exactly
  once, in order, so the blocker sees identical inputs in identical order;
  this removes a `vec_get` + `vec_set` per sample plus a whole extra traversal.
  The other ten synths with a separate DC pass were left alone: they accumulate
  (fire adds crackle over roar, rain adds drops), so the pass genuinely has to
  come last.
- **`thunder_process_block`** — hoisted `crack_div` and its f64 conversion,
  `-10.0`, `-2.0`, `sr*decay_time`, and the 0.8/0.6 gains. Also dropped a
  `vec_get` of a slot just written to 0, keeping it as `f64_add(0, x)` rather
  than a plain store so a `-0.0` contribution still normalises exactly as before.
- **`surf_process_block`** — eleven envelope breakpoints (0.2/0.25/0.3/0.45/0.55),
  the `-3.0` gain and the jitter range were rebuilt every sample, several twice.
  The `1/period` reciprocal is now recomputed only on a wave-cycle boundary,
  where `period` actually changes, instead of once per sample.
- **`fire`, `rain`, `cloth`** — per-event decay lengths converted to f64 once per
  event instead of once per sample of the tail; block `width` hoisted out of the
  event loop; amplitude/duration ranges and envelope constants hoisted.
- **`water_process_stream`** — the 0.7/0.3 modulator terms, matching what the
  sibling `water_process_waves` already did.
- **`rolling_process_block`** — `rotation_rate` and the phase increment are
  fixed before the loop (velocity, radius and sr are all locals), so two divides
  and a multiply per sample are gone.
- **`friction_process_block`** — `velocity`/`pressure` read once instead of
  through accessors per sample; neither is written in the loop.
- **`footstep_process_block`** — `modal_bank` read once. `footstep_fire_step`
  resets the bank's *state* but never reassigns the pointer, so it is invariant.

### Results

Median of 5 runs, against the median of the 2.0.2-2.0.4 runs:

| Synth   | Before   | After    | Change |
|---------|----------|----------|--------|
| wind    | 10.95 ms | 10.34 ms | −5.6%  |
| thunder | 5.43 ms  | 5.25 ms  | −3.3%  |
| fire    | 4.46 ms  | 4.36 ms  | −2.2%  |
| rain    | 3.74 ms  | 3.69 ms  | −1.3%  |
| cloth   | 1.02 ms  | 1.02 ms  | ~0     |

Modest, and worth stating plainly: **most of the remaining time is inside the
naad bundle** — per-sample noise generation and biquad/SVF filtering — not in
garjan's own arithmetic. The largest win (wind) came from deleting a whole pass
over the buffer, not from hoisting constants. `cloth` did not move because its
flap events are sparse, so the inner loop it optimises rarely runs. Further
gains need naad-level or algorithmic work, not more hoisting.

### Added

- **`scripts/audio-hash.cyr`** — the bit-exactness oracle used for this work.
  Prints a rolling hash of the raw f64 bit patterns of every synth's output over
  three successive blocks, so any last-ulp or ±0.0 change is visible. Capture
  before, change, rebuild, diff. Event-driven synths are excited first, because
  an unexcited synth outputs silence and hashes to 0 — which would make the
  oracle vacuously pass. Hashes are deliberately **not** committed as golden
  values: they pin one toolchain, dep set and architecture.

**478 assertions** across 33 suites, unchanged and all green.

## [2.0.4]

Arena-lifetime fix — the item 2.0.3 left open. 2.0.3 made heap exhaustion
*detectable*; this release stops the streaming paths from marching toward it.
Audio output is bit-identical, verified by direct equivalence tests rather than
inferred from the suite passing.

### Fixed — the two streaming paths that grew the arena on every block

The bump allocator never frees, so anything allocated per block accumulates for
the life of the process. Two hot paths did exactly that. Both were *faithful*
ports — Rust allocated per call too — but Rust's values were dropped, and here
they are not.

- **`impact_generate` built a fresh `Exciter` (and its `Rng`) on every call** —
  **64 bytes per block**. Mirrors `rust-old/src/impact.rs:194`
  (`let mut exciter = Exciter::new(...)` inside the generate loop). `Impact` now
  caches one exciter, built alongside the other reconstructable components in
  `impact_build_naad`, and reconfigures it per call via the new
  `exciter_reset`.
- **`texture_process_block` allocated a 24-byte band-mix buffer every block** —
  **24 bytes per block**. The table is now written through
  `texture_band_mix_into(out, texture_type)` into a stack buffer
  (`var mixbuf[24]` — 24 bytes = three f64 slots). The owning
  `texture_band_mix` is retained for API compatibility and delegates to the
  same helper, so there is one definition of the table.

Measured over 200 `process_block` calls: impact **12,800 -> 0 bytes**, texture
**4,800 -> 0 bytes**. At 44.1 kHz with 512-sample blocks (~86 blocks/s) that was
roughly 27 MB/hour between them, which reaches the 2 GiB `ALLOC_MAX` in about
three days of continuous streaming.

### Added

- **`rng_seed(self, seed)`** (`src/rng.cyr`) — re-seeds an existing `Rng` in
  place, reproducing exactly what `rng_new(seed)` would have produced. Factored
  *out of* `rng_new`, which now calls it, so there is a single definition of the
  seeding sequence and the two cannot drift.
- **`exciter_reset(self, type, duration, amplitude)`** (`src/modal.cyr`) —
  equivalent to `exciter_new` + `exciter_trigger` minus both allocations. It
  re-seeds the exciter's rng to the new `EXCITER_RNG_SEED` constant (31337,
  now shared with `exciter_new`), which is what makes reuse bit-exact:
  without it a `NOISE_BURST` excitation would drift from block 2 onward.
- **`texture_band_mix_into(out, texture_type)`** (`src/texture.cyr`).

### Verified

Bit-exactness is asserted directly, not assumed:

- `exciter_reset` reproduces `exciter_new` + `exciter_trigger` sample-for-sample
  across all three excitation types, and a *reused* exciter matches a freshly
  built one on every repeat (`tests/modal.tcyr`).
- `rng_seed(s)` reproduces `rng_new(s)`'s stream (`tests/rng.tcyr`).
- `texture_band_mix` agrees with `texture_band_mix_into` for every texture type
  (`tests/texture.tcyr`).
- 50 consecutive `process_block` calls allocate **0 bytes** on both the impact
  and texture paths (`tests/impact.tcyr`, `tests/texture.tcyr`).

**478 assertions** across 33 suites (was 472). Benchmarks unchanged within noise.

### Still open

Arena growth is fixed for the *streaming* paths only. Every `*_synthesize` still
builds its output vec by pushing from capacity 16 (about a dozen doubling
reallocations per second of audio, all of them permanently retained), and the
allocator still has no free at all — a caller that constructs and discards
synths in a loop grows the arena regardless. Both are lifetime problems, not
detection problems.

## [2.0.3]

Completes the allocation-failure hardening deferred from 2.0.2. No behavior
change for valid input — all 33 suites pass unchanged, and the only new failure
mode is one that previously corrupted memory instead.

### Fixed — a failed allocation was indistinguishable from success

The stdlib `alloc` signals exhaustion by returning `0`, `garjan_is_err` treats
only `< 0` as an error, and `GARJAN_OK` **is** `0` — so `garjan_is_err(alloc(n))`
was `0` on failure and every error check passed. Constructors write through
their allocation on the very next line, so an OOM was a store to address 0.

- **New `garjan_alloc(size)` guard** in `src/error.cyr`, mapping `alloc`'s `0`
  onto the new `GARJAN_ERR_ALLOCATION` (`-4`) so the existing
  `if (garjan_is_err(p) == 1) { return p; }` idiom catches it. Deliberately does
  not log: `error.cyr` is L0 and the `aero`/`creature`/`rng`/`voice` test entries
  include it *without* `logging.cyr`, and a reachable undefined function is a
  hard build error since cyrius 6.5.36.
- **All 85 direct allocation sites** routed through the guard and checked.
- **~70 further sites** where a pointer-returning helper was consumed unchecked
  — `rng_new`, `garjan_dcblocker_new`, `voice_slot_new`, `modal_modespec_new`,
  `exciter_new`, `modal_bank_new`, `texture_band_mix`, `generate_modes` and the
  `*_config` table builders. Nested uses like `Fire_set_rng(self, rng_new(6661))`
  and `vec_push(slots, voice_slot_new())` were hoisted into checked locals; a
  partial guard would have been worse than none, since it looks safe while OOM
  still crashes elsewhere. 132 guards inserted in all.
- `material.cyr`'s table dispatchers needed no change — they are bare
  `return material_*_new(...)`, which already propagate.
- `src/main.cyr` checks and reports rather than returning a raw negative code,
  which would have become a bogus process exit status.

**Invariant to preserve:** `src/*.cyr` contains no raw `alloc(` outside
`garjan_alloc` itself. See ADR-0005 for the full rationale, including why
aborting (which is what Rust actually does on OOM) was rejected.

### Added

- **ADR-0005** — *Allocation failure is an error code, not an abort*, in
  `docs/adr/`, per CLAUDE.md's rule that divergence from the Rust oracle needs
  one. Rust's allocator aborts the process and `GarjanError` has exactly three
  variants, so adding a fourth is a real divergence rather than a bug fix.
- Regression tests in `tests/error.tcyr` pinning the distinction between raw
  `alloc` (undetectable failure) and `garjan_alloc` (detectable).
  **472 assertions** across 33 suites (was 466).

### Note on verification

The guard is verified directly — `alloc(-1)` returns `0` with
`garjan_is_err == 0`, while `garjan_alloc(-1)` returns `-4` with
`garjan_is_err == 1` — and coverage is verified mechanically (no unguarded
allocation or helper result remains in `src/`). End-to-end propagation under
*real* heap exhaustion was **not** exercised, since inducing it would mean
exhausting the machine's memory.

## [2.0.2]

Security and hardening release from a P-1 audit sweep. The deserialization
surface (`*_from_json_str`) was the weak point: it is the one set of entry
points that takes fully attacker-controlled input, and it was skipping the
validation its sibling constructors perform. No behavior changes for valid
input — all 33 suites pass unchanged.

### Fixed — security (all reachable from untrusted JSON)

- **`*_from_json_str` discarded the `*_build_naad` error code — 20 of 21 sites.**
  The `*_new` path has always checked it (`var b = X_build_naad(self); if
  (garjan_is_err(b) == 1) { return b; }`); the deserialize path called it bare.
  `*_build_naad` returns *before* assigning the naad component pointers when a
  constructor rejects its input, and `*_from_json_str` never validates the
  JSON-supplied `sample_rate` the way `*_new` does. So a well-formed document
  with `"sample_rate":0.0` returned a **non-negative pointer** whose component
  fields were left 0 — the caller's `garjan_is_err` check passed, and the first
  `process_block` dereferenced null. Confirmed as a SIGSEGV against 2.0.1 and
  re-confirmed as a clean `GARJAN_ERR_SYNTHESIS_FAILED` after the fix.
  `foliage` was the single site that already did this correctly.
- **`voice_pool_from_json_str` sized the pool from `max_voices`, not the slots
  array.** Rust derives `Deserialize` on `slots: Vec<VoiceSlot>`, so serde
  allocates exactly as many slots as the array carries and never calls
  `VoicePool::new`. The port passed the raw `max_voices` scalar into
  `voice_pool_new`, whose push loop allocates one `VoiceSlot` per unit against
  an arena that never frees — so `{"max_voices":2000000000,"slots":[]}`, about
  40 bytes, exhausted memory. Now bounded by the array length, which is a no-op
  on any well-formed round-trip and restores parity with Rust.
- **`insect_from_json_str` restored `swarm_count` without its 1..8 clamp.**
  Every other path enforces that invariant, and the eight `det0..det7` fields
  physically encode it. `swarm_count` bounds the per-sample inner voice loop, so
  an unclamped value made one `process_block` effectively unbounded — with
  `insect_detune` saturating every index >= 7 to `det7` instead of trapping, so
  nothing downstream noticed.

### Fixed — build hygiene

- **`cyrius audit` failed its fmt gate.** Root cause: `cyrius fmt --check`
  **false-negatives**. It reported `src/builder.cyr` clean while the formatter
  itself rewrote 20 lines of it. Reformatted (whitespace only). Note for future
  work: verify formatting by running the formatter into a scratch copy and
  diffing, not by trusting `--check`.

### Added

- Regression tests for all three security fixes, in `tests/fire.tcyr`,
  `tests/voice.tcyr` and `tests/insect.tcyr`, each driving a genuinely hostile
  document rather than a round-tripped one. **466 assertions** across 33 suites
  (was 460).

### Known, deliberately not fixed here

- **A failed allocation is indistinguishable from success.** `alloc` returns `0`
  on exhaustion (`lib/alloc.cyr`), but `garjan_is_err` only treats `< 0` as an
  error and `GARJAN_OK` *is* `0` — so `garjan_is_err(alloc(...)) == 0` on
  failure. All ~85 `alloc(sizeof(X))` sites are unchecked and constructors write
  through the result immediately, making OOM a null-pointer store rather than a
  clean error. Reachability is low (it needs genuine memory exhaustion), and the
  fix touches every constructor, so it is deferred rather than bundled into a
  patch release. Tracked for 2.1.0.
- **No upper bound on `duration` or `sample_rate`.** `validate_duration` accepts
  any positive finite value, so 1e8 seconds sizes a 4.4-trillion-sample buffer.
  This is *faithful* to the oracle — `rust-old/src/dsp.rs:39` validated only
  positive-and-finite too — so adding a cap is a deliberate divergence and needs
  an ADR rather than a unilateral patch.
- **Per-sample hot-path hoisting** (loop-invariant constants rebuilt per sample
  across ~17 modules, and the second DC-blocking pass in the block synths).
  Behavior-preserving but broad; it belongs in its own change with before/after
  benchmarks, not in a security release.

## [2.0.1]

Maintenance release: toolchain, dependency, and vendored-stdlib refresh. No
intentional behavior change — the two source edits are mechanical renames
forced by upstream, both verified value-for-value against the old bundles.

### Changed
- **Cyrius toolchain pin 6.3.44 → 6.5.36** (`cyrius.cyml [package].cyrius`).
- **Dependencies bumped to latest releases** — naad 2.1.0 → **2.2.2**,
  hisab 2.6.7 → **2.11.2**, goonj 2.0.0 → **2.0.4**, sakshi 2.4.3 → **2.4.11**.
  The graph is self-consistent at these tags: naad 2.2.2 pins hisab 2.11.2 +
  goonj 2.0.4, goonj 2.0.4 pins hisab 2.11.2, and hisab 2.11.2 pins
  sakshi 2.4.11 — so garjan's transitive re-declarations match what each
  dependency consumes upstream.
- **Vendored stdlib re-synced** to the 6.5.36 snapshot; `lib/tagged.cyr` and
  `lib/callback.cyr` are newly vendored (pulled in as leaf requirements by
  naad 2.2.2 / hisab 2.11.2).

### Fixed (upstream renames)
- **`FILTER_*` → `NAAD_FILTER_*`** (30 call sites across 17 synth modules).
  naad 2.1.3+ prefixed its filter-mode constants as part of its cross-library
  de-collision work; the bare names were a hard compile error against 2.2.2.
  Verified a pure rename: both bundles define LOWPASS/HIGHPASS/BANDPASS/NOTCH/
  ALLPASS/LOWSHELF/HIGHSHELF/PEAK as 0-7 in that order, and
  `filter_biquad_new(filter_type, sample_rate, frequency, q)` is byte-identical
  — so no filter changes type or response.
- **`bayan_json_v_parse_str` → `bayan_json_v_parse_buf`** (`src/voice.cyr`).
  The stdlib renamed the cstr+len parse entry point because Cyrius routes
  `X(str, ...)` to `X_str` when that symbol exists, which was silently
  rewriting `bayan_json_v_parse(someStr)` into a 1-arg call to the 2-arg
  function and returning 0 for valid JSON. Same signature, drop-in.

### Verified
- Build clean; **33 test suites / 460 assertions, all green**; fuzz harness
  (`tests/garjan.fcyr`) passes; benchmarks re-measured (see `BENCHMARKS.md` —
  every synth is marginally faster on the new toolchain).
- `cyrius lint` 0 warnings across all 33 modules; `cyrius vet` clean;
  `cyrius distlib --check` in sync.
- **Symbol-collision audit**: garjan's 399 top-level `fn`/`var` symbols
  intersect naad, hisab, goonj, sakshi, bayan, ganita and math at **zero** in
  all directions. This matters because Cyrius emits no diagnostic for a
  duplicate top-level `var`, so a collision would shadow silently.
- **API drift audit**: every library function garjan calls was compared
  old-bundle vs new-bundle — no arity changes, nothing removed, and the final
  build emits no undefined-symbol warnings.

## [2.0.0] - Cyrius port

Full port of the crate from Rust to the **Cyrius** language (AGNOS ecosystem
migration). Major bump: the entire public surface moves from the Rust API to
the Cyrius `fn` API (constructors return pointers / negative error codes), so
this is a breaking change for every consumer. The original Rust sources are preserved under `rust-old/`; the
Cyrius port lives in `src/*.cyr` with per-module parity suites in `tests/*.tcyr`.
Build with `cyrius build src/main.cyr build/garjan`; test with `cyrius test`.

### Ported
- **32 modules, 6,186 lines of Rust → Cyrius.** Foundations (error, dsp, rng,
  lod, material, modal, contact, aero, creature, voice) + all 19 synthesizers
  (fire, weather [thunder/rain/wind], water, precipitation, bubble, impact,
  footstep, friction, creak, rolling, foliage, whoosh, whistle, cloth, insect,
  wingflap, underwater, surf, texture) + `builder` + `bridge`.
- **`f32` → `f64` throughout** (naad/hisab are f64-only); all float ops are
  explicit calls (`f64_add`/`f64_mul`/…). Enums → module-prefixed int constants.
- **PCG32 RNG ported bit-exactly** — verified against the Rust sequence, so all
  stochastic synthesis is deterministic across the port.
- **`Result<T>` → integer error codes** (`GARJAN_OK` / negative `GARJAN_ERR_*`);
  constructors return a heap pointer or a negative code.

### Wired (deliberately kept, unlike the naad port which dropped them)
- **Logging via [sakshi](https://github.com/MacCracken/sakshi)** — `src/logging.cyr`
  wraps `sakshi_warn`/`info`/`debug`/`error`/`fatal`; the `dsp` validators emit
  through it (the Rust `tracing::warn!` sites). Always compiled, runtime-gated by
  `sakshi_set_level`.
- **Serde via `#derive(Serialize)`** (Cyrius 6.3.44) — full `to_json`/`from_json`
  roundtrip on every enum, param/config struct, all 19 synthesizers (through a
  flattened `*Params` slice with naad components reconstructed on deserialize,
  mirroring Rust's `#[serde(skip)]`), the builders, and `VoicePool` (hand-rolled
  vec-of-`VoiceSlot` codec). `ModalBank`/`Exciter` are reconstructable DSP
  components, rebuilt from their inputs rather than serialized.

### Dependencies
- naad 2.1.0, hisab 2.6.7, goonj 2.0.0, sakshi 2.4.3 (git-pinned in `cyrius.cyml`).
  garjan consumes naad's noise/filter/LFO surface from the monolithic dist bundle.

### Deferred
- `integration/soorat.rs` (visualization data, feature-gated `soorat-compat`,
  no Cyrius consumer yet) remains in `rust-old/`; port it once soorat lands.

## [1.1.0]

### Added
- **integration/soorat** — feature-gated `soorat-compat` module with visualization data structures: `PrecipitationField` (rain/snow particle positions, velocities, sizes), `FireEmitter` (position, intensity, color temperature, flame height, ember rate), `WindField` (2D velocity grid with uniform and gradient constructors)

### Updated
- zerocopy 0.8.47 -> 0.8.48

## [1.0.0] - 2026-03-28

Initial release of garjan — environmental and nature sound synthesis for Rust.

### Added

#### Weather
- **Thunder**: distance-based crack + rumble with atmospheric filtering
- **Rain**: Poisson-distributed stochastic drops at 4 intensities (Light, Moderate, Heavy, Torrential)
- **Wind**: pink noise through state variable filter with LFO gust modulation
- **Precipitation**: hail (modal impacts on surfaces), snow (muffled noise), surface rain (terrain-dependent splatter) with 3 stone sizes
- **Surf**: breaking wave cycle with 3-phase model (approach, crash, wash) at 4 intensity levels
- **Underwater**: submerged ambience at 3 depths with rumble, surface noise, and stochastic bubbles

#### Impact & Contact
- **Impact**: 10 materials with modal synthesis (4-12 resonant modes per material), 4 impact types, velocity-sensitive synthesis, material interaction, shatter with debris cascade
- **Footstep**: 8 terrains (Gravel, Sand, Mud, Snow, Wood, Metal, Tile, Wet), 4 movement types, auto-timed with jitter, game-driven `trigger_step()` API
- **Friction**: stick-slip model (Scrape, Slide, Grind) with real-time velocity/pressure control
- **Creak**: low-frequency stick-slip (Door, Hinge, Rope, WoodStress) with tension/speed control
- **Rolling**: continuous contact (Ball, Wheel, Boulder, Barrel) with rotation bumps and hollow resonance
- **Foliage**: LeafRustle, GrassSwish (continuous + stochastic micro-events), BranchSnap (one-shot)

#### Aerodynamic
- **Whoosh**: object pass-by (Swing, Projectile, Vehicle, Throw) with speed-dependent envelope
- **Whistle**: wind through openings (Gap, Pipe, Bottle, Wire) with SVF resonance and pitch wobble
- **Cloth**: fabric flapping (Flag, Cape, Sail, Tarp) with Poisson-scheduled flap events

#### Creature & Fluid
- **Insect**: WingBuzz, CricketChirp, CicadaDrone with swarm mode (1-8 detuned voices)
- **WingFlap**: bird wing synthesis for Small, Medium, Large birds
- **Bubble**: Underwater, Boiling, Viscous, Pouring using Minnaert resonance model

#### Ambient
- **AmbientTexture**: 6 environments (Forest, City, Ocean, Cave, Desert, Night) with multi-band spectral shaping
- **Fire**: crackle (stochastic impulses) + roar (broadband noise), intensity-scaled

#### Engine
- **Modal synthesis**: `ModalBank` with N parallel damped complex resonators, SoA layout for SIMD auto-vectorization, 5 mode patterns (Harmonic, Beam, Plate, StiffString, Damped)
- **Voice management**: `VoicePool` with priority-based polyphony (Oldest, LowestPriority, None steal policies)
- **LOD**: `Quality` enum (Full, Reduced, Minimal) for CPU scaling of distant sources
- **Science bridge**: 18 dependency-free conversion functions mapping badal/pavan/goonj/ushma/vanaspati outputs to garjan parameters
- **Builder pattern**: `PrecipitationBuilder`, `FootstepBuilder`, `FrictionBuilder`

#### Infrastructure
- `process_block()` streaming API on all 25 synthesizers
- DC blocking filter on all synthesis outputs
- Dual code paths: `naad-backend` (proper filters/noise) + manual fallback (`no_std`)
- Duration and sample rate validation on all public entry points
- Deterministic synthesis: seeded PCG32 PRNG, bit-identical replay guaranteed
- Zero hot-path heap allocations in `process_block`
- `no_std` support via `libm` + `alloc`
- Serde (Serialize + Deserialize) on all public types
- Send + Sync on all public types
- `#[non_exhaustive]` on all public enums

[1.0.0]: https://github.com/MacCracken/garjan/releases/tag/v1.0.0
