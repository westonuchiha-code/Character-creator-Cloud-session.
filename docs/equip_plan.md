# Clothing as equippable pieces (armour = clothing): the plan

Master list step 2. A plan for the owner's yes; nothing is built yet.

## 1. How it works today

- A character's clothes are not separate things. The top IS the torso's
  surface, the trousers ARE the legs' surface, the shoes ARE the feet. Each
  garment is a recipe that shapes the body's rings (its width, its hem, its
  sleeves) from the body's measurements, and paints the body's one picture.
- That is why the body today has no bare skin under the clothes: there is
  nothing under them. It was done this way because the old renderer had no
  depth buffer: two surfaces on top of each other showed through each other.
  So layers were solved by hand: an open jacket squeezes the top under it,
  trouser hems wrap round each shoe, a clear jacket is a shell built round
  that exact top.
- Things that move with one bone (hats, glasses, earrings, bags, bracelets,
  rings) already come off: "Export with separate equipment" writes each as
  its own file a game pins onto a point on the body. Clothes, shoes, socks,
  neck chains and belts stay stuck in the body, because they bend.
- Good news for this step: every garment is already cut from a body's
  measurements, not drawn for one body, so it already fits the small,
  large and mini frames, and the sliders (height, build, arm length...) reshape it with the
  body. And the GPU renderer now has a depth buffer, as every game engine
  (Godot, three.js) does: layers now simply work in a game.

## 2. Recommended approach: a bare body + every garment as its own skinned piece

What a game gets for a player character:

