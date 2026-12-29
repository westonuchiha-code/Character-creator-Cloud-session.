# Wizard school (working name): the first small piece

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
**Sound:** effects from sfx_kit, music from our synth (it has strings, brass and choir). Talk is text first; the owner's voice lines can go in later.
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
| Camera behind / aim height | 3.5 / 0.8 | 5.0 / 1.1 m | 3.6 / 1.1 m |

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

## What is known about the PS1 game
Read: the Wikipedia article on the PS1 version. From search summaries of players' guides, not the guides themselves, so less certain: the lines marked (s).
- Order near the start (s): the head teacher's welcome, a friend's stolen owl rescued through a library with flying books and a hidden lever, a flying lesson through hoops, then the first charms class. The full level list was not found.
- Spells are learned in class by a button-timing game; a miss restarts it. In one, a wand moves over buttons and you press as it passes (s). Out of class, a sparkle over a thing shows it can be cast on and picks the spell.
- Collected: sweets (traded for passwords to rewards) and hidden cards. Tasks and lessons earn house points, often five (s).
- No jump button: he leaps at edges by himself. Aiming is first person, or locks on and circles.
- About seven hours in all, by one reviewer. Length of each part: not found.
- Spyro (second reference): a glide that stretches a jump, a camera that follows by itself and can be turned by hand, open levels with gems leading the way, far views that show where to jump.

Not reachable from here: GameFAQs, Neoseeker and five other guide sites, MobyGames, TCRF, IGN, GameSpot. No decompilation was found or looked at.

## After a yes
Movement, jump and camera in the yard first (it decides whether the game is fun), then the class, the fight, the hall and the bus.
