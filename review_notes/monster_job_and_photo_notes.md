# GUNNER: job list and photo notes, 2027-01-01

1. Dog neck (Duke, 20:53 UTC): in the howl (head right back) throat parts from the jaw: neck ends in a flat cut edge, gap under chin. Check plain dog, all dog builds, cat if it shares the neck. Fix at root, standing look unchanged, general shape unchanged. Test + before/after of the howl. Start when the electric helper is done.
2. Rock batch (geodes, fool's gold, crystals), scorpion/crab first. 3. Lava options.

OWN TEXTURES FIRST (owner, 20:5x-21:xx UTC Dec 31): "A lot of these things like you could just these are just like rust and stuff you can get from our textures I really really hope you're aware of our textures cuz you should probably be using them"
Real photo tiles in the suite. Use for every element skin/piece they fit; paint from scratch only what none covers:
- room_kit nature_photos (naturePhotoTile, for the realistic look): bark rock pebbles gravel slab stucco concrete cast sod earth grass leaf litter needle thatch glass water ...
- room_kit dungeon_photos: caveDirt caveRock caveScree factoryCracked factoryRust propSteel ruinMoss ruinBlocks sewerGrime treadPlate ...
- character_kit fabric_tiles: brass gold gunmetal silver_chrome + cloth; material_tiles (photoTile): acrylic board enamel leather paper plastic rubber
- character_kit weapon_tiles: bone cord gem glass hide jade leather metal plate stone wood
- item_kit chest_tiles: iron old plate rings rust
Monsters today use only leather, rubber, paper, enamel, acrylic, plastic (elements.dart: only rubber). monster_kit does not depend on room_kit yet: check for a loop before adding.
No tile: ice, crystal, lava, flesh, scales/horn.

FAIRY (owner, new kind, batch 10): starts when the slime helper is free (after the cube's first look), first look small: non-anime female body made tiny + wings + 3-4 fairies + few simple moves. Dog throat then rock go to the other free helper. Check who owns the body code (clothes Chloe, hair Kurt): use, don't edit.

2027-01-01: gross cubes moved before lava (lava and rock both edit elements.dart). Later: fairy builds slowly in the app (4-7 s, skin painter); dog/cat neck-to-shoulder ledge = Duke's call (changes standing look).

## Rock: new direction (owner via Duke, 2027-01-01)
Owner: "I think I was misunderstood about the rock thing I thought they would be made out of rocks not that they would just have rocks f****** copy pasted on to them"
- Creature itself MADE OF rock: every limb/plate a stone chunk. Geode = body is the geode; gold = built of cubes; crystal = limbs are crystals growing from each other; slime = pile of stone.
- First ONLY the all-rock scorpion, rough, still + idle/attack/ko. No other animals, colours, test runs until the owner has seen it.
- Old rock look stays on monster-rock, nothing deleted.
- LAVA WAITS until the owner has seen the rock scorpion. Gross cubes and electric carry on. No push.
- Owner (via Duke): "Also what happened to the cube slimes I thought we were doing Cube slimes" -> every new slime look is shown on the CUBE; round ones stay as options, don't lead. Rock slime later = a stone cube.
- Rock scorpion rough try shown 2027-01-01 (monster-rock 0ea05884 old look kept, cb68fdc9 stone scorpion). WAIT for the owner's word. Known: chips at hips/knees/fingers, plank hind legs, eyes half hidden, spines/other tails/paddle legs/jaws not in stone, docs+export+tests not done; old look: app monster_test fails (fool's gold colour hidden).
- Fairy wider set started in $S/fairy.
- OWNER on the rock scorpion: "Yes pretty much just be mindful of the clipping that's going on there" -> look right. Order: fix its clipping in every move, show again up close on joints; then stone cube slime; geode, fool's gold, crystal (clipping checked each time); then lava.
- Fairy helper (aa603a6813107fa9f) asked to save and wait; resume when a helper slot is free.
- Fairy paused at cb6e5636 (UNFINISHED, don't merge). Next step: build.dart item 1 in hs/fairy/parts/PLAN.md; resume aa603a6813107fa9f when gross cubes finish.
- Gross cubes DONE 18447db5 on monster-roster. Fairy resumed.
- Stone cube step must also split slime_test.dart (39 min in one file) into parts that run side by side, same checks.
- ORDER (Duke 04:24): rock scorpion clipping -> fix puddle's tiny mouth (size to the puddle's own shape) + fat loop low on front of plain `cube` shape -> stone cube slime -> geode, fool's gold, crystal -> lava. Fairy alongside. LEAVE the other jelly cubes' attack as is (owner hasn't asked).
- Rock scorpion clipping DONE 1358a92f (shown). Rock helper now: merge roster -> puddle mouth + fat loop -> stone cube first try (cube1_*) -> scorpion leftovers + split slime_test -> then geode/gold/crystal.
- Fairy batch 1 DONE and merged to monster-roster (6778e9aa). Batch 2 started: torn clothes, clothes, wings, see-through, fast rebuild.
- Fairy batch 2 DONE, merged to monster-roster (d0961b06). Running the other kinds' tests on roster.
- Stone cube first try shown (cube1_*). Rock helper on scorpion + stone slime leftovers, then one picture each of geode, fool's gold, crystal. Roster at df158f8a, other kinds' tests pass.
- Container restarted; old rock helper (a21aa...) can't be resumed. New one started with full brief. Uncommitted work copied to keep/rock_before_restart.patch. Work order: scorpion tests+commit, geodes outward / line under eye / spiral / speed, slime files, stone slime parts, docs, then first geode/gold/crystal pictures.
- 3106b59d: scorpion+slimes in stone committed, 210/210. Helper: 12 slime files, older monsters compare, timings, docs, then made-of geode/gold/crystal pictures.
- OWNER approved stone slimes' look ('Yes', ~20:55 UTC Jan 1, ten-shape sheet, 3106b59d): shapes frozen.
- PUSHED 21:35 UTC Jan 1 (owner's yes in chat, that push only): roster df158f8a, fairy d0961b06, rock ccca3dd7. Later rock commits need a new yes.

# Owner's photos for monster elements (never into git). Files: (the chat uploads)
## Batch 1: geodes (14), 2026-12-31. Owner's word: "Geodes". Status: not started
- ef00eb74 grey/black fine bands, burnt-orange crystal needles pointing inward, dusty hollow, tan rough rind
- b0a6c5dc many cut geodes packed in rubble: violet and blue hearts, pale needles, thin brown rim (idea: several open geodes set in a shell)
- e7c1dec2 black hollow with white glitter, red/pink/teal/olive wavy bands, eye rings in bands, crumbly pink-tan rind
- 3d856856 dark amethyst hollow, crusty gold edge, smoky violet crystal round it
- 74bf4c09 carnelian: orange/red-brown bands, chunky orange crystals, frosty crystal rind
- b5186704 teal bands in a teal hollow, thick gold crust between, violet bands, amethyst field
- 4d71b3c1 yellow/olive agate, bright orange outline, knobbly eyed rind, grey quartz, black specks in the heart
- f25caa64 violet/teal/pale bands, amethyst heart, rind crusted with small crystals
- b2684108 pair of halves: thick white band, blue-grey line, deep purple bowl
- c4a178f2 long lilac blades, white frosty fringe, dark blue round beads down the middle slit, brown bark-like rind
- 8e44b92e blue-grey agate, white quartz, grey hollow, thin dark green skin
- 05bedced rainbow: teal/grey bands, yellow-orange-red edge, violet points, glowing blue-green heart
- b29b0a57 plain brown-ochre rock broken open on a violet pocket (idea: ordinary rock with one break)
- 5431a8e5 polished blue-grey agate, wide soft bands, cracks and small eye rings, narrow dark crystal slit
Common build: rough rind > thin bands following the hollow's outline > crystals pointing inward > dark glittering hollow.
## Batch 2: fool's gold (10), 2026-12-31. Owner's word: "Fool's Gold". Status: not started
- c88d604a wall of sharp bright yellow-gold points (pyramids), white flashes, black gaps
- 068a5e3b silvery-brass lump, many-sided crystals, dark honey-coloured hole
- 151e6dbe two fine sugar-grained nuggets, pitted, black patches
- 078ad927 crooked arch of small cubes, fine glitter between, orange rust spots
- a90060b9 few big smooth many-sided crystals (some five-sided faces, fine lines) on a sandy rough base
- bbc58fc5 close-up, rusty copper/orange/olive, one blue-grey face, lined faces, dirt between
- 9fc87fc3 big stacked cubes, strong straight grooves on each face, direction changes face to face, pale brass to near black
- 9c3ce0f2 one chunky nugget, half polished mirror half pitted; one crusty glittery nugget
- bb299254 deep amber gold, glassy faces half buried in gold dust
- 5cecb091 cubes in all sizes, tiny at one end growing to large at the other, pale brass
Common: flat faces, straight fine grooves, each face lit differently, near-black gaps, colder/greener than real gold.
## Batch 3: crystals (8), 2026-12-31. Owner's word: "Crystals". Status: not started
- cc7f2211 bowl of clear quartz points: long six-sided, cloudy base to clear tip, sharp bright edges
- db99049d one pale lilac-pink rough chunk, light through it, chipped shell-like breaks, white scuffs
- 0e3eec8d nine smoky quartz chunks, brown-grey to near black, white scuffed edges, see-through where thin
- 0431879d ten points in a row: clear, honey, smoky-yellow, rust stain inside one; fat and thin, broken bases
- 2eb30843 tumbled kyanite: deep blue, streaky silky grain along length, black patches, flat blades with rounded corners
- 4500d69e chevron amethyst: tapering tooth/claw shapes, purple with white zigzag bands
- a83fdbf4 clear points on black, some pointed at both ends, frosty cracks inside, dark clear windows
- 2e6264c0 handful of rose quartz chunks, milky pink, soft glow, sharp broken edges
Common: three forms = long six-sided points / rough broken chunks / smooth flat blades. See-through, cloudy inside, edges lightest.
## Batch 4: lava (7 MOVING pictures, webp), 2026-12-31. Owner's word: "Lava". Status: not started. New options only; the fire looks that exist stay as they are.
- 102c1bc8 silver-grey ropy crust, folded and wrinkled like cloth, creeping; red glow only down in the folds
- b591f54b fat yellow dome bulging and rolling over, dark skin net forming and tearing on it, red river behind
- b7d4cbbf orange river with black crust scraps drifting along it; dry cracked grey rock beside
- 02a6ce10 dark volcano wakes: a glow in the mouth, brown billowing smoke, then red/yellow running down in fingers
- 45159075 lava lake: thin bright cracks in olive-grey crust; plates break, tip and sink, orange opens then skins over
- 8f988c6b burst: pale yellow heart, orange edge, dark red flecks thrown up
- 96fd16fe one orange tongue pouring between blue-black finely combed ropes, teal sheen on the cooled rock
Common: colour = heat (pale yellow > orange > red > black). Slow and heavy. Crust is lines/ropes, not dots.
## Batch 5: jelly cube (16), 2026-12-31. Status: next job for the slime helper
Owner, verbatim: "I think instead of a regular rounded slime we could do like a jelly Cube, something more like the gelatinous Ooze or whatever Cube slime from D&D, and we have all sorts of stuff just like Cube jelly and square squishies and D&D references to pull from it would also be easy to make this until all sorts of different elements. Also included a picture of a strawberry shaped like a sort of a jelly Cube because we could generally this is so versatile cuz we could make it solid we could make it made out of stone we can make a makeup made out of fruit or flesh even you know we could do some creepy or cute stuff like this all at the same time so I think the cube slime is probably the best way to go and it should be fairly straightforward to do most of the work will be in the variations cuz it's literally just a clear Cube and then we got to do a bunch of animations for it cuz like a lot of like squash and stretch sort of animations we could do cute stuff we could do scary stuff we could do menacing stuff we could do a lot of cool stuff emotion wise even with a jelly Cube like this"
- d4ecef96 red jelly cut rough: torn wavy edges, one bent slab
- 22e5c337 huge dungeon cube, pale frosty edges, teal top to green base, bones/shields/armoured dead floating in it, mist (generic idea only: our own design)
- 31d0bbe0 crushed pink-mauve slime lumps with blue speckle, two clear cubes on top
- bab8ee6c green cube, bright lit base, dark middle, pale skin on top, nicked edges, small red beads on it
- 7b18de00 red-to-amber gumdrop block, full of tiny bubbles, sugar crust, glow at the base, steam
- 30009f58 strawberry cube: matte red flesh, seeds in rows, leaf crown and stalk
- f164a4ac orange and red cubes piled, light passing through, sagging sides, small bubbles
- f2d7bf5e hollow resin cubes, sea green, thick wavy walls; a figure standing inside one
- 7666d812 lime cube, slightly sunken top, bowed sides, sharp edges, cloudy faces, bright low corner
- 38c33dc4 five small bright squishies (orange, yellow, blue, green, pink), rounded, ribbed top
- 768edb26 pile of red jelly blocks, glassy, dark inside, white edge glints
- 3aa948f9 pink tub: white foam cubes, glass fruit, seeds in clear slime
- 2bcfc83e glitter-filled squishies, green/blue/red/yellow/teal, soft corners, dished top
- 9729cd80 rounded pink/violet/aqua cubes: thick coloured rim, paler clear middle
- 3dc84359 pale coconut jelly cubes, almost colourless, cloudy, faint yellow where they stack
- bf6b131d black-brown herb jelly: nearly solid, brown only at thin edges, crisp shine
Common: edges and corners carry the light (pale rim, deeper middle); sides bow, top dishes in, base spreads; things show inside.
## Batch 6: skulls (3) for inside the cube, 2026-12-31. With the slime helper
Owner, verbatim: "Things to go inside the cube we could probably just get from the Creator itself right? The reason it's inside there is because it's like digesting it so you could make some little bubbles inside of there and then take basically anything that we already have created and I'll include some photos of skulls cuz I don't think we have a skull yet, but you can take anything we've created and put it in there there's no need for me to make or send you photos of armor because we already have armor and we already have rust textures so you could make Rusty armor and put it inside there and then we could also anything we decide to put inside there we could make various levels of sort of like disintegration which shouldn't be too terribly difficult to do you would just kind of like dissolve the item from like a corner maybe in like three stages to give the effect that it's dissolving stuff I don't know how often we would use that so I don't know if I would do it across every single item and the entire creator but I think we could you know throw a handful of items and that would be worth doing"
- 3fedb26f museum skull, dark honey-brown, greasy shine, hole in the brow, jaw hanging a little open, gapped pale teeth
- c07a6f09 old heavy-browed skull, no lower jaw, big round sockets, cracks round nose and cheek, cream with yellow-brown stains, three worn teeth
- dac18214 broken skull seen inside, side and front: orange-brown dome, ragged broken edge, smooth hollow bowl inside, grey crust, few teeth
## Batch 7: flesh, teeth, veins, brains (14), 2026-12-31. Owner's words: "Gross stuff you asked for". Status: after the cube's first look
- 39def1d1 strip steak: red, thin white threads, pale fat rim all round, darker lobe at one corner
- f3f60d44 marbled steak: net of white fat, thick cream cap on one side, dark cut side
- 924ff8cf two dark crimson steaks, wet shine, fat strip along one edge
- c30def63 rib steak on the bone: curved bone, layers of dark meat and thick white fat
- 829414d0 whole-frame marbling: lobes of red parted by thick pink-white bands, fine crosswise grain (best for a skin)
- 606fbdf8 clean teeth close up, wet pink gum scalloped round each
- 4aa7c06d forearm: veins raised under plain skin, branching (shape, hardly any colour)
- ea5fbc92 lean steak, dark red, one hook of fat
- 622f1f13 model teeth, long, grey-white, dark red gum, black gap between rows
- af9382aa real mouth held open: yellowish teeth, wet gum and cheek, lip stretched back
- b4bebd76 brain from the side: pink-tan fat folds, dark red grooves, striped brown lump and stem below
- e3b34dae pale brain from above, bright red thread vessels across the folds, deep middle split
- 0c2a9fee tan-orange brain from above, tight glossy folds
- 7dae950d smooth pink brain from the side, stem below
## Batch 8: moving jelly (11 clips), 2026-12-31. Owner's words: "Moving jelly stuff". With the slime helper, for the cube's moves
- 746a0259 (1.0 s) dome jelly with fruit: whole body sways side to side, base stuck to plate, fruit goes with it
- 21934e17 (3.9 s) peanut butter toast ghoul eating bread, dark jam pouring from its mouth: thick strings, blob falls and pools (creepy food monster)
- daad9be3 (3.9 s) green ring jelly from above: rim jiggles in and out
- ac462646 (2.0 s) orange jelly cube on a spoon, slice of fruit inside, small quiver
- eeb8deab (0.4 s) red cube, bitten corner, fast shiver
- 334bb806 (2.6 s) big layered striped block (orange/green/dark), slow heavy shake after a tap: big = slow
- 17fee85c (2.9 s) cubes falling into a glass, bounce, tumble, settle in a pile
- d693be20 (1.6 s) glowing pale cube with a crowd inside: base stays put, top leans hard to one side, swings back past the middle, each swing smaller until still (best for the wobble)
- 881a41c3 (1.6 s) line of small red cubes following each other, hopping round corners like a train/snake
- fea6265f (3.0 s) glossy cubes slump into puddles, run together, colours mix, then pull back up into cubes, corners last
- 12c6bcc5 (6.0 s) neon cubes stacked in a dome; the pile sinks and swells like breathing
Common: base holds, top lags; swings die down over several beats; small = quick shiver, big = slow roll.
## Batch 9: bioluminescence (5 clips), 2026-12-31. Status: water looks and quiet electric, after the cube's first look
- 839f4a3c (6.5 s) green moon jelly: glowing clover in the middle, thin spokes to the rim, fringe, slow pulse, turns side-on with trailing frills
- d99ba2ee (3.2 s) sea angel: violet see-through body, hot pink organs glowing inside, small flapping side wings, two horns; then a feeding one, its head opened into six hooked arms, orange innards
- b0b16370 (3.8 s) red jellyfish: bright rim line, sparkling net over the bell, long blue-teal ribbons that shimmer as they turn
- db4a5526 (4.6 s) blue glass bells, thin ribs of light, tangled white-pink burning core trailing out behind
- 52ec481d (1.7 s) dark water full of small blue jellies, each a different brightness, brightest nearly white
Common: light comes from INSIDE and at rims; body dark/clear; slow pulse; no sparks.
## Batch 10: FAIRY, a NEW KIND picked by the owner (20: 13 pictures, 7 clips), 2026-12-31. Status: not started
Owner, verbatim: "New monster Creator idea. A new monster in the monster Creator should be the fairy. It shouldn't be too difficult to start out because you could just use the female body we already have for the non-anime girl and just make her really tiny and give her wings and then we could do variations of stuff and special clothing and she might not work the same since she's so much smaller so she'll get her own special like fairy animations that are much simpler for all her life jrpg battle attacks and all that kind of stuff. Then as for the parts and pieces in addition to extra clothing and wings that are fairy specific, you could also include things like different ear shapes, antennas, torn clothes and wings, different sort of folktale faces and eyes, different legs and arms that represent different kinds of fairies with claws or whatever, tail options, and tons of other stuff that you can pick up from these reference photos."
Ideas/shapes only: no copied characters (some are known cartoon fairies), no likenesses of the people. Adult figure, always dressed or covered (bark, shell, leaves).
- d5b8c338 lilac bob, lit-from-inside pink wings with small bulbs at the tips, patched top, chain straps, tulle skirt
- 2a01884f pink monarch-type wings with thick black edges, blue/pink hair, flower crown, beaded bodice, peach tulle
- 5f599979 zombie fairy: green skin, rotted holed wings with red veins, bent feelers, stitched wrist, corset, ragged skirt, holed striped stockings
- 1ec87309 slumped, huge dripping rotten wings, four horn-feelers, long ears, blue mane, red eyes, rouged cheeks
- 38fa9d5a dark teal, red glowing eyes, long ears, leaf rags, dagger, dragonfly wings; pumpkin and toad helpers
- a20c0a3b pale ghostly one, long arms, clawed hands, feather/leaf wings, lion-like tail, animal feet, black-hole eyes
- aca8b00e skull face, tattered wings with thick black struts and long trailing tails, long hair, feelers
- 2592aadf grey skin, horned hair bun, torn bat-like wings, thorn staff, ragged skirt, yellow eyes
- 25b32b40 lace corset, leaf-and-thread skirt, tall boots, choker, dusky purple/green moth-bat wings, flower crown
- 392eca59 forest queen: antler horns, scaled teal gown, vine arms, dark butterfly wings
- 906f4d27 made of twisted roots and moss, twig hair, red pointed ears, claw hands, glowing eyes, four ragged dragonfly wings
- 8f67a671 violet starry butterfly wings with black dripping edges, torn black dress trailing off like ink
- 718ffa52 coal-black, tall curved horns, burning eyes, claws, six smoky dragonfly wings, embers
Clips: 7f614d1d (0.7 s) see-through wing flutters, green sparkles; 06c3cfb5 (1.4 s) arm out, sparks gather at the palm 0.9 s, ball swells, white flash; 99ebce87 crown, glitter hood, clear shimmering wings; 0d251211 sequin dress, holographic wings, spin; f5846dec (6.8 s) leaf-dress sprite hops, spins, turns into a fir tree and back; 301f78f5 (1.7 s) tiny gold one stamps/stretches, wings a blur; 1c793c41 (5.3 s) hovers over a glowing flower, body tips forward, legs trail, leans down to touch it


- PUSHED 21:35 UTC Jan 1 (owner's yes in chat, that push only): roster df158f8a, fairy d0961b06, rock ccca3dd7. Later rock commits need a new yes.
- PUSHED 23:21 UTC: rock 472124dc, kept-gunner-notes. Owner (23:20 UTC, in chat): push all of it and do what Duke says. Duke: save+push each finished piece, >=20 min apart, no asking the owner. Expires 12 h after (11:20 UTC Jan 2), or 8 am owner's time if sooner.
- OWNER 23:2x UTC Jan 1: 'Finish all of it and upload it, don't start anything new'. Made-of geode/gold/crystal pictures and lava are OFF until the owner says. Finish stone scorpion+slimes only.
