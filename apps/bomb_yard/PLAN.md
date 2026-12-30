# Bomb Yard: a demo

A small bomb game in the classic style, to test the creators. **The owner (2026-12-30):** "I want you to just take the common elements across these game modes and try to make a few levels"; "we want to keep it simple"; "I will let you decide just make sure you're fully utilizing the Creator"; "we want to be using the Creator for everything we put in the game that is like an asset".

**Every asset is a creator's export** (`tool/export`), at its own size. Anything missing goes to Duke; nothing is drawn or modelled here. The rules follow the classic games; none of their characters, pictures, music, names or levels.

**Order:** pictures of layouts to the owner, their changes, then the game with GIFs as it goes, then the owner plays it.

**Levels** (`lib/src/sim/level.dart`; what each asks for is set by hand, where things go is shuffled every time):
1 to 3: beat every enemy, find the exit under a crate. 4: blow up the cores. 5: both.
The start corner is always clear, the exit and power-ups are under crates, every square can be reached.

**Rules, from the two manuals the owner sent:** the blast goes four ways; hard blocks stop it and never break; crates break and may hide the exit or a power-up; touching an enemy or a blast costs a life; power-ups are one more bomb, a longer blast, more speed. Not in the manuals, to be tuned by feel with the owner: fuse time, walking speed.

**Pieces:** hard block `dwPushBlock` (factory finish), crates `tkCrate` and barrels `vgBarrel`, exit `dwHatch`, bomb "Cartoon Bomb", player "Sparky", enemies "Green Blob" (slow), "Red Rock Crab" (quick), "Rust Biter" (hunts).
**Stand-in:** the cores are crystal switches (`dwCrystalSwitch`) until there is a real core.
**Needed later:** the breaking crates and barrels of branch `break-pieces`.

## What the creators do not have yet (asked for)

- The blast: `blast_small` on every square is a stand-in. Tried `blast_small`, `blast_medium`, `vape_fire_small`, `bomb_throw_explosion`, `gun_fire_hit`: all are separate upright puffs, with gaps between squares, and their smoke outlasts the 0.5 s in which the blast hurts.
- The longer blast's pickup: the gold power ring is a stand-in until the flame is there.
- Icons: a life (the party icon is a stand-in) and a running shoe for speed (the haste hourglass is a stand-in).
- The core: `lbPowerCore`, on its way; `dwCrystalSwitch` until then.
