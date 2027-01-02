# Monsters

Each kind has its own skeleton, parts, colours and moves. The design is a `MonsterDesign` (`packages/monster_kit`).

## Spider (`spider`)

- **Ready-made**: Lemon Crab, Golden Weaver, Sea Stilts, Pond Strider, Mirror Orb, Jewel Orb, Peacock Jumper, Red Button, Garden Writer, Cobalt Tarantula, Banded Ghost, Lime Leaper, Woolly Orb, Widow, Wolf Hunter, Ant Mimic, Reef Paddler, Cave Crusher, Huntsman, Neon Brute
- **Colourways**: Lemon Sherbet, Wasp Signal, Cobalt Night, Peacock Opal, Glass Ghost, Coral Reef, Abyss Glow, Ember, Mint Chocolate, Bubblegum Goth, Lilac Dusk, Rust and Patina, Toxic Lime, Ivory Wool, Sunset Stripe, Moss Agate, Arctic, Candy Widow, Neon Arcade, Golden Silk
- **Moves**: Idle (loop) `idle` / Battle idle (loop) `battleIdle` / Walk (loop) `walk` / Run (loop) `run` / Bite (once) `attack` / Web shot (once) `castMagic` / Leg spear, heavy (once) `legSpear` / Leg jab, quick (once) `legJab` / Leg scythe, hits everyone (once) `legScythe` / Venom spray over everyone (once) `venomSpray` / Drum for help (once) `drumCall` / Hit (once) `hit` / Guard (loop) `guard` / Dodge, side skitter (once) `dodge` / Knocked out, flips over (once) `ko` / Victory (loop) `victory`

## Spider: Body > Shape

- **Front section** (`parts.carapace`): Round dome `dome`, Big-eyed box `box`, Broad and low `broad`, Long and narrow `narrow`, Small bead `bead`, Flat wedge `wedge`
- **Waist** (`parts.waist`): Short `short`, Long and thin `long`
- **Abdomen** (`parts.abdomen`): Egg `egg`, Ball `ball`, Long `long`, Shield `shield`, Teardrop `teardrop`, Flat oval `flat`, Tiny nub `tiny`
- **Display fan** (`parts.fan`): None `none`, Fan `fan`
- **Hair** (`parts.hair`): Smooth `smooth`, Fuzzy `fuzzy`, Shaggy `shaggy`, Bristles `bristly`

## Spider: Body > Sizes

- **Sliders**: Size 0.15 m to 3.00 m, Front section size 60% to 160%, Abdomen size 40% to 180%

## Spider: Body > Markings

- **Front markings** (`parts.carapaceMark`): Plain `plain`, Dark eye patch `eyePatch`, Two stripes `stripes`, Fiddle mark `violin`, Pale rim `rim`, Rays `rays`
- **Abdomen pattern** (`parts.pattern`): Plain `plain`, Spots `spots`, Zigzag bars `zigzag`, Bands `bands`, Mirror plates `mirror`, Centre stripe `stripe`, Scrollwork `filigree`, Speckle `speckle`, Blocks `blocks`, Hourglass `hourglass`, Leaf mark `folium`

## Spider: Legs > Legs

- **Number of legs** (`parts.legCount`): Eight `8`, Six `6`, Ten `10`, Four `4`, Twelve `12`
- **Leg type** (`parts.legType`): Slender `slender`, Stilts `stilts`, Furry `furry`, Spiny `spiny`, Knobbed joints `knobbed`, Hooked tips `hooked`, Paddles `paddle`, Stout `stout`
- **Front legs** (`parts.frontLegs`): Like the rest `same`, Long reach `long`, Heavy `heavy`, Held up as feelers `feelers`
- **Stance** (`parts.stance`): Arched `arched`, Sideways (crab) `sideways`, Low and wide `low`, Tall `tall`

## Spider: Legs > Leg look

- **Leg markings** (`parts.legMarks`): Plain `plain`, Joint rings `rings`, Dark tips `tips`, Bands `bands`, Two-tone `twoTone`
- **Leg finish** (`parts.legFinish`): Solid `solid`, Clear `glass`
- **Sliders**: Leg length 50% to 240%, Leg thickness 40% to 220%

## Spider: Eyes & jaws > Eyes

- **Eyes** (`parts.eyes`): Two rows of four `orb` / Two big, six small `jumper` / Row on a ridge `crab` / Six in pairs `six` / Turret `tower` / Two big `twoBig` / Cluster of twelve `cluster`
- **Eye look** (`parts.eyeLook`): Glossy `gloss`, Jewel ring `jewel`, Glowing `glow`, Milky `milky`

## Spider: Eyes & jaws > Jaws

- **Jaws** (`parts.jaws`): Small `small`, Stout `stout`, Long `long`, Tusks `tusks`, Crushers `crushers`, Beak `beak`
- **Feelers** (`parts.palps`): Short `short`, Clubs `clubs`, Long `long`, None `none`
- **Sliders**: Jaw size 50% to 200%

## Spider: Colours > Colourway

- **Leg finish** (`parts.legFinish`): Solid `solid`, Clear `glass`

## Spider: Colours > Colours

- **Colours of your own**: Front section, Abdomen, Pattern, Legs, Leg markings, Eyes, Jaws, Shimmer

## Bat (`bat`)

- **Ready-made**: Fruit Bat, Flying Fox, Long-eared Bat, Horseshoe Bat, Vampire Bat, Leaf-nosed Bat, Spear-nosed Bat, Trident Bat, Tube-nosed Bat, Free-tailed Bat, Mouse-tailed Bat, Bulldog Bat, Hoary Bat, Ghost Bat, Bent-wing Bat, Sheath-tailed Bat, Spotted Bat, Candy Pipistrelle, Night Terror, Red Bat
- **Colourways**: Cocoa Dusk, Ember Fox, Frost Moth, Midnight Plum, Lantern Moss, Paper Ghost, Rust Belt, Glacier, Candy Floss, Volcanic, Golden Mantle, Teal Lagoon, Hoarfrost, Blood Orange, Neon Arcade, Mustard Velvet, Ink and Bone, Pistachio, Copper Moon, Spotted Night
- **Moves**: Idle, hanging upside-down (loop) `idle` / Idle flying, hover (loop) `hover` / Battle idle (loop) `battleIdle` / Fly (loop) `fly` / Glide (loop) `glide` / Crawl on the wrists (loop) `crawl` / Bite (once) `attack` / Screech, sonar blast (once) `castMagic` / Swoop, a heavy dive, feet first (once) `swoop` / Wing slap, quick (once) `wingSlap` / Gust, three great beats at everybody (once) `gust` / Dizzy song, confuses (once) `dizzySong` / Calls for help, shrieking up high (once) `callColony` / Dark flare, a power-up (once) `darkFlare` / Hit (once) `hit` / Guard, wrapped in its wings (loop) `guard` / Dodge, barrel roll (once) `dodge` / Knocked out, falls (once) `ko` / Victory, a flip (loop) `victory`

## Bat: Head > Head

- **Head** (`parts.head`): Round `round`, Fox muzzle `fox`, Pug `pug`, Pointed snout `snout`, Domed `dome`, Bulldog jowls `bulldog`
- **Eyes** (`parts.eyes`): Beady `beady`, Tiny `tiny`, Big `big`, Huge `huge`
- **Eye look** (`parts.eyeLook`): Glossy `gloss`, Ringed `ringed`, Glowing `glow`, Milky `milky`

