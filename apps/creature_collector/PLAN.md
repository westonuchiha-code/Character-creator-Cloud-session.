# The opening of the monster-collecting demo

Wake up in your bedroom, set the clock, go downstairs, the phone rings and
it's Mom, walk through the town to the lab, pick one of three partners, fight
your rival. It ends after that fight. Plays as the old handheld games do;
looks like our own. Names are working names: "Warden", "monster".

What the owner is after: a handheld monster game of the old kind, as if it had
come out on the first 3D consoles instead. In their words: "the main thing is to get all the mechanics
there"; "foundational so it could potentially be expanded into something
larger". No added story.

How it plays, rule by rule: HOW_IT_PLAYS.md. The player's character never
speaks.

## Steps
1. Bedroom: walk, look at things, set the clock. **Done.**
2. Battles: the rules (**done**, `lib/src/battle`), then the battle screen.
   **Done**: four moves, health, every move shown, to the knockout.
   The camera (`battle_camera.dart`) works out each shot for the monsters,
   the place and the screen's boxes: both seen whole, never in a wall. A new
   shot is a row in `Shot`.
3. Downstairs, the phone, Mom's call. **Done.**
4. Through the town to the lab. **Walks from door to door**; by the hour the
   light goes and the lamps and windows come on. Still to do: the two houses
   south of the lane face away from the camera.
5. Names at the very start, then picking a partner, who follows you. **Done.**
   Leaving town without one brings the professor, who takes you to the lab.
6. The rival's fight on your way out of the lab, and the end. **Done.** Win or
   lose the opening goes on; then it starts over from the names.

7. Tall grass, wild fights, catching. **Plays**, with the three partners as
   stand-ins for what lives there (`battle/wild.dart`: one row an area). The
   fight is where you stand, the grass trodden down round it
   (`WorldView.ground`). Fight, Team, Bag, Run; potions; six with you, more to
   storage; all down, you wake at home, rested. After the rival you walk on and
   meet them; balls are sold in the second town
   once the errand is done. How the throw looks is still to be
   settled (now three dots in the text box).
8. Growing. **Done.** Experience, levels, the numbers window, a fifth move for
   one of the four, names for caught ones, and changing at 16 on a screen of
   its own (`BattleView.change`, `_bareScene`). A big one follows further off and
   waits outside (`WorldView._tooTall`).
9. The walking camera (`scene/walk_camera.dart`): behind you, coming round as
   you run across, turned with the right stick, a finger or mouse dragged, or
   Q and E. **Done, waiting for the owner's look.** Up is always where it
   looks (`Session.heading`). Out of a door it stands in the street and sees
   you and the house; a stick held through the door keeps you going the same
   way until it is round behind you. The stick all the way runs. A wall in the
   way brings it in; nothing is left out of the picture for it but the grass
   right before it and the branches of a tree you stand under. The one that follows is at your side (`Follower.beside`),
   and the camera stands further off for a big one. Who speaks, or what you look at, is seen over your shoulder.
   Who talks to you is seen from the best of 192 places round the two of you
   (`_between`): both in the picture, above the words, nothing before them. In a
   room it keeps 65 cm off walls, curtains and shelves beside it (`_besides`),
   and never goes out by an open door.
   Out of doors it knows the trees' branches (`Place.leaves`; one still walks
   through them): it keeps before them and looks for a side without them. Where
   you stand under a tree yourself, that tree is without its branches for as
   long (`WorldView._branches`). `test/branches_test.dart` measures it on the
   road and in both towns.

10. Saving. **Done.** Your own menu (the top button, Start, M or Escape), Save,
   yes or no; one save. Opening the game: Continue or New game (no save yet:
   straight to the names). A new game never writes over another's save without
   asking. `world/saved.dart` is what is kept (all of it is read before any of
   it is taken over), `game/save_file.dart` the file: a new one first, then
   swapped, the last one kept beside it. Whatever is added to the story, the
   team or the people goes in there, and `test/save_test.dart` saves, closes and
   opens at every step of the story.

