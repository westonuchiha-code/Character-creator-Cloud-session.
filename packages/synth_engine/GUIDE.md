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
    --moves "wheel@1:2=1"     the wheel goes up between second 1 and 2; also `bend@0.5=-1`,
                              and `C4@0.5=0.8`: the finger on C4 slides up its key
                              (`padx` and `pady` are the touch pad, -1 to 1)
    --loop 2                  a loop of so many bars that begins where it ends (see Patterns)
    --versions 5 --apart 0.4  so many versions, each a little different: NAME_1.wav, NAME_2.wav, ...
    --across C2-C6/3          every third key from C2 to C6, a file each: NAME_C2.wav, NAME_Ds2.wav, ...
    --set filter.cutoff=900   try a change without editing the file; as many as you like
    --link "wheel>filter.cutoff=0.4"  let something move a control; as many as you like
    --second FILE.json        another sound it turns into (see below)
    --layer FILE.json         another sound that plays along; up to three (see below)
    --recording door.wav      use this WAV as its recording
    --bits 24                 24 bit instead of 16
    --measure any.wav         only measure a WAV

A mistake in a sound file (a name that doesn't exist, a value out of
range) stops it with a message that says what would be right.

## Ready sounds

`sounds/sounds.json` lists every ready sound on a line of its own: its file
(`sounds/<id>.synth.json`), name, kind and what it is like. Look for one there
before starting from nothing:

    grep -i '"kind":"Bass"' sounds/sounds.json
    dart run synth_engine:synth sounds/coin_up.synth.json --out /tmp/coin.wav

A step, a hit or a coin that is heard again and again wants several versions,
and the game takes another one each time:

    dart run synth_engine:synth sounds/body_blow.synth.json --versions 5 --out /tmp/hits

The first is the sound as it is. For a game that plays notes itself, `--across
C2-C6/3 --notes "C4:1.5"` gives the instrument key by key; a key between two
files is the nearest one played a semitone faster or slower.

Without `--notes` each plays what shows it off; a game effect plays itself once,
at its own length. Other notes and lengths give other versions of it, and `--set`
changes it further. Kinds: Bass, Lead, Keys, Pluck, Bells, Pad, Strings, Brass, Organ, Voices, Winds, Patterns, Drums, Game effects, Machines, Atmosphere.

The drums play their own drum on C4 (kicks on C2). `four_piece_kit` has a kick
below C3, a snare on C3 to B3, a closed hat on C4 to B4 and an open one above.

After adding a file, or changing a name, kind or description:
`dart run tool/sounds.dart`.

