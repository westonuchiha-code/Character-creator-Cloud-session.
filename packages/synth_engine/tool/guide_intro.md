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
changes it further. Kinds: KINDS.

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
WIRINGS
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
