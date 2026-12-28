# sfx_kit: the sound effects library

Sound effects for the games made with the suite (a JRPG first, then a
car racing game), built entirely in code with our own tools: no
downloaded or sampled sound. Pure Dart; uses `fx_kit` (reverb, echo,
chorus, compressor), `chip_synth` (real chip voices for the chip
versions) and `mp3_kit` (the listening demos).

Sound effects only: no music, no soundtrack.

## How a sound is made

Each sound is a **recipe** (`Sfx` in `lib/src/sounds/*.dart`): a name,
what it is for, what in our exports it fits, and a function that builds
it in layers from how the real thing makes its noise: the first click,
the body, the tail. The parts are in `lib/src/dsp.dart` (noise, band
limited oscillators, FM, struck modes for metal, wood and glass,
filters that sweep, envelopes, scattered grains for rain and gravel, a
throat for creatures) and `lib/src/sounds/common.dart` (glass, coin,
pluck, whoosh, thump, the chip player).

Recipes are kept in git; audio is rendered on export. The same recipe,
take and seed give the same samples every time.

**Knobs** (every recipe): `pitch` (higher / lower), `size` (a bigger
thing: lower and ringing longer), `length` (a longer tail).
**Takes**: sounds heard over and over (steps, hits, text blips) have
several takes that differ on purpose, not one sample repeated.

```dart
final r = render(sfxByName('ui_confirm')!, variation: 0, pitch: 1.1);
r.channels; // Float64List per channel, 44.1 kHz, -1..1
```

## Export

In the Character Creator app: Start menu, **Sound effects** (find a
sound, hear it, export it, its group or all; `exportSound` and
`libraryManifest` in `lib/src/export.dart` write the files). Or by
command:

    cd packages/sfx_kit
    dart run sfx_kit:export <folder>            # everything
    dart run sfx_kit:export <folder> ui battle  # some groups or names

writes `<group>/<name>_NN.wav` (16 bit, 44.1 kHz, mono; stereo only for
place loops; loops carry a `smpl` chunk), `creator_sounds.json` (which
sounds suit what our creators make, below) and `sfx.json`:

| field | what |
|---|---|
| `format` | `"sfx-library/1"` |
| `sampleRate`, `bits`, `seed` | 44100, 16, the seed it was rendered with |
| `groups` | each group's `about` and `usualLoudness` |
| `fitKinds` | for each kind of fit, where in the repo its names are defined |
| `sounds[]` | `name`, `group`, `about` (what it is and is for), `channels`, `loop`, `fits`, `variations`, and extra facts (`chip`: which chip; engine loops: `rpm`, `engine`) |
| `sounds[].of`, `sounds[].knobs` | only on a sound exported with its knobs turned (from the app): the sound it was made of, and `{pitch, size, length}` (1 = as made). Its `name` and files say it too, in percent: `ui_confirm_p125_l50` |
| `sounds[].fits[]` | `{kind, name, when?}`: something we already export that the sound goes with, by the name it has there: `move` (a character clip), `effect` (a vfx_kit effect), `monster` / `monsterClip`, `roomSound` (a room object's `sound.clip`), `roomObject`, `roomState`, `ground`, `item`, `ui` (a Game UI piece), `ride`, `car`, `weapon`, `place` (a dungeon theme or kind of area), `look` (a lighting look: weather, time of day, mood), `light` (a light fixture) |
| `sounds[].variations[]` | `file`, `seconds`, `samples`, `loudness`, `peakDb`, `centreHz`; loops: `loopStart`, `loopEnd` (samples; the whole file) |

The game decides when to play what: `fits` is the hint for the person
or AI wiring a game up (the `walk` clip plays `step_*` by the ground it
is on; the effect `hit_spark` goes with a `battle_hit_*`).

Loudness is in dB like a loudness meter's LUFS (the loudest 200 ms of a
one-shot, the whole of a loop). Groups sit at different levels on
purpose (menus under battle, place loops under everything), so a game
can play the files as they are. Inside a group each sound sits where it
belongs (`usualLoudness` on the sound): `lib/src/loudness.dart` lists
every thing and voice (a page turn 6 dB under its group, a siren 4 over
it), all versions of one thing share a number, and a game kit's sound is
as loud as the plain sound it stands in for. No sample goes above -1 dB.

## Checks

`dart test` renders every sound and checks what numbers can check: no
clipping, loudness at its group's level, no click at the start or end,
no silence in front over 10 ms, versions of one thing equally loud,
quiet things under loud ones, no two sounds of a group nearly the same,
a fitting length, loops joining without a bump or a
level step, takes that really differ, the same seed giving the same
sound, the knobs doing what they say, every WAV reading back as the
manifest says, and every name in `fits` really existing in the export
it names. **The numbers pass; only ears decide whether a sound is
good.**

The creators' table has its own two tests: `dart test` checks it
against the kept copy of the creators' lists, and `flutter test` in
`tool/creator_check` checks that copy against the creators themselves
(see "What fits our creators").

Tools: `dart run tool/demo.dart <folder> <group>` makes one MP3 of a
group with its numbered list and a sheet of waveforms and spectrograms;
`dart run tool/report.dart <group>` prints each sound's numbers.

## The plan: what needs a sound

What the suite already makes that will need sound, most useful for a
JRPG first. One batch a group, in this order.

1. **Menus and dialogue** (`ui_*`): Game UI pieces (`select_bar`,
   `button`, `checkbox`, `toggle`, `window`, `arrow_target`,
   `turn_slot`, `bar_fill`, `race_start_lights`), text blips for the
   `talk` clip in several voices, the level up, save, buy, sell, coin
   and item stings (effects `level_up`, `save_point_glow`,
   `coin_burst`, `item_pickup`, `treasure_sparkle`), battle start
   (`battleEnter`). Chip versions of the main ones.
2. **Battle** (`battle_*`): swings by weapon size for `attack`,
   `special`, `swordCut`, `punch`, `kick` and the limit breaks' `hit`
   events; hits on flesh, metal, wood and stone (effects `sword_slash`,
   `heavy_slash`, `pierce`, `blunt_hit`, `punch_impact`, `kick_impact`,
   `hit_spark`); block, parry, critical, miss, counter (`shield_block`,
   `parry_clang`, `crit_star_burst`, `miss_whiff`, `counter_flash`);
   `ko`, `revive`, `flee`; guns, reload, explosions
   (`bomb_throw_explosion`); item use (`useItem`, `throwItem`,
   `drinkPotion`).
3. **Magic** (`magic_*`): a charge loop (`castChant`), a cast and an
   impact for each element the effects have (fire, ice, lightning,
   water, wind, earth, holy, dark, poison), heal, barrier, revive,
   buff, debuff, the status effects (`poison_bubbles`, `sleep_zzz`,
   `stun_stars`, `confuse_swirl`, `burn_embers`, `freeze_frost`),
   vape smoke (`smoke_jet`, `smoke_puff`), summons, energy attacks.
4. **Steps and body** (`step_*`, `body_*`): steps on concrete, wood,
   grass, sand, gravel, water, metal, carpet, snow for `walk`, `run`
   and the rest; `jump`, `land`, rolls and slides (`dodgeSlide`,
   `runStop`), cloth, ladders and ledges, falling down (`ko`).
5. **World** (`world_*`): doors, chests (`openChest`), switches,
   levers, lifts, locks and keys, vending and arcade machines (the
   room objects' `sound` clips `arcade`, `boombox`, `cdplayer`,
   `remote`, `tape`, `hifi`), fences and walls that break, pushing a
   block (`push`, `pull`).
6. **Creatures** (`creature_*`): a voice for each Monster Creator kind
   (spider, bat, rat, slime, scorpion / crab, mushroom) for their
   `attack`, `hit`, `ko` and idle clips, plus dog and cat sounds.
7. **Places** (`place_*`, stereo loops): rain, wind, crickets, city
   hum, dungeon drips, indoor room tone, beach, snow wind, fire;
   thunder one-shots.
8. **Boards and cars** (`board_*`, `car_*`): skateboard roll, ollie
   pop and land, grind, snowboard carve; engine loops for each engine
   `soundClass` (`triple`, `tripleTurbo`, `fourTurbo`, `electric`) at
   several revs, tyre squeal and skid by ground, boost, gear shift,
   turbo blow-off, crashes by damage stage, horn, door.

## The sounds

### Menus and dialogue (`ui_*`)

