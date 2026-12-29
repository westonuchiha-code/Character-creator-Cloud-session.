# Cars

Nine bodies; every part goes on every body. The design is a `CarDesign` (`packages/car_kit`); a part is `parts.<slot>: <id>`.

## Ready-made cars

- **By name**: Hot Hatch, Kei Truck, Kei Van, Tall Wagon, Roadster, Gullwing Coupe, Micro Van, Retro Coupe, Kei 4x4

## Feelings and moves

- Happy `happy`: feeling
- Attack `attack`: feeling
- Hurt `hurt`: feeling
- Poisoned `poisoned`: status
- Asleep `asleep`: status
- Knocked out `knocked_out`: status
- Contentment `contentment`: feeling
- Amusement `amusement`: feeling
- Laughter `laughter`: feeling
- Love `love`: feeling
- Adoration `adoration`: feeling
- Pride `pride`: feeling
- Relief `relief`: feeling
- Excitement `excitement`: feeling
- Hope `hope`: feeling
- Triumph `triumph`: feeling
- Cheer `cheer`: feeling
- Serene `serene`: feeling
- Spirited `spirited`: feeling
- Smug glow `smugGlow`: feeling
- Joy tears `joyTears`: feeling
- Cat cheer `catCheer`: feeling
- Wonder `wonder`: feeling
- Surprise `surprise`: feeling
- Awe `awe`: feeling
- Shock `shock`: feeling
- Disbelief `disbelief`: feeling
- Confusion `confusion`: feeling
- Curiosity `curiosity`: feeling
- Thinking `thinking`: feeling
- Nostalgia `nostalgia`: feeling
- Determination `determination`: feeling
- Resolve `resolve`: feeling
- Boredom `boredom`: feeling
- Sleepiness `sleepiness`: feeling
- Exhaustion `exhaustion`: feeling
- Drained `drained`: feeling
- Haggard `haggard`: feeling
- Grubby `grubby`: feeling
- Munching `munching`: feeling
- Shyness `shyness`: feeling
- Embarrassment `embarrassment`: feeling
- Guilt `guilt`: feeling
- Shame `shame`: feeling
- Longing `longing`: feeling
- Loneliness `loneliness`: feeling
- Sadness `sadness`: feeling
- Grief `grief`: feeling
- Crying `crying`: feeling
- Bawling `bawling`: feeling
- Worry `worry`: feeling
- Anxiety `anxiety`: feeling
- Nervous laugh `nervousLaugh`: feeling
- Nervous smile `nervousSmile`: feeling
- Jitters `jitters`: feeling
- Startled `startled`: feeling
- Fear `fear`: feeling
- Terror `terror`: feeling
- Panic `panic`: feeling
- Shocked `shocked`: feeling
- Aghast `aghast`: feeling
- Hollow dread `hollowDread`: feeling
- Pain `pain`: feeling
- Strain `strain`: feeling
- Strain pucker `strainPucker`: feeling
- Dizzy `dizzy`: feeling
- Disgust `disgust`: feeling
- Stunned `stunned`: feeling
- Blank stare `blankStare`: feeling
- Contempt `contempt`: feeling
- Annoyance `annoyance`: feeling
- Frustration `frustration`: feeling
- Anger `anger`: feeling
- Rage `rage`: feeling
- Shark rage `sharkRage`: feeling
- Glower `glower`: feeling
- Menace `menace`: feeling
- Pout `pout`: feeling
- Sulk `sulk`: feeling
- Deadpan `deadpan`: feeling
- Flat deadpan `flatDeadpan`: feeling
- Unimpressed `unimpressed`: feeling
- Suspicious `suspicious`: feeling
- Smug `smug`: feeling
- Mischief `mischief`: feeling
- Sly `sly`: feeling
- Flirty wink `flirtyWink`: feeling
- Tease `tease`: feeling
- Manic grin `manicGrin`: feeling
- Burning `status_burning`: status
- Frozen `status_frozen`: status
- Shocked `status_shocked`: status
- Stunned `status_stunned`: status
- Confused `status_confused`: status
- Petrified `status_petrified`: status
- Berserk `status_berserk`: status
- Blinded `status_blinded`: status
- Silenced `status_silenced`: status
- Slowed `status_slowed`: status
- Hastened `status_hastened`: status
- Stronger `status_stronger`: status
- Weakened `status_weakened`: status
- Guarding `status_guarding`: status
- Low health `status_low_health`: status
- Healing `status_healing`: status
- Corroded `status_corroded`: status
- Snared `status_snared`: status
- Enter `battle_enter`: battle
- Idle `battle_idle`: battle
- Step up and back `battle_step_up_and_back`: battle
- Flee `battle_flee`: battle
- Attack jab `battle_attack_jab`: battle
- Attack tail `battle_attack_tail`: battle
- Attack doors `battle_attack_doors`: battle
- Attack stomp `battle_attack_stomp`: battle
- Special `battle_special`: battle
- Cast charge `battle_cast_charge`: battle
- Cast `battle_cast`: battle
- Block magic `battle_block_magic`: battle
- Summon `battle_summon`: battle
- Use item `battle_use_item`: battle
- Throw item `battle_throw_item`: battle
- Hit heavy `battle_hit_heavy`: battle
- Knocked back `battle_knocked_back`: battle
- Dodge `battle_dodge`: battle
- Limit break `battle_limit_break`: battle
- Revive `battle_revive`: battle
- Level up `battle_level_up`: battle
- Victory donuts `battle_victory_donuts`: battle
- Victory three wheel `battle_victory_three_wheel`: battle
- Victory doors `battle_victory_doors`: battle
- Spin wheelstand `stunt_spin_wheelstand`: stunt
- Swing wheelstand `stunt_swing_wheelstand`: stunt

## Body > Body

- **Drive side** (`parts.drive`): Right-hand drive `rhd`, Left-hand drive `lhd`

### Body > Body: Body (`parts.body`)

- Hot Hatch `hotHatch`: A boxy three-door kei hatch, '90s class limits; front engine
- Kei Truck `keiTruck`: A cab-over kei truck, '70s-'80s class limits (blueprint ad8480ed); engine under the seat
- Kei Van `keiVan`: A cab-over kei van, '90s class limits; sliding back doors, engine under the seats
- Tall Wagon `tallWagon`: A tall five-door kei wagon, late-'90s class limits; front engine, room for everyone
- Roadster `roadster`: A small two-seat open roadster, '90s (blueprint 0048a9f3); mid engine, soft top up
- Gullwing Coupe `gullwingCoupe`: A low two-seat kei coupe, '90s class limits; gullwing doors, mid engine
- Micro Van `microVan`: A tiny kei delivery van, '90s: two seats, round nose, a box behind the cab; engine under the seat
- Retro Coupe `retroCoupe`: A round '60s two-door, 360 class limits; rear engine, fender mirrors
- Kei 4x4 `kei4x4`: A small boxy four-wheel-drive wagon, '70s-'80s class limits (blueprint b117b7ce); a side-hinged back door

## Body > Windows

- **All windows**: Shut, Half, Down
- **Right**: Shut, Half, Down
- **Left**: Shut, Half, Down
- **Front right**: Shut, Half, Down
- **Front left**: Shut, Half, Down
- **Rear right**: Shut, Half, Down
- **Rear left**: Shut, Half, Down

### Body > Windows: Bubble windows (`parts.bubbles`)

- None `none`
- Bubble windows `bubble`: Domed glass bulging out of the side windows behind the doors (on a body with none there, the back window; on the Micro Van, smoked domes on its panel sides)
- Porthole `porthole`: A round domed window in a body-colour panel where the side window behind the doors was (the back window, or the panel side, the same way as the bubble windows)
- Teardrop `teardrop`: A teardrop-shaped domed window, round at the back and pointed to the front, in a body-colour panel (placed as the bubble windows)

### Body > Windows: Roof windows (`parts.roofWindows`)

- None `none`
- Roof window strip `strip`: A row of small glass panes along each edge of the roof, black rubber round each

## Body > Top & back


### Body > Top & back: Top (`parts.top`)

- As built `stock`: The body's own roof
- Open top `open`: The roof cut away over the seats: the windscreen in its frame, everything above the doors' tops gone, the door windows frameless (on the Roadster: its soft top folded down)
- Pop-up top `popTop`: A camper's lid on the roof, hinged at the front: it lifts at the back on a canvas tent (opens with the doors and lids). On the Roadster, the Gullwing Coupe and the Retro Coupe it comes with a hardtop: a hard body-colour roof, the lid across all of it
- High roof `highRoof`: A raised box roof with a peak over the windscreen and small side windows; what stands on the roof stands on top of it. On the Roadster, the Gullwing Coupe and the Retro Coupe it comes with a hardtop: the whole roof raised, its sides and back running on from the glass

### Body > Top & back: Rear doors (`parts.rearDoors`)

- None `none`
- Twin rear doors `twin`: The rear lid as two doors hinged at its sides, opening out (barn doors); on a car with a deck lid, its two halves lift to the sides

## Wheels > Rims

- **Rims** (`parts.rim`): Steel, dome cap `steelDome` / Steel, hubcap `steelCap` / Rally 8-spoke `rally8` / 5-spoke `spoke5` / 6-spoke `spoke6` / Split 5-spoke `split5` / Deep dish `deepDish` / Mesh `mesh` / Fine mesh `fineMesh` / Turbine `turbine` / Slot mag `slotMag` / Wire `wire`
- **Rim finish** (`parts.rimFinish`): Painted `painted` / Painted, polished lip `polishedLip` / Chrome `chrome` / Gold `gold` / Gunmetal `gunmetal`
- **Brakes** (`parts.brakes`) [with Rims: Rally 8-spoke]: Drums `drum`, Discs `disc`, Big brake kit `big`
- **Colours of your own**: Rims, Rear rims, Callipers

### Wheels > Rims: Rear rims (`parts.rimRear`)

- Same as the front `match`: All four rims in the rims' colour
- Their own colour `own`: The rear rims in the rear rims' colour (painted rims; a chrome, gold or gunmetal finish is one metal all round)

## Wheels > Fitment

