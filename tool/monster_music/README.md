# Monster demo soundtrack

The music for the monster-collecting demo (`apps/creature_collector`): full
tracks in the manner of a PlayStation-era RPG, a little dark. Everything is
made here, by this folder's own code: the instruments (`lib/inst.dart`,
`lib/drums.dart`), the hall and the mixing (`lib/dsp.dart`, `lib/track.dart`),
the way music is written down (`lib/score.dart`) and the tracks themselves
(`lib/songs/`). No samples, sound fonts or outside tools; MP3s are written by
`packages/mp3_kit`.

## Making the files

    cd tool/monster_music
    dart pub get
    dart run bin/render.dart                # every track
    dart run bin/render.dart town1_day lab  # only these
    dart run bin/render.dart --no-mp3       # without the listening copies (much faster)

Faster still: `dart compile exe bin/render.dart -o render` and run that.
It writes into `out/` (not kept in git) for each track:

- `<id>.wav`: the file for the game, 44.1 kHz 16-bit stereo;
- `<id>.mp3`: a copy to listen to (the intro, the loop twice, a fade);
- `<id>.json`: what was measured;

and `tracks.json` beside this file: the list of all tracks for a game to read.

## Using a track in a game

`tracks.json` has, for every track: `id`, `title`, `use` (the place or
moment), `file`, `seconds`, `bpm`, `beatsPerBar`, `key`, `loops`, and the loop
points counted in sample frames: `loopStartSample`, `loopEndSample`.

- `loops: true`: play the WAV from its start; when play reaches
  `loopEndSample`, jump to `loopStartSample`. The file runs a few seconds into
  the loop's second pass on purpose, so the jump lands on exactly the same
  sound, echoes included (`loopSeamDb` says how exact: the difference between
  the two places, under -60 dB everywhere). `introEndSample` is where the
  loop's first bar begins, if a game wants to cut on the bar.
- `loops: false`: a jingle. Play it once; its echo rings out inside the file.
- Day and night versions of a place share one tune; a game may switch between
  them at a track's start. All tracks are levelled to the same loudness
  (-16 LUFS) with peaks under -1 dB, so they can be swapped without touching
  the volume.

## What the checks measure

Nobody can listen while these render, so every track is measured and the
numbers kept in `tracks.json` under `measured`: loudness, peak, samples at
full scale (must be 0), the longest quiet stretch, the loop seam, how the
power is shared between bass, middle and treble, and how far the tune stands
above everything else between 700 Hz and 5 kHz. `warnings` lists what fell
outside what is wanted; `notesToCheck` lists long tune notes that are not in
the chord under them (often meant, worth a look). `dart run
bin/instruments.dart` plays each instrument and drum alone and prints its
numbers, which shows a broken one at once.

The master also balances each track by itself (`masterEq` in `tracks.json`): it
eases the lows of one that comes out boomy and lifts the top of a dull one.

The measurements say a track is clean and balanced. They do not say it is
good music: that is for ears.

## The tracks

Shared ideas, so the soundtrack belongs together: a four-note figure (up a
fourth, a step down, back up) opens the first town, the road, the title, the
fights, the victory and the ending, in major by day and minor for danger; a
creeping music-box turn (a note, the one above, back, the one below) marks
the eerie places; the rival has a blues climb of their own.