| name | takes | what |
|---|---|---|
| `ui_move` | 3 | Cursor moves one step in a menu: a soft wooden tick. |
| `ui_move_page` | 2 | Changes page or tab: a quick paper-like flick and a tick. |
| `ui_confirm` | 1 | Confirm / OK: a button click, then two glass notes going up. |
| `ui_confirm_big` | 1 | A big yes (start game, accept a quest): a rising swell into a bright chord. |
| `ui_cancel` | 1 | Cancel / back: the confirm turned round, two darker notes going down, softer. |
| `ui_error` | 1 | Not allowed (no money, greyed-out choice): two dull low buzzes, like a hand refused. |
| `ui_open` | 1 | A window or menu opens: air rushing up into a small glass ping. |
| `ui_close` | 1 | A window or menu closes: the air falling away and a low tap. |
| `ui_toggle_on` | 1 | A switch or checkbox turned on: a click and a small note up. |
| `ui_toggle_off` | 1 | A switch or checkbox turned off: the click and a small note down. |
| `ui_slider` | 3 | A slider or number moving one notch. Raise the pitch knob with the value for a rising run. |
| `ui_target` | 2 | Picking a target in battle: a sharper, glassier tick than the menu cursor. |
| `ui_turn_ready` | 1 | A fighter's turn comes up: one clear ding with an octave above. |
| `ui_text_low` | 6 | Dialogue text blip, a deep voice: a tiny spoken vowel a letter. The takes are different vowels: play them in random order. |
| `ui_text_mid` | 6 | Dialogue text blip, an everyday voice: a tiny spoken vowel a letter. The takes are different vowels: play them in random order. |
| `ui_text_high` | 6 | Dialogue text blip, a child or small creature: a tiny spoken vowel a letter. The takes are different vowels: play them in random order. |
| `ui_text_type` | 5 | Text typed out by a machine or a narrator: a small key tap a letter. |
| `ui_text_robot` | 5 | Text blip for a robot or a computer screen: a short buzzy tone, the takes on different notes. |
| `ui_text_next` | 1 | Dialogue moves on to the next box: a soft pluck. |
| `ui_level_up` | 1 | Level up: bell notes running up into a held bright chord with sparkle falling off it. A sting, not a tune. |
| `ui_save` | 1 | Game saved: three quick data chirps, then a warm two-note chime. |
| `ui_load` | 1 | Game loaded / continue: the save chime the other way round, ending on the higher note. |
| `ui_buy` | 2 | Bought something: coins poured out, a till drawer and its bell. |
| `ui_sell` | 2 | Sold something: a handful of coins dropped into a palm. |
| `ui_coin` | 4 | One coin picked up: a single bright ring. |
| `ui_item_get` | 1 | Got an item: four glass notes skipping upward and a little sparkle. |
| `ui_item_rare` | 1 | Got something important (a key item, a rare drop): a swell, a full bright chord and a long shimmer. |
| `ui_equip` | 2 | Putting gear on: cloth pulled over, then a buckle snapping shut. |
| `ui_unequip` | 2 | Taking gear off: the buckle let go, then cloth sliding away. |
| `ui_notify` | 1 | Something new to look at (a quest, a message): two soft bells with one echo. |
| `ui_quest_done` | 1 | A quest or goal finished: three notes up to a chord, with sparkle. Shorter than the level up. |
| `ui_pause` | 1 | Game paused: a soft low note dipping down, as if the sound were held under a hand. |
| `ui_unpause` | 1 | Game goes on: the same note opening back up. |
| `ui_encounter` | 2 | A battle begins: air sucked in fast, a slam, and steel shimmer ringing off it. |
| `ui_count_beep` | 1 | A countdown light: one plain beep (3, 2, 1) with the relay click of the lamp. |
| `ui_count_go` | 1 | The countdown ends (GO): the beep an octave up, held longer, with a ring. |
| `ui_tally` | 6 | Numbers counting up (experience, money, score): one small tick; the takes step upward so a run of them climbs. |
| `ui_move_chip` | 1 | Cursor move on a Game Boy pulse channel. |
| `ui_confirm_chip` | 1 | Confirm on a Game Boy pulse channel: two notes up. |
| `ui_cancel_chip` | 1 | Cancel on a Game Boy pulse channel: two notes down. |
| `ui_error_chip` | 1 | Not allowed, on an NES pulse channel: two low buzzes. |
| `ui_coin_chip` | 1 | A coin on a Game Boy pulse channel: three quick notes climbing. |
| `ui_item_get_chip` | 1 | Item got, on an NES pulse channel: a fast run up five notes. |
| `ui_level_up_chip` | 1 | Level up on an NES pulse channel: a run up two octaves and a held trill. |
| `ui_text_chip` | 4 | Dialogue text blip on the Game Boy wave channel; the takes are on different notes. |

### Battle (`battle_*`)

| name | takes | what |
|---|---|---|
| `battle_swing_light` | 4 | A light blade or a quick strike through the air (a dagger, a short sword, a wand flick): thin and fast. |
| `battle_swing_medium` | 4 | A sword swung: a fuller rush with the faint ring of the blade. |
| `battle_swing_heavy` | 4 | A great sword, an axe or a club swung with the whole body: slow, low and wide. |
| `battle_swing_double` | 3 | Two blades one after the other, or a fast double cut. |
| `battle_swing_fist` | 3 | A punch or a kick through the air: a short blunt puff, no edge. |
| `battle_hit_flesh` | 5 | A weapon landing on a body: a thud, a smack and a wet edge. |
| `battle_hit_flesh_heavy` | 3 | A heavy blow on a body: deeper and longer, with a crack in it. |
| `battle_slash_flesh` | 4 | A blade cutting in: a sharp bright slice over a soft thud. |
| `battle_pierce` | 3 | A stab or a thrust going in: a tight click, a short tear and a small deep thud. |
| `battle_hit_blunt` | 3 | A club, a staff or a shield edge on a body: a dull heavy knock, no cut. |
| `battle_punch_hit` | 4 | A fist landing: a tight slap over a short thud. |
| `battle_kick_hit` | 3 | A kick landing: a heavier thud with the slap of cloth. |
| `battle_hit_metal` | 4 | A weapon on armour or a metal monster: a clang of plate that rings off. |
| `battle_hit_wood` | 4 | A weapon on wood (a wooden shield, a crate, a tree monster): a knock and a crack. |
| `battle_hit_stone` | 3 | A weapon on stone (a golem, a wall): a hard dry crack and bits crumbling off. |
| `battle_block_shield` | 3 | A blow caught on a shield: wood taking the knock and its metal rim ringing. |
| `battle_parry` | 4 | Blade against blade: a bright clang, the two steels beating as they ring. |
| `battle_critical` | 2 | A critical hit: the swing, then a slam with a crack and steel ringing over a deep punch. |
| `battle_miss` | 3 | A swing that meets nothing: the rush alone, sagging away. |
| `battle_dodge` | 3 | Dodging: clothes snapping through the air and a foot scuffing the ground. |
| `battle_guard_up` | 2 | Raising a guard: gear shifting, a strap creak and a small rattle of metal. |
| `battle_sword_draw` | 2 | A sword drawn from its sheath: steel sliding up into a ring. |
| `battle_sword_sheathe` | 2 | A sword slid home: steel running down and the guard clicking on the sheath. |
| `battle_fall` | 3 | A fighter going down: knees, then the body, then gear settling. |
| `battle_enemy_gone` | 2 | A beaten monster fading out of the world: a hiss dissolving downward with a soft low drop. |
| `battle_knockback` | 2 | Thrown back by a blow: a rush of air, then tumbling to the ground. |
| `battle_throw` | 3 | Something thrown: the arm, then the thing turning over in the air as it flies off. |
| `battle_potion_drink` | 3 | Drinking a potion: the cork, three gulps and a breath of glass. |
| `battle_gun_pistol` | 4 | A pistol shot: crack, a short bark and its slap off the walls. |
| `battle_gun_rifle` | 3 | A rifle shot: a harder crack, more weight and a longer roll after it. |
| `battle_gun_shotgun` | 3 | A shotgun blast: a wide boom with grit in it. |
| `battle_gun_auto` | 5 | One round of an automatic: short and dry, made to be played in a fast row with the takes mixed. |
| `battle_gun_energy` | 3 | An energy weapon firing: a hot zap falling in pitch with a crackle on it. |
| `battle_gun_empty` | 2 | Pulling the trigger on an empty gun: a dry click. |
| `battle_reload` | 2 | Reloading a pistol or rifle: the magazine out, the new one home, the slide pulled and let go. |
| `battle_reload_pump` | 2 | Working a pump or a lever: back with a shell rattling out, forward and shut. |
| `battle_shell_drop` | 4 | A spent brass case bouncing on a hard floor. |
| `battle_explosion_small` | 3 | A small blast (a thrown bomb, a barrel going up): a crack and a short hard boom. |
| `battle_explosion` | 3 | An explosion: crack, boom and a rolling rumble with debris coming down. |
| `battle_explosion_big` | 2 | A very big explosion (a boss, a building, a car wreck): the boom hangs and rolls away. |

### Magic (`magic_*`)

| name | takes | what |
|---|---|---|
| `magic_charge_loop` | 1 | Gathering power before a spell (loop): a low hum that throbs, with air and sparks drawn in. |
| `magic_cast` | 2 | A plain spell let go (no element): the gathered hum snapping upward into a bright release. |
| `magic_fire_cast` | 2 | Fire thrown: a flame catching and roaring forward. |
| `magic_fire_hit` | 2 | Fire landing: a whoomph as it catches, then it burns off crackling. |
| `magic_ice_cast` | 2 | Ice thrown: cold air hissing as crystals ring into shape. |
| `magic_ice_hit` | 2 | Ice landing: a hard crack and the splinters of it ringing as they scatter. |
| `magic_lightning_cast` | 2 | Lightning called: the air buzzing and snapping as the charge builds. |
| `magic_lightning_hit` | 2 | Lightning striking: a tearing crack right overhead and a short roll of thunder after it. |
| `magic_water_cast` | 2 | Water called up: a rising rush full of bubbles. |
| `magic_water_hit` | 2 | Water crashing down: the slap of the splash, spray, then drops falling back. |
| `magic_wind_cast` | 2 | Wind called: a gust building with a whistle in it. |
| `magic_wind_hit` | 2 | Wind cutting: three fast blades of air one after another. |
| `magic_earth_cast` | 2 | Earth called: the ground grumbling and stones grinding as they lift. |
| `magic_earth_hit` | 2 | Rock coming down: a heavy crash and rubble rolling off. |
| `magic_holy_cast` | 2 | Holy light called: voices rising with a glitter of bells. |
| `magic_holy_hit` | 2 | Holy light landing: a burst of bells and a bright breath of voices fading up and away. |
| `magic_dark_cast` | 2 | Darkness called: a low sour drone sinking, with the air sucked backwards. |
| `magic_dark_hit` | 2 | Darkness landing: a hollow slam that drops away under itself, with a sour ring left behind. |
| `magic_poison_cast` | 2 | Poison brewed: thick slow bubbles and a hiss of gas. |
| `magic_poison_hit` | 2 | Poison landing: a wet splat that fizzes as it eats in. |
| `magic_heal` | 2 | Healing: soft bells stepping up through a warm breath of air, ending in sparkle. |
| `magic_heal_big` | 1 | A great healing (the whole party, a full cure): voices and bells rising into a held bright chord. |
| `magic_barrier` | 2 | A barrier going up: a glassy sweep that closes into a humming shell. |
| `magic_revive` | 1 | Brought back to life: a long swell of light rising, a heartbeat under it, and a chord opening at the top. |
| `magic_buff` | 2 | Made stronger: three quick steps up, bright and tight. |
| `magic_debuff` | 2 | Made weaker: three steps down, sagging out of tune. |
| `magic_cure` | 2 | A status washed away: one clean ping and a rinse of sparkle. |
| `magic_status_poison` | 3 | Poison taking its bite each turn: a few thick bubbles popping. |
| `magic_status_sleep` | 2 | Falling asleep: two soft notes sinking, like a slow breath out. |
| `magic_status_stun` | 2 | Stunned: a knock on the head and a dizzy warble going round. |
| `magic_status_confuse` | 2 | Confused: a tone wandering up and down in a spiral, unsure where to settle. |
| `magic_status_burn` | 3 | Burning each turn: a short lick of flame and embers snapping. |
| `magic_status_freeze` | 2 | Frozen solid: ice creeping over with small cracks, and a last hard ping as it locks. |
| `magic_status_stone` | 2 | Turned to stone: grinding rock slowing to a stop, and a dull final knock. |
| `magic_status_berserk` | 2 | Going berserk: a growl of rage winding up fast. |
| `magic_smoke_draw` | 2 | Drawing on a vape wand: air pulled through with the coil sizzling. |
| `magic_smoke_jet` | 3 | Smoke blown out in a stream: a long breath, falling away. |
| `magic_smoke_puff` | 3 | A puff of smoke: one soft short breath. |
| `magic_smoke_cloud` | 2 | A huge cloud blown up and round (the big spell): a deep long breath that billows and hangs. |
| `magic_summon_gather` | 2 | A summoning gathering: smoke and air swirling in to one spot, faster and tighter. |
| `magic_summon_appear` | 2 | The summoned thing arrives: a deep slam, a rush of air out from it, and a dark shimmer. |
| `magic_teleport_out` | 2 | Vanishing: a tone zipping up out of hearing with sparkle left behind. |
| `magic_teleport_in` | 2 | Appearing: the tone dropping in from above and a soft thump as feet meet the ground. |
| `magic_energy_charge` | 2 | An energy attack charging: a whine climbing and tightening until it is ready to burst. |
| `magic_energy_blast` | 2 | An energy attack let go: a roar of power tearing forward and falling away. |
| `magic_energy_beam_loop` | 1 | A beam held on its target (loop): a steady fierce roar with a buzz in its core. |
| `magic_limit_start` | 1 | A limit break begins: everything drawn in, then a great chord slams open over a deep hit. |

