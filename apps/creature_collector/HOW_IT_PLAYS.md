# How the game plays

The rules everyone who works on this game goes by: how the old handheld
games play, from the start to the first gym. Mechanics only: names, maps,
creatures, words and pictures are our own. The numbers are a starting point.
Where something is not covered here, it works as it did in the old games
(what has its own screen, what comes in what order, what you are asked); if
that is not certain, ask; don't make it up.

## What the owner has decided (this wins over everything below)
- The battle system works like the second-generation games, Crystal above all
  (owner, 2027-01-02), not like Blue. The story and the places stay Blue's.
  Built so: split specials, Dark and Steel, weather, things to hold, critical
  hits, girls and boys, rare colors, changes by friendship or by a thing.
- Wardens stand on the road: one sees you, an exclamation mark, it walks up to
  you, and you fight. Important to the owner. Five stand on the first road.
- 43 kinds of monsters, all from ready-made ones of the creators; balanced so
  that none is useless or unbeatable (`tool/balance.dart`).
- A thing in the bag has a picture of a real model of ours, and a name of our
  own that goes with it. Disks, tapes, videos and CDs teach moves.
- Music (owner, 2027-01-02): "music similar to Pokemon but a little darker", full
  tracks like the PlayStation 1 or 2 era; "I wanted to sound like real music not
  just beeps and boops". Made with our Modern Synth, which may grow for it. Also
  whole soundtracks in heavy metal, drum and bass, funk, psychedelic rock, hip hop,
  and boom bap with a lot of scratching. The first tracks, made without the synth,
  are kept and labeled "old sound". No other sounds for now.
