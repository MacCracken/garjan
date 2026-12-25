# garjan — Benchmarks

Run: `cyrius bench tests/garjan.bcyr`

26 benchmarks, one for each in `rust-old/benches/benchmarks.rs`, though several run other
settings (see the note below the tables). Each `_1s` op is a
`process_block` over one second of audio (44,100 samples) at 44.1 kHz, so the
figure is the wall-clock time to synthesize 1 s of sound. Measured on x86_64
Linux; 20 iterations per synth (200 for the 512-sample ops).

| Synthesizer                | Time / 1 s audio | Real-time factor |
|----------------------------|------------------|------------------|
| cloth (Flag, 12 m/s)       | 1.46 ms          | ~684x            |
| precipitation (hail/metal) | 1.85 ms          | ~540x            |
| rain (Moderate)            | 1.92 ms          | ~522x            |
| wingflap (Medium)          | 2.25 ms          | ~444x            |
| bubble (Boiling)           | 2.36 ms          | ~424x            |
| fire                       | 3.41 ms          | ~293x            |
| whoosh (Swing)             | 3.99 ms          | ~250x            |
| thunder (2 km)             | 4.05 ms          | ~247x            |
| impact (glass shatter)     | 5.98 ms          | ~167x            |
| water (Waves)              | 5.98 ms          | ~167x            |
| footstep (gravel walk)     | 6.08 ms          | ~165x            |
| wind (15 m/s)              | 7.63 ms          | ~131x            |
| impact (metal strike)      | 7.75 ms          | ~129x            |
| rolling (wheel on wood)    | 7.74 ms          | ~129x            |
| foliage (rustle)           | 8.15 ms          | ~123x            |
| water (Stream)             | 8.20 ms          | ~122x            |
| whistle (Pipe)             | 10.55 ms         | ~95x             |
| friction (scrape metal)    | 10.65 ms         | ~94x             |
| underwater (Medium depth)  | 10.79 ms         | ~93x             |
| surf (Moderate, 2 s op)    | 22.96 ms         | ~87x             |
| texture (Forest)           | 11.95 ms         | ~84x             |
| impact (wood strike)       | 15.72 ms         | ~64x             |
| creak (Door)               | 16.39 ms         | ~61x             |
| **insect (swarm of 8)**    | **33.63 ms**     | **~30x**         |

Sub-block ops:

| Op                        | Time      |
|---------------------------|-----------|
| `process_block` wind, 512 | 88.5 us   |
| modal bank, 8 modes, 512  | 151.2 us  |

These times are from Cyrius 6.7.18 with naad 2.3.5 / hisab 3.5.0 / goonj 2.3.2, as the best
of 6 alternating rounds against the 2.6.3 build, at a load average near 5.5. Run-to-run
spread is roughly 3%, so treat single-run differences under that as noise. **On the pins of
2.9.0 every op is faster than its row**, by the cycles in the next note. The tables wait
for a quiet machine: at a load average near 60 a time measures the load.

> **These ops are not like-for-like with `rust-old/benches/benchmarks.rs`.** Several run
> other settings: thunder at 2 km, not 500 m; fire at 0.5, not 0.7; an insect swarm of 8
> cicadas at full intensity, renamed `insect_swarm_1s`, not 5 wing-buzzes at 0.6; impact
> through `process_block`, not `synthesize`. Compare the two tables only after aligning
> them (see the roadmap).

> **Moving to cyrius 6.7.24, naad 2.3.6, hisab 3.6.0 and goonj 2.4.0 (2.9.0) cut the work
> by almost half.** Against the 2.8.0 build on its own pins, the 26 ops take 32% to 53%
> fewer CPU cycles, median -44%, and 39% to 53% fewer instructions, median -47%. `insect`
> gained most (203.4 to 96.1 million cycles per second of audio, -53%), the modal bank
> least (-32%). Counted per op in user mode by the processor's own counters, which leave
> out the time an op waits for a core, over 12 alternating rounds on a Ryzen 7 5800H, the
> best round's cycles and the median round's instructions. Nearly all of it is the pins':
> the 2.8.0 source built on them runs the same number of instructions as 2.9.0, to 0.3%, but
> for the three impacts. Those run 2% to 5% fewer in 2.9.0, which no longer clears and
> fills a second buffer. The rest was not attributed between the compiler and the
> dependencies. On x86_64 every audio hash is unchanged. On aarch64 seven move, by rounding,
> see the [CHANGELOG](CHANGELOG.md).
>
> **2.8.0 was flat**: median +0.1% across the 26 ops against the 2.7.0 build, best of 6
> alternating rounds. A modal bank now stores each mode's frequency and decay when it is
> built, and processing is unchanged.
>
> **Moving to naad 2.3.5, hisab 3.5.0 and goonj 2.3.2 (2.7.0) was flat**: median -0.2%
> across the 26 ops. Every audio hash is unchanged. The one real move is whistle, +3.6%:
> it now calls naad's `filter_svf_process_sample_into`, which also computes the high-pass
> and notch outputs whistle discards, in place of a copy of the band-pass step. That was
> the price of dropping the copy, and the roadmap's control-rate update would more than
> repay it.
>
> **Moving from 6.6.3 to 6.6.20 was flat**: median +0.8% across the 26 ops, both
> built and run back to back on one machine. Most of the gap from the previous
> table is the machine, not the toolchain, so compare only same-machine runs.
> `surf` runs a 2 s buffer, so its factor is 2000 / time; the table used to divide
> 1000 by it, which understated the row by half.
>
> **Moving from 6.6.20 to 6.7.9 was flat as well**: median -1.2% across the 26 ops over
> three interleaved pairs, with ranges overlapping on 23 of them, on a machine at a load
> average near 25.
>
> **Moving from 6.7.9 to 6.7.18 sped up the noise-driven synths**: rain -28%, footstep
> -14%, whoosh, wind, rolling, water and foliage about -11%, median -3.9%, and nothing
> slower than whistle's +1.3%, on the best of 40 alternating rounds a side. naad's pink
> noise and biquad work fits that, but it was not attributed synth by synth.
>
> **Under load, wall-clock medians mislead.** Three interleaved pairs at a load average
> of 40 read thunder +77% and the median op +6%. Alternating the two binaries and taking
> each op's minimum read thunder +0.5%.

