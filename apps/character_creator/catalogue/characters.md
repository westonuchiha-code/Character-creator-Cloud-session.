# Characters (the anime-style creator)

Bodies, faces, hair, clothes, hats, glasses, jewels, bags, prints, outfits and ready-made people. After a piece: its colourways; any piece also takes colours of your own. The design is a `CharacterDesign` (`packages/character_kit`), its JSON field in brackets after a row.

## Start > Origins

- **Origin**: Juno, Kei, Bo, Random 1, Random 2, Random 3, Random 4, Random 5, Random 6, Random 7, Random 8, Random 9
- **Cast**: Cola, Lima, Root, Ginger, Grape, Clem, Cream, Cherry, Volt, Ramune, Zest, Redline, Lagoon, Static, Wire, Midnight, Melon, Frost, Doc, Rush, Rocket, Crystal, Okay, Orbit, Utopia, Jungle, Braid, Wafer, Coco, Mallow, Nutty, Sparky, Aisle, Bulk, Esquina, Andes, Feira, Penny, Marmalade, Thrifty, Kasse, Pfand, Marché, Hana, Nana, Miruku, Sunny, Ruby, Xian, Mali, Warung, Hawker, Bondi, Tasman, Indie, Pearl, Bamboo, Oasis, Kasi, Jozi, Pine, Chai, Mela, Haldi, Float, Fizz, Shimmer, Stretch, Hush, Licorice, Sarsaparilla, Hibiscus, Comet, Nova, Butterscotch, Peppermint, Seltzer, Toffee, Malt, Rosehip

## Body > Type

- **Body** (`body`): Small frame `slim`, Large frame `lean`, Mini frame `kid`
- **Colours of your own**: Skin tone, Fantasy skin

## Body > Shape

- **Sliders**: Height 85% to 115%, Head 85% to 115%, Legs 85% to 115%, Shoulders 85% to 115%, Build 85% to 115%, Neck length -1 to 1, Neck width -1 to 1, Torso width -1 to 1, Torso length -1 to 1, Bust -1 to 1, Belly -1 to 1, Hips -1 to 1, Arm thickness -1 to 1, Arm length -1 to 1, Hand size -1 to 1, Leg thickness -1 to 1, Foot size -1 to 1, Muscle -1 to 1
- **Also**: Parts as measured, As measured

## Body > Skin

- **Colours of your own**: Skin tone, Fantasy skin, Blush

## Face > Faces

- **Whole face** (`face.eyes`): Plain `tall`, Bright `sharp`, Doll `round`, Sharp `glossy80s`, Soft `narrow90s`, Stern `chibiDot`, Sleepy `heavyLid`, Wide-set `innocent`, Small `catEye`, Big grin `cel80s`, Long `fierce`, Round `smugLid`, Fang kid `round00s`, Bushy `gleamOval`
- **Brows** (`face.browStyle`): None `none` / Eyes' own / Thin, arched `thinArch` / Thick `thick` / Short floating dashes `dashes` / Straight `straight` / Bushy `bushy` / Tapered wedge `tapered` / Flat glare `flatGlare` / Worried tilt `worried`
- **Nose** (`face.noseStyle`): None `none`, Eyes' own, Tick `tick`, Shadow wedge `wedge`, Button `button`, Triangle tip `tip`, Long bridge line `bridge`, Two dots `nostrils`
- **Mouth** (`face.mouthStyle`): None `none`, Plain, Small "o" `small`, Cat mouth `cat`, One fang `fang`, Flat line `flat`
- **Lips** (`face.lips`): None, Gloss `gloss`, Lip line `line`, Both lips `full`, Soft tint `tint`
- **Beard** (`face.beard`): None, Stubble `stubble`, Moustache `moustache`, Goatee `goatee`, Chin strap `chinStrap`, Full beard `fullBeard`, Mutton chops `muttonChops`

### Face > Faces: Eyes (`face.eyes`)

- None `none`
- Tall, bright `tall`
- Sharp `sharp`
- Round `round`
- Big and glossy (80s) `glossy80s`
- Sharp and narrow (90s) `narrow90s`
- Chibi dots `chibiDot`
- Heavy-lidded `heavyLid`
- Round and innocent `innocent`
- Cat eyes `catEye`
- Round cel (80s) `cel80s`
- Glossy and fierce `fierce`
- Half-lid smug `smugLid`
- Simple round (00s) `round00s`
- Tall oval, coloured gleam `gleamOval`
- Wing lash `wingLash`

## Face > Eyes

- **Eye shape** (`face.eyes`): the same as Eyes on Face > Faces
- **Eye layout** (`face.eyeLayout`): Two, One centred `one`, Three `three`
- **Highlights** (`face.highlight`): Shape's own, Star sparkle `star`, Two round lights `double`, Window panes `window`, Low crescent `crescent`, None (flat) `none`
- **Pupils** (`face.pupil`): Shape's own, Small dot `dot`, Cat slit `slit`, Star `star`
- **Under the eyes** (`face.under`): Nothing, Hatch lines `hatch`, Soft lower-lid line `softLid`, Eye bags `bags`, Blush hatching `blushHatch`, Lower lashes `lowerLashes`
- **Lash style** (`face.lashStyle`): Eyes' own, Natural `natural`, Wing `catFlick`, Spiky `spiky`, None
- **Third eye pupil** (`face.thirdPupil`) [with Eye layout: Three]: Shape's own, Small dot `dot`, Cat slit `slit`, Star `star`
- **Sliders**: Up/down 0.3 to 0.5, Spacing 0.15 to 0.26, Rotate -1 to 1, Size 0.12 to 0.26, Height 0.12 to 0.28
- **Colours of your own**: Lash colour, Iris colour, Third eye colour
- **Also**: Lashes, Reset eyes

### Face > Eyes: Third eye shape (`face.thirdEye`) [with Eye layout: Three]

- Same as the pair
- Tall, bright `tall`
- Sharp `sharp`
- Round `round`
- Big and glossy (80s) `glossy80s`
- Sharp and narrow (90s) `narrow90s`
- Chibi dots `chibiDot`
- Heavy-lidded `heavyLid`
- Round and innocent `innocent`
- Cat eyes `catEye`
- Round cel (80s) `cel80s`
- Glossy and fierce `fierce`
- Half-lid smug `smugLid`
- Simple round (00s) `round00s`
- Tall oval, coloured gleam `gleamOval`
- Wing lash `wingLash`

## Face > Brows

- **Brow style** (`face.browStyle`): the same as Brows on Face > Faces
- **Piercing** (`face.browStyle`): None / Brow barbell `browBarbell` / Brow ring `browRing` / Two brow barbells `browDouble` / Brow spikes `browSpikes` / Thick brows, barbell `thick+browBarbell` / Tapered brows, ring `tapered+browRing`
- **Jewel** (`face.browJewel.material`) [with Piercing: Brow barbell]: Surgical steel `steel`, Gold `gold`, Rose gold `roseGold`, Black steel `blackSteel`, Anodised titanium `anodized`, Glossy plastic `plastic`, Matte rubber `rubber`, Clear acrylic `acrylic`, Enamel `enamel`
- **Sliders**: Up/down -0.04 to 0.06, Spacing -0.03 to 0.04, Rotate -1 to 1, Size 0.7 to 1.4, Thickness 0.5 to 2
- **Colours of your own**: Brow colour, Jewel colour
- **Also**: Reset brows

## Face > Nose

- **Nose** (`face.noseStyle`): the same as Nose on Face > Faces
- **Piercing** (`face.noseStyle`): None / Septum horseshoe `septumHorseshoe` / Septum ring `septumRing` / Septum clicker `septumClicker` / Nostril stud `nostrilStud` / Nostril hoop `nostrilHoop` / Nostril star wire `nostrilStar` / Bridge bar `bridgeBar` / Button nose, septum ring `button+septumRing` / Tick nose, nostril hoop `tick+nostrilHoop`
- **Jewel** (`face.noseJewel.material`) [with Piercing: Septum horseshoe]: the same as Jewel on Face > Brows
- **Sliders**: Up/down 0.16 to 0.28, Size 0.4 to 1.6, Width 0.5 to 2
- **Colours of your own**: Jewel colour
- **Also**: Reset nose

## Face > Mouth

- **Mouth** (`face.mouthStyle`): the same as Mouth on Face > Faces
- **Lips** (`face.lips`): the same as Lips on Face > Faces
- **Piercing** (`face.mouthStyle`): None / Snake bites `snakeBites` / Labret stud `labret` / Side spikes `sideSpikes` / Spider bites `spiderBites` / Angel bites `angelBites` / Medusa stud `medusa` / Lip ring `lipRing` / Two lip rings `lipRings` / One fang, lip ring `fang+lipRing` / Cat mouth, medusa stud `cat+medusa` / Flat line, snake bites `flat+snakeBites`
- **Jewel** (`face.mouthJewel.material`) [with Piercing: Snake bites]: the same as Jewel on Face > Brows
- **Sliders**: Up/down 0.1 to 0.24, Size 0.6 to 1.5
- **Colours of your own**: Lip colour, Jewel colour
- **Also**: Reset mouth

## Face > Beard

- **Beard** (`face.beard`): the same as Beard on Face > Faces
- **Colours of your own**: Beard colour

## Face > Marks

- **Age** (`face.age`): No age, Middle-aged `1`, Older `2`, Old `3`, Very old `4`
- **Blush** (`face.blushStyle`): No blush `none`, Soft ovals, Round spots `circles`, Hatch lines `hatch`, Across the nose `band`, Flat oval spots `spots`, Puffy cloud `cloud`
- **Colours of your own**: Blush colour, Paint colour
- **Also**: Freckles

### Face > Marks: Marks and paint (`face.marks[]`)