- **The bare body**: the character in plain underclothes (or a smooth
  mannequin: owner's question 1), with bare feet, the full skeleton, the
  face and hair. Its skin is cut into named zones, each its own mesh:
  neck, chest, belly, hips, upper arm top/bottom, fore arm, hand, thigh,
  shin top/bottom, foot (left and right). A game hides the zones a garment
  covers, so skin can never poke through and no triangles are wasted.
- **Every garment as its own file**, built by the same recipe as today, for
  this character, skinned to the same skeleton with the same bone names.
  Put it on = bind it to the character's skeleton and hide the zones it
  lists. Take it off = remove it and show the zones again.
- **Slots**: head, face, ears, neck, top, outer (jacket/coat/armour shell),
  hands (gloves, gauntlets), wrists, bottoms, socks, feet, back, waist.
  Two kinds of file, said in each file: `mount: "attach"` (pinned to a
  point: what comes off today, hats, glasses, rings, bags, helmets) and
  `mount: "skin"` (bends with the body: clothes, shoes, chains, belts).
- **Layer order**: each piece has a `layer` number: 0 skin-tight (tights,
  socks), 1 shirts and trousers, 2 thick tops (hoodies, knits), 3 jackets,
  4 coats and armour shells. Each layer is cut a set thickness further off
  the body, so a jacket always stands clear of any shirt under it. The
  depth buffer does the rest.
- **The tricky ones**:
  - Open jacket over a top: the top stays whole underneath (no more
    squeezing); the jacket shell is cut to clear the thickest top layer.
  - Clear jacket: its own piece with its see-through plastic, drawn over
    whatever top is on. That is the owner's "clear jacket with +magic
    defence" example working as is.
  - Hems over shoes: trousers come in two ends, "over shoes" (laid round a
    standard shoe, as the creator does now) and "into boots" (ending inside
    the boot's shaft). Each shoe says which it takes (`hem: "over"` or
    `"inside"`); the game shows the right one.
  - Long coats and shirt tails: the bare body always carries the coat's
    swaying bones (unused until a coat is on), so a coat piece swings like
    today's coat tails.
  - Hats: stay as now: the hat file plus the "hair without a hat" mesh the
    game swaps in.
- Pieces that clash (a jacket too tight over one puffy hoodie) are found by
  a check (step 3) and listed in the file (`clashes: [...]`), so a game can
  forbid or allow that pair.

Why this one: any garment goes with any garment, a new garment needs no
extra work for the game, and it is the way modern engines do outfits.

**Alternative A: whole outfits.** Export the character fully dressed once
per outfit (as today, many times); the game swaps the whole model. Cheapest
to build (almost nothing new) and nothing can poke through, but a game can
only swap whole outfits: 5 tops x 5 trousers x 5 shoes = 125 files, and the
player can't mix pieces. Fine for a tiny demo, wrong for a real equip
screen.

**Alternative B: zone swap (the old PS1/PS2 way).** No layers: a garment
replaces whole body zones (a tee is the torso and arms). Fewer triangles and
no poke-through, but anything that layers or half-covers a zone (open
jacket over a top, crop top, top over trousers, hems over shoes) needs
special joins for each pair. Much more fitting work, and it grows with
every new garment.

## 3. Every body base and size

- A garment piece is made **for one character, at export**: the same recipe
  the creator uses, run on that character's base (small, large or mini frame) and
  sliders. So it fits exactly, on every base, with no extra work per base.
- A game's party is a handful of characters: each gets its own copy of each
  garment (folder per character). Files are small (see risks), so this is
  fine.
- Not "one file fits everyone": a file made for small-frame Juno would
  not fit mini-frame Bo or anyone with moved sliders. That is the trade-off (owner's
  question 2).
- Every check and sheet runs on all three bases plus a character with
  extreme sliders, from the start.

## 4. The Character Creator

- **Unchanged for making characters.** It keeps building fused characters
  as now (it looks the same, and it still works in the Gentle/Classic
  renderer, which has no depth buffer). NPCs (knights and guards outside the
  castle) are made and exported exactly as today, armour on, one file.
- **New export: "Equip set"** (Save page and Game pack): pick a player
  character, then the items. Items come from outfits: tick saved characters
  (say the glass-armour knight) and every garment they wear, in the colours
  they wear it, becomes an item, fitted to the player. So the owner makes
  items just by dressing characters, as now. The character's own outfit is
  always included.
- **Bare body pieces become normal options**: "Underclothes" top and
  bottoms and "Barefoot" shoes, usable on any character (beach, bath).
- **New clothing from now on**: made exactly as now (a file in the wardrobe
  and a line in its list). Its equip piece comes for free; the checks run
  over every garment on every base, so a new one that pokes through fails
  the test straight away.
- **Armour**: a few old-school pieces (e.g. breastplate, shoulder pads,
  gauntlets, greaves, helmet) made as normal clothing options in their own
  slots, with material colourways (steel, bronze, glass via the clear
  tints...). They are built after this pipeline, from Photo World
  references, each batch with the owner's yes.
- MANUAL.md and EXPORTS.md get the new options and the Equip set export.

## 5. What the export holds and how a game uses it

```
<character> equip/
  equip.json                    the index: every piece below
  <character>.glb               bare body: skeleton, face, hair, zones,
                                all faces and moves (as today's export)
  top/<item>.glb  outer/...  bottoms/...  feet/...  head/...  (etc.)
```

Each piece's file extras (and its line in `equip.json`): `slot`, `mount`
(`skin` or `attach`), `layer`, `hides` (body zones), `hem` (bottoms and
feet), `clashes`, `label`, `colourway`, `sizedFor` (the character), `size`,
`bounds`, `design` (so it can be rebuilt), and its own small texture.
(Optional, one line: a `materials` tag, cloth/metal/glass, that a game could
use to pick stats. Stats themselves are the game's.)

How a game agent uses it (Godot):

```gdscript
var body = load("res://Juno equip/Juno.glb").instantiate()
var skel = body.find_child("Skeleton3D")
func equip(item):                 # item: a line of equip.json
    var p = load(item.file).instantiate()
    if item.mount == "skin":
        for m in p.find_children("*", "MeshInstance3D"):
            m.reparent(skel, false)
            m.skeleton = NodePath("..")
    else:                         # pin to its attach point
        body.find_child(item.attach).add_child(p)
    for zone in item.hides:
        body.find_child("body_" + zone).visible = false
```

Unequip: free the piece's meshes, show its zones again (unless another
piece still hides them). three.js is the same with `mesh.bind(skeleton)`.
EXPORTS.md gets this as its own section, checked by a contract test.

Icons for each garment: master list step 4 (separate); the item
`label` and `design` here are what step 4 will use.

## 6. Build steps, in order

Starts after the faces job is finished (it edits the same export file).
Rough sizes, Opus: small = about 1 agent-hour, medium = 2-4, large = 5-8.
Tokens go roughly with the hours; this whole step is one of the bigger
ones on the list (very roughly 15-25 agent-hours in all). Each step ends
with a review sheet to the owner.

1. **Bare body** (medium): underclothes, barefoot, skin cut into zones,
   coat swaying bones always there. Sheet: small, large and mini frames and an extreme
   slider character, front/side/back, standing and in a deep pose.
2. **Garment pieces** (large, the core): every top, outer, bottom, sock and
   shoe, chains and belts, as its own skinned piece with its own small
   texture, `layer` and `hides`; the existing removable accessories moved
   into the same set. Sheet: each base wearing mixed pieces (GPU
   renderer), next to the same outfit from the creator: they must match.
   Built: `equipPieces` / `equipPiece` (character_kit
   `facet/equip_pieces.dart`); test `test/equip_pieces_test.dart`; sheet
   `apps/character_creator/tool/equip_pieces_sheet_test.dart`. Layers as
   built: 0 socks, 1 bottoms and shoes, 2 tops, 3 jackets, 4 what is worn
   over everything (chains, belts, bags, rings, glasses, hats), so a top
   always lies over the trousers' waist. Left for later steps: a top's
   sleeves can show through a jacket's (step 3); a see-through jacket is
   cut zipped, hems are cut over the design's own shoes, a top's tail
   front follows the hips, a hat's hair is the bare body's (step 4).
3. **Poke-through check** (large, the unknown): a test like the ankle and
   weapon checks: every garment on every base, through the game moves,
   against the body and the layers under it; garments that fail are fixed,
   pairs that can't be are listed as `clashes`. How many garments need
   fixing is the biggest unknown of the plan.
   Built: the check (character_kit `facet/equip_check.dart`: from each
   point of what is under, a line the way its surface faces; covered if
   it meets the piece over it in front, through if only behind), test
   `apps/character_creator/test/equip_fit_test.dart` (11 bases x 12
   poses: standing, walk, run and 9 game moves), sheet
   `apps/character_creator/tool/equip_fit_sheet_test.dart`. The fix: a
   piece is let out (up to 2 cm, smoothed) to clear every piece of the
   layers under it that it goes over (jackets over tops and bottoms,
   tops over bottoms, bottoms over socks), except one that would need
   more (that pair is a clash). Skin never comes through. Clashes:
   `equipClashes` (103 pairs, `EquipPiece.clashes`): jackets over
   jackets worn as tops, over the hockey jersey, puffer vest and hoods,
   the bolero over long sleeves, cropped jackets over chunky knits, the
   long coat and windbreaker over shirts in big moves, some trousers
   over opaque tights. Left to step 4: open edges (hems, cuffs, collars,
   open fronts), the neck (collars, necklines, hoods), thighs under long
   tops and coats (tails following the legs), the clear jacket.
4. **The tricky ones** (medium): open and clear jackets, the two hem ends,
   tails and long coats, hats with hair.
   Built (equip_pieces.dart): the clear jacket is its own piece (plastic
   first, `clearTriangles`/`clearColor`, trim solid), worn open or zipped
   over any top. Bottoms come in three ends (`hem`: `over` laid round a
   standard trainer, `inside` tucked into a boot, `bare` for barefoot);
   each shoe's `hem` says which it takes (`shoeHemEnd`: shoes whose top
   is at or above 1.8 of the shin, on the Large frame, take `inside`: the
   skate mid, work boot and platform high). Bottoms hide the underpants
   zones whole (no boxer band above low shorts). Tops and open jackets
   carry their hem's underside plate (`shadeTriangles`, the last
   triangles, not cloth). Long tops' and coat tails' cloth below the hips
   follows the thighs part of the way, as the coat skirt does. A hat that
   presses the hair carries the hair as it sits under it (`hair`). The
   let-out now also clears thin edges of what is under it (collars,
   cuffs, shoulders). The check now counts open edges (2 cm band), the
   neck and the thighs; the neck under a jacket is skipped for hoodies
   (hood over or under the collar: owner's question, held), the hand for
   tops' sleeves. Clashes: 207 pairs under the stricter check (7 of the
   old 103 fixed); where skin still shows (puffer vest, hockey jersey in
   kicks) it is a `(piece, 'body')` clash (`clashBody`). Sheets:
   `equip_pieces_sheet_test.dart` SET=4, `equip_fit_sheet_test.dart`.