- **Tyres** (`parts.tyre`): Street `street`, Slick `slick`, Chunky off-road `offroad`, White wall `whitewall`, Stretched `stretched`, Kei van rib `keiVan`, Touring `touring`, Asymmetric `asymmetric`, Directional `directional`, All-terrain `allTerrain`, Mud lug `mudLug`
- **Wheel size** (`parts.wheelSize`): Stock `stock`, 12 inch `12`, 13 inch `13`, 14 inch `14`, 15 inch `15`, 16 inch `16`, 17 inch `17`
- **Width** (`parts.tyreWidth`): Stock `stock`, 135 mm `135`, 145 mm `145`, 155 mm `155`, 165 mm `165`, 175 mm `175`, 185 mm `185`, 195 mm `195`, 205 mm `205`
- **Tyre height**: Stock `stock`, Tall `tall`, Big `big`
- **Offset** (`parts.offset`): Stock `stock`, Tucked in 20 mm `in20`, Tucked in 10 mm `in10`, Out 10 mm `out10`, Out 20 mm `out20`, Poke 35 mm `out35`
- **Camber** (`parts.camber`): None `none`, Mild (1.5°) `mild`, Stance (4°) `stance`, Extreme (8°) `extreme`
- **Colours of your own**: Suspension

### Wheels > Fitment: Ride height (`parts.ride`)

- Stock `stock`
- Lifted `lifted`
- Raised `raised`
- Lowered `lowered`
- Slammed `slammed`
- High lift `high`: The suspension shows under it
- Sky lift `sky`: The suspension shows under it

## Paint > Colourway

- **Colourway** (`colors.seat`): Grape Soda, Tangerine Cream, Arcade Night, Mustard Brick, Primer Racer, Lilac Lime, Midnight Cherry, Seafoam Coral, Tricolour, Olive Tangerine, Showroom White, Tangerine Teal, Mint Plum, Lemon Navy, Coral Slate
- **Colours of your own**: Body colour, Second colour

## Paint > Finish


### Paint > Finish: Finish (`parts.paintFinish`)

- Solid `solid`: Gloss colour on the panel grain
- Metallic `metallic`: Fine silver flake; lighter where it meets the light
- Pearl `pearl`: Shifts colour with the way each panel faces
- Candy `candy`: A deep clear tint over silver: dark, rich shadows
- Metal flake `flake`: Big flakes thick in the paint, glinting silver, gold and the colour's own light
- Colour shift `shift`: Turns from the body colour to the shift colour as a panel tips up to the light
- Satin `satin`: Half gloss: a soft sheen
- Matte `matte`: No shine: flat light, the grain shows
- Primer `primer`: Chalky, dusty and flat

### Paint > Finish: Two-tone (`parts.twoTone`)

- Lower sills `sills`: Below the bumper line
- One colour `mono`: The second colour is not used
- Lower half `halves`: Everything below the side strip
- Roof `roof`: The roof and the pillars
- Roof and sills `roofSills`: The roof and pillars, and below the bumper line
- Bonnet `bonnet`: The bonnet alone, inside its shut lines (a body with none: the nose panel under the windscreen)

### Paint > Finish: Second paint finish (`parts.finish2`)

- As the paint `same`: The same finish as the rest of the car
- Carbon weave `carbon`: A twill weave under clear, tinted with the second colour (black: plain carbon)
- Satin `satin`: Half gloss, whatever the car's finish
- Matte `matte`: Flat, whatever the car's finish

### Paint > Finish: Trim (`parts.trimStyle`)

- Plastic `plastic`: Moulded plastic in the trim colour
- Chrome `chrome`: Bright metal
- Body colour `body`: Painted to match

## Paint > Pattern

- **Colours of your own**: Pattern colour, Pattern second colour

### Paint > Pattern: Pattern (`parts.pattern`)

- None `none`: Plain paint
- Polka dots `polkaDots`: Big dots all over the car
- Star field `starField`: Stars big and small scattered over the car
- Star trail `stars`: A big star on the nose and a trail of stars shrinking along each side
- Door slashes `doorSlash`: Three leaning stripes across each door
- Pinstripes `pinstripes`: Fine coachlines along the shoulder and round the arches, lined panels on the bonnet and the roof
- Scallops `scallops`: Long pointed tongues from the nose, each lined
- Lace panels `lace`: Panels sprayed through lace on the roof, the bonnet and the sides
- Woodgrain panels `woodgrain`: Wood panels along the sides and the tail, in a pale wood frame
- Speed lines `speedLines`: Three bright streamline bars from the nose along each side, round-ended, and down the bonnet
- Waves `waves`: A rolling wave right round the lower body, its crests foaming
- Sunset bands `sunset`: Five bands along the side graded from one colour to the other, kicking up over the tail
- Swoosh two-tone `swooshSplit`: Everything under a line that rises to the tail in a second colour
- V front `vFront`: A V of colour up the nose and over the bonnet

## Paint > Colours

- **Colours of your own**: Body colour, Second colour, Accent, Trim colour, Interior, Shift colour

### Paint > Colours: Window tint (`parts.windowTint`)

- Stock `stock`: Plain glass, a light green
- Clear plastic `plastic.clear`
- Smoke plastic `plastic.smoke`
- Atomic purple `plastic.purple`
- Jungle green `plastic.green`
- Berry blue `plastic.blue`
- Tangerine `plastic.orange`
- Strawberry `plastic.pink`
- Clear glass `glass.clear`
- Smoked glass `glass.smoke`
- Cobalt glass `glass.cobalt`
- Emerald glass `glass.emerald`
- Ruby glass `glass.ruby`
- Amber glass `glass.amber`

## Front > Front


### Front > Front: Front bumper (`parts.bumperF`)

- Stock `stock`: The body's own bumper
- Lip `lip`: A chin lip under the stock bumper
- Full aero `aero`: A deep jaw with a wide mouth and a splitter on rods
- Rally `rally`: Square pockets for fog lamps
- Chunky `chunky`: A deep square bumper in the accent colour, ribbed along its face, its ends turned round the corners
- Chrome blade `overrider`: A slim chromed blade on brackets, two upright overriders on it
- Wide mouth `wideMouth`: A deep jaw, its mouth open right across: an intercooler's core shows in it, a brake duct each side
- Microcar `micro`: One smooth nose in the body's colour, no second colour and no intakes on it, a small rounded bumper moulded right across it and round the corners, a dark slot under it (photo 102)
- Steel bar `steelBar`: A plain chromed girder on brackets
- Bull bar `bullBar`: A steel hoop and lamp guards over the bumper
- Push bar `pushBar`: Two rubber-faced uprights and two rails before the bumper
- Winch bumper `winch`: A steel plate bumper with a winch and shackles

### Front > Front: Grille (`parts.grille`)

- Stock `stock`: Thin bars across the slot
- Mesh `mesh`: Black woven mesh
- Slats `slats`: Three deep louvres in the trim
- Chrome retro `chromeRetro`: A bright frame and upright bars
- Ribbed panel `ribbed`: A pressed panel over the nose between the lamps: a raised middle with louvres, split down its centre, mesh vents over it where the nose is tall
- Chrome bars `chromeBar`: Bright bars in a dark band right across the nose, from lamp to lamp
- Delete `delete`: Smoothed over in the body colour
- Intercooler `intercooler`: No grille: the intercooler's core shows

### Front > Front: Tow hook (`parts.towHook`)

- None `none`
- Strap `strap`: A webbing loop in the accent colour
- Steel hook `steel`: A fixed steel eye

### Front > Front: Chin (`parts.chin`)

- None `none`
- Splitter on rods `splitter`: A flat blade under the bumper, held by two rods
- Deppa shelf `deppa`: A long flat chin standing far out ahead of the bumper
- Deppa point `deppaPoint`: A long chin drawn out to a point, like a plough
- Jaw scoops `jaws`: Two big open scoops ahead of the bumper
- Tusk blocks `tusks`: Two squared blocks ahead of the bumper, a tusk on each
- Billboard nose `billboard`: A big upright board across the nose with the sign board's words

### Front > Front: Canards (`parts.canards`)

- None `none`
- Canards `single`: A small wing on each front corner
- Twin canards `twin`: Two small wings, one over the other, on each corner

### Front > Front: Oil cooler (`parts.oilCooler`)

- None `none`
- Exposed oil cooler `front`: A small cooler hung before the bumper, its two lines looping up into the nose
- Oil cooler pipe `pipe`: A short bright pipe sticking out of the bumper beside the plate (photo 29)

### Front > Front: Nose spare (`parts.noseSpare`)

- None `none`
- Spare on the nose `nose`: A small spare wheel carried upright on the nose

## Rear > Rear


### Rear > Rear: Rear bumper (`parts.bumperR`)

- Stock `stock`: The body's own bumper
- Diffuser `diffuser`: Fins under the stock bumper
- Step `step`: A steel step bumper with a tread plate
- Tow hitch `towHitch`: A receiver and ball under the stock bumper
- Long tail `longTail`: The tail stretched back on a deck behind the bumper, a tall fin up each side at its end and a blade across between them (photo 43)

### Rear > Rear: Exhaust (`parts.exhaust`)

- Stock `stock`: A plain pipe tucked under the bumper
- Single round `singleRound`: One bright round tip
- Oval `oval`: One wide oval tip
- Twin `twin`: Two round tips side by side
- Centre cluster `centre`: A wide flat tip in the middle of the tail, two round tips either side of it (photo 77)
- Side exit `sideExit`: Out under the sill, ahead of the rear wheel
- High exit `highExit`: A stack up the rear corner, clear of water and mud
- Quad `quad`: Two round tips under each corner of the tail
- Side pipes `sidePipes`: A long pipe hung along each sill, its mouth ahead of the rear wheel
- Takeyari `takeyari`: Two tall pipes raked back from under the tail, cut at a slant
- Takeyari, upright `takeyariTall`: Two pipes straight up past the roof
- Takeyari, crossed `takeyariCross`: One pipe from each corner, crossing behind the tail
- Takeyari, over the roof `takeyariRoof`: Two pipes up the tail and forward over the roof, past the windscreen
- Takeyari, lightning `takeyariZigzag`: One pipe zigzagging up the rear corner like a bolt of lightning
- Takeyari, organ pipes `takeyariOrgan`: Four stepped pipes leaning out from each corner of the tail
- Takeyari, single `takeyariSingle`: One straight pipe up from the corner of the tail, past the roof (photo 28)