- Freckles across the nose `frecklesNose`
- Freckles all over the cheeks `frecklesHeavy`
- Mole under the eye `moleEye`
- Mole by the mouth `moleLip`
- Mole on the cheek `moleCheek`
- Face paint: cheek stripes `stripes`
- Face paint: whiskers `whiskers`
- Face paint: a star `star`
- Face paint: a heart `heart`
- A plaster on the nose `plaster`
- A scar on the cheek `scar`
- Eyeliner wings `wings`
- Eye shadow `shadow`
- A sweat drop on the temple `sweatDrop`
- Stitches on the cheeks `stitches`
- Drip-streak tears `dripTears`
- Little cheek ticks `ticks`
- Face paint: white all over `paintWhite`
- Face paint: dark eyes and hollow cheeks `paintSockets`

## Face > Shape

- **Sliders**: Width 0.85 to 1.15, Jaw 0.8 to 1.3, Chin 0.6 to 2.2, Ear size 0.6 to 1.5
- **Also**: Reset shape, Ears showing

## Face > Mood

- **Mood**: Neutral, Joy, Contentment, Amusement, Laughter, Love, Adoration, Pride, Relief, Excitement, Hope, Triumph, Surprise, Awe, Shock, Disbelief, Confusion, Curiosity, Thinking, Boredom, Sleepiness, Exhaustion, Shyness, Embarrassment, Guilt, Shame, Nostalgia, Longing, Loneliness, Sadness, Grief, Crying, Worry, Anxiety, Nervous Laugh, Fear, Terror, Pain, Dizzy, Disgust, Contempt, Annoyance, Frustration, Anger, Rage, Determination, Smug, Mischief, Flirty Wink, Pout, Sulk, Deadpan, Unimpressed, Wonder, Aghast, Stunned, Cheer, Strain, Serene, Manic Grin, Shark Rage, Tease, Resolve, Spirited, Smug Glow, Suspicious, Sly, Menace, Glower, Haggard, Grubby, Munching, Joy Tears, Bawling, Jitters, Startled, Blank Stare, Nervous Smile, Panic, Shocked, Drained, Cat Cheer, Strain Pucker, Flat Deadpan, Hollow Dread
- **Mouth shape**: The mood's, Closed, E, O, Talk, A
- **Sliders**: Strength 0% to 100%
- **Also**: Body pose, Talk (lip sync), Blink

## Hair > Style

- **Colours of your own**: Hair colour

### Hair > Style: Hair (`hair`)

- Bald, with a shadow `baldShadow`
- Bob `bob`
- Swept spikes `spikes`
- Tufts under a bucket hat `bucketHat`
- Big teased mane `mane80s`
- Blunt bob, heavy fringe `bluntBob`
- Long hime cut `himeCut`
- Spiky hero cut `heroSpikes`
- Long wavy mane `wavyMane`
- Tomboy crop `tomboyCrop`
- Mullet `mullet`
- High ponytail `highPonytail`
- Pompadour `pompadour`
- Round afro `afro`
- Buzz cut `buzzCut`
- Slicked back `slickedBack`
- Long locs `locsLong`
- Short locs `locsShort`
- Goddess locs, curly ends `locsGoddess`
- Loc high-top on a fade `locsHighTop`
- 360 waves `waves360`
- Flat top on a fade `flatTop`
- High-top fade, sponge curls `spongeHighTop`: Blonde top
- TWA (short afro) `twa`
- Cornrows, straight back `cornrows`
- Cornrows, zigzag partings `cornrowsZigzag`
- Box braids `boxBraids`
- Two-strand twists on a fade `twistsFade`
- Free-form spiky twists `twistsSpiky`
- 90s curtains `curtains90s`: Frosted, Blue raspberry, Chestnut
- Man bun `manBun`
- Shaggy surfer mop `shaggySurfer`: Sun-bleached, Seaweed, Lifeguard red
- Emo side fringe `emoFringe`: Black, pink shine / Black, acid shine / Blood orange / Bleached
- Mohawk `mohawk`: Slime green, Hot pink, Jet black
- Liberty spikes `libertySpikes`: Arcade blue, Traffic cone, Grape soda
- Mop over the eyes `mopTop`: Mushroom, Lime sherbet, Midnight violet
- 40s victory rolls `victoryRolls`: Pin-up red, Atomic teal, Jet black
- XL high ponytail `ponytailXL`: Cotton candy, Solar gold, Espresso
- Blocky stepped hair `steppedBlocks`: Cartridge grey, Brick orange, Cyan block
- Twin drills `twinDrills`: Champagne, Royal magenta, Mint ice
- Space buns `spaceBuns`: Cyber blue, Black, Tangerine
- Pigtails `pigtails`: Honey, Grape, Espresso
- Ringlets `ringlets`: Strawberry, Electric plum, Jet black
- Wild long mane `wildMane`: Storm blue, White lightning, Raven
- Puffy 80s crop `puffCrop80s`: Frosted tips, Hot magenta, Teal rinse
- Long and straight, combed back `longStraight`: Chestnut, Mint, Ink blue, Peach
- Big curly perm `bigPerm`: Copper, Ultraviolet, Seafoam
- Pageboy bob, heavy fringe `pageboyBob`: Cherry cola, Blue-black, Acid lime
- Side ponytail `sideTail`: Bubblegum, Sandy, Midnight
- Undercut, swept to one side `undercutSweep`: Oxblood / Acid teal / Ink, violet shine / Peroxide
- Giant drill twin-tails `drillTails`: Ash blonde, Candy pink, Midnight blue, Lilac
- Giant spiky pigtails `spikyPigtails`: Traffic orange, Electric blue, Slime green
- Cat-ear mane `catMane`: Snow, ice shine / Tiger / Panther, magenta shine / Seafoam
- Side braid, antenna strand `braidAntenna`: Wheat gold, Cobalt, Rosewood, Silver
- Side braid over the shoulder `sideBraid`: Espresso, Copper, Lilac, Honey
- High side ponytail `highSideTail`: Tangerine, Mint, Plum, Chestnut
- Flipped bob `flippedBob`: Hot coral / Lagoon / Lime soda / Liquorice, pink shine
- Swept-up spikes `sweptUpSpikes`: Sun yellow, Violet, Fire red, Ice white
- Angular bob, long points `pointBob`: Ultramarine / Magenta / Copper, gold shine / Jade
- Long waves, centre parting `longWaves`: Rose gold, Seaweed, Butter, Indigo
- Choppy bob, long uneven bangs `choppyBob`: Petrol blue / Tomato / Orchid / Moss, yellow shine
- Short choppy pixie `choppyPixie`: Mango / Aqua / Raspberry / Graphite, mint shine
- Long and straight, heavy bangs `heavyBangsLong`: Raven, blue shine / Flamingo / Emerald / Amber
- Long spiky mane `spikyLong`: Silver / Crimson, gold shine / Ultraviolet / Sea green
- Shaggy layers, heavy bangs `shaggyLayers`: Burnt orange / Blueberry / Pistachio / Wine, pink shine
- Messy wavy bob, long side locks `wavyBobLocks`: Peach / Turquoise / Grape / Sand, lime shine
- Soft side part `softSidePart`: Denim blue / Paprika / Fern / Charcoal, lilac shine
- Bald, wild tufts `wildTufts`: Old white, Thundercloud violet, Ember, Ghost teal
- Thinning on top `thinningTop`: Steel grey, Snow white, Boot polish
- Bun at the back `lowBun`: Snow white, Salt and pepper, Cherry cola
- Short set curls `setCurls`: Blue rinse, Steel grey, Bubblegum

## Hair > Colour

- **Colourway** (`colors.hair`): Jet black, Espresso, Chestnut, Auburn, Copper, Honey blonde, Platinum, Silver, Bubblegum, Arcade blue, Slime green, Traffic cone, Grape soda, Cherry cola, Swimming pool, Lilac wash, Highlighter, Bleach over roots, Flamingo over midnight, Sunset, Seafoam over plum, Ink and ice, Steel grey, Salt and pepper, Snow white, Blue rinse
- **Sliders**: Hue 0° to 360°, Colour 0% to 100%, Light 5% to 100%
- **Colours of your own**: Hair light, Roots

## Clothes > Top

- **Finish** (`finishes.top`): Painted, Photo `photo`, Redraw `redraw`
- **Made of** (`clear.outer`) [with Top: Breastplate]: Its own, Clear glass `glass.clear`, Smoked glass `glass.smoke`, Cobalt glass `glass.cobalt`, Emerald glass `glass.emerald`, Ruby glass `glass.ruby`, Amber glass `glass.amber`
- **Colours of your own**: Main, Accent, Second, Jacket, Trim

### Clothes > Top: Top (`top`)

