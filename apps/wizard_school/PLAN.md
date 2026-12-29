# Wizard school (working name): the first small piece

**Status, 2026-12-29: redone in full 3D from the owner's screenshots; waiting for the owner's yes. No game code before it.** Picture: `player_view.png` (what the player sees, PS1 look; drawn by `tool/route_picture/test/player_view_test.dart`). `route.png` is the first, side-on picture, kept as concept art.
**The owner on the first picture (2026-12-29, verbatim):** "Not really I mean this isn't bad I wouldn't get rid of any of this if you built any of this already these are cool concept images and I wouldn't throw them away or anything I do think that in the future we could build a game like this it reminds me of Kirby 64 the Crystal Shards the sort of like 2.5 D side scroller and I think that's cool but it's not what we're going for. I'm going to throw up some screenshots of the Harry Potter game for the PS1 which is the basic sort of gameplay and aesthetic I think we're trying to go for cuz it's so simplistic. But it's a 3D platformer like a full 3d just let me let me send the screenshots real quick"
So: full 3D, seen from behind the girl, simple like the PS1 game. Pictures are drawn from the player's own view, never from the side. A side-on game like the first picture is an idea for later. The screenshots stay out of git.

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
**Feel (my choices, to be tuned by play):** a jump button (the PS1 game jumped by itself, which reviewers disliked), kind ledges, a camera behind that turns by itself and by the right stick.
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
Not needed for this piece: robes, capes and pointed hats (none exist). Everyday streetwear fits our look.

**Wanted first, in this order** (whatever the screenshots show, a full 3D course needs these): (1) pits and deep water in a room's floor; (2) a 2 x 2 m platform that glides there and back; (3) a 2 x 2 m crumbling one that comes back; (4) a long 1 x 3 m one that turns. Each with its movement data in the export.

## From Rat Quest (the owner's own platformer; its handoff page, read 2026-12-29)
- Fix the jump before any room is built: every gap is measured to it. Its numbers are for a body 1.1 tall (up 9.5, gravity 18, falls 1.25 times faster, 0.1 s of grace after an edge, 0.12 s early press, let go early for a short hop): scale to the girl.
- The owner likes a floaty jump that is easy to control. Hates clipping, a camera that flutters and walls you can't see.
- The camera checks it can see her waist and sides, not one point, and rises over what is in the way.
- Boxes and ramps are enough to walk on. All feel numbers in one table. A fall puts her back on the last ground.
- Build the jump checker (with walls and ceilings) and a bot that runs about at random early.
- Enemies take turns; each shows what it is about to do and leaves an opening.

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