### Rear > Rear: Pipe finish (`parts.pipeFinish`) [with Exhaust: Quad]

- Bright `chrome`: Polished steel, blued by the heat toward the mouth
- Painted `painted`: In the accent colour
- Black `black`: Heat-proof black

## Aero > Sides


### Aero > Sides: Side skirts (`parts.skirts`)

- None `none`
- Plain `plain`: A slab along the sill in the body colour
- Aero `aero`: A deep skirt that kicks out, a fin before the rear wheel
- Step bar `stepBar`: A steel tube on brackets with two tread pads
- Rock sliders `rockSliders`: A steel rail under the sill, a tube kicked out

### Aero > Sides: Overfenders (`parts.overfenders`)

- None `none`
- Bolt-on riveted `riveted`: Wide box flares, their flanges riveted on
- Riveted, slim `rivetedSlim`: Narrow bolt-on flares, their flanges riveted on
- Riveted, wide `rivetedWide`: Big bolt-on flares standing well out, their flanges riveted on
- Bubble flares `bubble`: Round swollen arches
- Off-road flares `offroad`: Square black plastic flares
- Box flares `box`: Big square race flares on all four wheels
- Fat rear arches `fatRear`: Swollen arches over the rear wheels only
- Fender skirts `skirts`: Covers over the rear wheels' arches

### Aero > Sides: Mud flaps (`parts.mudFlaps`)

- None `none`
- Mud flaps `black`: A black rubber flap behind each wheel
- Painted mud flaps `painted`: Long flaps in the body's colour

### Aero > Sides: Side strip (`parts.sideMoulding`)

- None `none`
- Rub strip `rub`: A black rubber strip along each side
- Chrome strip `chrome`: A bright strip along each side

### Aero > Sides: Side panels (`parts.sidePanels`)

- Plain `plain`
- Ribbed sides `ribbed`: Pressed ribs along the lower sides, like corrugated sheet

### Aero > Sides: Mirrors (`parts.mirrors`)

- Door `door`: The stock mirrors, on the doors' front corners
- Fender stalk `fender`: Chromed, on stalks on the wings: classic kei
- Aero `aero`: Slim wedges on blade arms
- Bus mirrors `bus`: Tall chrome mirrors on long stalks, standing well out from the doors

### Aero > Sides: Window visors (`parts.visors`)

- None `none`
- Smoke `smoke`: Tinted clear deflectors over the door windows

## Aero > Aero


### Aero > Aero: Bonnet (`parts.bonnet`)

- Stock `stock`: A plain bonnet
- Single scoop `scoop`: One scoop in the middle, its mouth forward
- Twin vents `twinVents`: Three raised louvres each side
- Vented race `ventedRace`: A wide heat duct and louvres beside it
- Bonnet pins `pins`: Two pins on scuff plates at the front corners
- Bulge `bulge`: A long raised bulge down the middle, tallest at the back

### Aero > Aero: Wing (`parts.wing`)

- None `none`
- Roof lip `roofLip`: A short lip carrying the roof line back
- Ducktail `ducktail`: A lip that kicks up
- Low GT wing `gtLow`: A blade on two short legs, end plates
- High GT wing `gtHigh`: The blade up in clean air on tall legs
- Swan-neck `swanNeck`: The legs curve over and hold the blade from above
- Plank spoiler `itappane`: A flat plank across the tail on two low risers
- Whale tail `whaleTail`: A wide tray across the whole tail between two fins
- Tall upright wing `tallUpright`: A blade high over the tail between two tall end plates
- Shark-fin wing `sharkFin`: A blade carried high on two swept shark fins
- Goal-post wing `goalPost`: A tall frame of two posts and a plank across
- Butterfly flaps `butterfly`: Two tall panels standing up and out at the tail
- Wing on tall stands `stands`: A big blade on tall braced stands: over a boot, a hatch or a bed

### Aero > Aero: Rear window louvres (`parts.louvres`)

- None `none`
- Slats `slats`: Five slats over the back glass
- Mesh guard `mesh`: A steel frame of bars over the back glass

### Aero > Aero: Aero finish (`parts.aeroFinish`) [with Chin: Splitter on rods]

- Body colour `paint`: Painted with the body, in its finish
- Black `black`: Plain black plastic
- Carbon `carbon`: Bare carbon weave

## Aero > Roof


### Aero > Roof: Roof (`parts.roofRack`)

- None `none`
- Roof rack `rack`: Two cross bars on feet, side rails between them
- Roof basket `basket`: A tray with a rail round it
- Ladder rack `ladder`: A tall work rack over the cab: side rails on four posts, cross bars between them, a ladder lashed on
- Light bar `lightBar`: One long lamp over the windscreen
- Rally rack `podRack`: Four round lamps on a bar over the windscreen

### Aero > Roof: Snorkel (`parts.snorkel`)

- None `none`
- Snorkel `snorkel`: A raised intake up the windscreen pillar

### Aero > Roof: Roof show parts (`parts.roofShow`)

- None `none`
- Roof horn fins `hornFins`: Sculpted fins swept up off the roof's back corners, horns over the windscreen's
- Spike crown `spikeCrown`: Rows of sharp spikes and fins all over the roof, two chrome devil horns in front
- Mirror ball `mirrorBall`: A mirror ball on a post, in the roof's middle
- Air horns `airHorns`: A row of five chrome trumpets across the roof
- Rainbow horn rack `hornRack`: A frame of coloured trumpet horns across the roof's back
- Outside roll cage `rollCage`: Tube hoops over the roof on feet, joined along its edges, with a stay down each windscreen pillar

### Aero > Roof: Poles and whips (`parts.roofPoles`)

- None `none`
- Flags `flags`: Two flags on tall poles: a chequered one, a bolt
- Whips `whips`: Two tall whip aerials bent back, a ball on each tip
- Radio masts `radio`: Three radio masts down the roof, two with coils

### Aero > Roof: Roof load (`parts.roofLoad`)

- None `none`
- Cargo pod `pod`: A long white roof box
- Luggage `luggage`: Two leather cases and a duffel
- Kayak `kayak`: A kayak, its hull up
- Surfboards `surfboard`: Two surfboards, fins up
- Roof tent `tentBox`: A roof tent folded in its box, strapped shut
- Recovery boards `boards`: Two ribbed traction boards, strapped flat

### Aero > Roof: Over the windscreen (`parts.sunVisor`)

- None `none`
- Sun visor `visor`: A peak in the body's colour over the windscreen
- Lit sign `litSign`: A sign box across the windscreen's top, its words lit at night (type them under Text)

## Special > Show and work

- **Also**: Sign board

### Special > Show and work: Side louvres (`parts.sideLouvres`)

- None `none`
- Side louvres `slats`: Slats over the rear side windows; on a body without them, raked gills in the panel behind the doors

### Special > Show and work: Aerial (`parts.aerial`)

- None `none`
- Tall whip `whip`: A long whip aerial on a sprung foot, on the windscreen pillar

### Special > Show and work: Painted panels (`parts.artPanel`)

- None `none`
- Great waves `waves`: Rolling waves under a striped setting sun
- City at dusk `skyline`: A skyline lit up under a big moon
- Mesa desert `desert`: Red mesas, cactus and a long-necked dinosaur
- Flames `flames`: Hot-rod flames licking back along the panel
- Clockwork `gears`: Brass gears on a verdigris ground

### Special > Show and work: Sign board (`parts.topper`)

- None `none`
- Sign board `board`: A lettered board with a scrolled gilt top, standing over the windscreen (type its words under Text)
- Sign board with a gear crest `crest`: The board, a gilt gear over it

### Special > Show and work: Decorations (`parts.decor`)

- None `none`
- Ivy `ivy`: A garland of ivy round the roof's edge
- Gear sculpture `gears`: Three brass gears standing on the roof
- Ivy and gears `both`: The garland and the gears

### Special > Show and work: Cab guard (`parts.cabGuard`)

- None `none`
- Guard frame `frame`: A tall tube frame with cross bars behind the cab (in a closed body: behind the front seats)

## Special > Bed parts


### Special > Bed parts: Bed parts (`parts.bedTop`)

- None `none`
- Side tool boxes `toolBoxes`: Long tread-plate boxes along both sides of the bed, a lid on top of each (with no bed: along both sides of the boot, or of the roof's back half)
- Bed rack `bedRack`: A black tube frame over the bed, as high as the cab's roof, bars across its top (with no bed: a low rack over the boot, or the roof's back half)
- Hard bed cover `hardCover`: A hard black cover over the bed on its sides, a raised middle with a vent (with no bed: over the boot, or the roof's back half)
- Gull-wing work box `workBox`: A tall box in the body's colour on the bed: both its sides lift up on hinges along its top (with no bed: a smaller one on the boot, or the roof's back half)

## Armour > Sets

- **Also**: Junkyard, Riveted, Chainmail, Shield wall, Knight, Samurai, Dragon, Royal, Take all armour off

## Armour > Panels


### Armour > Panels: Door armour (`parts.armourDoors`)

- None `none`
- Bolted plates `bolted`: A heavy riveted plate over each door, a small one beside its handle
- Scrap plates `scrap`: Odd plates bolted one over the other
- Spiked plates `spiked`: A riveted plate with a row of spikes at its foot
- Riveted steel doors `riveted`: Whole doors of heavy plate: bands, big rivets, a lever for a handle
- Shield doors `shields`: Whole doors of old shields, cut and beaten to shape and welded together
- Junkyard doors `junkyard`: Whole doors of scrap: corrugated iron, a washing machine's door, a cut-up road sign
- Chainmail doors `mail`: Whole doors hung with chainmail under iron straps, its hem in points
- Knight's doors `knight`: Whole doors of fluted plate over pointed lames, like a suit of armour
- Samurai doors `samurai`: Whole doors of lacquered lames, each laced to the one over it
- Dragon scale doors `dragon`: Whole doors of overlapping keeled scales, three claws across them
- Royal doors `royal`: Whole doors of polished plate: a raised border, fluted columns, a jewel in a sunburst

### Armour > Panels: Bonnet armour (`parts.armourBonnet`)