- Cropped track jacket `cropJacket`: fits small frame only
- Oversized tee `tee_boxy_oversized`: Cream, Butter yellow, Washed lavender, Night
- Pocket long-sleeve tee `tee_long_pocket`: Washed charcoal, Tangerine, Grape soda, Mint chip
- Stripe track jacket `jacket_track_stripe`: Teal, Tangerine, Signal red, Navy and gold
- Sequin track jacket `jacket_track_sequin`: Grape and white, Lagoon and hot pink, Gold and black, Cherry and mint
- Wool coat `coat_long`: Black / Oxblood, plum lapels / Moss, mustard lapels / Storm blue, rust lapels
- Colour-block windbreaker `jacket_windbreaker_colourblock`: Grey under red / Forest, navy and gold / Red, white and blue / Rain yellow
- Clear vinyl jacket `jacket_clear_vinyl`: White binding, cobalt zip / Bubblegum and lime / Tangerine and teal / Blackout and silver
- Basketball jersey `jersey_basketball_tank`: Comets navy, River Rats black, Away white, Street red
- Hockey jersey `jersey_hockey`: Walrus white, Walrus navy, Black and gold, Forest and cream
- Raglan sweatshirt `sweat_crewneck_raglan`: Pastel yellow / Black / Grey marl, navy sleeves / Cream, forest sleeves
- Pullover hoodie `hoodie_pullover_kangaroo`: Washed purple, Forest green, Charcoal, Heather grey
- Two-tone hoodie `hoodie_two_tone`: Forest, cream sleeves / Grape, lemon sleeves / Hot pink, black sleeves / Tangerine, teal sleeves
- Chunky patterned knit `knit_crewneck_chunky`: Cranberry, cream and forest / Cobalt, lemon and hot pink / Mint, grape and tangerine / Black, lime and magenta
- Shooting shirt `shirt_shooting_warmup`: Comets navy and gold, River Rats teal and black, Grape and jade, White and red
- Chambray button shirt `shirt_chambray_button`: Chambray blue / Bubblegum, lime buttons / Acid yellow, violet buttons / Teal, tangerine buttons
- Short-sleeved button shirt `shirt_short_button`: Cream, cream buttons / Mint, cherry buttons / Lilac, mustard buttons / Tangerine, teal buttons
- Short-sleeved button shirt, pocket pen `shirt_short_button_pen`: Cream, cream buttons / Mint, cherry buttons / Lilac, mustard buttons / Tangerine, teal buttons
- Star waistcoat `vest_waistcoat_stars`: Plum, lemon stars / Teal, coral stars / Tangerine, ink stars / Ink, aqua stars
- Diamond knit vest `vest_knit_argyle`: Moss and pink, Cobalt and lemon, Rust and sky, Lilac and grape
- Waistcoat with a shoulder cape `vest_caped`: Forest and tangerine, Cobalt and peach, Magenta and aqua, Ink and lime
- Tied flannel shirt `shirt_flannel_tied`: Red and cream over white, Teal and mustard over lilac, Hot pink and black over lemon, Cobalt and orange over white
- Cropped tee `top_crop_tee`: Acid lime, violet trim / Coral, teal trim / Ink, hot pink trim / White, black trim
- Cropped hoodie `top_crop_hoodie`: Lilac, lemon cords / Tomato, sky cords / Moss, tangerine cords / Heather grey
- Tube top `top_tube`: Cherry, pink bow / Turquoise, orange bow / Gold lamé, black bow / Black
- Crop tank `top_crop_tank`: Mint, plum binding / Tangerine, navy binding / Electric blue, lime binding / White rib
- Tied-front shirt `top_tied_shirt`: Lilac and lime check, Teal and mustard check, Black and hot pink check, Red gingham
- Cropped long-sleeve `top_crop_longsleeve`: Butter, cobalt ringer / Rust, aqua ringer / Bubblegum, cherry ringer / Black, white ringer
- Cropped sweater `top_crop_sweater`: Pistachio, Marigold and plum, Periwinkle, Oatmeal
- Lace V-neck top `top_lace_vneck`: White, white lace / Butter, lilac lace / Sea glass, cream lace / Black, red lace
- Cropped denim jacket `jacket_crop_denim`: Pink wash, gold buttons / Lilac wash, silver buttons / Seafoam, copper buttons / Classic blue wash
- Cropped bomber `jacket_crop_bomber`: Satin lilac, mint rib / Cherry, black rib / Mustard, cobalt rib / Flight olive, orange rib
- Bolero shrug `jacket_bolero`: Peach, raspberry edge / Sky, lemon edge / Black, red edge / Cream, rose cami
- Cropped moto jacket `jacket_crop_moto`: Oxblood, brass / Bubblegum patent, silver / Cobalt, gunmetal / Black, silver
- Cropped track top `jacket_crop_track`: Lime, purple panels / Sky, cherry panels / Teal, salmon panels / Black, white panels
- Cropped puffer `jacket_crop_puffer`: Highlighter, black trim / Ultraviolet, pink trim / Silver, orange trim / Black, black trim
- Underclothes: bra `under_bra`: Peach, plum trim / Mint, raspberry trim / Lemon, sky trim / White
- Underclothes: vest `under_vest`: White, Sky, Lemon, Mint
- Breastplate `armour_breastplate`: Steel / Dark worn steel / Gold / Bronze / Blued steel, gold straps / Red enamel, black straps / Verdigris, oxblood straps
- Breastplate with pauldrons `armour_breastplate_pauldrons`: Steel / Dark worn steel / Gold / Bronze / Blued steel, gold straps / Red enamel, black straps / Verdigris, oxblood straps
- Leather cuirass `armour_leather_cuirass`: Brown leather / Black leather / Oxblood, black straps / Tan, teal straps / Moss, rust straps
- Half plate `armour_half_plate`: Steel / Dark worn steel / Gold / Bronze / Blued steel, gold straps / Red enamel, black straps / Verdigris, oxblood straps
- Underclothes: bare chest `under_bare_chest`
- Tee over long sleeves `layeredTee`: fits large frame only
- Puffer vest `pufferVest`: fits mini frame only

## Clothes > Jacket

- **Finish** (`finishes.outer`) [with Jacket: Stripe track jacket]: Painted `painted`, Photo `photo`, Redraw
- **Plastic** (`clear.outer`) [with Jacket: Clear vinyl jacket]: Clear plastic `plastic.clear`, Smoke plastic `plastic.smoke`, Atomic purple `plastic.purple`, Jungle green `plastic.green`, Berry blue `plastic.blue`, Tangerine `plastic.orange`, Strawberry `plastic.pink`
- **Ready-made** (`colors.trim`) [with Jacket: Clear vinyl jacket]: Ice and cobalt, Bubblegum slicker, Smoke and silver, Grape soda and sherbet, Slime and chrome, Pool water and sunshine, Tangerine and teal, Strawberry and lime, Purple under orange, Pink on blackout, Mint cream and cherry, Blue raspberry and peach
- **Made of** (`clear.outer`) [with Jacket: Breastplate]: the same as Made of on Clothes > Top
- **Colours of your own**: Jacket, Trim, Accent, Main
- **Also**: Reset colours, Worn open, Use these on the whole outfit

### Clothes > Jacket: Jacket (`outer`)

- No jacket
- Stripe track jacket `jacket_track_stripe`: Teal, Tangerine, Signal red, Navy and gold
- Sequin track jacket `jacket_track_sequin`: Grape and white, Lagoon and hot pink, Gold and black, Cherry and mint
- Wool coat `coat_long`: Black / Oxblood, plum lapels / Moss, mustard lapels / Storm blue, rust lapels
- Colour-block windbreaker `jacket_windbreaker_colourblock`: Grey under red / Forest, navy and gold / Red, white and blue / Rain yellow
- Clear vinyl jacket `jacket_clear_vinyl`: White binding, cobalt zip / Bubblegum and lime / Tangerine and teal / Blackout and silver
- Star waistcoat `vest_waistcoat_stars`: Plum, lemon stars / Teal, coral stars / Tangerine, ink stars / Ink, aqua stars
- Diamond knit vest `vest_knit_argyle`: Moss and pink, Cobalt and lemon, Rust and sky, Lilac and grape
- Waistcoat with a shoulder cape `vest_caped`: Forest and tangerine, Cobalt and peach, Magenta and aqua, Ink and lime
- Cropped denim jacket `jacket_crop_denim`: Pink wash, gold buttons / Lilac wash, silver buttons / Seafoam, copper buttons / Classic blue wash
- Cropped bomber `jacket_crop_bomber`: Satin lilac, mint rib / Cherry, black rib / Mustard, cobalt rib / Flight olive, orange rib
- Bolero shrug `jacket_bolero`: Peach, raspberry edge / Sky, lemon edge / Black, red edge / Cream, rose cami
- Cropped moto jacket `jacket_crop_moto`: Oxblood, brass / Bubblegum patent, silver / Cobalt, gunmetal / Black, silver
- Cropped track top `jacket_crop_track`: Lime, purple panels / Sky, cherry panels / Teal, salmon panels / Black, white panels
- Cropped puffer `jacket_crop_puffer`: Highlighter, black trim / Ultraviolet, pink trim / Silver, orange trim / Black, black trim
- Breastplate `armour_breastplate`: Steel / Dark worn steel / Gold / Bronze / Blued steel, gold straps / Red enamel, black straps / Verdigris, oxblood straps
- Breastplate with pauldrons `armour_breastplate_pauldrons`: Steel / Dark worn steel / Gold / Bronze / Blued steel, gold straps / Red enamel, black straps / Verdigris, oxblood straps
- Leather cuirass `armour_leather_cuirass`: Brown leather / Black leather / Oxblood, black straps / Tan, teal straps / Moss, rust straps
- Glass half plate `armour_half_plate_glass`: Steel rims, Gold rims, Bronze rims, Silver rims

## Clothes > Bottoms

- **Finish** (`finishes.bottom`) [with Bottoms: Baggy wide jeans]: Painted `painted`, Photo `photo`, Redraw
- **Made of** (`clear.bottom`) [with Bottoms: Tassets]: the same as Made of on Clothes > Top
- **Colours of your own**: Main, Socks, Accent, Trim, Bottom trim, Bottom metal

### Clothes > Bottoms: Bottoms (`bottom`)