### Footsteps and body (`step_*`, `body_*`)

| name | takes | what |
|---|---|---|
| `step_concrete` | 5 | A walking step on concrete, asphalt or pavement: a dry click and a little grit. Heel, then the ball of the foot. |
| `step_concrete_run` | 4 | A running step on concrete, asphalt or pavement: a dry click and a little grit. One hard contact. |
| `step_tiles` | 5 | A walking step on hard tiles in a hall: a sharper click that the room answers. Heel, then the ball of the foot. |
| `step_tiles_run` | 4 | A running step on hard tiles in a hall: a sharper click that the room answers. One hard contact. |
| `step_wood` | 5 | A walking step on floorboards: a hollow knock. Heel, then the ball of the foot. |
| `step_wood_run` | 4 | A running step on floorboards: a hollow knock. One hard contact. |
| `step_metal` | 5 | A walking step on a metal plate, grating or stairs: a short clang. Heel, then the ball of the foot. |
| `step_metal_run` | 4 | A running step on a metal plate, grating or stairs: a short clang. One hard contact. |
| `step_carpet` | 5 | A walking step on carpet or a rug: only a soft thud. Heel, then the ball of the foot. |
| `step_carpet_run` | 4 | A running step on carpet or a rug: only a soft thud. One hard contact. |
| `step_grass` | 5 | A walking step on grass: blades brushing and a dull foot. Heel, then the ball of the foot. |
| `step_grass_run` | 4 | A running step on grass: blades brushing and a dull foot. One hard contact. |
| `step_sand` | 5 | A walking step on sand: a soft hush as it gives. Heel, then the ball of the foot. |
| `step_sand_run` | 4 | A running step on sand: a soft hush as it gives. One hard contact. |
| `step_gravel` | 5 | A walking step on gravel: stones crunching together. Heel, then the ball of the foot. |
| `step_gravel_run` | 4 | A running step on gravel: stones crunching together. One hard contact. |
| `step_snow` | 5 | A walking step on snow: a creaking crunch. Heel, then the ball of the foot. |
| `step_snow_run` | 4 | A running step on snow: a creaking crunch. One hard contact. |
| `step_mud` | 5 | A walking step on mud: a squelch and the pull of it letting go. Heel, then the ball of the foot. |
| `step_mud_run` | 4 | A running step on mud: a squelch and the pull of it letting go. One hard contact. |
| `step_water` | 5 | A walking step on shallow water: a splash and drops. Heel, then the ball of the foot. |
| `step_water_run` | 4 | A running step on shallow water: a splash and drops. One hard contact. |
| `step_ladder` | 4 | A hand or a foot on a ladder rung: a small metal knock that travels up the rails. |
| `step_scuff` | 4 | A foot turning or dragging on a hard floor: a short gritty scrape. |
| `body_jump` | 3 | Jumping: the push off the ground and clothes pulled taut. |
| `body_land` | 3 | Landing from a jump: both feet, a moment apart, and clothes settling. |
| `body_land_heavy` | 2 | Landing hard from a height: a deep double thud, a grunt of gear and grit kicked out. |
| `body_roll` | 2 | Rolling over the ground: shoulder, back and feet in turn, with clothes dragging. |
| `body_slide` | 3 | Sliding or skidding to a stop on your feet: a long scrape that drops as you slow. |
| `body_cloth` | 5 | Clothes moving with a gesture: a small rustle. |
| `body_cloth_big` | 3 | A coat, cape or long skirt thrown round: a heavy flap of cloth. |
| `body_gear_rattle` | 4 | Armour, buckles or a full bag shaking with a step: small metal pieces knocking together. |
| `body_fall_loop` | 1 | Falling through the air (loop): wind rushing past the ears. |
| `body_grab` | 3 | Catching hold of a ledge or a bar: palms slapping on and the weight coming onto them. |
| `body_rope` | 3 | A rope taking weight: fibres creaking as it stretches. |
| `body_sit` | 2 | Sitting down on a chair: clothes, the seat taking the weight and a small creak of wood. |
| `body_kneel` | 3 | Going down on a knee or the floor: a knee, a hand, and clothes folding. |
| `body_clap` | 5 | One hand clap: the smack of palms and its small pop of air. |
| `body_snap` | 3 | A finger snap: a tight click with a hollow pop. |
| `body_pickup` | 3 | Picking something up off the ground: a reach, a grab and a small lift. |
| `body_heartbeat_loop` | 1 | A heartbeat when nearly beaten (loop): two soft thuds and a wait. |
| `body_splash` | 2 | A body going into water: the slap, a column of spray and the water closing back. |

### Doors, chests, switches and machines (`world_*`)

| name | takes | what |
|---|---|---|
| `world_door_open` | 3 | A wooden door opening: the latch, the hinges turning and the door swinging on the air. |
| `world_door_close` | 3 | A wooden door shutting: the swing, the thud into its frame and the latch dropping. |
| `world_door_locked` | 2 | Trying a locked door: the handle worked twice against the bolt. |
| `world_door_unlock` | 2 | Unlocking: the key pushed in, turned, and the bolt drawn back. |
| `world_door_metal_open` | 2 | A heavy steel door opening: the bar thrown, then the door groaning round on dry hinges. |
| `world_door_metal_close` | 2 | A heavy steel door slammed: a boom that rings through the frame. |
| `world_door_slide` | 3 | A sliding door: rollers running along the rail and a soft bump at the end. |
| `world_door_auto` | 2 | An automatic shop door: a puff of air and the panels gliding apart on a small motor. |
| `world_shutter` | 2 | A roll-up shutter run up or down: slats rattling over the rollers, and the stop at the end. |
| `world_gate` | 2 | An iron gate swung: a long squeal of the hinge and the clang as it meets its post. |
| `world_knock` | 3 | Knocking on a door: three raps of knuckles on wood. |
| `world_chest_open` | 2 | A treasure chest opened: the catch, the lid creaking back and coming to rest. |
| `world_chest_close` | 2 | A chest lid dropped shut: a hollow wooden thump and the catch. |
| `world_chest_locked` | 2 | A locked chest or padlock tried: the lid lifts a finger and drops, the lock rattling. |
| `world_crate_break` | 3 | A wooden crate or barrel smashed: boards cracking apart and pieces clattering down. |
| `world_pot_break` | 3 | A clay pot or a plate smashed: a sharp crack and shards skittering. |
| `world_glass_break` | 3 | A window or bottle smashed: the pane cracking through and glass raining down. |
| `world_wall_break` | 2 | A wall or a fence broken through: a crash, then blocks and dust coming down. |
| `world_switch` | 2 | A wall switch flicked: a small plastic snap. Take 1 is on, take 2 is off (a touch lower). |
| `world_lever` | 2 | A big lever thrown: the grip let go, the arm ratcheting over and a heavy clunk home. |
| `world_button_floor` | 2 | A floor plate stepped on: stone sinking with a grind and settling with a knock. |
| `world_button_press` | 3 | A machine button pressed: plastic travel and its click. |
| `world_lift_start` | 2 | A lift setting off: the brake letting go and the motor winding up. |
| `world_lift_loop` | 1 | A lift moving (loop): the motor droning and the car humming on its rails. |
| `world_lift_stop` | 2 | A lift arriving: the motor winding down, the car settling and a bell. |
| `world_drawer_open` | 3 | A drawer pulled out: wood sliding on wood and things shifting inside. |
| `world_drawer_close` | 3 | A drawer pushed shut: the slide and a wooden bump. |
| `world_cupboard` | 2 | A wardrobe or cupboard door: the catch popping and a short creak. |
| `world_locker` | 3 | A metal locker door: thin steel banging and buzzing in its frame. |
| `world_fridge` | 2 | A fridge opened: the seal peeling off with a soft suck, bottles chinking in the door. |
| `world_vending` | 2 | A vending machine used: the coin dropping through, a button, a whirr and the can landing in the tray. |
| `world_arcade_coin` | 2 | A coin into an arcade cabinet: down the chute, and the machine chirping its credit. |
| `world_arcade_blips` | 4 | An arcade cabinet playing to itself: a burst of chip blips, zaps and a little run of notes. The takes are different machines. |
| `world_claw` | 2 | A claw machine working: the gantry motor whirring and the claw snapping shut. |
| `world_tv_on` | 2 | An old tube TV switched on: the button, a thump of the tube charging and static rushing up. |
| `world_tv_off` | 2 | A tube TV switched off: the button and the picture collapsing with a falling whine and a pop. |
| `world_tv_static_loop` | 1 | A TV on a dead channel (loop): hiss with the low buzz of the set under it. |
| `world_tape` | 2 | A cassette deck: the door pushed shut on the tape and the play key going down. |
| `world_cd` | 2 | A CD player: the lid clicking shut and the disc spinning up to speed. |
| `world_hifi_on` | 2 | A hi-fi or boombox switched on: the power button, a relay and the speakers thumping awake. |
| `world_push_loop` | 1 | A heavy block or crate pushed along the floor (loop): a steady grinding scrape. |
| `world_keys` | 3 | A key or a bunch of keys picked up or handled: small bright metal chinking. |
| `world_paper` | 3 | A note, a letter or a page turned: paper rasping and snapping flat. |

