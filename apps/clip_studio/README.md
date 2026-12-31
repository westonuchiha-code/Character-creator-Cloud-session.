# Clip Studio

Vertical dance clips (1080x1920 MP4, H.264) from Puppet Stage's people and
dances: made from a short JSON recipe (headless, for scripts), or picked
with a controller at the TV (the app). The app is Windows only; the
headless render (below) runs on Windows and Linux. Both need ffmpeg (on
PATH, or `FFMPEG=<path>`; on Linux `apt install ffmpeg`).

Everything on screen comes from Puppet Stage (`apps/puppet_stage`, through
`package:puppet_stage/clip_api.dart`): the grooves and hip hop steps, the
sets, Character Creator people from the Asset Locker and .glb models. The
frames are rendered headless, so no app UI ever shows in a clip.

**The owner's rule: no sound and no text in clips.** A clip is a silent
MP4 with no caption unless the recipe asks (`"audio": true`, `"caption"`).
The song is optional: music is added inside TikTok afterwards. Without a
song the clip is timed to a tempo alone (`"song": {"bpm": 120, "length": 15}`,
defaults 120 BPM and 15 s): cuts, zoom punches and dance changes land on
the beat. With a song file it sets the tempo, the cuts and the dancing.

## The app (controller)

Controller only, made for the TV, in the Character Creator's look:

| Button | Does |
|--------|------|
| LB / RB | Tabs: Song, Cast, Dances, Stage, Camera, Text, Make |
| D-pad / left stick up, down | Move between rows |
| Left / right | Change the row's value |
| A | Choose (opens a picker, a keyboard, or does the row) |
| B | Back (closes a picker, the keyboard, the menu; stops a render) |
| X | Take away (a person, a dance, the caption) / tempo back to Auto |
| Y | Play / stop the preview |
| Start | Menu (play, render, save, load, new, full screen, quit) |