- Shorts and slouch socks `shortsAndSlouchSocks`: fits small frame only
- Baggy wide jeans `jeans_baggy_wide`: Wash blue, Indigo, Black
- Stripe track pants `pants_track_sidestripe`: Teal, Navy, Black and grey
- Sequin track pants `pants_track_sequin`: Grape and white, Lagoon and hot pink, Gold and black, Cherry and mint
- Cargo pants `pants_cargo_baggy`: Lilac, moss pockets / Safety orange, slate pockets / Teal, mustard pockets / Khaki
- Parachute pants `pants_parachute_shiny`: Ultraviolet, lime zips / Bubblegum, chrome / Tangerine, cobalt zips / Silver, black
- Flared jeans `jeans_flared`: Bottle green denim, pink stitch / Ice lilac denim / Rust denim, cream stitch / Mid wash
- Skinny jeans `jeans_skinny`: Acid pink / Cobalt, yellow stitch / White, black stitch / Black
- Leather trousers `pants_leather_slim`: Black / Oxblood / Bottle green, brass / Ultramarine
- Cuffed joggers `pants_jogger_cuffed`: Mint, grape cuffs / Mustard, navy cuffs / Hot pink, black cuffs / Heather grey
- Capri pants `pants_capri`: Seafoam, coral buttons / Tomato, navy buttons / Periwinkle, lemon buttons / Stone
- Baggy overalls `overalls_denim_baggy`: Pistachio, red stitch / Plum denim, gold / Cream, cobalt stitch / Mid-blue denim
- Overalls, one strap down `overalls_denim_strap_down`: Pistachio, red stitch / Plum denim, gold / Cream, cobalt stitch / Mid-blue denim
- Skater shorts `shorts_skater_baggy`: Brick, sky tape / Lime, purple tape / Charcoal, orange tape / Sand
- Short shorts `shorts_short`: Cherry, white binding / Turquoise, orange binding / Lilac, black binding / Gold satin, white binding
- Bike shorts `shorts_bike`: Electric blue, neon yellow / Magenta, teal / Coral, navy / Black, grey
- Pleated mini skirt `skirt_pleated_mini`: Mint, grape stripes / Tangerine, sky stripes / Hot pink, black stripes / Navy, white stripes
- Plaid mini skirt `skirt_plaid_mini`: Lilac tartan, lime / Teal tartan, tangerine / Bubblegum tartan, sky / Red tartan
- Denim mini skirt `skirt_denim_mini`: Ice wash, pink stitch / Cherry denim, gold / Black denim, lime stitch / Mid wash
- Flowy skirt `skirt_long_flowy`: Marigold, little white flowers / Ultraviolet, lemon flowers / Sea glass, coral flowers / Black, pale flowers
- Floral skater skirt `skirt_skater_floral`: White, violet blooms / Navy, peach blooms / Mint, red blooms / Black, yellow blooms
- Leggings `leggings_plain`: Grape, Acid lime, Hot coral, Black
- Striped leggings `leggings_striped`: Black and lemon, Mint and raspberry, Cobalt and tangerine, Black and white
- Underclothes: underwear `under_briefs`: Peach, plum band / Mint, raspberry band / Lemon, sky band / White
- Underclothes: boxer shorts `under_boxers`: Cobalt, tangerine stripe / Cherry, cream stripe / Lime, navy stripe / Grey marl, white stripe
- Tassets `armour_tassets`: Steel, charcoal hose / Dark worn steel, oxblood hose / Gold, black hose / Bronze, olive hose / Blued steel, slate hose / Red enamel, black hose / Verdigris, cream hose
- Tassets with mail `armour_tassets_mail`: Steel / Gold over steel mail / Bronze, bronze mail / Blued steel, gold mail / Verdigris
- Leather tassets with mail `armour_tassets_leather`: Black leather / Brown leather / Oxblood, brass mail / Tan, teal hose
- Baggy cargo trousers `baggyPants`: fits large frame only
- Long shorts `longShorts`: fits mini frame only

## Clothes > Shoes

- **Finish** (`finishes.shoes`) [with Shoes: Chunky sneakers]: Painted `painted`, Photo `photo`, Redraw
- **Colours of your own**: Main, Sole, Accent, Panel, Heel, Laces

### Clothes > Shoes: Shoes (`shoes`)

- Platform trainers `platform`
- Skate shoes `skate`
- High-tops `highTop`
- Chunky sneakers `shoe_sneaker_white_chunky`: White / gum, White / signal red, Cream / navy
- Low heels `shoe_heel_low`: Black patent / Cherry, black heel / Lilac, white heel / Teal, tan heel
- Work boots `shoe_work_boot_timber`: Wheat, Black, Chestnut
- Puffy skate shoes `shoe_skate_puffy`: Oxblood / cream, Slime / grape, Sky / tangerine, Bubblegum / teal
- Grind shoes `shoe_grind_plate`: Black / hazard yellow, Ice / hot magenta, Forest / safety orange, Violet / aqua
- Heel-wheel shoes `shoe_heel_wheel`: White / cherry / royal, Black / acid lime, Lilac / sunflower, Teal / coral
- Suede skate lows `shoe_skate_suede_low`: Pine / mustard, Grape / highlighter, Brick / turquoise, Butter / cobalt
- Skate mid-tops `shoe_skate_mid`: Black / petrol / white, Cream / flame / plum, Cobalt / lemon, Mint / raspberry
- Chunky runners `shoe_runner_chunky_2k`: Cherry / yolk / slate, Silver / laser blue, Ink / volt / ember, Peach / jade
- Quilted platform hi-tops `shoe_platform_hi_quilted`: Bone, Hot pink / black, Electric blue / orange, Moss / lilac
- Barefoot `shoe_barefoot`

## Clothes > Socks

- **Colours of your own**: Colour

### Clothes > Socks: Socks (`socks`)

- As the bottom wears them `plain`
- Crew socks `socks_crew_white`: White, Red, Black
- Opaque tights `tights_opaque`: Black, Plum, Bottle green, Mustard
- Greaves `armour_greaves`: Steel, Dark worn steel, Gold, Bronze, Blued steel, Red enamel, Verdigris

## Outfits > Looks

- **Look**: Planet tee, baggy jeans / Number tee, indigo jeans / Ghost tee, black jeans / Monsters tee (GET READY on the back), baggy jeans / Tiger tee, indigo jeans / ZOOT tee, black jeans / SLACKR logo tee (skate fall on the back), washed purple / SLACKR "BRB NEVER" tee, forest green / SLACKR "TOTALLY NOT TRYING" tee, charcoal / SLACKR hoodie (skate fall on the back), washed purple / SLACKR "BRB NEVER" hoodie, charcoal / Raglan sweatshirt, grey with navy sleeves, baggy jeans / SAVE THE JUNGLE sweatshirt, pastel yellow / RAINFOREST folk panel sweatshirt (on the back), black / SELECT FIGHTER tee, black / NO RULES skaters tee (NO WORRIES B-boy on the back), white / CYBER SPACE tee, black / BONKOS CLUB cereal tee, white / ZOOT tee with the city corner on the back, cream / MOMO FIZZ drink label tee, sage / MOMO FIZZ drink label tee, pink / One-ink collage tee, black / Jungle cat in a neon frame tee, washed grey / SAVE THE BIRDS pop-art tee, white / GO GREEN globe tee, white / Parrot in a patterned border tee, white / Neon iguana skeleton tee, black / Shark at sunset tee, bright blue / Roaring tiger face tee, orange / Three stacked tree frogs tee, black / Pocket long-sleeve tee, washed charcoal / Pocket long-sleeve tee, bone / Bug swarm all-over tee with the big beetle, white / Bug swarm all-over long-sleeve tee, black / Ball game all-over tee, neon orange (BASEBALL on the back) / Distressed black tee (bleach, holes, ripped hems) with the paint-drip skull / Distressed ultraviolet tee with the paint-drip skull / Grey and black tie-dye tee with the two dragons / Lemon and hot pink tie-dye tee with the two dragons / Aqua and violet tie-dye pocket long-sleeve tee / Pocket long-sleeve tee, tangerine / Bubblegum button shirt, lime buttons / Skeleton punk tee, black / Skeleton punk tee, cobalt / THE DENTS tee, distressed black / THE DENTS tee, mustard / Spray-stencil butterfly tee, white / Spray-stencil butterfly tee, mint / Hand-painted firecracker tee, white / Hand-painted firecracker tee, sky and lemon tie-dye / JUNO merch hoodie, black with hot pink hood and sleeves / GAO monster hoodie, forest with cream hood and sleeves / GAO monster hoodie, grape with lemon hood and sleeves / PRAISE THE BEAT knit, cranberry, cream and forest / PRAISE THE BEAT knit, cobalt, lemon and hot pink / Dragon crest knit, mint, grape and tangerine / Dragon crest knit, black, lime and magenta / White pocket tee, black wide trousers, black embroidered bucket hat, white mask / Patchwork knit (cherry, cream and forest), baggy jeans / Shard intarsia knit (cobalt, lemon and hot pink), track pants / Diamond knit on marled grey (cream and forest diamonds), baggy jeans / Diamond knit on marled bubblegum (lime and violet diamonds), baggy jeans / Fair isle knit (navy ground, rust and teal), baggy jeans / Fair isle knit (lilac ground, tangerine and mint), track pants / Drift jacquard knit (moss, tangerine and plum), baggy jeans / Chevron knit (black and bone), track pants / Chevron knit (violet and acid lime), baggy jeans / Firework burst knit (grape, cream and gold), baggy jeans / Pocket long-sleeve tee, baggy jeans, puffy skate shoes (slime and grape) / Track suit over a tee, heel-wheel shoes (lilac and sunflower) / Lilac pocket tee, tangerine wide trousers, cobalt bucket hat in lemon thread, hot pink mask / Stencil emblem hoodie, heather grey / GLOOP title screen hoodie, black / Chambray shirt with embroidered patches (CRASH! on the pocket) / Indigo button shirt / Ecru button shirt / COMETS 23 basketball jersey, baggy jeans / RIVER RATS 7 basketball jersey, track pants / Walrus hockey jersey (name and 31 behind), baggy jeans / Walrus hockey jersey, navy, track pants / COMETS shooting shirt, track pants / RIVER RATS shooting shirt (name and 7 behind), baggy jeans / Track suit, open over a tee / Track suit, zipped up / Tangerine track top, navy pants / Black and grey track suit over jeans / Bucket hat, medallion, tee and jeans / Track suit, snapback and medallion / Tangerine track top, snapback backwards / Beanie, number tee and jeans / Windbreaker open, jeans, beanie, boots / Windbreaker zipped, track pants, boots / Red, white and blue windbreaker, black jeans / Rain-yellow windbreaker zipped, jeans, black boots

