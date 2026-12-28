# Making sounds without the app

A sound is one readable text file. One command plays it into a WAV with
the same engine the app uses, and says what came out. Nothing has to be
opened or clicked.

    cd packages/synth_engine
    dart run synth_engine:synth sounds/round_bass.synth.json --out /tmp/bass.wav

It prints one line for each file:

    {"file":"/tmp/bass.wav","seconds":3.26,"loudness_db":-13.6,"peak_db":-3.7,
     "clipped_samples":0,"pitch_hz":null,"brightness_hz":149, ...}

| it says | meaning |
|---|---|
| `seconds` | how long the WAV is, its tail included |
| `loudness_db` | how loud its loud parts are (0 is the most there is) |
| `peak_db`, `clipped_samples` | its highest point; clipped should always be 0 |
| `pitch_hz` | the note it holds longest, or null when it has none |
| `brightness_hz`, `share_under_200hz` | dull or bright; how much of it is bass, which a phone's speaker can't play |
| `stereo_width` | 0 the same on both sides, 1 nothing alike |
| `edge_jump` | a jump at the very start or end: over 0.01 may click |

## Options

    --out FILE or FOLDER      where the WAV goes
    --notes "C3 E3@0.5:2:0.9" play these: note, @start, :length, :velocity (0 to 1)
    --set filter.cutoff=900   try a change without editing the file; as many as you like
    --link "wheel>filter.cutoff=0.4"  let something move a control; as many as you like
    --recording door.wav      use this WAV as its recording
    --bits 24                 24 bit instead of 16
    --measure any.wav         only measure a WAV

A mistake in a sound file (a name that doesn't exist, a value out of
range) stops it with a message that says what would be right.

## A sound file

    {
      "format": "synth-sound/1",
      "name": "Round bass",
      "about": "what it is, in plain words",
      "osc1": {"wave": "saw", "level": 0.75},
      "filter": {"cutoff": 620, "envelope": 3.6},
      "play": [{"note": "E1", "at": 0, "for": 0.5, "velocity": 0.9}]
    }

`play` is what the command plays when no `--notes` are given; the app
doesn't need it. Notes are `C4`, `F#2`, `Bb3` or a number (60 is C4).

A recording is named by its path from the sound file:
`"recording": "../Recordings/door.wav"`, with `"rec": {"level": 0.8}` to
hear it and `"osc1": {"level": 0}` to hear only it. Sounds saved in the
app are in the Asset Locker: `Presets/<name>.json`, the WAV it uses in
`Recordings/`, WAVs made from it in `Samples/`.

## How a sound goes through it

Each note: oscillators 1 to 3, sub, noise, the FM part, the morphing
wave and the recording are mixed (`osc1` to `osc3`, `mix`, `fm` with
`op1` to `op6`, `morph`, `rec`), go through the `filter`, then through
the loudness envelope (`amp`). `fenv` moves the filter, `menv` the pitch
and more, `lfo1` and `lfo2` make things wobble. All notes together then
go through `dirt`, `eq`, `phaser`, `echo`, `ensemble` and `room`, and a
limiter that never lets it clip.

## Anything can move anything

    "links": [
      {"from": "velocity", "to": "echo.mix", "by": 0.4},
      {"from": "lfo1", "to": "filter.cutoff", "by": 0.2, "through": "wheel"}
    ]

A link turns a control as a hand on its knob would. `by` is how much of
the knob's whole travel: 1 from one end to the other, below 0 the other
way. It starts from where the control is set and stops at its ends.
`through` is a second mover that decides how much gets through: above,
the wobble is only heard once the wheel is up. Several links on one
control add up; a sound can have MOST.

| `from` / `through` | goes | what it is |
|---|---|---|
MOVERS

Any control in the list below can be `to`, except switches and choices,
FIXED. The effects and the volume belong to all notes together, so they
follow the last note played. Links can move envelope times and the
wobbles' own controls too. To use the wheel for something else than
vibrato, set `voice.wheel` to 0; to bend the whole sound use
`voice.tune`.

## Where to begin

- **Too dull**: more `filter.cutoff` or `filter.envelope`, `eq.high`.
- **Thin**: `voice.unison` 3 to 5 with `voice.detune` 10 to 20, a second
  oscillator a few cents off, `mix.sub`, `filter.drive`.
- **A hit**: `amp.sustain` 0, a short `amp.decay`, `menv.pitch` 12 to 36
  with a short `menv.decay` for the drop, `menv.noise` for the crack.
- **FM**: `fm.level` up and `osc1.level` 0. In `three_pairs` you hear
  operators 1, 3 and 5; 2, 4 and 6 shake them. The shaker's level is the
  brightness and its envelope is how the brightness changes: a short
  decay is a struck string or bell, a slow attack is a brassy swell.
  Whole ratios sound like notes, ones between (`fine`) like bells and
  metal. The wirings, `>` meaning "shakes":

  | wiring | heard | shaking |
  |---|---|---|
WIRINGS
- **A wave that moves**: `morph.level` up, `morph.place` for where it
  starts, then `morph.menv` (envelope 3) or `morph.lfo` (wobble 1) to
  travel. `vowels` and `choir` talk, `growl` and `metal` are for beasts
  and machines, `sync` and `fold` bite.
- **A creature from a recording**: `rec.semis` down 5 to 12, `rec.stretch`
  1.5 to 3, `rec.copies` 2 or 3 with `rec.apart` 12, `filter.drive`,
  `menv.pitch` a few semitones for the snarl, a little `room`.
- **For a phone speaker**: keep something between 300 and 3000 Hz;
  `share_under_200hz` near 1 means it will hardly be heard.