## Bat: Head > Ears & nose

- **Ears** (`parts.ears`): Pointed `pointed`, Rounded `rounded`, Very long `long`, Funnel `funnel`, Small `small`, Joined `joined`, Ribbed `ribbed`
- **Tragus** (`parts.tragus`): None `none`, Simple spike `simple`, Broad `broad`, Long `long`, Serrated `serrated`
- **Nose** (`parts.nose`): Plain `plain`, Dog nose `dog`, Tubes `tube`, Small leaf `leaf`, Spear `spear`, Trident `trident`, Horseshoe `horseshoe`, Flat pad `pad`
- **Teeth** (`parts.teeth`): Hidden `hidden`, Fangs `fangs`, Long fangs `long`, Sabres `sabre`, Tusks `tusks`, Jagged row `jagged`

## Bat: Head > Sizes

- **Sliders**: Head size 70% to 150%, Ear size 50% to 200%, Nose size 60% to 180%, Fang length 50% to 200%

## Bat: Wings > Wings

- **Wing shape** (`parts.wingShape`): Standard `standard`, Broad `broad`, Long and narrow `narrow`, Bent tips `bent`, Big and broad `fox`
- **Wing edge** (`parts.wingEdge`): Smooth `smooth`, Scalloped `scalloped`, Ragged `ragged`
- **Thumbs** (`parts.thumb`): Small `small`, Hooked claw `claw`, Long spur `spur`
- **Sliders**: Wingspan 0.25 m to 5.00 m, Wing width 75% to 135%

## Bat: Wings > Wing look

- **Wing markings** (`parts.membraneLook`): Plain `plain`, Veined `veined`, Spotted `spotted`, Pale edge `edge`, Dark tips `dark`
- **Wing finish** (`parts.membrane`): Solid `solid`, See-through `sheer`

## Bat: Body > Body

- **Build** (`parts.build`): Slim `slim`, Stocky `stocky`, Round `round`, Long `long`
- **Fur** (`parts.fur`): Short `short`, Shaggy `shaggy`, Ruff `ruff`, Woolly `woolly`, Bare skin `bare`
- **Fur markings** (`parts.furLook`): Plain `plain`, Two-tone `twoTone`, Frosted tips `frosted`, Mantle `mantle`, Back stripe `stripe`, Shoulder spots `epaulettes`

## Bat: Body > Tail & feet

- **Tail** (`parts.tail`): Long, in membrane `enclosed` / None `none` / Short `short` / Sheath `sheath` / Free tip `free` / Long and thin `mouse`
- **Feet** (`parts.feet`): Small `small`, Big talons `talons`

## Bat: Body > Sizes

- **Sliders**: Body size 70% to 150%, Leg length 70% to 150%, Tail length 50% to 160%

## Bat: Colours > Colourway

- **Wing finish** (`parts.membrane`): Solid `solid`, See-through `sheer`

## Bat: Colours > Colours

- **Colours of your own**: Fur, Belly fur, Markings, Face and ears, Wing membrane, Wing bones, Eyes, Inside ears and mouth

## Rat (`rat`)

- **Ready-made**: Brown Rat, Roof Rat, Wood Rat, Rice Rat, Pocket Gopher, Pocket Mouse, Kangaroo Rat, Kangaroo Mouse, Giant Pouched Rat, Woolly Rat, Giant Forest Rat, Giant Ground Rat, Tree Rat, Coypu, Hopping Rat, Lab Rat, Hooded Rat, Dumbo Rat, Rex Rat, Hairless Rat, Manx Rat, Dwarf Rat, Dalmatian Rat, Blaze Rat, Plague King, Masked Rat
- **Colourways**: Sewer Brown, Tangerine Dream, Ink Hood, Mint Choc, Blueberry Smoke, Rust and Cream, Toxic Waste, Bubblegum, Desert Sand, Charcoal Ember, Silver Fox, Plum Velvet, Swamp Coypu, Cinnamon Toast, Midnight Neon, Siamese Cream, Moss Woolly, Lab White
- **Moves**: Idle, sniffing (loop) `idle` / Battle idle, alert (loop) `battleIdle` / Walk (loop) `walk` / Run (loop) `run` / Creep, cautious (loop) `creep` / Investigate, rearing up (loop) `sniff` / Relaxed, lying down (loop) `rest` / Happy, bruxing (loop) `happy` / Nervous (loop) `nervous` / Startled, frozen (loop) `scared` / Irritated, tail lashing (loop) `irritated` / Aggressive, arched back (loop) `threat` / Sick, hunched (loop) `sick` / Bite (once) `attack` / Squeal, a shriek (once) `castMagic` / Pounce, a heavy leap (once) `pounce` / Scratch, two quick rakes (once) `scratch` / Filthy shake, poisons everybody (once) `filthShake` / Calls for help, sitting up (once) `callPack` / Hit (once) `hit` / Guard, curled up (loop) `guard` / Dodge, a hop aside (once) `dodge` / Knocked out, keels over (once) `ko` / Victory, hops on its hind legs (loop) `victory`

## Rat: Head > Head

- **Head** (`parts.head`): Pointed `pointed`, Blunt `blunt`, Broad `broad`, Round `round`, Cheek pouches `pouched`
- **Nose** (`parts.nose`): Small `small`, Button `button`, Broad `broad`, Split `split`
- **Eyes** (`parts.eyes`): Standard `standard`, Small `small`, Big `big`, Bulging `bulging`
- **Eye look** (`parts.eyeLook`): Glossy dark `glossy`, Bright colour `bright`, Odd-eyed `oddEyed`, Glowing `glow`

## Rat: Head > Ears & teeth

- **Ears** (`parts.ears`): Standard `standard`, Round `round`, Large `large`, Tall `tall`, Small `small`, Dumbo `dumbo`
- **Teeth** (`parts.teeth`): Incisors `standard`, Hidden `hidden`, Buck teeth `buck`, Big incisors `big`, Overgrown `long`
- **Whiskers** (`parts.whiskers`): Long `long`, Short `short`, Wild `wild`, Droopy `droopy`, None `none`

## Rat: Head > Sizes

- **Sliders**: Head size 75% to 140%, Ear size 50% to 200%, Whisker length 50% to 180%, Tooth length 50% to 200%

## Rat: Body > Body

- **Build** (`parts.build`): Standard `standard`, Slender `slender`, Heavy `heavy`, Round `round`, Long `long`
- **Coat** (`parts.coat`): Smooth `smooth`, Shaggy `shaggy`, Coarse `coarse`, Woolly `woolly`, Rex (curly) `rex`, Double rex (patchy) `doubleRex`, Hairless `hairless`

## Rat: Body > Markings

- **Markings** (`parts.marking`): Self (one colour) `self`, Hooded `hooded`, Capped `capped`, Berkshire `berkshire`, Irish `irish`, Variegated `variegated`, Dalmatian `dalmatian`, Roan `roan`, Blaze `blaze`, Masked `masked`, Himalayan `himalayan`
- **Fur finish** (`parts.furLook`): Plain `plain`, Agouti (ticked) `agouti`, Silvered `silvered`

## Rat: Body > Sizes

- **Sliders**: Length 0.08 m to 1.20 m, Body bulk 75% to 140%

## Rat: Legs & tail > Legs