## Outfits > Street JP


### Outfits > Street JP: Street JP (`print`)

- NO NAP tee, white (Street JP) `street_no_nap`
- NO NAP tee, bubblegum on cobalt (Street JP) `street_no_nap_pop`
- NO NAP tee, night shift on black (Street JP) `street_no_nap_night`
- Scrawl tee, cream (Street JP) `street_scrawl`
- Scrawl tee, blueprint on tangerine (Street JP) `street_scrawl_blue`
- Scrawl tee, lime on violet (Street JP) `street_scrawl_lime`
- Sticker bomb tee, black, a row on the back (Street JP) `street_sticker_bomb`
- Sticker bomb tee, candy on mint (Street JP) `street_sticker_bomb_candy`
- YOMO tag tee, white (Street JP) `street_tag_badge`
- YOMO tag tee, grape on lemon (Street JP) `street_tag_badge_grape`
- YOMO tag tee, fire on black (Street JP) `street_tag_badge_fire`
- Wall cat tee, white, the long wall on the back (Street JP) `street_wall_cat`
- Wall cat tee, dusk on peach (Street JP) `street_wall_cat_dusk`
- Wall cat tee, mint on black (Street JP) `street_wall_cat_mint`
- Sprayed oni tee, black (Street JP) `street_oni_spray`
- Sprayed oni tee, ember on white (Street JP) `street_oni_spray_ember`
- Sprayed oni tee, mint and violet on hot pink (Street JP) `street_oni_spray_mint`
- MOON SNAX tee, white (Street JP) `street_moon_snax`
- MOON SNAX tee, sunset on black (Street JP) `street_moon_snax_pink`
- MOON SNAX tee, late show on teal (Street JP) `street_moon_snax_mono`
- Stickers all over tee, white (Street JP)
- Stickers all over long sleeve, candy on lilac (Street JP)
- Sprayed oni hoodie, black with ember hood and sleeves (Street JP)
- Wall cat hoodie, plum (Street JP)
- Sticker bomb hoodie, lemon with cobalt hood and sleeves (Street JP)
- Violet and lemon track suit over the MOON SNAX tee (Street JP)
- Red and cream windbreaker over the NO NAP tee (Street JP)

## Outfits > Wizards

- **Wizards**: Pupil: star waistcoat, crumpled hat / Pupil: diamond vest, satchel of books / Pupil: hoodie, stargazer's cap, starry cape / Pupil: patchwork cape, star glasses / Rival: moto jacket, flask cape / Teacher: shoulder cape, wizard hat / Teacher of potions: gauntlets, goggles / Teacher of books: scholar's cap, monocle / Shopkeeper: diamond vest, bottles, bucket hat / Headteacher: shoulder cape, star hat, medal

## Extras > Hats

- **Made of** (`clear.head`) [with Hat: Sallet]: the same as Made of on Clothes > Top
- **Colours of your own**: Main, Accent, Trim, Metal

### Extras > Hats: Hat (`accessories.head`)

- No hat
- Bucket hat `hat_bucket_soft`: Denim, Black, Red
- Bucket hat, embroidered `hat_bucket_script`: Black, white thread / Cobalt, lemon thread / Tangerine, violet thread / Mint, hot pink thread
- Snapback `hat_snapback_flat`: Red, Navy and gold, Royal and tangerine
- Snapback, backwards `hat_snapback_flat_back`: Red, Navy and gold, Royal and tangerine
- Snapback, skull badge `hat_snapback_skull`: Black, bone white / Grape, toxic lime / Navy, arcade yellow / Concrete, bone white
- Cuffed beanie `hat_beanie_cuff`: White, Maroon, Yellow, Black
- Sallet `armour_sallet`: Steel, Dark worn steel, Gold, Bronze, Blued steel, Red enamel, Verdigris
- Propeller beanie `hat_propeller_beanie`: Red, yellow, blue / Lime, pink, white
- Alien antennae `hat_antennae`: Lime and pink, Silver and teal
- Top hat `hat_top`: Black, red ribbon / Grey, black ribbon / Plum, gold ribbon
- Dunce cone `hat_dunce_cone`: Paper, Party yellow
- Hatter's hat `hat_hatter`: Bottle green, plum ribbon / Plum, mustard ribbon / Rust, teal ribbon
- Fedora `hat_fedora_band`: Black, Cream, Mustard
- Wizard's hat `hat_wizard`: Midnight, gold stars / Plum, silver stars / Moss, cream stars
- UFO `hat_ufo`: Silver, green glass / Pink, blue glass
- Halo `hat_halo`: Gold, Silver
- Skull cap `hat_skull_cap`: Black, Navy, Olive
- Durag `hat_durag`: Black satin, Royal purple, Wave blue, Gold lamé
- Tied bandana `hat_bandana_tied`: Red, Navy, Black
- Cat-ear beanie `hat_beanie_cat_ears`: Black, pink ears / Lilac, cream ears / Orange tabby
- Rat ears `hat_rat_ears`: Quest brown, Grey, White
- King's crown `hat_crown_king`: Gold, ruby and sapphire / Silver, emerald and amethyst
- Queen's tiara `hat_tiara_queen`: Silver, sapphire / Gold, ruby / Rose gold, pearl
- Cooking pot `hat_cooking_pot`: Steel, Copper, Red enamel
- Conical straw hat `hat_rice_cone`: Straw, red strap / Pale straw, indigo strap
- Big bow `hat_bow_big`: Red, white dots / Teal, cream dots / Black, pink dots
- Devil's horns `hat_horns`: Red, Black
- Ram's horns `hat_horns_ram`: Bone, Dark horn
- Drinking hat `hat_drinking`: Yellow hat, red cans / White hat, blue cans
- Slime monster `hat_slime`: Green, Purple, Pink
- Squid `hat_squid`: Coral, Deep sea, Lime
- Brain `hat_brain`: Pink, Zombie green, Electric blue
- Traffic cone hat `hat_traffic_cone`: Black, yellow bands / Orange, white bands / Violet, lime bands / Teal, coral bands
- Burger hat `hat_burger`: Classic, Charcoal bun, Candy bun, Blue moon bun
- Striped stovepipe `hat_stovepipe_striped`: Blue, white stripes / Green, pink stripes / Purple, orange stripes / Black, lime stripes
- Captain's cap `hat_captain`: Purple, gold / Cream, navy, gold / Teal, silver / Hot pink, gold
- Mushroom cap `hat_mushroom`: Red, white spots / Violet, lime spots / Sky, butter spots / Black, pink spots
- Frog bucket hat `hat_frog_bucket`: Frog green, Poison blue, Strawberry, Golden
- Denim sun hat `hat_denim_sun`: Mid denim, tan thread / Black denim, red thread / Pink denim, white thread / Bleached mint, navy thread
- Brain visor `hat_brain_visor`: Pink, red visor / Zombie green, black visor / Electric blue, yellow visor / Lilac, mint visor
- Tall bowler `hat_bowler_tall`: Teal, plum and moss / Berry, navy and mustard / Black, cream and orange / Mustard, ink and sky
- Slouchy leather hat `hat_slouch_leather`: Cherry red, Ink black, Lilac, Lime
- Crumpled wizard's hat `hat_wizard_crumpled`: Rust, teal patches / Violet, lime patches / Petrol, coral patches / Mustard, plum patches
- Stargazer's floppy cap `hat_night_cap`: Cobalt and peach, Lagoon and coral, Forest and orange, Ink and lilac
- Scholar's square cap `hat_scholar`: Teal and tangerine, Aubergine and lime, Brick and sky, Charcoal and rose
- Butterfly clips `clip_butterflies`: Pink, sky, lemon / Lilac, mint, peach / Lime, UV, orange / Ice: white, sky, silver / Red, teal, lemon / Smoke, hot pink, lime
- Scrunchie `clip_scrunchie`: Hot pink, lemon dots / Teal, orange dots / UV velvet, lime dots / Denim blue, white dots / Lemon, red dots / Ink, sky dots
- Claw clip `clip_claw`: Tortoiseshell, Bubblegum shell, Sea glass shell, Grape soda shell, Lava shell, Lime shell
- Printed 80s headband `band_printed`: Hot pink, sky, lemon / Teal, orange, white / Ink, lime, hot pink / Lemon, UV, red / White, red, sky / UV, mint, orange
- Padded headband `band_padded`: Red satin, plain / Ink, hot pink dots / Sky, white dots / Lime, plain / Lilac, UV dots / Orange, teal dots
- Headscarf band with a bow `band_scarf_bow`: Buttercup / Cherry, white dots / Mint, lilac dots / Ink, hot pink dots / Sky, lemon dots
- Bobby pins `clip_bobby_pins`: Gold and hot pink, Silver and sky, Lime and UV, Gunmetal and red, Orange and teal
- Bat clips `clip_bats`: Ink, red eyes / UV, lime eyes / Hot pink, ink eyes / Bone, orange eyes / Teal, lemon eyes
- Skull clips `clip_skulls`: Bone / Hot pink, ink / Acid lime, UV / Ink, red eyes / Sky, white eyes
- Snap clips `clip_snaps`: Pink, lemon, sky / Lime, orange, UV / Red, white, teal / Lilac, mint, peach / Ink, silver, hot pink