- None `none`
- Bolted plate `plate`: A riveted plate over the bonnet
- Plate with a slot `slotted`: The same with a raised hood over a slot in it
- Riveted steel bonnet `riveted`: A whole bonnet of heavy plate: bands, big rivets, a bolted hatch
- Shield bonnet `shields`: A whole bonnet of old shields, cut and beaten to shape and welded together, a scrap-metal coat of arms on the biggest
- Junkyard bonnet `junkyard`: A whole bonnet of scrap: corrugated iron, tread plate, a road sign, a drum's lid
- Chainmail bonnet `mail`: A whole bonnet of chainmail on an iron spine, its hem in points
- Knight's visor `knight`: A whole bonnet like a helmet's visor: a keel, flutes, breathing slots
- Samurai helmet bonnet `samurai`: A whole bonnet like a ribbed helmet, two tall horns on its brow
- Dragon bonnet `dragon`: A whole bonnet of scales, spines down its middle, two eyes at its front
- Royal bonnet `royal`: A whole bonnet with a jewelled crown over a sunburst

### Armour > Panels: Bumper armour (`parts.armourBumpers`)

- None `none`
- Riveted girders `riveted`: Both bumpers of heavy plate, a riveted girder across each
- Crash barrier `junkyard`: A length of old crash barrier bolted across each
- Mail fringe `mail`: A thick iron bar across each, hung with chainmail
- Knight's lames `knight`: Overlapping polished lames across each
- Samurai lames `samurai`: Lacquered lames across each, laced with cord
- Dragon jaws `dragon`: Two scaled jaws across each, teeth between them
- Royal bumpers `royal`: Gold rails across each, a row of jewels between

### Armour > Panels: Front ram (`parts.armourRam`)

- None `none`
- Scoop ram `scoop`: A ribbed blade low before the nose, on a slotted plate and two posts
- Bar cage `cage`: Tubes round the whole nose, before the lamps and the grille

### Armour > Panels: Tyre armour (`parts.armourTyres`)

- None `none`
- Metal studs `studs`: Steel studs all round the tread and its shoulder
- Hub spikes `spikes`: A long steel spike out of each wheel's middle
- Studs and spikes `both`: Studded tyres and a spike at each hub

### Armour > Panels: Wheel covers (`parts.armourWheels`)

- None `none`
- Riveted discs `riveted`: A thick steel disc bolted over each rim
- Round shields `shields`: A domed round shield with a boss on each wheel
- Saw blades `junkyard`: A big old saw blade bolted on each wheel
- Strapped discs `mail`: A domed disc under six iron straps
- Fluted rondels `knight`: A round plate fluted from its middle
- Petal guards `samurai`: A six-petalled guard with a flower at its middle
- Dragon claws `dragon`: Eight claws curling out from the hub
- Sun wheels `royal`: A golden sun with a jewel at its middle

### Armour > Panels: Coat of arms (`parts.armourArms`) [with Bonnet armour: Shield bonnet]

- Crossed spanners `spanners`: Two spanners crossed behind a cog
- Crossed pistons `pistons`: Two pistons crossed under a bolt's head
- Winged wheel `wheel`: A spoked wheel between two wings
- Ram's head `ram`: A ram with curled horns
- Hound's head `hound`: A bristling hound
- Plain `plain`: No arms: a boss in its middle

## Armour > Windows

- **Side window armour** (`parts.armourSides`): the same as Windscreen armour on Armour > Windows
- **Rear window armour** (`parts.armourRear`): the same as Windscreen armour on Armour > Windows

### Armour > Windows: Windscreen armour (`parts.armourScreen`)

- None `none`
- Wire mesh `mesh`: Wire mesh in a frame, stood off the glass
- Bars `bars`: Steel rods in a frame, up and across
- Slats `slats`: Steel slats, tipped to see out between them
- Plate with a slit `slit`: Steel plate with a slit to see through

## Taxi & patrol > Parts

- **Colours of your own**: Taxi sign, Sign mark, Beacon, Beacon second colour

### Taxi & patrol > Parts: Taxi and patrol (`parts.roofSign`)

- None `none`
- Taxi lantern `taxiLantern`: A wide lantern sign across the roof, its mark front and back
- Taxi globe `taxiGlobe`: A round lamp on a collar, a band round it
- Patrol light bar `patrolBar`: Two long lenses and a siren speaker between them, on a raised stand
- Swept light bar `patrolVee`: The light bar with its lenses swept back from the speaker
- Beacon `beacon`: One round beacon on a magnet foot, over the driver

### Taxi & patrol > Parts: Door crest (`parts.doorCrest`)

- None `none`
- Cab lantern crest `crestLantern`: A roof lantern on a yellow disc
- Checker shield `crestChecker`: A shield of cab checkers under a dark band
- Patrol shield `crestPatrol`: A navy shield, a gold band and a white chevron
- Watchtower roundel `crestTower`: A white watchtower, its lamp lit, in a gold ring
- Ranger leaf `crestLeaf`: A pale leaf on a green disc

### Taxi & patrol > Parts: Fare meter (`parts.fareMeter`)

- None `none`
- Fare meter `dash`: A meter on the dash before the passenger, turned to the driver

## Taxi & patrol > Looks

- **Taxi looks** (`colors.paint`): Sunflower Cab, Mint Cab, Tangerine Cab, Plum Cab, Sky Cab, Night Cab
- **Patrol looks** (`colors.paint`): Panda Patrol, Harbour Patrol, Night Watch, Orchard Ranger, Violet Beat

## Taxi & patrol > Lamps

- **Beacons** [with Taxi and patrol: Patrol light bar]: Off, Steady, Flashing
- **Flash pattern** [with Taxi and patrol: Patrol light bar]: Side to side, Double flash, Together, Sweep
- **Also**: Night preview, Sign lit, Meter on

## Lights > Lamps

- **Also**: Night preview

### Lights > Lamps: Headlights (`parts.headlights`)

- Rectangular `rect`: The stock lamp: reflector and indicator in one
- Round `roundSingle`: One round lamp, the indicator beside it
- Twin round `roundTwin`: Two round lamps side by side
- Round pods `roundPod`: One big round lamp in a chrome ring, standing on a ribbed cheek panel in its own bucket, a round amber indicator by it
- Round eyes `roundEyes`: One big round lamp in a deep chrome bezel at each corner of a smooth nose, a round amber indicator by it
- Frog eyes `frogEye`: Big round lamps in long pods of the body colour, standing high and proud of the nose
- Pop-up headlights `popUp`: Lamp boxes that rise out of the bonnet (out of the nose on a body with no bonnet), the lamp on each box's front; down, the nose is smooth (an opening part, 'lamps')
- Cut-in `cutIn`: A round lamp and a small one beside it, sunk in funnels cut into a smooth nose
- Box four `boxFour`: Two square lamps a side in a black box standing on the nose, an amber indicator at its outer end
- Slim `slim`: A thin lamp strip right across each corner of a smooth nose
- Square `square`: A square sealed beam, the indicator beside it
- Slant `slant`: The stock lamp under a brow that slopes to the grille

### Lights > Lamps: Bumper indicators (`parts.cornerLamps`)

- None `none`
- Bumper corner indicators `amber`: An amber lamp set in each corner of the front bumper

### Lights > Lamps: Day lights (`parts.dayLights`)

- None `none`
- LED strips `ledStrips`: A strip of white diodes under each headlamp
- Halo rings `halo`: A ring of white light round each headlamp

### Lights > Lamps: Across the nose (`parts.noseStrip`)

- None `none`
- Light strip `lightStrip`: A thin strip of light from lamp to lamp
- Lamp band `lampBand`: A tall fluted lamp band from lamp to lamp
- Red front lamps `redLamps`: Two round red lamps on the nose between the headlamps, flashing with the beacons (a fire or rescue van, photo 46)

### Lights > Lamps: Light covers (`parts.lightCovers`)

- None `none`
- Clear `clear`: A smooth clear cover over the socket
- Yellow film `yellow`: The lenses tinted yellow
- Smoked covers `smoked`: Dark smoked covers over the lamps (photo 4)
- Eyelids `eyelids`: Body-colour lids over the top of the lamps

### Lights > Lamps: Fog lamps (`parts.fogLamps`)

- None `none`
- Round yellow `roundYellow`: Two round yellow lamps on the bumper
- Square `square`: Two flat white lamps on the bumper
- Square yellow `squareYellow`: Two square yellow pods on the bumper
- Rally pods `rallyPods`: Four big lamps on a bar before the grille

### Lights > Lamps: Taillights (`parts.taillights`)

- Stock `stock`: Indicator, tail and reverse in one tall lamp
- Round `round`: Two round lamps, one over the other
- Clear `clear`: Clear lenses over chrome, coloured bulbs
- Smoked `smoked`: The stock lamp behind dark lenses
- LED bar `ledBar`: Thin bright bars on a dark panel

### Lights > Lamps: Across the tail (`parts.rearBar`)

- None `none`
- Light bar `lightBar`: A red bar of light from lamp to lamp
- Panel louvres `louvres`: Slats in the body's colour between the lamps

## Lights > Glow

- **Colours of your own**: Glow
- **Also**: Night preview

### Lights > Glow: Underglow (`parts.underglow`)

- None `none`
- Sides `sides`: A tube under each sill
- Full `full`: Tubes under the sills and across both ends

### Lights > Glow: Under-dash glow (`parts.dashGlow`)

- None `none`
- Under-dash glow `on`: A tube under the dash, lighting the footwells

## Interior > Seats

- **Colours of your own**: Seats, Seat panels, Seat pattern

### Interior > Seats: Seats (`parts.seats`)

- Buckets `buckets`: Two shaped seats with side bolsters and headrests
- Bench `bench`: One seat right across, a low back
- Split bench `splitBench`: Two flat halves side by side, each with its own back
- Racing buckets `racing`: Deep fixed-back shells with shoulder wings
- Captain chairs `captain`: Wide, tall armchairs with an armrest each

### Interior > Seats: Seat cover (`parts.seatCover`)