5. **The export** (medium): Equip set in the Save page and Game pack,
   `equip.json`, EXPORTS.md section, contract test, MANUAL.md.
   Built: character_kit `exportEquipSet` (`facet/equip_set_export.dart`:
   the bare body with clips, every piece as its own .glb: bending ones
   skinned to a copy of the body's skeleton with its swaying bones,
   attached ones on its attach points, each with its own texture;
   bottoms in their three hem ends; a pressing hat's hair as its own
   file; the same garment in the same colours from two outfits is one
   item; garments not made for the player's body are listed as skipped).
   The creator: Save page "Export equip set" (tick saved characters as
   outfits, pick the underclothes) and the Game pack's "Equip sets"
   (`lib/src/game_pack/equip_set.dart`). `equip.json`: items (slot,
   mount, layer, hides, covers, hem ends, clashes as parts and as items
   of the set, colourway, where from), outfits, the body. Hoodies carry
   `hood: asMade`, the place for the owner's hood answer (now `over`:
   see the Hood note below). Tests:
   `packages/character_kit/test/equip_set_export_test.dart` (all 11
   bases: every file listed, the body's skeleton, each piece put on lands
   exactly where it is built), the export standard test, the game pack
   test and `apps/character_creator/test/equip_set_page_test.dart`.