## Extras > Glasses

- **Lenses** (`clear.face`) [with Glasses: Round wood glasses]: As made, Clear plastic `plastic.clear`, Smoke plastic `plastic.smoke`, Atomic purple `plastic.purple`, Jungle green `plastic.green`, Berry blue `plastic.blue`, Tangerine `plastic.orange`, Strawberry `plastic.pink`, Clear glass `glass.clear`, Smoked glass `glass.smoke`, Cobalt glass `glass.cobalt`, Emerald glass `glass.emerald`, Ruby glass `glass.ruby`, Amber glass `glass.amber`
- **Colours of your own**: Frame, Frame 2, Frame metal, Lens, Lens 2

### Extras > Glasses: Glasses (`accessories.face`)

- No glasses
- Round wood glasses `face_round_wood`: Ebony, walnut arms / Walnut, maple arms / Bone, rosewood arms / Matte black
- Flip-up shades `face_flip_shades`: Black wire, smoke / Gold wire, green / Silver wire, rose
- Swirl glasses `face_spiral_nerd`: Sky blue, Black, Bubblegum
- Tiny oval shades `face_tiny_oval`: Silver, smoke / Gold, rose / Silver, ice blue / Gold, amber
- Chunky shades `face_chunky_gold_arm`: Black, gold arms / Crystal, gold arms / Black, silver arms
- Fade square glasses `face_soft_square_fade`: Royal to aqua, Plum to rose, Smoke to clear
- Hex tortoiseshell glasses `face_hex_tortoise`: Tortoiseshell, Black, Clear honey
- Thick rectangle glasses `face_thick_rectangle`: Black / Tomato, black brow / Navy, cobalt brow / Mint, plum brow
- Paper 3D glasses `face_3d_paper`: White, red and cyan / Black, red and cyan / White, red and blue / White, magenta and green / White, red and green
- Paper 3D glasses, striped `face_3d_paper_stripe`: Blue and charcoal, Red and white, Black and yellow
- Paper 3D glasses, starry `face_3d_paper_stars`: Navy, gold stars / Black, silver stars / Purple, pink stars
- Rainbow lens glasses `face_3d_rainbow`: Black, White, Hot pink
- Shutter 3D visor `face_3d_shutter`: Black, LCD green / Grey, amber / Black, ice blue
- Half-moon glasses `face_half_moon`: Gold, plum tips / Silver, teal tips / Copper, cream tips
- Star glasses `face_star`: Lemon, violet lenses / Hot pink, aqua lenses / Cobalt, orange lenses / Mint, cherry lenses
- Monocle on a chain `face_monocle`: Gold, Silver, Copper
- Potion goggles, odd lenses `face_goggles_odd`: Brass, green and violet / Copper, aqua and orange / Steel, pink and lemon

## Extras > Masks

- **Colours of your own**: Cloth, Binding

### Extras > Masks: Mask (`accessories.face`)

- No mask
- Pleated face mask `mask_face_pleated`: White / Black / Hot pink, lime binding / Cobalt, lemon binding

## Jewels > Neck

- **Made of** (`clear.neck`) [with Necklace: Medallion chain]: Its own, Clear plastic `plastic.clear`, Smoke plastic `plastic.smoke`, Atomic purple `plastic.purple`, Jungle green `plastic.green`, Berry blue `plastic.blue`, Tangerine `plastic.orange`, Strawberry `plastic.pink`, Clear glass `glass.clear`, Smoked glass `glass.smoke`, Cobalt glass `glass.cobalt`, Emerald glass `glass.emerald`, Ruby glass `glass.ruby`, Amber glass `glass.amber`
- **Colours of your own**: Metal, Tie, Stripes, Necklace, Pendant, Second metal

### Jewels > Neck: Necklace (`accessories.neck`)

- None
- Medallion chain `neck_gold_medallion`: Gold, Silver
- Skinny tie `neck_tie_skinny`: Tangerine pinstripe / Teal, mustard stripes / Cherry, navy stripes / Lilac, mint stripes
- Long scarf, stars `neck_scarf_stars`: Cobalt, lemon stars / Tangerine, plum stars / Mint, cherry stars / Ink, aqua stars
- Long scarf, checks `neck_scarf_checks`: Pink and black, Lime and violet, Cream and teal, Orange and sky
- Long scarf, zigzags `neck_scarf_zigzag`: Teal, peach zigzags / Lilac, moss zigzags / Mustard, cobalt zigzags / Rust, mint zigzags
- Rosette badge `neck_badge_rosette`: Cherry and lemon, Cobalt and aqua, Violet and lime, Orange and cream
- Three pin badges `neck_badge_pins`: Pink and lemon, Teal and orange, Violet and mint, Red and sky
- Star medal on a ribbon `neck_badge_star_medal`: Cobalt, gold star / Magenta, silver star / Forest, copper star / Ink, aqua star
- Cuban chain `neck_cuban_chain`: Gold, Oil slick, Black chrome, Hot pink anodised, Pearl, Rose gold
- Rope chain `neck_rope_chain`: Gold, Electric blue, Copper, Oil slick, Acid lime
- Fine ball chain `neck_ball_chain`: Steel, Acid lime, Hot pink, Oil slick, Copper
- Cable chain `neck_cable_chain`: Silver, Brass, Electric blue, Black chrome, Pearl
- Box chain `neck_box_chain`: Gold, Gunmetal, Hot pink anodised, Oil slick, Rose gold
- Three chunky ball chains `neck_ball_stack`: Polished steel, Pearls, Oil slick, Black chrome, Bubblegum, Copper
- Five fine chains `neck_fine_five`: Gold, Rose gold, Oil slick, Electric blue, Pearl
- Layered trio: cuban, rope and a star `neck_layered_trio`: Gold on gold, ruby / Black chrome and lime / Oil slick and pearl / Rose gold and copper / Silver and hot pink
- Dog tags `neck_dog_tags`: Steel / Black chrome, oil-slick tags / Gold, gunmetal tags / Hot pink, pearl tags / Copper, brass tags / Lime, black tags
- Peace sign `neck_peace`: Silver, black enamel / Gold, sky enamel / Oil slick, hot pink / Black chrome, acid lime / Copper, cream / Electric blue, orange
- Kanji pendant: love `neck_kanji_ai`: Gold, red lacquer / Silver, black lacquer / Black chrome, acid lime / Oil slick, midnight / Rose gold, jade / Pearl, violet
- Kanji pendant: dream `neck_kanji_yume`: Gold, red lacquer / Silver, black lacquer / Black chrome, acid lime / Oil slick, midnight / Rose gold, jade / Pearl, violet
- Kanji pendant: strength `neck_kanji_chikara`: Gold, red lacquer / Silver, black lacquer / Black chrome, acid lime / Oil slick, midnight / Rose gold, jade / Pearl, violet
- Kanji pendant: dragon `neck_kanji_ryu`: Gold, red lacquer / Silver, black lacquer / Black chrome, acid lime / Oil slick, midnight / Rose gold, jade / Pearl, violet
- Kanji pendant: samurai `neck_kanji_samurai`: Gold, red lacquer / Silver, black lacquer / Black chrome, acid lime / Oil slick, midnight / Rose gold, jade / Pearl, violet
- Big star chain `neck_big_star`: Gold, ruby / Black chrome, acid stone / Oil slick, ice stone / Hot pink, lemon stone / Pearl, sapphire / Copper, teal stone
- Smiley charm `neck_smiley`: Silver, yellow / Black chrome, acid green / Oil slick, orange / Electric blue, lilac / Gold, mint / Hot pink, white
- Heart lock chain `neck_heart_lock`: Silver / Black chrome, hot pink lock / Gold, pearl lock / Oil slick / Gunmetal, copper lock / Electric blue, silver lock
- Pacifier necklace `neck_pacifier`: Hot pink, Acid green on lime beads, Sky on pearl beads, Orange on blue beads, UV purple on black beads, Lemon on pink beads
- Cowrie shell choker `neck_choker_cowrie`: Natural, Bubblegum, Sea glass, Black pearl, Sunset, Lilac
- Tattoo choker `neck_choker_tattoo`: Black, UV purple, Acid lime, Electric blue, Blood red, Hot pink
- Neon flower choker `neck_choker_flower`: Hot pink, Acid green, Orange, Sky blue, UV purple, Black daisies
- Studded choker `neck_choker_studded`: Black, silver studs / Acid lime, black chrome studs / Hot pink, gold studs / Electric blue, oil-slick studs / White, pearl studs / Blood red, gunmetal studs
- Spiked choker `neck_choker_spiked`: Black, silver spikes / UV purple, oil-slick spikes / White, gold spikes / Acid lime, black chrome spikes / Orange, gunmetal spikes
- Bat-wing choker with a heart lock `neck_choker_batwing`: Black, silver lock / Wine, gold lock / UV purple, oil-slick lock / White, black chrome lock / Hot pink, pearl lock

## Jewels > Own chains

- **Also**: + Add a necklace

## Jewels > Ears

- **Made of** (`clear.ears`) [with Earrings: Bamboo hoops]: the same as Made of on Jewels > Neck
- **Colours of your own**: Ear metal, Earring, Earring 2

### Jewels > Ears: Earrings (`accessories.ears`)