| id | title | for |
|---|---|---|
| `title` | Fog Over Ashgrove | title screen |
| `opening_bedroom` | A Room of Your Own | the opening, your bedroom |
| `town1_day` | Ashgrove by Day | first town, daytime |
| `town1_night` | Ashgrove by Night | first town, night |
| `house` | Kettle On | inside houses |
| `lab` | Specimen Shelf | the professor's lab |
| `choose_partner` | Three on the Table | choosing your partner |
| `rival_theme` | Two Doors Down | the rival's theme |
| `battle_rival` | Settle It in the Lab | fight with the rival |
| `road1_day` | The Long Mile | the first road, daytime |
| `road1_night` | Lamplight Mile | the first road, night |
| `spotted_tough` | Halt! (the tough ones) | a Warden spots you: bruisers, bikers, guards |
| `spotted_sly` | Well, Well (the sly ones) | a Warden spots you: kids, collectors, tricksters |
| `spotted_creepy` | Someone Is Watching (the strange ones) | a Warden spots you: the odd and the eerie |
| `battle_warden` | Warden on the Road | fight with a Warden (trainer) |
| `battle_wild_day` | Eyes in the Grass | wild fight, daytime |
| `battle_wild_night` | Eyes in the Grass (Night) | wild fight, night |
| `win_wild` | Sent Packing | won against a wild one |
| `win_warden` | The Road Is Yours | won against a Warden |
| `lose` | Lights Out | you lost |
| `caught` | Got It! | something caught |
| `level_up` | One Higher | level up |
| `new_move` | A New Trick | a new move learned |
| `changing_form` | Something Is Happening | a monster is changing form |
| `changed_form` | Look at You Now | the monster has changed form |
| `item_found` | Finders Keepers | item found |
| `healed` | All Better | healed |
| `key_item` | This Matters | got something important |
| `journal` | The Journal | journal received |
| `town2_day` | Greywater Streets | second town, daytime |
| `town2_night` | Greywater After Dark | second town, night |
| `heal_place` | Rest Here | the healing place |
| `shop` | Take Your Time | the shop |
| `wood` | The Paths All Look Alike | the maze-like wood |
| `cave` | Dripstone | the cave |
| `gym` | The Proving Hall | inside the gym |
| `battle_leader` | Keeper of the Hall | fight with the gym's leader |
| `badge` | The First Badge | badge won |
| `ending` | The Fog Lifts | ending of the demo |
| `win_leader` | The Hall Falls Silent | won against the gym's leader |
| `battle_rare` | One in a Thousand | wild fight with a rare one |
| `professor` | Hold On a Minute! | the professor (running to stop you) |
| `naming` | What Was Your Name? | naming yourself; the professor's welcome |
| `rival_appears` | Oh, It's You | the rival turns up |
| `tension` | Something Is Wrong | a tense or mysterious moment |
| `memory` | What the Fog Keeps | a quiet, sad moment |
| `journal_pages` | Pages | reading the journal; menus |
| `errand` | An Errand to Run | the first errand; walking with a purpose |
| `spotted_fancy` | I Beg Your Pardon (the fancy ones) | a Warden spots you: the rich and the proud |
| `spotted_young` | Hey! You! (the young ones) | a Warden spots you: children |
| `rest_at_home` | Back in Your Own Bed | resting on your bed (healed at home) |
| `phone` | Mom Is Calling | the phone rings (Mom) |
| `road2_day` | Beyond Greywater | the second road, daytime |
| `road2_night` | Past the Last Lamp | the second road, night |
| `town3_day` | Stonewick | third town (the gym town), daytime |
| `town3_night` | Stonewick Sleeps | third town (the gym town), night |
| `battle_warden_ace` | Last One Standing | fight with the toughest Warden of a road |
| `surprise` | What Was That? | a sudden surprise |
| `nightfall` | Night Comes On | day turns to night |
| `daybreak` | First Light | night turns to day |
| `gift` | For You | someone gives you something |
| `saved` | Written Down | the game is saved |
| `solved` | That Did It | a puzzle solved, a way opens |
| `wood_deep` | No Way Back | deep in the wood |
| `credits` | Names in the Fog | credits |
| `sister` | The Map Is Yours | the rival's sister; a kind neighbour |
| `gamer_house` | Player Two | the gamer's house |
| `rival_house` | Boarded Windows | the rival's house |
| `chase` | Run! | a chase; get out fast |
| `title_quiet` | Fog Over Ashgrove (Music Box) | a quiet title: continue screen, options |
| `dark_hall` | The Shut Hall | the big dark hall; a place you cannot enter yet |

`dart run bin/check.dart` checks the rendered files as a game would use them
(each WAV there and as long as `tracks.json` says, loop points in range and
exact, nothing at full scale, all equally loud) and fails when one is not.