11. The bag. **Done.** In your own menu: twenty kinds, 99 of each, Use or Toss
   (as many as you say), and your money. In a fight what you pick is used, not
   thrown away, as in the old game, and you say on whom. The medicines are rows
   in `items` (`battle/team.dart`); how lists look, in a fight or out of it, is
   one piece (`Hud._list`). What restores a move's uses is in
   `items` too (10 or all, one move or each), never sold and not placed yet.

12. The journal. **Done.** It is given to you for bringing back the parcel;
   `Story.journal` puts it in the menu; what you have seen and caught is kept from
   the start (`battle/journal.dart`). A page shows the monster by itself on the
   screen it changes on (`BattleView.portrait`). Heights are the models' own;
   weights are working numbers. Where one lives comes from `areas`.

13. Your team in the menu. **Done.** The list in its order; Look (numbers, then
   experience and moves: `Looking`, on the journal's page) and Swap. The first
   walks with you; the first that can still fight fights. `test/team_test.dart`
   checks the longest names and numbers there can be fit on both screens.

14. The rival's house. **Done.** Both floors, the clocks on the walls keeping
   the game's time, and the sister sitting at the table (`Sitter`: stays in the
   chair, spoken to over the table). The town map from her comes after the
   journal. The other three houses (four rooms) are open too, with nobody in
   them yet. A new room is a row in `openRooms`
   (`tool/export/test/export_test.dart`), `placeFiles`, `comesOut` and `things`.

15. From one area to the next. **Works**. A road's
   two ends are a row in `world/ways.dart`, and its file goes in `placeFiles`
   (its `most` in `Place._walked`). You are as far to that side of the road as
   you were, so back again you are where you left. `test/ways_test.dart` tries
   it with the town joined to itself. Places
   are read as you come to them: at the start only each one's small
   `<id>.marks.json` (its name and spots), then the place you are in, and what
   you walk toward is read beside the game while you walk (`WorldView._tend`:
   doors within 14 m, the next area within 20 m, or 60 m ahead of you). What
   you leave well behind is let go. Going in somewhere not read yet, the
   picture stays black until it is there, people and textures too
   (`World.ready`). The start went from 23.5 s and 1,600 MB to 3.2 s and
   410 MB (this machine); the most is where two outdoor areas meet (LOG.md). `test/arriving_test.dart`.

16. The first road (`road_1.glb`; ROAD_1_PLAN.md). **Works**, joined to the
   town's north end both ways. Its banks (`world/banks.dart`, read from the
   file's `linings`) are solid from below; over the edge from above you jump
   down (`jumpBigForward`) and your monster with you. Wild ones in all of its
   grass (`battle/wild.dart`). The old walker gives one potion
   (`story.gifted`), getting up from his log for it (`Rester`); the bank
   jumper tells about jumping. Their words and names (Hiker, Jumper), and the
   signpost's, are ours and wait for the owner. Open: the two finds
   (`chest_0`, `chest_1`) stay empty, since the guide has only the potion here;
   its far end goes on into the second town.

17. The second town (`town_2.glb`; TOWN_2_PLAN.md). **In the game**: up from the
   road and back, its four open buildings and the plum bedroom in and out, its
   sixteen people in their places (`World._livesIn`) and to be talked to, over a
   counter too (`Keeper`). The old man asleep is solid along all his length
   (`Sleeper`) and keeps the road north shut; the hall's door is locked; the
   road west ends where its next area will join (`closed` in `world/ways.dart`).
   Its lamps are lit by day too (`WorldView._dim`) and its pond is not waded.
   What its people are called and say is one table, `townsfolk` in
   `world/words.dart`. No wild ones in it.
   `test/town_2_test.dart` walks all of it.
   A wall of trees is solid all along its foot, as its file says
   (`Place._woods`), on the first road too: before, one could slip between the
   trunks.

18. The errand, healing, the shop, storage. **Done** (`World._called`, `_errand`,
   `_deliver`, `_mapFor`, `_heal`, `_trade`, `_store`; `test/errand_test.dart`).
   Whatever a shop has is a row in `World.stock`. A thing of the story is an
   `Item` with `key`: never sold, used up or thrown away.

19. The words. Every line anyone says is in `world/words.dart`, in the order it
   comes up, and nothing else; texts of things are in `world/things.dart`.
   **Placeholders, not approved**: the owner is going through them. No test
   depends on how a line is worded.