- **Legs** (`parts.legs`): Standard `standard`, Long `long`, Short `short`, Kangaroo hind legs `kangaroo`, Digging claws `digger`
- **Sliders**: Leg length 70% to 140%

## Rat: Legs & tail > Tail

- **Tail** (`parts.tail`): Long `long`, Short `short`, Thick `thick`, Tufted tip `tufted`, Bushy `bushy`, None (manx) `none`
- **Tail look** (`parts.tailLook`): Plain `plain`, Ringed `ringed`, Pale tip `tip`, Two-tone `twoTone`
- **Sliders**: Tail length 30% to 160%

## Rat: Colours > Colours

- **Colours of your own**: Fur, Belly, Markings, Skin (ears, nose, feet, tail), Eyes, Teeth, Claws, Whiskers, Inside ears and mouth

## Dog (`dog`)

- **Ready-made**: Golden Dog, Black and Tan Guard, White Bulldog, White Pup, Old Black Dog, Yellow Dog, Scruffy Terrier, Lean Runner, Low Rider, Pocket Pup, Snow Fox Dog, Spotted Coach Dog, Woolly Water Dog, Lightning Hound
- **Colourways**: Biscuit, Golden, Black and Tan, White, Yellow, Old Black, Midnight Teal, Strawberry Milk, Rust and Slate, Honey Plum, Moss and Cream, Cocoa Mint, Snow and Ink
- **Moves**: Idle, standing (loop) `idle` / Battle idle, braced (loop) `battleIdle` / Walk (loop) `walk` / Trot (loop) `trot` / Run, a gallop (loop) `run` / Creep, stalking low (loop) `creep` / Sniff the ground (loop) `sniff` / Sit (loop) `sit` / Lie down, head up (loop) `lie` / Rest, lying on one hip (loop) `rest` / Sleep, head on its paws (loop) `sleep` / Bark (loop) `bark` / Happy, tail wagging (loop) `happy` / Scratch behind its ear (loop) `scratch` / Beg, sat up (loop) `beg` / Nervous (loop) `nervous` / Scared, cowering (loop) `scared` / Irritated (loop) `irritated` / Snarl (loop) `threat` / Sick, head hanging (loop) `sick` / Bite (once) `attack` / Howl (once) `castMagic` / Hit (once) `hit` / Guard, braced low (loop) `guard` / Dodge, a hop aside (once) `dodge` / Knocked out, falls on its side (once) `ko` / Victory, a play bow and a bounce (loop) `victory`

## Dog: Head > Head

- **Head** (`parts.head`): Standard `standard`, Long and narrow `long`, Blocky `blocky`, Short-nosed `short`, Pointed `fox`
- **Eyes** (`parts.eyes`): Standard `standard`, Small `small`, Big `big`, Round `round`

## Dog: Head > Ears

- **Ears** (`parts.ears`): Pricked `prick` / Tipped over `tipped` / Button (folded forward) `button` / Rose (folded back) `rose` / Drop `drop` / Long hanging `long` / Bat (big, upright) `bat`

## Dog: Head > Sizes

- **Sliders**: Head size 80% to 135%, Muzzle length 60% to 150%, Ear size 60% to 160%, Neck length 70% to 140%

## Dog: Body > Body

- **Build** (`parts.build`): Standard `standard`, Slender `slender`, Heavy `heavy`, Long and low `longLow`, Small and round `small`
- **Coat** (`parts.coat`): Short `short`, Medium `medium`, Long `long`, Wiry `wire`, Curly `curly`

## Dog: Body > Markings

- **Pattern** (`parts.pattern`): Solid `solid`, Patches `patches`, Saddle `saddle`, Spots `spots`, Brindle `brindle`, Coloured head and ears `cap`
- **Points** (`parts.points`): None `none`, Socks `socks`, Blaze and chest `blaze`, Dark mask `mask`, Tan points `tan`, Greying muzzle `frost`

## Dog: Body > Collar

- **Collar** (`parts.collar`): None `none`, Collar `plain`, Collar and tag `tag`, Studded collar `studded`, Chain collar `chain`, Bandana `bandana`

## Dog: Body > Sizes

- **Sliders**: Size 0.18 m to 1.00 m, Body bulk 75% to 140%, Body length 80% to 130%

## Dog: Legs & tail > Legs

- **Sliders**: Leg length 70% to 130%

## Dog: Legs & tail > Tail

- **Tail** (`parts.tail`): Straight `otter`, Sickle (carried up) `sickle`, Curled over the back `curled`, Whip `whip`, Plume `plume`, Bobtail `bob`, Corkscrew `screw`
- **Sliders**: Tail length 50% to 150%

## Dog: Element > Skin

- **Element skin** (`parts.elementSkin`): None `none`, Electric: an old lightning scar `electricScars`

## Dog: Element > Parts

- **Element parts** (`parts.elementParts`): None `none` / Electric: sparks between its teeth `electricBite` / Electric: scruff rises when it fights `electricBristles` / Electric: current runs up its back into its bite `electricCrackle` / Electric: scruff, back and teeth `electricStorm`
- **Sliders**: Spark and light size 50% to 180%

## Dog: Element > Effect

- **Element effect** (`parts.elementEffect`): None `none`, Electric: a spark off it now and then `electricSparks`

## Dog: Colours > Colours

- **Colours of your own**: Coat, Pattern, Underside, Nose and pads, Eyes, Claws, Tongue and mouth, Points, Tag and studs, Collar

## Dog: Element > Colours

- **Colours of your own**: Element glow, Element, brightest

## Cat (`cat`)

- **Ready-made**: Black Cat, Marmalade Tom, Ginger and White, Brown Tabby, Calico, Round Grey, Cream Longhair, Tabby Kitten, Temple Cat, Folded Ears, Alley Boss, Ember Prowler, Curly Cat, Fire Cat, Burning Panther
- **Colourways**: Midnight, Marmalade, Brown Tabby, Calico, Slate, Cream, Violet Hour, Lagoon, Bubblegum, Ember, Soot
- **Moves**: Idle, standing (loop) `idle` / Battle idle, tail lashing (loop) `battleIdle` / Walk (loop) `walk` / Trot, tail up (loop) `trot` / Run, bounding (loop) `run` / Stalk, belly low (loop) `creep` / Sniff the ground (loop) `sniff` / Sit, tail round its paws (loop) `sit` / Loaf, paws tucked under (loop) `loaf` / Lie, front paws out (loop) `lie` / Rest, head down (loop) `rest` / Sleep, tucked up (loop) `sleep` / Stretch and yawn `stretch` / Wash a paw and an ear (loop) `groom` / Meow (loop) `meow` / Pleased, tail up, treading (loop) `happy` / Scratch (loop) `scratch` / Pounce `pounce` / Nervous (loop) `nervous` / Scared, cowering (loop) `scared` / Irritated, tail lashing (loop) `irritated` / Hiss, back arched (loop) `threat` / Sick (loop) `sick` / Swipe and bite `attack` / Yowl `castMagic` / Hit `hit` / Guard (loop) `guard` / Dodge, a hop aside `dodge` / Knocked out `ko` / Victory, tail up (loop) `victory`

## Cat: Head > Head

- **Head** (`parts.head`): Standard `standard` / Wedge (narrow) `wedge` / Round `round` / Flat-faced `flat` / Broad, big cheeks `broad` / Big cat `bigCat`
- **Eyes** (`parts.eyes`): Slit pupils `slit` / Wide, big pupils `wide` / Half shut `sleepy` / Narrow, wild `wild`