- Plain `plain`: Grained vinyl with pleated panels
- Velour `velour`: Soft brushed cloth in wide channels
- Corduroy `corduroy`: Fine ribbed cloth
- Quilted diamond `quilted`: Leather stitched in diamonds
- Check inserts `check`: A woven check in the panels, vinyl round it
- Leather `leather`: Smooth leather, a seam across each panel
- Pleated leather `pleated`: Fat stitched rolls across the seat
- Button tufted `tufted`: Leather puffed into diamonds by deep buttons
- Suede `suede`: Soft brushed suede, no seams
- Bouclé `boucle`: Fluffy looped wool, flecked
- Shag fur `shag`: Long shaggy fur right round the seat
- Sport cloth `sportCloth`: Woven cloth flecked in the pattern colour, fine channels
- Herringbone tweed `tweed`: A woven zigzag of two threads right round the seat
- Tartan `tartan`: Plaid in three colours right round the seat
- Zebra stripe `zebra`: Wavy stripes woven right round the seat
- Harlequin `harlequin`: Cloth in diamonds of two colours
- Striped vinyl `stripes`: Two-tone vinyl, a stripe down each pleat
- Quilted motifs `motifs`: Soft quilting, a little star or heart printed in each diamond

### Interior > Seats: Seat sides (`parts.seatSides`)

- As the cover `match`: The cover's own sides
- Vinyl `vinyl`: Grained vinyl
- Leather `leather`: Smooth leather
- Suede `suede`: Soft brushed suede
- Cloth `cloth`: Plain woven cloth
- Velour `velour`: Soft brushed velour
- Corduroy `corduroy`: Fine ribbed cloth

### Interior > Seats: Harness

- None `none`
- Four-point `fourPoint`: Two shoulder straps and a lap belt on each bucket

### Interior > Seats: Rear (`parts.rearCabin`)

- Rear seat `seat`: A bench (where the body has a second row)
- Fold-flat seats `foldFlat`: The rear backrest folded down flat
- Cargo floor `cargoFloor`: No rear seat: a flat load floor with runners

## Interior > Cabin

- **Colours of your own**: Curtains

### Interior > Cabin: Steering wheel (`parts.steering`)

- Stock two-spoke `twoSpoke`: A plain wheel, a wide pad
- Three-spoke `threeSpoke`: A sport wheel, a round boss
- Deep dish `deepDish`: The rim far out on three long spokes
- Small race `smallRace`: Small and thick, a flat bottom
- Thin retro `thinRetro`: A big thin wooden rim on slim bright spokes

### Interior > Cabin: Gear lever (`parts.shifter`)

- Floor `floor`: A lever in a gaiter on the floor
- Column `column`: A stalk on the steering column
- Short shift `short`: A short lever on a raised plinth

### Interior > Cabin: Gear knob (`parts.shiftKnob`)

- Ball `ball`: A round black knob
- Tall `tall`: A long bright grip
- Clear `clear`: A clear plastic ball with a little shape inside

### Interior > Cabin: Dash (`parts.dash`)

- Stock `stock`: The dash as the body has it
- Gauge pod `gaugePod`: Three extra dials in a pod, turned to the driver
- Screen `screen`: A flat screen on a foot in the middle

### Interior > Cabin: Mats (`parts.mats`)

- Plain `plain`: Ribbed rubber
- Chequer `chequer`: Two-colour squares

### Interior > Cabin: Dash ornament (`parts.ornament`)

- None `none`: Nothing on the dash
- Helmet `helmet`: A little racing helmet on the dash, a stripe over it
- Nodding dog `figure`: A nodding dog on the dash
- Hanging charm `charm`: A lucky charm on a cord under the mirror, a tassel
- Musical air horns `airHorns`: A row of five chrome trumpets on the dash, stepped short to long, their bells to the windscreen (photo 52)

### Interior > Cabin: Curtains (`parts.curtains`)

- None `none`: Bare windows
- Tied back `tied`: Gathered and tied at each end under a frilled pelmet
- Drawn `drawn`: Pulled shut across the glass

### Interior > Cabin: Roll cage (`parts.rollCage`)

- None `none`
- Half cage `half`: A hoop behind the front seats, stays to the back
- Full cage `full`: The hoop, bars along the roof and down the pillars

## Interior > Condition


### Interior > Condition: Condition (`parts.interiorWear`)

- Like new `likeNew`: Clean and fresh: as made, or renovated
- Used `used`: A daily driver: a little faded, the driver's seat worn in, a faint stain
- Worn `worn`: Heavily used: faded and grubby, a split seam, stains, a cracked dash top, knobs missing
- Wrecked `wrecked`: Been in an accident: torn seats, a broken backrest, the stereo gone, smoke and a little char

### Interior > Condition: Blood inside (`parts.bloodInside`)

- None `none`: Clean
- Spots `spots`: Drops and a splat or two round the driver's seat
- Splattered `splattered`: Splats and runs on the seats, the dash, the doors and the roof lining, a hand print on the glass
- Soaked `soaked`: The seats soaked, pools on the floor, runs down everything, hand prints dragged down the glass

### Interior > Condition: Mud inside (`parts.mudInside`)

- None `none`: Clean
- Muddy boots `boots`: Boot prints and crumbs on the floor and the mats
- Tracked in `tracked`: The floor muddy, smears on the seat edges and low on the doors, where someone climbs in and out

## Interior > Back


### Interior > Back: Back

