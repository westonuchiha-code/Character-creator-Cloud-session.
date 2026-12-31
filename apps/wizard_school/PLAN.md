# Late for Class: a demo

**Three levels (Duke, worked out with the owner, 2026-12-30). This replaces the yard; the yard's code and file stay.** The owner:
"Why don't we do three levels. We can do like a classic anime beginning cutscene it'll be an anime girl she wakes up out of bed ... her hair is messy and the clock reads that she's going to be late for class so she does the classic anime thing where she gets on all her clothes and a little montage and then she toast some bread and puts it in her mouth and runs starts running to school so the first level is you as an anime girl with a piece of toast in her mouth running to school. We can add an extra little feature that if you get to the entire level without being damaged she keeps the toast in her mouth the whole time and you get bonus, but if she gets hit once she drops the toast. So she's running to school so she'll be running through yards running around corners running down streets running down alleyways".
"I would just focus on adding a few obstacles and then really polish them."
- Later: level 2 (front of the school to the classroom), level 3 (out of the classroom window, over the rooftops to her part-time job), the cutscene.
- **Built: the first stretch of level 1**, free running, not on rails: her door, the yard, a street with traffic, an alley.
- **Built: the way through the rest of level 1, nothing in it yet:** backyards with fences to hop, two ways out to the busy street, the school gate at its end. The owner: "Yeah that sounds right for Level 1". Next: traffic on the busy street; what is in the yards is the owner's to say.
  - Rules (`lib/src/sim/street_run.dart`): 75 s; health 100; the first knock drops the toast; points are seconds left, coins, a tenth of her health and 20 for the toast.
  - Dogs (20 health) keep the first alley: bark, growl, bite; a jump in time dodges a bite. A running jump clear over their heads takes her through (`DogPack.tall`; about 2 m of the run-up to jump in); as quick as the way by the cat, with fewer coins. Cat (15): meows on the garage roof, crouches, leaps where she will be; stop or turn and it misses. Cars (35): one starts up and honks before it comes out of its drive; the rest go round the block, honk and brake. The man with two monitors (20): both go down; dodged, he goes on his way.
  - `lib/src/sim/traffic.dart`, `street_life.dart`, `tumble.dart` know of no drawing; `street_story.dart` says where everything is.
- **How it feels, gone over (the owner, 2026-12-30: "start Fable on the running, hits, camera and jump"):** all of it is `Tuning.late` in `lib/src/feel/tuning.dart`; `Tuning()` is still what there was before, and the yard still plays on it.
  - Running: off the mark to 5.0 m/s as before, then up to a 7.2 m/s sprint over 1.6 s of steady running (it was a flat 5.5). A square turn costs about half the build-up, a turn right round all of it, a wide curve none. The view widens by 9 degrees and the camera drops 0.6 m further back with her speed. Her run is the creators' one run, played so that her feet keep to the ground.
  - Knocks: every hit knocks her down, the same fall for all (the owner, 2026-12-30: getting hit has to cost time). Down 1.5 s, not 2.55 as at first; about 2 s lost in all, and she gets up facing the way she was going. Health and toast cost what they did. (`Hero.stumble` is still there, unused in the street.)
  - Camera: it eases round behind where she runs (1.5 rad/s at most, none running at it or away from it), stops dead at the player's touch and waits 1.2 s after it. A corner about to come between them brings it in ahead of time.
  - Jump: 1.45 m up and 0.62 s in the air (it was 1.9 m and 1.0 s); the fences are 1.13 m. A soft round shadow lies on the ground under her (`lib/src/scene/shadow_view.dart`).
  - Tests: `test/feel_test.dart`, and in `test/street_test.dart`. The test player and the films play with the left stick and jump only.
  - Flat out she is now past the drive before the car is out of it; only one who dawdles is hit.