> **Corrected in 2.6.2.** The `precipitation` row measured gravel while labelled metal:
> `surface` is a `TERRAIN_*` id, the harness passed `MATERIAL_METAL`, which is 0, and 0 is
> `TERRAIN_GRAVEL`. Gravel has no resonant modes, so the row left out the modal bank. It
> now measures hail on metal, which accounts for most of its rise in the table.
>
> **Corrected in 2.2.0.** The `surf` and `underwater` rows previously measured
> the wrong configuration. `surf_new` and `underwater_new` take **enum ids**
> (`SURF_*`, `UNDERWATER_DEPTH_*`), and the harness was passing an f64 —
> `F64_HALF`, and a depth in metres. An f64's bit pattern is a huge integer, so
> both calls fell through their dispatch chain's final `else`, silently
> benchmarking **Storm** and **Shallow** while labelled Moderate and 25 m.
> The rows above are the labelled configurations. ADR-0006 now rejects such ids
> outright.

## Notes

- **`insect` (swarm of 8) remains the hot spot, ~30x real-time in the table**, though
  2.3.0 took it from 49.9 ms to 42.6 ms (−15%; wing-buzz and cricket gained
  ~25%). Its per-sample loop runs once per swarm voice, so cost scales linearly
  with `swarm_count` (capped at 8): measured 7.5 / 12.7 / 23.5 / 42.7 ms at
  swarm 1 / 2 / 4 / 8.
  **Most of what remains is irreducible.** Measured per 352,800 voice-calls —
  one second of audio at swarm 8 — against an empty-loop baseline of 0.88 ms:
  biquad 11.9 ms, `f64_sin` 10.6 ms, noise 7.1 ms. That is ~30 of the 42.6 ms
  in per-voice DSP the algorithm genuinely requires. Further gains need an
  algorithmic change (e.g. a recurrence oscillator instead of a `sin` per voice
  per sample), which would **not** be bit-exact.
  This was invisible before 2.1.0: the benchmark set covered only fire, thunder,
  rain, wind and cloth, and named `wind` as the worst target. It is not —
  **`wind` is mid-table.**
- **The old `cloth` figure (1.02 ms) was measuring near-silence.** Cloth takes
  the silent fast-path until `cloth_set_wind_speed` is called, which the
  previous harness never did. With wind actually blowing it is 2.02 ms. Any
  event-driven synth benchmarked without its driving parameter measures an
  early return; the harness now sets velocity / pressure / tension / wind speed
  / intensity before timing.
- The Cyrius port widened `f32` → `f64` throughout and calls the naad DSP
  bundle without the Rust crate's inlining/vectorization, so per-sample cost is
  higher than the original Rust numbers — still comfortably real-time
  everywhere, though `insect` has the least headroom.
- Most remaining time is inside naad, in per-sample noise generation and
  biquad/SVF filtering, not in garjan's own arithmetic. 2.0.5 took the
  garjan-side hoisting wins; further gains need naad-level or algorithmic work.
- **Do not hoist constants for speed.** cycc already constant-folds
  `f64_div(f64_from(6), f64_from(10))` — measured at the same cost as an empty
  loop. Hoist *accessor reads* (~0.54 ms per 352,800 calls) and per-voice or
  per-sample invariant sub-expressions instead.
- Benchmark an event-driven synth with its **enum id**, not a plausible-looking
  float. Nothing in the toolchain distinguishes them, and before 2.2.0 a wrong
  id produced believable numbers for the wrong configuration.
- Every optimization must keep [`scripts/audio-hash.cyr`](scripts/audio-hash.cyr)
  bit-identical. The test suite asserts finiteness and energy, **not** exact
  sample values, so it will not catch an optimization that changes the audio.
- Benchmarks are a release gate per the project process.