The preview on the right is the clip itself, drawn small, rebuilt a moment
after each change (Y plays it; "Preview music" on the Make tab plays the
song with it). **Make > Render the MP4** writes `Projects/Clips/<name>.mp4`.
Recipes are saved to and loaded from `Projects/Clips/recipes/` (and
`Projects/Clips/`), as the same JSON the render tool reads; the last one
is kept in `recipes/_last.json`. Songs come from `Projects/Clips/music/`
(and the Locker's `Music/`); Creator design files can go in
`Projects/Clips/designs/` (a `.png` of the same name is its picture).

Keyboard on the PC: arrows, Enter (A), Esc (B), X, Y, Q / E (LB / RB),
M (Start), F11 (full screen).

### Windows build

    flutter build windows --release

then put `SDL3.dll` (and its licence as `SDL3-LICENSE.txt`) next to
`clip_studio.exe` (CI does this from `windows/needs_sdl3`; on the PC it is
in `C:\src\dl\SDL3`). ffmpeg must be on PATH.

## Render from a recipe (headless)

    cd apps/clip_studio
    flutter test tool/render_test.dart --dart-define=RECIPE=<recipe.json>
    flutter test tool/render_test.dart --dart-define=RECIPE=<folder>

A folder renders every `.json` recipe in it, one after another.
`--dart-define=FRAMES=<dir>` also writes `<recipe>_shots.png`, a contact
sheet of the first 12 shots, to check a clip without playing it.
A 15-second clip takes about 20 seconds on the PC.

On Linux (a cloud container, no screen) the same command works; add
`--enable-impeller --enable-flutter-gpu` for the GPU renderer (without
them the Classic renderer draws the frames).

## Car chase (tool/chase_movie_test.dart)

"Coast Road", a 89-second car chase cut to a song map's bars: Car
Creator cars (car_kit) with Character Creator cast members sat in them
(faces on cues, heads turning), down a road through Room Creator
outdoor areas (room_kit), with a slow-motion near miss and a finish
line. The parts it is made of are in `lib/src/drive.dart` (the road and
its areas, cars driven on speed and lane keys, riders).

    flutter test tool/chase_movie_test.dart --enable-impeller --enable-flutter-gpu \
      --dart-define=OUT=<dir> --dart-define=MAP=<song.songmap.json> \
      --dart-define=SONG=<song.wav> [--dart-define=SHEET=true] [--dart-define=CRF=31]

Without `MAP` it is timed to 158 BPM; without `SONG` the MP4 is silent.
`SHEET=true` writes only the sheets: `coast_road_shots.png` (a frame from
every shot) and `coast_road_low.png` (the 48 frames with the camera
nearest the ground, to check the road).

## Summoning (tool/summon_movie_test.dart)

A 21-second vertical scene (1080x1920): Midnight (Character Creator
cast) raises a vape wand (Weapon Creator) in a stone circle at dusk
(Room Creator outdoor area), draws on it and blows the cloud up
('vapeSummon'); the cloud drifts over the circle, gathers and swirls
(vfx_kit's summon family) and a spider (Monster Creator) forms out of it
from the ground up with a glowing edge, then rears, walks and bites.
No music. `lib/src/fx_stage.dart` stands vfx_kit effects in 3D as
camera-facing cards (`FxBook`, `FxCue`, `FxStage`) and fades a model in
by an effect's `reveal` (`Materialiser`, engine3d's `Dissolve`).
In an area at dusk or night, load an effect with the area's light
(`FxBook.load(fx, light: fxLightIn(area))`): its smoke, dust and water go
dark with the place, its fire and sparks do not
(`tool/fx_night_test.dart` draws one by day, at dusk and at night).

    flutter test tool/summon_movie_test.dart --enable-impeller --enable-flutter-gpu \
      --dart-define=OUT=<dir> [--dart-define=SHEET=true] [--dart-define=AT=5.1,12.9]

`SHEET=true` writes only `summoning_shots.png` (24 frames); `AT=` writes
those moments full size (`at_<t>.png`) and nothing else.

`tool/summon_kinds_test.dart` films the other two vape summons the same
way (`KIND=ground`: 'vapeSummonGround', the fog blown down over the
ground and the spider rising out of it; `KIND=ring`: 'vapeSummonRing',
a smoke ring that becomes a portal the spider walks out of, the portal
played big enough for it by its reveal's `doorway`). Every cue comes from
the move's own events. Shots on the spider turn round it until her arm
and wand are out of the picture. Writes `summon_<kind>.mp4`, or
`summon_<kind>_shots.png` with `SHEET=true`.

## Recipe

```json
{
  "song": {"file": "music/song.wav", "start": 0, "length": 15, "bpm": 84, "offset": 0},
  "cast": [{"glb": "Lucy"}, {"preset": "Yaba", "mood": "joy"}],
  "dances": "auto",
  "sync": false,
  "set": "studio",
  "camera": "tiktok",
  "look": "ps1",
  "out": "clip.mp4"
}
```

Relative paths are from the recipe's folder. Only `cast` is
needed (`song` is optional).

| Key | What |
|-----|------|
| `song` | Optional. Leave it out, or give `{bpm, length}` with no `file`, for a clip timed to the tempo alone (default 120 BPM, 15 s; `offset` places the first beat). Or a file (wav; mp3 and ogg through ffmpeg), or `{file, start, length, bpm, offset, songOffset, map}`. `start` and `length` in seconds (15, 30, 60...). Without `bpm` the tempo is found from the audio. A beat's place: `offset` is seconds from the clip's start, `songOffset` seconds from the start of the whole file; without either it is found from the audio. `map`: an album `.songmap.json` for exact bars and sections. |
| `cast` | One or more people, the first is the star (centre, most close-ups). Each is one of `{"preset": "Yaba"}` (a Locker preset by name or id), `{"design": "file.json"}` (a Character Creator design), `{"glb": "Lucy"}` (a Locker model by name or id, or a .glb path), `{"kind": "girl"}` (a built-in person: man, woman, boy, girl, oldMan, oldWoman, bigMan, teen, toddler, robot). Optional: `name`, `dances` (their own), `mood` (Creator face: joy, ...), `size` (a model's height in metres), `turn` (degrees, for models that face away). A bare string is a preset name. |
| `dances` | `"auto"` (grooves on quiet bars, hip hop steps on loud ones, all picked to fit the tempo), `"grooves"`, `"hiphop"`, a move id, or a list of move ids played in turn (a new one every 2 bars, every bar when the song hits hard). Every Puppet Stage move id works (e.g. `runningMan`, `rogerRabbit`, `twoStep`, `shimmy`, `cheer`). |
| `sync` | `true`: everyone does the star's dance at the same time. |
| `set` | studio, street, park, room, rooftop, dojo, spotlight. |
| `camera` | `tiktok` (cut every 2 beats), `hype` (every beat), `calm`, `still`, or `{"style": "tiktok", "cutBeats": 2, "punch": 0.5, "sway": 0.5}`. Cuts land on beats and come twice as fast on loud bars; `punch` zooms in on each beat (harder on the bar); `sway` is a hand-held drift. Shots: full, medium, close, low, high, side and (with two or more) wide. The camera follows the dancer (head in close-ups, chest in medium shots, hips otherwise) when a step carries them sideways. |
| `look` | `ps1` (default) or `clean`. |
| `film` | A Puppet Stage film look on top: "90s Video", "Noir", "70s Film", "Fisheye", "Cosmic"... |
| `caption` | Off unless given. Text burned in, or `{"text", "at": "top"/"middle"/"bottom", "size": 64}`. Shots leave its strip clear of the dancers. |
| `audio` | `true` puts the song into the MP4 (AAC). Off by default: a silent clip. |
| `out` | The MP4 (default: next to the recipe, named after it). |
| `seed` | Another seed gives other dances and shots. |
| `fps`, `size`, `renderScale` | 30, `[1080, 1920]`, 1 (2 renders at half size and scales up). |
| `locker` | The Asset Locker folder (default: Documents/Asset Locker). |

Music in published clips must be original and approved by the owner; use
placeholder tracks only for tests.

## Scene recipe (skits)

Short silent comedy skits: a shot list with hard cuts, people acting on
one timeline that runs on under the cuts, named spots on the set, and
props. A recipe is a scene when it has `"kind": "scene"` (or a `shots`
list). It renders with the same tool (`RECIPE=<scene.json>`; `FRAMES`
writes a contact sheet with every shot; `--dart-define=NOVIDEO=true`
writes only the sheet). In the app: **Make > Render a scene** (or the
menu) lists the scenes in `Projects/Clips/skits/` (and the recipe
folders) and renders the one picked to its MP4. Always silent; a shot can have a `caption`.

```json
{
  "kind": "scene",
  "set": "street",
  "props": [{"prop": "officeFront", "at": [0, -7.08]}],
  "spots": {"handle": [0.16, -6.3, 180], "curb": [0, -4.03, 0]},
  "cast": [
    {"name": "Juno", "preset": "juno-hovka4du7p", "at": [0.75, -5.3], "holds": "cup", "mood": "contentment"},
    {"name": "Mossy", "preset": "juno-hovkodvlud", "at": [-0.5, -5.7], "facing": "Juno"}
  ],
  "actions": {
    "Mossy": [
      {"walk": "handle"},
      {"at": 4.0, "move": "tryDoor", "mood": "determination", "amount": 0.6},
      {"face": "Juno", "mood": "shock"},
      {"move": "startled", "mood": "shock"}
    ],
    "Juno": [{"at": 8.3, "move": "shrug", "mood": "disbelief", "talk": true}]
  },
  "shots": [
    {"length": 3, "subject": "group", "framing": "wide", "up": 1.5, "push": 0.1},
    {"length": 3, "subject": "Mossy", "framing": "full", "angle": 50},
    {"length": 2, "subject": "Juno", "framing": "ots", "from": "Mossy"}
  ]
}
```

| Key | What |
|-----|------|
| `set` | As for clips (default `street`), or a room: `{"room": "<file>.room.json"}` (see "Rooms as sets"). On the street the sidewalks and curbs are 0.12 m up and people stand on them. The camera side of the set is +Z; the street's shops are at z = -7.1, the curb's edge at z = -4. |
| `spots` | Named places: `[x, z]` or `[x, z, facing]` (degrees, 0 faces +Z, 180 faces the shops). Anywhere a place is asked for, a spot name, a person's name or `[x, z]` works. |
| `props` | Things on the set: `{"prop", "at", "facing", "name"}`. Any Puppet Stage prop (`officeFront`, `bench`, `car`, `lampPost`...). `officeFront` is an office's ground floor (put it against the shops, at z = -7.08): a glass door with a pull bar that swings in to a dark lobby (see "Doors and gags"), a card reader and a clock at 8:59. `"door": "open"` starts it open. |
| `cast` | People as in a clip's cast (`preset`, `design`, `glb` or `kind`), plus `name` (used in actions and shots), `at` (where they start), `facing` (degrees, or a spot or person to face), `holds` (a prop in the right hand, e.g. `cup`: raise the fore arm and it stands up; the `sip` move does) and `mood` (their face when an action gives none). |
| `actions` | Per person, done in order on one timeline (cuts do not stop it). Each is one of `{"move": id, "seconds": s}` (any Puppet Stage move; `seconds` defaults to the move's length), `{"walk": place}` / `{"run": place}` (then turns to the spot's facing, or to `"face"`), `{"face": place or degrees}` (turn to it), `{"turn": degrees}` (turn by), `{"wait": s}`. Any can have `"at": seconds` (it starts then: a wait is put in before; if the one before runs later, the render notes it), `"mood"` with `"amount"` (0..1), `"talk": true` (the mouth flaps through visemes while it lasts; the `talk` move talks anyway) and `"rate"`. Faces ease from one mood to the next over 0.2 s. |
| `shots` | Hard cuts, in order; the scene is as long as they are together. A shot can have a camera of its own instead of a framing: `from` `[x, y, z]`, `look` (a person, followed as they move; a spot, a room object or door; `[x, z]` or `[x, y, z]`), `fov` (degrees, default 50) and `to` (`{"from": [x, y, z], "look": ...}`: where it moves to over the shot, easing). Each: `length` (seconds), `subject` (`"group"`, a name or a list of names), `framing` (`wide`, `full`, `medium`, `close`, `face`: tight on the face, or `ots`: over the shoulder of `"from"` onto the subject), `hold` (true: a reaction hold, no push, `face` unless a framing is given), `push` (a slow push in, part of the distance, 0..0.6), `angle` (where the camera stands round the subject in degrees, 0 = from +Z; picked from the way they face if not given; it moves round anyone standing in the way), `focus` (0..1: the moment of the shot it frames for, default 0.5), `up` (metres more room over the heads in wide and full shots: a sign, a clock), `low` (metres lower: looking up at someone). The camera holds still apart from the push. `caption`: words over the picture while the shot lasts (text, or `{"text", "at": "top"/"middle"/"bottom", "size"}`, as a clip's). |
| `look`, `film`, `fps`, `size`, `renderScale`, `out`, `locker` | As for clips. |

Moves made for skits: `tryDoor` (tugs a locked door three times; an
`officeFront` door within 3 m rattles with the tugs), `sitCurb` (sits down
on the curb the actor stands on, facing the road, feet in the gutter),
`curbSlump` (stays slumped there, a loop), `smugFold` (arms folded, chin
up) and `sip` (a cup at the chest, a sip now and then).

### Doors and gags

The `officeFront` door is shut, opening, open or closing. It swings in on
its hinge; the doorway is clear, and behind it is a dark lobby people can
walk into (a spot about 0.8 m behind the door, e.g. `[0, -7.85]` with the
office at z = -7.08).

- **A door that starts open:** `{"prop": "officeFront", "door": "open"}`.
- **Door actions**, under the prop's `name` in `actions` (a prop with no
  name is its prop id plus its place in the list, e.g. `officeFront0`):
  `{"door": "open", "seconds": 0.6}`, `"close"` (swings shut, with a
  small bounce off the frame), `"rattle"` (with `"level"` 1 to 3) or
  `"bump"` (a shudder). Each can take `"at"`; without it, one follows the
  one before. `seconds` defaults to 0.7 to open, 0.6 to close, and 0 opens
  or shuts it at once.
- **The same in a person's list:** `{"door": "open"}` makes the nearest
  door (or `"which": name`) do it when that action comes up. It takes them
  no time.
- **Moves that work the door:**
  - `tryDoor`: tugs three times, and the door rattles.
  - `tryDoorHard`: both hands, five ever-harder hauls, and the door shakes
    more.
  - `tryDoorFrantic`: a foot up on the door, ten yanks, the head shaking,
    and the door shakes wildly.
  - `"level"` on `tryDoor` or `tryDoorHard` picks one of the three (1, 2
    or 3).
  - `pushDoor`: a casual one-finger push with the left arm (the right hand
    keeps a cup at the chest). A shut door within 1.8 m swings open with
    it, from 0.55 s to 1.45 s into the move.
  - `bounceOff`: put it right after a `run` that ends at the door. They
    flatten on it, are knocked 0.7 m back (they end up where they land),
    stagger and sit down hard. The face is `pain` unless the action gives
    a mood, and a shut door within 1.8 m shudders.
  - `sitDazed`: sits on there with the head going round, a loop. Its face
    is `dizzy` unless the action gives a mood.
- An open door does not rattle or shudder, and a shut one cannot be shut
  again. The render notes either.

### Rooms as sets

A room made in the Character Creator's Room Creator (room_kit) is a set:
`"set": {"room": "living_room.room.json"}`, a file beside the recipe or
anywhere, or a Room Creator save's name in the Asset Locker. The room is
centred on x = z = 0, its floor at y = 0, its front at +Z; outside it is
a plain dark floor. The walls between the camera and the room cut away
on every frame (none while the camera is inside), and the camera of a
framed shot stays inside the walls.

- **Places:** anywhere a place is asked for, `{"cell": [x, z]}` (a cell
  of the room's grid, its middle; `"facing"` may be added), an object's
  id (`"floorLamp1"`, `"sofa1"`: standing in front of it, facing it), a
  door's id (`"door1"`: just inside it, facing in) or its outside
  (`"door1:outside"`, facing in). `{"face": "<object id>"}` faces the
  object's middle.
- **Sitting:** `{"sit": "<seat id>", "seconds": 5}` walks to the seat,
  turns to its facing, steps back down onto it (`sitSeat`, lifted to the
  seat's height) and stays seated (`seated`) for `seconds` (3 if not
  given). `"seat"` picks one of a sofa's spots (0, 1, 2), else the
  nearest. An `"at"` after it keeps them seated while they wait.
- **Lights:** `{"light": "<lamp id>", "on": true}` (or `false`) switches a
  lamp, a table lamp or a TV when that action comes up; it takes no time.
  The glow and its light change, the room is not rebuilt.
- **Doors:** a room's doors work like the office door: `{"door": "open",
  "which": "door1"}` in a person's list (without `which`, the nearest
  room door), `pushDoor` near one swings it open, and actions under the
  door's id (`"door1": [{"at": 12, "door": "close"}]`). They swing the way
  the room says (into the room or out). A door that starts open in the
  room file starts open.

Walks go in straight lines: give the waypoints round the furniture.
`Projects/Clips/skits/room_demo.json` is an example (the living room, a
door, a lamp, the sofa and the armchair, free-camera moves inside).

**Reaction holds:** a shot with `"hold": true` holds dead still (any
`push` is dropped) and by default frames `"face"`. A `face` framing is
tight on the face, with the camera square on to it (it moves round if
the shops are behind). Use one so a gag lands before the cut, e.g.
`{"length": 1.2, "subject": "Remy", "hold": true}`.

The test skits:
- "The Locked Door": `Projects/Clips/skits/locked_door.json`.
- "Push, Not Pull": `Projects/Clips/skits/door_push_demo.json`. It has the
  escalating rattle, Juno's one-finger push and walk-in, the door closing
  behind her, and Remy running into it. It renders to
  `door_push_demo.mp4` and `door_push_demo_shots.png` next to it.

## Creator exports in clips and scenes

Clip Studio reads the creators' export standard
(`apps/character_creator/EXPORTS.md`), so what it plays comes from the
exported file, as a game would get it:

- **A character `.glb`** (`{"glb": ...}`) plays its own baked clips. In a
  dance list or an action, `own:<clip>` names one of its clips
  (`own:drinkPotion`, `own:ledgeHang`); a plain move id picks the file's
  `<move>@<loadout>` clip first, then `<move>`, then Puppet Stage's move.
  It swaps its own face pictures by name (blink, lip sync, moods, mood
  talking), swings its hair and coat tails by its `swayChains`, and shows
  a clip's props (the potion bottle) only while the clip holds them.
- **Gear:** `"gear"` on a cast entry hangs weapon or shield `.glb`s on the
  character: `"gear": ["sword.glb", {"file": "shield.glb", "on": "shield_L"}]`
  (a Locker model name or a file; `on` defaults to the gear file's own
  attach point), at the file's `gearScale`. `"gear": []` hangs nothing.
  Without it, a design carries its own loadout.
  The gear is shown or put away per clip as the file says (`gear: held` or
  `stowed`: dances, drinking, walking, sitting in a car), so no recipe needs
  `"gear": []` for those moves.
- **A Creator design** (`preset` or `design`) is made into its export in
  memory first, so it has every Creator move (manners, climbing, ledges,
  doors, ladders, potions, vape moves, loadout variants) and carries its
  weapons and shields.
- **Other creators' things:** a car, ride, item, weapon, vehicle or
  monster `.glb`, Locker preset or design file is a cast member too. It
  stands, walks or drives along `walk`/`run` actions, and plays its own
  clips (a monster's moves). The app's cast picker lists them by kind.
- **Seats:** `"seat": {"in": "<car's name>", "seat": "<seat id>"}` puts a
  character export in a car's seat (car_kit's seating, its `carSeat_*`
  clips); it rides along with the car.
- **Riding:** `"ride": "<ride's name>"` stands a character export on a
  ride of the cast (a skateboard `.glb`): the board goes under their feet
  as their riding clips for its stance class put it (`rideFeet`, and an
  ollie's `rideBoard` lift and tip). `walk` actions cruise on it, `run`
  pushes, standing still stands on it, and `{"move": "rideOllie"}` (or
  any riding move) plays on it; the wheels roll as they go
  (`test/ride_glb_test.dart`).
- **Rooms:** a room `.glb` (or a Locker room model) works as a set, like a
  `.room.json`: `"set": {"room": "den.glb"}`. Its rides and marquee bulbs
  run.
- **Clear shots:** `face` and `close` shots check the line of sight to
  each face against everything solid on the set (a car's pillars, roof and
  doors, furniture) and move round or lift until it is clear; wider shots
  keep a clear view of their subjects.

Tests: `test/export_figure_test.dart` (poses, faces, gear and props from
the file, on all 11 bases), `test/export_cast_test.dart`,
`test/car_scene_test.dart`, `test/library_kinds_test.dart`.

## Tests and pictures

    flutter test                                   # recipes parse, the beat, frames
    flutter test tool/screens_test.dart --dart-define=OUT=<dir>   # every screen at 1920x1080