## Cat: Head > Ears

- **Ears** (`parts.ears`): Upright `cat`, Large `catLarge`, Small `catSmall`, Tufted tips `tufted`, Folded forward `folded`, Curled back `curled`, Small and round `catRound`

## Cat: Head > Sizes

- **Sliders**: Head size 80% to 135%, Muzzle length 60% to 150%, Ear size 60% to 160%, Neck length 70% to 140%

## Cat: Body > Body

- **Build** (`parts.build`): Standard `standard`, Slender `slender`, Round and low `cobby`, Large `large`, Kitten `kitten`, Big cat (heavy shoulders) `bigCat`
- **Coat** (`parts.coat`): Short `short`, Medium `medium`, Long `long`, Curly `curly`

## Cat: Body > Markings

- **Pattern** (`parts.pattern`): Solid `solid`, Tabby stripes `tabby`, Spots `spots`, Tortoiseshell `tortie`, Colourpoint `colourpoint`, Patches `patches`
- **White markings** (`parts.points`): None `none`, Socks and tail tip `socks`, Chin and bib `bib`, White below `piebald`

## Cat: Body > Collar

- **Collar** (`parts.collar`): None `none`, Collar `plain`, Collar and tag `tag`, Studded collar `studded`, Bandana `bandana`

## Cat: Body > Sizes

- **Sliders**: Size 0.12 m to 1.40 m, Body bulk 75% to 140%, Body length 80% to 130%, Shoulders and thighs 80% to 150%

## Cat: Legs & tail > Legs

- **Sliders**: Leg length 70% to 130%, Paw size 80% to 150%

## Cat: Legs & tail > Tail

- **Tail** (`parts.tail`): Long `catLong`, Carried up `catUp`, Fluffy `fluffy`, Bobtail `catBob`, Long and thick `catThick`
- **Sliders**: Tail length 50% to 150%

## Cat: Element > Skin

- **Element skin** (`parts.elementSkin`): None `none`, Fire: embers in the fur `fireEmbers`, Fire: glowing lava cracks `fireCracks`

## Cat: Element > Parts

- **Element parts** (`parts.elementParts`): None `none` / Fire: flames on the tail `fireTail` / Fire: flames along the back `fireBack` / Fire: back and tail `fireBackTail` / Fire: back, tail and paws `fireAll`
- **Sliders**: Flame size 50% to 180%

## Cat: Element > Effect

- **Element effect** (`parts.elementEffect`): None `none`, Fire: embers rising off it `fireEmbers`

## Cat: Colours > Colours

- **Colours of your own**: Coat, Pattern, Underside, Nose and pads, Eyes, Claws, Tongue and mouth, White markings, Collar, Tag and studs

## Cat: Element > Colours

- **Colours of your own**: Element glow, Element, hottest

## Slime (`slime`)

- **Ready-made**: Green Blob, Ice Cube, Toxic Puddle, Sand Pyramid, Sprout Slime, Cherry Jelly, Bone Cube, Treasure Cube, Moss Mound, Glow Dome, Amber Wave, Honeycomb Mass, Ooze Brute, Tentacle Ooze, Tar Maw, Sludge Horror, Bubble Buddy, Lava Blob, Cyclops Jelly, Sword Swallower, Bone Puddle, Feeler Blob, Thorn Jelly, Ghost Ooze, Blue Blob, Jelly Cube, Dungeon Cube, Black Jelly, Squishy Cube, Strawberry Cube, Stone Cube, Geode Cube, Quartz Jelly, Meat Cube, Brain Cube, Mouth Cube, Deep Light
- **Colourways**: Lime Jelly, Grape Soda, Blood Orange, Glacier Mint, Amber Honey, Tar Pit, Toxic Waste, Bubblegum, Midnight Ink, Lava Lamp, Sea Glass, Swamp Moss, Pumpkin Spice, Ghost Milk, Cherry Cola, Neon Teal, Sunset Duo, Rust Ooze, Acid Pool, Dune, Butcher's Window, Grey Matter, Cold Cut
- **Moves**: Idle, jiggling (loop) `idle` / Battle idle, bouncing (loop) `battleIdle` / Walk, a squishing slide (loop) `walk` / Run, bounding hops (loop) `run` / Creep, oozing low (loop) `creep` / Resting, melted low (loop) `rest` / Happy, bouncing (loop) `happy` / Scared, shivering (loop) `scared` / Aggressive, reared up (loop) `threat` / Lunge (once) `attack` / Spit (once) `castMagic` / Body slam, a heavy leap and splat (once) `bodySlam` / Lash, quick (once) `lash` / Splash, sticks everybody down (once) `splash` / Swells up, a power-up (once) `swellUp` / Calls for help, waving up tall (once) `callBlobs` / Hit (once) `hit` / Guard, pulled in flat (loop) `guard` / Dodge, a hop aside (once) `dodge` / Knocked out, melts (once) `ko` / Victory, springing (loop) `victory`

## Slime: Body > Shape

- **Shape** (`parts.shape`): Dome `dome` / Mound `mound` / Puddle `puddle` / Cube `cube` / Jelly cube `block` / Jelly cube, rounded `squishy` / Pyramid `pyramid` / Moulded jelly `jelly` / Tower `tower` / Wave crest `crest`
- **Surface** (`parts.surface`): Smooth `smooth` / Lumpy `lumpy` / Drippy `drippy` / Bubbly `bubbly` / Honeycomb `honeycomb` / Mossy `mossy` / Spiny, veined `spiny` / Seeded, like a strawberry `seeded` / Raw meat, marbled `meat` / Brain, folded `brain` / Bare flesh, wet `raw`

## Slime: Body > Finish

- **Finish** (`parts.finish`): Clear jelly `clear`, Cloudy `cloudy`, Glowing `glow`, Solid `solid`
- **Foot** (`parts.base`): Plain `none`, Spreading pool `pool`, Thick wet pool `wetPool`, Droplets `droplets`
- **Veins** (`parts.veins`): None `none` / Raised, beating `raised`

## Slime: Body > Sizes

- **Sliders**: Size 0.10 m to 3.00 m, Height 70% to 140%, Width 70% to 150%

## Slime: Face > Face

- **Eyes** (`parts.eyes`): Round `round` / Dots `dots` / Sleepy `sleepy` / Angry `angry` / Glowing `glow` / Beady `beady` / One big eye `cyclops` / One big eye, bloodshot `bloodshot` / Many eyes `many` / On stalks `stalks` / None `none`
- **Mouth** (`parts.mouth`): Smile `smile` / Cat mouth `cat` / Small, round `small` / Frown `frown` / Gaping `gape` / Fanged maw `fanged` / Big mouth, teeth and gums `maw` / None `none`

## Slime: Face > Sizes

- **Sliders**: Face height 35% to 90%, Eye size 60% to 170%, Eye spacing 60% to 160%, Mouth size 60% to 160%

## Slime: Tendrils & top > Tendrils

- **Tendrils** (`parts.tendrils`): None `none`, Two nubs `nubs`, Two arms `arms`, Four tentacles `tentacles`, Six tentacles `many`
- **Sliders**: Tendril length 50% to 160%

## Slime: Tendrils & top > On top

