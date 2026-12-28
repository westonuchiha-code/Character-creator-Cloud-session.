# Modern Synth

A synthesizer for Android and Windows: warm analog sounds, and your own
recordings through the same filters, envelopes, LFOs and effects. Sounds
are saved to the Asset Locker as WAV and as an editable sound file.

- `packages/synth_engine`: everything you hear, in plain Dart, without
  Flutter. Its `GUIDE.md` lists every control and how to make a WAV from
  a sound file without the app.
- `lib/src/output.dart`: the live sound (a stream filled on its own
  isolate).
- `lib/src/controller.dart`: the sound being made, undo, the recording,
  playing, saving and opening.
- `lib/src/ui/`: the screen.

How to use it: `MANUAL.md`.

`.ci-skip`: not built or published yet.