### Monsters and animals (`creature_*`)

| name | takes | what |
|---|---|---|
| `creature_spider_attack` | 3 | A spider striking: a dry hiss and its jaws clicking together. |
| `creature_spider_walk` | 4 | A spider moving: eight hard feet pattering. |
| `creature_spider_hurt` | 3 | A spider hit: a thin chittering shriek. |
| `creature_spider_die` | 2 | A spider beaten: the hiss running out and its legs curling in, ticking. |
| `creature_bat_screech` | 3 | A bat's screech: a string of piercing chirps sliding down. |
| `creature_bat_flap` | 4 | Bat wings beating: leathery puffs of air. |
| `creature_bat_bite` | 3 | A bat biting: a quick squeak and its teeth snapping. |
| `creature_bat_hurt` | 3 | A bat hit: a sharp shriek that breaks. |
| `creature_rat_squeak` | 4 | A rat squeaking: short, sharp, a little rough. |
| `creature_rat_attack` | 3 | A rat going for a bite: a hissing squeal and the snap of teeth. |
| `creature_rat_hurt` | 3 | A rat hit: a long falling squeal. |
| `creature_rat_scurry` | 3 | A rat running: claws ticking fast on the floor. |
| `creature_slime_move` | 4 | A slime moving: a wet squelch and a wobble as it settles. |
| `creature_slime_attack` | 3 | A slime lunging: it stretches with a slurp and lands with a splat. |
| `creature_slime_hurt` | 3 | A slime hit: a slap into jelly and a springy shudder. |
| `creature_slime_die` | 2 | A slime beaten: it bursts and runs away in bubbles. |
| `creature_shell_click` | 4 | A scorpion or crab clacking its claws: two or three hard snaps. |
| `creature_shell_attack` | 3 | A scorpion stinging or a crab pinching: the strike through the air, a hiss and the snap. |
| `creature_shell_hurt` | 3 | A shelled monster hit: the shell cracking and a rasping hiss. |
| `creature_shell_walk` | 3 | A scorpion or crab walking: hard pointed feet knocking in quick pairs. |
| `creature_mushroom_hop` | 4 | A walking mushroom hopping: a soft rubbery bounce. |
| `creature_mushroom_spores` | 3 | A mushroom puffing out spores: a soft cough of air and dust hissing out. |
| `creature_mushroom_attack` | 3 | A mushroom butting with its cap: a little grunt of effort and a soft bonk. |
| `creature_mushroom_hurt` | 3 | A mushroom hit: a squeaky rubbery yelp. |
| `creature_mushroom_die` | 2 | A mushroom beaten: it lets its air go in a long sagging wheeze. |
| `creature_growl` | 3 | A beast growling low in its throat: a warning. |
| `creature_snarl` | 3 | A beast snarling as it attacks: the growl ripping upward and snapping shut. |
| `creature_roar` | 2 | A big monster roaring: a deep rough bellow that swells and rolls away. |
| `creature_pain` | 3 | A beast hurt: a short hoarse yelp. |
| `creature_death` | 2 | A beast beaten: a groan that sinks and runs out of breath. |
| `creature_step_big` | 3 | A huge monster putting a foot down: the ground taking it, and grit jumping. |
| `creature_dog_bark` | 4 | A dog barking: one sharp woof. |
| `creature_dog_bark_small` | 3 | A small dog yapping: two quick high barks. |
| `creature_dog_growl` | 2 | A dog growling: low, steady, teeth showing. |
| `creature_dog_whine` | 3 | A dog whining: a thin rising and falling cry through the nose. |
| `creature_cat_meow` | 4 | A cat meowing: the mouth opening from "mee" to "ow". |
| `creature_cat_hiss` | 3 | A cat hissing: a long breathy spit. |
| `creature_cat_purr_loop` | 1 | A cat purring (loop): a soft slow rattle, in on the breath and out. |

### Weather and places (`place_*`)

The loops are stereo; the single sounds are mono.

| name | takes | what |
|---|---|---|
| `place_rain_light_loop` | 1 | Light rain: a soft hiss with single drops pattering near by. |
| `place_rain_loop` | 1 | Steady rain: the wash of it on the ground and drops close to. |
| `place_rain_heavy_loop` | 1 | A downpour: a roar of water with splatter over it. |
| `place_rain_roof_loop` | 1 | Rain on a tin roof, heard from under it: every drop pinging on the metal. |
| `place_rain_window_loop` | 1 | Rain heard from indoors: muffled outside, with drops tapping on the glass. |
| `place_wind_loop` | 1 | A light wind: air moving, rising and dropping. |
| `place_wind_strong_loop` | 1 | A hard wind: gusts that howl round corners, with weight under them. |
| `place_wind_desert_loop` | 1 | Desert wind: a dry wind with sand hissing along the ground in the gusts. |
| `place_wind_high_loop` | 1 | Wind high up, on a roof or a mountain: thin, steady and whistling. |
| `place_crickets_loop` | 1 | Crickets at night: several, each chirping at its own pace. |
| `place_cicadas_loop` | 1 | Cicadas on a hot day: a hard buzz that swells and sinks from tree to tree. |
| `place_frogs_loop` | 1 | Frogs at a pond at night: low croaks answering each other and small peepers. |
| `place_birds_loop` | 1 | Morning birdsong: a handful of small birds calling back and forth. |
| `place_forest_loop` | 1 | In the woods: leaves moving in the wind and a bird now and then. |
| `place_city_loop` | 1 | A city by day: the steady rumble of traffic and cars going by a street away. |
| `place_city_night_loop` | 1 | A city at night: a far-off hum, a sign buzzing and one car now and then. |
| `place_crowd_loop` | 1 | People in a busy place (a mall, a market, an arcade): many voices, no words. |
| `place_room_tone_loop` | 1 | A quiet room indoors: the air, and the low hum of something electric. |
| `place_neon_loop` | 1 | A neon sign or a bad strip light: a thin electric buzz that stutters. |
| `place_machine_room_loop` | 1 | A factory floor or engine room: a big motor droning, a slow thump and air hissing. |
| `place_dungeon_drips_loop` | 1 | A dungeon: water dripping into pools, each drop echoing off stone. |
| `place_cave_loop` | 1 | Deep in a cave: slow heavy air and a low moan in the rock. |
| `place_sewer_loop` | 1 | A sewer: water running along the channel, drips, and the tunnel ringing. |
| `place_lava_loop` | 1 | Lava: thick slow bubbles bursting over a deep rumble and a hiss of heat. |
| `place_river_loop` | 1 | A stream running over stones: a bright babble that never repeats. |
| `place_waterfall_loop` | 1 | A waterfall or a big fountain: a full steady roar of falling water. |
| `place_waves_loop` | 1 | The sea on a beach: each wave rolling in, breaking and drawing back through the sand. |
| `place_underwater_loop` | 1 | Under water: everything dulled, a slow pressure in the ears and bubbles going up. |
| `place_fire_loop` | 1 | A campfire or a hearth: the low flutter of flames, with wood cracking and popping. |
| `place_torch_loop` | 1 | A burning torch close by: a small flame fluttering and spitting. |
| `place_thunder_near` | 3 | Thunder overhead: the sky splitting with a crack, then the long roll after it. |
| `place_thunder_far` | 3 | Thunder a long way off: no crack, only a low roll that comes and goes. |
| `place_wind_gust` | 3 | One gust of wind coming through: it rises, whistles a little and drops. |
| `place_drip` | 4 | One drop of water falling into a pool in an echoing place. |
| `place_bird_call` | 4 | One bird calling: a short phrase of whistles. |
| `place_owl` | 3 | An owl at night: soft hollow hoots. |
| `place_crow` | 3 | A crow: two or three hoarse caws. |
| `place_wolf_howl` | 3 | A wolf howling far away: the note climbing, holding and falling. |
| `place_storm_loop` | 1 | A storm: hard rain, wind howling through it and thunder rolling far off. |
| `place_rain_leaves_loop` | 1 | Rain among trees: it lands on the leaves first, then drips off them in big slow drops. |
| `place_snow_loop` | 1 | Snow falling: everything hushed, soft air and flakes just touching down. |
| `place_blizzard_loop` | 1 | A blizzard: a hard cold wind that never lets go, hissing with driven snow. |
| `place_mist_loop` | 1 | Fog or mist: thick still air, water dripping off things and a far-off bird, all dulled. |
| `place_sandstorm_loop` | 1 | A sandstorm: a roaring dry wind and sand rattling against everything. |
| `place_bubbles_loop` | 1 | Bubbles going up past you under water, some small, some fat. |
| `place_harbour_loop` | 1 | A harbour: water slapping at the wall, gulls, a rope creaking and a ship's horn far out. |
| `place_lapping_loop` | 1 | Still water by a bank: small waves lapping and something plopping in. |
| `place_highway_loop` | 1 | A main road close by: car after car going past, near and far, and a lorry now and then. |
| `place_garden_loop` | 1 | A garden on a warm day: leaves stirring, a few birds and a bee going past. |
| `place_fairground_loop` | 1 | A fun park in the open air: people everywhere, whoops from the rides and their wheels clacking. |
| `place_race_day_loop` | 1 | A race track between the races: engines going round far off and people waiting. |
| `place_yard_loop` | 1 | A works yard: a crane's motor, metal set down far away, and air let go. |
| `place_arcade_loop` | 1 | An arcade: machines zapping and blipping all round the hall over its hum. No tune. |
| `place_office_loop` | 1 | An office: the air conditioning, keys being typed and a phone two rooms off. |
| `place_home_loop` | 1 | At home by day: the street outside the window, a pipe, and someone moving about upstairs. |
| `place_home_night_loop` | 1 | At home at night: the fridge humming, a clock in the next room and the house creaking. |
| `place_hallway_loop` | 1 | A long hall or a stairwell: bare walls ringing with a door and steps on another floor. |
| `place_shop_loop` | 1 | A small shop: the coolers humming, the till beeping and a trolley or a box being moved. |
| `place_tin_shed_loop` | 1 | Inside a tin garage: the roof ticking and booming in the wind, a strip light and a drip. |
| `place_computers_loop` | 1 | A room full of computers: fans, a hard disk chattering and a modem's relay. |
| `place_control_room_loop` | 1 | A control room or a ship's deck: a wide electric hum that slowly turns, with soft pings. |
| `place_ruins_loop` | 1 | Old ruins: wind through gaps in the stone, grit trickling down and a stone settling. |