20. Random encounters. **Done** on the first road and at the first town's edge:
   `battle/wild.dart` (an area is a row), `World._grass`; a spray
   (`Team.spray`) and quiet steps after a fight (`World.quiet`).

21. Battles by the second generation's rules. **Done** (`battle/battle.dart`,
   `moves.dart`, `types.dart`; `test/rules_test.dart`). Both sides choose with
   sense (`Battle.sensible`), but for the rival's first fight.

22. 37 more monsters. **Done** (`battle/monsters.dart`): numbers settled by
   `dart run tool/balance.dart 20`. One is read only when it is needed
   (`BattleView.fetch`, `WorldView._tendMonsters`).

23. Five Wardens on the first road. **Done** (`world/road_wardens.dart`, their
   words in `words.dart`: placeholders). `tool/look_test.dart` takes pictures of
   them (`WHAT=wardens`) and of every monster's page.

24. Things to hold, to teach with, to change with, to drink in a fight.
   **Done** (`battle/team.dart`; `test/things_test.dart`, `giving_test.dart`).
   Which model each is a picture of: `tool/export/lib/item_pictures.dart`.

25. **TO DO, with the owner: rewrite all the writing.** Owner, 2027-01-02: "all
   the descriptions and dialogue and stuff is pretty bad so we're going to have
   to rewrite all that stuff so it should be marked somehow as like placeholder
   stuff." Everything one reads is a placeholder, and marked so at the top of
   its file: what people say (`world/words.dart`), what things say when looked
   at (`world/things.dart`), items (`battle/team.dart`), moves
   (`battle/moves.dart`), the journal's pages (`battle/monsters.dart`).

26. **Catching looks.** Owner, 2027-01-02, verbatim: "Regardless of what it is
   though you can do variations of different catching animations just so we have
   them. We can have them like disintegrate and then like the reverse of that as
   an effect, we can have them fade away and smoke or the reverse of that, we
   can have them sort of turn into light and disappear into a small point and
   the reverse of that, you could do a dark version, maybe one could appear in a
   flash of flame and the reverse of that, honestly you could probably make a
   little Elemental versions of each element has like a little different type of
   monster glowing and turning into a something to go into a ball or whatever
   ... they turn into like a beam of light or whatever. So you could just do a
   bunch of variations of how the monsters would look when they're captured or
   how they would look when they were coming out of whatever they end up inside
   of." **Made and in the fights**, waiting for the owner's word on the looks:
   nineteen (`packages/vfx_kit/lib/src/catch_looks.dart`). A monster goes in, and
   comes out, by its first type's look (`BattleView._pass`): caught, broken out,
   called back, sent out. `tool/look_test.dart`, `WHAT=catch`, takes pictures.

27. **To be settled by the owner: what a monster is caught in.** Not a ball.
28. Coming out (owner, 2027-01-02): "reversing it doesn't look as good as I thought
    it would and maybe we just need to actually build an animation that's serves the
    opposite purpose". All 59 catching looks (19 and 40 more) get their own way out;
    the ways in "look good". Being made.
29. Every attack its own look (branch `attack-looks`). Being made.
30. Rare colors for all monsters (session and branch `rare-colors`). Being made.
31. Changing form, how fights open and end, rewards, being spotted (session and
    branch `big-moments`). Being made.
32. The soundtracks (session and branch `monster-music`). Being made; to be wired in.

Later, not now: the gym; a look for the rare colors (only the rule is there).

## How it is put together
- `lib/src/battle`: the rules, no pictures. A new type matchup, move or
  monster is a new row (`types.dart`, `moves.dart`, `monsters.dart`).
- `lib/src/world`: where you are and what is said, no pictures. A thing to
  look at is a row in `things.dart`, by the room's own name for it. Ways out
  and where you stand are the rooms' marked spots (INSIDES.md). How far the
  story is: `story.dart`; what is said: `words.dart`.
- `world/people.dart`: the others, and the follower on the very way you went.
  What happens by itself is a row of acts (`World._acts`), one after the other.
- `lib/src/scene`: draws it. `lib/src/game`: buttons, text box, screen.
- `tool/export`: everything seen, written by the creators' own exporters into
  `assets/exports` (not in git). `cd tool/export && flutter test
  test/export_test.dart`, or `--dart-define=ONLY=people`; the rooms by
  `test/insides_test.dart` (INSIDES.md).