- **On top** (`parts.top`): Nothing `none`, Sprout `sprout`, Cherry `cherry`, Leaves and a stalk `leafcrown`, Snow cap `snowcap`, Feelers `feelers`, Horns `horns`, Spike ridge `spikes`

## Slime: Inside > Inside

- **Inside** (`parts.inside`): Nothing `none` / Bubbles `bubbles` / Nucleus `nucleus` / Bones `bones` / A skull `skull` / Skull and bones `remains` / Coins `coins` / A sword `sword` / Coins and a sword `hoard` / Swallowed: an old skull `oldSkull` / Swallowed: rusty armour `armour` / Swallowed: sword and shield `arms` / Swallowed: skull, armour and arms `meal`
- **Digested**: Still whole `whole`, Part eaten away `part`, Mostly gone `most`, Some more than others `mixed`
- **Skull's lower jaw**: On `on`, Gone `off`
- **Sliders**: Size of what is inside 60% to 130%

## Slime: Element > Skin

- **Element skin** (`parts.elementSkin`): None `none` / Electric: glowing nerves in the jelly `electricNerves` / Rock: made out of stones `rockMade` / Rock: slate `rockSlate` / Rock: sandstone in its beds `rockSandstone` / Rock: field stone with lichen `rockBoulder` / Rock: pebbles set in grit `rockGravel` / Rock: dried, cracked mud `rockMud` / Rock: fool's gold `rockGold`

## Slime: Element > Parts

- **Element parts** (`parts.elementParts`): None `none`, Electric: rows of living lights `electricLights`, Rock: crystals growing out of it `rockCrystals`, Rock: geodes broken open on it `rockGeodes`, Rock: fool's gold in cubes `rockGold`
- **Sliders**: Element part size 50% to 180%

## Slime: Element > Effect

- **Element effect** (`parts.elementEffect`): None `none`, Electric: lit specks drifting round it `electricMotes`

## Slime: Colours > Colours

- **Colours of your own**: Jelly, Deep colour, Eyes, Mouth, Teeth and fangs, Bones, Gold, Steel, Topping, Fat, Veins, Gums and tongue

## Slime: Element > Colours

- **Colours of your own**: Element glow, Element, brightest, Fool's gold

## Scorpion / crab (`scorpionCrab`)

- **Ready-made**: Emperor Scorpion, Desert Scorpion, Fat-tail Scorpion, Bark Scorpion, Forest Scorpion, Hairy Scorpion, Whip Scorpion, Tailless Whip, Red Rock Crab, Blue Swimmer, Land Crab, Fiddler Crab, Ghost Crab, King Crab, Spider Crab, Hermit Crab, Coconut Crab, Shore Crab, Horseshoe Crab, Crabpion, Hermit Stinger, Siege Crab, Scythe Runner, Pincer Tail, Dome Lancer, Stone Scorpion, Storm Scorpion, Geode Crab, Fool's Gold Scorpion, Blue Crystal Stinger, Water Crab, Giant Armoured Crab
- **Colourways**: Desert Straw, Lava Crawler, Sally Neon, Cobalt Tide, Glass Ghost, Bubblegum Bruiser, Toxic Neon, Gold Pharaoh, Midnight Arcade, Coral Candy, Rust and Patina, Ice Pop, Hazard Stripe, Moss Tank, Grape Soda, Sunset Boulevard, Obsidian Ruby, Sea Glass, Cream Soda, Volt, Drowned Lantern
- **Moves**: Idle (loop) `idle` / Battle idle (loop) `battleIdle` / Walk (loop) `walk` / Run (loop) `run` / Pinch (once) `attack` / Tail strike (once; a crab smashes) `sting` / Cast magic (once) `castMagic` / Whirl, heavy, hits everyone (once) `whirl` / Claw swipe, quick (once) `clawSwipe` / Toxic spray, poison (once; a crab froths) `toxicSpray` / Clack for help (once) `clackCall` / Hit (once) `hit` / Guard (loop) `guard` / Dodge, side skitter (once) `dodge` / Knocked out, flips over (once) `ko` / Victory (loop) `victory`

## Scorpion / crab: Shell & back > Shell

- **Shell** (`parts.shell`): Scorpion plate `scorpion` / Round crab `round` / Wide, side spines `wide` / Pear (spider crab) `pear` / Dome (horseshoe) `dome` / Square (land crab) `box` / Keeled, sharp-sided `keel`
- **Back** (`parts.back`): Scorpion segments `segments`, Tucked under (crab) `tucked`, Spiral shell (hermit) `spiral`, Spined plate (horseshoe) `plate`
- **Shell plates** (`parts.plates`): Smooth `smooth`, Ridges `ridged`, Spines `spines`, Knobs `knobs`, Spiked crest `crest`, Rim spikes `rim`, Big cone spikes `cones`, Long curved thorns `thorns`, Heavy armour plates `armour`, Crystals `crystals`, Barnacles `barnacles`, Coral fans `coral`

## Scorpion / crab: Shell & back > Markings

- **Pattern** (`parts.pattern`): Plain `plain`, Spots `spots`, Mottled `speckle`, Stripes `stripes`, Bands `bands`, Pale rim `rim`, Fire patches `patches`

## Scorpion / crab: Shell & back > Sizes

- **Sliders**: Size 0.10 m to 3.00 m, Shell size 70% to 150%, Back size 50% to 160%

## Scorpion / crab: Claws > Claws

- **Claws** (`parts.claws`): Pincers `pincer` / Crushers `crusher` / Slender `slender` / Spiny `spiny` / One huge (fiddler) `fiddler` / Round mitts `mitts` / Spiked grabbers `raptor` / Huge, toothed `cleaver` / None `none`
- **Claws held** (`parts.clawHold`): Forward `forward`, Folded in front `folded`, Raised high `raised`

## Scorpion / crab: Claws > Sizes

- **Sliders**: Claw size 40% to 220%, Arm length 60% to 160%

## Scorpion / crab: Tail > Tail

- **Tail** (`parts.tail`): Curled over (scorpion) `curled`, Held out behind `straight`, Thread whip `whip`, Spike (horseshoe) `spike`, None (crab) `none`
- **Sliders**: Tail length 50% to 180%, Tail thickness 50% to 200%

### Scorpion / crab: Tail > Tail: Tail tip (`parts.tailTip`)

- Stinger `stinger`: on the segmented tails
- Venom bulb `bulb`: on the segmented tails
- Spiked club `club`: on the segmented tails
- Blade `blade`: on the segmented tails
- Pincers `pincer`: on the segmented tails

## Scorpion / crab: Legs > Legs

- **Number of legs** (`parts.legCount`): Eight `8`, Six `6`, Ten `10`
- **Leg type** (`parts.legType`): Pointed `pointed`, Long and spindly `spindly`, Spiky `spiky`, Back paddles `paddle`, Stout `stout`, Bristly `hairy`, Curved blades `blade`
- **Stance** (`parts.stance`): Spread (scorpion) `forward`, Sideways (crab) `sideways`, Tall `tall`, Low and wide `low`

## Scorpion / crab: Legs > Leg look

- **Leg markings** (`parts.legMarks`): Plain `plain`, Coloured tips `tips`, Bands `bands`, Two-tone `twoTone`
- **Leg finish** (`parts.legFinish`): Solid `solid`, Clear `glass`
- **Sliders**: Leg length 50% to 220%, Leg thickness 50% to 200%