### Skateboards and small rides (`board_*`)

| name | takes | what |
|---|---|---|
| `board_roll_loop` | 1 | A skateboard rolling on smooth concrete (loop): the hard roar of the wheels and the bearings hissing. |
| `board_roll_rough_loop` | 1 | A skateboard on rough tarmac (loop): a loud gritty rattle. |
| `board_roll_pavement_loop` | 1 | A skateboard along a pavement (loop): rolling, with the wheels clacking over each gap between the slabs. |
| `board_roll_wood_loop` | 1 | A skateboard on a wooden ramp (loop): a hollow boomy roll. |
| `board_roll_soft_loop` | 1 | A longboard cruising (loop): big soft wheels, a low smooth hum. |
| `board_push` | 3 | A push: the shoe scuffing the ground and the wheels picking up speed. |
| `board_ollie` | 4 | An ollie: the tail cracking off the ground. |
| `board_land` | 3 | Landing a trick: all four wheels hitting at once and the deck taking the weight. |
| `board_flip` | 3 | A flip trick: the pop, the board spinning in the air and the feet catching it. |
| `board_grind_on` | 3 | Trucks landing on a rail: metal clanking onto metal. |
| `board_grind_loop` | 1 | Grinding a metal rail (loop): the trucks scraping along it, ringing. |
| `board_slide_loop` | 1 | Sliding the deck along a ledge or rail (loop): waxed wood rubbing on stone. |
| `board_powerslide` | 3 | A powerslide: the wheels skidding sideways with a rubbery screech. |
| `board_bail` | 3 | Falling off: the board shooting away, flipping and clattering to a stop. |
| `board_set_down` | 3 | Putting the board down: four wheels clacking onto the ground. |
| `board_pick_up` | 3 | Kicking the board up into the hand: the tail tapped, a spin and a slap on the palm. |
| `board_snow_loop` | 1 | A snowboard running on snow (loop): a steady soft hiss with the edge biting now and then. |
| `board_snow_turn` | 3 | A hard snowboard turn: the edge cutting in and throwing up a spray of snow. |
| `board_snow_land` | 3 | A snowboard landing a jump: a soft heavy whump and snow flying. |
| `board_scooter_loop` | 1 | A kick scooter rolling (loop): small hard wheels buzzing and the frame rattling. |
| `board_bike_coast_loop` | 1 | A bike coasting (loop): the freewheel ticking and the tyres humming. |
| `board_bike_pedal_loop` | 1 | A bike being pedalled (loop): the chain running over the teeth, pulsing with each push. |
| `board_bike_bell` | 3 | A bike bell: two bright rings. |
| `board_bike_brake` | 3 | Bike brakes: the pads squealing on the rim as it slows. |
| `board_wheel_spin` | 3 | A wheel spun by hand: the bearings whirring down to a stop. |

### Cars (`car_*`)