- Empty `none`: Nothing in the back
- Lined `lined`: Carpet on the floor and lined side panels, in the back colour
- Camper `camper`: Wood-lined: a raised bed with a mattress, a blanket, pillows and a teddy, storage tubs under it (in a truck's bed: the bed platform on the bed)
- Tools `tools`: A pegboard of tools, a rolling tool chest, a toolbox and a fuel can
- Bikes and boards `bikes`: A BMX bike, two skateboards and a helmet
- Skate pile `skatePile`: Skateboards on their edges leant against the sides and each other, a helmet
- Lounge `lounge`: Shag carpet on the floor and the sides, a couch with cushions, fairy lights along the roof
- Trash `trash`: Bin bags, crushed and empty cans, a bottle, snack wrappers
- Computer junk `computers`: Old monitors, computers, a CRT, a carton of tapes, disks and drives
- Tiny room `tinyRoom`: Done up as a little room: carpet, posters, a beanbag, a TV and a console, a lamp, a plant, records
- Bottle crates `bottleCrates`: Crates of soda bottles, two high, strapped: the top ones open
- Bar `bar`: A little bar along the side: a counter, a shelf of bottles, glasses, taps, lights
- Show van `showVan`: Button-tufted padding on the walls and the ceiling, a checker floor, a bed along one side, cabinets with porthole doors and a control panel along the other
- Camp kitchen `campKit`: Wood-lined: a cushioned bench along one side, a kitchen unit with a sink and a hob along the other, cupboards over it where the roof is high (in a truck's bed: the bench and the unit on the bed)
- Sound wall `soundWall`: A wall of speakers right across, facing the back: big cones in carpeted boxes, a row of horns on top
- Car parts `parts`: Brake discs in stacks, suspension arms and an axle
- Four-wheeler `atv`: A small ATV
- Lumber `lumber`: Long boards on the guard frame under a cargo net, strapped down
- Crates `crates`: Plastic crates stacked two high, strapped
- Hay bales `hay`: Straw bales, a row on top
- Sacks `sacks`: Full sacks laid in rows, strapped
- Firewood `firewood`: Logs piled over the sides
- Tarp `tarp`: A tarp strapped flat over the bed, its load under it
- Canopy `canopy`: A tall cover on a frame over the bed, roped down, a window at the back
- Paper load `paper`: Bundled newspapers and magazines tied with twine, flattened cartons and a box; roped down in a bed
- Shop box `shopBox`: A tall box on the bed (or, with no bed, on the body behind the front doors: a box back), out over the cab's roof where there is room behind the seats: a big hatch in its kerb side lifts up, a rolled awning over it, double doors at its back, a stripe along its foot

## Engine > Engine

- **Colours of your own**: Engine cover, Plug leads

### Engine > Engine: Engine bay (`parts.engineView`)

- 2D: Picture 1 `picture1`: A drawn engine bay laid in the bay
- 2D: Picture 2 `picture2`: Another drawn engine bay laid in the bay
- 3D: Modelled engine `model`: The modelled engine and its parts

### Engine > Engine: Engine (`parts.engine`)

- Stock three-cylinder `stockThree`: A small single-cam three, across the car
- Twin-cam turbo three `turboThree`: Twin cams, a turbo on the manifold
- Four-cylinder swap `fourSwap`: A bigger twin-cam turbo four from a larger car
- Electric motor `electric`: A motor and its inverter, orange cables, a pack under the floor

### Engine > Engine: Intake (`parts.intake`)

- Stock box `box`: A black air box with a hose
- Pod filter `pod`: An open cone filter on the pipe

### Engine > Engine: Intercooler

- None `none`: The turbo blows straight to the throttle
- Top-mount `top`: A flat core over the engine
- Front-mount `front`: A wide core behind the grille

### Engine > Engine: Strut brace (`parts.strutBrace`)

- None `none`: Bare strut tops
- Strut brace `bar`: A polished bar across the bay

### Engine > Engine: Battery (`parts.battery`)

- Stock `stock`: A full-size battery
- Small race `race`: A small light battery under a clamp

### Engine > Engine: Radiator (`parts.radiator`)

- Stock `stock`: A thin core, black tanks, a fan
- Alloy race `race`: A thick bright core, polished tanks

## Engine > Under


### Engine > Under: Skid plates (`parts.skidPlates`)

- None `none`: The sump and the tank bare
- Skid plates `plates`: A plate under the engine, a tray under the tank

### Engine > Under: Spare wheel (`parts.spareWheel`)

- None `none`: No spare under the floor
- Under the floor `under`: A spare wheel flat in a well, on a cradle

## Livery > Livery

- **Paint jobs** (`parts.livery`): Swamp Monster, Wind Rider, Midnight Lowrider, Venom Web, Plum Scroll, Machine Within, Meadow, Gallery, Fiesta, Comic Dusk, Night Shift, River Festival, Eight Bit, Ink Dart, Block Party, Bubblegum Blaze, Record Shelf, Arcade Carpet, Deep Space
- **Colours of your own**: Livery colour, Livery second colour, Livery third colour, Number ground, Numerals
- **Also**: Race number

### Livery > Livery: Livery (`parts.livery`)

- None `none`: Plain paint
- Twin stripes `twinStripes`: Two racing stripes nose to tail, pinstriped
- Centre stripe `centreStripe`: One wide stripe over the middle
- Offset stripe `offsetStripe`: A stripe down one side of the top
- Side stripe `beltStripe`: A band and a pinstripe right round the car
- Sill stripe `rockerStripe`: A low stripe between the wheels, cut in
- Rally split `rallySplit`: The tail in a second colour, cut on a slant
- Fade to the tail `fadeBack`: The colour fades in toward the back
- Fade from the sills `fadeUp`: The colour fades out going up
- Speed blocks `speedBlocks`: '80s leaning blocks, smaller to the front
- Zigzag `zigzag`: A '90s zigzag band and its echo
- Swoosh `swoosh`: A '90s brush sweep rising to the tail
- Three bands `heritage`: Three bands along the side, up over the roof
- Chequered sills `checker`: Two rows of checks between the wheels
- Flames `flames`: Flames from the nose, licking back
- Cab band `cabBand`: A chequered band right round the car, lined
- Cab panels `cabDoors`: The side between the wheels in a second colour, a stripe at its foot
- Patrol two-tone `patrolHalves`: The lower body, the bonnet and the tail in a second colour
- Patrol band `patrolBand`: A wide band along the side, hashed at the tail
- Business stripe `businessStripe`: A shop or trade van's broad band along each side from the nose to the tail, its front end cut on a slant, a fine line under it
- Lightning `lightning`: A bolt down each side from the nose to the tail, edged
- Diagonal bands `diagonalBands`: Three wide bands leaning back up each side and on over the roof
- Sunrise `sunrise`: A '70s sun rising from the sill between the wheels, ringed in three colours
- Broadcast `broadcast`: A station car: the lower body in one colour under a fine line, signal waves ringing out over the rear wheel
- Manga ink `mangaInk`: Drawn like a comic: ink outlines along the panels, the lower body cross-hatched in shadow. The paint is the paper
- Manga screentone `mangaTone`: Ink outlines, and screentone dots that grow toward the sills
- Manga speed lines `mangaSpeed`: Speed lines streaking back along the sides and over the roof, a few in a second colour
- Manga burst `mangaBurst`: Focus lines closing in on a jagged flash in the middle of each side
- Manga spot colour `mangaSpot`: Ink outlines and hatching, the tail in one spot colour that breaks up into dots toward the nose
- Monster face `monsterFace`: A roaring mouth of crooked teeth across the bumper, staring eyes round the lamps, a furrowed brow over the bonnet. Skin, mouth, teeth
- Flowing hair `flowingHair`: A face drawn in line behind the front wheel, its hair streaming back along the side in coloured locks
- Lowrider panels `candyPanels`: Borders within borders on every panel, the middles fading from deep to bright under fine lines. Made for candy or metal flake
- Web fans `webFans`: Spider-web fans in the bonnet and the roof, fish scales along the sides, broad borders round them
- Show scrolls `showScrolls`: Lined spears on the bonnet and the roof, a vine of scrolls curling along each side
- Torn open `tornOpen`: The paint torn away at the back: riveted plate under it, and in its openings gears, pipes and coils
- Folk flowers `folkFlowers`: Big daisies, leaves growing up from the sills, a dragonfly on the nose, outlined by hand
- Colour grid `colourGrid`: Blocks of white and three plain colours in a grid of black bars
- Serape stripes `serape`: A striped blanket's colours nose to tail over the car, ending in a sweep down the sides
- Comic sunset `comicSunset`: Streaks of two colours fading into each other, the panels outlined and ticked in brushed ink, the third colour
- Skeleton driver `boneDriver`: A skeleton at the wheel painted on each door, as if the door were clear. Bones, seat, ink
- Koi and waves `koiWaves`: Koi leaping through clawed waves that climb to the tail. Fish, sea, foam
- Pixels `pixels`: The whole car in squares drifting from colour to colour
- Line scallops `lineScallops`: Bold lines laid inside each panel, a deep U within them, long thin darts between
- Street shapes `streetShapes`: Clouds, drips, blocks, arrows and checks crowded together in one thick black line. No words
- Flame licks `flameLicks`: Long licks of flame curling back from the nose, the wheels and the screen, lined in the second colour
- Colour bands `colourBands`: Broad bands right round the car from nose to tail, each its own colour
- Neon geometry `neonGeometry`: Leaning bars, frames, triangles, dots and checks in bright colours. Boldest on a black car
- Galaxy `galaxy`: Clouds of coloured gas and light from end to end, thick with stars. Deep, bright, light

### Livery > Livery: Race number (`parts.number`)

- None `none`: No number
- Roundel `roundel`: Black on a white disc
- Panel `panel`: Black on a white panel, a rally door plate
- Plain `plain`: White numerals, edged black
- Colour disc `disc`: A disc in the number's colour, ringed, its numerals in the second
- Number board `board`: A square board in the number's colour, lined, its numerals in the second
- Shadowed `shadowed`: Big numerals in the number's colour, a drop shadow in the second
- Sprayed on `sprayed`: Big rough numerals sprayed on by hand in the number's colour over a loose pass of the second, running where it is thick

### Livery > Livery: Number on top (`parts.numberTop`) [with Race number: Roundel]

- Doors only `none`: The number on the doors
- Bonnet `bonnet`: On the bonnet too (a body with none: on the roof's front)
- Roof `roof`: On the roof too
- Bonnet and roof `both`: On the bonnet and on the roof

## Livery > Wrap

- **Colours of your own**: Wrap colour, Wrap second colour
- **Also**: Character on the wrap, Picture on the wrap

### Livery > Wrap: Itasha wrap (`parts.wrap`)

- None `none`: No wrap
- Petal storm `petals`: Blossoms thick on a field of colour at the tail, blown loose toward the nose
- Star burst `starburst`: Rays bursting from behind the character, sparkles between them
- Ribbons `ribbons`: Ribbons streaming back along the car, thinning to the nose
- Halftone `halftone`: Printed dots: a field of colour at the tail breaking into dots that shrink to nothing
- Airbrushed flames `flameMural`: Fire rising from the sills in airbrushed shades, the first colour at its heart, the second at its tips
- Desert sunset `desertMural`: An airbrushed scene the length of the car: the sky shading from the first colour at the horizon to the second, a low sun, mesas and cactus in silhouette
- Picture only `picture`: Just the character, no backdrop
- Picture mural `mural`: Your picture airbrushed across the whole side, soft at its edges (a wide picture suits it); no backdrop

## Livery > Lettering

- **Colours of your own**: Lettering, Lettering shadow
- **Also**: Side script, Sign name, Sign line

### Livery > Lettering: Side script (`parts.script`)

- None `none`: No script
- Handwriting `hand`: Brush handwriting, underlined with a stroke
- Blackletter `blackletter`: Old broken letters, shadowed
- Comic `comic`: Bold comic capitals, shadowed
- Arcade `arcade`: Chunky arcade capitals, outlined

### Livery > Lettering: Signwriting (`parts.signwriting`)

- None `none`: No signwriting
- Arched name `arch`: The name on an arch, the trade under it, ruled
- Oval badge `oval`: The name and the trade in an oval badge
- Framed panel `panel`: A script name over the trade in a lined frame
- Menu board `menu`: A board: the name as its heading, then the trade's words (put commas between them): four on a body with the room, the first two on a short door

## Livery > Stickers


### Livery > Stickers: Door stickers (`parts.stickerDoor`)

- None `none`
- Best, kill, take `rowTurbo`: A row of makers' labels
- wang, butt, Fart `rowStreet`: A row of makers' labels
- Bean, Best, yama `rowTrack`: A row of makers' labels
- Fart, kill, butt `rowLoud`: A row of makers' labels

### Livery > Stickers: Rear quarter sticker (`parts.stickerQuarter`)

- None `none`
- Best over take `stackTurbo`: Two makers' labels
- wang over butt `stackStreet`: Two makers' labels
- Bean over yama `stackTrack`: Two makers' labels
- Bolt `bolt`: A yellow lightning bolt
- Star `star`: A red star
- Fireball `fireball`: A fireball with its tail
- Checkers `checkers`: A chequered patch
- Gear `gear`: A steel cog
- Daisy `flower`: A '90s daisy
- Black cat `cat`: A black cat, yellow eyes
- Sunny `sun`: A smiling sun
- Heart `heart`: A pink heart
- Ghost `ghost`: A small friendly ghost
- Cherries `cherry`: Two cherries on a stalk
- Peak `peak`: A mountain roundel
- Wave `wave`: A breaking wave
- Lucky die `die`: A die on its five
- Chevrons `chevrons`: Speed chevrons
- Ball `ball`: A violet ball
- Ice cream cone `cone`: A pink scoop in a waffle cone, a cherry on top
- Ice lolly `lolly`: A three-flavour ice lolly with a bite out of it
- Cherries (2) `cherries`: Two cherries on their stems
- Sunburst `sunburst`: A roundel: a sun on the sea, its rays fanning over the sky

### Livery > Stickers: Bonnet sticker (`parts.stickerBonnet`)

- None `none`
- Bolt `bolt`: A yellow lightning bolt
- Star `star`: A red star
- Fireball `fireball`: A fireball with its tail
- Checkers `checkers`: A chequered patch
- Gear `gear`: A steel cog
- Daisy `flower`: A '90s daisy
- Black cat `cat`: A black cat, yellow eyes
- Sunny `sun`: A smiling sun
- Heart `heart`: A pink heart
- Ghost `ghost`: A small friendly ghost
- Cherries `cherry`: Two cherries on a stalk
- Peak `peak`: A mountain roundel
- Wave `wave`: A breaking wave
- Lucky die `die`: A die on its five
- Chevrons `chevrons`: Speed chevrons
- Ball `ball`: A violet ball
- Ice cream cone `cone`: A pink scoop in a waffle cone, a cherry on top
- Ice lolly `lolly`: A three-flavour ice lolly with a bite out of it
- Cherries (2) `cherries`: Two cherries on their stems
- Sunburst `sunburst`: A roundel: a sun on the sea, its rays fanning over the sky

### Livery > Stickers: Side window stickers (`parts.stickerWindow`)

- None `none`
- Bolt `bolt`: A yellow lightning bolt
- Star `star`: A red star
- Gear `gear`: A steel cog
- Daisy `flower`: A '90s daisy
- Black cat `cat`: A black cat, yellow eyes
- Sunny `sun`: A smiling sun
- Heart `heart`: A pink heart
- Ghost `ghost`: A small friendly ghost
- Cherries `cherry`: Two cherries on a stalk
- Peak `peak`: A mountain roundel
- Lucky die `die`: A die on its five
- Ball `ball`: A violet ball
- Ice cream cone `cone`: A pink scoop in a waffle cone, a cherry on top
- Ice lolly `lolly`: A three-flavour ice lolly with a bite out of it
- Cherries (2) `cherries`: Two cherries on their stems
- Sunburst `sunburst`: A roundel: a sun on the sea, its rays fanning over the sky

### Livery > Stickers: Back window sticker (`parts.stickerRear`)

- None `none`
- Your picture `wrapPicture`: The wrap's picture (Livery, Wrap) filling the back window: a mural
- よかった `stripYellow`: Yellow on black
- ding `shopGreen`: A shop: white on green
- Okay `moonNavy`: A night club: a moon
- bong `starRed`: A star and a word
- ウエスト `bearYellow`: A tuner: black on yellow
- Bolt `bolt`: A yellow lightning bolt
- Star `star`: A red star
- Fireball `fireball`: A fireball with its tail
- Checkers `checkers`: A chequered patch
- Gear `gear`: A steel cog
- Daisy `flower`: A '90s daisy
- Black cat `cat`: A black cat, yellow eyes
- Sunny `sun`: A smiling sun
- Heart `heart`: A pink heart
- Ghost `ghost`: A small friendly ghost
- Cherries `cherry`: Two cherries on a stalk
- Peak `peak`: A mountain roundel
- Wave `wave`: A breaking wave
- Lucky die `die`: A die on its five
- Chevrons `chevrons`: Speed chevrons
- Ball `ball`: A violet ball
- Ice cream cone `cone`: A pink scoop in a waffle cone, a cherry on top
- Ice lolly `lolly`: A three-flavour ice lolly with a bite out of it
- Cherries (2) `cherries`: Two cherries on their stems
- Sunburst `sunburst`: A roundel: a sun on the sea, its rays fanning over the sky

## Livery > Plates

- **Also**: Plate, Banner

### Livery > Plates: Plates (`parts.plate`)

- White `white`: Green on white
- Yellow `yellow`: Black on yellow
- Black `black`: Silver on black, an older plate
- Green `green`: White on green
- Blue band `band`: Black on white, a blue band: a '90s plate

### Livery > Plates: Front plate (`parts.plateFront`)

- Fitted `fitted`: A plate front and rear
- None `none`: The front plate taken off

### Livery > Plates: Windscreen banner (`parts.banner`)

- None `none`
- Plain strip `plain`: A dark sun strip
- Your words `text`: White on a dark strip: type them
- ding `shopGreen`: A shop: white on green
- ウエスト `bearYellow`: A tuner: black on yellow
- Okay `moonNavy`: A night club: yellow on navy

## Livery > Wear


### Livery > Wear: Wear (`parts.wear`)

- Showroom `showroom`: As new
- Scratched `scratched`: Scuffed corners, stone chips, a few scratches
- Weathered `weathered`: Sun-faded top, chips
- Rusty `rusty`: Rust at the arches, sills and edges
- Barn find `barnFind`: Left for years: the paint faded and chalky, rust through the panels and in runs under the windows, rusty wheels, a film of dust
- Primer door `primerDoor`: One door from another car, in primer

### Livery > Wear: Dirt (`parts.dirt`)

- Clean `clean`: Washed
- Dusty `dusty`: Road dust low down and on the tail
- Muddy `muddy`: Mud thrown up behind the wheels and along the sills

## Damage > Panels

- **Whole car**: Good, Beat up, Damaged, Wrecked
- **Front bumper** (`damage.bumper.front`): Good, Beat up `beatUp`, Damaged `damaged`, Wrecked `wrecked`
- **Front panel** (`damage.panel.front`): Good, Beat up `beatUp`, Damaged `damaged`, Wrecked `wrecked`
- **Bonnet or front panel** (`damage.bonnet`): Good, Beat up, Damaged, Wrecked
- **Front right wing** (`damage.wing.front.right`): Good, Beat up `beatUp`, Damaged `damaged`, Wrecked `wrecked`
- **Front left wing** (`damage.wing.front.left`): Good, Beat up `beatUp`, Damaged `damaged`, Wrecked `wrecked`
- **Right door** (`damage.door.right`): Good, Beat up `beatUp`, Damaged `damaged`, Wrecked `wrecked`
- **Left door** (`damage.door.left`): Good, Beat up `beatUp`, Damaged `damaged`, Wrecked `wrecked`
- **Right sill and skirt** (`damage.sill.right`): Good, Beat up `beatUp`, Damaged `damaged`, Wrecked `wrecked`
- **Left sill and skirt** (`damage.sill.left`): Good, Beat up `beatUp`, Damaged `damaged`, Wrecked `wrecked`
- **Rear right wing** (`damage.wing.rear.right`): Good, Beat up `beatUp`, Damaged `damaged`, Wrecked `wrecked`
- **Rear left wing** (`damage.wing.rear.left`): Good, Beat up `beatUp`, Damaged `damaged`, Wrecked `wrecked`
- **Body sides and pillars** (`damage.shell`): Good, Beat up `beatUp`, Damaged `damaged`, Wrecked `wrecked`
- **Roof** (`damage.roof`): Good, Beat up `beatUp`, Damaged `damaged`, Wrecked `wrecked`
- **Boot, hatch or tailgate** (`damage.boot`): Good, Beat up `beatUp`, Damaged `damaged`, Wrecked `wrecked`
- **Rear panel** (`damage.panel.rear`): Good, Beat up `beatUp`, Damaged `damaged`, Wrecked `wrecked`
- **Rear bumper** (`damage.bumper.rear`): Good, Beat up `beatUp`, Damaged `damaged`, Wrecked `wrecked`
- **Exhaust** (`damage.exhaust`): Good, Beat up, Damaged, Wrecked
- **Truck bed** (`damage.bed`): Good, Beat up `beatUp`, Damaged `damaged`, Wrecked `wrecked`
- **Front right door** (`damage.door.front.right`): Good, Beat up `beatUp`, Damaged `damaged`, Wrecked `wrecked`
- **Front left door** (`damage.door.front.left`): Good, Beat up `beatUp`, Damaged `damaged`, Wrecked `wrecked`
- **Rear right door** (`damage.door.rear.right`): Good, Beat up `beatUp`, Damaged `damaged`, Wrecked `wrecked`
- **Rear left door** (`damage.door.rear.left`): Good, Beat up `beatUp`, Damaged `damaged`, Wrecked `wrecked`
- **Top** (`damage.top`) [with Top: Pop-up top]: Good, Beat up, Damaged, Wrecked
- **Roof parts** (`damage.roofGear`) [with Roof: Roof rack]: Good, Beat up `beatUp`, Damaged `damaged`, Wrecked `wrecked`
- **Bed parts** (`damage.bedTop`) [with Bed parts: Side tool boxes]: Good, Beat up, Damaged, Wrecked
- **Front ram** (`damage.ram`) [with Front ram: Scoop ram]: Good, Beat up `beatUp`, Damaged `damaged`, Wrecked `wrecked`
- **Windscreen armour** (`damage.guard.windscreen`) [with Windscreen armour: Wire mesh]: Good, Beat up `beatUp`, Damaged `damaged`, Wrecked `wrecked`
- **Right side window armour** (`damage.guard.side.right`) [with Side window armour: Wire mesh]: Good, Beat up `beatUp`, Damaged `damaged`, Wrecked `wrecked`
- **Left side window armour** (`damage.guard.side.left`) [with Side window armour: Wire mesh]: Good, Beat up `beatUp`, Damaged `damaged`, Wrecked `wrecked`
- **Rear window armour** (`damage.guard.rear`) [with Rear window armour: Wire mesh]: Good, Beat up `beatUp`, Damaged `damaged`, Wrecked `wrecked`
- **Roof weapon** (`damage.weapon.roof`) [with Roof weapon: Heavy machine gun]: Good, Beat up `beatUp`, Damaged `damaged`, Wrecked `wrecked`
- **Bonnet weapon** (`damage.weapon.bonnet`) [with Bonnet weapon: Minigun]: Good, Beat up, Damaged, Wrecked
- **Right side weapon** (`damage.weapon.side.right`) [with Side weapons: Door machine guns]: Good, Beat up `beatUp`, Damaged `damaged`, Wrecked `wrecked`
- **Left side weapon** (`damage.weapon.side.left`) [with Side weapons: Door machine guns]: Good, Beat up `beatUp`, Damaged `damaged`, Wrecked `wrecked`

## Damage > Glass & lights

- **Windscreen** (`damage.windscreen`): Good, Beat up `beatUp`, Damaged `damaged`, Wrecked `wrecked`
- **Right door window** (`damage.window.door.right`): Good, Beat up `beatUp`, Damaged `damaged`, Wrecked `wrecked`
- **Left door window** (`damage.window.door.left`): Good, Beat up `beatUp`, Damaged `damaged`, Wrecked `wrecked`
- **Right side window** (`damage.window.quarter.right`): Good, Beat up `beatUp`, Damaged `damaged`, Wrecked `wrecked`
- **Left side window** (`damage.window.quarter.left`): Good, Beat up `beatUp`, Damaged `damaged`, Wrecked `wrecked`
- **Rear window** (`damage.window.rear`): Good, Beat up `beatUp`, Damaged `damaged`, Wrecked `wrecked`
- **Right headlight** (`damage.headlight.right`): Good, Beat up `beatUp`, Damaged `damaged`, Wrecked `wrecked`
- **Left headlight** (`damage.headlight.left`): Good, Beat up `beatUp`, Damaged `damaged`, Wrecked `wrecked`
- **Right tail light** (`damage.taillight.right`): Good, Beat up `beatUp`, Damaged `damaged`, Wrecked `wrecked`
- **Left tail light** (`damage.taillight.left`): Good, Beat up `beatUp`, Damaged `damaged`, Wrecked `wrecked`
- **Front right door window** (`damage.window.door.front.right`): Good, Beat up `beatUp`, Damaged `damaged`, Wrecked `wrecked`
- **Front left door window** (`damage.window.door.front.left`): Good, Beat up `beatUp`, Damaged `damaged`, Wrecked `wrecked`
- **Rear right door window** (`damage.window.door.rear.right`): Good, Beat up `beatUp`, Damaged `damaged`, Wrecked `wrecked`
- **Rear left door window** (`damage.window.door.rear.left`): Good, Beat up `beatUp`, Damaged `damaged`, Wrecked `wrecked`
- **Roof windows** (`damage.window.roof`) [with Roof windows: Roof window strip]: Good, Beat up `beatUp`, Damaged `damaged`, Wrecked `wrecked`

## Damage > Tyres

- **All tyres** (`tyres.rear.left`): Good, Flat `flat`, Bare rim `rim`
- **Front right tyre** (`tyres.front.right`): Good, Flat `flat`, Bare rim `rim`
- **Front left tyre** (`tyres.front.left`): Good, Flat `flat`, Bare rim `rim`
- **Rear right tyre** (`tyres.rear.right`): Good, Flat `flat`, Bare rim `rim`
- **Rear left tyre** (`tyres.rear.left`): Good, Flat `flat`, Bare rim `rim`

## Damage > Blood, mud, paint & snow

- **Colours of your own**: Splattered paint

### Damage > Blood, mud, paint & snow: Blood (`parts.blood`)

- None `none`: Clean
- Light `light`: A few drops and a splat or two on the nose and the bonnet
- Medium `medium`: Splats and runs over the front, the windscreen smeared
- Heavy `heavy`: The front drenched, runs down every panel, the sills sprayed
- All over `allOver`: Splats and runs on every side, the roof, the back and underneath too
- Drenched all over `drenched`: Every part covered, front to back, roof and underside

### Damage > Blood, mud, paint & snow: Mud (`parts.mud`)

- None `none`: Clean
- Light `light`: Spray behind the wheels and along the sills
- Medium `medium`: Splatter halfway up the sides, the nose and the tail, the windscreen wiped
- Heavy `heavy`: The sides thick with it up to the windows, splats on the bonnet and the roof
- Caked `caked`: Mud over the whole car, the paint showing in patches, a wiped windscreen to see through

### Damage > Blood, mud, paint & snow: Paint splatter (`parts.paintSplash`)

- None `none`: Clean
- A few splats `splats`: Splats here and there on every side, running where they hit
- Through a barrel `barrel`: The nose, the bonnet and the windscreen drenched, blown back in strings along the roof and the sides, the screen wiped
- Down the left side `left`: A bucketful thrown over the left side, dripping down the doors
- Down the right side `right`: A bucketful thrown over the right side, dripping down the doors
- A row of barrels `colours`: Through several barrels, a different colour in each: pink, yellow, turquoise and orange run into each other
- Covered `covered`: Paint over nearly all of the car, every side, the screen wiped

### Damage > Blood, mud, paint & snow: Frost and snow (`parts.snow`)

- None `none`: Clean
- Frosted `frost`: A cold morning: rime on the bonnet and the roof, frost creeping in from the edges of the glass
- Iced over `ice`: Ice right across the windscreen and the windows, the panels glazed and streaked with it
- Snowed on `snow`: Snow lying on everything that faces up, the windscreen wiped, spray frozen on the sills
- Deep snow `deep`: Snow thick on the top and blown up the sides, the windows packed, only the wipers' sweep clear

### Damage > Blood, mud, paint & snow: Bullet holes (`parts.bullets`)

- None `none`: Clean
- Stray shots `stray`: A few single holes on each side, the nose and the tail
- Bursts `bursts`: Short bursts from an automatic: ovals of holes, thick at the middle where they run together
- Raked `raked`: A line of long, glancing holes along each side and across the nose and the tail
- Buckshot `buckshot`: Shotgun blasts: nine small holes each, from a tight ragged one close up to a wide spread
- Heavy gun `cannon`: A few great torn holes, the metal peeled back round them
- Riddled `riddled`: Holes all over: the sides, the glass, the bonnet, the roof, the nose and the tail

## Weapons > Weapons

- **Colours of your own**: Weapon paint

### Weapons > Weapons: Roof weapon (`parts.roofWeapon`)

- None `none`
- Heavy machine gun `heavyGun`: A heavy machine gun on a post in a ring on the roof, a belt running in from its ammunition box, two hand grips at the back
- Twin machine guns `twinGuns`: Two belt-fed machine guns side by side on one crossbar, turning and tilting together
- Cannon turret `turret`: A low armoured turret, a short thick cannon between its cheeks, a hatch and a sight on top, a bin behind
- Rocket rack `rocketRack`: Two boxes of four rockets either side of a post (on a roof too narrow for two: one box of six)
- Double cannon `doubleCannon`: Two big-bore cannons, one set a little higher and further forward, on a cluttered breech over a slatted deck

### Weapons > Weapons: Bonnet weapon (`parts.bonnetWeapon`)

- None `none`
- Minigun `minigun`: A six-barrel gun on a stand with four feet, a carry handle, its belt hanging down to a can
- Twin miniguns `twinMiniguns`: A six-barrel gun on each side of the bonnet
- Missiles `missiles`: Four finned missiles on a launch rail at each side of the bonnet

### Weapons > Weapons: Side weapons (`parts.sideWeapon`)

- None `none`
- Door machine guns `doorGuns`: A machine gun with a drilled barrel sleeve under each front window, its ammunition box on the outside; it opens with the door
- Wing gatlings `wingGatlings`: A six-barrel gun on an arm out from each front wing (a cab over its wheels: from the roof's front corners)

### Weapons > Weapons: Weapon finish (`parts.weaponFinish`) [with Roof weapon: Heavy machine gun]

- Gunmetal `gunmetal`: Dark blued metal, worn bright at its edges
- Olive drab `olive`: Army green paint over dark metal, chipped
- Rusty scrap `scrap`: Bare welded steel gone to rust
- Painted `painted`: Painted in a colour of its own over dark metal

## Derby > Derby parts

- **Colours of your own**: Number ground, Numerals
- **Also**: Race number

### Derby > Derby parts: Bonnet stacks (`parts.bonnetStacks`)

- None `none`: No stacks
- Two stacks `two`: Two thick bright pipes, side by side
- Four pipes `four`: A row of four short open pipes
- Eight pipes `eight`: Two rows of four short open pipes

### Derby > Derby parts: Roof number board (`parts.numberBoard`)

- None `none`: No board
- Flat board `flat`: The race number on one upright board, on both sides
- A-frame `frame`: Two boards leant together, the number on each
- Octagon `octagon`: An eight-sided board, the number on both sides

### Derby > Derby parts: Bonnet chains (`parts.bonnetChains`)

- None `none`: No chains
- Corners `corners`: A chain over each front corner of the bonnet
- Corners and middle `three`: One over each corner, a third right across

## Armour > Materials

- **Bonnet armour material** (`parts.armourBonnetMetal`) [with Bonnet armour: Bolted plate]: the same as Door armour material on Armour > Materials
- **Bumper armour material** (`parts.armourBumpersMetal`) [with Bumper armour: Riveted girders]: the same as Door armour material on Armour > Materials
- **Front ram material** (`parts.armourRamMetal`) [with Front ram: Scoop ram]: the same as Door armour material on Armour > Materials
- **Wheel armour material** (`parts.armourWheelsMetal`) [with Wheel covers: Riveted discs]: the same as Door armour material on Armour > Materials
- **Window armour material** (`parts.armourWindowsMetal`) [with Windscreen armour: Wire mesh]: the same as Door armour material on Armour > Materials
- **Colours of your own**: Armour colour

### Armour > Materials: Armour material (`parts.armourFinish`) [with Door armour: Bolted plates]

- Bare steel `steel`: Scratched grey metal
- Rusty `rust`: Rusted through its old paint
- Blackened steel `black`: Black, worn off at the scratches
- Olive `olive`: Drab green, chipped
- As the car `paint`: The car's own colour and finish
- Dark iron `iron`: Hammered, nearly black, brown at its edges
- Bronze `bronze`: Warm brown metal, green in its corners
- Lacquer `lacquer`: Deep glossy red over iron
- Silver `silver`: Bright white metal, polished
- Gold `gold`: Rich yellow metal, polished
- Crystal metal `crystal`: A made-up metal, cut and glowing cold

### Armour > Materials: Rims and rivets (`parts.armourTrim`) [with Door armour: Bolted plates]

- To match `match`: What goes with the plates
- Bare steel `steel`: Scratched grey metal
- Rusty `rust`: Rusted through its old paint
- Blackened steel `black`: Black, worn off at the scratches
- Olive `olive`: Drab green, chipped
- As the car `paint`: The car's own colour and finish
- Dark iron `iron`: Hammered, nearly black, brown at its edges
- Bronze `bronze`: Warm brown metal, green in its corners
- Lacquer `lacquer`: Deep glossy red over iron
- Silver `silver`: Bright white metal, polished
- Gold `gold`: Rich yellow metal, polished
- Crystal metal `crystal`: A made-up metal, cut and glowing cold

### Armour > Materials: Armour colour (`parts.armourColour`) [with Door armour: Bolted plates]

- The material's own `own`
- Coloured `dyed`: In the armour colour

### Armour > Materials: Door armour material (`parts.armourDoorsMetal`) [with Door armour: Bolted plates]

- As the rest `same`
- Bare steel `steel`: Scratched grey metal
- Rusty `rust`: Rusted through its old paint
- Blackened steel `black`: Black, worn off at the scratches
- Olive `olive`: Drab green, chipped
- As the car `paint`: The car's own colour and finish
- Dark iron `iron`: Hammered, nearly black, brown at its edges
- Bronze `bronze`: Warm brown metal, green in its corners
- Lacquer `lacquer`: Deep glossy red over iron
- Silver `silver`: Bright white metal, polished
- Gold `gold`: Rich yellow metal, polished
- Crystal metal `crystal`: A made-up metal, cut and glowing cold