## Scorpion / crab: Eyes, jaws & feelers > Eyes

- **Eyes** (`parts.eyes`): Scorpion (on top) `scorpion` / Short stalks `stalks` / Tall stalks `tall` / Big side eyes `compound` / Row of beads `beads` / Glaring, under brows `glare` / One big eye `single`
- **Eye look** (`parts.eyeLook`): Glossy `gloss`, Jewel ring `jewel`, Glowing `glow`, Milky `milky`
- **Feelers** (`parts.feelers`): None `none`, Antennae `antennae`, Long whips `whips`

## Scorpion / crab: Eyes, jaws & feelers > Jaws

- **Jaws** (`parts.jaws`): Plain `plain`, Hanging fangs `fangs`, Side jaws `mandibles`

## Scorpion / crab: Element > Skin

- **Element skin** (`parts.elementSkin`): None `none` / Water: wet, with deep-sea lights `waterSpots` / Water: light rippling through it `waterRipple` / Electric: lightning colours `electricBands` / Electric: current alight in its joints `electricSeams` / Rock: made out of stones `rockMade` / Rock: slate `rockSlate` / Rock: sandstone in its beds `rockSandstone` / Rock: field stone with lichen `rockBoulder` / Rock: pebbles set in grit `rockGravel` / Rock: dried, cracked mud `rockMud` / Rock: fool's gold `rockGold`

## Scorpion / crab: Element > Parts

- **Sliders**: Element part size 50% to 180%

### Scorpion / crab: Element > Parts: Element parts (`parts.elementParts`)

- None `none`
- Water: weed hanging off it `waterWeed`
- Water: vents blowing water `waterJets`
- Water: weed and vents `waterAll`
- Electric: sparks across its pincers `electricPincers`
- Electric: glowing sting, zaps the ground `electricSting`
- Electric: plasma ball for a sting `electricGlobe`
- Electric: pincers and glowing sting `electricStingAll`
- Electric: pincers and plasma ball `electricGlobeAll`
- Electric: claw to claw to sting, casting `electricArcs`
- Rock: crystals growing out of it `rockCrystals`
- Rock: a crystal for a sting `rockSting`
- Rock: crystals, and a crystal sting `rockCrystalAll`
- Rock: geodes broken open on it `rockGeodes`
- Rock: fool's gold in cubes `rockGold`
- Rock: slabs down its back `rockSlabs`

## Scorpion / crab: Element > Effect

- **Element effect** (`parts.elementEffect`): None `none`, Water: dripping wet `waterDrips`, Water: froth at the mouth `waterFroth`, Water: dripping and frothing `waterBoth`, Electric: a spark off it now and then `electricSparks`

## Scorpion / crab: Colours > Colourway

- **Leg finish** (`parts.legFinish`): Solid `solid`, Clear `glass`

## Scorpion / crab: Colours > Colours

- **Colours of your own**: Shell, Underside, Pattern, Claws, Claw tips, Legs, Leg markings, Tail, Tail tip, Eyes, Spines and knobs, Spiral shell

## Scorpion / crab: Element > Colours

- **Colours of your own**: Element glow, Element, brightest, Fool's gold

## Walking mushroom (`mushroom`)

- **Ready-made**: Toadstool Bruiser, Ink Cap Stalker, Veiled Lady, Puffball Trotter, Root Crawler, Shag Brute, Blue Parasol, Bleeding Tooth, Candy Stripe, Chanterelle Dancer, Foxfire Sprite, Sprout Mother, Frost Cap, Watcher, Bog King, Morel Monk, Hazard Hopper, Arcade Creeper, Crooked Witch, Howling Crawler, Grave Walker, Twig Wanderer, Poison Mushroom, Thorny Giant
- **Colourways**: Toadstool, Bubblegum, Toxic Lime, Midnight Ink, Grape Soda, Sky Parasol, Candy Stripe, Sulphur Shag, Bleeding Tooth, Ghost Lace, Chanterelle, Foxfire, Old Penny, Arcade Night, Mint Chip, Lava Cap, Blueberry Milk, Hazard, Peach Wrinkle, Violet Webcap, Widow Garden
- **Moves**: Idle (loop) `idle` / Battle idle, bouncing (loop) `battleIdle` / Walk (loop) `walk` / Run (loop) `run` / Planted, like a plain mushroom (loop) `rest` / Sprouts up out of the ground, an entrance (once) `sprout` / Cap slam (once) `attack` / Cap spin (once) `capSpin` / Spore puff (once) `castMagic` / Jump and quake, heavy, hits everyone (once) `quake` / Cap swat, quick (once) `capSwat` / Sleepy spores, sleep (once) `sleepSpores` / Stamps for help (once) `stampCall` / Hit (once) `hit` / Guard, ducked under its cap (loop) `guard` / Dodge, a hop aside (once) `dodge` / Knocked out: wilts and keels over (once) `ko` / Victory, hopping (loop) `victory`

## Walking mushroom: Cap > Cap

- **Cap** (`parts.cap`): Round cap `convex` / Flat cap `flat` / Bell `bell` / Tall cone `cone` / Umbrella `umbrella` / Wavy rim `wavy` / Funnel `funnel` / Honeycomb head `morel` / Puffball `puffball` / Shaggy mop `shaggy` / Torn, hanging rim `torn` / Crooked point, wide brim `witch`
- **Pattern** (`parts.pattern`): Plain `plain`, Spots `spots`, Stripes `stripes`, Scales `scales`, Frosted `frosted`, Speckled `speckled`, Two-tone fade `fade`, Rings of colour `zones`

## Walking mushroom: Cap > Underside

- **Underside** (`parts.under`): Gills `gills`, Pores `pores`, Ridges `ridges`, Teeth `teeth`, Smooth `smooth`

## Walking mushroom: Cap > Sizes

- **Sliders**: Cap width 60% to 160%, Cap height 70% to 150%, Cap tipped back -30% to 30%

## Walking mushroom: Stem > Stem

- **Stem** (`parts.stem`): Stout `stout`, Slender `slender`, Bulb foot `bulb`, Cup at the foot `cup`, Shaggy `shaggy`, Tubby `tubby`
- **Sliders**: Height 0.15 m to 3.00 m, Stem height 60% to 160%, Stem width 70% to 150%

## Walking mushroom: Face > Face

- **Eyes** (`parts.eyes`): Round `round` / Beady `beady` / Angry `angry` / Sleepy `sleepy` / One big eye `cyclops` / An eye on the cap `cap` / Sunken, burning `hollow` / Five sunken eyes `cluster` / None `none`
- **Mouth** (`parts.mouth`): Smile `smile` / Frown `frown` / Jagged grin `fangs` / Gaping `gape` / Stitched `stitch` / Torn open, full of teeth `maw` / Screaming, fanged `scream` / None `none`
- **Sliders**: Eye size 60% to 160%

## Walking mushroom: Arms > Arms

- **Arms** (`parts.arms`): None `none` / Nubs `nubs` / Noodle arms `noodle` / Big fists `mitts` / Twig claws `twigs` / Little caps `caps` / Thorny claws `bramble` / Long and heavy, clawed hands `heavy`
- **Sliders**: Arm length 60% to 160%

## Walking mushroom: Legs > Legs