Engine loops carry `tags.engine` (the car export's `soundClass`) and
`tags.rpm`. Each holds a whole number of engine turns, so it joins
exactly. A game plays the loop nearest the car's revs at rate =
revs / `tags.rpm`, and fades to the next loop as the revs pass half way
between the two. `engine(k, eng, sec, rpm)` in `lib/src/sounds/car.dart`
makes any other revs, or a run through the revs, when a game wants one.

| name | takes | what |
|---|---|---|
| `car_engine_triple_900_loop` | 1 | A small three-cylinder engine at 900 rpm (loop). |
| `car_engine_triple_2500_loop` | 1 | A small three-cylinder engine at 2500 rpm (loop). |
| `car_engine_triple_4500_loop` | 1 | A small three-cylinder engine at 4500 rpm (loop). |
| `car_engine_triple_6500_loop` | 1 | A small three-cylinder engine at 6500 rpm (loop). |
| `car_engine_triple_turbo_900_loop` | 1 | A turbocharged three-cylinder engine at 900 rpm (loop). |
| `car_engine_triple_turbo_2500_loop` | 1 | A turbocharged three-cylinder engine at 2500 rpm (loop). |
| `car_engine_triple_turbo_4500_loop` | 1 | A turbocharged three-cylinder engine at 4500 rpm (loop). |
| `car_engine_triple_turbo_6500_loop` | 1 | A turbocharged three-cylinder engine at 6500 rpm (loop). |
| `car_engine_four_turbo_850_loop` | 1 | A turbocharged four-cylinder engine at 850 rpm (loop). |
| `car_engine_four_turbo_2500_loop` | 1 | A turbocharged four-cylinder engine at 2500 rpm (loop). |
| `car_engine_four_turbo_4500_loop` | 1 | A turbocharged four-cylinder engine at 4500 rpm (loop). |
| `car_engine_four_turbo_7000_loop` | 1 | A turbocharged four-cylinder engine at 7000 rpm (loop). |
| `car_engine_electric_1000_loop` | 1 | An electric motor at 1000 rpm (loop). |
| `car_engine_electric_3000_loop` | 1 | An electric motor at 3000 rpm (loop). |
| `car_engine_electric_6000_loop` | 1 | An electric motor at 6000 rpm (loop). |
| `car_engine_electric_9000_loop` | 1 | An electric motor at 9000 rpm (loop). |
| `car_engine_start` | 3 | Starting a petrol engine: the starter turning it over, the catch, and it settling to idle. |
| `car_engine_start_electric` | 2 | Switching on an electric car: a relay, and the electronics humming up, ready. |
| `car_engine_stop` | 2 | Switching a petrol engine off: it stumbles through its last turns and shudders still. |
| `car_rev_triple` | 3 | A three-cylinder engine revved: one blip of the throttle. |
| `car_rev_triple_turbo` | 3 | A turbo three-cylinder revved: the blip, with the turbo whistling up after it. |
| `car_rev_four_turbo` | 3 | A turbo four-cylinder revved hard: a rasping bark. |
| `car_turbo_spool` | 3 | A turbo spinning up: a whistle climbing as the boost builds. |
| `car_blow_off` | 3 | A turbo letting its pressure go when the throttle shuts: a sharp fluttering "pssh". |
| `car_boost` | 2 | A shot of boost: the valve snapping open, gas rushing and the engine surging on it. |
| `car_backfire` | 4 | The exhaust backfiring: one or more flat bangs out of the tailpipe. |
| `car_gear_shift` | 3 | Changing gear: the lever knocking out of one gear and into the next. |
| `car_gear_grind` | 3 | A missed gear: the teeth grating before they catch. |
| `car_handbrake` | 3 | Pulling the handbrake: the ratchet clicking up. |
| `car_indicator_loop` | 1 | The indicator (loop): the relay going tick, tock. |
| `car_reverse_beep_loop` | 1 | A van or truck backing up (loop): the warning beeper. |
| `car_lock` | 2 | Locking the car with the key fob: two chirps and the locks dropping. |
| `car_horn` | 3 | A car horn: two notes together, flat and loud. |
| `car_horn_small` | 3 | A small car or scooter horn: one thin high "meep". |
| `car_horn_truck` | 2 | A truck horn: two low notes with a lot of air behind them. |
| `car_tyre_squeal_loop` | 1 | Tyres sliding on tarmac (loop): a long howling squeal. |
| `car_tyre_chirp` | 3 | Tyres biting for a moment: a short chirp, at a gear change or a hard launch. |
| `car_skid_gravel_loop` | 1 | Sliding on gravel (loop): stones spraying and rattling under the car. |
| `car_skid_dirt_loop` | 1 | Sliding on dirt, sand or mud (loop): a soft heavy tearing with earth thrown up. |
| `car_road_loop` | 1 | Driving at speed (loop): the tyres roaring on the road and the air going past. |
| `car_rumble_strip_loop` | 1 | Running over a rumble strip or kerb (loop): a fast hard drumming through the car. |
| `car_brake_squeal` | 3 | Brakes squealing as the car stops hard. |
| `car_splash` | 3 | Driving through a puddle: water thrown out in a sheet. |
| `car_pass_by` | 3 | Another car going past fast: its note rising, then dropping as it goes away. |
| `car_bump` | 3 | A light knock: a bumper touching a wall or another car. |
| `car_crash` | 3 | A crash: metal folding, and bits of light and trim scattering. |
| `car_crash_big` | 2 | A heavy crash: a deep impact, the body crumpling, glass going and wreckage settling. |
| `car_glass` | 3 | A window or a lamp breaking: the crack and the pieces falling. |
| `car_scrape_loop` | 1 | Scraping along a wall or barrier (loop): metal dragging, grating and shrieking. |
| `car_land` | 3 | The car landing after a jump: the suspension bottoming, the body thumping and the tyres chirping. |
| `car_door_open` | 3 | Opening a car door: the handle and latch letting go. |
| `car_door_close` | 3 | Shutting a car door: a solid hollow thud and the latch. |
| `car_lid_open` | 3 | Opening the bonnet or the boot: the catch popping and the struts lifting it. |
| `car_lid_close` | 3 | Dropping the bonnet or the boot shut: a tinny slam. |
| `car_race_beep` | 1 | A start light coming on: one count of the countdown. |
| `car_race_go` | 1 | The lights going out: go! A longer, higher tone. |

### Menu sets (`ui_<set>_<event>`)

The menu sounds come in eleven sets, so each game can have its own.
Every set has the same eleven events (`move`, `confirm`, `cancel`,
`error`, `open`, `close`, `text`, `save`, `buy`, `item`, `level_up`)
and each set is made from its own source: a real chip voice from
chip_synth (played a video frame at a time through that machine's
filter, inside its real pitch range), chip_synth's analog PolySynth,
struck glass, wood, or the album's drums and record scratches
(`lib/src/album`, copied from `tool/album/lib`). In the manifest a
sound's `set` and `event` say where it belongs, `sets` describes each
set and `setEvents` lists the events. Take a whole set, or mix them.

| set | what it sounds like |
|---|---|
| `clean` | Clean and modern, Dreamcast / PS2 style: the plain `ui_move`, `ui_confirm`, `ui_cancel`, `ui_error`, `ui_open`, `ui_close`, `ui_text_type`, `ui_save`, `ui_buy`, `ui_item_get`, `ui_level_up` |
| `gameboy` | Game Boy chip: bright square bleeps and quick runs |
| `nes` | NES chip: octave jumps, a round triangle and noise |
| `c64` | Commodore 64 SID chip: buzzing chords and filter sweeps |
| `fm` | FM chip (Mega Drive style): glassy bells, electric piano, brass |
| `amiga` | Amiga Paula chip: gritty sampled organ and sliding saws |
| `snes` | SNES chip: soft plucks and strings with an echo |
| `analog` | Analog synth: warm, smooth, filtered |
| `glass` | Struck glass and small bells: clear and delicate |
| `wood` | Wood: blocks, knocks and marimba bars |
| `turntable` | Turntable and drum machine: scratches, kicks, snares, hats |

Hear them set by set: `dart run tool/demo.dart <folder> set:gameboy set:nes ...`

### Game kits (`kit_<set>_<event>`)

The rest of a small game's sounds on the same sources as the menu
sets, so a game that takes a chip's menu set can have its fights,
magic, doors, chests and monsters from the same machine. Seven kits
(`gameboy`, `nes`, `c64`, `fm`, `amiga`, `snes`, `analog`), each with
the same sixteen events, played on that machine's own tone, second
tone, bass and noise channels (the FM kit's noise is the SN76489 that
sat beside the FM chip). Each sound carries `set` and `event`, and
fits what the full sound for that event fits.

| event | what | stands beside |
|---|---|---|
| `swing` | a weapon swung | `battle_swing_medium` |
| `hit`, `hit_heavy` | a hit, a heavy hit | `battle_hit_flesh`, `battle_hit_flesh_heavy` |
| `block` | a blow blocked | `battle_block_shield` |
| `critical` | a critical hit | `battle_critical` |
| `miss` | a miss | `battle_miss` |
| `ko` | someone beaten | `battle_fall` |
| `cast` | a spell cast | `magic_cast` |
| `fire`, `ice`, `lightning` | magic landing | `magic_fire_hit`, `magic_ice_hit`, `magic_lightning_hit` |
| `heal` | healing | `magic_heal` |
| `door` | a door | `world_door_open` |
| `chest` | a chest opened | `world_chest_open` |
| `monster`, `monster_die` | a monster's cry, a monster beaten | `creature_growl`, `creature_death` |

### Designs (`<group>_<event>_<design>`)

The sounds a game plays most come in several clearly different designs,
so a game can pick the one that suits it. The plain sound of each event
is the full, layered one; beside it stand five designs, each with its
own source and character:

| design | how it sounds | made from |
|---|---|---|
| `dry` | close and short, no room | noise and small resonances |
| `heavy` | low and big, in a room | drum-machine bodies pitched down, torn noise |
| `cartoon` | zips, bonks and boings | the analog synth with long glides |
| `adlib` | hard and metallic | the AdLib FM chip and its rhythm voices |
| `mouth` | said out loud, like a beatboxer | the speech chips |

| event | sounds | plain sound |
|---|---|---|
| `sword_hit` | `battle_sword_hit_*` | `battle_slash_flesh` |
| `blunt_hit` | `battle_blunt_hit_*` | `battle_hit_blunt` |
| `guard` | `battle_guard_*` | `battle_block_shield` |
| `parry` | `battle_parry_*` | `battle_parry` |
| `footstep` | `step_footstep_*` (4 takes) | `step_concrete` |
| `door` | `world_door_*` | `world_door_open` |
| `chest` | `world_chest_*` | `world_chest_open` |
| `fire`, `ice`, `lightning`, `water`, `wind`, `earth`, `holy`, `dark`, `poison` | `magic_<element>_*` | `magic_<element>_hit` |
| `monster_hurt` | `creature_monster_hurt_*` | `creature_pain` |
| `monster_die` | `creature_monster_die_*` | `creature_death` |
| `pickup_item` | `ui_pickup_item_*` | `ui_item_get` |
| `pickup_coin` | `ui_pickup_coin_*` | `ui_coin` |
| `pickup_rare` | `ui_pickup_rare_*` | `ui_item_rare` |

A design's sound carries `set` (the design) and `event` in the
manifest, and fits what the plain sound fits. `designEvents` in the
manifest gives the plain sound of each event.

### People (`voice_<what>_<version>`)

Laughs, sighs, gasps and shouts without words, for the emotion moves
and the hurt, dodge and attack moves. The `pitch` knob makes a higher or
lower voice, `size` a bigger or smaller throat.

| version | made from |
|---|---|
| `human` | a throat: pulses through vowel shapes (3 takes) |
| `cartoon` | the analog synth, sliding and wobbling |
| `lab` | a mouth drawn as a wavetable, through the effects chain |
| `mouth` | a speech chip |
| `c64` | the SID chip |

| sounds | what | versions |
|---|---|---|
| `voice_laugh_*` | Laughing out loud | human, cartoon, lab, mouth, c64 |
| `voice_giggle_*` | A giggle behind a hand | human, cartoon, lab, mouth, c64 |
| `voice_cry_*` | Crying: a long wavering wail | human, cartoon, lab, mouth, c64 |
| `voice_sob_*` | Sobbing: catches of breath with a little voice in them | human, cartoon, lab, mouth, c64 |
| `voice_gasp_*` | A sharp breath in | human, cartoon, lab, mouth, c64 |
| `voice_sigh_*` | A long breath out | human, cartoon, lab, mouth, c64 |
| `voice_yawn_*` | A yawn: the mouth opening wide and shutting | human, cartoon, lab, mouth, c64 |
| `voice_scream_*` | A scream | human, cartoon, lab, mouth, c64 |
| `voice_grumble_*` | A low angry grumble | human, cartoon, lab, mouth, c64 |
| `voice_hum_*` | A pleased little hum | human, cartoon, lab, mouth, c64 |
| `voice_huh_*` | A puzzled "huh?" that goes up at the end | human, cartoon, lab, mouth, c64 |
| `voice_effort_*` | A short shout of effort | human, cartoon, lab, mouth, c64 |
| `voice_ugh_*` | A grunt of pain | human, cartoon, lab, mouth, c64 |
| `voice_shiver_*` | Teeth chattering and a shaky breath | human, cartoon, lab, mouth, c64 |
| `voice_munch_*` | Eating: three crunchy bites and a swallow | human, cartoon, lab, mouth, c64 |

### Things (`thing_<what>_<version>`, `step_<what>_<version>`)

What the Room Creator's objects, the items, the paintbrushes and the
extra car parts do. `real` is the thing itself; the others come from the
analog synth (`cartoon`), the wavetable synth and effects chain (`lab`),
the AdLib chip (`adlib`), a speech chip (`mouth`) or an old sound chip.

| sounds | what | versions |
|---|---|---|
| `thing_phone_ring_*` | A telephone ringing: a bell with two hammers | real, lab, cartoon, adlib, mouth |
| `thing_pager_*` | A pager going off: three thin beeps, twice | real, lab, mouth, gameboy |
| `thing_camera_*` | A camera: the shutter, then the film winding on | real, lab, cartoon, mouth |
| `thing_computer_start_*` | An old computer waking up: a beep, the fan and the drive chattering | real, lab, adlib, mouth |
| `thing_keyboard_*` | Typing on a keyboard | real, mouth |
| `thing_copier_*` | A copier: the lamp bar sweeping across and a sheet sliding out | real, lab, cartoon, mouth |
| `thing_floppy_*` | A disk drive reading: the head stepping over the tracks | real, lab, mouth, c64 |
| `thing_radio_tune_*` | Turning a radio's dial: whistles and hiss between stations | real, lab, cartoon, mouth |
| `thing_meter_*` | A test bench instrument switched on: a relay and a tone settling | real, lab, adlib, gameboy |
| `thing_needle_drop_*` | A needle set down on a record: a thump and the crackle of the groove | real, lab, mouth, turntable |
| `thing_clock_tick_*_loop` | A wall clock ticking (loop) | real, nes |
| `thing_shrine_bell_*` | A small bell at a shrine, struck once | real, lab, cartoon, adlib, mouth |
| `thing_shut_*` | A big heavy door shut: the slam and the echo of the hall | real, lab, cartoon, adlib, mouth, nes |
| `thing_locked_*` | A lock that will not give: the handle tried and a chain rattling | real, lab, cartoon, adlib, mouth, gameboy |
| `thing_unlock_*` | An old heavy lock: the key turned, the tumblers and the bolt drawn | real, lab, cartoon, adlib, mouth, gameboy |
| `thing_knock_*` | An iron ring knocked on a big door | real, lab, cartoon, adlib, mouth, nes |
| `thing_lid_*` | A chest's heavy lid let fall and its hasp clapping over | real, cartoon, adlib, mouth, gameboy |
| `thing_page_*` | A thick old page turned over | real, lab, cartoon, mouth, snes |
| `thing_microwave_*` | A microwave finishing: the hum stops and a bell dings | real, lab, adlib, mouth |
| `thing_kettle_*` | A kettle coming to the boil and whistling | real, lab, cartoon, mouth |
| `thing_tap_*_loop` | A tap running into a basin (loop) | real, snes |
| `thing_shower_*_loop` | A shower running (loop) | real, gameboy |
| `thing_toilet_*` | A toilet flushing: the rush, the gurgle and the tank refilling | real, cartoon, mouth |
| `thing_washer_*_loop` | A washing machine turning: the motor, the drum and the clothes falling round (loop) | real, c64 |
| `thing_fan_*_loop` | A desk fan (loop) | real, nes |
| `thing_water_cooler_*` | A water cooler: a cup filled and a big bubble going up the bottle | real, cartoon, mouth |
| `thing_frying_*` | Food hitting a hot pan and sizzling | real, mouth, snes |
| `thing_can_open_*` | A can opened: the crack of the tab and the fizz | real, adlib, mouth, nes |
| `thing_cork_*` | A cork pulled out of a bottle | real, lab, cartoon, mouth |
| `thing_pour_*` | A drink poured into a glass: the note rises as it fills | real, cartoon, mouth |
| `thing_bite_*` | A bite out of something crisp | real, mouth, gameboy |
| `thing_wrapper_*` | A wrapper or a packet crinkled | real, mouth, snes |
| `thing_lighter_*` | A lighter: the wheel, the spark and the flame catching | real, mouth, c64 |
| `thing_bounce_*` | A rubber ball bouncing to a stop | real, lab, cartoon, mouth |
| `thing_marble_*` | A glass marble dropped and rolling away | real, lab, adlib, mouth |
| `thing_orb_glow_*` | A magic orb waking up: a soft shimmer | real, lab, snes, gameboy |
| `thing_mushroom_*` | A mushroom picked: a rubbery squeak and a soft pop | real, lab, cartoon, mouth |
| `thing_window_open_*` | A sash window pushed up | real, cartoon, mouth |
| `thing_window_close_*` | A window pulled shut and latched | real, cartoon, mouth |
| `thing_curtain_*` | Curtains drawn along a rail | real, mouth, snes |
| `thing_hammer_*` | A hammer on a nail | real, lab, adlib, mouth |
| `thing_ratchet_*` | A ratchet turning a bolt | real, mouth, nes |
| `thing_impact_wrench_*` | An impact wrench doing up a wheel nut | real, mouth, c64 |
| `thing_compressor_*_loop` | An air compressor chugging (loop) | real, fm |
| `thing_press_*` | A hydraulic press: the pump, the squeeze and the slam | real, lab, adlib, mouth |
| `thing_conveyor_*_loop` | A conveyor belt: rollers and a droning motor (loop) | real, fm |
| `thing_valve_*` | A stiff valve wheel turned and steam let go | real, lab, cartoon, mouth |
| `thing_steam_*_loop` | Steam escaping under pressure (loop) | real, gameboy |
| `thing_arc_*_loop` | Electricity arcing: a buzz that spits (loop) | real, lab, c64 |
| `thing_crane_*_loop` | A heavy electric motor under load: a crane, a winch or a big shutter (loop) | real, lab, c64 |
| `thing_puck_*` | An air hockey puck hit and coming off the rail | real, lab, cartoon, mouth |
| `thing_capsule_*` | A capsule machine: the crank, then a capsule dropping | real, lab, adlib, mouth |
| `thing_bumper_hit_*` | Bumper cars knocking together: rubber, a rattle and the frame | real, cartoon, mouth |
| `thing_bumper_*_loop` | A bumper car driving: the motor and the pole buzzing on the ceiling (loop) | real, c64 |
| `thing_ride_*_loop` | A small fairground ride turning: gears, a hum and a rattle (loop) | real, nes |
| `thing_track_*_loop` | Little train cars running over track joints (loop) | real, lab, gameboy |
| `thing_bin_lid_*` | A metal bin and its lid | real, adlib, mouth |
| `thing_clang_*` | A metal post, fence or barrier hit | real, lab, adlib, mouth |
| `thing_cone_*` | A traffic cone knocked flying: hollow plastic tumbling | real, cartoon, mouth |
| `thing_tyre_thud_*` | A stack of tyres hit: a deep rubber thud and a wobble | real, cartoon, mouth |
| `thing_wood_smash_*` | Planks smashed through: the crack, splinters and boards falling | real, mouth, snes |
| `thing_leaves_*` | Pushing through leaves or tall grass | real, mouth, gameboy |
| `thing_crystal_*` | Crystals touched: clear, long and a little out of tune | real, lab, adlib, snes |
| `thing_fountain_*_loop` | A fountain playing into its pool (loop) | real, snes |
| `thing_flag_*_loop` | A flag or an awning flapping in the wind (loop) | real, nes |
| `thing_brush_stroke_*` | A wet brush drawn across paper | real, lab, cartoon, adlib, mouth |
| `thing_brush_flick_*` | Paint flicked off a brush: the whip of it and drops landing | real, lab, cartoon, mouth |
| `thing_brush_slam_*` | A huge loaded brush slammed down: a wet slap and paint going everywhere | real, lab, cartoon, adlib, mouth |
| `thing_siren_*_loop` | A patrol or ambulance siren, up and down (loop) | real, lab, nes |
| `thing_air_horn_*` | Air horns on the roof: a chord of brass trumpets | real, lab, adlib, mouth |
| `thing_small_motor_*` | A small electric motor moving something and stopping: a window, a pop-up lamp, a mirror | real, lab, cartoon, mouth |
| `thing_fabric_top_*` | A folding roof or a tarp unfastened and thrown back | real, cartoon, mouth |
| `thing_spray_*_loop` | Water thrown up by tyres (loop) | real, snes |
| `step_ice_*` | A step on ice: a hard tap, a skid and a tiny crack | real, gameboy |
| `step_slush_*` | A step in slush: wet, with a crunch under it | real, mouth |

### Junkyard machine monsters (`scrap_<what>_<version>`)

Monsters built from car parts and scrap. The versions of one thing are
made in different ways, so each monster can have its own. `event` is the
what, `version` the version; the levels are in `scrapLevel`
(`lib/src/loudness.dart`). Heavier or lighter machine: the `size` knob.

| name | takes | what |
|---|---|---|
| `scrap_creak_hinge` | 3 | Metal panels creaking and flexing as a scrap monster moves: a dry door hinge turning. |
| `scrap_creak_sheet` | 2 | Metal panels creaking and flexing as a scrap monster moves: a big thin panel bending: its note bows down and back. |
| `scrap_creak_groan` | 2 | Metal panels creaking and flexing as a scrap monster moves: a rusted frame taking the weight: a long low groan. |
| `scrap_creak_ticking` | 3 | Metal panels creaking and flexing as a scrap monster moves: panels clicking past each other, tin popping in and out. |
| `scrap_creak_bowed` | 1 | Metal panels creaking and flexing as a scrap monster moves: a wavetable of metal overtones sliding, like a bowed saw blade. |
| `scrap_step_big_plate` | 3 | A heavy scrap monster's footstep (an ape of car parts): steel plate slapped down flat. |
| `scrap_step_big_engine_block` | 3 | A heavy scrap monster's footstep (an ape of car parts): solid cast iron: a dead heavy knock and loose parts shaking on it. |
| `scrap_step_big_tyre` | 3 | A heavy scrap monster's footstep (an ape of car parts): a foot shod in tyres: rubber thud, gravel, a squeak of tread. |
| `scrap_step_big_girder` | 2 | A heavy scrap monster's footstep (an ape of car parts): a long steel beam set down: it rings right up the leg. |
| `scrap_step_small_tin` | 4 | A light scrap monster's footstep (a dog of car parts): tin cans for paws: a light hollow tap. |
| `scrap_step_small_spring` | 3 | A light scrap monster's footstep (a dog of car parts): spring legs: a tap and a small twang as it lifts. |
| `scrap_step_small_claws` | 3 | A light scrap monster's footstep (a dog of car parts): bolt-ends for claws: three quick clicks and a scratch. |
| `scrap_step_small_hubcap` | 3 | A light scrap monster's footstep (a dog of car parts): hubcaps for feet: a dish set down with a quick wobble. |
| `scrap_growl_idle` | 2 | A machine monster growling low: a big worn engine idling rough, then leaning on it. |
| `scrap_growl_gearbox` | 2 | A machine monster growling low: dry gears grinding against each other. |
| `scrap_growl_fm` | 1 | A machine monster growling low: AdLib brass held far too low, so it snarls. |
| `scrap_growl_motor` | 1 | A machine monster growling low: a wavetable motor straining in its casing. |
| `scrap_roar_revs` | 2 | A machine monster roaring: the engine flung wide open, metal shaking with it. |
| `scrap_roar_horns` | 1 | A machine monster roaring: car horns jammed on, bending down, with the engine under them. |
| `scrap_roar_mower` | 2 | A machine monster roaring: a small two-stroke screaming: the little one's roar. |
| `scrap_roar_steel` | 1 | A machine monster roaring: sheet steel torn open: a shriek over a deep body. |
| `scrap_roar_c64` | 1 | A machine monster roaring: a Commodore 64 sync roar. |
| `scrap_engine_dies_cough` | 2 | A machine monster's engine coughing and dying: it catches, coughs three times, and shudders still. |
| `scrap_engine_dies_backfire` | 1 | A machine monster's engine coughing and dying: it races, backfires twice and drops dead. |
| `scrap_engine_dies_steam` | 1 | A machine monster's engine coughing and dying: the pressure goes: a hiss sinking under a slowing knock. |
| `scrap_engine_dies_power_down` | 1 | A machine monster's engine coughing and dying: a wavetable motor running down until it can't turn. |
| `scrap_jaw_bonnet` | 2 | A jaw of metal snapping shut: a bonnet slammed on its catch. |
| `scrap_jaw_trap` | 2 | A jaw of metal snapping shut: a spring trap: the twang, then teeth meeting. |
| `scrap_jaw_press` | 2 | A jaw of metal snapping shut: a crusher's jaw: air, a crunch of tin and a dead stop. |
| `scrap_jaw_shears` | 2 | A jaw of metal snapping shut: two blades scissoring shut: a rising scrape and a snick. |
| `scrap_panel_hit_door` | 3 | A body panel hit: a car door punched: a dull boom with the window rattling in it. |
| `scrap_panel_hit_bonnet` | 3 | A body panel hit: a wide thin panel: it booms, buckles and pops back. |
| `scrap_panel_hit_barrel` | 3 | A body panel hit: an oil drum: hollow and round. |
| `scrap_panel_hit_dent` | 3 | A body panel hit: a soft crunch: the panel gives and stays bent. |
| `scrap_bolt_ping` | 3 | A bolt letting go: it shears with a ping that hangs in the air. |
| `scrap_bolt_skitter` | 3 | A bolt letting go: it drops and skips away across the ground. |
| `scrap_bolt_ricochet` | 2 | A bolt letting go: it flies off past your ear, whining down. |
| `scrap_bolt_rivets` | 2 | A bolt letting go: a row of rivets popping one after another. |
| `scrap_door_drop_flat` | 2 | A car door dropping off: it lands flat: one great slap and the handle rattling. |
| `scrap_door_drop_corner` | 2 | A car door dropping off: it lands on a corner, stands a moment and falls over. |
| `scrap_door_drop_window` | 2 | A car door dropping off: it lands and its window goes. |
| `scrap_bumper_drop_chrome` | 2 | A bumper falling off and clattering: an old steel one: it rings end to end as each end lands. |
| `scrap_bumper_drop_plastic` | 2 | A bumper falling off and clattering: a plastic one: dull slaps, flapping flat. |
| `scrap_bumper_drop_dragged` | 1 | A bumper falling off and clattering: one end still on, it scrapes along and lets go. |
| `scrap_tyre_drop_bounce` | 2 | A tyre coming off, bouncing and rolling to a stop: bouncing high, then rolling off and flopping over. |
| `scrap_tyre_drop_wheel` | 2 | A tyre coming off, bouncing and rolling to a stop: a whole wheel with its steel rim: heavy, ringing, few bounces. |
| `scrap_tyre_drop_wobble` | 1 | A tyre coming off, bouncing and rolling to a stop: a bare tyre wobbling round on its side until it lies flat. |
| `scrap_hubcap_chrome` | 2 | A hubcap spinning down on the ground: a bright steel one, faster and faster, then still. |
| `scrap_hubcap_tin` | 2 | A hubcap spinning down on the ground: a thin cheap one: tinny and quick. |
| `scrap_hubcap_heavy` | 1 | A hubcap spinning down on the ground: a lorry's: slow, deep, a long time settling. |
| `scrap_hubcap_rolling` | 1 | A hubcap spinning down on the ground: it rolls away on its edge first, hits a stone and falls. |
| `scrap_lamp_break_headlamp` | 2 | A glass lamp breaking: thick glass: a crack, a pop and heavy pieces. |
| `scrap_lamp_break_bulb` | 2 | A glass lamp breaking: a bulb: a tiny vacuum pop and thin dust of glass. |
| `scrap_lamp_break_spark` | 2 | A glass lamp breaking: it breaks still lit: glass, then the wires spitting. |
| `scrap_spring_coil` | 2 | A spring letting go: a suspension coil: a deep wobbling boing. |
| `scrap_spring_seat` | 2 | A spring letting go: a seat spring: small, bright, jittering. |
| `scrap_spring_reverb` | 1 | A spring letting go: a long thin spring shaken: the zap runs up and down it. |
| `scrap_spring_cartoon` | 1 | A spring letting go: a chip's boing, silly on purpose. |
| `scrap_chain_shaken` | 3 | A chain rattling: shaken hard: a quick bright jangle. |
| `scrap_chain_dropped` | 2 | A chain rattling: running out over an edge and piling up. |
| `scrap_chain_heavy` | 2 | A chain rattling: a tow chain swinging: big slow links and its hook knocking. |
| `scrap_dog_bark_cough` | 3 | The junkyard dog barking: its engine coughing once, hard. |
| `scrap_dog_bark_horn` | 3 | The junkyard dog barking: a small car horn cut short: "bap!". |
| `scrap_dog_bark_backfire` | 2 | The junkyard dog barking: a bang out of its exhaust tail, ringing down the pipe. |
| `scrap_dog_bark_yap` | 2 | The junkyard dog barking: two quick high yaps off a mower's engine. |
| `scrap_dog_bark_c64` | 1 | The junkyard dog barking: a Commodore 64 woof. |
| `scrap_dog_growl_idle` | 2 | The junkyard dog growling low: a small engine idling so rough it nearly stalls. |
| `scrap_dog_growl_exhaust` | 2 | The junkyard dog growling low: a loose exhaust pipe buzzing against its bracket. |
| `scrap_dog_howl_revs` | 2 | The junkyard dog howling: its engine wound up and held, then let fall. |
| `scrap_dog_howl_siren` | 2 | The junkyard dog howling: an old hand-cranked siren winding up and running down. |
| `scrap_dog_howl_pipe` | 1 | The junkyard dog howling: wind drawn through its exhaust tail: hollow and lonely. |
| `scrap_dog_howl_saw` | 1 | The junkyard dog howling: a wavetable of metal overtones bending up and away. |
| `scrap_dog_run_spring` | 4 | The junkyard dog's paw at a run on concrete: spring legs landing hard and throwing it on. |
| `scrap_dog_run_claws` | 4 | The junkyard dog's paw at a run on concrete: bolt-ends digging in and flicking grit. |
| `scrap_dog_run_tyre` | 4 | The junkyard dog's paw at a run on concrete: pads cut from tyre: a quick thud and a scuff. |
| `scrap_snake_hiss_valve` | 2 | The scrap snake hissing: air let out of a tyre by its valve: a thin hard jet. |
| `scrap_snake_hiss_puncture` | 2 | The scrap snake hissing: a slit in the rubber: it flaps as the air rushes out. |
| `scrap_snake_hiss_brakes` | 2 | The scrap snake hissing: a lorry's air brakes: a burst, then a long spit. |
| `scrap_snake_hiss_nes` | 1 | The scrap snake hissing: an NES noise hiss. |
| `scrap_snake_rattle_can` | 2 | The scrap snake shaking its rattle: nuts shaken in a tin can. |
| `scrap_snake_rattle_spray` | 2 | The scrap snake shaking its rattle: the ball in a spray can: one hard bead, side to side. |
| `scrap_snake_rattle_bolts` | 2 | The scrap snake shaking its rattle: big bolts in an oil can: slower, deeper. |
| `scrap_snake_rattle_keys` | 2 | The scrap snake shaking its rattle: loose washers on a rod, fast as a real rattlesnake. |
| `scrap_snake_strike_whip` | 2 | The scrap snake striking: the body whips out and tin jaws clap shut. |
| `scrap_snake_strike_chain` | 2 | The scrap snake striking: its chain pulled dead tight, then the bite. |
| `scrap_snake_strike_air` | 2 | The scrap snake striking: a shot of air throws it, rubber slaps home. |
| `scrap_snake_strike_spring` | 2 | The scrap snake striking: a coil lets go and fangs of bolt meet. |
| `scrap_snake_slither_rubber_loop` | 1 | The scrap snake sliding along (loop): tyre after tyre dragged over concrete. |
| `scrap_snake_slither_chain_loop` | 1 | The scrap snake sliding along (loop): the chain through its middle, link by link over the ground. |
| `scrap_snake_slither_plates_loop` | 1 | The scrap snake sliding along (loop): belly plates of number-plate tin ticking down one after another. |
| `scrap_collapse_small_dog` | 2 | A small scrap monster falling to pieces: light tin parts: a clatter, a spring and a hubcap spinning down. |
| `scrap_collapse_middle_machine` | 2 | A middle-sized scrap monster falling to pieces: the engine coughs out, a door and a bumper go, a wheel rolls away. |
| `scrap_collapse_big_giant` | 2 | A huge scrap monster falling to pieces: a groan through the whole frame, then tons of it coming down in waves. |

## What fits our creators (`creator_sounds.json`)

For every id our creators make (moves, monster clips, effects, weapons,
items, room objects, doors, grounds, dungeons, rides, cars and their
parts): the sounds that suit it, by moment, several for each. The game
chooses; the file never does. What makes no sound of its own is listed
under `silent` with the reason, so nothing is simply forgotten.

| file | what |
|---|---|
| `lib/src/creator_table.dart` | the rules: a selector of ids, and moment to sounds |
| `lib/src/creator_lists.g.dart` | a copy of the creators' real lists, with the moments their clips already mark |
| `tool/creator_check` | a small Flutter package that reads the lists from the creators themselves |

When a creator gains or loses something, `flutter test` in
`tool/creator_check` fails and names it. `WRITE=1 flutter test` there
takes a new copy; `dart test` here then names the ids that still need
sounds (or a reason to be silent).