- NO BALLS. What monsters are caught in will not be a ball (owner, 2027-01-02:
  "this game isn't going to have balls ... they're going to be changed into
  something else they're not going to be balls"). What it is instead is the
  owner's to say. Every "ball" below, in the code, the shop and the bag is a
  stand-in until then.
- All the dialogue and descriptions are placeholders, to be rewritten (PLAN.md,
  25). Nothing written so far is approved.
- You live alone, and Mom phones.
- The rival fights you in the lab; win or lose, you play on after it.
- Changing form has a screen of its own, not out in the field.
- The walking camera is a 3D game's: behind you, and it turns with you. The
  player can turn it too. You run any way you like, by what the camera sees.
- The monster with you walks at your side, a little behind, always in the
  picture; it drops in behind you only where there is no room for two.
- The first road is built and joins the first town to the second. Nothing past
  the second town is built yet.
- The first town has more buildings than the old game's, but not one more
  thing to do: no shop, nothing sold. The first shop, and the professor's
  parcel in it, are in the second town. The rival's sister gives the town map
  after the journal, not before.
- Our starters have two stages, so they change once.

## People and talk
- The player's character never speaks. Others talk in short text boxes, a
  line or two at a time; the player answers only by yes or no, or by picking
  from a list. People mostly give a tip, a bit of town life, or an item.
- Text about a thing you look at is the game's own plain description, not
  the character talking.

## The opening
- You name yourself and your rival. You pick one of three; the rival picks
  next, the one that beats yours; the third stays with the professor.
- A healing potion is tucked away in the bedroom computer.
- Trying to leave town without a partner brings the professor running to
  stop you.
- At home you can be healed for free (you live alone: by a rest on your bed).

## The first errand (teaches the road before catching)
- The first trip up the road is with one monster, no catching balls and
  hardly any healing. Someone friendly on the road gives you a free potion.
- The next town's shop gives you a parcel for the professor. Bring it back
  and you get the monster journal, and only then can you buy catching balls.
  The rival's sister gives you the town map.
- In order: the clerk calls you over the first time you come in with a partner;
  the parcel can't be opened, sold or thrown away; the professor opens it, your
  rival comes in, you each get a journal; then the shop sells to you.

## Wild fights and catching
- Wild monsters are only in tall grass, caves and water. Each area has its
  own list, common and rare. They come out at random as you walk through it, by
  the meter (a step), walking or running alike; none is ever seen standing
  about. In the grass of the first road that is 25 steps in 256.
- Each area has ten rows by day and ten by night, common ones first. The first
  road is levels 3 to 5, the grass by the town 2 to 4.
- After a fight the next few steps are quiet. (Every number of the wild ones is
  in one place: `WildNumbers`, lib/src/battle/wild.dart.)
- You can only catch wild ones, never another Warden's. Weaken it first
  without knocking it out; sleep or paralysis helps; better balls work
  better on strong ones.

## The team
- Six with you; extras go to storage by computer. Sixty kinds of things in the bag.
  Experience is split among all who took part, and you can swap in mid-fight.
- One status problem at a time. Moves have limited uses. Changing form can
  be canceled. Strong monsters don't obey a Warden without enough badges.
- Losing sends you back to the last healing place (home, until you have used
  one) with half your money.
- A new one goes with you while there is room among the six, then to storage.
- For later: someone who changes a monster's name, someone who raises one for
  a fee, people who trade (a traded one learns half as fast again), fishing.

## Moves
- A monster knows up to four. To learn a fifth it must forget one, and the
  player chooses.
- Each has a type, a power, a chance to hit, and a number of uses. Weak
  starters: power 35 to 40, 25 to 35 uses. Middling: 55 to 80, 15 to 25
  uses. Strong: 90 to 120, 5 to 15 uses, often less accurate. With no uses
  left it falls back on a desperate move that hurts itself too.
- Kinds: plain hits; a hit with a 10 to 30% chance of an effect (burn,
  freeze, paralysis, poison, flinch, confusion, a lowered stat); raise your
  own or lower the other's attack, defense, speed, special or accuracy; put
  to sleep, poison, paralyze or confuse; hit two to five times; drain health
  and keep half; drain every turn; always strike first; charge one turn and
  hit the next; hit hard, then rest a turn; hurt yourself a quarter of the
  damage; fixed damage; heal half your health; end a wild fight.
- Starters begin with a plain attack and a stat-lowering move. The first
  move of their own type comes around level 6, then something new every
  5 to 8 levels.

## Growing
- Starters change at 16, and again at 32 to 36 in the old game. Early bugs
  change at 7 and 10, early birds and rats at 18 to 20. Changed monsters
  learn later moves a few levels later.
- Some change only with a stone, some by trading, some never do.
- Holding a change back (the back button) is allowed; it tries again at its
  next level. A small form learns its later moves sooner than a changed one.
- Experience is shared evenly among all that took part and still stand.

### From memory, not from any book: to be tuned by playing
- Experience for a win: the beaten one's worth x its level / 7, shared; half as
  much again from a Warden's. None for catching or running.
- What a level takes (all kinds alike for now): 6/5 n^3 - 15 n^2 + 100 n - 140.
- The odds of catching, of getting away, and of meeting something in the grass,
  and waking at home when all are down, are in `battle.dart`, `team.dart` and
  `wild.dart`.
- How strong the changed forms are, and the moves after level 12.

## Items
- Healing: 20 health for 300 (200 in some lists), 50 for 700, 200 for 1,200, all for 2,500.
  Bringing a fainted one back at half health: 1,500. Poison cure 100,
  paralysis 200, sleep 250 (200 in the second town), burn and freeze 250,
  any status 600.
- Catching: basic 200, better 600, best 1,200.
- A rope out of a cave to the last healing place (550); a spray that keeps
  wild monsters off that are weaker than your first, for about 100 steps (350;
  it works, but no shop sells it yet); items that restore
  move uses (10 or all of them, for one move or for every move), only found
  lying around, and used on a fainted monster too (our own choice); one-fight and permanent boosts, much
  later; items lying about in balls on roads and in dungeons.
- Teaching items: single-use ones teach a move once; a few permanent ones
  also work in the world (cutting bushes, lighting caves) and need the right
  badge.

## Towns and shops
- Healing place: free healing, computer for items and monsters. The shop's
  stock grows from town to town. First prices: ball 200, antidote 100,
  paralysis cure 200, burn cure 250, potion 300 (sold out in the second town).
  A shop buys things back for half.
- A second counter in the healing place is for trading and fighting with friends
  (not built: it says so).

## Saving
- From your own menu, anywhere you are free to walk; asked for with yes or no.
  One save. The game opens with Continue or New game.

## The journal
- Tracks seen and caught. Each entry: picture, type, height, weight, where
  it lives, a line or two of description.

## On the way to the first gym
- An optional second rival fight (levels 9 and 8), then a maze-like wood with
  three Wardens (levels 6 to 9) and three items lying around.
- Wardens on a road mostly stand still and challenge you when they see you;
  some can be walked around. Beaten, they pay. Each kind of Warden favors
  certain types, its monsters within a few levels of each other.
- The rival turns up again and again, the team growing, always built on the
  one picked at the start.
- The gym: a weaker Warden first as a warm-up, then the leader with two
  monsters, levels 12 and 14. Winning gives a badge (raises attack) and a
  move to teach. The road beyond is closed until you win.