- **Number of legs** (`parts.legCount`): Two `2`, Four `4`, Six `6`
- **Leg type** (`parts.legs`): Stubby `stubby` / Long and lanky `lanky` / Stompers `stompers` / Roots `roots` / Long, spidery `spider`
- **Sliders**: Leg length 50% to 180%, Leg thickness 60% to 160%

## Walking mushroom: Extras > Extras

- **Ring** (`parts.ring`): None `none`, Collar under the cap `collar`, Skirt `skirt`, Net veil `veil`, Ruff of petals `petals`
- **Drips** (`parts.drips`): None `none`, Ink drips off the rim `ink`, Red drops on top `drops`
- **On the cap** (`parts.topper`): Nothing `none`, Baby mushrooms `sprouts`, Spiky tufts `spikes`, Warts `warts`, Crown of thorns `thorns`, Swollen boils `boils`, Eyes all over `eyes`
- **Thorns** (`parts.thorns`): None `none` / Round the stem `stem` / Stem, arms and legs `all`
- **Growing on it** (`parts.growth`): Nothing `none`, Beard of feelers `feelers`, Shelf mushrooms `shelves`, A branch through the cap `branch`
- **Glow** (`parts.glow`): Off `off`, Glowing `on`

## Walking mushroom: Element > Skin

- **Element skin** (`parts.elementSkin`): None `none`, Poison: glowing veins `poisonVeins`, Poison: mould and weeping sores `poisonSores`

## Walking mushroom: Element > Parts

- **Element parts** (`parts.elementParts`): None `none`, Poison: thorny creepers hanging off it `poisonVines`, Poison: spores blowing off the cap `poisonPlumes`, Poison: creepers and spores `poisonAll`
- **Sliders**: Creeper and spore size 50% to 180%

## Walking mushroom: Element > Effect

- **Element effect** (`parts.elementEffect`): None `none`, Poison: spores drifting round it `poisonSpores`, Poison: slime from the mouth `poisonDrool`, Poison: spores and slime `poisonBoth`

## Walking mushroom: Colours > Colours

- **Colours of your own**: Cap, Pattern, Underside, Stem, Arms and legs, Hands and feet, Eyes, Drips and drops, Ring and veil, Glow

## Walking mushroom: Element > Colours

- **Colours of your own**: Element glow, Element, brightest

## Fairy (`fairy`)

- **Ready-made**: Butterfly Fairy, Root Fairy, Rotten Fairy, Coal Fairy, Faun Fairy, Mantis Fairy, Bone Fairy, Lantern Fairy, Beetle Knight Fairy, Ink Fairy
- **Colourways**: Sherbet Meadow, Grave Moss, Forest Floor, Last Coal, Blue Morpho, Tangerine Dusk, Pond Light, Bone Lilac, Fox Hollow, Meadow Hunter, Magpie Grave, Lamplit Web, Oil Slick, Spilled Ink
- **Moves**: Hover `idle`, Battle hover `battleIdle`, Fly `fly`, Worn out `rest`, Claw dart `attack`, Spark burst `castMagic`, Hit `hit`, Guard `guard`, Dodge `dodge`, Knocked out `ko`, Victory `victory`

## Fairy: Head > Face

- **Face** (`parts.face`): Fair `fair`, Sharp `sharp`, Hollow-cheeked `hollow`, Old crone `crone`, Hooked nose and chin `hag`, Muzzle `beast`, Skull `skull`, Mantis `mantis`
- **Eyes** (`parts.eyes`): Natural `natural`, Burning `burning`, Milky `milky`, Black holes `black`, Moon eyes `moon`, Insect `insect`, Goat `goat`
- **Ears** (`parts.ears`): Pointed `pointed`, Long `long`, Round `round`, Deer `deer`, Bat `bat`, Fins `fin`, None `none`
- **Sliders**: Head size 85% to 115%

## Fairy: Head > Hair and horns

- **Hair** (`parts.hair`): Bob `bob`, Long `long`, Ragged `ragged`, Twigs `twigs`, None `none`
- **Feelers and horns** (`parts.crown`): None `none`, Feelers `feelers`, Bent feelers `bent`, Tall horns `horns`, Antlers `antlers`, Moth feathers `moth`, Curled horns `ram`, Four soft horns `stalks`
- **Sliders**: Feeler and horn size 60% to 140%

## Fairy: Wings > Wings

- **Wings** (`parts.wings`): Butterfly `butterfly`, Leaf `leaf`, Dragonfly `dragonfly`, Bat `bat`, Moth `moth`, Dripping `drip`, Lit veins `lantern`, Feathers `feather`, Struts and tails `tails`
- **Wing skin** (`parts.wingSkin`): Solid `solid`, See-through `sheer`
- **Wing wear** (`parts.wingWear`): Whole `whole`, Torn `torn`
- **Sliders**: Wing size 70% to 135%

## Fairy: Body > Skin

- **Skin** (`parts.skin`): Soft `soft`, Rotted `rotted`, Coal `coal`, Roots and moss `root`

## Fairy: Body > Clothes

- **Top** (`parts.clothes`): Petal dress `petal` / Corset `corset` / Bark `bark` / Shell bands `shell` / Moss, one shoulder `moss` / Wound spider silk `silk` / Feathers `feather` / Sewn scraps `scraps` / Beetle armour `beetle` / Pine cone scales `cone` / Ink slip `ink`
- **Skirt** (`parts.skirt`): As the top `match` / Petals `petal` / Rags `rags` / Leaves `leaves` / Burnt strips `strips` / Ferns and moss `moss` / Spider web `web` / Feathers `plumes` / Patchwork `patch` / Beetle plates `plates` / Acorn cup `cap` / Dripping train `train` / Bluebell `bell` / None, breeches `breeches`
- **Clothes wear** (`parts.clothWear`): Whole `whole`, Torn `torn`

## Fairy: Body > Worn

- **Neck and shoulders** (`parts.neck`): None `none`, Petal ruff `ruff`, Feather collar `plumage`, Berry beads `beads`, Thread scarf `scarf`, Shell shoulders `plates`
- **Belt** (`parts.belt`): None `none`, Big button `button`, Needle sword `needle`, Old key `key`, Acorn pouch `pouch`, Vine and berries `berries`

## Fairy: Body > Hands, legs and tail

- **Arms and hands** (`parts.hands`): Soft `soft` / Claws `claws` / Long, clawed `long` / Furred, clawed `fur` / Mantis hooks `mantis`
- **Legs** (`parts.legs`): Bare `bare`, Holed stockings `stockings`, Laced boots `boots`, Thread wraps `wraps`, Clawed feet `claws`, Trailing roots `roots`, Faun `faun`, Bird `bird`, Insect `insect`
- **Tail** (`parts.tail`): None `none`, Lion `lion`, Whip `whip`, Fox `fox`, Newt `newt`, Plumes `plume`

## Fairy: Body > Sizes

- **Sliders**: Height 0.12 m to 0.60 m, Build 85% to 115%, Leg length 85% to 115%

## Fairy: Colours > Colours

- **Colours of your own**: Skin, Hair, Eyes, Wings, Wings, by the body, Wing edges and veins, Clothes, Skirt and trim, Horns, feelers and claws

## Junkyard ape (boss) (`junkApe`)