6. **Game check** (small): load an equip set in Godot (the existing Godot
   party tool), equip and unequip through a move; sheet of the result.

Then, each with its own yes: the first armour batch (steel + glass
variants), and the icons (step 4).

Risks:
- **Poke-through** in deep bends (knees, elbows, a crouch): handled by the
  layer gaps, hidden zones and the step 3 check, but some garments will
  need re-cutting.
- **Classic renderer**: layered pieces can't be drawn right without a
  depth buffer, so equip sets are for games and the GPU renderer only. The
  creator's own preview stays fused, so nothing changes for the owner.
- **File size**: a garment is about 150-400 triangles and 40-80 KB; 100
  items for 4 party members is roughly 20-30 MB in a game folder (never in
  git).
- **Triangles**: a fully dressed piece-built character is about 1,300-1,800
  triangles (today's fused one: 800-1,150): hidden zones save some; still
  fine for the PS2/Dreamcast look.

## Owner's answers
- Q1 (2026-12-16, updated 2026-12-17): every underclothes option on every body: a bra, braless or a vest on top, with underwear (briefs) or boxer shorts; barefoot. The Mini frame (id 'kid') is just a short body type; no age or gender rules (owner: "It's ultimate customization"). The bare skin must match the skin shading the midriff already has.
- Q2 (2026-12-16): yes, a separate fitted copy of each garment per player character.
- Q3 (2026-12-16): yes, items are made by ticking saved outfits.
- APPROVED (2026-12-16) to build after the faces step; build step 6 (game engine check) dropped.
- Armour (2026-12-17): armour is just another clothing type in the existing slots (a breastplate is a top, worn instead of a hoodie); no armour slots, never armour over other clothes (owner: "It's just another clothing type").
- Armour slots (2026-12-17): a breastplate can take the layer a hoodie over a shirt takes (shirt under it works); shoulder armour can be an accessory. Many things are simply 'instead of' each other: only combinations a person would really wear must fit; the rest are listed clashes, never extra work.
- Armour over a look (2026-12-17): if a game puts armour on over a character's own hoodie, it just hides the hoodie while the armour is on and shows it again when it comes off: the game's job, nothing to build here (glass armour over a hoodie is the rare exception, not worth building for).
  Built (armour batch 1, 2026-12-17): Tops: breastplate, breastplate with
  pauldrons, leather cuirass (`TopPart.overTop`: worn on the Jacket page over
  any top, always closed; the top under shows only as its sleeves, and in the
  equip set it is a sleeves-only top piece) and the half plate (a top of its
  own, "instead of"). Bottoms: tassets, tassets with mail, leather tassets
  with mail (hose legs, hip lames, a mail heart). Socks: greaves
  (`SockPart.overBottoms`: drawn over the trousers, layer 2 in pieces, close
  round the shin so what is under there is tucked in; left off in the creator
  under wide trousers). Wrists: vambraces, short vambraces. Hats: the sallet.
  Colourways: steel, dark worn steel, gold, bronze, blued steel, red enamel,
  verdigris and leathers. All 11 bases; the fit check lists the rest as
  clashes (open jackets over pauldrons or the cuirass, clear vinyl with
  armour, greaves with baggy skater shorts, a few short-sleeve tops under
  armour on one base). Clashes: 227 pairs.
  Glass (2026-12-17): the breastplate, breastplate with pauldrons and half
  plate have glass twins (`armourGlassOf`; `TopPart.glass`: a see-through
  layer like the clear vinyl jacket, the top kept whole under it, never
  open, glass tints alone); the steel tassets' plates in glass
  (`BottomPart.buildGlass`, tint `clear['bottom']`); the sallet in glass
  (`glassHats`, tint `clear['head']`). Pieces carry the glass as their
  first `clearTriangles` (bottoms and hats too, and now clear jewellery
  and lenses, which pieces used to drop). Picked with a "Made of" row.
  Clashes now 305 pairs (78 more: glass armour over bulky tops, other
  armour or the vinyl jacket; glass tassets with greaves and the layered
  tee on the large frames).
- Hood (2026-12-17): a hoodie under a jacket wears its hood OVER the jacket's collar (owner: "Over").
  Built: the four tops with a hood (`TopPart.hood`: both hoodies, the cropped
  hoodie, the windbreaker worn as a top) under any jacket but the clear one,
  open or zipped: in the creator the hood lies over the jacket's collar in the
  top's own colours (`FacetSpec.hoodPart`, `buildHoodOver`, its picture in
  `Tex.hood`); a jacket's own hood (the windbreaker's) is left off then. Equip
  pieces: a top's or jacket's hood is its last triangles before the plates
  (`EquipPiece.hoodTriangles`, a `hood` node in its .glb), and each top with a
  hood under each jacket has a `hood` piece (`pieceHood`, layer 4) over that
  jacket's collar, let out over its piece. Jackets are no longer let out over a
  hood under them. The fit check looks at the neck under jackets again (the
  top without its hood) and checks each hood piece against its jacket.
  A zipped jacket (not see-through) is worn as the top, as the creator shows it:
  its piece has `replacesTop` (the top comes off while it is on, but for its
  hood piece) and is no longer let out over the tops. Clashes: 191 pairs.
  `equip.json`: `hood: over`, `hoodNode`, `hoodOver` per jacket of the set, and
  `replacesTop` on zipped jackets.
  Sheet: `equip_pieces_sheet_test.dart` SET=hood (`equip_hood_over.png`).

## 7. Questions for the owner

1. The bare body: plain underclothes (a vest and shorts, colour of your
   choice), or a smooth mannequin with no clothes at all?
2. Is it OK that each player character gets its own fitted copy of every
   garment (exact fit, a folder each), rather than one file that roughly
   fits everyone?
3. Items from outfits: OK to make game items by ticking saved characters
   (dress a knight in glass armour, and his pieces become items)?