- `tool/film_test.dart`: films a scripted player (`test/support/player.dart`).
- `scene/phone_view.dart`: the handset off its cradle and into your hand, and
  the cord. Where you stand for it and when it changes hands are in the moves'
  own data; the camera comes round to your face for the call. (The math
  library's `Quaternion.rotated` and `fromTwoVectors` turn the other way from
  its matrices: use a node's `local`.)
- A big follower keeps to its side and goes round the outside of the well and
  the lamp posts (`Follower._out`), so it never crosses between you and the
  camera; whatever its size it looks the way you walk while it steps aside.
- Other Wardens (`world/warden.dart`, `World._spotted`): one sees you straight ahead, up to so many meters, with
  nothing between; a mark, they walk up, a line, the fight. Several monsters,
  one after the other, and you may change yours in between. No running, no
  catching. Beaten, they pay and only talk from then on. If you lose you wake
  at home with half your money, all well, and they wait where they stood. `test/support/stand_in.dart`
  is a stand-in for the tests and the film (`SCENE=warden`).
- Wherever you are put down, what follows you stands at your side at once
  (`Follower.settle`), never between you and the camera; where it has no room
  it waits unseen until there is (`test/set_down_test.dart`).
- The town's land goes on past where one walks: `Place._walked` holds you and
  what follows you within 60 m across and 70 m along (`test/edges_test.dart`).
  What is past it is separate pieces, left out beyond the mist like the rest.
- When someone further off is shown over your shoulder the camera keeps you in
  the picture too, however narrow it is (`WalkCamera`, `wide`).
- Each move says which hands it is posed for; `scene/hands_view.dart` shows them.

## Choices taken from the old game
- The partners' strong own-type moves come a few levels after the rival's
  first fight. With them at level five he won 97 times in 100.
- You cannot go downstairs before the clock is set, nor out of the house
  before the phone is answered.

## Stand-ins and wants
- Town: the opening in your front fence is 2 m west of the path and the door.
  `mark_start_0` and `mark_exit_0` stand 60 and 70 m off (measured from the
  town's corner, not its middle), so they are not used. The light under the
  glow flowers ends in a straight edge. The lab's fence is over 40% of the
  town's triangles.
- Out of doors only what the camera sees is drawn (`WorldView._seen`); in a
  fight what stands between it and the two is left out as well.
- The professor's coat is a suit jacket in white, for good (the owner's word).
- `ko` of the Fire Cat and the Burning Panther ends lying in the air (its
  middle 18 and 85 cm up): to be mended where they are made.
- The rival's fight is fought in the lab, in the clear floor by the door.
- Something to catch with: it flies, opens, takes the monster in, shakes, holds
  or breaks open. Nothing in the creators opens round a monster.

## The first town's four
In the game since the owner's word (they look fine). Their lines are
placeholders in `world/words.dart`, like all the others.

| Who | Label | Where |
|---|---|---|
| `lab_bench` | Helper | the laboratory's mark `npc_2`, at the bench |
| `lab_tubes` | Assistant | its mark `npc_3`, at the tubes |
| `town_fence` | Neighbor | the town's mark `npc_0`, by the corner of your fence |
| `town_lower` | Local | its mark `npc_1`, beside the lane down to the lake |

## Stopped part way, 2027-01-02 (usage ran out; go on after the reset)
- `all-together`: own ways out for the first 19 looks: 5 seen, 14 elements written, to be rendered and seen.
- `catch-more`: 40 more looks done; effects sized by the monster and their own ways out begun.
- `attack-looks`: all 131 moves; about 90 to be seen in a fight, notes being worked in, alternates.
- Sessions, each on its own branch: `monster-music`, `rare-colors`, `big-moments`, `demo-writing`, `demo-wardens`, `catch-things`.
- Then: join all, export, run the fight tests, phone build. The owner picks the writing, the Wardens and what a monster is caught in.
- Seen in the demo's own fights: the new ways in and out of the first 19 work there (fire, water, grass,
  bug, normal). To mend: grass comes out of a bud that is one flat green blob; bug's cocoon is a pale blur.