- None
- Bamboo hoops `ear_bamboo_hoop`: Gold, Hot pink lacquer, Black chrome, Acid lime, Rose gold, Silver
- Bamboo triangle hoops `ear_bamboo_triangle`: Gold, Electric blue, Gunmetal, Orange lacquer, Lilac
- Big hoops `ear_big_hoop`: Silver, Gold, UV purple, Hot pink, Black chrome, Teal
- Huggie hoops `ear_huggie`: Gold, Silver, Copper, Acid lime, Sky, Black chrome
- Cassette earrings `ear_drop_cassette`: Hot pink, sky label / Black, lemon label / Mint, orange label / Clear smoke, UV label / Lemon, red label
- Colour cube earrings `ear_drop_cube`: Black cube, red / White cube, hot pink / UV cube, teal / Lime cube, ink
- Lightning bolt earrings `ear_drop_bolt`: Lemon, red edge / Hot pink, ink edge / Sky, white edge / Acid lime, UV edge / White, orange edge
- Roller skate earrings `ear_drop_skate`: White, sky and star / Hot pink, lemon / Black, acid lime / Lilac, teal / Orange, white
- Peace sign earrings `ear_drop_peace`: Silver on black, Lemon on UV, White on hot pink, Ink on acid lime, Orange on teal
- Critter studs `ear_critter_stud`: Leaf green, Grape, Sky, Peach, Ghost white
- Ear cuffs `ear_cuff`: Silver, Gold, Black chrome, Hot pink, Electric blue

## Jewels > Wrists

- **Made of** (`clear.wrists`) [with Wrists: Slap bracelet]: the same as Made of on Jewels > Neck
- **Colours of your own**: Band, Band 2, Band metal

### Jewels > Wrists: Wrists (`accessories.wrists`)

- None
- Slap bracelet `wrist_slap`: Hot pink, lemon zigzag / Acid lime, UV zigzag / Ink, orange zigzag / Sky, white zigzag / Lilac, teal zigzag / Orange, ink zigzag
- Bead bracelets `wrist_beads`: Candy: pink, sky, lemon / Rave: lime, UV, orange / Seaside: teal, coral, sand / Ink, red, bone / Mint, lilac, peach
- Spiked cuffs `wrist_spiked_cuff`: Black leather, silver / Ox-blood, gold / White vinyl, hot pink spikes / UV purple, acid spikes / Teal, black chrome
- Pyramid-stud cuff `wrist_pyramid_cuff`: Black leather, silver / Red vinyl, gold / Sky, lemon studs / Bone, gunmetal / Hot pink, black chrome
- Jelly digital watch `wrist_jelly_watch`: Clear pink, lemon case / Clear sky, orange case / Clear lime, UV case / Smoke, red case / Clear lilac, mint case / Clear orange, teal case
- Bangles `wrist_bangles`: Ink enamel, red candy, gold / Teal, hot pink, silver / Lemon, UV, copper / White, sky, rose gold / Orange, lime, black chrome
- Jelly bands `wrist_jelly_bands`: Neon: pink, lime, orange / Cool: sky, UV, mint / Sweets: lemon, lilac, red / All black and one teal / White, hot pink, sky
- Friendship bracelet `wrist_friendship`: Sunset: red, orange, lemon / Sea: teal, sky, UV / Hot pink, ink, lime / Forest: green, brown, cream / Lilac, mint, peach
- Vambraces `armour_vambraces`: Steel / Dark worn steel / Gold, black straps / Bronze / Blued steel, gold rivets / Red enamel, gold rivets / Verdigris, oxblood straps / Black enamel, silver
- Short vambraces `armour_vambraces_short`: Steel / Dark worn steel / Gold, black straps / Bronze / Blued steel, gold rivets / Red enamel, gold rivets / Verdigris, oxblood straps / Black enamel, silver

## Jewels > Rings

- **Made of** (`clear.hands`) [with Rings: Mood ring]: the same as Made of on Jewels > Neck
- **Colours of your own**: Ring, Ring 2, Ring metal

### Jewels > Rings: Rings (`accessories.hands`)

- None
- Mood ring `ring_mood`: Teal to violet, silver / Amber to green, gold / Hot pink to sky, silver / Ink to blue, gunmetal / Lemon to red, copper
- Two-drop swirl ring `ring_swirl`: Hot pink and lemon, silver / Ink and bone, silver / UV and acid lime, gunmetal / Teal and orange, gold / Sky and red, silver
- Eyeball ring `ring_eyeball`: Acid green eye, silver / Blue eye, silver / Violet eye, black chrome / Amber eye, gold / Red eye, gunmetal
- Smiley ring `ring_smiley`: Hot pink, silver / Lemon, gold / Acid lime, UV grin / Sky, white grin / Orange, gunmetal
- Signet ring `ring_signet`: Gold, ink and star / Silver, red enamel / Rose gold, teal / Black chrome, UV / Copper, sky
- Chunky plastic rings `ring_chunky`: Hot pink and lime, Orange and UV, Sky and lemon, Red and teal, Lilac and mint
- Smiley and eyeball rings `ring_smiley_eyeball`: Lemon smiley, green eye / Hot pink smiley, pink eye / Lime smiley, lime eye / Sky smiley, sky eye
- Star gloves, flared cuffs `glove_star_cuff`: Plum, lemon stars / Teal, coral stars / Cream, cobalt stars / Cherry, mint stars
- Fingerless gloves, striped `glove_fingerless_stripes`: Lime and violet, Orange and sky, Pink and ink, Teal and cream
- Potion maker's gauntlets `glove_potion_gauntlets`: Tan, lime splashes / Oxblood, aqua splashes / Moss, pink splashes / Slate, orange splashes

## Jewels > Bags

- **Colours of your own**: Bag, Bag 2, Bag metal

### Jewels > Bags: Bags (`accessories.back`)

- None
- Colour-block bum bag `bag_bum_colourblock`: Jam and teal, Acid rave, Sky and orange, Black and lemon
- Mini suede backpack `bag_mini_backpack_suede`: Tan, Grape, Mint, Rust
- Patent mini backpack `bag_mini_backpack_patent`: Black, Cherry, Bubblegum, Lilac
- Round studded bag `bag_round_studded`: Black and steel, Oxblood and gold, White and pink, Cobalt and lime
- Cross-body belt pouch `bag_crossbody_pouch`: Saddle, Fire engine, Teal and orange, Violet and mint
- Satchel of books `bag_satchel_books`: Chestnut, teal books / Plum, lemon books / Moss, coral books / Cobalt, pink books
- Short cape, big star `cape_short_star`: Grape, lemon star / Tangerine, cobalt star / Teal, pink star / Ink, lime star
- Short cape, potion flask `cape_short_flask`: Cobalt, cream flask / Cherry, aqua flask / Moss, peach flask / Lilac, plum flask
- Short cape, patchwork `cape_short_patchwork`: Rust and sky, Pink and forest, Lemon and violet, Aqua and oxblood

## Jewels > Belts

- **Colours of your own**: Belt, Belt 2, Belt metal

### Jewels > Belts: Belts and straps (`accessories.waist`)

- None
- Studded belt `belt_studded`: Black and steel / White, pink studs / Red and gold / Violet, lime studs
- Star belt, big buckle `belt_star_buckle`: Black and white, Cobalt and lemon, Hot pink and black, Orange and teal
- Double wallet chain `chain_wallet_double`: Steel, Gold on tan, Pink and steel, Lime and violet
- Wallet chain with a dagger `chain_wallet_dagger`: Steel, Gold and oxblood, Ice, Toxic
- Leg strap with a heart `strap_leg_heart`: Black, red heart / Pink, lemon heart / White, sky heart / Violet, mint heart
- Thigh holster straps `strap_thigh_holster`: Olive and tan, Black and orange, Sky and lemon, Plum and mint
- Potion belt `belt_potions`: Tan, lime potion / Oxblood, sky potion / Ink, pink potion / Teal, orange potion

## Jewels > Hair

- **Colours of your own**: Jewel, Jewel 2, Jewel 3

### Jewels > Hair: Hair jewels (`accessories.locks`)

- None
- Cuffs on locs and braids `jewels_cuffs`: Gold, Silver, Copper, Hot pink chrome, Ice blue, Lime
- Rings on locs and braids `jewels_rings`: Gold, Silver, Copper, Hot pink chrome, Ice blue, Lime
- Beads on the ends `jewels_beads`: Gold, red and white / Candy / Red, gold and green / Clear and sky / Arcade / Wood and bone
- Cowrie shells and gold `jewels_shells`: Gold, Silver, Copper, Hot pink chrome, Ice blue, Lime

## Prints > Chest

- **Also**: Paint your chest print

### Prints > Chest: Chest print (`print`)