- **Ready-made**: Knuckle Wrecker, Rust Kong, Showroom Bruiser, Grape Crusher
- **Colourways**: Site yellow, Fire truck, Grape soda, Bubblegum
- **Moves**: Idle (loop) `idle`, Battle idle (loop) `battleIdle`, Low on health idle (loop) `idleWeak`, Buffed up idle (loop) `idleBuffed`, Double fist slam (once) `attack`, Backhand swipe (once) `attackSwipe`, Lunging bite (once) `attackBite`, Hit (once) `hit`, Leaping ground pound (once) `attackPound`, Thrown lump of scrap (once) `attackThrow`, Charge and shoulder hit (once) `attackCharge`, Roar that powers it up (once) `powerUp`, Low sweep across the whole front (once) `attackSweep`, Knocked back (once) `knockback`, Walk (loop) `walk`, Entrance: drops in and roars (once) `entrance`, Roar (once) `castMagic`, Guard (loop) `guard`, Stagger: reels and goes down (once) `stagger`, Staggered: down and dazed (loop) `staggered`, Stagger: gets back up (once) `staggerUp`, Victory: beats its chest (loop) `victory`, Second phase: bursts its armour off (once) `phase2`, Death: falls apart (once) `ko`

## Junkyard ape (boss): Parts > Back

- **Spine** (`parts.spine`): Traffic cones `cones`, Tall cones `tall`, Cut exhaust pipes `pipes`, Bare `bare`
- **Exhaust stacks** (`parts.stacks`): Two `two`, Four `four`, None `none`

## Junkyard ape (boss): Parts > Arms

- **Shoulders** (`parts.shoulders`): Tyres under bonnets `capped`, Bare tyres `bare`
- **Knuckles** (`parts.knuckles`): Four wheels `wheels`, A bumper `bumper`

## Junkyard ape (boss): Parts > Head

- **Teeth** (`parts.teeth`): Cones `cones`, Cones and tusks `tusks`, None `none`

## Junkyard ape (boss): Parts > Wear

- **Paint wear** (`parts.wear`): Scratched `scratched`, Fresh paint `showroom`, Weathered `weathered`, Rusty `rusty`

## Junkyard ape (boss): Colours > Colours

- **Colours of your own**: Head, chest and fists, Spine and arms, Sides and ribs

## Junkyard snake (boss) (`junkSnake`)

- **Ready-made**: Coral Clanker, Arcade Viper, Midnight Rattler
- **Colourways**: Coral reef, Arcade venom, Night market
- **Moves**: Idle, swaying (loop) `idle` / Battle idle, hood spread (loop) `battleIdle` / Slither (loop) `walk` / Bite: strikes (once) `attack` / Tail sweep, round its right side (once) `attackTail` / Hiss, hood wide (once) `castMagic` / Hit (once) `hit` / Guard, head tucked down, hood wide (loop) `guard` / Stagger: reels and goes down (once) `stagger` / Staggered: down and dazed (loop) `staggered` / Stagger: gets back up (once) `staggerUp` / Victory: rears up and weaves (loop) `victory` / Death: falls apart (once) `ko`

## Junkyard snake (boss): Parts > Parts

- **Hood** (`parts.hood`): Car doors `doors`, Bonnets `bonnets`, None `none`
- **Tail** (`parts.tail`): Hub cap rattle `rattle`, Bare aerial `aerial`
- **Paint wear** (`parts.wear`): Scratched `scratched`, Fresh paint `showroom`, Weathered `weathered`, Rusty `rusty`

## Junkyard snake (boss): Colours > Colours

- **Colours of your own**: Head and scales, Hood, lips and bands, Pale bands, Eyes

## Junkyard bird (boss) (`junkBird`)

- **Ready-made**: Flamingo Buzzard, Motel Condor, Plum Vulture
- **Colourways**: Flamingo scrap, Motel pool, Plum soda
- **Moves**: Idle, hunched, wings shut (loop) `idle` / Battle idle, wings raised (loop) `battleIdle` / Hop (loop) `walk` / Fly, heavy flaps (loop) `fly` / Beak: pecks (once) `attack` / Claws: leaps and rakes (once) `attackClaw` / Screech, wings wide (once) `castMagic` / Hit (once) `hit` / Guard, hunched under its wings (loop) `guard` / Stagger: reels and goes down (once) `stagger` / Staggered: down and dazed (loop) `staggered` / Stagger: gets back up (once) `staggerUp` / Victory: crows, wings beating (loop) `victory` / Death: falls apart (once) `ko`

## Junkyard bird (boss): Parts > Parts

- **Feather tips** (`parts.tips`): Wiper blades `wipers`, None `none`
- **Crest** (`parts.crest`): Wiper blades `wipers`, Exhaust pipes `pipes`, Bald `none`
- **Paint wear** (`parts.wear`): Scratched `scratched`, Fresh paint `showroom`, Weathered `weathered`, Rusty `rusty`

## Junkyard bird (boss): Colours > Colours

- **Colours of your own**: Feathers and back, Bands and tail, Head, beak and belly, Eyes and radiator

## Junkyard cat (`junkCat`)

- **Ready-made**: Scrap Panther, Rust Tabby, Hubcat
- **Colourways**: Plum and lime / Burnt orange and teal / Mustard, navy and pink
- **Moves**: Idle (loop) `idle`, Battle idle: crouched (loop) `battleIdle`, Stalk (loop) `stalk`, Run (loop) `run`, Paw swipe (once) `attack`, Pounce (once) `attackPounce`, Hit (once) `hit`, Death: falls apart (once) `ko`

## Junkyard cat: Parts > Head

- **Ears** (`parts.ears`): Bent plate `plate`, Door mirrors `mirrors`

## Junkyard cat: Parts > Tail

- **Tail** (`parts.tail`): Coil springs `springs`, Exhaust pipe `pipes`

## Junkyard cat: Parts > Wear

- **Paint wear** (`parts.wear`): Scratched `scratched`, Fresh paint `showroom`, Weathered `weathered`, Rusty `rusty`

## Junkyard cat: Colours > Colours

- **Colours of your own**: Back, shoulders and head, Haunches and ears, Springs, muzzle and toes, Headlamps

## Junkyard dog (`junkDog`)

- **Ready-made**: Scrap Hound, Sour Mutt, Rust Biter
- **Colourways**: Hot sauce, Sour grape, Night bus, Ice van
- **Moves**: Idle, panting (loop) `idle` / Battle idle, growling (loop) `battleIdle` / Low on health idle (loop) `idleWeak` / Walk (loop) `walk` / Run, a gallop (loop) `run` / Bite (once) `attack` / Pounce: leaps on its foe and springs back (once) `attackPounce` / Bark (once) `castMagic` / Hit (once) `hit` / Knocked back (once) `knockback` / Guard: hunkered down (loop) `guard` / Victory: howls (loop) `victory` / Death: falls apart (once) `ko`

## Junkyard dog: Parts > Head

- **Ears** (`parts.ears`): Door mirrors `mirrors`, Traffic cones `cones`
- **Collar** (`parts.collar`): A tyre `tyre`, A tyre with cone spikes `spiked`

## Junkyard dog: Parts > Tail

- **Tail** (`parts.tail`): An exhaust `exhaust`, A radio aerial `aerial`, Springs `spring`

## Junkyard dog: Parts > Wear

- **Paint wear** (`parts.wear`): Scratched `scratched`, Fresh paint `showroom`, Weathered `weathered`, Rusty `rusty`

## Junkyard dog: Colours > Colours

- **Colours of your own**: Head, back, guards and springs, Doors, haunches and nose, Shoulders, cheeks and tail panel