- **Missing in the creators for it:** a sprint (a faster run with a longer stride), a stumble in a run, a jump over a fence (a hurdle or a vault), a way to get up quickly from the back.
- **Stand-ins until they are in main:** both falls (Eddie: the man's carrying and falling, hers), 
- **The toast** is the Item Creator's slice (`food`, `toast.plain`) on her `mouth` node, its icon `item_toast`.
- **Looks (the owner's polish list, 2026-12-31):** walls two fifths of the way to white (`_soft` in `morning_street.dart`), doors, awnings and roofs at full strength; the pavement up to the shops; plain `grass`; patios behind the houses, joined to the ways in and out; coins swing before the camera and are lit evenly. `tool/look_test.dart` takes the same nine stills each time, for a before and after.
  - Missing or at fault in the Room Creator: a back door for a house; a house's own `paving` comes out wavy beside a bending street; past the edge of an area the land is one flat green.
- **The school** behind the gate is the Room Creator's Japanese school whole (`BuildingType.school`), its front doors open. The level ends inside, by any of its three pairs of doors (`SchoolDoors` in `street_story.dart`, from the file's own door points); the camera waits outside and sees her in.
- **Touch controls (the owner, 2026-12-30: "The touch controls, make them like a real controller"):** two fixed sticks, four buttons in a diamond, Start at the top; what does nothing just now is dimmed and keeps its place.

---

# The yard (kept)

**What it is (Duke's pitch, the owner said yes, 2026-12-30):** "You're a student and the bell is about to ring. You start at the school gate and have two minutes to get across the yard to the classroom door. You run, jump the moving platforms over the moat, climb the ledges, shove a crate into place to reach a high spot, and smash other crates for coins. If you fall in, you climb out and lose time. There's a safe, slow way and a risky shortcut. When you reach the door, you get a grade for your time and coins, from A down to detention. Then you try again to beat it."
The owner: "let's stop calling them games okay they're demos"; "I don't want to completely drop anything we've already done".
**Not in it, not to be built:** bus, hall, class, spell game, spider, slimes, shop, saving, story. What exists of them stays (`lib/src/sim/spell_ring.dart`), and the older plan is kept below for a later demo.

**Built 2026-12-30, plays from gate to grade:**
- Clock (`lib/src/sim/bell_run.dart`): two minutes from her first step; stands still while someone talks; beeps for the last ten seconds; then the bell. The door stays open 30 s more, for a D; after that, detention.
- Look: the clean look (full resolution, smooth textures), the owner's word after playing it, 2026-12-30.
- The level's layout is being settled by the owner with Duke; nothing is built until it is agreed, and then a picture or GIF at every step.
- Grade: seconds left + 2 for each coin. A from 115, B from 75, C for any arrival before the bell. 40 coins' worth in all.
- Played by the test player (`test/run_test.dart`, times on the clock): long way without a mistake 47 s, 106 points, B; the short way without a mistake 20 s, 119 points, A; slowly, stopping to look, 1:43, 50 points, C. A fall from the short way costs the whole climb again.
- The short way: three small stones behind the tower, two of them falling after 0.8 s. The high ledge by the gate is 4.2 m: only from the crate pushed before it (a disc and two coins).
- Windows: pause (go on, start again) and the grade; by touch, mouse, keys or controller. "Start again" puts everything back without loading.
- `tool/video_test.dart` records a run, `tool/export/bin/gif.dart` makes the GIF.
**Easy to lift out for other demos:** walking and climbing (`sim/hero.dart`, `solids.dart`, `moving.dart`, `workings.dart`), camera (`game/chase_camera.dart`), talking (`sim/talk.dart`). None of them knows of the clock.
**Left:** the push, then the phone build.

---

# The older, bigger plan (kept for a later demo)

**Status, 2026-12-29: redone in full 3D from the owner's screenshots; waiting for the owner's yes. No game code before it.** Picture: `player_view.png` (what the player sees, PS1 look; drawn by `tool/route_picture/test/player_view_test.dart`). `route.png` is the first, side-on picture, kept as concept art.
**The owner on the new picture (2026-12-29, verbatim):** "The bus looks all right and the environments aren't horrible but I think you could put a little more effort into them was that Fable or was that opus?" It was Opus; Fable then redid the hall, yard, class and cellar in the picture (the only Fable use so far). Waiting for the owner's look at it.
**The owner on the first picture (2026-12-29, verbatim):** "Not really I mean this isn't bad I wouldn't get rid of any of this if you built any of this already these are cool concept images and I wouldn't throw them away or anything I do think that in the future we could build a game like this it reminds me of Kirby 64 the Crystal Shards the sort of like 2.5 D side scroller and I think that's cool but it's not what we're going for. I'm going to throw up some screenshots of the Harry Potter game for the PS1 which is the basic sort of gameplay and aesthetic I think we're trying to go for cuz it's so simplistic. But it's a 3D platformer like a full 3d just let me let me send the screenshots real quick"
So: full 3D, seen from behind the girl, simple like the PS1 game. Pictures are drawn from the player's own view, never from the side. A side-on game like the first picture is an idea for later. The screenshots stay out of git.

**RULE ONE OF THIS GAME (owner, 2026-12-29, verbatim):** "if you're not using it then this experiment of creating this demo from it is pointless the whole point of building this demo is to test out the versatility and expand the Character Creator tool"; "if you needed a coin even if you didn't know that the character creation tool created coins it should have been something that you asked duke about ... you shouldn't be creating stuff you should only be using the Creator and if you need stuff that the Creator can't do you need to be asking Duke to see if it will add it to the Creator"; "See that's this kind of stuff we need to avoid right because we literally have a coin Creator in the Character Creator".
So, for EVERYTHING seen or heard (models, items, coins, bars, buttons, numbers, fonts, effects, sounds), pictures and sketches included: (1) look in `WHAT_WE_HAVE.md` and the manual; (2) not there: ask Duke whether it exists or can be added; (3) wait, or use a real creator piece as a stand-in. Never draw, model or fake anything here.
**Agents too (owner to Duke, same day):** "same with the Fable agents that they deploy those agents need to be aware of all the things that the Character Creator does because if it's responsible for creating any aspect of a game it needs to be aware of all of the options that it has available otherwise this whole entire demo experiment is pointless." So every agent prompt here carries these words plus `WHAT_WE_HAVE.md` and `CREATOR_LISTS.md` (and Duke's complete list once it comes).
**The owner on the better rooms:** "these look a lot better I don't like the yellow orbs whatever they are" (hand-drawn coins). **Then:** "we really need to stop back up and reassess what we're doing". So the picture is on hold; the creators are studied first.

**No asking for each asset (owner, 2026-12-29, verbatim):** "You don't need to ask me to do stuff like that you're making a game if you need to make a character you can make it a character". So characters, items, rooms and other pieces the game needs are made in the creators without asking first; pictures of them still go to the owner.

**The people (made 2026-12-29; `characters/*.character.json`, picture `people.png`, made in `tool/route_picture/lib/people.dart`):**
- **The girl:** wizard's hat, lilac side braid, teal school jacket, shirt and tie, plaid pleated skirt over tights, high-tops, backpack (it is her back the player sees), a big pen wand with a glowing glass globe. No name yet.
- **The summoning teacher:** the ready-made Malt's face with long white hair, a hatter's hat, swirl glasses, a plum coat and a skull wand. The owner on the ready-made cast: "I don't know if the ready-made cast has anybody that would work as a teacher but you can judge it I guess". The elders' faces are good, their clothes are not a wizard school's.
- Pupils: the ready-made cast ("We also have tons of premade characters if you need them"), dressed for school.
- **Fault for Duke:** from behind, a see-through gap shows between the Wizard's hat's brim and the hair (side braid; seen in run and jumpBig).

**The reassessment (after studying the creators):**
- In the picture, rooms, props, people and monsters were already the creators' own. Drawn by hand: coins, health tank, counter, buttons (now replaced by the creators' own) and the spell ring with its spark (still hand-drawn, not to be used in the game; asked of Duke). The talking scene's black bars are the screen left empty; its words go in Game UI's window with a name tag and the speaker's portrait.
- The heroine is Juno off the shelf. She gets made in the Character Creator as a pupil: wizard's hat, tie, button shirt, pleated skirt, crew socks, her own colours, a vape wand built in the Weapon Creator.
- Rooms start from ready-made ones where one is close (Palace hall, The great hall, Moss Ruin for the cellar), and the yard's jumps use the dungeon workings.
- Every piece of the game begins with a list: what it needs, which creator makes it, what is missing. The missing go to Duke before anything is built.

A small PS1-style 3D platformer that tests the creators. Same kind of goals and pacing as the 2001 PS1 wizard-school game; our own names, places, people, spells, story and layouts.

**Fable (owner, 2026-12-29 19:26 UTC, verbatim):** "you have permission to use fable for building this mostly just try to use it for art stuff or things Opus isn't really as good at or things that are complicated or if you just want to start things off with a really good foundation you can use Fable to do that try not to overuse it". By the owner's 12-hour rule it runs out 2026-12-30 07:26 UTC; ask again after.

## What the owner's screenshots and clips show (13 sent 2026-12-29; studied, not in git)
- **Camera:** close behind him, a little above his head, wide view. He is small to middling on screen, near the centre. It swings round for a new part.
- **Places:** simple boxes. Flat walls with a painted stone texture, one arch or window repeated, a carpet, a few big things. Strong colour from light: warm torches, cold blue windows. An outdoor yard is four high walls, grass and a blue sky.
- **Jumping:** a line of big plain stone blocks over grass, up to a doorway; you can see the next one and the end from each. A bar at the bottom shows progress while he follows something that flies ahead.
- **On screen:** one health picture top left, a sweets counter that shows when it changes, big plain numbers.
- **Talking:** black bars top and bottom, one or two lines in the lower bar, a camera set close behind one speaker. A teacher gives points and the count goes up on screen.
- **Casting:** a big bright star flies from the wand; things it can move glow. Small beasts leave a burning trail to walk round.
- **Chase:** he runs towards the camera down a long corridor with a giant behind him, picking up sweets, things thrown past him.
- **Flying:** through big glowing rings.
- Two shots look like a later, sharper version (the stairs with the paintings; the floor that drops with a chest on it); one is a 3D scan with props, one a block-built stadium. Used for ideas, not for the look.
Ideas for later pieces, not in this one: the chase, the flying rings, the floor that drops.

## The route (aim: about 12 minutes)
| # | Place | What the player does | From our creators |
|---|---|---|---|
| 1 | **The bus** (1.5 min) | A tiny kei van stops; inside it is huge. Walk, jump, talk to a friend, pick up the first coins | Car Creator: Kei Van. Room Creator: one long room, sofas, lamps, shelves. Faces with lip-sync mouths |
| 2 | **The hall** (2 min) | Cut scene with the head teacher; look round, open a chest, follow the friend | Room: stone walls, checker floor, dais, throne, banners. Item Creator: chest, coins |
| 3 | **The yard** (4 min) | The way to class: a walled yard under the sky. Stone blocks to hop, platforms that move, tiles that fall, a block pushed onto a plate that opens the way, ledges to climb. A fall puts you back at the last safe ledge | Room, Dungeon workings: push block, platform, crumbling tile, plate. Moves: `jumpBig`, `fall`, `land`, `ledgeGrab`, `ledgeClimbUp`, `push` |
| 4 | **The summoning class** (2 min) | The spell game, then the spider appears and is yours | Wand (Weapon Creator), `vapeSummonGround`, the `summon_fog` and `summon_rise` effects, warp plate as the circle. Monster Creator: spider |
| 5 | **The first fight** (2.5 min) | Three slimes. You cast, dodge, and send the spider in; win and the gate opens | `vapeCast`, hit effects; slime and spider battle moves; portcullis |

**The spell game:** a ring of buttons, a spark going round it; press each button as the spark passes. Three rounds, each faster and with more buttons. A miss restarts that round only. Works with a controller, keys or four big touch buttons.
**On screen:** a wand tank for health and a coin count, top left. Nothing else.
**Feel (my choices, to be tuned by play):** a jump button (the PS1 game jumped by itself, which reviewers disliked), kind ledges, a camera close behind that only turns when the player turns it (right stick, or a drag on the right half of the screen). It moves, rises and pulls in by itself, but never turns by itself: the owner's rule from Rat Quest. Talking scenes set their own angle.
**Collected:** coins everywhere; a few rare holographic milk-cap discs hidden, one set to complete.
**Sound:** no sound effects (the owner, 2026-12-30: "I hate all the sound effects in this stupid running game please take them out"); music from our synth (it has strings, brass and choir). Talk is text first; the owner's voice lines can go in later.
**The girl:** a normal small-to-middle body. The Mini (child) frame is for background characters only, so classmates can use it but she can't. The people in the picture are stand-ins.

## Missing or hard to use (for the creators, through Duke)
1. **Drops and deep water indoors.** An indoor floor is flat, a ledge is at most 4 m and there are at most 4 in a room. The course needs pits, or many more ledges. (The blue water in the first picture is painted in.)
2. **More platforms.** There is one, 1 x 1 m. Wanted: 2 x 2 m, a long 1 x 3 m, a round one, a turning one, in the same finishes.
3. **Classroom pieces.** No blackboard, teacher's lectern or old school desk; the picture uses office desks.
4. **Bus inside pieces.** No driver's place with a wheel, bus seats, grab poles or folding door for a room.
5. **A school seen from outside**, for the arrival. Try the Building kit first (walled compound, towers); nothing to make yet.
6. **A yard with high walls and open sky.** An outdoor area's own fence stops at 2 m; the picture uses an indoor room with its ceiling hidden, its platforms lifted by hand.
7. **From the better rooms:** tall windows (all stop at 2.1 m) and windows that throw light; doors and windows on a deck or gallery; wall things over a deck; a trim or second finish on a room's walls; arches between gallery columns and a banister; how bright a room's lamps are; framed paintings; buildings seen over a yard's walls.
In the picture only, set by hand: the yard's hidden ceiling, lifted platforms, buildings behind the walls and prop door; extra coloured lights in the hall, class and cellar; lamps turned down in the class and cellar.
Not needed for this piece: robes, capes and pointed hats (none exist). Everyday streetwear fits our look.

**Wanted first, in this order** (whatever the screenshots show, a full 3D course needs these): (1) pits and deep water in a room's floor; (2) a 2 x 2 m platform that glides there and back; (3) a 2 x 2 m crumbling one that comes back; (4) a long 1 x 3 m one that turns. Each with its movement data in the export.

## From Rat Quest (the owner's own platformer; its handoff page, read 2026-12-29)
- Fix the jump before any room is built: every gap is measured to it. Its numbers are for a body 1.1 tall (up 9.5, gravity 18, falls 1.25 times faster, 0.1 s of grace after an edge, 0.12 s early press, let go early for a short hop): scale to the girl.
- The owner likes a floaty jump that is easy to control. Hates clipping, a camera that flutters and walls you can't see.
- The camera checks it can see her waist and sides, not one point, and rises over what is in the way.
- Boxes and ramps are enough to walk on. All feel numbers in one table. A fall puts her back on the last ground.
- Build the jump checker (with walls and ceilings) and a bot that runs about at random early.
- Enemies take turns; each shows what it is about to do and leaves an opening.

## Movement numbers, ready for a yes (no code yet)
From Rat Quest's own files. The rat is 1.1 tall, our stand-in girl 1.56 m: 1.42 times. Scaling lengths, speeds and gravity together keeps every timing the same.

| | Rat Quest | Straight 1.42x | Start with |
|---|---|---|---|
| Walk / run (a second) | 3.2 / 6.2 | 4.5 / 8.8 m | 2.6 / 5.5 m |
| Speeding up / stopping / in the air | 30 / 26 / 14 | 43 / 37 / 20 | 27 / 23 / 13 |
| Jump up / gravity | 9.5 / 18 | 13.5 / 25.5 | 7.2 / 13.6 |
| Falls faster by | 1.25 | 1.25 | 1.25 |
| Top of the jump | 2.5 | 3.6 m | 1.9 m |
| Time in the air | 1.0 s | 1.0 s | 1.0 s |
| Fair running gap, level | 6.3 | 8.9 m | 5.6 m |
| Step up without jumping | 0.35 | 0.5 m | 0.4 m |
| Highest ledge, with the grab | 3.6 (one jump) | 5.0 m | 3.4 m |
| Camera behind / aim height | 3.5 / 0.8 | 5.0 / 1.1 m | 3.6 / 1.4 m |

- **Why not straight 1.42x:** she would jump over twice her height and run 8.8 m/s, too much for rooms of 5 to 16 m and close cameras like the screenshots'. "Start with" keeps what makes it floaty (a full second in the air). My guess, for the owner to feel; both columns go in one table so they can be tried side by side.
- **The same for both:** 0.1 s of grace after an edge, 0.12 s early press, letting go early halves the rise, one fixed jump height at any speed, 0.12 s landing, 0.5 s pull-up onto a ledge.
- **Our `jumpBig` is in the air 1.0 s too** (off at 0.55, down at 1.55), so it fits. Its 0.55 s crouch must be skipped or the button feels late, and it lifts the body 1.2 m itself, which the game takes out.
- **Second jump:** Rat Quest has one (up 9). Start without it; one line in the table turns it on.
- **Walls and floors:** boxes and ramps; move along one axis at a time so she slides along walls; a wall never throws her out at its far side; she only grabs a ledge if there is room to stand on it.
- **Camera:** never through a wall (in fast, out slowly); rises over low things; keeps her chest, waist and both sides in view; follows her up and down gently so hops don't shake it; comes down at once if she drops out of sight.
- **Platforms:** crumbling shakes 0.7 s, gone 3 s, comes back. Gliding waits at each end. All carry her.
- **Jump checker:** half-metre grid, walks and jumps from the start, 8% short of a perfect jump; also finds places she can get into but not out of.
- **Fight:** one enemy attacks at a time (two when four or more are near), 0.7 s between. A lock-on lets go when the enemy is beaten, and the view does not jump to the next.
- **Read:** the feel numbers, camera, jump checker, platforms, collision, turn-taking and lock-on files in full, and the jump, ledge, collision and landing parts of the controller. Not read: the rest of the controller and the other 15 files (shield riding, the rat's model, the level editor, sewer hazards and so on); read what a piece needs when it is built.

**For the creators, from this:** a quick pull-up onto a ledge (`ledgeClimbUp` takes 2.6 s; a platformer wants about 0.5 s).

## Research, second round (2026-12-29; the owner: "I just want to make sure we cover all the bases before we start building stuff we're going to end up having to redo")
The guide, speedrun and making-of pages cannot be opened from this session (network list). What follows was read out of them by the search tool, so **(s)** = second-hand, not read in full. Read in full: Wikipedia on Spyro and Croc (parts), the Insomniac artists' colour article.

**The PS1 wizard game, new facts**
- Seven sections; four can be revisited freely (s). Each day has its own goals, usually a class (s). A fast run is about 1 h 16 min, a normal one 5 to 7 hours (s).
- Order, as far as found (s): flying lesson; Charms class (the lifting spell); an errand for the groundskeeper; beans and cards in the great hall, foyer and armour corridor; the rival's cracker duel; the bird-statue spell; Herbology class (the fire spell) and fire seeds; dungeons to Potions; the troll; a second broom match; the forest at night; then the last run: the three-headed dog, the strangling plant, the flying keys, the chess board, a second troll, the ice potion, the last boss.
- Controls (s; guides disagree a little): one button casts, held longer it charges (three strengths); the game picks the spell for what is in front of you; one button looks and aims in first person; one locks on, sometimes by itself; shoulder buttons turn the camera; running at an edge jumps; a near miss catches the ledge.
- Spell class (s): repeat a row of buttons in time, "Simon" style; a mistake starts that row again.
- Bosses are mostly "use his own thing against him" (s): throw the rival's crackers back (a helper joins when he is low); charged shots at what the troll throws; knock pillars onto the last boss, then turn the mirror on him.
- Health is refilled at cauldrons by a three-button brewing game (s). Beans of one colour buy one reward (about 50 yellow: the better broom). Cards hide behind discoloured walls and bookcases. All cards and points: a special ending (s). Being caught sneaking costs no points (s).
- Complaints (s): it sometimes does not jump and drops you to your death; one twitch of the stick does the same; the camera spins in tight places and hides where you are running; timed runs and the race were the most hated parts; players could not explore much.
- Inside: the same engine as Croc 2 (s). Each file is a self-contained scene: textures, sounds, models with their scripts, layout, then speech and music (s).

**Spyro, Croc and Mario 64, new facts**
- Spyro's camera first tilted with every jump; testers felt sick. The fix: the camera stays steady and he moves up and down on the screen.
- Two camera modes, chosen in the options (s): "passive" stays where you leave it (the default), "active" swings round behind him. A button puts it behind him at once.
- Gems move and sparkle, always the brightest thing on screen; the helper picks up what he passes near. The hero was recoloured because he vanished against the grass.
- Players got lost: each level then got one landmark seen from everywhere, gateways that mark progress, and its own two or three colours.
- No fog: far things are hidden behind big solid things. Edges are water, cliffs and drops.
- Large enemies need one attack, armoured ones the other: you read an enemy by its look.
- Saving at the freed dragons, which also give the hint for that place. Croc: a hit scatters what you carry; with nothing, you restart that segment.
- Croc: the camera made jumps hard to judge; the stick, added late, sent him off ledges.
- Being shot from behind in 3D is very frustrating: attacks come from where the player can see (s).
- Usual windows: 0.08 to 0.12 s of grace after an edge, 0.1 to 0.15 s early press (s). Ours are 0.1 and 0.12.

**Decompilations:** Spyro 1 has two complete or nearly complete ones and a PC version made from them; Croc has one under way; the wizard game has file-format notes and unfinished rebuilds, no finished decompilation found. All are in other people's repositories, outside what this session may open. NOT read: the exact speeds, jump and glide numbers and camera rules are still unknown. `CHATGPT_RESEARCH.md` asks for them.

**Mario 64's jump, to check ours against** (s: the search tool, from Ukikipedia and Frame Advance; the pages themselves refuse automated reading). Lengths in body heights: Mario taken as 160 units (not confirmed), ours 1.56 m; the sums are mine, 30 frames a second.

| | Mario 64 | Ours, to start with |
|---|---|---|
| Run | 32 a frame = 6.0 heights/s | 5.5 m/s = 3.5 |
| Jump, standing | 42 up, less 4 each frame: 242 = 1.5 heights, 0.73 s | 1.9 m = 1.2 heights, 1.0 s |
| Jump, full run | 42 + a quarter of the speed = 50: 338 = 2.1 heights, 0.87 s | the same as standing |
| Speed kept on take-off | 0.8 of it | all |
| Gap at a full run, level | about 666 = 4.2 heights | 5.6 m = 3.6 heights |
| Ledge caught | its top 30 to 150 over his feet (0.2 to 0.9 heights), only once falling, not if its top is steeper than about 25 degrees | about 1.5 m (0.96), the same rules |
| Collision | four small steps a frame | small steps too |

So ours is a bit slower, lower and floatier, and in the same family: nothing says the start numbers are wrong. Every feel number lives in one file (`tuning.dart`), so whatever is learned later changes a number, not code. Articles agree: a camera that follows each jump feels heavy and can make people sick; it recentres after the landing (s).
Duke: no session has studied Spyro's or Croc's code, and we do not open other people's repositories.

**What this changes: put in from the start, because adding it later means redoing work**
1. The camera does not tilt with a jump, nor rise with a hop; at the top of a full jump it rises up to 0.6 m, or her head leaves the picture (seen in the first pictures). Otherwise it only follows once she lands higher or falls below. One button puts it behind her. (The rule that it never turns by itself stands: that is Spyro's "passive"; "active" can be an option.)
2. A shadow under her at all times, to judge landings.
3. The jump is a button, and walking off an edge never jumps. Slow stick pushes walk, so a twitch does not kill.
4. Every place is its own scene with a start point, and every scene has checkpoints. The bus, hall, yard, class and fight each load alone. What is saved (coins, discs, spells, doors opened) is one list, made at the start.
5. The controls leave room now for: cast (held = charged), lock on, look, talk or use, and the spider.
6. Things you can cast on or use are marked, and the game picks the action.
7. Each place gets one landmark, a gateway in and out, and two or three colours; she must stand out from every floor. Coins move, shine and come to her when near.
8. Coins must buy something: decide before placing them.
9. Enemies: a clear look for "cast at this" and "send the spider at this"; nothing attacks from behind the camera.
10. The goal is one short line that can be asked for again, and a friend who gives the hint.
11. Spell game: rows of buttons, each mistake only restarts that row (our ring with the spark already does this).
Left out on purpose: timed runs and sneaking (the most hated), first-person aiming.

## What is known about the PS1 game
Read: the Wikipedia article on the PS1 version. From search summaries of players' guides, not the guides themselves, so less certain: the lines marked (s).
- Order near the start (s): the head teacher's welcome, a friend's stolen owl rescued through a library with flying books and a hidden lever, a flying lesson through hoops, then the first charms class. The full level list was not found.
- Spells are learned in class by a button-timing game; a miss restarts it. In one, a wand moves over buttons and you press as it passes (s). Out of class, a sparkle over a thing shows it can be cast on and picks the spell.
- Collected: sweets (traded for passwords to rewards) and hidden cards. Tasks and lessons earn house points, often five (s).
- No jump button: he leaps at edges by himself. Aiming is first person, or locks on and circles.
- About seven hours in all, by one reviewer. Length of each part: not found.
- Spyro (second reference): a glide that stretches a jump, a camera that follows by itself and can be turned by hand, open levels with gems leading the way, far views that show where to jump.

Not reachable from here: GameFAQs, Neoseeker and five other guide sites, MobyGames, TCRF, IGN, GameSpot. No decompilation was looked at (what exists: "Research, second round").

## Built (first piece, 2026-12-29)
Running, jumping, solid ground, camera, keyboard and controller, loading, in a plain practice yard. 23 tests. Numbers: `lib/src/feel/tuning.dart`.
Then: 14 coins (Gold Coin counts 1; silver could not be seen against grey stone; Holo Ghost POG 5) with sounds, the teacher to talk to (blinks, mouth moves, camera over her shoulder), talk box and coin count from the Game UI's Candy theme, our Dialog font.
Then casting: hold to draw in (`vapeCast`, played 2.5 times as fast), let go to blow; held 0.75 s it is a big one that takes what stands near along. The nearest crate before her with nothing between is marked and she turns to it. It is violet smoke, not the star first planned: her wand is a vape stick, and the creators have the smoke for it. Five crates (`tkCrate`), two coins in each. 35 tests.
Crates break into a flash, smoke and coins: no pieces of wood fly until Xavier's boards and `debris_wood` land.
Then the rules of the spell game (`lib/src/sim/spell_ring.dart`: 4, 6 and 8 buttons, 0.16 s of kindness either way). Not on screen yet: it waits for the class.
Ledges: her own hands are 1.56 m up when she hangs, and her jump lifts her 1.9 m, so 3.4 m stands for her (3.05 m is a kid's). Walter's `ledgeQuickUp` and `ledgeJumpUp` come after the next main; until then no pull-up.
Touch controls (`lib/src/game/touch.dart`): Gunner's Retro Pixel set in Candy. The stick comes to the thumb; jump; cast (his blank button with `icon_magic`, held and let go, in the attack button's place); talk, only beside someone; pause. Any other drag turns the camera. Gone while a controller is used, back at a touch. Tested on five screen shapes.
What coins buy (decided before more are placed): new looks for her wand and hat, from a pupil in the class who sells them. The creators already make every one of those looks.
Gaps left on purpose: ledge pull-up (Walter), shadow under her (Penny), hat and hair standing still, moving platforms (Xavier), the real yard (Tess).
Fault for Duke, Room Creator: where two raised blocks of the same height meet at an inner corner, half of the last side panel of each is missing, bottom to top, so the sky shows through (`tool/export/lib/try_out_yard.dart`, the four corners). The game takes what is solid from the file's `landforms` list, so nobody falls through.

## The complete list of assets (read first, and every agent reads it first)
`apps/character_creator/CATALOGUE.md` and its 15 lists in `catalogue/`: everything the creators make, and which function writes each file. It replaces `CREATOR_LISTS.md` where they differ. Not in it, or not sure: ask Duke.

## Who is making what (Duke, 2026-12-29 21:39 UTC): leave plain, marked gaps for these
- Kurt: tall windows with light, doors and windows on decks, wall things above a deck, arches, banister, second wall finish, lamp brightness.
- Xavier: blackboard, lectern, teacher's and pupils' desks, library bookcases, framed pictures, the spell ring with its spark. Done, waiting for a push: moving platforms, twelve ways to move (2 x 2 glide, 2 x 2 crumble that returns, 1 x 3 turner, a round one).
- Tess: open yards with walls to 12 m, pits, deep water. Chloe: the hat gap, then the outfits. Walter: platformer moves, quick ledge pull-up.
- Gunner: thumb stick and action buttons (Game UI). Penny: the soft shadow under a character.

## The real yard (plan, to be laid out when the open-sky yard is in main)
A loop round one walled yard, so the end is seen from the start and no walk is made twice. Landmark: the class's tower door, high up at the far end, lit. Aim: 4 minutes.
Jumps are measured from `tuning.dart` (top 1.9 m, 5.6 m the furthest fair gap): needed jumps at most 3.5 m wide and 1.4 m up; harder ones only for coins.

| # | Beat | Teaches | Made of | A fall puts her |
|---|---|---|---|---|
| 1 | Gate: the teacher, three crates on grass | talk, cast | what the practice yard has | - |
| 2 | Four big blocks, each 0.8 m higher, 2 to 2.5 m apart, on grass | jump; nothing to lose | landforms | on the grass, a step away |
| 3 | The moat: deep water, two 2 x 2 gliders, a stone island between | wait, then jump | deep water, glide | on the last bank |
| 4 | A pit with five crumbling 2 x 2 tiles, a line of coins across | keep moving | crumble that comes back | before the pit |
| 5 | A push block and a plate: the portcullis opens | look round | `dwPushCrate`, plate | - |
| 6 | Up the inside wall: two turners (1 x 3), a round platform, the walkway | time a turn; the view back over it all | turner, round | on the last stone reached |
| 7 | The walkway to the tower door; a ramp back down to the gate | the way back is short | landforms | - |

- **Checkpoints:** after 2, 3, 4 and 6: solid ground only, never a platform.
- **Coins** lead the way and mark where to land. Three discs, off the way: under the moat's bridge bank, behind the tallest block (a big cast breaks the crates in front), and on a 3.2 m ledge that needs the pull-up. Nothing on the way needs the pull-up, so the yard can be built before it comes.
- **Built 2026-12-30** (`tool/export/lib/school_yard.dart`): the whole loop, played gate to door by `test/yard_test.dart`. Changed from the plan: the course runs four metres up, out of reach of the pull-up; the tower stands in the middle; four tiles, not five; back down is a jump off the porch. She comes back to the last firm ground she stood on, so there are no set checkpoints. The platforms are a file of their own until the Room Creator can put them over pits.
- **Not yet:** the door does nothing (waits for the class). The pull-up is in (3.4 m reached), so the high ledge's disc can be had.
- **To build in the game first:** riding a platform that moves and turns, a tile that drops and returns, water as a fall with a splash, pushing, the plate and its gate, checkpoints. Each from the movement data in the export, each with a test.
- **Checks:** the bot runs about in it for minutes without getting stuck or outside; every needed jump is made by a scripted run; the camera sees her at every checkpoint.

## After a yes
The owner, 2026-12-29: "Yes you can start building the game", then asked for the research to be finished first ("Research, second round"). Clothes: "you could probably ask Duke to get Chloe to come up with some Wizarding outfits ... I don't want to make it too generic and have everybody wearing like one type of robe ... We've also had a lot of trouble in the past with long coats and robes and long skirts ... so if we do create things they'll probably be similar to what we already have in shape and form".
The yard can be an outdoor area: the Room Creator's levels are solid blocks up to 12 m and its land dips to 10 m down, so walls, stone blocks, pits and water are all there (at most 16 levels an area).
Movement, jump and camera in the yard first (it decides whether the game is fun), then the class, the fight, the hall and the bus.