- None
- Ringed planet `ringedPlanet`
- Pixel ghost `pixelGhost`
- Big number 23 `bigNumber`
- Airbrush raccoons `airbrush_raccoons`
- Halftone bear `halftone_animal`
- ZOOT bubble letters `bubble_word`
- TURBO SNAIL racer `cartoon_racer`
- Paper-cup swipe and squiggle `cup_squiggle`
- YO! mascots `yo_mascots`
- VELVET MOTORS grin skull `grin_skull`
- Big-head kid over a giant shoe `shoe_jump`
- Wireframe dunk `wire_dunk`
- KOOKS sitcom grid `sitcom_grid`
- MOTOR CLUB checker race `checker_race`
- Monster lineup (front) `monster_lineup`
- Oops (pencil + ink blot) `oops`
- Tiger with Rawr and lightning `tiger_rawr`
- Etched sailboat on swells `etched_sailboat`
- SLACKR logo with the slacker `slackr_logo`
- SLACKR: BRB NEVER `slackr_brb_never`
- SLACKR: TOTALLY NOT TRYING `slackr_not_trying`
- SAVE THE JUNGLE: a painted tree in a doodled frame `rainforest_tree`
- SELECT FIGHTER: a character-select screen of our cast `select_fighter`
- CYBER SPACE: a kid surfing a keyboard over the globe `cyber_surfer`
- NO RULES: sticker letters and three skaters `no_rules_skaters`
- BONKOS CLUB: our own cereal mascot `cereal_club`
- MOMO FIZZ: a retro drink label `drink_label`
- One-ink collage `collage_one_ink`
- Jungle cat in a jagged neon frame `jungle_cat_frame`
- SAVE THE BIRDS: a pop-art grid of one bird `bird_pop_grid`
- GO GREEN: a globe growing trees `globe_trees`
- Parrot in a patterned border `border_parrot`
- Neon iguana skeleton `neon_iguana_bones`
- Shark at sunset `sunset_shark`
- Roaring tiger face `tiger_roar_face`
- Three tree frogs in a stack `frog_stack`
- The big beetle `hero_beetle`
- Ballpark (four kids on the diamond) `ballpark_kids`
- CRASH! (embroidered patches and a pocket word) `crash_patches`
- Stencil emblem (a bolt in a broken ring) `stencil_bolt_emblem`
- GLOOP title screen (START / CONTINUE) `title_screen_gloop`
- Big skull, paint poured over it `skull_paint_drip`
- Two dragons in a frame (line art) `dragon_pair_frame`
- Screaming skeleton punk (one halftone ink) `skeleton_punk_burst`
- THE DENTS (a worn red star) `red_star_dents`
- Spray-stencil butterfly in a pink halo `stencil_butterfly_halo`
- Hand-painted firecracker (KABOOM in a doodled ring) `firecracker_kaboom`
- JUNO chest mark (a star and the name in katakana) `juno_kana_mark`
- Chest pocket with a small woven patch `pocket_patch_mark`
- NO NAP sign, street sign `street_no_nap`
- NO NAP sign, bubblegum `street_no_nap_pop`
- NO NAP sign, night shift `street_no_nap_night`
- Scrawled notice, faded pink `street_scrawl`
- Scrawled notice, blueprint `street_scrawl_blue`
- Scrawled notice, highlighter `street_scrawl_lime`
- Sticker bomb, primary `street_sticker_bomb`
- Sticker bomb, candy `street_sticker_bomb_candy`
- YOMO tag sticker, park green `street_tag_badge`
- YOMO tag sticker, grape soda `street_tag_badge_grape`
- YOMO tag sticker, tangerine `street_tag_badge_fire`
- Wall cat, calico `street_wall_cat`
- Wall cat, dusk `street_wall_cat_dusk`
- Wall cat, mint wall `street_wall_cat_mint`
- Sprayed oni, concrete `street_oni_spray`
- Sprayed oni, ember `street_oni_spray_ember`
- Sprayed oni, mint on violet `street_oni_spray_mint`
- MOON SNAX poster, neon blue `street_moon_snax`
- MOON SNAX poster, hot pink `street_moon_snax_pink`
- MOON SNAX poster, late bus `street_moon_snax_mono`
- Skull in specs (big chest), black and white `skull_specs`
- Skull in specs (big chest), toxic lime `skull_specs_toxic`
- Skull in specs (big chest), arcade sunset `skull_specs_arcade`
- Skull in specs, 8-bit, black and white `skull_specs_8bit`
- Skull in specs, 8-bit, toxic lime `skull_specs_8bit_toxic`
- Skull in specs, 8-bit, arcade sunset `skull_specs_8bit_arcade`
- Skull in specs (small chest badge), black and white `skull_specs_mark`
- Skull in specs (small chest badge), toxic lime `skull_specs_toxic_mark`
- Skull in specs (small chest badge), arcade sunset `skull_specs_arcade_mark`
- COMETS 23 (basketball tank) `crest_comets_23`
- RIVER RATS 7 `crest_river_rats_7`
- Snarling walrus hockey crest `crest_walrus`
- PRAISE THE BEAT (a knight with drumsticks, knitted in) `knit_knight_beat`
- Dragon crest (a monster's face on a shield, knitted in) `knit_dragon_crest`
- Paint your own `own`

## Prints > Words

- **Word** (`print`): None, JUNO `word:JUNO`, COMETS `word:COMETS`, RIVER RATS `word:RIVER RATS`, ROOKIES `word:ROOKIES`, NIGHT SHIFT `word:NIGHT SHIFT`, ALL CITY `word:ALL CITY`, SIDE B `word:SIDE B`, HIGH SCORE `word:HIGH SCORE`, NO SLEEP `word:NO SLEEP`
- **Colours of your own**: Main, Accent, Second
- **Also**: Your own word, Use these on the whole outfit

## Prints > Back

- **Also**: Name, Number, Paint your back print

### Prints > Back: Back print (`backPrint`)

- None
- Name and number `name_number`
- Monster lineup (back): GET READY `monster_lineup_back`
- Jersey back number 23 `back_number_23`
- SLACKR back print: falling off the board `slackr_skate_back`
- RAINFOREST / IN DANGER: a folk-art jungle panel `rainforest_endangered_back`
- NO WORRIES: a big-hat B-boy (back print) `no_worries_back`
- City corner (back print) `city_corner_back`
- BASEBALL (the giant word, back) `baseball_word_back`
- Juno over a comic-panel collage (framed back panel) `juno_panel_back`
- GAO (a monster in a burst, framed back panel) `monster_burst_back`
- Sticker row, primary `street_sticker_row`
- Sticker row, candy `street_sticker_row_candy`
- Wall cat, long wall, calico `street_wall_cat_long`
- Wall cat, long wall, dusk `street_wall_cat_long_dusk`
- Paint your own `own`

## Prints > All over

- **Pattern** (`allOver`): None / Bug swarm (all-over) `bug_swarm_tile` / Ball game confetti (all-over) `ball_game_tile` / Stickers (all-over), primary `street_sticker_tile` / Stickers (all-over), candy `street_sticker_tile_candy` / Patchwork knit: ridges, waves and blobs (all-over) `knit_patchwork_ridge` / Intarsia knit in diagonal shards (all-over) `knit_shard_intarsia` / Diamonds on marled yarn (all-over) `knit_diamond_grey` / Fair isle bands: stepped diamonds, zigzags, crosses (all-over) `knit_fairisle_southwest` / Jacquard in soft drifting shapes (all-over) `knit_jacquard_drift` / Bold zigzag chevrons in flecked yarn (all-over) `knit_chevron_mono` / Firework bursts (all-over) `knit_burst`
- **Colours of your own**: Main, Accent, Second
- **Also**: Use these on the whole outfit

## Prints > Treatment

- **Treatment** (`treatment`): None, Distressed `distressed`, Tie-dye `tie_dye`
- **Colours of your own**: Main
- **Also**: Use these on the whole outfit

## Prints > Sleeve

- **Sleeve print** (`sleevePrint`) [with Change into: Pocket long-sleeve tee]: None / Sleeve print: a mascot, JUNO down the arm in katakana, a barcode `sleeve_juno_kana` / Sleeve: signs down the arm, street sign `street_sleeve_signs` / Sleeve: signs down the arm, pink `street_sleeve_signs_pink` / Sleeve: skull in specs and falling pixels, black and white `skull_specs_sleeve` / Sleeve: skull in specs and falling pixels, toxic lime `skull_specs_sleeve_toxic` / Sleeve: skull in specs and falling pixels, arcade sunset `skull_specs_sleeve_arcade`

## In the kit, not met on the pages

- Glass breastplate `armour_breastplate_glass`: slot `top`
- Glass breastplate with pauldrons `armour_breastplate_pauldrons_glass`: slot `top`
- Necklaces (your own) `neck_necklaces`: slot `neck`

## Skin colours

- **Skin (`skin`)**: Porcelain `porcelain`, Fair `fair`, Light `light`, Tan `tan`, Medium brown `medium`, Brown `brown`, Deep brown `deepBrown`, Deep `deep`, Darkest brown `darkest`, Pale teal (zombie) `zombieTeal`, Mint green `mint`, Slate blue-grey `slate`, Lavender `lavender`, Sky blue `sky`, Ash grey `ash`, Red (devil) `devil`, Gold `gold`

## Hair colourways

- **Hair**: Jet black, Espresso, Chestnut, Auburn, Copper, Honey blonde, Platinum, Silver, Bubblegum, Arcade blue, Slime green, Traffic cone, Grape soda, Cherry cola, Swimming pool, Lilac wash, Highlighter, Bleach over roots, Flamingo over midnight, Sunset, Seafoam over plum, Ink and ice, Steel grey, Salt and pepper, Snow white, Blue rinse

## Moods

Every character file carries a face for each.

- **Mood**: joy, contentment, amusement, laughter, love, adoration, pride, relief, excitement, hope, triumph, surprise, awe, shock, disbelief, confusion, curiosity, thinking, boredom, sleepiness, exhaustion, shyness, embarrassment, guilt, shame, nostalgia, longing, loneliness, sadness, grief, crying, worry, anxiety, nervousLaugh, fear, terror, pain, dizzy, disgust, contempt, annoyance, frustration, anger, rage, determination, smug, mischief, flirtyWink, pout, sulk, deadpan, unimpressed, wonder, aghast, stunned, cheer, strain, serene, manicGrin, sharkRage, tease, resolve, spirited, smugGlow, suspicious, sly, menace, glower, haggard, grubby, munching, joyTears, bawling, jitters, startled, blankStare, nervousSmile, panic, shocked, drained, catCheer, strainPucker, flatDeadpan, hollowDread

## Backdrops of the preview and pictures

- **Backdrop**: Dark `dark`, Light `light`, PoMo `pomo`, Swirl `swirl`, Blue Skies `blueSkies`, Tag Wall `tagWall`, Loop Hills `loopHills`, Polygon Dusk `polygonDusk`, Arcade `arcade`, Sunset Grid `sunsetGrid`, Doodle Folder `doodleFolder`, Test Card `testCard`, Holo Foil `holoFoil`, Skate Park `skatePark`