## A sound file

    {
      "format": "synth-sound/1",
      "name": "Round bass",
      "about": "what it is, in plain words",
      "kind": "Bass",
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

## Sheet music

`synth_engine:score` plays printed music with these sounds. The library is in
`music/`; its `README.md` lists each piece and why it is free to use.

    dart run synth_engine:score music/tunes/queen_of_sheba.tune.json --out queen.wav
    dart run synth_engine:score --look music/scores/queen_of_sheba.score.json

`--parts FOLDER` also writes every part as its own WAV, all the same length:
together they are the whole, so a game can bring them in one by one. `--only
Bass` gives one part. `--one FILE` writes the tune as one file with its notes and
sounds in it, which needs no other: that is what the app saves, and this
command plays it too. A tune looks like this:

    {"format": "synth-tune/1", "name": "Slow and dusty",
     "score": "../scores/haul_away_joe.score.json",
     "bpm": 123, "play": [[1, 20], [13, 20]], "human": 0.6,
     "parts": [
       {"name": "Whistle", "sound": "../sounds/whistle.synth.json", "from": "Voice"},
       {"name": "Bass", "sound": "../../sounds/round_bass.synth.json",
        "from": "Piano", "take": "bottom", "level": -2, "bars": [[5, 28]]},
       {"name": "Kick", "sound": "../sounds/kick.synth.json",
        "patterns": [{"bars": [[5, 28]], "every": 6, "notes": "A1@0:0.5:0.9 A1@3"}]}]}

- **The tune:** `bpm` is quarter notes a minute (without it the score's own),
  `speed` is times that (1), `play` the bars of the score in the order wanted, `human`
  0 to 1 how loosely it plays, `slowEnd` over how many quarter notes it slows
  at the end, `loudness` in dB (-15).
- **A part's notes:** `from` is one or more parts of the score; `take` is
  `all`, `top`, `bottom` or `rest` (all but the top line); `shift` in
  semitones; `length` 0.5 is short, 1.2 runs together.
- **Its place:** `level` in dB beside the others (at 0 all are as loud as each
  other, whatever their sounds are), `pan` -1 to 1, `touch` how hard it plays,
  `swell` `[[bar, touch], ...]`, `bars` where it plays, `set` changes controls
  of its sound, `"off": true` leaves it out.
- **`patterns`** are notes of your own that come round `every` so many quarter
  notes: `note@start:length:touch`.
- Bars in `parts` are counted in the tune, from 1; in `play`, in the score.

A file name in a tune is seen from the tune's own folder.

## Real instruments

An instrument is one WAV with all its recorded notes in a row and a map in
it: which keys and which touch play which. A sound uses it as its
`recording`, and every `rec` control works on it (`rec.root` doesn't: each
note knows its own key). To make one from a set of recordings:

    dart run synth_engine:instrument SET --out cello.wav --name "Solo cello" \
        --maker "Who recorded it" --licence SET/LICENSE --play

`SET` is an `.sfz` file, or a folder of WAVs with the note in their names
(`Cello_A#3_mf_rr2.wav`); `--only` and `--not` choose among them, such as
one way of playing. `--play` also writes a plain sound that uses it. It
cuts silence, evens out the loudness, finds notes named in the wrong octave
and says which sound out of tune. The licence goes inside the file: only
use sets whose maker's own words clearly allow it. The files are big: keep
them out of git.

The recording can also be another sound, written out in its place. It plays
its own notes into it before the first key goes down, so no WAV is needed:

    "recording": {
      "name": "Glass", "fm": {"level": 0.8}, "osc1": {"level": 0},
      "play": [{"note": "C4", "at": 0, "for": 4}]
    },
    "rec": {"root": 60, "level": 0}, "grain": {"level": 0.7, "travel": 0.1}

It may have layers and a second sound, but no recording of its own.

A bowed or blown note ends where its recording does. To hold it for as long
as the key: `"rec": {"loop": "round", "loopStart": 0.3, "loopEnd": 0.8,
"loopFade": 0.4}`.

## How a sound goes through it

Each note: oscillators 1 to 3, sub, noise, the FM part, the morphing
wave, the string and the recording are mixed (`osc1` to `osc3`, `mix`,
`fm` with `op1` to `op6`, `morph`, `string`, `blow`, `rec`, `grain`), go through the `filter`, then through
the loudness envelope (`amp`). `fenv` moves the filter, `menv` the pitch
and more, `lfo1` and `lfo2` make things wobble. All notes together then
go through `dirt`, `crush`, `vowel`, `shift`, `flanger`, `eq`, `phaser`,
`echo`, `ensemble`, `rotor`, `room`, `chop` and `squeeze`, and a limiter
that never lets it clip.

For anything plucked, struck or strummed start from the `string` with
`osc1.level` 0, `amp.sustain` 1 and an open filter: `string.ring` then
decides how long a note lasts, not the envelope. `string.stiff` is about
0.05 for a guitar, 0.15 for a piano, 0.5 and up for bars and bells.
`string.air` keeps it sounding while the key is down.

For anything bowed or blown start from `blow` the same way: `blow.kind`
0 bow, 1 reed, 2 flute, 3 brass. Its life is in `blow.push`: link `finger`,
`wheel` or an envelope to it, and let a wobble move `blow.push` as well as
the pitch. `blow.place` turns a reed from a clarinet (0.5) into a honk (0.1).

An effect is off while its first control is 0 (`dirt.drive`, `crush.mix`,
`chop.depth`, `squeeze.much`...), and all of them can be moved by links:
- Talking: `vowel.mix` at 1 on a bright sound, and `vowel.place` moved by
  `lfo1`, `menv`, `chance` or the wheel. `vowel.size` below 0 is a giant.
- Robots, radios, aliens: `shift` by 30 to 300 Hz, with `crush`.
- Old consoles: `crush` with 4 to 8 bits at 4000 to 11000 Hz.
- An organ's speaker spinning up: `rotor.rate` moved by the wheel or `menv`.
- A beat out of a held chord: `chop` with `hard` near 1. `rate` is times a
  second: beats a minute / 60 x 4 for sixteenths. It starts with the key.
- Endless sky: `room` with a `time` of 5 or more and `shimmer`.
- Impacts: `squeeze` around 0.5 with an `attack` of 0.01 or more.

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
control add up; a sound can have 24.

| `from` / `through` | goes | what it is |
|---|---|---|
| `amp` | 0 to 1 | Follows the loudness of the note. |
| `fenv` | 0 to 1 | Follows the filter's envelope. |
| `menv` | 0 to 1 | Follows the third envelope. |
| `lfo1` | -1 to 1 | Back and forth with LFO 1. |
| `lfo2` | -1 to 1 | Back and forth with LFO 2. |
| `velocity` | 0 to 1 | How hard the key was pressed. |
| `keys` | -1 to 1 | Nothing at C4, all the way at four octaves above, the other way below. |
| `wheel` | 0 to 1 | The modulation wheel. |
| `bend` | -1 to 1 | The pitch bender. |
| `wander` | -1 to 1 | Slow and aimless, different for every note. |
| `chance` | -1 to 1 | Different on every note. |
| `steps` | -1 to 1 | The `turn` row of the pattern, step by step. |
| `finger` | -1 to 1 | Slid up or down the key after pressing it; each note has its own. |
| `padx` | -1 to 1 | The touch pad beside the keys, left to right (`pad.x`). |
| `pady` | -1 to 1 | The touch pad beside the keys, bottom to top (`pad.y`). |
| `draw1` | -1 to 1 | Along the first curve you drew. |
| `draw2` | -1 to 1 | Along the second curve you drew. |

Any control in the list below can be `to`, except switches and choices,
`zone.low`, `zone.high`, `zone.soft`, `zone.hard`, `voice.notes`, `voice.unison`, `scale.a4`, `scale.own1`, `scale.own2`, `scale.own3`, `scale.own4`, `scale.own5`, `scale.own6`, `scale.own7`, `scale.own8`, `scale.own9`, `scale.own10`, `scale.own11`, `scale.own12`, `chord.turn`, `chord.strum`, `chord.own1`, `chord.own2`, `chord.own3`, `chord.own4`, `draw1.time`, `draw1.bars`, `draw1.points`, `draw1.stay`, `draw2.time`, `draw2.bars`, `draw2.points`, `draw2.stay`, `rec.root`, `rec.start`, `rec.end`, `rec.stretch`, `rec.loopStart`, `rec.loopEnd`, `rec.loopFade`, `rec.copies`, `arp.octaves`, `arp.steps`, `pad.x`, `pad.y`, the rows of `seq`, `draw1` and `draw2`. The effects and the volume belong to all notes together, so they
follow the last note played. Links can move envelope times and the
wobbles' own controls too. To use the wheel for something else than
vibrato, set `voice.wheel` to 0; to bend the whole sound use
`voice.tune`.

## Patterns: it plays by itself

    "tempo": {"bpm": 96},
    "arp": {"mode": "together", "length": "1/16", "steps": 8, "gate": 0.5},
    "seq": {
      "touch": [1, 0, 0.6, 1, 0, 0.7, 1, 0.4],
      "shift": [0, 0, 0, 12, 0, 0, 7, 10],
      "tie": [0, 0, 0, 1],
      "turn": [0, 0, 0.5, 1, 0, -0.5, 0, 0.8]
    },
    "links": [{"from": "steps", "to": "filter.cutoff", "by": 0.3}]

Hold a key and it plays the rows, one step after another. What it makes of
the keys is `arp.mode`: with one key held, `together` plays a line of its own
from `shift`; with a chord, `up`, `down` and the like go through its notes.
`held` leaves the notes alone and only moves what is linked to `steps`, for a
pad that breathes in time. Rows hold up to 16 steps, `arp.steps` says how many
are used, and what a row leaves out has its default (`touch` 1, the rest 0).

- A line that slides as an old acid bass does: `voice.notes` 1,
  `voice.glide` 0.06, and a `tie` on the steps that slide into the next.
- Bass and chords from one hand: two layers with their own `zone` and their
  own pattern. They keep to one beat, at the first sound's tempo.
- `echo.sync`, `lfo1.sync`, `lfo2.sync` and `chop.sync` take a note length, so
  they keep time too; they need no pattern for it. For a wobble that begins
  with the key, set its `restart` to `on`.
- A loop for a game: `--notes "A2 C3 E3" --loop 2` holds them for two bars at
  the sound's tempo and gives a WAV that begins where it ends, with the echo
  of one round heard in the next. Rows of 16, 8, 4 or 2 sixteenths fit.
- In a tune, set the tempo of the part's sound to the tune's:
  `"set": {"tempo.bpm": 96}`.

## Turning one sound into another

    "blend": {"place": 0.5},
    "links": [{"from": "velocity", "to": "blend.place", "by": 1}],
    "second": {"name": "Snarl", "osc1": {"wave": "saw"}, ...}

`second` is a whole sound with its own controls, links and recording,
written as any other but without `format` and `play` (and without a
second sound of its own). `blend.place` says how far it has turned into
that one: 0 is this sound, 1 the second, and in between every control is
in between too. Waves, filter kinds, whole numbers and recordings can't
be, so then each note plays both ways and fades across (which costs up to
twice the work).

Links on `blend.place` belong to this sound, not the second. From
`velocity` it is how hard a key is hit, from `menv` a change during the
note, from `keys` (with `place` 0.5) low against high, from `lfo1` back
and forth, from `wheel` by hand. Each sound's other links work as far as
that sound is heard. The effects are shared by all notes and follow the
last one played. How many notes sound at once is the nearer sound's.

To try two files together:

    dart run synth_engine:synth sounds/warm_pad.synth.json \
      --second sounds/glass_bell.synth.json --set blend.place=0.5 --out /tmp/x.wav

## Layers and splits

    "zone": {"high": 59},
    "layers": [
      {"name": "Lead", "zone": {"low": 60}, "osc1": {"wave": "saw"}, ...},
      {"name": "Stab", "zone": {"soft": 0.7}, ...}
    ]

A layer is a whole sound that plays along, with its own controls,
effects, links, recording and second sound, written as any other but
without `format`, `play` and layers of its own. A sound can have three
beside itself. `voice.volume` balances them and `voice.tune` moves one up
or down.

`zone` says which notes a sound answers to, the first one's own too:
`low` to `high` are its keys, both included, and `soft` to `hard` how
hard a key is pressed (`hard` itself belongs to the next one, so 0.7 and
0.7 meet without a gap). Nothing in `zone` plays on every note.

Each layer costs about as much work as a sound by itself, but only while
it is heard.

    dart run synth_engine:synth sounds/electric_piano.synth.json \
      --layer sounds/warm_pad.synth.json --notes "C4 E4 G4" --out /tmp/x.wav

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
  | `three_pairs` | 1, 3, 5 | 6 > 5, 4 > 3, 2 > 1 |
  | `two_stacks` | 1, 4 | 6 > 5, 5 > 4, 3 > 2, 2 > 1 |
  | `one_stack` | 1 | 6 > 5, 5 > 4, 4 > 3, 3 > 2, 2 > 1 |
  | `stack_and_pair` | 1, 5 | 6 > 5, 4 > 3, 3 > 2, 2 > 1 |
  | `three_into_one` | 1, 5 | 6 > 5, 4 > 1, 3 > 1, 2 > 1 |
  | `five_into_one` | 1 | 6 > 1, 5 > 1, 4 > 1, 3 > 1, 2 > 1 |
  | `one_into_three` | 1, 2, 3 | 6 > 5, 5 > 4, 4 > 1, 4 > 2, 4 > 3 |
  | `fork_and_pair` | 1, 5 | 6 > 5, 4 > 2, 3 > 2, 2 > 1 |
  | `pair_and_tones` | 1, 3, 4, 5, 6 | 2 > 1 |
  | `six_tones` | 1, 2, 3, 4, 5, 6 |  |
- **A wave that moves**: `morph.level` up, `morph.place` for where it
  starts, then `morph.menv` (envelope 3) or `morph.lfo` (wobble 1) to
  travel. `vowels` and `choir` talk, `growl` and `metal` are for beasts
  and machines, `sync` and `fold` bite.
- **Two filters**: `filter2.type` anything but `off`. A high filter `after` a
  low one leaves a band whose two edges move apart. Two `band` filters `beside`
  each other are two peaks, as a mouth has; give one's `envelope` a plus and the
  other's a minus and they cross.
- **Pulses and rounds**: `amp.loop` or `fenv.loop` on repeats attack, hold and
  decay while the key is down: an engine, a siren, a heartbeat. `rise` above 0
  makes a build-up that rushes at the end.
- **Something that answers**: a layer with `voice.delay` is heard whole that much
  later, however short the key press: a thunder after the flash, a second clang.
  `{"from": "chance", "to": "voice.delay", "by": 0.01}` puts each note a little off.
- **A curve of your own**: `"draw1": {"time": 2, "points": 4, "point": [-1, 1, 0.2, 0],
  "wide": [0.2, 1, 1]}` with a link from `draw1`. `point` is how high each point is,
  `wide` how long the way from each to the next is beside the others. With `play`
  `hold` it waits at point `stay` until the key is let go.
- **One key, one chord**: `"chord": {"kind": "in_key", "strum": 0.03}` with
  `"scale": {"keep": "minor", "root": "A"}`: each key plays the chord that belongs
  there. It needs `voice.notes` 12 or more when chords overlap, and `voice.volume` a few
  dB lower. With `arp.mode` on, the pattern plays the chord's notes.
- **Another part of the world, another time**: `scale.tuning`, with `scale.root`
  on the note the tune ends on. `pure` for slow chords in one key, `rast` or
  `bayati` for a melody over a drone.
- **For the touch pad**: links from `padx` and `pady`. Pick two things that are
  worth moving by hand; `pad.x` and `pad.y` say where it was left.
- **A creature from a recording**: `rec.semis` down 5 to 12, `rec.stretch`
  1.5 to 3, `rec.copies` 2 or 3 with `rec.apart` 12, `filter.drive`,
  `menv.pitch` a few semitones for the snarl, a little `room`.
- **A moment that never ends**: `grain.level` up and `rec.level` 0 plays the
  recording as tiny overlapping pieces. `grain.place` is where, `grain.travel` 0
  stays there as long as the key is down. `grain.size` 0.1 to 0.3 with
  `grain.many` 8 or more is smooth, 0.02 with few is a rattle; `grain.spray`
  makes one voice a crowd, one drop a rain. `grain.notes` turns any noise
  with a pitch into a chord. Link `padx` to `grain.place` to search it by hand.
- **For a phone speaker**: keep something between 300 and 3000 Hz;
  `share_under_200hz` near 1 means it will hardly be heard.

## Every control

Leave out what you don't need: a control that isn't in the file has its default.

### `zone`: Which notes it plays

| control | range | default | what it does |
|---|---|---|---|
| `low` | 0 to 127, whole | 0 | The lowest key it answers to (60 is C4). For layers and splits. |
| `high` | 0 to 127, whole | 127 | The highest key it answers to. |
| `soft` | 0 to 1 | 0 | It is silent when a key is pressed softer than this. |
| `hard` | 0 to 1 | 1 | It is silent when a key is pressed as hard as this or harder (1: never). |

### `blend`: Between two sounds

| control | range | default | what it does |
|---|---|---|---|
| `place` | 0 to 1 | 0 | Where it is between this sound (0) and its second one (1). Does nothing without a second sound. |

### `voice`: The whole instrument: notes at once, unison, glide, drift

| control | range | default | what it does |
|---|---|---|---|
| `volume` | -40 to 12 dB | -6 | The sound's own loudness. |
| `notes` | 1 to 16, whole | 8 | How many keys can sound together. 1 plays one line, sliding from key to key. |
| `unison` | 1 to 8, whole | 1 | Copies of every oscillator stacked on each note. |
| `detune` | 0 to 100 cents | 18 | How far apart the copies are tuned. |
| `spread` | 0 to 1 | 0.7 | The copies spread left to right. |
| `glide` | 0 to 5 seconds | 0 | Time to slide from the last note to the new one. |
| `delay` | 0 to 5 seconds | 0 | The whole note, as long as it was pressed, is heard this much later. For a layer that answers the first sound. |
| `drift` | 0 to 1 | 0.3 | How much pitch, filter and envelopes wander from note to note, as warm hardware does. |
| `bend` | 0 to 24 semitones, whole | 2 | What the pitch bender does at its end. |
| `wheel` | 0 to 2 semitones | 0.35 | How much the modulation wheel shakes the pitch. 0 leaves the wheel free to move other things. |
| `tune` | -24 to 24 semitones | 0 | Everything up or down together, recording and all. |
| `velocity` | 0 to 1 | 0.5 | How much softer a soft key press is. |

### `scale`: Which note each key is: tuning and scale

| control | range | default | what it does |
|---|---|---|---|
| `tuning` | `"equal"` `"pure"` `"fifths"` `"meantone"` `"old_organ"` `"rast"` `"bayati"` `"gamelan_five"` `"gamelan_seven"` `"nineteen"` `"quarter_tones"` `"own"` | `"equal"` | How the keys are tuned: `equal` as pianos are, `pure` with chords that do not beat, `fifths`, `meantone` and `old_organ` as before pianos, `rast` and `bayati` with notes between the keys, two gamelan tunings, nineteen notes or 24 `quarter_tones` to the octave, or your `own`. |
| `root` | `"C"` `"C#"` `"D"` `"D#"` `"E"` `"F"` `"F#"` `"G"` `"G#"` `"A"` `"A#"` `"B"` | `"C"` | The note the tuning, the scale and the chords start from. |
| `keep` | `"off"` `"major"` `"minor"` `"harmonic_minor"` `"dorian"` `"phrygian"` `"lydian"` `"mixolydian"` `"five_major"` `"five_minor"` `"blues"` `"whole_tones"` `"half_whole"` `"hirajoshi"` `"double_harmonic"` | `"off"` | Keys outside this scale play the nearest note in it, so no key is wrong. |
| `a4` | 400 to 480 Hz | 440 | What the A above middle C is. |
| `own1` | -100 to 100 cents | 0 | For the tuning `own`: how far key 1, counted from the root, is out. |
| `own2` | -100 to 100 cents | 0 | For the tuning `own`: how far key 2, counted from the root, is out. |
| `own3` | -100 to 100 cents | 0 | For the tuning `own`: how far key 3, counted from the root, is out. |
| `own4` | -100 to 100 cents | 0 | For the tuning `own`: how far key 4, counted from the root, is out. |
| `own5` | -100 to 100 cents | 0 | For the tuning `own`: how far key 5, counted from the root, is out. |
| `own6` | -100 to 100 cents | 0 | For the tuning `own`: how far key 6, counted from the root, is out. |
| `own7` | -100 to 100 cents | 0 | For the tuning `own`: how far key 7, counted from the root, is out. |
| `own8` | -100 to 100 cents | 0 | For the tuning `own`: how far key 8, counted from the root, is out. |
| `own9` | -100 to 100 cents | 0 | For the tuning `own`: how far key 9, counted from the root, is out. |
| `own10` | -100 to 100 cents | 0 | For the tuning `own`: how far key 10, counted from the root, is out. |
| `own11` | -100 to 100 cents | 0 | For the tuning `own`: how far key 11, counted from the root, is out. |
| `own12` | -100 to 100 cents | 0 | For the tuning `own`: how far key 12, counted from the root, is out. |

### `chord`: What one key plays: a chord, struck or strummed

| control | range | default | what it does |
|---|---|---|---|
| `kind` | `"off"` `"octave"` `"fifth"` `"fifth_octave"` `"major"` `"minor"` `"sus2"` `"sus4"` `"diminished"` `"augmented"` `"six"` `"seven"` `"major_seven"` `"minor_seven"` `"nine"` `"minor_nine"` `"fourths"` `"in_key"` `"in_key_seven"` `"own"` | `"off"` | One key plays a whole chord. `in_key` gives each key the chord that belongs to it in the scale it is kept to (major if none). |
| `turn` | 0 to 3, whole | 0 | How many of its lowest notes go up an octave. |
| `open` | `"off"` `"on"` | `"off"` | Every second note an octave higher, for a wide chord. |
| `bass` | `"off"` `"on"` | `"off"` | The key itself an octave lower, too. |
| `strum` | 0 to 0.5 seconds | 0 | How long after one note of it the next one comes, as on a guitar. |
| `way` | `"up"` `"down"` `"by_turns"` | `"up"` | From the lowest note up, from the highest down, or each in turn. |
| `own1` | -24 to 24 semitones, whole | 0 | For the chord `own`: another note, so far from the key. 0 is none. |
| `own2` | -24 to 24 semitones, whole | 0 | For the chord `own`: another note, so far from the key. 0 is none. |
| `own3` | -24 to 24 semitones, whole | 0 | For the chord `own`: another note, so far from the key. 0 is none. |
| `own4` | -24 to 24 semitones, whole | 0 | For the chord `own`: another note, so far from the key. 0 is none. |

### `osc1`: Oscillator 1

| control | range | default | what it does |
|---|---|---|---|
| `wave` | `"sine"` `"triangle"` `"saw"` `"pulse"` | `"saw"` | The oscillator's shape. |
| `level` | 0 to 1 | 0.8 | How loud it is in the mix. |
| `semis` | -36 to 36 semitones, whole | 0 | Tuned up or down, in semitones (12 = an octave). |
| `cents` | -100 to 100 cents | 0 | Fine tuning. A few cents between two oscillators makes them beat and sound wide. |
| `width` | 0.03 to 0.97 | 0.5 | Only for the pulse: 0.5 is a hollow square, the ends are thin and nasal. |
| `pan` | -1 to 1 | 0 | Left (-1) to right (1). |

### `osc2`: Oscillator 2

| control | range | default | what it does |
|---|---|---|---|
| `wave` | `"sine"` `"triangle"` `"saw"` `"pulse"` | `"saw"` | The oscillator's shape. |
| `level` | 0 to 1 | 0 | How loud it is in the mix. |
| `semis` | -36 to 36 semitones, whole | 0 | Tuned up or down, in semitones (12 = an octave). |
| `cents` | -100 to 100 cents | 0 | Fine tuning. A few cents between two oscillators makes them beat and sound wide. |
| `width` | 0.03 to 0.97 | 0.5 | Only for the pulse: 0.5 is a hollow square, the ends are thin and nasal. |
| `pan` | -1 to 1 | 0 | Left (-1) to right (1). |
| `sync` | `"off"` `"on"` | `"off"` | on: oscillator 1 restarts oscillator 2 every turn; bend osc2's pitch for a tearing sweep. |

### `osc3`: Oscillator 3

| control | range | default | what it does |
|---|---|---|---|
| `wave` | `"sine"` `"triangle"` `"saw"` `"pulse"` | `"saw"` | The oscillator's shape. |
| `level` | 0 to 1 | 0 | How loud it is in the mix. |
| `semis` | -36 to 36 semitones, whole | 0 | Tuned up or down, in semitones (12 = an octave). |
| `cents` | -100 to 100 cents | 0 | Fine tuning. A few cents between two oscillators makes them beat and sound wide. |
| `width` | 0.03 to 0.97 | 0.5 | Only for the pulse: 0.5 is a hollow square, the ends are thin and nasal. |
| `pan` | -1 to 1 | 0 | Left (-1) to right (1). |

### `mix`: Sub, noise, ring and cross mod

| control | range | default | what it does |
|---|---|---|---|
| `sub` | 0 to 1 | 0 | A square an octave under oscillator 1. |
| `noise` | 0 to 1 | 0 | Noise in the mix. |
| `colour` | 0 to 1 | 0.7 | The noise: 0 a dark rumble, 1 bright white. |
| `ring` | 0 to 1 | 0 | Oscillators 1 and 2 multiplied: clangs and bells. |
| `cross` | 0 to 1 | 0 | Oscillator 3 shakes oscillator 1's pitch at full speed: growls and metal. |

### `fm`: FM: six operators that shake each other

| control | range | default | what it does |
|---|---|---|---|
| `level` | 0 to 1 | 0 | How loud the FM part is: six operators, sine waves that shake each other. Bells, electric pianos, metal, growls. |
| `wiring` | `"three_pairs"` `"two_stacks"` `"one_stack"` `"stack_and_pair"` `"three_into_one"` `"five_into_one"` `"one_into_three"` `"fork_and_pair"` `"pair_and_tones"` `"six_tones"` | `"three_pairs"` | Which operators you hear and which shake them. |
| `depth` | 0 to 2 | 1 | How hard they shake each other, all at once: dull to bright. |
| `feedback` | 0 to 1 | 0 | Operator 6 shakes itself: from a sine to a buzz. |
| `keys` | 0 to 1 | 0.3 | Higher keys are less bright, as on most real instruments. |
| `lfo` | 0 to 1 | 0 | Wobble 2 (LFO 2) moves the depth. |
| `semis` | -36 to 36 semitones, whole | 0 | All six up or down, in semitones. |
| `cents` | -100 to 100 cents | 0 | Fine tuning. |
| `pan` | -1 to 1 | 0 | Left (-1) to right (1). |

### `op1`: FM operator 1

| control | range | default | what it does |
|---|---|---|---|
| `level` | 0 to 1 | 1 | On an operator you hear: how loud it is. On one that shakes another: how bright it makes it. |
| `ratio` | 0 to 24, whole | 1 | Its pitch as a multiple of the key played: 1 the same, 2 an octave up; 0 is half, an octave down. |
| `fine` | 0 to 0.99 | 0 | Added to the ratio: 3 and 0.5 make 3.5. Between whole numbers it rings like a bell or metal. |
| `cents` | -50 to 50 cents | 0 | A little off, so that it moves against the others. |
| `fixed` | `"off"` `"on"` | `"off"` | It keeps one pitch whatever key is played: its ratio times 100 Hz. For knocks, breath and clanks. |
| `velocity` | 0 to 1 | 0 | How much less of it a soft key press gives. |
| `attack` | 0.001 to 10 seconds | 0.001 | This operator: time to rise when a key goes down. |
| `decay` | 0.005 to 20 seconds | 1 | This operator: time to fall to the sustain level. |
| `sustain` | 0 to 1 | 1 | This operator: the level held while the key is down. |
| `release` | 0.005 to 20 seconds | 1 | This operator: time to fall once the key is let go. |

### `op2`: FM operator 2

| control | range | default | what it does |
|---|---|---|---|
| `level` | 0 to 1 | 0.4 | On an operator you hear: how loud it is. On one that shakes another: how bright it makes it. |
| `ratio` | 0 to 24, whole | 1 | Its pitch as a multiple of the key played: 1 the same, 2 an octave up; 0 is half, an octave down. |
| `fine` | 0 to 0.99 | 0 | Added to the ratio: 3 and 0.5 make 3.5. Between whole numbers it rings like a bell or metal. |
| `cents` | -50 to 50 cents | 0 | A little off, so that it moves against the others. |
| `fixed` | `"off"` `"on"` | `"off"` | It keeps one pitch whatever key is played: its ratio times 100 Hz. For knocks, breath and clanks. |
| `velocity` | 0 to 1 | 0 | How much less of it a soft key press gives. |
| `attack` | 0.001 to 10 seconds | 0.001 | This operator: time to rise when a key goes down. |
| `decay` | 0.005 to 20 seconds | 1 | This operator: time to fall to the sustain level. |
| `sustain` | 0 to 1 | 1 | This operator: the level held while the key is down. |
| `release` | 0.005 to 20 seconds | 1 | This operator: time to fall once the key is let go. |

### `op3`: FM operator 3

| control | range | default | what it does |
|---|---|---|---|
| `level` | 0 to 1 | 0 | On an operator you hear: how loud it is. On one that shakes another: how bright it makes it. |
| `ratio` | 0 to 24, whole | 1 | Its pitch as a multiple of the key played: 1 the same, 2 an octave up; 0 is half, an octave down. |
| `fine` | 0 to 0.99 | 0 | Added to the ratio: 3 and 0.5 make 3.5. Between whole numbers it rings like a bell or metal. |
| `cents` | -50 to 50 cents | 0 | A little off, so that it moves against the others. |
| `fixed` | `"off"` `"on"` | `"off"` | It keeps one pitch whatever key is played: its ratio times 100 Hz. For knocks, breath and clanks. |
| `velocity` | 0 to 1 | 0 | How much less of it a soft key press gives. |
| `attack` | 0.001 to 10 seconds | 0.001 | This operator: time to rise when a key goes down. |
| `decay` | 0.005 to 20 seconds | 1 | This operator: time to fall to the sustain level. |
| `sustain` | 0 to 1 | 1 | This operator: the level held while the key is down. |
| `release` | 0.005 to 20 seconds | 1 | This operator: time to fall once the key is let go. |

### `op4`: FM operator 4

| control | range | default | what it does |
|---|---|---|---|
| `level` | 0 to 1 | 0 | On an operator you hear: how loud it is. On one that shakes another: how bright it makes it. |
| `ratio` | 0 to 24, whole | 1 | Its pitch as a multiple of the key played: 1 the same, 2 an octave up; 0 is half, an octave down. |
| `fine` | 0 to 0.99 | 0 | Added to the ratio: 3 and 0.5 make 3.5. Between whole numbers it rings like a bell or metal. |
| `cents` | -50 to 50 cents | 0 | A little off, so that it moves against the others. |
| `fixed` | `"off"` `"on"` | `"off"` | It keeps one pitch whatever key is played: its ratio times 100 Hz. For knocks, breath and clanks. |
| `velocity` | 0 to 1 | 0 | How much less of it a soft key press gives. |
| `attack` | 0.001 to 10 seconds | 0.001 | This operator: time to rise when a key goes down. |
| `decay` | 0.005 to 20 seconds | 1 | This operator: time to fall to the sustain level. |
| `sustain` | 0 to 1 | 1 | This operator: the level held while the key is down. |
| `release` | 0.005 to 20 seconds | 1 | This operator: time to fall once the key is let go. |

### `op5`: FM operator 5

| control | range | default | what it does |
|---|---|---|---|
| `level` | 0 to 1 | 0 | On an operator you hear: how loud it is. On one that shakes another: how bright it makes it. |
| `ratio` | 0 to 24, whole | 1 | Its pitch as a multiple of the key played: 1 the same, 2 an octave up; 0 is half, an octave down. |
| `fine` | 0 to 0.99 | 0 | Added to the ratio: 3 and 0.5 make 3.5. Between whole numbers it rings like a bell or metal. |
| `cents` | -50 to 50 cents | 0 | A little off, so that it moves against the others. |
| `fixed` | `"off"` `"on"` | `"off"` | It keeps one pitch whatever key is played: its ratio times 100 Hz. For knocks, breath and clanks. |
| `velocity` | 0 to 1 | 0 | How much less of it a soft key press gives. |
| `attack` | 0.001 to 10 seconds | 0.001 | This operator: time to rise when a key goes down. |
| `decay` | 0.005 to 20 seconds | 1 | This operator: time to fall to the sustain level. |
| `sustain` | 0 to 1 | 1 | This operator: the level held while the key is down. |
| `release` | 0.005 to 20 seconds | 1 | This operator: time to fall once the key is let go. |

### `op6`: FM operator 6

| control | range | default | what it does |
|---|---|---|---|
| `level` | 0 to 1 | 0 | On an operator you hear: how loud it is. On one that shakes another: how bright it makes it. |
| `ratio` | 0 to 24, whole | 1 | Its pitch as a multiple of the key played: 1 the same, 2 an octave up; 0 is half, an octave down. |
| `fine` | 0 to 0.99 | 0 | Added to the ratio: 3 and 0.5 make 3.5. Between whole numbers it rings like a bell or metal. |
| `cents` | -50 to 50 cents | 0 | A little off, so that it moves against the others. |
| `fixed` | `"off"` `"on"` | `"off"` | It keeps one pitch whatever key is played: its ratio times 100 Hz. For knocks, breath and clanks. |
| `velocity` | 0 to 1 | 0 | How much less of it a soft key press gives. |
| `attack` | 0.001 to 10 seconds | 0.001 | This operator: time to rise when a key goes down. |
| `decay` | 0.005 to 20 seconds | 1 | This operator: time to fall to the sustain level. |
| `sustain` | 0 to 1 | 1 | This operator: the level held while the key is down. |
| `release` | 0.005 to 20 seconds | 1 | This operator: time to fall once the key is let go. |

### `morph`: A wave that changes shape

| control | range | default | what it does |
|---|---|---|---|
| `level` | 0 to 1 | 0 | How loud the morphing wave is. |
| `wave` | `"classic"` `"fold"` `"sync"` `"vowels"` `"choir"` `"growl"` `"organ"` `"glass"` `"metal"` `"digital"` | `"classic"` | Which set of waves. |
| `place` | 0 to 1 | 0 | Where in the set it is: each end is a different sound, with everything between. |
| `menv` | -1 to 1 | 0 | The third envelope moves the place. |
| `lfo` | -1 to 1 | 0 | Wobble 1 (LFO 1) moves the place. |
| `velocity` | -1 to 1 | 0 | A hard key press moves the place. |
| `semis` | -36 to 36 semitones, whole | 0 | Tuned up or down, in semitones. |
| `cents` | -100 to 100 cents | 0 | Fine tuning. |
| `pan` | -1 to 1 | 0 | Left (-1) to right (1). |

### `string`: A string that is plucked, struck or blown

| control | range | default | what it does |
|---|---|---|---|
| `level` | 0 to 1 | 0 | How loud the string is: one that is plucked, struck or blown, worked out as it moves. Turn oscillator 1 down to hear it alone. |
| `ring` | 0.05 to 30 seconds | 4 | How long it sounds by itself on C4. Lower strings ring longer, higher ones shorter. |
| `bright` | 0 to 1 | 0.6 | How long the high tones last beside the low ones. Low: nylon, gut, felt. High: steel. |
| `hard` | 0 to 1 | 0.5 | What hits it. Low: a thumb or a felt hammer. High: a pick or metal. |
| `velocity` | 0 to 1 | 0.25 | How much softer the hit is when the key is pressed gently. |
| `place` | 0.02 to 0.5 | 0.15 | Where it is hit: close to the end is thin and nasal, the middle round and hollow. |
| `stiff` | 0 to 1 | 0 | A thick or stiff string has high tones that are a little sharp: a touch for a piano, more for bars, bells and wires. |
| `scratch` | 0 to 1 | 0.1 | The noise of the pick or the finger as it leaves. |
| `air` | 0 to 1 | 0 | Air blown over it all the time, so it goes on as long as the key is down. |
| `body` | 0 to 1 | 0 | The box it is mounted on, which answers some tones more than others. |
| `size` | 0.3 to 3 | 1 | 1 is a guitar. Smaller for a small lute or fiddle, larger for a big bass. |
| `semis` | -36 to 36 semitones, whole | 0 | Tuned up or down, in semitones. |
| `cents` | -100 to 100 cents | 0 | Fine tuning. |
| `pan` | -1 to 1 | 0 | Left (-1) to right (1). |

### `blow`: A bow, a reed, a flute or brass, for as long as the key is down

| control | range | default | what it does |
|---|---|---|---|
| `level` | 0 to 1 | 0 | How loud it is: a bowed string or a blown pipe, worked out as it sounds. Turn oscillator 1 down to hear it alone. |
| `kind` | `"bow"` `"reed"` `"flute"` `"brass"` | `"bow"` | bow: a string that is bowed. reed: from hollow to a honk. flute: air across a hole. brass: lips and a bell, which blares when pushed. |
| `push` | 0 to 1 | 0.5 | How hard the bow presses or how hard it is blown: louder, brighter and rougher. |
| `velocity` | 0 to 1 | 0.4 | How much less push a gentle key press gives. |
| `start` | 0.002 to 2 seconds | 0.05 | How long the bow or the breath takes to come up. |
| `place` | 0.02 to 0.5 | 0.15 | Where it is bowed or blown. Low is thin and sharp, high is round and hollow. |
| `bright` | 0 to 1 | 0.6 | How many high tones are left in it. |
| `air` | 0 to 1 | 0.1 | Hiss of the breath, or the hair of the bow. |
| `body` | 0 to 1 | 0 | The box it is mounted on, which answers some tones more than others. |
| `size` | 0.3 to 3 | 1 | 1 is a guitar. About 0.6 is a fiddle, 2 a big bass. |
| `semis` | -36 to 36 semitones, whole | 0 | Tuned up or down, in semitones. |
| `cents` | -100 to 100 cents | 0 | Fine tuning. |
| `pan` | -1 to 1 | 0 | Left (-1) to right (1). |

### `filter`: The filter every source goes through

| control | range | default | what it does |
|---|---|---|---|
| `type` | `"ladder_low24"` `"ladder_low12"` `"ladder_band"` `"ladder_high"` `"smooth_low"` `"smooth_band"` `"smooth_high"` `"smooth_notch"` | `"ladder_low24"` | ladder: thick and rounded, loves drive. smooth: clean and open. low lets lows through, high the highs, band the middle, notch all but the middle. |
| `cutoff` | 20 to 20000 Hz | 8000 | Where the filter starts cutting. |
| `resonance` | 0 to 1 | 0.1 | A peak at the cutoff. Close to 1 it whistles by itself. |
| `drive` | 0 to 1 | 0.1 | Pushes the filter: warm, then dirty. |
| `envelope` | -8 to 8 octaves | 0 | How far the filter envelope opens the cutoff. |
| `velocity` | 0 to 6 octaves | 0 | How many octaves brighter the hardest key press is. |
| `keys` | 0 to 1 | 0.3 | Higher notes open the filter; 1 follows the keyboard exactly. |

### `filter2`: A second filter, after the first or beside it

| control | range | default | what it does |
|---|---|---|---|
| `type` | `"off"` `"ladder_low24"` `"ladder_low12"` `"ladder_band"` `"ladder_high"` `"smooth_low"` `"smooth_band"` `"smooth_high"` `"smooth_notch"` | `"off"` | A second filter of its own, with the same kinds as the first. off: only the first. |
| `route` | `"after"` `"beside"` | `"after"` | after: it filters what comes out of the first one. beside: both get the same sound and are heard together, as two peaks that move apart. |
| `mix` | 0 to 1 | 1 | How much of it is heard. |
| `cutoff` | 20 to 20000 Hz | 1000 | Where the second filter starts cutting. |
| `resonance` | 0 to 1 | 0.1 | A peak at its cutoff. |
| `envelope` | -8 to 8 octaves | 0 | How far the filter envelope opens it. The other way from the first, the two cross. |
| `velocity` | 0 to 6 octaves | 0 | How many octaves brighter the hardest key press is. |
| `keys` | 0 to 1 | 0.3 | Higher notes open it; 1 follows the keyboard exactly. |

### `amp`: Envelope for loudness

| control | range | default | what it does |
|---|---|---|---|
| `attack` | 0.001 to 10 seconds | 0.005 | Loudness: time to rise when a key goes down. |
| `decay` | 0.005 to 20 seconds | 0.3 | Loudness: time to fall to the sustain level. |
| `sustain` | 0 to 1 | 0.8 | Loudness: the level held while the key is down. |
| `release` | 0.005 to 20 seconds | 0.25 | Loudness: time to fall once the key is let go. |
| `delay` | 0 to 5 seconds | 0 | Loudness: time it waits before it rises. A key let go before that makes nothing. |
| `hold` | 0 to 5 seconds | 0 | Loudness: time it stays at the top before it falls. |
| `rise` | -1 to 1 | 0 | Loudness: how it rises. Above 0 it starts slowly and then rushes up, below 0 it jumps up and then creeps. |
| `loop` | `"off"` `"on"` | `"off"` | Loudness: on: once it has fallen to the sustain level it rises again, as long as the key is down. Attack, hold and decay together are one round. |

### `fenv`: Envelope for the filter

| control | range | default | what it does |
|---|---|---|---|
| `attack` | 0.001 to 10 seconds | 0.005 | Filter: time to rise when a key goes down. |
| `decay` | 0.005 to 20 seconds | 0.4 | Filter: time to fall to the sustain level. |
| `sustain` | 0 to 1 | 0.3 | Filter: the level held while the key is down. |
| `release` | 0.005 to 20 seconds | 0.3 | Filter: time to fall once the key is let go. |
| `delay` | 0 to 5 seconds | 0 | Filter: time it waits before it rises. A key let go before that makes nothing. |
| `hold` | 0 to 5 seconds | 0 | Filter: time it stays at the top before it falls. |
| `rise` | -1 to 1 | 0 | Filter: how it rises. Above 0 it starts slowly and then rushes up, below 0 it jumps up and then creeps. |
| `loop` | `"off"` `"on"` | `"off"` | Filter: on: once it has fallen to the sustain level it rises again, as long as the key is down. Attack, hold and decay together are one round. |

### `menv`: A third envelope, for pitch, sync, cross mod and noise

| control | range | default | what it does |
|---|---|---|---|
| `attack` | 0.001 to 10 seconds | 0.001 | Third envelope: time to rise when a key goes down. |
| `decay` | 0.005 to 20 seconds | 0.3 | Third envelope: time to fall to the sustain level. |
| `sustain` | 0 to 1 | 0 | Third envelope: the level held while the key is down. |
| `release` | 0.005 to 20 seconds | 0.3 | Third envelope: time to fall once the key is let go. |
| `delay` | 0 to 5 seconds | 0 | Third envelope: time it waits before it rises. A key let go before that makes nothing. |
| `hold` | 0 to 5 seconds | 0 | Third envelope: time it stays at the top before it falls. |
| `rise` | -1 to 1 | 0 | Third envelope: how it rises. Above 0 it starts slowly and then rushes up, below 0 it jumps up and then creeps. |
| `loop` | `"off"` `"on"` | `"off"` | Third envelope: on: once it has fallen to the sustain level it rises again, as long as the key is down. Attack, hold and decay together are one round. |
| `pitch` | -60 to 60 semitones | 0 | The third envelope bends every oscillator and recording. |
| `osc2` | -60 to 60 semitones | 0 | It bends oscillator 2 alone (for sync sweeps). |
| `cross` | 0 to 1 | 0 | It adds cross mod. |
| `noise` | 0 to 1 | 0 | It adds noise. |

### `lfo1`: Slow or fast wobble 1

| control | range | default | what it does |
|---|---|---|---|
| `shape` | `"sine"` `"triangle"` `"saw_up"` `"saw_down"` `"square"` `"steps"` `"wander"` | `"sine"` | How it moves. |
| `rate` | 0.02 to 60 Hz | 5 | Turns each second. |
| `fade` | 0 to 8 seconds | 0 | Time after the key goes down until it moves fully. |
| `restart` | `"off"` `"on"` | `"off"` | on: starts again with every note. off: each note finds it somewhere else. |
| `pitch` | 0 to 24 semitones | 0 | Bends the pitch by up to this many semitones (0.1 to 0.3 is vibrato). |
| `filter` | -5 to 5 octaves | 0 | Moves the filter's cutoff by up to this many octaves. |
| `width` | 0 to 0.47 | 0 | Moves the pulse width of every pulse: a slow one shimmers. |
| `level` | 0 to 1 | 0 | Moves the loudness (tremolo). |
| `pan` | 0 to 1 | 0 | Moves it from side to side. |
| `sync` | `"free"` `"1/1"` `"1/2d"` `"1/2"` `"1/2t"` `"1/4d"` `"1/4"` `"1/4t"` `"1/8d"` `"1/8"` `"1/8t"` `"1/16d"` `"1/16"` `"1/16t"` `"1/32"` | `"free"` | Once every note length of the tempo instead of the rate above. |

### `lfo2`: Slow or fast wobble 2

| control | range | default | what it does |
|---|---|---|---|
| `shape` | `"sine"` `"triangle"` `"saw_up"` `"saw_down"` `"square"` `"steps"` `"wander"` | `"sine"` | How it moves. |
| `rate` | 0.02 to 60 Hz | 0.3 | Turns each second. |
| `fade` | 0 to 8 seconds | 0 | Time after the key goes down until it moves fully. |
| `restart` | `"off"` `"on"` | `"off"` | on: starts again with every note. off: each note finds it somewhere else. |
| `pitch` | 0 to 24 semitones | 0 | Bends the pitch by up to this many semitones (0.1 to 0.3 is vibrato). |
| `filter` | -5 to 5 octaves | 0 | Moves the filter's cutoff by up to this many octaves. |
| `width` | 0 to 0.47 | 0 | Moves the pulse width of every pulse: a slow one shimmers. |
| `level` | 0 to 1 | 0 | Moves the loudness (tremolo). |
| `pan` | 0 to 1 | 0 | Moves it from side to side. |
| `sync` | `"free"` `"1/1"` `"1/2d"` `"1/2"` `"1/2t"` `"1/4d"` `"1/4"` `"1/4t"` `"1/8d"` `"1/8"` `"1/8t"` `"1/16d"` `"1/16"` `"1/16t"` `"1/32"` | `"free"` | Once every note length of the tempo instead of the rate above. |

### `grain`: The recording in grains: held still, smeared or scattered

| control | range | default | what it does |
|---|---|---|---|
| `level` | 0 to 1 | 0 | How loud the recording is in grains: tiny overlapping pieces of it. Turn the recording itself down to hear them alone. |
| `place` | 0 to 1 | 0.3 | Where in the recording (as trimmed) the grains are taken from. |
| `travel` | -2 to 2 | 0 | How fast the place moves on: 0 stands still for as long as the key is down, 1 goes as fast as it was recorded, below 0 backwards. |
| `size` | 0.004 to 0.6 seconds | 0.09 | How long each grain is. Tiny ones buzz, long ones keep words and rhythm. |
| `many` | 0.3 to 24 | 5 | How many sound at once. Under 1 there are gaps between them. |
| `spray` | 0 to 1 | 0.02 | How far around the place each one may come from. |
| `loose` | 0 to 1 | 0.6 | 0: they come evenly, which hums. 1: they fall like rain. |
| `scatter` | 0 to 24 semitones | 0 | How far each may be tuned from the rest. |
| `notes` | `"as_played"` `"octaves"` `"fifths"` `"major"` `"minor"` `"five_notes"` | `"as_played"` | Each grain may jump to one of these notes round the key: octaves, fifths, a chord or a scale. |
| `back` | 0 to 1 | 0 | How many of them are played backwards. |
| `soft` | 0 to 1 | 1 | 1: each swells and fades. 0: each is cut out hard. |
| `wide` | 0 to 1 | 0.4 | How far to the sides each may be. |
| `semis` | -48 to 48 semitones | 0 | Played higher or lower, in semitones, without changing how fast it travels. |
| `keys` | 0 to 1 | 1 | 1: every key plays its own note. 0: every key plays it the same. |

### `draw1`: A curve drawn by hand, for links from `draw1`

| control | range | default | what it does |
|---|---|---|---|
| `time` | 0.02 to 60 seconds | 1 | How long it takes from the first point to the last. |
| `bars` | 0 to 16, whole | 0 | Or its length in bars at the sound's tempo; 0 goes by the seconds. |
| `points` | 2 to 16, whole | 4 | How many points it has. |
| `line` | `"straight"` `"smooth"` `"steps"` | `"straight"` | How it goes from point to point. |
| `play` | `"once"` `"hold"` `"round"` `"there_and_back"` | `"once"` | `once` stays at the last point, `hold` waits at one point until the key is let go, the others go on for as long as the note is heard. |
| `stay` | 1 to 16, whole | 2 | With `hold`: the point it waits at. |
| `point` | -1 to 1 | 0 | How high each point is. 0 leaves what is connected where its knob is. |
| `wide` | 0.01 to 1 | 1 | How long the way from each point to the next one is, beside the others. |

### `draw2`: Another drawn curve, for links from `draw2`

| control | range | default | what it does |
|---|---|---|---|
| `time` | 0.02 to 60 seconds | 1 | How long it takes from the first point to the last. |
| `bars` | 0 to 16, whole | 0 | Or its length in bars at the sound's tempo; 0 goes by the seconds. |
| `points` | 2 to 16, whole | 4 | How many points it has. |
| `line` | `"straight"` `"smooth"` `"steps"` | `"straight"` | How it goes from point to point. |
| `play` | `"once"` `"hold"` `"round"` `"there_and_back"` | `"once"` | `once` stays at the last point, `hold` waits at one point until the key is let go, the others go on for as long as the note is heard. |
| `stay` | 1 to 16, whole | 2 | With `hold`: the point it waits at. |
| `point` | -1 to 1 | 0 | How high each point is. 0 leaves what is connected where its knob is. |
| `wide` | 0.01 to 1 | 1 | How long the way from each point to the next one is, beside the others. |

### `rec`: A recording as a sound source

| control | range | default | what it does |
|---|---|---|---|
| `level` | 0 to 1 | 0 | The recording in the mix. |
| `root` | 0 to 127, whole | 60 | The key that plays it at its own pitch (60 = C4). |
| `semis` | -48 to 48 semitones | 0 | Played higher or lower, in semitones. |
| `keys` | 0 to 1 | 1 | 1: every key plays its own note. 0: every key plays it the same. |
| `start` | 0 to 1 | 0 | Where it begins, as a part of the whole recording. |
| `end` | 0 to 1 | 1 | Where it stops. |
| `reverse` | `"off"` `"on"` | `"off"` | Played from the end. |
| `stretch` | 0.25 to 8 | 1 | Longer (2 = twice) or shorter without changing its pitch. |
| `loop` | `"off"` `"round"` `"there_and_back"` | `"off"` | Whether it goes on while the key is held. |
| `loopStart` | 0 to 1 | 0 | Where the loop begins, as a part of the trimmed recording. |
| `loopEnd` | 0 to 1 | 1 | Where the loop ends. |
| `loopFade` | 0 to 0.5 | 0.1 | How much of the loop is blended over its join. |
| `copies` | 1 to 4, whole | 1 | The recording layered on itself, each layer a little off. |
| `apart` | 0 to 24 semitones | 0.15 | How far apart the layers are tuned; 12 puts them in octaves downwards. |

### `dirt`: Overdrive

| control | range | default | what it does |
|---|---|---|---|
| `drive` | 0 to 36 dB | 0 | Overdrive on the whole sound. |
| `tone` | 800 to 18000 Hz | 7000 | How bright the overdrive stays. |

### `crush`: Crush

| control | range | default | what it does |
|---|---|---|---|
| `mix` | 0 to 1 | 0 | Grit, as an old console has. |
| `rate` | 400 to 44100 Hz | 9000 | Lower is rougher and adds tones that are not there. |
| `bits` | 1 to 16 | 8 | Fewer is noisier: 8 an old console, 4 a toy, 1 a buzz. |

### `vowel`: Vowel

| control | range | default | what it does |
|---|---|---|---|
| `mix` | 0 to 1 | 0 | Shapes the sound as a mouth does. |
| `place` | 0 to 1 | 0 | From A (0) through E, I and O to U (1). Move it to make it talk. |
| `size` | -12 to 12 semitones | 0 | Below 0 a bigger mouth, a giant; above 0 a smaller one. |

### `shift`: Shift

| control | range | default | what it does |
|---|---|---|---|
| `mix` | 0 to 1 | 0 | Moves every tone by the same amount: robots, aliens, metal. |
| `by` | -1000 to 1000 Hz | 120 | How far, up or down. A few Hz only swirl. |

### `flanger`: Flanger

| control | range | default | what it does |
|---|---|---|---|
| `mix` | 0 to 1 | 0 | A sweeping whoosh, like a jet going over. |
| `rate` | 0.02 to 8 Hz | 0.2 | How fast it sweeps. |
| `depth` | 0 to 1 | 0.6 | How far it sweeps. |
| `feedback` | -0.95 to 0.95 | 0.5 | How sharply it rings; below 0 it is hollow. |

### `eq`: Tone

| control | range | default | what it does |
|---|---|---|---|
| `low` | -15 to 15 dB | 0 | Bass up or down. |
| `mid` | -15 to 15 dB | 0 | Middle up or down. |
| `midFreq` | 200 to 5000 Hz | 1000 | Where the middle is. |
| `high` | -15 to 15 dB | 0 | Treble up or down. |

### `ensemble`: Ensemble

| control | range | default | what it does |
|---|---|---|---|
| `mix` | 0 to 1 | 0 | Three slowly wandering copies either side: wide and lush. |
| `rate` | 0.05 to 6 Hz | 0.6 | How fast they wander. |
| `depth` | 0 to 1 | 0.5 | How far they wander. |

### `phaser`: Phaser

| control | range | default | what it does |
|---|---|---|---|
| `mix` | 0 to 1 | 0 | A sweeping hollow. |
| `rate` | 0.05 to 5 Hz | 0.3 | How fast it sweeps. |
| `feedback` | 0 to 0.9 | 0.5 | How sharp it is. |

### `echo`: Echo

| control | range | default | what it does |
|---|---|---|---|
| `mix` | 0 to 1 | 0 | Repeats, side to side. |
| `time` | 0.01 to 2 seconds | 0.35 | Between repeats. |
| `sync` | `"free"` `"1/1"` `"1/2d"` `"1/2"` `"1/2t"` `"1/4d"` `"1/4"` `"1/4t"` `"1/8d"` `"1/8"` `"1/8t"` `"1/16d"` `"1/16"` `"1/16t"` `"1/32"` | `"free"` | A note length of the tempo instead of the time above (2 seconds at most). |
| `feedback` | 0 to 0.95 | 0.35 | How long they go on. |
| `dark` | 0 to 1 | 0.4 | Each repeat duller than the last. |

### `rotor`: Rotary speaker

| control | range | default | what it does |
|---|---|---|---|
| `mix` | 0 to 1 | 0 | A speaker that turns round, as an old organ has. |
| `rate` | 0.2 to 12 Hz | 6.2 | How fast it turns: 0.8 is slow, 6 or 7 is fast. It takes a moment to get there. |
| `depth` | 0 to 1 | 0.8 | How much the turning is heard. |

### `room`: Reverb

| control | range | default | what it does |
|---|---|---|---|
| `mix` | 0 to 1 | 0 | The space around it. |
| `time` | 0.2 to 20 seconds | 2.2 | How long it takes to die away. |
| `size` | 0 to 1 | 0.6 | A small room to a cathedral. |
| `dark` | 0 to 1 | 0.45 | Soft walls eat the treble. |
| `wait` | 0 to 0.25 seconds | 0.015 | Time before the reverb starts. |
| `shimmer` | 0 to 1 | 0 | The reverb climbs in octaves as it rings. |

### `chop`: Chop: tremolo, side to side, gate

| control | range | default | what it does |
|---|---|---|---|
| `depth` | 0 to 1 | 0 | Louder and softer over and over, from the first key pressed. |
| `rate` | 0.1 to 40 Hz | 5 | How often. |
| `hard` | 0 to 1 | 0 | 0 sways gently, 1 cuts on and off. |
| `sides` | 0 to 1 | 0 | At 1 it goes from left to right instead of on and off. |
| `sync` | `"free"` `"1/1"` `"1/2d"` `"1/2"` `"1/2t"` `"1/4d"` `"1/4"` `"1/4t"` `"1/8d"` `"1/8"` `"1/8t"` `"1/16d"` `"1/16"` `"1/16t"` `"1/32"` | `"free"` | Once every note length of the tempo instead of the speed above. |

### `squeeze`: Squeeze: a compressor

| control | range | default | what it does |
|---|---|---|---|
| `much` | 0 to 1 | 0 | Loud parts down, quiet parts up: punchier and fuller. |
| `attack` | 0. to 0.1 seconds | 0.006 | Slower lets more of the start of each note through. |
| `release` | 0.02 to 1.5 seconds | 0.15 | How soon it lets go. |

### `tempo`: Tempo

| control | range | default | what it does |
|---|---|---|---|
| `bpm` | 30 to 300 | 120 | Quarter notes a minute, for patterns and for all that keeps time with them. Layers go by the tempo of the first sound. |

### `pad`: The touch pad, where it was left

| control | range | default | what it does |
|---|---|---|---|
| `x` | -1 to 1 | 0 | Where the finger on the touch pad is, left to right. Moves what is connected to `padx`. |
| `y` | -1 to 1 | 0 | Where it is from the bottom to the top. Moves what is connected to `pady`. |

### `arp`: Pattern: plays by itself from the keys held

| control | range | default | what it does |
|---|---|---|---|
| `mode` | `"off"` `"held"` `"together"` `"up"` `"down"` `"up_down"` `"as_played"` `"random"` | `"off"` | What it makes of the keys you hold: `held` leaves them as they are and only moves what is connected to `steps`, `together` repeats them all on every step, the rest play them one by one. |
| `length` | `"1/1"` `"1/2d"` `"1/2"` `"1/2t"` `"1/4d"` `"1/4"` `"1/4t"` `"1/8d"` `"1/8"` `"1/8t"` `"1/16d"` `"1/16"` `"1/16t"` `"1/32"` | `"1/16"` | How long a step is. |
| `octaves` | 1 to 4, whole | 1 | Goes on through this many octaves before it comes round. |
| `gate` | 0.05 to 2 | 0.6 | How much of its step a note is held: 1 runs up to the next. |
| `swing` | 0 to 1 | 0 | Every second step late; 0.67 is a full shuffle. |
| `chance` | 0 to 1 | 1 | How likely each step is played at all. |
| `steps` | 1 to 16, whole | 16 | How many steps there are before the rows start again. |
| `slide` | 0 to 1 | 0 | What `steps` moves goes there in a jump (0) or takes the whole step (1). |

### `seq`: The pattern's steps, a list for each row

| control | range | default | what it does |
|---|---|---|---|
| `touch` | 0 to 1 | 1 | How hard each step is played, times how hard the key was pressed; 0 is a rest. |
| `shift` | -24 to 24 semitones, whole | 0 | Semitones each step is moved up or down. |
| `tie` | 0 to 1, whole | 0 | 1 holds the step on into the next one: with one note at a time and some glide it slides there. |
| `turn` | -1 to 1 | 0 | Moves whatever is connected to `steps`. |
