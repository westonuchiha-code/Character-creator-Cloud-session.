# Rooms, places, buildings, roads and tracks

Ready-made rooms and areas, objects by page, finishes, buildings, dungeons, then every row of the Room Creator's pages. The design is a `RoomDesign` (`packages/room_kit`); an object is `items[].type: <id>`, its colourway `items[].colourway`.

## Ready-made rooms and areas (`roomSamples`)

- Living room: indoors, 6 x 5 m
- Office lobby: indoors, 8 x 6 m
- Bedroom: indoors, 5 x 5 m
- Skater bedroom: indoors, 4.5 x 4 m
- Kitchen: indoors, 5 x 4 m
- Garage hangout: indoors, 6 x 5 m
- L-shaped loft: indoors, 8 x 7 m
- Big hall: indoors, 32 x 24 m
- Back yard: outdoors, 12 x 10 m
- Mezzanine: indoors, 12 x 10 m
- RiverFlair fun park: indoors, 30 x 24 m
- RiverFlair boat pond: indoors, 14 x 14 m
- Meadow hollow: outdoors, 50 x 50 m
- Lakeside edge of town: outdoors, 50 x 50 m
- Beach town: outdoors, 50 x 50 m
- Snowy mountain town: outdoors, 35 x 35 m
- Track kit circuit: outdoors, 100 x 100 m
- Sky track: outdoors, 100 x 100 m
- Road network: outdoors, 100 x 100 m
- Interchange: outdoors, 100 x 100 m
- Town streets: outdoors, 100 x 100 m
- Cedar pass: outdoors, 100 x 100 m
- The works: outdoors, 100 x 100 m
- The scrapyard: outdoors, 64 x 64 m
- Banger ground: outdoors, 100 x 100 m
- Drained pool: outdoors, 100 x 100 m
- The desert road: outdoors, 64 x 48 m
- The town street: outdoors, 64 x 48 m
- The great hall: indoors, 40 x 34 m
- Teen bedroom, 1999: indoors, 6 x 5 m
- Listening den: indoors, 7 x 5.5 m
- Corner shop stock room: indoors, 6.5 x 5 m
- Tin garage hangout: indoors, 8 x 6 m
- Arcade: indoors, 15 x 10 m
- Bunker bar: indoors, 7 x 5.5 m
- Inn: indoors, 8 x 6 m
- Travel shop: indoors, 8 x 7 m
- Palace hall: indoors, 8 x 12 m
- Vehicle workshop: indoors, 19 x 23 m
- Clinic: indoors, 6 x 5 m
- Underground lab: indoors, 10 x 10 m
- Town square: outdoors, 20 x 16 m
- Railway yard: outdoors, 26 x 18 m
- Market village: outdoors, 22 x 18 m
- Graveyard: outdoors, 18 x 14 m
- Roadside camp: outdoors, 20 x 17 m
- Desert ruins: outdoors, 24 x 18 m
- Windmill farm: outdoors, 22 x 16 m
- Farmhouse kitchen: indoors, 7 x 5.5 m
- Reception room: indoors, 11 x 8 m
- Loading yard: outdoors, 24 x 18 m
- Dockside: outdoors, 28 x 20 m
- Sunken hall: indoors, 16 x 20 m
- Castle yard: a walled yard, 18 x 22 m
- Platform hall: indoors, 24 x 15 m

## Ready-made whole places (`roomBuildings`)

- Sunny Court: 30 rooms
- Echo Cave: 6 rooms
- Moss Ruin: 6 rooms
- Old Drain: 6 rooms
- Rust Works: 5 rooms
- **Kinds of dungeon to make from a number**: cave, ruin, sewer, factory

## Object colourways any object may take

An object lists its own below; (world) means its first look and three or four of these.

- **Colourway**: Bubblegum chrome `bubblegum`, Mall teal `mallTeal`, Tangerine dream `tangerine`, Lime vinyl `limeVinyl`, Grape soda `grapeSoda`, Rust and sky `rustSky`, Cherry cola `cherryCola`, Electric cyan `cyanNavy`, Mustard wood-panel `mustardPanel`

## Object styles

An object is made in the cartoon style (for the anime characters) unless its line says realistic (for the non-anime ones). An exported object's `style` says which, and `otherStyles` names the same thing in another style.

- **Style**: Cartoon `cartoon`, Realistic `realistic`
- **In the realistic style**: Old tube TV `reTubeTv`, Old gas stove `reStove`, Old fridge `reFridge`, Iron bed `reBed`, Sewing machine table `reSewing`, Wooden chair `reChair`, Old table lamp `reTableLamp`, Wooden table `reTable`, Old kitchen sink `reSink`, Old sofa `reSofa`, Old armchair `reArmchair`, Mirror wardrobe `reWardrobe`, Parlour plant `rePlant`, Old standard lamp `reFloorLamp`, Specimen tank `reTank`, Instrument desk `reLabDesk`, Diesel generator `reGenerator`, Small wire cage `reCage`, Rat cage `reRatCage`, Old store shelves `reShelves`, Wooden magazine rack `reMagRack`, Old shop counter `reCheckout`, Old fruit crate `reCrate`

## Objects: Furniture

- Table `table`: 1.5 x 1 x 0.76 m; (world)
- Desk `desk`: 1.5 x 1 x 0.76 m; (world)
- Bed `bed`: 1.5 x 2 x 0.9 m; (world)
- Front desk `counter`: 2 x 1 x 1.05 m; (world)
- Skater bed `skBed`: 1 x 2 x 0.86 m; more looks lime canvas pillow; (world)
- Door desk `skDoorDesk`: 2 x 1 x 0.8 m; (world)
- Yellow cafe table `ktTable`: 1 x 1 x 0.76 m; (world)
- Workbench `grWorkbench`: 2 x 1 x 1.71 m; (world)
- Glass-top coffee table `hmCoffeeGlass`: 1.5 x 1 x 0.39 m; colours Brass frame, ink shelf / Black frame, hot pink shelf / White frame, mint shelf
- Low wooden coffee table `hmCoffeeWood`: 1.5 x 1 x 0.4 m; colours Black ash, red legs / Limed oak, teal legs / Cherry and mustard / Walnut
- Laminate block coffee table `hmCoffeeBlock`: 1.5 x 1 x 0.4 m; colours Pink top, teal drum / Mint and grape / Black and gold / Putty
- Radiator with pipes `hmRadiator`: 1 x 0.5 x 0.71 m; colours Pillar-box red, Cobalt and brass, Mint and copper
- Iron bed `reBed`: realistic style; its cartoon one `bed`; 1.5 x 2 x 1.14 m; colours White iron, green wool / Hospital grey / Oxblood wool
- Sewing machine table `reSewing`: realistic style; 1 x 0.5 x 1.06 m; colours Dark oak, grey cloth / Green machine / Cream machine, blue cloth
- Wooden table `reTable`: realistic style; its cartoon one `table`; 1.5 x 1 x 0.76 m; colours Dark oak / Pine, white legs / Pine, green legs

## Objects: Seats

- Chair `chair`: 0.5 x 0.5 x 0.95 m; (world)
- Armchair `armchair`: 1 x 1 x 0.9 m; (world)
- Sofa `sofa`: 2 x 1 x 0.85 m; (world)
- Bench `bench`: 1.5 x 0.5 x 0.45 m; (world)
- Beanbag `skBeanbag`: 1 x 1 x 0.72 m; (world)
- Teardrop beanbag `skBeanbagPear`: 1 x 1 x 1.06 m; colours Hot magenta, Swimming pool, Acid lime, Safety orange
- Giant lounger `skBeanbagLounger`: 2 x 1.5 x 0.83 m; colours Plum and tangerine, Teal and coral, Mustard and navy, Bubblegum and lime
- Club beanbag chair `skBeanbagClub`: 1 x 1 x 0.91 m; colours Cherry and aqua / Grape and lime / Tangerine and teal / Graphite, red loop
- Nest beanbag `skBeanbagNest`: 1 x 1 x 0.79 m; colours Orchid and mint, Seafoam and coral, Sunset and grape
- Inflatable ring chair `skBeanbagRing`: 1 x 1 x 0.65 m; colours Lime on grape, Pink on teal, Tangerine on cherry
- Soft cube `skBeanbagCube`: 1 x 1 x 0.6 m; colours Lime zest, Ultraviolet, Lagoon, Flamingo
- Leather beanbag `skBeanbagLeather`: 1.5 x 1.5 x 0.52 m; colours Oxblood, Bottle green, Cobalt hide, Mustard hide
- Lime chair `skChair`: 0.5 x 0.5 x 0.9 m; (world)
- Stool `skStool`: 0.5 x 0.5 x 0.45 m; (world)
- Pink school chair `ktSchoolChair`: 0.5 x 0.5 x 0.81 m; (world)
- Blue wooden chair `ktWoodChair`: 0.5 x 0.5 x 0.86 m; (world)
- Taped sofa `grSofa`: 2 x 1 x 0.89 m; (world)
- Throne `hlThrone`: 1 x 1 x 1.8 m; colours Silver and blue, Ebony and violet, Jade and gold, Rose and cream
- Wooden chair `reChair`: realistic style; its cartoon one `chair`; 0.5 x 0.5 x 0.9 m; colours Dark oak, Pine, Old green paint
- Old sofa `reSofa`: realistic style; its cartoon one `sofa`; 2 x 1 x 0.87 m; colours Moss, Oxblood, Slate, Mustard
- Old armchair `reArmchair`: realistic style; its cartoon one `armchair`; 1 x 1 x 0.87 m; colours Moss, Oxblood, Slate, Mustard

## Objects: Lights

- Floor lamp `floorLamp`: 0.5 x 0.5 x 1.6 m; (world)
- Table lamp `tableLamp`: 0.5 x 0.5 x 0.45 m; (world)
- Pendant lamp `skPendant`: 0.5 x 0.5 x 0.55 m; on the ceiling; (world)
- Cone lamp `skConeLamp`: 0.5 x 0.5 x 0.34 m; (world)
- Party lights `grLights`: 2.5 x 0.5 x 2.55 m; on the wall; (world)
- Old table lamp `reTableLamp`: realistic style; its cartoon one `tableLamp`; 0.5 x 0.5 x 0.43 m; colours Brown glaze / Cream, green shade / Black, faded red shade
- Old standard lamp `reFloorLamp`: realistic style; its cartoon one `floorLamp`; 0.5 x 0.5 x 1.5 m; colours Black, cream shade / Green shade / Faded red shade

## Objects: Plants

- Potted plant `plant`: 0.5 x 0.5 x 1.1 m; (world)
- Small plant `smallPlant`: 0.5 x 0.5 x 0.35 m; (world)
- Leafy plant `skPlant`: 0.5 x 0.5 x 0.32 m; (world)
- Parlour plant `rePlant`: realistic style; its cartoon one `plant`; 0.5 x 0.5 x 0.85 m; colours White pot / Green pot, dark leaves / Black pot, dying

## Objects: Storage

- Bookshelf `shelf`: 1 x 0.5 x 1.8 m; (world)
- TV stand `tvStand`: 1.5 x 0.5 x 0.5 m; (world)
- Crate `crate`: 0.5 x 0.5 x 0.48 m; breaks; (world)
- Wardrobe `wardrobe`: 1 x 0.5 x 1.9 m; (world)
- Pink crate `skCratePink`: 0.5 x 0.5 x 0.36 m; breaks; (world)
- Lime crate `skCrateLime`: 0.5 x 0.5 x 0.36 m; breaks; (world)
- Purple crate `skCratePurple`: 0.5 x 0.5 x 0.36 m; breaks; (world)
- Cubby bookcase `skBookcase`: 0.5 x 0.5 x 0.78 m; (world)
- Storage box `skBox`: 0.5 x 0.5 x 0.3 m; (world)
- Painted lockers `grLockers`: 1.5 x 0.5 x 1.78 m; (world)
- CD tower `agCdTower`: 0.5 x 0.5 x 0.26 m; colours Tomato and cream, Cobalt and yellow, Mint and purple
- CD drawers `agCdDrawers`: 0.5 x 0.5 x 0.16 m; colours Tomato and cream, Cobalt and yellow, Mint and purple
- Carton of tapes `sgTapeBox`: 0.5 x 0.5 x 0.12 m; more looks Other tapes; colours Painted pink carton / Blue carton, white boxes / Green carton, red boxes / Grey board
- Twin CD tower `sgCdTower`: 0.5 x 0.5 x 0.94 m; more looks Other CDs; colours Red tower / White tower, blue trays / Chrome, pink trays / Walnut
- Corner CD rack `sgCdCorner`: 0.5 x 0.5 x 0.45 m; more looks Other CDs; colours Black ash, red cap / Pine, teal cap / Cherry wood, cream cap / Oak
- Spiral CD tower `sgCdSpiral`: 0.5 x 0.5 x 0.57 m; more looks Other CDs; colours Mint wire / Yellow wire, blue trays / Purple wire, white trays / Chrome wire
- Curved acrylic CD rack `sgCdAcrylic`: 0.5 x 0.5 x 0.58 m; more looks Other CDs; colours Pink acrylic / Blue acrylic, white trays / Green acrylic / Clear
- Clear bin of records `vrRecordBin`: 0.5 x 0.5 x 0.32 m; more looks ROBOT FUNK, LUNAR, DUB CLUB; colours Pink bin, Lime bin, Blue bin, Smoke
- Wire record stand `vrRecordStand`: 0.5 x 0.5 x 0.44 m; more looks ROBOT FUNK, LUNAR, DUB CLUB; colours Gold wire, Red wire, Mint wire, White wire
- Nightstand `hmNightstand`: 0.5 x 0.5 x 0.56 m; colours Black ash, red drawer / White and lilac / Teal and mustard
- Dresser `hmDresser`: 1 x 0.5 x 0.8 m; colours Pine and white, Cherry and brass, Grey and lime
- Mirror wardrobe `reWardrobe`: realistic style; its cartoon one `wardrobe`; 1 x 0.5 x 1.88 m; colours Dark oak, Pine, Old white paint

## Objects: Floor

- Rug `rug`: 2 x 1.5 x 0.02 m; (world)
- Round rug `skRug`: 2 x 2 x 0.01 m; (world)
- Carpet runner `hlRunner`: 2 x 4 x 0.01 m; colours Royal blue, Jade and cream, Violet and aqua, Black and red

## Objects: Electronics

- TV `tv`: 1 x 0.5 x 0.62 m; states off, on, static; colours Dreamcast putty
- CRT `skCrt`: 0.5 x 0.5 x 0.38 m; states off, on, static; colours Dreamcast putty
- Console `skConsole`: 0.5 x 0.5 x 0.09 m; colours Dreamcast putty
- Gamepad `skGamepad`: 0.5 x 0.5 x 0.04 m; colours Dreamcast putty
- Boombox `obBoombox`: 0.5 x 0.5 x 0.28 m; colours Dreamcast putty
- Round CD player `agCdRound`: 0.5 x 0.5 x 0.03 m; colours Teal and coral / Grape and lime / Clear ice, cherry buttons / Graphite
- Sporty CD player `agCdSport`: 0.5 x 0.5 x 0.03 m; colours Lime and black / Orange and silver / Purple and mint / Clear tangerine, navy bumper
- Kids' CD player `agCdKids`: 0.5 x 0.5 x 0.04 m; colours Red and yellow / Candy / Jungle / Clear berry, lemon lid
- Round CD player with headphones `agCdRoundPhones`: 0.5 x 0.5 x 0.03 m; colours Teal and coral / Grape and lime / Clear ice, cherry buttons / Graphite
- Sporty CD player with headphones `agCdSportPhones`: 0.5 x 0.5 x 0.03 m; colours Lime and black / Orange and silver / Purple and mint / Clear tangerine, navy bumper
- CD player, carded `agCdCarded`: 0.5 x 0.5 x 0.35 m; colours Teal and coral / Grape and lime / Clear ice, cherry buttons / Graphite
- Clear CD player `agCdClear`: 0.5 x 0.5 x 0.03 m; colours Grape ice, Lime fizz, Smoke
- Remote control `agRemote`: 0.5 x 0.5 x 0.02 m; colours Black and red, Lime and purple, Teal and orange, Stone and charcoal
- Cassette adapter `agCassetteAdapter`: 0.5 x 0.5 x 0.01 m; colours Black and red, Lime and purple, Teal and orange, Stone and charcoal
- Ball boombox `agBoomBall`: 0.5 x 0.5 x 0.38 m; colours Black and red, Lime and purple, Teal and orange, Stone and charcoal
- Oval CD boombox `agBoomOval`: 0.5 x 0.5 x 0.22 m; colours Black and red, Lime and purple, Teal and orange, Stone and charcoal
- Double-deck boombox `agBoomTape`: 0.5 x 0.5 x 0.33 m; colours Black and red, Lime and purple, Teal and orange, Stone and charcoal
- Graphic equaliser `agHifiEq`: 0.5 x 0.5 x 0.07 m; colours Black and red, Champagne and teal, Cobalt and lime, Graphite and copper
- Tuner `agHifiTuner`: 0.5 x 0.5 x 0.07 m; colours Black and red, Champagne and teal, Cobalt and lime, Graphite and copper
- Amplifier `agHifiAmp`: 0.5 x 0.5 x 0.12 m; colours Black and red, Champagne and teal, Cobalt and lime, Graphite and copper
- CD player (hi-fi) `agHifiCd`: 0.5 x 0.5 x 0.09 m; colours Black and red, Champagne and teal, Cobalt and lime, Graphite and copper
- Five-disc changer `agHifiChanger`: 0.5 x 0.5 x 0.11 m; colours Black and red, Champagne and teal, Cobalt and lime, Graphite and copper
- Double tape deck `agHifiTape`: 0.5 x 0.5 x 0.12 m; colours Black and red, Champagne and teal, Cobalt and lime, Graphite and copper
- Hi-fi stack `agHifiStack`: 0.5 x 0.5 x 0.49 m; colours Black and red, Champagne and teal, Cobalt and lime, Graphite and copper
- Mini hi-fi system `agHifiMini`: 1 x 0.5 x 0.3 m; colours Black and red, Champagne and teal, Cobalt and lime, Graphite and copper
- 5.25 inch disk drive `sgDrive525`: 0.5 x 0.5 x 0.08 m; more looks Other badge and disk; colours Cherry red / Mint, navy band / Black, orange band / Office grey
- Cartridge drive `sgCartDrive`: 0.5 x 0.5 x 0.06 m; more looks Other badge; colours Teal, coral bezel / Purple, lime bezel / Yellow, black bezel / Office grey
- Home computer `sgComputer`: 0.5 x 0.5 x 0.07 m; colours Black, red keys / White, teal keys / Orange, cream keys / Office grey
- Home computer monitor `sgMonitor`: 0.5 x 0.5 x 0.35 m; more looks Game on screen; colours Black cabinet / White, teal well / Orange cabinet / Office grey
- Data recorder `sgDataRecorder`: 0.5 x 0.5 x 0.05 m; more looks Other tape; colours Black, red keys / White, teal keys / Orange, cream keys / Office grey
- Turntable `vrTurntable`: 0.5 x 0.5 x 0.47 m; more looks Other record; colours Gloss black, chrome / Clear red plinth, gold arm / White, mint plate / Orange, black plate
- Clear acrylic turntable `vrAcrylicDeck`: 0.5 x 0.5 x 0.12 m; more looks Other record; colours Amber acrylic, gold / Pink acrylic, chrome / Blue acrylic, black feet / Smoke
- Cordless phone `ctCordless`: 0.5 x 0.5 x 0.09 m; more looks Other screen; colours Clear ice, lilac keys / Clear watermelon / Lemon and cobalt
- Slim corded phone `ctSlimPhone`: 0.5 x 0.5 x 0.07 m; colours Clear blueberry / Clear lime, pink cord / Mint and cherry
- Pager `ctPager`: 0.5 x 0.5 x 0.05 m; more looks Other screen; colours Clear grape, Clear lime, Clear smoke, Hot pink and black
- Small TV with its remote `ctTv`: 0.5 x 0.5 x 0.29 m; more looks Snow, Colour bars; colours Clear lime, Clear blueberry, Cherry and cream
- Portable word processor `ctWordPro`: 0.5 x 0.5 x 0.06 m; more looks To-do list; colours Clear smoke, mint keys / Clear ice, periwinkle keys / Sunset and lilac
- All-in-one computer `ctAllInOne`: 0.5 x 0.5 x 0.35 m; more looks Game; colours Clear blueberry, Clear lime, Clear grape, Tangerine and white
- Pair of clear speakers `ctSpeakers`: 0.5 x 0.5 x 0.21 m; colours Clear ice, Clear smoke, Clear blueberry, Cherry and black
- LED clock radio `vtClockRadio`: 0.5 x 0.5 x 0.08 m; more looks Alarm set; colours Clear smoke, red keys / Clear grape / Avocado and orange
- Valve oscilloscope `vtScope`: 0.5 x 0.5 x 0.34 m; more looks Square wave, Loop figure; colours Hammertone green, Signal orange, Lab blue and yellow, Battleship grey
- Bench oscilloscope `vtScopeBench`: 0.5 x 0.5 x 0.16 m; more looks Square wave, Loop figure; colours Teal and mustard, Lilac and charcoal, Red and white
- Valve radio `vtValveRadio`: 0.5 x 0.5 x 0.25 m; more looks Dial lit; colours Red lacquer, Jade and ivory, Midnight and gold, Blonde oak
- Multimeter with test leads `vtMeter`: 0.5 x 0.5 x 0.24 m; more looks Needle up; colours Safety yellow, Mint and slate, Brick and cream
- Reel-to-reel tape deck `vtReelDeck`: 0.5 x 0.5 x 0.45 m; more looks Peaking; colours All silver, Cobalt and silver, Oxblood and brass
- Transistor radio `vtTransistor`: 0.5 x 0.5 x 0.29 m; more looks FM dial; colours Clear ice, gold grille / Clear lime / Navy and pink
- Pedestal fan `hmFanPedestal`: 0.5 x 0.5 x 1.23 m; colours Clear ice / Clear lime, smoke blades / Black and red / Peach and teal
- Box fan `hmFanBox`: 0.5 x 0.5 x 0.58 m; colours Lilac and yellow, Orange and navy, Almond
- Old tube TV `reTubeTv`: realistic style; its cartoon one `tv`; 1 x 0.5 x 0.51 m; states off, on, static; colours Black and silver, Pale oak, Faded red

## Objects: Small things

- Books `books`: 0.5 x 0.5 x 0.16 m; (world)
- Mug `mug`: 0.5 x 0.5 x 0.11 m; (world)
- Spray kit `grSprayKit`: 1 x 0.5 x 0.21 m; (world)
- Handheld game `hhClassic`: 0.5 x 0.5 x 0.03 m; colours Grape and tangerine / Lagoon and coral / Clear grape, magenta buttons / Smoke grey, red buttons
- Handheld game on a stand `hhClassicStand`: 0.5 x 0.5 x 0.13 m; colours Grape and tangerine / Lagoon and coral / Clear grape, magenta buttons / Smoke grey, red buttons
- Handheld game, carded `hhClassicCard`: 0.5 x 0.5 x 0.19 m; colours Grape and tangerine / Lagoon and coral / Clear grape, magenta buttons / Smoke grey, red buttons
- Quiz handheld `hhQuiz`: 0.5 x 0.5 x 0.02 m; colours Bubblegum and teal / Cobalt and lemon / Mint and cherry / Clear lagoon, orange buttons
- Quiz handheld on a stand `hhQuizStand`: 0.5 x 0.5 x 0.09 m; colours Bubblegum and teal / Cobalt and lemon / Mint and cherry / Clear lagoon, orange buttons
- Quiz handheld, carded `hhQuizCard`: 0.5 x 0.5 x 0.16 m; colours Bubblegum and teal / Cobalt and lemon / Mint and cherry / Clear lagoon, orange buttons
- Tall handheld `hhTall`: 0.5 x 0.5 x 0.03 m; colours Tangerine and plum / Lime and navy / Cherry and aqua / Clear lime, pink buttons
- Tall handheld on a stand `hhTallStand`: 0.5 x 0.5 x 0.15 m; colours Tangerine and plum / Lime and navy / Cherry and aqua / Clear lime, pink buttons
- Tall handheld, carded `hhTallCard`: 0.5 x 0.5 x 0.22 m; colours Tangerine and plum / Lime and navy / Cherry and aqua / Clear lime, pink buttons
- Banknote `mnBill`: 0.5 x 0.5 x 0.01 m; more looks crest note; colours Sky blue, magenta band / Pink, lime band / Violet, yellow band / Beige, brick band
- Fanned banknotes `mnFan`: 0.5 x 0.5 x 0.01 m; more looks crest notes; colours Sky blue, magenta band / Pink, lime band / Violet, yellow band / Beige, brick band
- Loose stack of notes `mnLoose`: 0.5 x 0.5 x 0.03 m; more looks crest notes; colours Sky blue, magenta band / Pink, lime band / Violet, yellow band / Beige, brick band
- Banded bundle of notes `mnBundle`: 0.5 x 0.5 x 0.01 m; more looks crest notes; colours Sky blue, magenta band / Pink, lime band / Violet, yellow band / Beige, brick band
- Brick of bundles `mnBrick`: 0.5 x 0.5 x 0.07 m; more looks crest notes; colours Sky blue, magenta band / Pink, lime band / Violet, yellow band / Beige, brick band
- Pile of bundles `mnPile`: 0.5 x 0.5 x 0.04 m; more looks crest notes; colours Sky blue, magenta band / Pink, lime band / Violet, yellow band / Beige, brick band
- Coin stack `mnCoins`: 0.5 x 0.5 x 0.02 m; more looks profile coins; colours Silver, Copper, Rose gold
- Coin tower `mnTower`: 0.5 x 0.5 x 0.08 m; more looks profile coins; colours All gold, Silver and copper, Coppers
- Chocolate sandwich biscuit `ckSandwich`: 0.5 x 0.5 x 0.01 m; colours Dark chocolate cream, Vanilla cream, Strawberry cream
- Chocolate plate biscuit `ckPlate`: 0.5 x 0.5 x 0.01 m; colours Dark chocolate, White chocolate, Ruby chocolate
- Chocolate chip cookie `ckChip`: 0.5 x 0.5 x 0.02 m; colours Dark chips, White chips, Double chocolate
- Chocolate biscuit cake `ckFridgeCake`: 0.5 x 0.5 x 0.07 m; colours Milk chocolate, White chocolate, Ruby chocolate
- Chocolate-coated biscuit `ckCoated`: 0.5 x 0.5 x 0.01 m; colours Dark chocolate, White chocolate, Ruby chocolate
- Cheese wheel, wedge cut out `chWheelCut`: 0.5 x 0.5 x 0.1 m; more looks Black wax, Red wax, Woven rind, Pepper flecked, Hard cheese drum; colours Green wax, Wine purple, Ash grey, Gold wax
- Cheese wedge `chWedge`: 0.5 x 0.5 x 0.1 m; more looks Black wax, Red wax, Woven rind, Pepper flecked, Hard cheese drum; colours Green wax, Wine purple, Ash grey, Gold wax
- Cheese wheel `chWheel`: 0.5 x 0.5 x 0.1 m; more looks Black wax, Red wax, Woven rind, Pepper flecked, Hard cheese drum; colours Green wax, Wine purple, Ash grey, Gold wax
- Cheese wheel on its edge `chWheelEdge`: 0.5 x 0.5 x 0.25 m; more looks Black wax, Red wax, Woven rind, Pepper flecked, Hard cheese drum; colours Green wax, Wine purple, Ash grey, Gold wax
- Candy bar `cnBar`: 0.5 x 0.5 x 0.01 m; more looks Moon Chew, Krakl, Polar
- Boxed candy bar `cnBoxBar`: 0.5 x 0.5 x 0.02 m; more looks Double Dark, Toffee Train, Mint Dream
- Opened candy bar `cnOpenBar`: 0.5 x 0.5 x 0.01 m; more looks Moon Chew, Krakl, Polar
- Sweet tin `cnTin`: 0.5 x 0.5 x 0.08 m; more looks Mint Riot, Fizz Pebbles, Cherry Chomp
- Counter box of candy bars `cnDisplay`: 0.5 x 0.5 x 0.16 m; more looks Moon Chew, Krakl, Polar
- Ice cream pint `cnPint`: 0.5 x 0.5 x 0.1 m; more looks Berry Swirl, Fudge Brownie, Lemon Sherbet, Cosmic Crunch
- Ice cream pint, opened `cnPintOpen`: 0.5 x 0.5 x 0.09 m; more looks Berry Swirl, Fudge Brownie, Lemon Sherbet, Cosmic Crunch
- Vape box with a window `vpWindowBox`: 0.5 x 0.5 x 0.11 m; more looks Ghoul Sour Apple, Berry Bandit Blackberry, Melon Mob Watermelon; colours Hot pink, lime inside / Cobalt, orange inside / Acid green, violet inside / Kraft, cream inside
- Vape foil pouch `vpPouch`: 0.5 x 0.5 x 0.15 m; more looks Sunny Orange Soda, Daily Cartridge, Cloud Pal Blue Razz; colours Gold foil, Rose foil, Violet foil, Matte black
- Vape tube `vpTube`: 0.5 x 0.5 x 0.11 m; more looks Ghoul Sour Apple, Cloud Pal Blue Razz, Zappo Mango Blast; colours Clear smoke, white cap / Clear grape, lime cap / Black, gold cap / Bone, grey cap
- Tall vape box `vpTallBox`: 0.5 x 0.5 x 0.15 m; more looks Cloud Pal Blue Razz, Zappo Mango Blast, Berry Bandit Blackberry; colours Hot pink, Cobalt, Kraft
- Cartridge stand `vpStand`: 0.5 x 0.5 x 0.11 m; more looks The Vault, Home Base, Night Shift; colours Cobalt, Black, Bone
- Curry bread `bkCurryBread`: 0.5 x 0.5 x 0.05 m
- Sausage danish `bkSausageDanish`: 0.5 x 0.5 x 0.04 m
- Cheese bun `bkCheeseBun`: 0.5 x 0.5 x 0.04 m
- Anpan, opened `bkAnpan`: 0.5 x 0.5 x 0.04 m; colours Blueberry, Custard, Matcha cream
- Cream pan, cut `bkCreamPan`: 0.5 x 0.5 x 0.05 m; colours Custard, Chocolate cream, Matcha cream
- Melon pan `bkMelonPan`: 0.5 x 0.5 x 0.04 m; colours Matcha, Chocolate, Strawberry
- Sesame brioche bun `bkBrioche`: 0.5 x 0.5 x 0.05 m
- Sugar-dusted roll `bkSugarRoll`: 0.5 x 0.5 x 0.05 m
- Floured bun `bkFlourBun`: 0.5 x 0.5 x 0.04 m
- Butter roll `bkButterRoll`: 0.5 x 0.5 x 0.04 m
- Raisin scone `bkScone`: 0.5 x 0.5 x 0.05 m
- Croissant `bkCroissant`: 0.5 x 0.5 x 0.05 m
- Twin croissant `bkTwinCroissant`: 0.5 x 0.5 x 0.05 m
- Sugared twist `bkTwist`: 0.5 x 0.5 x 0.04 m
- Custard danish `bkCustardDanish`: 0.5 x 0.5 x 0.03 m
- Kouign-amann `bkKouignAmann`: 0.5 x 0.5 x 0.07 m
- Pound cake `bkPoundCake`: 0.5 x 0.5 x 0.08 m
- Glazed citrus loaf `bkCitrusLoaf`: 0.5 x 0.5 x 0.08 m
- Crepe cake slice `bkCrepeSlice`: 0.5 x 0.5 x 0.06 m; colours Chocolate, Matcha, Mango, Ube
- Fruit sando `bkFruitSando`: 0.5 x 0.5 x 0.06 m; colours Strawberry, Kiwi, Red bean
- Red bean and butter bun `bkButterBun`: 0.5 x 0.5 x 0.07 m; colours Pistachio cream, Purple sweet potato cream, Whipped cream
- Bread basket `bkBasket`: 0.5 x 0.5 x 0.09 m
- Bakery tray `bkTray`: 0.5 x 0.5 x 0.02 m
- Cooling rack `bkRack`: 0.5 x 0.5 x 0.02 m
- Price card on a stand `bkPriceTag`: 0.5 x 0.5 x 0.09 m; colours Kraft, Black, Pink
- Hamburg steak plate `fdHamburg`: 0.5 x 0.5 x 0.07 m; more looks Fried egg, Pineapple, Cheese sticks, Curry, Menchi katsu, White plate, vegetables; colours Dark walnut, Pale birch, Red lacquer, Teal glaze
- Set meal tray `fdSetTray`: 0.5 x 0.5 x 0.08 m; more looks Tempura; colours Vermilion, Wood brown, Jade, Cream
- Miso soup `fdMiso`: 0.5 x 0.5 x 0.07 m; colours Red lacquer, Wood, White china, Indigo
- Donburi bowl `fdDonburi`: 0.5 x 0.5 x 0.1 m; more looks Tendon; colours Indigo glaze, Celadon, Rust glaze, Black glaze
- Noodle bowl `fdNoodles`: 0.5 x 0.5 x 0.09 m; more looks Soba in broth, Zaru soba; colours Red, Navy, Black, Mint
- Bento `fdBento`: 0.5 x 0.5 x 0.04 m; more looks Sushi and teriyaki; colours Red lacquer, Bubblegum pink, Lime, Sky blue
- Burger `fdBurger`: 0.5 x 0.5 x 0.09 m; more looks Bacon and egg, Fried filling, Hot dog
- Fast-food tray `fdFastTray`: 0.5 x 0.5 x 0.25 m; more looks Onion rings; colours Red, Teal, Grape, Orange
- Fries bowl `fdFries`: 0.5 x 0.5 x 0.05 m; more looks Fried chicken and fries; colours Dark walnut, Pale birch, Red lacquer, Teal glaze
- Cheese toast plate `fdToast`: 0.5 x 0.5 x 0.07 m; colours Dark walnut, Pale birch, Red lacquer, Teal glaze
- Drink `fdDrink`: 0.5 x 0.5 x 0.24 m; more looks Iced coffee, Paper cup; colours Blue glass, Amber glass, Pink glass, Green glass
- Mixing bowl `fdMixBowl`: 0.5 x 0.5 x 0.09 m; more looks Minced pork; colours Copper, White enamel, Red enamel, Mint enamel
- Frying pan `fdPan`: 0.5 x 0.5 x 0.11 m; more looks Onions, Sauce; colours Red pan, clear lid / Steel pan, blue lid / Cream pan, amber lid / Teal pan, smoke lid
- Menu, open `fdMenu`: 0.5 x 0.5 x 0.01 m; more looks Pages 3-4
- Cigarette `tbCig`: 0.5 x 0.5 x 0.01 m; more looks white tip; colours Black paper, gold tip / Pink paper, mint tip / Sky blue paper, white tip / Lilac paper, cork tip
- Burning cigarette `tbCigLit`: 0.5 x 0.5 x 0.01 m; more looks white tip; colours Black paper, gold tip / Pink paper, mint tip / Sky blue paper, white tip / Lilac paper, cork tip
- Cigarette butt `tbCigButt`: 0.5 x 0.5 x 0.01 m; more looks white tip; colours Black paper, gold tip / Pink paper, mint tip / Sky blue paper, white tip / Lilac paper, cork tip
- Cigar `tbCigar`: 0.5 x 0.5 x 0.02 m; more looks CAYO band; colours Maduro, gold band / Candela green, blue band / Claro, purple band / Rosado, green band
- Burning cigar `tbCigarLit`: 0.5 x 0.5 x 0.02 m; more looks CAYO band; colours Maduro, gold band / Candela green, blue band / Claro, purple band / Rosado, green band
- Half-smoked cigar `tbCigarHalf`: 0.5 x 0.5 x 0.02 m; more looks CAYO band; colours Maduro, gold band / Candela green, blue band / Claro, purple band / Rosado, green band
- Soft pack `tbSoftPack`: 0.5 x 0.5 x 0.09 m; more looks VIREO pack; colours Teal, Violet, Slate
- Open flip-top pack `tbFlipTop`: 0.5 x 0.5 x 0.1 m; more looks VIREO pack; colours Teal, Violet, Slate
- Carton of cigarettes `tbCarton`: 0.5 x 0.5 x 0.05 m; more looks VIREO carton; colours Teal, Violet, Slate
- Cigarette case `tbCase`: 0.5 x 0.5 x 0.07 m; more looks crest case; colours Gold, Rose gold, Red enamel, Gunmetal
- Cigar tube `tbTube`: 0.5 x 0.5 x 0.02 m; more looks CAYO tube; colours Black, silver cap / Cobalt, silver cap / Tangerine, gold cap / Brushed, gunmetal cap
- Cigar box `tbCigarBox`: 0.5 x 0.5 x 0.18 m; more looks CAYO box; colours Ebony, gold label / Teal lacquer, orange label / Oxblood, green label / Pale ash, blue label
- Cigar gift box `tbGiftBox`: 0.5 x 0.5 x 0.03 m; more looks CAYO box; colours Midnight, gold drawer / Emerald, black drawer / Fuchsia, white drawer / Kraft, brown drawer
- Soda can `sdCan`: 0.5 x 0.5 x 0.12 m; more looks FRUZZ can; colours Lime, gold metal / Teal, copper metal / Graphite
- Open soda can `sdCanOpen`: 0.5 x 0.5 x 0.13 m; more looks FRUZZ can; colours Lime, gold metal / Teal, copper metal / Graphite
- Crushed soda can `sdCanCrushed`: 0.5 x 0.5 x 0.07 m; more looks FRUZZ can; colours Lime, gold metal / Teal, copper metal / Graphite
- Tall soda can `sdCanTall`: 0.5 x 0.5 x 0.17 m; more looks FRUZZ can; colours Lime, gold metal / Teal, copper metal / Graphite
- Six-pack of soda `sdSixPack`: 0.5 x 0.5 x 0.12 m; more looks FRUZZ cans; colours Lime, gold metal / Teal, copper metal / Graphite
- 12-pack of soda `sdCase`: 0.5 x 0.5 x 0.14 m; more looks HAVOX box; colours Lime, Teal, Kraft
- Glass soda bottle `sdGlass`: 0.5 x 0.5 x 0.23 m; more looks HAVOX label; breaks; colours Cherry red, teal label / Limeade, violet label / Blue raspberry, orange label / Root beer, cream label
- Soda bottle `sdBottle`: 0.5 x 0.5 x 0.21 m; more looks BLITZO label; colours Lemon-lime, green label / Orange, blue label / Cream soda, silver label
- Two-litre soda bottle `sdBottle2L`: 0.5 x 0.5 x 0.33 m; more looks FRUZZ label; colours Lemon-lime, green label / Orange, blue label / Cream soda, silver label
- Audio cassette `tpCassette`: 0.5 x 0.5 x 0.01 m; more looks Printed label, Painted: Memphis squiggles, Painted: bold flowers, Painted: stripes and zigzags, Painted: cartoon face; colours Mint shell, pink label / Clear blue shell, lime label / Chalk
- Cassette in its box `tpCassetteBox`: 0.5 x 0.5 x 0.02 m; more looks Hand-written card; colours Pink box, white tape / Aqua box, orange card / Lemon box, violet card / Smoke
- VHS tape `tpVhs`: 0.5 x 0.5 x 0.03 m; more looks Printed labels; colours Red shell, yellow labels / Teal shell, pink labels / Clear ice shell, blue labels / Grey
- VHS tape in its case `tpVhsSleeve`: 0.5 x 0.5 x 0.03 m; more looks Memphis print; colours Magenta case / Teal case, white tape / Orange case, blue tape / Kraft
- CD `tpCd`: 0.5 x 0.5 x 0. m; more looks LAVA CLUB disc; colours Cobalt, Lime, Coral, Silver
- Open CD case `tpJewelCase`: 0.5 x 0.5 x 0.05 m; more looks LAVA CLUB; colours Blue tray, coral print / Pink tray, aqua print / Green tray, violet print / Smoke
- Slim CD case `tpSlimCase`: 0.5 x 0.5 x 0.01 m; more looks NEON DRIFT disc; colours Aqua base, orange disc / Lime base, violet disc / Orange base, blue disc / Smoke
- CD wallet `tpCdWallet`: 0.5 x 0.5 x 0.02 m; more looks Other discs; colours Purple nylon, lime discs / Red nylon, aqua discs / Teal nylon, pink discs / Denim
- Stack of CDs `tpCdStack`: 0.5 x 0.5 x 0.05 m; more looks Other albums; colours Blue trays, coral prints / Pink trays, aqua prints / Green trays, violet prints / Smoke
- Disposable lighter `ltDisposable`: 0.5 x 0.5 x 0.08 m; more looks flames print; colours Lime, violet button / Tangerine, teal button / Clear pink, yellow button / Graphite, grey button
- Slim flint lighter `ltSlim`: 0.5 x 0.5 x 0.08 m; more looks flowers print; colours Peach, gold top / Sky, rose gold top / Clear lemon, black top / Sand, pewter top
- Jumbo clear lighter `ltJumbo`: 0.5 x 0.5 x 0.1 m; more looks dotted hood; colours Clear lime, red button / Clear pink, white button / Clear violet, yellow button / Smoke, black button
- Flip-top lighter `ltFlip`: 0.5 x 0.5 x 0.06 m; more looks polished case; colours Gold, Candy red, Lagoon enamel, Matte black
- Lit flip-top lighter `ltFlipLit`: 0.5 x 0.5 x 0.08 m; more looks polished case; colours Gold, Candy red, Lagoon enamel, Matte black
- Engraved flip-top lighter `ltFlipEngraved`: 0.5 x 0.5 x 0.06 m; more looks waves; colours Antique brass, Copper, Emerald, Black ice
- Lighter gift tin `ltTin`: 0.5 x 0.5 x 0.02 m; more looks waves; colours Gold, Red, Royal blue, Pewter
- Arc lighter `ltArc`: 0.5 x 0.5 x 0.09 m; more looks fan engraving; colours Violet, Rose gold, Acid green, Gunmetal
- Trench lighter `ltTrench`: 0.5 x 0.5 x 0.08 m; more looks round grille; colours Copper, green glass / Nickel, blue glass / Black, red glass / Olive drab, amber glass
- Pen lighter `ltPen`: 0.5 x 0.5 x 0.09 m; colours Chrome, Copper, Magenta, Dark bronze
- Torch lighter and box `ltTorch`: 0.5 x 0.5 x 0.12 m; more looks ZENITH box; colours Cobalt, chrome tank / Lime, black tank / Sunflower, gold tank / Stealth grey, gunmetal tank
- Glass ashtray `atGlassRound`: 0.5 x 0.5 x 0.04 m; colours Cobalt glass, Rose glass, Vaseline yellow, Smoked glass
- Used glass ashtray `atGlassRoundUsed`: 0.5 x 0.5 x 0.04 m; more looks white tips; colours Cobalt glass, Rose glass, Vaseline yellow, Smoked glass
- Square glass ashtray `atGlassSquare`: 0.5 x 0.5 x 0.03 m; colours Amber glass, Ruby glass, Aqua glass, Violet glass
- Bubble glass ashtray `atBubble`: 0.5 x 0.5 x 0.03 m; colours Avocado glass, Cobalt glass, Amethyst glass
- Glazed ashtray `atCeramic`: 0.5 x 0.5 x 0.03 m; more looks combed glaze; colours Turquoise drip, Persimmon drip, Lilac drip, Oatmeal drip
- Used glazed ashtray `atCeramicUsed`: 0.5 x 0.5 x 0.03 m; more looks combed glaze; colours Turquoise drip, Persimmon drip, Lilac drip, Oatmeal drip
- Oval ceramic ashtray `atOval`: 0.5 x 0.5 x 0.04 m; more looks speckled glaze; colours Harvest orange, Sky blue, Mustard, Chocolate
- Tin ashtray `atTin`: 0.5 x 0.5 x 0.02 m; colours Red enamel, Gold, Teal enamel, Black enamel
- Arcade ashtray `atArcade`: 0.5 x 0.5 x 0.03 m; more looks KOMETRA print; colours Blue, Lime, Purple, Black
- Arcade ashtrays, stacked `atArcadeStack`: 0.5 x 0.5 x 0.07 m; more looks KOMETRA print; colours Blue, Lime, Purple, Black
- Used arcade ashtray `atArcadeUsed`: 0.5 x 0.5 x 0.04 m; more looks KOMETRA print; colours Blue, Lime, Purple, Black
- Old console ashtray `atConsole`: 0.5 x 0.5 x 0.12 m; more looks white tips; colours Grape, black handle / Orange, grey handle / Seafoam, purple handle / Platinum, black handle
- 8 inch floppy disk `sgFloppy8`: 0.5 x 0.5 x 0. m; more looks Printed label; colours Teal sleeve, pink label / Red sleeve, lemon label / Violet sleeve, lime label / Manila
- 5.25 inch floppy disk `sgFloppy525`: 0.5 x 0.5 x 0. m; more looks Printed label; colours Orange sleeve, sky label / Green sleeve, coral label / Pink sleeve, navy label / Grey
- 3.5 inch floppy disk `sgFloppy35`: 0.5 x 0.5 x 0. m; more looks Hand-written label; colours Mint shell, gold shutter / Clear purple, lime label / Office beige
- See-through 3.5 inch floppy `sgFloppy35Clear`: 0.5 x 0.5 x 0. m; more looks Hand-written label; colours Clear grape / Clear lime, pink label / Clear smoke
- Box of floppy disks `sgFloppyBox`: 0.5 x 0.5 x 0.04 m; more looks Other print; colours Magenta box, black disk / Lime box, blue disk / Orange box, white disk / Kraft
- Small disc in its shell `sgMiniDisc`: 0.5 x 0.5 x 0.01 m; more looks Printed label; colours Clear blue, yellow label / Clear green, pink label / Clear violet, gold shutter / Smoke
- Game disk card `sgDiskCard`: 0.5 x 0.5 x 0.01 m; more looks PIXEL PIRATE; colours Sky shell / Coral shell, gold shutter / Clear aqua, coral art / Grey
- Thin game card `sgGameCard`: 0.5 x 0.5 x 0. m; more looks TURBO KART; colours Clear lime card, pink art / Red card / Teal card, orange art / Cream
- Big disk cartridge `sgBigCart`: 0.5 x 0.5 x 0.01 m; more looks Hand-written label; colours Navy shell, lime label / Red shell, gold shutter / Clear blue shell, violet label / Graphite
- Tape data cartridge `sgDataTape`: 0.5 x 0.5 x 0.02 m; more looks Hand-written label; colours Orange shell, teal label / Blue shell, pink label / Clear orange shell / Grey
- Mini cassettes `sgMicroCassettes`: 0.5 x 0.5 x 0.01 m; more looks Other labels; colours Red shell, clear pink / White shell, clear aqua / Clear lime and clear amber / Smoke
- Open tape reel `sgTapeReel`: 0.5 x 0.5 x 0.01 m; colours Blue reel / Red reel, black hub / Green reel, orange hub / Smoke
- Bare hard drive `sgHardDrive`: 0.5 x 0.5 x 0.03 m; more looks Masking-tape label; colours Gold lid, red board / Black lid, blue board / Blue lid, purple board / Steel
- 12 inch record `vrRecord`: 0.5 x 0.5 x 0. m; more looks Other label, Marble, Splatter, Half and half, Glitter; colours Red vinyl, cream label / Clear orange, white label / Clear blue, yellow label / Bone white, black label
- Record in its cover `vrRecordSleeve`: 0.5 x 0.5 x 0. m; more looks ROBOT FUNK, LUNAR, DUB CLUB; colours Blue cover, red vinyl / Green cover, orange vinyl / Violet cover, white vinyl / Kraft
- 7 inch single in its sleeve `vrSingle`: 0.5 x 0.5 x 0. m; more looks Striped sleeve, Hand-written sleeve; colours Pink sleeve, lime label / Sky sleeve, red label / Black sleeve, gold label / Kraft
- Paper inner sleeve with a record `vrInnerPaper`: 0.5 x 0.5 x 0.01 m; more looks Other record; colours Pink paper, red vinyl / Blue paper, yellow vinyl / Black paper, white vinyl / Kraft
- Clear inner sleeve with a record `vrInnerPoly`: 0.5 x 0.5 x 0.01 m; more looks Other record; colours Pink poly, blue vinyl / Mint poly, red vinyl / Amber poly, violet vinyl / Smoke
- Disposable camera `ctDisposable`: 0.5 x 0.5 x 0.06 m; more looks PARTY wrapper; colours Clear ice, Clear watermelon, Teal and pink
- Compact camera `ctCompact`: 0.5 x 0.5 x 0.07 m; colours Clear blueberry, Clear smoke, Lilac and lime, Champagne
- Computer mouse `ctMouse`: 0.5 x 0.5 x 0.03 m; colours Clear grape, Clear lime, Clear ice
- Game controller `ctPad`: 0.5 x 0.5 x 0.04 m; colours Clear grape, Clear watermelon, Clear smoke, Jungle green
- Game controller with sticks `ctPadSticks`: 0.5 x 0.5 x 0.05 m; colours Clear grape, Clear watermelon, Clear smoke, Jungle green
- Cassette player with headphones `ctWalkman`: 0.5 x 0.5 x 0.11 m; more looks Other tape; colours Clear ice, orange foam / Clear watermelon / Yellow and black
- Tray of valves and parts `vtValveTray`: 0.5 x 0.5 x 0.14 m; colours Navy felt / Mustard felt, teal tray / Violet felt, black tray

## Objects: Clothes

- Tee on the floor `skTee`: 0.5 x 0.5 x 0.02 m; (world)
- Socks on the floor `skSocks`: 0.5 x 0.5 x 0.02 m; (world)
- Hoodie on the floor `skHoodie`: 1 x 1 x 0.02 m; (world)

## Objects: Wall

- Deck rack `skDeckRack`: 1.5 x 0.5 x 1.93 m; on the wall; (world)
- Deck: alien `skDeck_alien`: 0.5 x 0.5 x 1.8 m; on the wall; (world)
- Deck: star `skDeck_star`: 0.5 x 0.5 x 1.8 m; on the wall; (world)
- Deck: wave `skDeck_wave`: 0.5 x 0.5 x 1.8 m; on the wall; (world)
- Poster: skater `skPoster_skater`: 1 x 0.5 x 1.94 m; on the wall
- Poster: flame `skPoster_flame`: 0.5 x 0.5 x 1.73 m; on the wall
- Poster: cat `skPoster_cat`: 0.5 x 0.5 x 1.75 m; on the wall
- Poster: bridge `skPoster_bridge`: 0.5 x 0.5 x 1.75 m; on the wall
- Poster: bolt `skPoster_bolt`: 0.5 x 0.5 x 1.47 m; on the wall
- Poster: star `skPoster_star`: 0.5 x 0.5 x 1.91 m; on the wall
- Sticker: alien `skSticker_alien`: 0.5 x 0.5 x 1.35 m; on the wall
- Sticker: bolt `skSticker_bolt`: 0.5 x 0.5 x 1.22 m; on the wall
- Sticker: star `skSticker_star`: 0.5 x 0.5 x 1.92 m; on the wall
- Sticker: sun `skSticker_sun`: 0.5 x 0.5 x 1.45 m; on the wall
- Sticker: wave `skSticker_wave`: 0.5 x 0.5 x 1.2 m; on the wall
- Graffiti piece `skGraffiti`: 1.5 x 0.5 x 1.67 m; on the wall
- Wall shelf `skWallShelf`: 1 x 0.5 x 1.8 m; on the wall; (world)
- Jar shelves `ktJarShelves`: 1 x 0.5 x 1.97 m; on the wall; (world)
- Hanging planter `ktPlanter`: 0.5 x 0.5 x 2.08 m; on the wall; (world)
- Mural `grMural`: 3 x 0.5 x 2.65 m; on the wall
- Wall clock `hmWallClock`: 0.5 x 0.5 x 1.96 m; on the wall; more looks Plain face; colours Clear ice, chrome ring / Clear tangerine / Cobalt and lemon / Mint and black
- Round wall mirror `hmMirrorRound`: 1 x 0.5 x 1.8 m; on the wall; colours Chrome, Pink lacquer, Black gloss, Bleached wood
- Tall arched mirror `hmMirrorTall`: 1 x 0.5 x 1.88 m; on the wall; colours White and silver, Plum and gold, Coral and blue
- Curtains, closed `hmCurtainsShut`: 1.5 x 0.5 x 2.24 m; on the wall; more looks Tonal print; colours Cobalt on chrome, Lime on black, Grape and gold, Oatmeal on wood
- Curtains, tied back `hmCurtainsOpen`: 1.5 x 0.5 x 2.24 m; on the wall; more looks Tonal print; colours Cobalt on chrome, Lime on black, Grape and gold, Oatmeal on wood

## Objects: Kitchen

- Stickered fridge `ktFridge`: 1 x 1 x 1.72 m; (world)
- Range `ktRange`: 1 x 1 x 0.96 m; (world)
- Kettle `ktKettle`: 0.5 x 0.5 x 0.28 m; (world)
- Sink cabinet `ktSink`: 1 x 1 x 1.12 m; (world)
- Microwave `hmMicrowave`: 0.5 x 0.5 x 0.27 m; more looks Cooking; colours Black and chrome, Red and cream, Almond
- Toaster `hmToaster`: 0.5 x 0.5 x 0.24 m; more looks Toast popped up, Empty; colours Tomato red, Aqua and tangerine, Almond
- Kitchenette: mint `apKitchenette`: 2 x 1 x 2.1 m; (world)
- Kitchenette: wood `apKitchenetteWood`: 2 x 1 x 2.1 m; (world)
- Old gas stove `reStove`: realistic style; its cartoon one `ktRange`; 1 x 1 x 1.11 m; colours Avocado, Harvest gold, Pale mint, Charcoal
- Old fridge `reFridge`: realistic style; its cartoon one `ktFridge`; 1 x 1 x 1.56 m; colours Avocado, Harvest gold, Pale mint, Powder blue
- Old kitchen sink `reSink`: realistic style; its cartoon one `ktSink`; 1 x 1 x 1.14 m; colours Green frame, rust cloth / Grey enamel, blue cloth / Brown frame, cream cloth

## Objects: Games

- Vending machine `grVending`: 1 x 1 x 1.85 m; (world)
- Arcade: Zap `grArcade`: 1 x 1 x 1.69 m; (world)
- Arcade: Neo `grArcadeAlt`: 1 x 1 x 1.69 m; (world)

## Objects: Bathroom

- Bath `hmBathtub`: 2 x 1 x 0.63 m; colours Avocado, Burgundy and gold, Sky blue and chrome, Pampas
- Toilet `apToilet`: 0.5 x 1 x 0.84 m; (world)
- Shower `apShower`: 1 x 1 x 2.08 m; (world)
- Basin `apBasin`: 0.5 x 0.5 x 1.58 m; (world)

## Objects: Office

- Cubicle panel `ofCubicle`: 1.5 x 0.5 x 1.4 m; colours Cobalt and sunflower, Tomato and mint, Grape and lime, Mauve and dove grey
- Cubicle panels, corner `ofCubicleCorner`: 1.5 x 1.5 x 1.4 m; colours Cobalt and sunflower, Tomato and mint, Grape and lime, Mauve and dove grey
- Meeting table `ofMeetingTable`: 2.5 x 1.5 x 0.75 m; colours Black ash, teal inlay / White lacquer, red edge / Jade and gold / Pale oak and navy
- Meeting table with chairs `ofMeetingSet`: 2.5 x 2.5 x 1 m; colours Black ash, pink chairs / White lacquer, red edge / Jade and gold / Pale oak and navy
- Whiteboard `ofWhiteboard`: 2 x 0.5 x 2.02 m; on the wall; more looks Flow chart, Bar chart, Brainstorm; colours Red caps, yellow eraser / Brass frame, teal caps / Black frame, lime caps / White and dove grey
- Whiteboard on a stand `ofWhiteboardStand`: 2 x 1 x 1.89 m; more looks Flow chart, Bar chart, Brainstorm; colours Red caps, yellow eraser / Brass frame, teal caps / Black frame, lime caps / White and dove grey
- Water cooler `ofWaterCooler`: 0.5 x 0.5 x 1.41 m; colours Clear ice, Clear grape, Teal and black, Coral and grape
- Photocopier `ofCopier`: 1 x 1 x 0.94 m; more looks Out of paper; colours Charcoal, red stripe / Mint and tangerine / Lilac and navy
- Reception desk `ofReception`: 2 x 1 x 1.13 m; colours White and teal, Rose and charcoal, Black and gold, Beech and grey
- Reception desk, corner `ofReceptionCorner`: 2 x 1.5 x 1.13 m; colours White and teal, Rose and charcoal, Black and gold, Beech and grey
- Filing cabinet `apFiler`: 0.5 x 0.5 x 1.32 m; (world)
- Computer `apComputer`: 1 x 0.5 x 0.47 m; (world)
- Office chair `apOfficeChair`: 0.5 x 0.5 x 1 m; (world)
- Key board `apKeyBoard`: 0.5 x 0.5 x 1.6 m; on the wall; (world)
- Notice board `apNoticeBoard`: 1 x 0.5 x 1.72 m; on the wall; (world)
- Mailboxes `apMailboxes`: 1.5 x 0.5 x 1.52 m; on the wall; (world)

## Objects: Shop

- Shop shelving (gondola) `twGondola`: 1.5 x 1 x 1.7 m; colours Mint and white / Navy, lime strips / Almond and grey
- Drinks cooler `twCooler`: 1 x 1 x 2.1 m; colours Cherry red, Teal and brass, Grape and lime, White and steel
- Checkout counter `twCheckout`: 2 x 1 x 1.44 m; colours Teal and pink top, Yellow and black, Purple and silver, Putty and brown
- Wire display rack `twMagRack`: 1 x 0.5 x 1.9 m; colours Chrome wire, Pink wire, Black wire, Gold wire
- Crystal ball `avCrystalBall`: 0.5 x 0.5 x 1.2 m; colours Walnut and blue, Ebony and red, Birch and teal, Honey and black
- Round counter `avRoundCounter`: 3 x 3 x 2.6 m; colours Blue and white, Green and gold, Plum and pink, Yellow and teal
- Crate of fruit `hlFruitCrate`: 1 x 1 x 0.4 m; breaks; colours Blue crate, berries / White crate, citrus / Pink crate, melons / Black crate, plums
- Map board `hlMapBoard`: 1.5 x 0.5 x 1.62 m; colours Sunset sea, Night chart, Parchment, Candy isles
- Old store shelves `reShelves`: realistic style; its cartoon one `twGondola`; 1.5 x 0.5 x 1.72 m; colours Cream, dark boards / Grey, pale boards / Maroon
- Wooden magazine rack `reMagRack`: realistic style; its cartoon one `twMagRack`; 1 x 0.5 x 1.64 m; colours Black paint, Pine, Old green paint
- Old shop counter `reCheckout`: realistic style; its cartoon one `twCheckout`; 2 x 1 x 1.43 m; colours Dark oak, nickel / Green paint, red register / Cream paint, green register
- Old fruit crate `reCrate`: realistic style; its cartoon one `hlFruitCrate`; 1 x 1 x 0.34 m; colours Green apples, Oranges, Plums

## Objects: Mall

- Shop shutter `twShutter`: 4 x 0.5 x 2.56 m; on the wall; more looks Half open; colours Yellow, green seams / Teal, pink housing / Grape and orange / Faded grey
- Chrome pillar `twPillar`: 1.5 x 1.5 x 2.6 m; colours Gold and black / Pink chrome / Chrome, teal ring / Brushed steel
- Mall bench `twMallBench`: 2 x 0.5 x 0.4 m; colours Pink stone, dark slats / Black stone, teal slats / Sandstone, orange slats / Concrete and pine
- Mall bin `twMallBin`: 0.5 x 0.5 x 0.94 m; colours Red and black, Lime and grape, Brass and black, Park green
- Mall planter `twPlanter`: 3 x 2 x 2.2 m; colours Pink terrazzo, white cap / Teal, cream cap / Orange, grey cap / Concrete

## Objects: Arcade

- Claw machine `twClaw`: 1 x 1 x 2.2 m; colours Mint and grape, Yellow and blue, Black and lime, Cream and teal
- Air hockey table `twAirHockey`: 2 x 1 x 0.9 m; colours Black, pink field / White, lime field / Red, black field / Brown, green field
- Coin changer `twChanger`: 0.5 x 1 x 1.85 m; colours Pink and teal, Lime and black, Orange and purple, Grey and navy
- Capsule machines (two high) `twCapsule`: 0.5 x 0.5 x 1.52 m; colours Blue over yellow, Pink over mint, Black over red, Beige over grey
- Arcade upright: blank `acUprightBlank`: 1 x 1 x 1.86 m; (world)
- Arcade driver: Burgundy, blank `acDriverBurgundyBlank`: 1 x 2 x 1.8 m; (world)
- Arcade driver: Teal, blank `acDriverTealBlank`: 1 x 2 x 1.8 m; (world)
- Arcade pod: Blue, blank `acPodBlueBlank`: 1.5 x 2 x 1.56 m; (world)
- Arcade pod: Red, blank `acPodRedBlank`: 1.5 x 2 x 1.56 m; (world)
- Arcade motorbike: Yellow, blank `acBikeYellowBlank`: 1 x 2 x 1.46 m; (world)
- Arcade motorbike: Blue, blank `acBikeBlueBlank`: 1 x 2 x 1.46 m; (world)
- Arcade motion sim: blank `acSimBlank`: 2.5 x 2.5 x 2.5 m; (world)
- Queue posts and rope `acStanchions`: 1.5 x 0.5 x 0.99 m; (world)
- Cash machine `acAtm`: 0.5 x 1 x 1.48 m; colours Teal on cream, Pink on navy, Yellow on black, Putty
- Bill changer `acBillChanger`: 1 x 0.5 x 1.16 m; colours Grape and gold, Lime and chrome, Coral and steel, Navy
- Bin with a tray top `acTrayBin`: 1 x 1 x 1.07 m; colours Mint and chrome, Black and gold, Walnut
- Brick pillar `acBrickPillar`: 1 x 1 x 1.66 m; colours Lilac paint, cream cap / Teal glaze, yellow cap / Whitewash, slate cap / Charcoal
- Arcade light-gun cabinet: blank `acGunPlainBlank`: 1 x 1 x 1.92 m; more looks attract; colours Navy, magenta gun / Red, lime gun / Purple, orange gun / Grey, blue gun
- Claw machine, big glass: blank `acClawGlassBlank`: 1 x 1 x 1.96 m; colours Yellow and blue, Mint and grape, Black and lime, Cream and teal
- Arcade wide upright: blank `acUprightWideBlank`: 1 x 1 x 1.92 m; more looks attract; colours Red, cream edge / Purple, lime edge / Teal, pink edge / Walnut, black edge
- Arcade off-road driver: blank `acOffroadBlank`: 1 x 2 x 2.12 m; more looks attract; colours Lime, grape pads / Blue, yellow pads / Pink, teal pads / Black, grey pads
- Arcade tall gun cabinet: blank `acGunTallBlank`: 1 x 1 x 2.19 m; more looks attract; colours Teal, coral gun / Red, lime gun / Black, pink gun / Walnut, orange gun
- Candy crane: blank `acClawCandyBlank`: 1 x 1 x 1.64 m; colours Pink and teal, Lime and grape, Red and cream, Steel and navy
- Prize cabinet: blank `acClawSquatBlank`: 1 x 1 x 1.58 m; colours Orange and navy, Mint and pink, Blue and yellow, Cream and brown
- Claw machine, two bays: blank `acClawTwinBlank`: 1.5 x 1 x 1.96 m; colours Coral and teal, Grape and lime, White and red, Grey and blue
- Arcade small upright: blank `acUprightSlimBlank`: 1 x 1 x 1.69 m; more looks attract; colours Yellow, black edge / Mint, grape edge / Blue, pink edge / Oak, black edge
- Arcade low sit-down cabinet: blank `acCandyCabBlank`: 1 x 1.5 x 1.57 m; more looks attract; colours Pink, lime stool / Cream, orange stool / Yellow, blue stool / Grey, black stool
- Arcade stand-up driver: blank `acUprightDriverBlank`: 1 x 1 x 1.87 m; more looks attract; colours Red, white edge / Purple, orange edge / Lime, black edge / Navy, grey edge
- Arcade bucket-seat driver: blank `acBucketDriverBlank`: 1 x 2 x 1.96 m; more looks attract; colours Teal, pink seat / White, red seat / Grape, lime seat / Grey, black seat
- Arcade twin racer: blank `acTwinRacerBlank`: 1.5 x 3 x 1.82 m; more looks attract; colours Lime, purple pods / Orange, teal pods / Pink, yellow pods / Grey, silver pods
- Arcade cockpit sim: blank `acCockpitSimBlank`: 2 x 2.5 x 2.06 m; more looks attract; colours Blue, orange frame / Red, white frame / Teal, lime frame / Grey, steel frame
- Arcade car-back racer: roadster, Tangerine, blank `acCarBackTangerineBlank`: 1.5 x 3 x 1.82 m; more looks attract
- Arcade car-back racer: roadster, Lilac, blank `acCarBackLilacBlank`: 1.5 x 3 x 1.82 m; more looks attract
- Arcade car-back racer: roadster, Coral, blank `acCarBackCoralBlank`: 1.5 x 3 x 1.82 m; more looks attract
- Arcade car-back racer: hot hatch, Grape, blank `acCarBackHatchGrapeBlank`: 1.5 x 3 x 1.82 m; more looks attract
- Arcade car-back racer: hot hatch, Night, blank `acCarBackHatchNightBlank`: 1.5 x 3 x 1.82 m; more looks attract
- Arcade car-back racer: coupe, Lemon, blank `acCarBackCoupeLemonBlank`: 1.5 x 3 x 1.82 m; more looks attract
- Arcade car-back racer: coupe, Mint, blank `acCarBackCoupeMintBlank`: 1.5 x 3 x 1.82 m; more looks attract
- Kiddie ride: roadster, Tangerine `acKiddieTangerine`: 1 x 2 x 0.8 m
- Kiddie ride: roadster, Lilac `acKiddieLilac`: 1 x 2 x 0.8 m
- Kiddie ride: roadster, Coral `acKiddieCoral`: 1 x 2 x 0.8 m
- Kiddie ride: 4x4, Tangerine `acKiddieJeepTangerine`: 1 x 2 x 0.78 m
- Kiddie ride: 4x4, Lilac `acKiddieJeepLilac`: 1 x 2 x 0.78 m
- Kiddie ride: kei truck, Mint `acKiddieTruckMint`: 1 x 2 x 1.06 m
- Kiddie ride: kei truck, Lemon `acKiddieTruckLemon`: 1 x 2 x 1.06 m

## Objects: Logic

- Wall switch `lgSwitch`: 0.5 x 0.5 x 1.18 m; on the wall; (world)
- Floor button `lgButton`: 0.5 x 0.5 x 0.07 m; (world)
- Lever `lgLever`: 0.5 x 0.5 x 0.58 m; (world)
- Key `lgKey`: 0.5 x 0.5 x 0.01 m; (world)
- Note `lgNote`: 0.5 x 0.5 x 0.01 m; (world)
- Sign `lgSign`: 1 x 0.5 x 1.72 m; on the wall; (world)

## Objects: Decals

- Tag: BAM `dc_pink_tag`: 1.5 x 0.5 x 1.79 m; on the wall
- Tag: NEO `dc_cyan_tag`: 1.5 x 0.5 x 1.85 m; on the wall
- Sticker bomb `dc_stickers`: 1 x 0.5 x 1.53 m; on the wall
- Sticker bomb 2 `dc_stickers_alt`: 1 x 0.5 x 1.6 m; on the wall
- Drips: teal `dc_teal_drip`: 1 x 0.5 x 2.15 m; on the wall
- Drips: pink `dc_pink_drip`: 1 x 0.5 x 2.16 m; on the wall
- Crack, taped `dc_crack`: 0.5 x 0.5 x 1.43 m; on the wall
- Paint splat `dc_splat`: 1 x 1 x 0. m
- Spill `dc_spill`: 1 x 0.5 x 0. m

## Objects: Rides

- Hover-kart: Cream `rdKartCream`: 1.5 x 1.5 x 1.2 m; (world)
- Hover-kart: Mint `rdKartMint`: 1.5 x 1.5 x 1.2 m; (world)
- Hover-kart: Mustard `rdKartMustard`: 1.5 x 1.5 x 1.2 m; (world)
- Hover-kart: Pink `rdKartPink`: 1.5 x 1.5 x 1.2 m; (world)
- Kart rink floor `rdRinkFloor`: 3 x 3 x 0.02 m; (world)
- Kart rink wall `rdRinkWall`: 3 x 0.5 x 0.34 m; (world)
- Kart rink corner `rdRinkCorner`: 0.5 x 0.5 x 0.51 m; (world)
- Kiddie semi `rdSemi`: 1.5 x 2.5 x 1.62 m; (world)
- Guide lane `rdLane`: 1.5 x 2 x 0.18 m; (world)
- Guide lane: turn `rdLaneCurve`: 4 x 4 x 0.18 m; (world)
- Mini train engine `rdEngine`: 1 x 2.5 x 1.48 m; (world)
- Mini train car `rdCar`: 1 x 2 x 1.04 m; (world)
- Train track `rdTrack`: 1 x 2 x 0.11 m; (world)
- Train track: turn `rdTrackCurve`: 3 x 3 x 0.11 m; (world)
- Biplane ride `rdBiplanes`: 11 x 11 x 5.96 m; (world)
- Biplane ride: planes A `rdBiplanesA`: 11 x 11 x 5.96 m; (world)
- Biplane ride: planes B `rdBiplanesB`: 11 x 11 x 5.96 m; (world)
- Carousel `rdCarousel`: 7 x 7 x 4.96 m; (world)

## Objects: Pond

- Boat pond: 6 m `pdPondS`: 6 x 6 x 0.52 m; (world)
- Boat pond: 6 m, railed `pdPondSRailed`: 6 x 6 x 1.31 m; (world)
- Boat pond: 10 m `pdPondL`: 10 x 10 x 0.52 m; (world)
- Boat pond: 10 m, railed `pdPondLRailed`: 10 x 10 x 1.31 m; (world)
- Pond railing `pdRail`: 2 x 0.5 x 0.99 m; (world)
- Pond railing: end post `pdRailPost`: 0.5 x 0.5 x 0.99 m; (world)
- Pond fountain `pdFountain`: 1.5 x 1.5 x 1.4 m; (world)
- Lighthouse island `pdLighthouse`: 3.5 x 3 x 3.21 m; (world)

## Objects: Laundry

- Washer `apWasher`: 1 x 1 x 0.88 m; (world)
- Dryer `apDryer`: 1 x 1 x 0.88 m; (world)
- Laundry basket `apBasket`: 0.5 x 0.5 x 0.29 m; (world)

## Objects: Trees

- Round tree `ntTreeRound`: 1 x 1 x 3.8 m; more looks Photo; colours Ember fall, Blossom, Ginkgo gold, Jacaranda
- Spreading tree `ntTreeSpread`: 1 x 1 x 3.6 m; more looks Photo; colours Summer green, Ember fall, Ginkgo gold, Jacaranda
- Tall tree `ntTreeTall`: 1 x 1 x 5.6 m; more looks Photo; colours Summer green, Ember fall, Blossom, Jacaranda
- Pine `ntTreePine`: 1 x 1 x 4.7 m; more looks Photo; colours Blue spruce, Gold larch, Frosted mint, Midnight indigo
- Cypress `ntTreeCypress`: 1 x 1 x 4.9 m; more looks Photo; colours Blue spruce, Gold larch, Frosted mint, Midnight indigo
- Palm `ntTreePalm`: 1 x 1 x 4.9 m; more looks Photo; colours Sunset, Lagoon, Neon, Dry season
- Tall palm `ntPalmTall`: 1 x 1 x 7.8 m; more looks Photo; colours Miami mint, Sunset strip, Midnight, Dry season
- Leaning palm `ntPalmLean`: 1 x 1 x 5.85 m; more looks Photo; colours Lagoon, Sunset, Dry season
- Twin palm `ntPalmTwin`: 1 x 1 x 5.3 m; more looks Photo; colours Lime, Grape soda, Sunset, Dry season

## Objects: Bushes

- Round bush `ntBushRound`: 1.5 x 1.5 x 1 m; more looks Photo; colours Ember fall, Azalea, Hydrangea, Gold tip
- Wide bush `ntBushWide`: 2 x 1.5 x 0.82 m; more looks Photo; colours Ember fall, Azalea, Hydrangea, Gold tip
- Hedge `ntHedge`: 1 x 0.5 x 1.02 m; more looks Photo; colours Ember fall, Azalea, Hydrangea, Gold tip
- Berry bush `ntBushBerry`: 1 x 1 x 1.25 m; more looks Photo; colours Blueberry, Ember fall, Snowberry, Gold tip
- Cone shrub `ntBushCone`: 1 x 1 x 1.7 m; more looks Photo; colours Blue spruce, Gold larch, Frosted mint, Midnight indigo

## Objects: Rocks

- Stone `ntRockSmall`: 0.5 x 0.5 x 0.28 m; more looks Photo; colours Sandstone, Blue slate, Rose quartz, Basalt
- Boulder `ntRockBoulder`: 1 x 1 x 0.8 m; more looks Photo; colours Sandstone, Blue slate, Rose quartz, Basalt
- Flat rock `ntRockFlat`: 1.5 x 1 x 0.36 m; more looks Photo; colours Sandstone, Blue slate, Rose quartz, Basalt
- Standing stone `ntRockTall`: 1 x 1 x 1.72 m; more looks Photo; colours Sandstone, Blue slate, Rose quartz, Basalt
- Rock pile `ntRockPile`: 1.5 x 1.5 x 0.56 m; more looks Photo; colours Sandstone, Blue slate, Rose quartz, Basalt
- Mossy boulder `ntRockMossy`: 1.5 x 1.5 x 0.84 m; more looks Photo; colours Sandstone, Blue slate, Rose quartz, Basalt

## Objects: Grass

- Grass tuft `ntGrassTuft`: 0.5 x 0.5 x 0.32 m; colours Dry straw, Pink plume, Blue fescue, Rust
- Tall grass `ntGrassTall`: 1 x 1 x 0.95 m; colours Dry straw, Pink plume, Blue fescue, Rust
- Grass patch `ntGrassPatch`: 1 x 1 x 0.26 m; colours Dry straw, Pink plume, Blue fescue, Rust
- Reeds `ntReeds`: 0.5 x 0.5 x 1.6 m; colours Dry straw, Pink plume, Blue fescue, Rust
- Fern `ntFern`: 1.5 x 1.5 x 0.4 m; colours Dry straw, Pink plume, Blue fescue, Rust

## Objects: Flowers

- Tulips `ntTulips`: 0.5 x 0.5 x 0.48 m; colours Sunshine, Candy pink, Violet, Cream
- Daisies `ntDaisies`: 0.5 x 0.5 x 0.42 m; colours Cosmos, Sky blue, Lilac
- Sunflower `ntSunflower`: 0.5 x 0.5 x 1.62 m; colours Red velvet, Lemon ice, Peach, Moonflower
- Flower spikes `ntFlowerSpikes`: 0.5 x 0.5 x 0.78 m; colours Foxglove pink, Salvia blue, Butter, Coral
- Flowering mound `ntFlowerMound`: 1 x 1 x 0.24 m; more looks Photo; colours Sunny, Ocean, Grape, Snow

## Objects: Wasteland

- Rock mound `wlMound`: 4 x 3 x 1.5 m; more looks Photo; colours Pale ochre, Dusk violet, Green copper, Burnt black
- Butte rock `wlButte`: 4 x 3.5 x 3 m; more looks Photo; colours Pale ochre, Dusk violet, Green copper, Burnt black
- Scattered stones `wlStones`: 2 x 2 x 0.27 m; more looks Photo; colours Pale ochre, Dusk violet, Green copper, Burnt black
- Desert shrub `wlShrub`: 1 x 1 x 0.65 m; more looks Photo; colours Blue agave, Lime yucca, Plum blades, Sun-dried
- Dry bush `wlDryBush`: 1.5 x 1.5 x 0.5 m; more looks Photo; colours Ash grey, Rust red, Straw gold, Burnt
- Ruin wall `wlRuinWall`: 3 x 1.5 x 1.34 m; more looks Photo; colours Red brick dust, Mustard paint, Faded rose, Soot and violet
- Ruin frame `wlRuinFrame`: 2.5 x 1.5 x 2.2 m; more looks Photo; colours Red brick dust, Mustard paint, Faded rose, Soot and violet
- Fallen slab `wlRuinSlab`: 2.5 x 1.5 x 0.72 m; more looks Photo; colours Red brick dust, Mustard paint, Faded rose, Soot and violet

## Objects: Camp

- Steel drum `wcDrum`: 1 x 1 x 0.89 m; colours Rust red, Sun yellow, Plum, Lime
- Drum table `wcDrumTable`: 1 x 1 x 0.94 m; colours Rust red, Sun yellow, Plum, Lime
- Crate table `wcCrateTable`: 1.5 x 1 x 0.6 m; breaks; colours Flour white, Rice blue, Feed green, Rose
- Heap of sacks `wcSacks`: 1.5 x 1.5 x 0.67 m; colours Flour white, Rice blue, Feed green, Rose
- Sandbag wall `wcSandbags`: 2 x 0.5 x 0.68 m; colours Flour white, Rice blue, Feed green, Rose
- Stack of tyres `wcTyres`: 1 x 1 x 0.84 m; colours White top, Red top, Aqua top, Pink top
- Ridge tent `wcTent`: 3 x 2.5 x 1.92 m; colours Sand, Flame orange, Sky blue, Berry

## Objects: Village

- Wooden barrel `vgBarrel`: 1 x 1 x 0.9 m; breaks; colours Wine red, Sea green, Ink blue, Tarred black
- Crossroads signpost `vgSignpost`: 1.5 x 1.5 x 2.3 m; colours Wine red, Sea green, Ink blue, Tarred black
- Hanging sign `vgHangSign`: 1.5 x 0.5 x 2.5 m; colours Wine red, Sea green, Ink blue, Tarred black
- Notice board `vgNotice`: 1.5 x 0.5 x 1.5 m; colours Wine red, Sea green, Ink blue, Tarred black
- Market stall `vgStall`: 2.5 x 2 x 2.3 m; colours Blue and white, Lime and pink, Yellow and plum, Teal and orange
- Stone arch `vgArch`: 3 x 1 x 3.15 m; colours Sandstone, Rose granite, Blue slate, Jade
- Headstone `vgHeadstone`: 1 x 0.5 x 0.95 m; colours Sandstone, Rose granite, Blue slate, Jade
- Broken gravestone `vgBrokenStone`: 2 x 1 x 0.53 m; colours Sandstone, Rose granite, Blue slate, Jade
- Thatched hut `avHut`: 4 x 4 x 3.54 m; colours Red clay, Sky wash, Moss roof, Rose wash

## Objects: Adventure

- Treasure chest `avChest`: 1 x 1 x 0.56 m; colours Royal blue, Ruby, Jade, Violet
- Standing brazier `avBrazier`: 1 x 1 x 1.6 m; colours Brass, Green copper, Red lacquer, Whitewashed
- Campfire `avCampfire`: 1 x 1 x 0.68 m; colours Sandstone, Rose granite, Blue slate, Jade
- Stone well `avWell`: 2 x 1.5 x 2.3 m; colours Sandstone, Rose granite, Blue slate, Jade
- Hay heap `avHay`: 2 x 1.5 x 1.05 m; colours Fresh cut, Bracken, Reed grey, Bleached
- Hand cart `avCart`: 1.5 x 3 x 0.86 m; colours Painted blue, Painted green, Painted red, Tarred black
- Banner `avBanner`: 1 x 0.5 x 3.22 m; colours Blue and white, Green and gold, Plum and pink, Yellow and teal
- Flower gate `hlFlowerGate`: 2.5 x 0.5 x 2.48 m; colours Black stone, Sandstone, Jade, Rose marble
- Tall urn `hlUrn`: 0.5 x 0.5 x 0.92 m; breaks; colours Ruby and black, Jade and silver, Violet and copper, White and blue

## Objects: Dungeon

- Wall torch `avWallTorch`: 0.5 x 0.5 x 1.9 m; colours Brass, Green copper, Red lacquer, Whitewashed
- Lantern `avLantern`: 0.5 x 0.5 x 0.4 m; colours Sea green, Rose, Blue iron, Violet
- Wooden scaffold `avScaffold`: 2 x 1 x 2.3 m; colours New pine, Red oxide, Painted green, Tarred
- Warning posts `avWarnPosts`: 1.5 x 0.5 x 0.96 m; colours Red and white, Lime and navy, Pink and black, Aqua and orange
- Stalagmites `dgStalagmites`: 1 x 1 x 1.5 m; (world)
- Crystal cluster `dgCrystals`: 1 x 1 x 1.3 m; (world)
- Stone pillar `dgPillar`: 1 x 1 x 3 m; (world)
- Broken pillar `dgPillarBroken`: 1.5 x 1 x 1.6 m; (world)
- Fallen blocks `dgFallenBlocks`: 1.5 x 1 x 0.75 m; (world)
- Rubble `dgRubble`: 1.5 x 1 x 0.45 m; (world)
- Crumbled wall `dgRuinWall`: 2 x 0.5 x 1.8 m; (world)
- Wall pipes `dgPipes`: 2 x 0.5 x 2.2 m; on the wall; (world)
- Wheel valve `dgValve`: 0.5 x 0.5 x 1.45 m; on the wall; (world)
- Floor grate `dgGrate`: 1 x 1 x 0.03 m; (world)
- Sewage water `dgSewage`: 4 x 2 x 0.02 m; (world)
- Sewer channel `dgChannel`: 4 x 2 x 0.2 m; (world)
- Press machine `dgPress`: 1.5 x 1.5 x 2.2 m; (world)
- Loaded pallet `dgPallet`: 1 x 1 x 1.05 m; breaks; (world)
- Steel girder `dgGirder`: 0.5 x 0.5 x 3.4 m; (world)
- Control panel `dgPanel`: 1 x 0.5 x 1.7 m; on the wall; (world)
- Conveyor `dgConveyor`: 3 x 1 x 1.1 m; (world)
- Wall lever `dwWallLever`: 0.5 x 0.5 x 1.6 m; on the wall; more looks Ruin finish, Sewer finish, Factory finish; (world)
- Floor lever `dwFloorLever`: 0.5 x 0.5 x 1 m; more looks Ruin finish, Sewer finish, Factory finish; (world)
- Pressure plate `dwPlate`: 1 x 1 x 0.1 m; more looks Ruin finish, Sewer finish, Factory finish; (world)
- Crystal switch `dwCrystalSwitch`: 0.5 x 0.5 x 1.15 m; more looks Ruin finish, Sewer finish, Factory finish; (world)
- Push block `dwPushBlock`: 1 x 1 x 1 m; more looks Ruin finish, Sewer finish, Factory finish; (world)
- Push crate `dwPushCrate`: 1 x 1 x 1 m; more looks Ruin finish, Sewer finish, Factory finish; (world)
- Portcullis `dwPortcullis`: 1.5 x 0.5 x 2.45 m; states closed, open; more looks Ruin finish, Sewer finish, Factory finish; (world)
- Cell door `dwCellDoor`: 1.5 x 0.5 x 2.25 m; states closed, open, locked; more looks Ruin finish, Sewer finish, Factory finish; (world)
- Sliding stone door `dwStoneDoor`: 1.5 x 0.5 x 2.45 m; states closed, open; more looks Ruin finish, Sewer finish, Factory finish; (world)
- Floor hatch `dwHatch`: 1 x 1 x 0.12 m; states closed, open; more looks Ruin finish, Sewer finish, Factory finish; (world)
- Wall ladder `dwLadder`: 0.5 x 0.5 x 2.6 m; on the wall; more looks Ruin finish, Sewer finish, Factory finish; (world)
- Moving platform `dwPlatform`: 1 x 1 x 0.36 m; states low, high; more looks Ruin finish, Sewer finish, Factory finish; (world)
- Cracked wall `dwCrackedWall`: 1.5 x 0.5 x 2.15 m; states whole, broken; more looks Ruin finish, Sewer finish, Factory finish; (world)
- Spike floor `dwSpikes`: 1 x 1 x 0.6 m; states up, down; more looks Ruin finish, Sewer finish, Factory finish; (world)
- Swinging blade `dwBlade`: 2 x 1 x 2.75 m; states still, swinging; more looks Ruin finish, Sewer finish, Factory finish; (world)
- Dart slot `dwDartSlot`: 0.5 x 0.5 x 1.45 m; on the wall; states ready, fired; more looks Ruin finish, Sewer finish, Factory finish; (world)
- Flame jet `dwFlameJet`: 0.5 x 0.5 x 1.7 m; states off, on; more looks Ruin finish, Sewer finish, Factory finish; (world)
- Crumbling tile `dwCrumbleTile`: 1 x 1 x 0.1 m; states whole, shaking, fallen; more looks Ruin finish, Sewer finish, Factory finish; (world)
- Warp plate `dwWarpPlate`: 1 x 1 x 0.3 m; more looks Ruin finish, Sewer finish, Factory finish; (world)
- Wall torch `dwTorch`: 0.5 x 0.5 x 2.2 m; on the wall; more looks Ruin finish, Sewer finish, Factory finish; (world)
- Brazier `dwBrazier`: 1 x 1 x 1.55 m; more looks Ruin finish, Sewer finish, Factory finish; (world)
- Hanging cage `dwCage`: 1 x 1 x 2.2 m; on the ceiling; states up, down; more looks Ruin finish, Sewer finish, Factory finish; (world)
- Chain winch `dwWinch`: 1 x 0.5 x 1.6 m; states stopped, turning; more looks Ruin finish, Sewer finish, Factory finish; (world)
- Item altar `dwAltar`: 1 x 1 x 1 m; states empty, holding; more looks Ruin finish, Sewer finish, Factory finish; (world)

## Objects: Bar

- Bar counter `tvCounter`: 3 x 1 x 1.08 m; colours Teal and cream, Plum and copper, Bunker steel, Lime and black
- Bar stool `tvStool`: 0.5 x 0.5 x 0.77 m; colours Teal, Mustard and steel, Grape and copper, Black and chrome
- Back-bar shelf `tvShelf`: 2 x 0.5 x 2 m; colours Teal, blue and pink glass / Plum, gold and aqua glass / Steel, red and clear glass / Black, lime and violet glass
- Music box `tvMusicBox`: 1 x 0.5 x 1.48 m; colours Aqua and chrome, Gold and black, Violet and brass, Cream and copper
- Huddle of bottles `tvBottles`: 0.5 x 0.5 x 0.3 m; breaks; colours Blue and pink glass, Gold and aqua glass, Red and clear glass, Lime and violet glass

## Objects: Shore

- Windmill `shWindmill`: 5 x 3 x 6.3 m; colours Mint tower, coral sails / Plum tower, gold sails / White tower, sky sails / Brick tower, green cap
- Sailing boat `shBoat`: 2 x 4.5 x 3.6 m; colours Yellow hull, teal sails / Pink hull, white sails / Green hull, rust sails / Black hull, violet sails
- Mooring post `shMooring`: 0.5 x 0.5 x 1.02 m; colours Weathered, blue rope / Tarred, orange rope / Whitewashed, red rope / Teal, yellow rope
- Net rack `shNetRack`: 2 x 0.5 x 1.5 m; colours Blue net, yellow floats / Orange net, white floats / Green net, pink floats / Violet net, lime floats

## Objects: Graveyard

- Cracked slabs `gvSlabs`: 2 x 2 x 0.2 m; colours Sandstone, teal moss / Rose granite, lime grass / Jade, gold grass / Black stone, blue moss
- Open grave `gvOpenGrave`: 2.5 x 2.5 x 0.36 m; colours Sandstone, red earth / Rose granite, grey earth / Jade, dark earth / Black stone, clay
- Leaning stone `gvTallStone`: 1 x 0.5 x 1.68 m; colours Sandstone, teal moss / Rose granite, lime grass / Jade, gold grass / Black stone, blue moss
- Glowing flowers `gvGlowFlowers`: 1 x 1 x 0.7 m; colours Teal leaves, Gold leaves, Plum leaves, Rust leaves

## Objects: Railway

- Goods van `rwVan`: 2 x 5 x 2.86 m; colours Grape and mint, Sunflower and navy, Sea blue and coral, Moss and pink
- Tank wagon `rwTanker`: 2 x 5 x 2.77 m; colours Grape and mint, Sunflower and navy, Sea blue and coral, Moss and pink
- Ore wagon `rwOpen`: 2 x 5 x 2.06 m; colours Grape, copper ore / Sunflower, coal / Sea blue, red ore / Moss, crystal
- Yard engine `rwEngine`: 2 x 5 x 2.9 m; colours Grape and mint, Sunflower and navy, Sea blue and coral, Moss and pink
- Station house `rwStation`: 5 x 3 x 3.95 m; colours Grape and mint, Sunflower and navy, Sea blue and coral, Moss and pink

## Objects: Laboratory

- Light chamber `lbChamber`: 3 x 3 x 3.1 m; colours Plum and lime, Rust and sky, Ivory and mint, Navy and orange
- Lab walkway `lbWalkway`: 2 x 2 x 0.45 m; colours Plum and lime, Rust and sky, Ivory and mint, Navy and orange
- Lab ramp `lbRamp`: 2 x 2 x 0.45 m; colours Plum and lime, Rust and sky, Ivory and mint, Navy and orange
- Tank machine `lbTank`: 3 x 1.5 x 1.75 m; colours Plum and lime, Rust and sky, Ivory and mint, Navy and orange
- Generator bank `lbGenerators`: 2.5 x 1 x 1.91 m; colours Plum and lime, Rust and sky, Ivory and mint, Navy and orange
- Control desk `lbDesk`: 2 x 1 x 1.52 m; colours Plum and lime, Rust and sky, Ivory and mint, Navy and orange
- Power core `lbPowerCore`: 1 x 1 x 1.24 m; breaks; colours Hot pink and cobalt, Violet and lemon, Aqua and coral, Bone and red
- Specimen tank `reTank`: realistic style; its cartoon one `lbTank`; 1 x 1 x 2.28 m; colours Black steel, amber water / White enamel, cold blue water / Olive steel, red water
- Instrument desk `reLabDesk`: realistic style; its cartoon one `lbDesk`; 2 x 1 x 1.17 m; colours Black, brown top / Cream, green top / Blue-grey, oxblood top
- Diesel generator `reGenerator`: realistic style; its cartoon one `lbGenerators`; 1.5 x 1 x 1.5 m; colours Dull yellow, Grey and red, Faded blue
- Small wire cage `reCage`: realistic style; 0.5 x 0.5 x 0.36 m; colours Green tray / Red tray, grey bedding / Black tray, dark bedding
- Rat cage `reRatCage`: realistic style; 1 x 0.5 x 0.47 m; colours Green tray / Red tray, grey bedding / Black tray, dark bedding

## Objects: Inn

- Quilted sofa `inSofa`: 2 x 1 x 0.81 m; colours Teal and gold, Grape and lime, Ink and orange
- Inn bed `inBed`: 1 x 2 x 0.98 m; colours Mint, violet and lemon / Sky, white and coral / Mustard, teal and pink / Midnight, cherry and aqua
- Bedside table `inBedside`: 0.5 x 0.5 x 0.52 m; colours Mint, violet and orange / White, coral and sky / Teal, mustard and pink / Cherry, midnight and aqua
- Glass-front cabinet `inGlassCabinet`: 1.5 x 0.5 x 2 m; colours Mint, violet and orange china / White, sky and coral china / Teal, mustard and pink china / Cherry, midnight and lime china
- Round table with a cloth `inClothTable`: 1 x 1 x 0.74 m; colours Lemon and hot pink, Aqua and navy, Cherry and cream, Night blue and lime
- Folding screen `inScreen`: 1.5 x 0.5 x 1.7 m; colours Gold, violet dusk and pink sun / Teal, peach sky and red sun / Black, lime sky and yellow sun / Cherry, pale sky and orange sun

## Objects: School

- Blackboard `scBoardWall`: 2.5 x 0.5 x 2.12 m; on the wall; more looks Chalk drawings, Rune writing, Star chart; colours Grape, lime and chrome / Cherry wood, aqua and gold / Mint, tangerine and copper / Midnight, bubblegum and brass
- Blackboard on a frame `scBoardStand`: 2 x 1 x 1.93 m; more looks Chalk drawings, Rune writing, Star chart; colours Grape, lime and chrome / Cherry wood, aqua and gold / Mint, tangerine and copper / Midnight, bubblegum and brass
- Lectern `scLectern`: 1 x 0.5 x 1.21 m; more looks Open book; colours Grape, lime and chrome / Cherry wood, aqua and gold / Mint, tangerine and copper / Midnight, bubblegum and brass
- Teacher's desk `scTeacherDesk`: 2 x 1 x 0.78 m; colours Grape, lime and chrome / Cherry wood, aqua and gold / Mint, tangerine and copper / Midnight, bubblegum and brass
- Pupil's desk and seat `scPupilDesk`: 1 x 1 x 0.81 m; colours Grape, lime and chrome / Cherry wood, aqua and gold / Mint, tangerine and copper / Midnight, bubblegum and brass
- Pupils' desk and bench for two `scPupilDesk2`: 1.5 x 1 x 0.81 m; colours Grape, lime and chrome / Cherry wood, aqua and gold / Mint, tangerine and copper / Midnight, bubblegum and brass
- Library bookcase `scBookcase`: 1 x 0.5 x 2.4 m; more looks Empty, Other books, Scrolls, jars and books; colours Grape, lime and chrome / Cherry wood, aqua and gold / Mint, tangerine and copper / Midnight, bubblegum and brass
- Rolling library ladder `scLadder`: 0.5 x 1 x 2.35 m; colours Grape, lime and chrome / Cherry wood, aqua and gold / Mint, tangerine and copper / Midnight, bubblegum and brass
- Framed picture, small `scFrameSquare`: 0.5 x 0.5 x 1.8 m; on the wall; more looks Jewel, Orb, Mushroom; colours Grape, lime and chrome / Cherry wood, aqua and gold / Mint, tangerine and copper / Midnight, bubblegum and brass
- Framed portrait `scFrameTall`: 1 x 0.5 x 2.1 m; on the wall; more looks Pop star, In pink, In black; colours Grape, lime and chrome / Cherry wood, aqua and gold / Mint, tangerine and copper / Midnight, bubblegum and brass
- Framed landscape `scFrameWide`: 1.5 x 0.5 x 2.1 m; on the wall; more looks Hills at dusk, Snowy peaks, Red canyon; colours Grape, lime and chrome / Cherry wood, aqua and gold / Mint, tangerine and copper / Midnight, bubblegum and brass
- Framed picture, round `scFrameRound`: 1 x 0.5 x 1.9 m; on the wall; more looks Bat, Slime, Walking mushroom; colours Grape, lime and chrome / Cherry wood, aqua and gold / Mint, tangerine and copper / Midnight, bubblegum and brass
- Cauldron `scCauldron`: 1 x 1 x 0.76 m; states on, off; more looks Empty, Pink brew, Gold brew; colours Grape, lime and chrome / Cherry wood, aqua and gold / Mint, tangerine and copper / Midnight, bubblegum and brass
- Cauldron over a fire `scCauldronFire`: 1 x 1 x 1.16 m; states off, on; more looks Empty, Pink brew, Gold brew; colours Grape, lime and chrome / Cherry wood, aqua and gold / Mint, tangerine and copper / Midnight, bubblegum and brass
- Spell ring, 1.5 m `scRingS`: 1.5 x 1.5 x 0.01 m; states off, on; more looks Record, Sun and moon, Bolts; colours Ember, Slime, Violet, Chalk
- Spell ring, 2.5 m `scRingM`: 2.5 x 2.5 x 0.01 m; states off, on; more looks Record, Sun and moon, Bolts; colours Ember, Slime, Violet, Chalk
- Spell ring, 4 m `scRingL`: 4 x 4 x 0.01 m; states off, on; more looks Record, Sun and moon, Bolts; colours Ember, Slime, Violet, Chalk
- Spell ring, 6 m `scRingXL`: 6 x 6 x 0.01 m; states off, on; more looks Record, Sun and moon, Bolts; colours Ember, Slime, Violet, Chalk

## Objects: Workshop

- Vehicle bay marking `wkBay`: 4 x 7 x 0.01 m; colours Aqua, with coral and navy / White, with lime and violet / Hot pink, with yellow and navy / Pale stone, with rust
- Bay plate `wkBayPlate`: 0.5 x 0.5 x 1 m; colours Orange and white, Violet and mint, Lime and navy, Pink and gold
- Fuel pump `wkFuelPump`: 1 x 0.5 x 1.7 m; colours Mint, cream and orange / Sunflower and violet / Electric blue and pink / Rust and sand
- Trolley jack `wkJack`: 1 x 1.5 x 1.02 m; colours Red and chrome, Teal and orange, Lime and pink, Blue and yellow
- Engine hoist `wkHoist`: 1.5 x 1.5 x 2.16 m; colours Yellow and violet, Mint and pink, Blue and orange, Slate and red

## Objects: Clinic

- Clinic bed `wkClinicBed`: 1 x 2 x 1.01 m; colours Mint blanket, coral ends / Sunny blanket, violet ends / Blue blanket, yellow ends / Sage and oatmeal
- Medicine cabinet `wkMedCabinet`: 1 x 0.5 x 1.8 m; colours Coral, blue and yellow jars / Violet, lime and orange jars / Cream, red and green jars / Sky blue, violet and pink jars
- Bed curtain `wkCurtain`: 2 x 0.5 x 1.8 m; colours Mint and pink, Coral and cream, Violet and lime, Sunflower and teal

## Objects: Shooting range

- Paper target, rings `rgRings`: 0.5 x 0.5 x 1.77 m; more looks Shot; colours Blue rings, pink middle / Black and white / Violet on mint / Old brown paper
- Paper target, figure `rgFigure`: 0.5 x 0.5 x 1.77 m; more looks Shot; colours Black on white, Coral on cream, Violet on sky, Old brown paper
- Target rail `rgRail`: 0.5 x 2 x 0.96 m; on the ceiling; more looks Shot; colours Red rail, blue rings / Navy and lime / Orange and violet / Bare steel
- Target rail, plain length `rgRailPlain`: 0.5 x 2 x 0.24 m; on the ceiling; colours Red rail, Navy rail, Orange rail, Bare steel
- Falling steel plates `rgPlates`: 1.5 x 0.5 x 1.18 m; colours Lime and violet, Sky and orange, Pink and gold, Rust and lead
- Lane divider `rgDivider`: 0.5 x 2 x 1.91 m; colours Red, cream and navy / Blue, lime and grey / Orange, white and teal / Sage and charcoal
- Shooting bench `rgBench`: 1.5 x 1 x 0.96 m; colours White, coral pad / Blue, yellow pad / Plum, mint pad / Grey boards, olive pad
- Bucket of brass `rgBucket`: 0.5 x 0.5 x 0.34 m; colours Blue, yellow band / Mint, violet band / Yellow, navy band / Galvanised
- Sandbag rest `rgRest`: 0.5 x 0.5 x 0.15 m; colours Coral and cream, Violet and lime, Navy and orange, Canvas and leather
- Gun cleaning kit `rgKit`: 0.5 x 0.5 x 0.12 m; colours Red cloth, sky tin / Lime cloth, navy tin / Blue cloth, orange tin / Olive cloth, grey tin
- Gun case `rgCase`: 1.5 x 0.5 x 0.14 m; colours Red, grey foam / Yellow, navy foam / Violet, mint foam / Black, charcoal foam
- Gun rack `rgRack`: 1.5 x 0.5 x 1.12 m; colours Cherry, blue felt / Mint paint, pink felt / Ebony, gold felt / Grey boards, green felt
- Range sign `rgSign`: 0.5 x 0.5 x 1.82 m; on the wall; more looks Glasses, Blank; colours Blue and white, Orange and navy, Violet and lime, Faded green
- Ear defenders `rgEars`: 0.5 x 0.5 x 0.18 m; colours Lime and violet, Sky and cream, Yellow and black, Olive and rust
- Shooting glasses `rgGlasses`: 0.5 x 0.5 x 0.05 m; colours Rose, white frame / Ice, violet frame / Green, orange frame / Smoke, black frame

## Objects: Town square

- Octagonal fountain `tsFountain`: 3 x 3 x 2.3 m; colours Rose stone and cobalt, Mint stone and tangerine, Lilac stone and lime, Blue slate and jade
- Twin-arm street lamp `tsTwinLamp`: 1.5 x 0.5 x 3.25 m; colours Red lacquer and mint, Violet and orange, Green copper and pink, Black iron and silver
- Low iron railing `tsRailing`: 2 x 0.5 x 1.02 m; colours Red lacquer and mint, Violet and orange, Green copper and pink, Black iron and silver
- Stone bench `tsBench`: 2 x 0.5 x 0.47 m; colours Rose stone and cobalt, Mint stone and tangerine, Lilac stone and lime, Blue slate and jade
- Flower planter `tsPlanter`: 1.5 x 1 x 0.95 m; colours Coral stone, blue flowers / Teal stone, orange flowers / Butter stone, violet flowers / Slate, white flowers
- Stone steps `tsSteps`: 2 x 1 x 0.55 m; colours Rose stone and cobalt, Mint stone and tangerine, Lilac stone and lime, Blue slate and jade
- Standing column `tsColumn`: 1 x 1 x 3 m; colours Rose marble, teal ivy / Jade, scarlet ivy / Violet stone, gold ivy / Ash grey, dry ivy

## Objects: Bunker

- Glass tube `bkTube`: 1.5 x 1.5 x 2.2 m; colours Tangerine, Ice and pink, Cherry, Ink and lime
- Lit floor panel `bkFloorLight`: 1 x 1 x 0.08 m; colours Gold and violet, White and orange, Pink and teal, Navy and yellow
- Round floor hatch `bkHatch`: 1.5 x 1.5 x 0.3 m; colours Grape and lime, Orange and blue, Rose and mint, Bare steel
- Steel bunk `bkBunk`: 1 x 2 x 1.8 m; colours Plum and gold, Red and sky, Lemon and navy, White and mint
- Locker row `bkLockers`: 1.5 x 0.5 x 1.95 m; colours Mint and coral, Orange and plum, Pink and cyan, Putty and red
- Railway track `bkTrack`: 2 x 2 x 0.3 m; colours Red desert, Painted sleepers, Rusted rails, Grape and pink
- Buffer stop `bkBuffer`: 2 x 1.5 x 1.24 m; colours Yellow and black, Blue and white, Lime and violet, Pink and teal
- Signal post `bkSignal`: 1 x 1 x 2.88 m; colours Yellow and blue, Teal and pink, Violet and lime, Red and cream

## Objects: Street

- Street lamp `sfLampTall`: 0.5 x 0.5 x 6.27 m; colours Grape, mint head / Cherry, cream head / Galvanised
- Lantern post `sfLampPost`: 0.5 x 0.5 x 3.8 m; colours Emerald, gold band / Navy, red band / Hot pink, teal band / Old iron
- Park lamp `sfLampHook`: 0.5 x 0.5 x 3.4 m; colours Sky blue, white bell / Lemon, orange bell / Plum, pink bell / Slate grey
- Street-name post `sfSignBlade`: 0.5 x 0.5 x 2.95 m; colours Blue, white / Brown, cream (the old town) / Black, yellow / Faded green
- Road sign `sfSignPost`: 1 x 0.5 x 2.35 m; more looks Square, arrow, Triangle; colours Grape and teal / Orange and navy / Pink and lime, black marks / Sun-faded
- Slatted bin `sfBinSlat`: 0.5 x 0.5 x 0.9 m; colours Orange, black rim / Purple, lime rim / Sky blue, white rim / Black iron
- Square bin `sfBinSquare`: 1 x 1 x 1 m; colours Red, dark ribs / Teal, white ribs / Yellow, black ribs / Park green
- Bin bags `sfBinBags`: 1 x 1 x 0.6 m; colours Blue bags, White and black, Pink and green, Grey
- Bus stop `sfBusStop`: 3.5 x 1.5 x 2.5 m; more looks Other poster; colours Lime fascia, white roof / Pink frame, teal fascia / Yellow frame, blue fascia / Plain grey
- Street bench `sfBench`: 2 x 1 x 0.86 m; colours Red slats, teal frame / Yellow slats, navy frame / White slats, pink frame / Weathered wood, black frame
- Fire hydrant `sfHydrant`: 0.5 x 0.5 x 0.8 m; colours Yellow / Orange / Lime, white bonnet / Faded red
- Bollard `sfBollard`: 0.5 x 0.5 x 1.03 m; colours Teal, white band / Red, white band / Purple, lime band / Bare steel
- Stone bollard `sfBollardStone`: 0.5 x 0.5 x 0.46 m; colours Sandstone, Pink granite, Painted blue, Dark stone
- Traffic cone `sfCone`: 0.5 x 0.5 x 0.72 m; breaks; colours Lime, white bands / Hot pink, black bands / Blue, yellow bands / Faded orange
- Parking meter `sfMeter`: 0.5 x 0.5 x 1.44 m; colours Red head, Blue head, Chrome head, Grey
- Traffic light `sfTrafficLight`: 1 x 1 x 5.61 m; colours Black pole, black heads / Green pole, yellow heads / White pole, teal heads / Galvanised
- Utility pole `sfUtilityPole`: 0.5 x 0.5 x 8.66 m; colours Weathered grey, Dark tar, Painted blue, Sun-bleached
- Post box `sfPostBox`: 0.5 x 0.5 x 1.42 m; more looks Box on a post; colours Blue / Bottle green / Yellow, black / Faded red
- Barricade `sfBarricade`: 2 x 1 x 1.24 m; breaks; colours Red and white, Yellow and black, Blue and white, Worn orange
- Road sign (stop, warning, direction) `sfSignRoad`: 1 x 0.5 x 2.52 m; more looks Diamond warning, Direction board; colours Blue, white / Purple, cream / Teal, black post / Faded

## Objects: Road signs

- Road sign: North America, rules `rsNaRules`: 0.5 x 0.5 x 2.9 m; more looks Stop (French Canada), Stop (Mexico), Yield, Yield (Canada), Yield (Mexico), All way (under a stop), Do not enter, Wrong way, Speed limit 15, Speed limit 20, Speed limit 25, Speed limit 30, Speed limit 35, Speed limit 40, Speed limit 45, Speed limit 50, Speed limit 55, Speed limit 60, Speed limit 65, Speed limit 70, Speed limit 75, Speed limit 80, Maximum 30 (Canada), Maximum 40 (Canada), Maximum 50 (Canada), Maximum 60 (Canada), Maximum 70 (Canada), Maximum 80 (Canada), Maximum 90 (Canada), Maximum 100 (Canada), Maximum 110 (Canada), Speed 20 (Mexico), Speed 30 (Mexico), Speed 40 (Mexico), Speed 60 (Mexico), Speed 80 (Mexico), Speed 100 (Mexico), Speed 110 (Mexico), School speed limit 20, No turn to the right, No turn to the left, No U-turn, No straight on, No trucks, No bicycles, No pedestrians, No parking, No parking, any time, Tow-away zone, Disabled parking, Do not pass, Pass with care, Slower traffic keep right, Keep right, Keep left, Lane: straight only, Lane: right only, Lane: left only, Lane: straight or right, Lane: straight or left, Centre lane: left turns only, One way right, One way left, Roundabout this way, No turn on red, Stop here on red, Road closed, Local traffic only, Weight limit 10 tons, Carpool lane, Bike lane, Divided highway crossing, Railroad crossing; breaks; colours White post / Teal post, plum back / Rusty post
- Road sign: North America, warning `rsNaWarning`: 0.5 x 0.5 x 2.9 m; more looks Turn left, Curve right, Curve left, Reverse turn right, Reverse turn left, Reverse curve right, Reverse curve left, Winding road right, Winding road left, Hairpin right, Hairpin left, Crossroad, Side road right, Side road left, T junction, Y junction, Roundabout, Stop ahead, Yield ahead, Signal ahead, Merge from the right, Merge from the left, Added lane on the right, Added lane on the left, Lane ends, right, Lane ends, left, Road narrows, Narrow bridge, One lane bridge, Divided highway begins, Divided highway ends, Two-way traffic, Steep hill, Bump, Dip, Pavement ends, Soft shoulder, Slippery when wet, Falling rocks, Dead end, No outlet, Low clearance, Pedestrians, Bicycles, Playground, Deer, Cattle, Horse riders, Farm tractors, Trucks crossing, Drawbridge, Crosswinds, School, Railroad crossing ahead, No passing zone, Large arrow right, Large arrow left, Large arrow both ways, Chevron right, Chevron left, Object marker, pass on its right, Object marker, pass on its left, Object marker, pass either side; breaks; colours White post / Teal post, plum back / Rusty post
- Road sign: North America, road work `rsNaWork`: 0.5 x 0.5 x 2.9 m; more looks Flagger ahead, Road work ahead, Detour ahead, Road closed ahead, Right lane closed, Left lane closed, One lane road ahead, Uneven lanes, Loose gravel, Be prepared to stop, Lanes shift right, Lanes shift left, Detour right, Detour left, End road work; breaks; colours White post / Teal post, plum back / Rusty post
- Road sign: North America, routes and services `rsNaGuide`: 0.5 x 0.5 x 2.9 m; more looks Gas, Electric charging, Food, Lodging, Phone, Information, Airport, Train station, Bus station, Parking, Bike route, Camping, Picnic area, Hiking, Interstate 7, Interstate 42, Interstate 95, US route 9, US route 66, US route 101, State route 3, State route 28, State route 140; breaks; colours White post / Teal post, plum back / Rusty post
- Road sign: North America, big board `rsNaBoard`: 1.5 x 0.5 x 3.2 m; more looks Exit only lane, Exit in one mile, Two places, arrows, Distances, Street name over a crossing, Rest area, Services at the next exit, Scenic overlook, Welcome, Toll plaza ahead, Weigh station; breaks; colours White post / Teal post, plum back / Rusty post
- Road sign: Europe, warning `rsEuWarning`: 0.5 x 0.5 x 2.9 m; more looks Bend to the right, Bend to the left, Double bend, first to the right, Double bend, first to the left, Steep hill down 10%, Steep hill up 12%, Road narrows, Road narrows on the right, Road narrows on the left, Uneven road, Speed hump, Dip, Slippery road, Loose stones, Falling rocks, Pedestrian crossing ahead, Pedestrians, Children, Cyclists, Farm animals, Wild animals, Horse riders, Farm vehicles, Road works, Traffic lights, Two-way traffic, Queues, Crossroads, Crossroads, you go first, Side road, you go first, on the right, Side road, you go first, on the left, Roundabout, Level crossing with a gate, Level crossing, no gate, Trams, Low aircraft, Side wind, Snow or ice, Quayside or river bank, Opening bridge, Tunnel, Level crossing (cross), Level crossing in 240 m, Level crossing in 160 m, Level crossing in 80 m, Sharp bend right, Sharp bend left; breaks; colours White post / Teal post, plum back / Rusty post
- Road sign: Europe, warning on yellow `rsEuWarningYellow`: 0.5 x 0.5 x 2.9 m; more looks Bend to the right, Bend to the left, Double bend, first to the right, Double bend, first to the left, Steep hill down 10%, Steep hill up 12%, Road narrows, Road narrows on the right, Road narrows on the left, Uneven road, Speed hump, Dip, Slippery road, Loose stones, Falling rocks, Pedestrian crossing ahead, Pedestrians, Children, Cyclists, Farm animals, Wild animals, Horse riders, Farm vehicles, Road works, Traffic lights, Two-way traffic, Queues, Crossroads, Crossroads, you go first, Side road, you go first, on the right, Side road, you go first, on the left, Roundabout, Level crossing with a gate, Level crossing, no gate, Trams, Low aircraft, Side wind, Snow or ice, Quayside or river bank, Opening bridge, Tunnel, Level crossing (cross), Level crossing in 240 m, Level crossing in 160 m, Level crossing in 80 m, Sharp bend right, Sharp bend left; breaks; colours White post / Teal post, plum back / Rusty post
- Road sign: Europe, rules `rsEuRules`: 0.5 x 0.5 x 2.9 m; more looks Give way, Priority road, End of priority road, Give way to oncoming traffic, No entry, Closed to all vehicles, No motor vehicles, No cars, No motorcycles, No lorries, No buses, No tractors, No trailers, No bicycles, No pedestrians, No horse riders, No dangerous goods, No wider than 2.3 m, No higher than 3.5 m, No longer than 10 m, No heavier than 5.5 t, No axle heavier than 8 t, Keep 70 m apart, No turn to the right, No turn to the left, No U-turn, No overtaking, No overtaking by lorries, Speed limit 10, Speed limit 20, Speed limit 30, Speed limit 40, Speed limit 50, Speed limit 60, Speed limit 70, Speed limit 80, Speed limit 90, Speed limit 100, Speed limit 110, Speed limit 120, Speed limit 130, No horn, Stop: customs, No parking, No stopping, End of speed limit 50, End of no overtaking, End of all limits, Zone 30, End of zone 30, No parking zone; breaks; colours White post / Teal post, plum back / Rusty post
- Road sign: Europe, must do `rsEuMust`: 0.5 x 0.5 x 2.9 m; more looks Turn right, Turn left, Turn here, to the right, Turn here, to the left, Straight on or right, Straight on or left, Left or right, Keep right, Keep left, Pass either side, Roundabout, Cycle path, Footpath, Horse riders, Shared by walkers and cyclists, Walkers and cyclists apart, Buses only, At least 30, End of at least 30, Snow chains; breaks; colours White post / Teal post, plum back / Rusty post
- Road sign: Europe, information `rsEuInfo`: 0.5 x 0.5 x 2.9 m; more looks One way, One way, to the right, One way, to the left, Dead end, Pedestrian crossing, Motorway, End: motorway, Motorway (green countries), End: motorway (green countries), Motor vehicles only, Living street, Town, Town (yellow board), End: motor vehicles only, End: living street, End of a town, End of a town (yellow board), Tunnel, Parking, Disabled parking, Park and ride, Bus stop, Bus or tram stop (H), Tram stop, Taxi rank, Hospital, First aid, Breakdown service, Telephone, Filling station, Electric charging, Hotel, Restaurant, Cafe, Picnic place, Camp site, Toilets, Information; breaks; colours White post / Teal post, plum back / Rusty post
- Road sign: Europe, direction board `rsEuBoard`: 1.5 x 0.5 x 3 m; more looks Direction, blue, left, Direction, green, right, Direction, green, left, Direction, yellow, right, Direction, yellow, left, Direction, white, right, Direction, white, left, Direction, brown, sights, right, Direction, brown, sights, left, Direction, detour, right, Direction, detour, left, Junction ahead, blue, Exit, blue, Junction ahead, green, Exit, green, Junction ahead, yellow, Exit, yellow, Junction ahead, white, Exit, white, Roundabout ahead, Distances, One lane ends, Services in 2 km; breaks; colours White post / Teal post, plum back / Rusty post
- Road sign: Japan, rules `rsJpRules`: 0.5 x 0.5 x 2.7 m; more looks Stop (with STOP), Go slowly, Closed to everyone, Closed to vehicles, No entry, No cars, No large trucks, No large buses, No motorcycles, No bicycles, No pedestrians, No crossing on foot, No dangerous goods, Only straight on, Only right, Only left, Only straight on or right, Only straight on or left, Only left or right, Pass on the left, No turning across the road, No U-turn, No overtaking over the centre, No parking, No parking or stopping, No parking 8 to 20, Speed limit 20, Speed limit 30, Speed limit 40, Speed limit 50, Speed limit 60, Speed limit 70, Speed limit 80, Speed limit 100, Speed limit 110, Speed limit 120, At least 50, No heavier than 5.5 t, No higher than 3.3 m, No wider than 2.2 m, Cars only, Bicycles only, Pedestrians only, Bicycles and pedestrians, Go round this way, Sound your horn, One way right, One way left; breaks; colours White post / Teal post, plum back / Rusty post
- Road sign: Japan, warning `rsJpWarning`: 0.5 x 0.5 x 2.7 m; more looks Side road right, Side road left, T junction, Y junction, Roundabout, Curve right, Curve left, Sharp turn right, Sharp turn left, Two curves, first to the right, Two curves, first to the left, Two sharp turns, first to the right, Two sharp turns, first to the left, Winding road, first to the right, Winding road, first to the left, Level crossing (train), Level crossing (steam engine), School or nursery, Traffic lights, Slippery, Falling rocks, Bumpy road, Traffic joins, Fewer lanes, Road narrows, Two-way traffic, Steep hill up 10%, Steep hill down 10%, Road works, Side wind, Animals (deer), Animals (raccoon dog), Danger, Sharp bend right, Sharp bend left; breaks; colours White post / Teal post, plum back / Rusty post
- Road sign: Japan, guide `rsJpGuide`: 0.5 x 0.5 x 2.7 m; more looks School crossing, Bicycle crossing, Parking, Stopping allowed, Priority road, Bus lane, Lanes by direction, National route 1, National route 16, National route 246, Prefecture route 5, Prefecture route 38, Prefecture route 317, Expressway, Emergency telephone, Emergency bay, Service area, Tunnel, No way through, Bus stop, Station, Electric charging; breaks; colours White post / Teal post, plum back / Rusty post
- Road sign: Japan, big board `rsJpBoard`: 1.5 x 0.5 x 3.2 m; more looks Expressway junction ahead, Distances, Expressway entrance, Exit, Toll gate, Sights (brown), Detour right, Detour left; breaks; colours White post / Teal post, plum back / Rusty post

## Objects: Track

- Tyre wall `tkTyreWall`: 2 x 1 x 0.66 m; breaks; colours Blue and white tops, Lime and pink tops, Yellow and black tops, Bare rubber
- Concrete safety wall `tkJersey`: 2 x 1 x 0.82 m; colours Red band, Blue band, Painted teal, Raw concrete
- Chevron board (right) `tkChevronR`: 1 x 0.5 x 1.74 m; breaks; colours Red, white chevrons / Blue, white chevrons / Hot pink, black / Faded yellow
- Chevron board (left) `tkChevronL`: 1 x 0.5 x 1.74 m; breaks; colours Red, white chevrons / Blue, white chevrons / Hot pink, black / Faded yellow
- Marker post `tkMarkerPost`: 0.5 x 0.5 x 1.08 m; breaks; colours Orange reflector / Black, white band / Yellow, black band / Weathered
- Explosive barrel `tkBarrel`: 1 x 1 x 0.91 m; breaks; colours Yellow, black band / Toxic green / Blue, white band / Rusty
- Wooden crate `tkCrate`: 1 x 1 x 0.9 m; breaks; colours Painted green, Pale pine, Barn red, Old and grey

## Objects: Arena

- Big tyre wall `arTyres`: 3.5 x 1.5 x 0.84 m; breaks; colours Teal and cream, Pink and mint, Yellow and black, Unpainted
- Big tyre `arTyre`: 1.5 x 1.5 x 0.42 m; breaks; colours Painted red, Painted teal, Painted pink, Painted yellow
- Concrete block wall `arBlocks`: 2.5 x 1 x 1.18 m; colours Teal and cream, Pink and mint, Yellow and black, Unpainted
- Arena gate arch `arArch`: 6 x 0.5 x 5.89 m; colours Teal posts, Pink and mint, Yellow and black, Old and grey
- Floodlight tower `arTower`: 2 x 2 x 12.58 m; colours Teal, Pink, White and red, Rusty
- Four-way ramp `arRamp`: 10 x 10 x 1.31 m; colours Teal boards, Pink boards, Dark boards, Bare old boards

## Objects: Fence

- Picket fence `fcPicket`: 2.5 x 0.5 x 1.03 m; states intact, leaning, broken, flat, leaningFront, flatFront; breaks; colours Mint pickets, white posts / Sky blue pickets, navy posts / Bare pine
- Farm fence `fcFarm`: 3 x 0.5 x 1.24 m; states intact, leaning, broken, flat, leaningFront, flatFront; breaks; colours Painted white / Barn red, white posts / Black stain / Silvered old wood
- Steel bar fence `fcMetal`: 2.5 x 0.5 x 1.57 m; states intact, leaning, broken, flat, leaningFront, flatFront; breaks; colours Racing green, gold tips / Teal, white tips / White, silver tips / Galvanised
- Steel double gate `fcMetalGate`: 3.5 x 0.5 x 1.82 m; states intact, open, leaning, broken, flat, leaningFront, flatFront; breaks; colours Racing green, gold tips / Teal, white tips / White, silver tips / Galvanised
- Chain-link fence `fcChain`: 3 x 0.5 x 2.06 m; states intact, leaning, broken, flat, leaningFront, flatFront; breaks; colours Blue coated, Green coated, Black coated, Rusted
- Chain-link double gate `fcChainGate`: 3.5 x 0.5 x 2.06 m; states intact, open, leaning, broken, flat, leaningFront, flatFront; breaks; colours Blue coated, Green coated, Black coated, Rusted
- Picket fence section (loose) `fcPicketSection`: 1 x 0.5 x 0.98 m; breaks; colours Mint pickets, white posts / Sky blue pickets, navy posts / Bare pine
- Picket fence post `fcPicketPost`: 0.5 x 0.5 x 1.03 m; breaks; colours Mint pickets, white posts / Sky blue pickets, navy posts / Bare pine
- Farm rail (loose) `fcFarmRail`: 1 x 0.5 x 0.14 m; breaks; colours Painted white / Barn red, white posts / Black stain / Silvered old wood
- Farm fence post `fcFarmPost`: 0.5 x 0.5 x 1.24 m; breaks; colours Painted white / Barn red, white posts / Black stain / Silvered old wood
- Bar fence section (loose) `fcMetalSection`: 1 x 0.5 x 1.5 m; breaks; colours Racing green, gold tips / Teal, white tips / White, silver tips / Galvanised
- Bar fence post `fcMetalPost`: 0.5 x 0.5 x 1.57 m; breaks; colours Racing green, gold tips / Teal, white tips / White, silver tips / Galvanised
- Gate leaf (loose) `fcGateLeaf`: 1.5 x 0.5 x 1.6 m; breaks; colours Racing green, gold tips / Teal, white tips / White, silver tips / Galvanised
- Chain-link section (loose) `fcChainSection`: 1 x 0.5 x 1.95 m; breaks; colours Blue coated, Green coated, Black coated, Rusted
- Chain-link post `fcChainPost`: 0.5 x 0.5 x 2.06 m; breaks; colours Blue coated, Green coated, Black coated, Rusted
- Chain-link gate leaf (loose) `fcChainLeaf`: 1.5 x 0.5 x 1.9 m; breaks; colours Blue coated, Green coated, Black coated, Rusted
- Gate post `fcGatePost`: 0.5 x 0.5 x 1.82 m; breaks; colours Racing green, gold tips / Teal, white tips / White, silver tips / Galvanised

## Objects: Stunts

- Plank ramp `rpPlank`: 2 x 5 x 0.92 m; states intact, cracked, broken; breaks; colours Pine, Painted blue, Painted red, Weathered
- Dirt kicker `rpDirt`: 4.5 x 5 x 1.02 m; (world)
- Steel loading ramp `rpSteel`: 2.5 x 3 x 0.9 m; states intact, bent; breaks; colours Orange frame, Red frame, Blue frame, Rusted
- Half-built road end `rpRoadEnd`: 6 x 7.5 x 1.7 m; (world)

## Objects: Roadblock

- Road-works barrier `cbBarrier`: 2 x 1 x 1.24 m; states intact, damaged, broken; breaks; colours Red and white, Yellow and black, Blue and white, Orange and white
- Builder's hoarding `cbHoarding`: 2.5 x 0.5 x 2.2 m; states intact, damaged, broken; breaks; colours Teal, pink band / White, red band / Bare plywood
- Stacked crates `cbCrates`: 3.5 x 3.5 x 1.17 m; states intact, damaged, broken; breaks; colours Red painted, Army green, Blue painted, Bare pine
- Ramp plank (loose) `rpPlankBoard`: 0.5 x 0.5 x 0.6 m; breaks; (world)
- Ramp trestle (loose) `rpTrestle`: 2 x 0.5 x 0.76 m; breaks; (world)
- Ramp trestle, low (loose) `rpTrestleLow`: 2 x 0.5 x 0.34 m; breaks; (world)
- Barrier board (loose) `cbBarrierBoard`: 2 x 0.5 x 0.2 m; breaks; colours Red and white, Yellow and black, Blue and white, Orange and white
- Barrier leg (loose) `cbBarrierLeg`: 0.5 x 0.5 x 1 m; breaks; (world)
- Barrier lamp (loose) `cbBarrierLamp`: 0.5 x 0.5 x 0.22 m; breaks; (world)
- Hoarding strip (loose) `cbHoardingStrip`: 1 x 0.5 x 1 m; breaks; colours Teal, pink band / White, red band / Bare plywood
- Hoarding strip, top (loose) `cbHoardingStripTop`: 1 x 0.5 x 1.05 m; breaks; (world)
- Hoarding rail (loose) `cbHoardingRail`: 2.5 x 0.5 x 0.07 m; breaks; (world)
- Hoarding post (loose) `cbHoardingPost`: 0.5 x 0.5 x 2.2 m; breaks; (world)
- Crate (loose) `cbCrate`: 1 x 0.5 x 0.58 m; breaks; colours Red painted, Army green, Blue painted, Bare pine

## Objects: Garage tools

- Rolling tool chest `gtChest`: 1.5 x 1 x 1.02 m; colours Hot pink, black face / Teal, lemon face / Grape, gold handles / Gunmetal
- Top chest `gtTopBox`: 1.5 x 0.5 x 0.49 m; colours Hot pink, black face / Teal, lemon face / Grape, gold handles / Gunmetal
- Hand tool box `gtToolBox`: 1 x 0.5 x 0.37 m; colours Hot pink, black face / Teal, lemon face / Grape, gold handles / Gunmetal
- Pegboard with tools `gtPegboard`: 2 x 0.5 x 2.1 m; on the wall; colours Lime, white trim / Coral, teal trim / Black, red trim / Bare hardboard
- Workbench with vise `gtBench`: 2 x 1 x 1.07 m; colours Red frame, grey vise / Mint, tangerine vise / Black, yellow vise
- Socket set case `gtSocketCase`: 0.5 x 0.5 x 0.13 m; colours Red case / Blue case, gold sockets / Yellow case
- Combination wrench `gtWrench`: 0.5 x 0.5 x 0.01 m; colours Gold plated, Black oxide, Blue anodised
- Ratchet `gtRatchet`: 0.5 x 0.5 x 0.03 m; colours Gold plated, Black oxide, Blue anodised
- Screwdriver `gtScrewdriver`: 0.5 x 0.5 x 0.04 m; colours Lime grip, gold / Pink grip / Teal grip, black oxide
- Claw hammer `gtHammer`: 0.5 x 0.5 x 0.03 m; colours Pink grip / Lime grip, black head / Orange grip
- Pliers `gtPliers`: 0.5 x 0.5 x 0.03 m; colours Lime grip, gold / Pink grip / Teal grip, black oxide
- Floor jack `gtFloorJack`: 0.5 x 1.5 x 0.79 m; colours Blue / Lime, black handle / Purple, pink grip / Black, chrome
- Jack stand `gtJackStand`: 0.5 x 0.5 x 0.58 m; colours Yellow, Teal, Orange
- Creeper `gtCreeper`: 0.5 x 1 x 0.15 m; colours Red, black pad / Teal, pink pad / Black, lime pad
- Wheel chock `gtChock`: 0.5 x 0.5 x 0.15 m; colours Orange, Black rubber, Pink
- Two-post lift `gtLift`: 4 x 2.5 x 3.56 m; colours Blue, yellow arms / Teal, pink arms / Black, lime arms / Shop grey
- Air compressor `gtCompressor`: 1 x 0.5 x 0.66 m; colours Red / Orange, black / Mint, gold
- Oil drain `gtOilDrain`: 1 x 1 x 1.41 m; colours Red, black bowl / Blue, red bowl / Lime, grape bowl
- Engine hoist `gtHoist`: 1.5 x 2 x 2.06 m; colours Yellow / Blue / Pink, gold / Black
- Tyre changer `gtTyreChanger`: 1.5 x 1.5 x 1.95 m; colours Blue / Teal, lemon top / Grey, orange top

## Objects: Beach

- Beach umbrella `bcUmbrella`: 0.5 x 0.5 x 2.35 m; colours Mint and grape, Lemon and sky, Tangerine and navy, Sun-bleached
- Straw umbrella `bcUmbrellaStraw`: 0.5 x 0.5 x 2.55 m; colours Tiki pink, Lime straw, Night market, Weathered
- Deck chair `bcDeckChair`: 1 x 1.5 x 0.95 m; colours Coral and cream, Lime and grape, Aqua and hot pink, Plain canvas
- Sun lounger `bcSunbed`: 1 x 2 x 0.96 m; colours Flamingo, Citrus, Vapor, Teak and linen
- Beach towel `bcTowel`: 1 x 2 x 0.15 m; colours Popsicle, Ocean bands, Neon, Hotel white
- Beach blanket `bcBlanket`: 2 x 2 x 0.01 m; colours Picnic red, Sky gingham, Melon, Oatmeal
- Longboard `bcSurfLong`: 1 x 1 x 2.44 m; colours Sunburst, Grape soda, Mint chip, Vintage cream
- Shortboard `bcSurfShort`: 1 x 1 x 1.57 m; colours Sunburst, Grape soda, Mint chip, Vintage cream
- Life ring post `bcLifeRingPost`: 1 x 0.5 x 1.59 m; colours Rescue orange, Pink and teal, Lemon and sky, Harbour
- Life ring `bcLifeRing`: 1 x 1 x 0.13 m; colours Rescue orange, Pink and teal, Lemon and sky, Harbour
- Volleyball net `bcVolleyNet`: 7.5 x 1 x 2.5 m; colours Sunset, Lime, Candy, Club navy
- Sandcastle `bcSandcastle`: 1 x 1 x 0.47 m; colours Pink sand, toys / White sand, toys / Wet sand, toys / Golden sand
- Sand fort `bcSandFort`: 1.5 x 1.5 x 0.75 m; colours Pink sand, White sand, Wet sand, Golden sand
- Starfish `bcStarfish`: 0.5 x 0.5 x 0.04 m; colours Violet, Electric blue, Candy pink, Sun-dried
- Shells `bcShells`: 0.5 x 0.5 x 0.09 m; colours Pearl and lilac, Sunset, Lagoon, Beachcombed
- Coconuts `bcCoconuts`: 1 x 1 x 0.23 m; colours Young green, Golden, Candy-painted, Dry husk
- Lifeguard tower `bcLifeguard`: 3 x 6.5 x 3.81 m; colours Grape and lime, Sunshine, Classic white and red
- Jetty `bcJetty`: 2 x 4 x 1.25 m; colours Driftwood and coral, Painted sky, Sunset stain, Tarred
- Jetty end `bcJettyEnd`: 2 x 3 x 1.25 m; colours Driftwood and coral, Painted sky, Sunset stain, Tarred
- Rowboat `bcRowboat`: 1.5 x 3.5 x 0.68 m; colours Mint and tangerine, Grape and lemon, Sky and hot pink, Fisherman blue

## Objects: Winter

- Snowman `wnSnowman`: 1 x 1 x 1.65 m; colours Lime and grape, Classic red
- Big snowman `wnSnowmanBig`: 1.5 x 1 x 1.75 m; colours Hot pink, Aqua, Safety orange, Plain
- Little snowman `wnSnowKid`: 0.5 x 0.5 x 0.76 m; colours Lemon, Grape, Red pail
- Snowdrift `wnDrift`: 2 x 1.5 x 0.65 m
- Snow bank `wnDriftBank`: 5 x 1.5 x 1 m
- Firewood stack `wnFirewood`: 2 x 1 x 1.45 m; colours Teal and orange, Grape and lime, Barn red
- Log pile `wnLogPile`: 2 x 3.5 x 1.23 m
- Ski rack `wnSkiRack`: 2 x 1 x 1.75 m; colours Neon, Ice, Retro
- Sled `wnSled`: 0.5 x 1.5 x 0.25 m; colours Electric blue, Hot pink, Plain wood
- String lights `wnStringLights`: 5 x 0.5 x 2.72 m; colours White posts, Pink posts, Pine green
- Stove pipe `wnStovePipe`: 0.5 x 0.5 x 5.4 m; colours Red, Teal, Rusty

## Objects: Forest

- Tall cedar `ntfCedar`: 1 x 1 x 13 m; more looks Photo; colours Blue cedar, Gold cedar, Plum dusk, Frosted mint
- Cedar stand (three) `ntfCedarStand`: 4 x 3 x 14 m; more looks Photo; colours Blue cedar, Gold cedar, Plum dusk, Frosted mint
- Great cedar with its rope `ntfCedarGiant`: 3 x 3 x 18 m; more looks Photo; colours Blue cedar, red rope / Gold cedar, white rope / Plum dusk, gold rope / Frosted mint, coral rope
- Slender tree `ntfTreeThin`: 0.5 x 0.5 x 7.3 m; more looks Photo; colours Ember fall, Blossom, Ginkgo gold, Jacaranda
- Fallen log `ntfLog`: 4 x 1 x 0.72 m; more looks Photo; breaks; colours Birch, Redwood, Charred
- Sitting log `ntfLogSeat`: 2 x 0.5 x 0.52 m; more looks Photo; colours Birch, Redwood, Charred
- Mossy stump `ntfStump`: 1.5 x 1.5 x 0.56 m; more looks Photo; colours Birch, Redwood, Charred
- Rope fence `frRopeFence`: 2 x 0.5 x 1.02 m; breaks; colours Red posts, white rope / Teal posts, gold rope / Silvered wood
- Wayside shrine `frShrine`: 3 x 2 x 1.95 m; colours Teal, gold roof / Indigo, cream roof / Sunflower, plum roof / Weathered
- Cedar wall `ntfCedarWall`: 8 x 5 x 16.3 m; more looks Photo; colours Blue cedar, Gold cedar, Plum dusk, Frosted mint
- Cedar grove `ntfCedarGrove`: 6 x 6 x 15.4 m; more looks Photo; colours Blue cedar, Gold cedar, Plum dusk, Frosted mint
- Cut rock face `ntfRockFace`: 8 x 2 x 4.7 m; more looks Photo; colours Sandstone, Blue slate, Red canyon, Chalk
- Cut rock face, short `ntfRockFaceShort`: 4 x 2 x 4.7 m; more looks Photo; colours Sandstone, Blue slate, Red canyon, Chalk
- Undergrowth strip `ntfVerge`: 8 x 1 x 0.75 m; more looks Photo; colours Gold bracken, blue flowers / Teal fern, yellow flowers / Lilac heather, white flowers
- Tunnel mouth `rdTunnelMouth`: 11 x 2 x 8.7 m; colours Coral band / Teal band / Mint portal, plum band
- Tunnel section `rdTunnelBore`: 11 x 8 x 14.3 m; (world)
- Dark pine, tall `ntdPineTall`: 1.5 x 1.5 x 14 m; more looks Photo; (world)
- Dark pine, broad `ntdPineBroad`: 1.5 x 1.5 x 10 m; more looks Photo; (world)
- Dark pine, leaning `ntdPineLean`: 1.5 x 1.5 x 12 m; more looks Photo; (world)
- Dark pine, young `ntdPineYoung`: 1 x 1 x 3 m; more looks Photo; colours Dying, rust / Ashen green / Wine red
- Dead tree, claw `ntdDeadClaw`: 1 x 1 x 6 m; more looks Photo; (world)
- Dead tree, forked `ntdDeadForked`: 1 x 1 x 7 m; more looks Photo; (world)
- Dead tree, leaning `ntdDeadLean`: 1 x 1 x 5.3 m; more looks Photo; (world)
- Grass, knee high `ntdGrassKnee`: 4 x 4 x 0.55 m; (world)
- Grass, knee high, another `ntdGrassKnee2`: 4 x 4 x 0.55 m; (world)
- Grass, waist high `ntdGrassDeep`: 4 x 4 x 1 m; (world)
- Grass, waist high, another `ntdGrassDeep2`: 4 x 4 x 1 m; (world)
- Grass, head high `ntdGrassHead`: 4 x 4 x 2 m; (world)
- Grass, head high, another `ntdGrassHead2`: 4 x 4 x 2 m; (world)
- Cattails, a clump `ntdCattails`: 1.5 x 1.5 x 2.3 m; (world)
- Reeds, a tall clump `ntdReedClump`: 2 x 2 x 2.7 m; (world)
- Cattails, 4 m of bank `ntdCattailBank`: 4 x 1 x 2.1 m; (world)
- Wall of dark pines `ntdPineWall`: 8 x 5 x 18.8 m; more looks Photo; (world)
- Earth bank `ntdEarthBank`: 8 x 2 x 1.8 m; more looks Photo; (world)

## Objects: Industrial

- Tank on legs `inTank`: 3.5 x 3.5 x 6.34 m; colours Coral, navy frame / Mint, plum frame / Lemon, teal frame / Galvanised
- Pipe run `inPipeRun`: 4 x 1 x 0.95 m; colours Aqua and pink, Lime and grape, Cream and cobalt, Rusted
- Pipe bridge `inPipeBridge`: 12.5 x 1.5 x 5.7 m; colours Grape frame, mint pipes / Cherry frame, sky pipes / Galvanised
- Shipping container `inContainer`: 2.5 x 6.5 x 2.59 m; colours Teal, cream band / Lemon, cherry band / Cobalt, lemon band
- Yard floodlight `inYardLight`: 0.5 x 0.5 x 8.7 m; colours Teal, Cherry, White, Galvanised
- Gantry crane `inCrane`: 13.5 x 5 x 7.75 m; colours Safety yellow, black cab / Mint, pink trolley / Red oxide
- Loading dock `inDock`: 11 x 3.5 x 2.16 m; colours Teal edge / Cherry edge / Painted mint, pink edge
- Yard wall `inWall`: 4 x 0.5 x 2.7 m; colours Teal band / Cream, yellow band / Painted mint, navy band
- Concrete barrier `inBarrier`: 2 x 0.5 x 0.82 m; colours Yellow and black, Teal and white, Pink and cobalt, Bare concrete
- Factory chimney `inChimney`: 3 x 3 x 24.5 m; colours Brick, cream bands / Sky blue, white bands / Lemon, teal bands
- Wall duct `inDuct`: 1 x 0.5 x 5.82 m; colours Mustard flanges / Cream, coral flanges / Painted navy
- Switchgear cabinets `inCabinet`: 1.5 x 0.5 x 3.85 m; colours Cream, teal doors / Grey, plum doors / Green, ochre doors
- Wall lamp `inWallLamp`: 0.5 x 0.5 x 3.45 m; colours Cream, Red oxide, Mustard
- Scrap heap, big `spHeapBig`: 9 x 6 x 3.5 m; colours Grape, lime and pink / Cobalt, orange and cream / Rusted through
- Scrap heap `spHeap`: 4 x 4 x 2.2 m; colours Grape, lime and pink / Cobalt, orange and cream / Rusted through
- Piles of car panels `spPanels`: 3.5 x 1.5 x 1.15 m; colours Grape, lime and pink / Cobalt, orange and cream / Rusted through
- Stacks of old tyres `spTyres`: 2 x 1.5 x 2.3 m; colours Painted for the track: red and white / Turquoise, hot pink and lemon / Grape and lime on black / Dusty

## Dungeon workings

- **Workings**: Wall lever `dwWallLever`, Floor lever `dwFloorLever`, Pressure plate `dwPlate`, Crystal switch `dwCrystalSwitch`, Push block `dwPushBlock`, Push crate `dwPushCrate`, Portcullis `dwPortcullis`, Cell door `dwCellDoor`, Sliding stone door `dwStoneDoor`, Floor hatch `dwHatch`, Wall ladder `dwLadder`, Moving platform `dwPlatform`, Cracked wall `dwCrackedWall`, Spike floor `dwSpikes`, Swinging blade `dwBlade`, Dart slot `dwDartSlot`, Flame jet `dwFlameJet`, Crumbling tile `dwCrumbleTile`, Warp plate `dwWarpPlate`, Wall torch `dwTorch`, Brazier `dwBrazier`, Hanging cage `dwCage`, Chain winch `dwWinch`, Item altar `dwAltar`

## Road signs

- **Road sign: North America, rules (`rsNaRules`)**: Stop `stop` / Stop (French Canada) `stop_canada` / Stop (Mexico) `stop_mexico` / Yield `yield` / Yield (Canada) `yield_canada` / Yield (Mexico) `yield_mexico` / All way (under a stop) `all_way` / Do not enter `do_not_enter` / Wrong way `wrong_way` / Speed limit 15 `speed_15` / Speed limit 20 `speed_20` / Speed limit 25 `speed_25` / Speed limit 30 `speed_30` / Speed limit 35 `speed_35` / Speed limit 40 `speed_40` / Speed limit 45 `speed_45` / Speed limit 50 `speed_50` / Speed limit 55 `speed_55` / Speed limit 60 `speed_60` / Speed limit 65 `speed_65` / Speed limit 70 `speed_70` / Speed limit 75 `speed_75` / Speed limit 80 `speed_80` / Maximum 30 (Canada) `speed_canada_30` / Maximum 40 (Canada) `speed_canada_40` / Maximum 50 (Canada) `speed_canada_50` / Maximum 60 (Canada) `speed_canada_60` / Maximum 70 (Canada) `speed_canada_70` / Maximum 80 (Canada) `speed_canada_80` / Maximum 90 (Canada) `speed_canada_90` / Maximum 100 (Canada) `speed_canada_100` / Maximum 110 (Canada) `speed_canada_110` / Speed 20 (Mexico) `speed_mexico_20` / Speed 30 (Mexico) `speed_mexico_30` / Speed 40 (Mexico) `speed_mexico_40` / Speed 60 (Mexico) `speed_mexico_60` / Speed 80 (Mexico) `speed_mexico_80` / Speed 100 (Mexico) `speed_mexico_100` / Speed 110 (Mexico) `speed_mexico_110` / School speed limit 20 `speed_school` / No turn to the right `no_turn_right` / No turn to the left `no_turn_left` / No U-turn `no_u_turn` / No straight on `no_straight` / No trucks `no_trucks` / No bicycles `no_bicycles` / No pedestrians `no_pedestrians` / No parking `no_parking` / No parking, any time `no_parking_hours` / Tow-away zone `no_stopping` / Disabled parking `disabled_parking` / Do not pass `no_passing` / Pass with care `pass_with_care` / Slower traffic keep right `slower_traffic` / Keep right `keep_right` / Keep left `keep_left` / Lane: straight only `lane_straight` / Lane: right only `lane_right` / Lane: left only `lane_left` / Lane: straight or right `lane_straight_right` / Lane: straight or left `lane_straight_left` / Centre lane: left turns only `centre_turn_lane` / One way right `one_way_right` / One way left `one_way_left` / Roundabout this way `roundabout_way` / No turn on red `no_turn_on_red` / Stop here on red `stop_here_on_red` / Road closed `road_closed` / Local traffic only `local_traffic` / Weight limit 10 tons `weight_limit` / Carpool lane `carpool_lane` / Bike lane `bike_lane` / Divided highway crossing `divided_highway` / Railroad crossing `railroad_crossing`
- **Road sign: North America, warning (`rsNaWarning`)**: Turn right `turn_right` / Turn left `turn_left` / Curve right `curve_right` / Curve left `curve_left` / Reverse turn right `reverse_turn_right` / Reverse turn left `reverse_turn_left` / Reverse curve right `reverse_curve_right` / Reverse curve left `reverse_curve_left` / Winding road right `winding_right` / Winding road left `winding_left` / Hairpin right `hairpin_right` / Hairpin left `hairpin_left` / Crossroad `crossroad` / Side road right `side_road_right` / Side road left `side_road_left` / T junction `t_junction` / Y junction `y_junction` / Roundabout `roundabout` / Stop ahead `stop_ahead` / Yield ahead `yield_ahead` / Signal ahead `signal_ahead` / Merge from the right `merge_right` / Merge from the left `merge_left` / Added lane on the right `added_lane_right` / Added lane on the left `added_lane_left` / Lane ends, right `lane_ends_right` / Lane ends, left `lane_ends_left` / Road narrows `road_narrows` / Narrow bridge `narrow_bridge` / One lane bridge `one_lane_bridge` / Divided highway begins `divided_begins` / Divided highway ends `divided_ends` / Two-way traffic `two_way` / Steep hill `steep_hill` / Bump `bump` / Dip `dip` / Pavement ends `pavement_ends` / Soft shoulder `soft_shoulder` / Slippery when wet `slippery` / Falling rocks `falling_rocks` / Dead end `dead_end` / No outlet `no_outlet` / Low clearance `low_clearance` / Pedestrians `pedestrians` / Bicycles `bicycles` / Playground `playground` / Deer `deer` / Cattle `cattle` / Horse riders `horse_rider` / Farm tractors `tractor` / Trucks crossing `trucks` / Drawbridge `drawbridge` / Crosswinds `crosswind` / School `school` / Railroad crossing ahead `railroad_ahead` / No passing zone `no_passing_zone` / Large arrow right `arrow_right` / Large arrow left `arrow_left` / Large arrow both ways `arrow_both` / Chevron right `chevron_right` / Chevron left `chevron_left` / Object marker, pass on its right `object_right` / Object marker, pass on its left `object_left` / Object marker, pass either side `object_both`
- **Road sign: North America, road work (`rsNaWork`)**: Workers `workers`, Flagger ahead `flagger`, Road work ahead `road_work_ahead`, Detour ahead `detour_ahead`, Road closed ahead `road_closed_ahead`, Right lane closed `lane_closed_right`, Left lane closed `lane_closed_left`, One lane road ahead `one_lane_road`, Uneven lanes `uneven_lanes`, Loose gravel `loose_gravel`, Be prepared to stop `be_prepared`, Lanes shift right `lane_shift_right`, Lanes shift left `lane_shift_left`, Detour right `detour_right`, Detour left `detour_left`, End road work `end_road_work`
- **Road sign: North America, routes and services (`rsNaGuide`)**: Hospital `hospital`, Gas `gas`, Electric charging `charging`, Food `food`, Lodging `lodging`, Phone `phone`, Information `information`, Airport `airport`, Train station `train`, Bus station `bus_station`, Parking `parking`, Bike route `bike_route`, Camping `camping`, Picnic area `picnic`, Hiking `hiking`, Interstate 7 `interstate_7`, Interstate 42 `interstate_42`, Interstate 95 `interstate_95`, US route 9 `us_route_9`, US route 66 `us_route_66`, US route 101 `us_route_101`, State route 3 `state_route_3`, State route 28 `state_route_28`, State route 140 `state_route_140`
- **Road sign: North America, big board (`rsNaBoard`)**: Exit, up to the right `exit_right` / Exit only lane `exit_only` / Exit in one mile `exit_distance` / Two places, arrows `two_places` / Distances `distances` / Street name over a crossing `street_name` / Rest area `rest_area` / Services at the next exit `services` / Scenic overlook `scenic` / Welcome `welcome` / Toll plaza ahead `toll` / Weigh station `weigh_station`
- **Road sign: Europe, warning (`rsEuWarning`)**: Danger `other_danger` / Bend to the right `bend_right` / Bend to the left `bend_left` / Double bend, first to the right `double_bend_right` / Double bend, first to the left `double_bend_left` / Steep hill down 10% `steep_down` / Steep hill up 12% `steep_up` / Road narrows `road_narrows` / Road narrows on the right `road_narrows_right` / Road narrows on the left `road_narrows_left` / Uneven road `uneven` / Speed hump `hump` / Dip `dip` / Slippery road `slippery` / Loose stones `loose_stones` / Falling rocks `falling_rocks` / Pedestrian crossing ahead `pedestrian_crossing` / Pedestrians `pedestrians` / Children `children` / Cyclists `cyclists` / Farm animals `cattle` / Wild animals `deer` / Horse riders `horse_riders` / Farm vehicles `tractors` / Road works `road_works` / Traffic lights `signals` / Two-way traffic `two_way` / Queues `queue` / Crossroads `crossroads` / Crossroads, you go first `minor_crossroads` / Side road, you go first, on the right `minor_road_right` / Side road, you go first, on the left `minor_road_left` / Roundabout `roundabout` / Level crossing with a gate `level_crossing_gate` / Level crossing, no gate `level_crossing` / Trams `tram` / Low aircraft `aircraft` / Side wind `crosswind` / Snow or ice `ice` / Quayside or river bank `quay` / Opening bridge `opening_bridge` / Tunnel `tunnel` / Level crossing (cross) `level_crossing_cross` / Level crossing in 240 m `level_crossing_3` / Level crossing in 160 m `level_crossing_2` / Level crossing in 80 m `level_crossing_1` / Sharp bend right `chevron_right` / Sharp bend left `chevron_left`
- **Road sign: Europe, warning on yellow (`rsEuWarningYellow`)**: Danger `other_danger` / Bend to the right `bend_right` / Bend to the left `bend_left` / Double bend, first to the right `double_bend_right` / Double bend, first to the left `double_bend_left` / Steep hill down 10% `steep_down` / Steep hill up 12% `steep_up` / Road narrows `road_narrows` / Road narrows on the right `road_narrows_right` / Road narrows on the left `road_narrows_left` / Uneven road `uneven` / Speed hump `hump` / Dip `dip` / Slippery road `slippery` / Loose stones `loose_stones` / Falling rocks `falling_rocks` / Pedestrian crossing ahead `pedestrian_crossing` / Pedestrians `pedestrians` / Children `children` / Cyclists `cyclists` / Farm animals `cattle` / Wild animals `deer` / Horse riders `horse_riders` / Farm vehicles `tractors` / Road works `road_works` / Traffic lights `signals` / Two-way traffic `two_way` / Queues `queue` / Crossroads `crossroads` / Crossroads, you go first `minor_crossroads` / Side road, you go first, on the right `minor_road_right` / Side road, you go first, on the left `minor_road_left` / Roundabout `roundabout` / Level crossing with a gate `level_crossing_gate` / Level crossing, no gate `level_crossing` / Trams `tram` / Low aircraft `aircraft` / Side wind `crosswind` / Snow or ice `ice` / Quayside or river bank `quay` / Opening bridge `opening_bridge` / Tunnel `tunnel` / Level crossing (cross) `level_crossing_cross` / Level crossing in 240 m `level_crossing_3` / Level crossing in 160 m `level_crossing_2` / Level crossing in 80 m `level_crossing_1` / Sharp bend right `chevron_right` / Sharp bend left `chevron_left`
- **Road sign: Europe, rules (`rsEuRules`)**: Stop `stop`, Give way `yield`, Priority road `priority_road`, End of priority road `priority_road_end`, Give way to oncoming traffic `give_way_oncoming`, No entry `no_entry`, Closed to all vehicles `closed`, No motor vehicles `no_motor_vehicles`, No cars `no_cars`, No motorcycles `no_motorcycles`, No lorries `no_lorries`, No buses `no_buses`, No tractors `no_tractors`, No trailers `no_trailers`, No bicycles `no_bicycles`, No pedestrians `no_pedestrians`, No horse riders `no_horses`, No dangerous goods `no_dangerous_goods`, No wider than 2.3 m `max_width`, No higher than 3.5 m `max_height`, No longer than 10 m `max_length`, No heavier than 5.5 t `max_weight`, No axle heavier than 8 t `max_axle`, Keep 70 m apart `min_distance`, No turn to the right `no_turn_right`, No turn to the left `no_turn_left`, No U-turn `no_u_turn`, No overtaking `no_overtaking`, No overtaking by lorries `no_overtaking_lorries`, Speed limit 10 `speed_10`, Speed limit 20 `speed_20`, Speed limit 30 `speed_30`, Speed limit 40 `speed_40`, Speed limit 50 `speed_50`, Speed limit 60 `speed_60`, Speed limit 70 `speed_70`, Speed limit 80 `speed_80`, Speed limit 90 `speed_90`, Speed limit 100 `speed_100`, Speed limit 110 `speed_110`, Speed limit 120 `speed_120`, Speed limit 130 `speed_130`, No horn `no_horn`, Stop: customs `customs`, No parking `no_parking`, No stopping `no_stopping`, End of speed limit 50 `speed_end_50`, End of no overtaking `no_overtaking_end`, End of all limits `all_end`, Zone 30 `zone_30`, End of zone 30 `zone_30_end`, No parking zone `no_parking_zone`
- **Road sign: Europe, must do (`rsEuMust`)**: Straight on only `straight` / Turn right `turn_right` / Turn left `turn_left` / Turn here, to the right `turn_here_right` / Turn here, to the left `turn_here_left` / Straight on or right `straight_or_right` / Straight on or left `straight_or_left` / Left or right `left_or_right` / Keep right `keep_right` / Keep left `keep_left` / Pass either side `either_side` / Roundabout `roundabout` / Cycle path `cycle_path` / Footpath `footpath` / Horse riders `horse_path` / Shared by walkers and cyclists `shared_path` / Walkers and cyclists apart `split_path` / Buses only `bus_lane` / At least 30 `min_speed` / End of at least 30 `min_speed_end` / Snow chains `snow_chains`
- **Road sign: Europe, information (`rsEuInfo`)**: You go before oncoming traffic `priority_over_oncoming` / One way `one_way` / One way, to the right `one_way_right` / One way, to the left `one_way_left` / Dead end `dead_end` / Pedestrian crossing `pedestrian_crossing` / Motorway `motorway` / End: motorway `motorway_end` / Motorway (green countries) `motorway_green` / End: motorway (green countries) `motorway_green_end` / Motor vehicles only `motor_road` / Living street `living_street` / Town `town` / Town (yellow board) `town_yellow` / End: motor vehicles only `motor_road_end` / End: living street `living_street_end` / End of a town `town_end` / End of a town (yellow board) `town_yellow_end` / Tunnel `tunnel` / Parking `parking` / Disabled parking `disabled_parking` / Park and ride `park_and_ride` / Bus stop `bus_stop` / Bus or tram stop (H) `bus_stop_h` / Tram stop `tram_stop` / Taxi rank `taxi` / Hospital `hospital` / First aid `first_aid` / Breakdown service `repairs` / Telephone `phone` / Filling station `fuel` / Electric charging `charging` / Hotel `hotel` / Restaurant `restaurant` / Cafe `cafe` / Picnic place `picnic` / Camp site `camping` / Toilets `toilets` / Information `information`
- **Road sign: Europe, direction board (`rsEuBoard`)**: Direction, blue, right `to_blue_right` / Direction, blue, left `to_blue_left` / Direction, green, right `to_green_right` / Direction, green, left `to_green_left` / Direction, yellow, right `to_yellow_right` / Direction, yellow, left `to_yellow_left` / Direction, white, right `to_white_right` / Direction, white, left `to_white_left` / Direction, brown, sights, right `to_brown_right` / Direction, brown, sights, left `to_brown_left` / Direction, detour, right `to_detour_right` / Direction, detour, left `to_detour_left` / Junction ahead, blue `ahead_blue` / Exit, blue `exit_blue` / Junction ahead, green `ahead_green` / Exit, green `exit_green` / Junction ahead, yellow `ahead_yellow` / Exit, yellow `exit_yellow` / Junction ahead, white `ahead_white` / Exit, white `exit_white` / Roundabout ahead `roundabout_ahead` / Distances `distances` / One lane ends `lanes_merge` / Services in 2 km `countdown`
- **Road sign: Japan, rules (`rsJpRules`)**: Stop `stop`, Stop (with STOP) `stop_english`, Go slowly `slow`, Closed to everyone `closed`, Closed to vehicles `closed_vehicles`, No entry `no_entry`, No cars `no_cars`, No large trucks `no_trucks`, No large buses `no_buses`, No motorcycles `no_motorcycles`, No bicycles `no_bicycles`, No pedestrians `no_pedestrians`, No crossing on foot `no_crossing`, No dangerous goods `no_dangerous_goods`, Only straight on `only_straight`, Only right `only_right`, Only left `only_left`, Only straight on or right `only_straight_right`, Only straight on or left `only_straight_left`, Only left or right `only_left_right`, Pass on the left `keep_left`, No turning across the road `no_crossing_over`, No U-turn `no_u_turn`, No overtaking over the centre `no_overtaking`, No parking `no_parking`, No parking or stopping `no_stopping`, No parking 8 to 20 `no_parking_hours`, Speed limit 20 `speed_20`, Speed limit 30 `speed_30`, Speed limit 40 `speed_40`, Speed limit 50 `speed_50`, Speed limit 60 `speed_60`, Speed limit 70 `speed_70`, Speed limit 80 `speed_80`, Speed limit 100 `speed_100`, Speed limit 110 `speed_110`, Speed limit 120 `speed_120`, At least 50 `min_speed`, No heavier than 5.5 t `max_weight`, No higher than 3.3 m `max_height`, No wider than 2.2 m `max_width`, Cars only `cars_only`, Bicycles only `bicycles_only`, Pedestrians only `pedestrians_only`, Bicycles and pedestrians `shared_path`, Go round this way `roundabout`, Sound your horn `horn`, One way right `one_way_right`, One way left `one_way_left`
- **Road sign: Japan, warning (`rsJpWarning`)**: Crossroad `crossroad` / Side road right `side_road_right` / Side road left `side_road_left` / T junction `t_junction` / Y junction `y_junction` / Roundabout `roundabout` / Curve right `curve_right` / Curve left `curve_left` / Sharp turn right `turn_right` / Sharp turn left `turn_left` / Two curves, first to the right `double_curve_right` / Two curves, first to the left `double_curve_left` / Two sharp turns, first to the right `double_turn_right` / Two sharp turns, first to the left `double_turn_left` / Winding road, first to the right `winding_right` / Winding road, first to the left `winding_left` / Level crossing (train) `railway_train` / Level crossing (steam engine) `railway` / School or nursery `school` / Traffic lights `signal` / Slippery `slippery` / Falling rocks `falling_rocks` / Bumpy road `bumps` / Traffic joins `merge` / Fewer lanes `lane_drop` / Road narrows `narrows` / Two-way traffic `two_way` / Steep hill up 10% `steep_up` / Steep hill down 10% `steep_down` / Road works `road_works` / Side wind `crosswind` / Animals (deer) `deer` / Animals (raccoon dog) `tanuki` / Danger `danger` / Sharp bend right `chevron_right` / Sharp bend left `chevron_left`
- **Road sign: Japan, guide (`rsJpGuide`)**: Pedestrian crossing `crossing`, School crossing `crossing_school`, Bicycle crossing `crossing_bicycle`, Parking `parking`, Stopping allowed `stopping_place`, Priority road `priority_road`, Bus lane `bus_lane`, Lanes by direction `lanes`, National route 1 `national_route_1`, National route 16 `national_route_16`, National route 246 `national_route_246`, Prefecture route 5 `prefecture_route_5`, Prefecture route 38 `prefecture_route_38`, Prefecture route 317 `prefecture_route_317`, Expressway `expressway`, Emergency telephone `emergency_phone`, Emergency bay `emergency_bay`, Service area `service_area`, Tunnel `tunnel`, No way through `dead_end`, Bus stop `bus_stop`, Station `train_station`, Electric charging `charging`
- **Road sign: Japan, big board (`rsJpBoard`)**: Junction ahead `junction`, Expressway junction ahead `junction_expressway`, Distances `distances`, Expressway entrance `expressway_entrance`, Exit `exit`, Toll gate `tollgate`, Sights (brown) `sights`, Detour right `detour_right`, Detour left `detour_left`

## Finishes: floors, walls, ceilings and grounds

After each: where it goes.

- Oak boards `oak`: floor
- Walnut boards `walnut`: floor, walls
- Blue carpet `blueCarpet`: floor
- Grey carpet `greyCarpet`: floor
- Kitchen tiles `checker`: floor
- Terracotta `terracotta`: floor
- Concrete `concrete`: floor, walls, ceiling
- Marble `marble`: floor
- Palace checker `palaceChecker`: floor
- Cream paint `cream`: walls
- White paint `white`: walls
- Mint paint `mint`: walls
- Striped paper `stripes`: walls
- Brick `brick`: walls
- Office grey `officeGrey`: walls
- White plaster `whitePlaster`: ceiling, walls
- Ceiling tiles `ceilingTiles`: ceiling
- Wooden beams `beams`: ceiling
- Teal plaster, worn `skaterTeal`: walls
- Worn oak boards `skaterOak`: floor
- Peeling plaster `skaterPlaster`: ceiling, walls
- Bathroom tiles `pkBathroom`: walls, floor
- Berry carpet `pkCarpet`: floor
- Chalkboard `pkChalkboard`: walls
- Concrete, paint-spattered `pkConcrete`: floor, walls, ceiling
- Corrugated metal `pkCorrugated`: walls, ceiling
- Kitchen tiles, border `pkKitchenBorder`: walls
- Kitchen tiles `pkKitchen`: walls, floor
- Yellow linoleum `pkLinoleum`: floor
- Painted brick `pkPaintedBrick`: walls
- Peeling brick `pkPeelingBrick`: walls
- Rubber matting `pkRubber`: floor
- Bolt wallpaper `pkPaperBolts`: walls
- Orbit wallpaper `pkPaperOrbit`: walls
- Star wallpaper `pkPaperStars`: walls
- Grass `grass`: floor
- Paving slabs `paving`: floor
- Asphalt `asphalt`: floor
- Hedge `hedge`: walls
- Pressboard panels `phBoardPanels`: walls
- Lilac paper `phPaperLilac`: walls
- Enamel tiles `phEnamelTiles`: walls, floor
- Padded leather `phLeatherWall`: walls
- Rubber floor `phRubberFloor`: floor
- Carpet tiles `phCarpetTiles`: floor
- Foam mats `phFoamMats`: floor
- Board planks `phBoardFloor`: floor
- Board ceiling tiles `phBoardCeiling`: ceiling
- Paper plaster `phPaperCeiling`: ceiling, walls
- Meadow grass `phMeadow`: floor
- Dirt `phDirt`: floor
- Sand `phSand`: floor
- White sand `phSandWhite`: floor
- Coral sand `phSandCoral`: floor
- Gravel `phGravel`: floor
- Park grass `phGrass`: floor
- Bare earth `phEarth`: floor
- Leaf litter `phLitter`: floor
- Stony gravel `phStones`: floor
- Pavement slabs `phSlabs`: floor
- Shore pebbles `phPebbles`: floor
- Town asphalt `phAsphalt`: floor
- Asphalt `phAsphaltGrey`: floor
- Town pavement `phPavement`: floor
- Concrete pavement `phConcrete`: floor
- Kerbstone `phKerb`: floor
- Wet sand `phSandWet`: floor
- Rippled sand `phSandRipple`: floor
- Wet mud `phMud`: floor
- Pool paint, aqua `phPoolAqua`: floor
- Pool paint, cream `phPoolCream`: floor
- Pool paint, coral `phPoolCoral`: floor
- Cave rock `dgCaveRock`: walls, ceiling
- Ochre rock `dgCaveOchre`: walls, ceiling
- Crystal rock `dgCaveCrystal`: walls, ceiling
- Cave dirt `dgCaveDirt`: floor
- Scree `dgCaveScree`: floor
- Ruin blocks `dgRuinBlocks`: walls, ceiling
- Rose stone `dgRuinRose`: walls, ceiling
- Coursed stone `dgRuinCourses`: walls, ceiling
- Flagstones `dgRuinFlags`: floor
- Mossy stone `dgRuinMoss`: floor, walls
- Sooty brick `dgSewerBrick`: walls, ceiling
- Sewer tile `dgSewerTile`: walls
- Grape tile `dgSewerGrape`: walls
- Grimy tile `dgSewerTileGrimy`: walls
- Stained concrete `dgSewerGrime`: floor, walls, ceiling
- Rusted sheet `dgFactoryRust`: walls
- Teal sheet `dgFactoryTeal`: walls
- Dock concrete `dgFactoryConcrete`: floor, walls, ceiling
- Cracked slab `dgFactoryCracked`: floor
- Tread plate `dgTreadPlate`: floor
- Fresh snow `snowFresh`: floor
- Packed snow `snowPacked`: floor
- Slush `snowSlush`: floor
- Ice `snowIce`: floor
- Icy brick paving `snowIcyBrick`: floor
- Frosted cobbles `snowCobbles`: floor
- Hard-pan dirt `wlHardpan`: floor
- Pebbled sand `wlPebbleSand`: floor
- Cracked earth `wlCracked`: floor
- Dry rock `wlDryRock`: floor
- Cobbles `wlCobbles`: floor

## Doors, windows and gaps

- **Opening**: Panel door `entry`, Plank door `plank`, Porthole door `porthole`, Steel door `steel`, Louvred door `slatted`, Roll-up shutter `shutter`, Taped window `taped`, Sliding window `slider`, Round window `round`, Glass blocks `glassBlock`, Arched window `arch`, Factory window `factory`, Open passage `passage`, Open archway `archway`, Tall leaded window `tallLeaded`, Tall pointed window `tallPointed`, Big round window `tallRound`, Tall coloured window `tallColoured`

## Buildings

- **Kind**: House `house`, Corner shop `shop`, Brick main street shop `mainStreet`, Market stall `stall`, Garage `garage`, Workshop `workshop`, Auto shop `autoShop`, Japanese school (anime) `school`, Corrugated shack `shack`, Terraced row `terrace`, Walk-up flats `flats`, City block `cityBlock`, Narrow night block `nightBlock`, Block with a big screen `screenBlock`, Office tower `office`, Round glass tower `glassTower`, Inn `inn`, Adobe house `adobe`, Stacked desert house `desertStack`, Walled fort `fort`, Capsule block `capsule`, House with a dome `domeHouse`, Dome complex `domeComplex`, Tower and wing `towerWing`, Arch hut `hut`, Stacked containers `containers`, Log cabin `cabin`
- **Style**: Round futurist `futurist`, Desert adobe `adobe`, Dense city `city`, Storybook town `rpg`
- **Colourway**: Capsule white, red cap `capsule` / Mint and coral `mint` / Lemon and grape `lemon` / Bubblegum and teal `bubblegum` / Tangerine and green `tangerine` / Sky and sun `sky` / Night neon `neon` / Plain `plain`
- **Sign picture**: Fish `fish`, Noodle bowl `noodles`, Burger `burger`, Pizza slices `pizza`, Bread `bread`, Doughnuts `doughnuts`, Ice creams `ices`, Coffee cup `coffee`, Fruit `fruit`, Chilli `chilli`, Flowers `flowers`, Plants `cactus`, Tyres `tyres`, Spanner `spanner`, Hammers `hammer`, Key `key`, Bicycle `bicycle`, Skateboard `skateboard`, Guitar `guitar`, Records `records`, Cassettes `tapes`, Game pad `gamepad`, Televisions `televisions`, Cameras `cameras`, Dice `dice`, Bowling `bowling`, Scissors `scissors`, Boots `boots`, T-shirts `shirts`, Glasses `glasses`, Washing `washing`, Tooth `tooth`, Cat and paws `paws`, Books `books`, Spray cans `paint`, Bed and moon `bed`

## Skies

- **Sky**: Clear day, Overcast, Sunset, Dusk, Night
- **Horizon**: Haze, Gold, Peach, Lilac, Teal, Ink
- **Glow**: None, Soft, Strong, Pink

## Page Room

- **Look** (`style`): Normal, Realistic `realistic`
- **Space**: Indoors, Walled yard, Outdoors
- **Floor** (`floor`): any of Finishes, above, that says floor
- **Walls** (`walls`): any of Finishes, above, that says walls
- **Ceiling** (`ceiling`): any of Finishes, above, that says ceiling
- **One wall different** (`wallTrim.wall`): None, Back `back`, Left `left`, Right `right`, Front `front`
- **Skirting** (`wallTrim.skirting`): None / Plain board `board` / Tall, stepped `tall` / Stone blocks `stone`
- **Cornice** (`wallTrim.cornice`): None, Curved `cove`, Stepped `stepped`, Row of blocks `blocks`
- **Fence** (`fence`): None, 0.6m, 1m, 1.5m, 2m
- **Time of day** (`time`): None, Dawn `dawn`, Day `day`, Dusk `dusk`, Night `night`
- **Sky** (`sky`): Clear day `#8CC8F0`, Overcast `#B8C4D0`, Sunset `#F0A868`, Dusk `#8C5CA8`, Night `#1E2448`
- **Horizon** (`skyFade.horizon`): Same, Haze `#E4E0D8`, Gold `#F2C47C`, Peach `#F0A890`, Lilac `#C8A8D8`, Teal `#7CC8C0`, Ink `#2A2440`
- **Snow** (`snow`): None, Dusting, Snowy, Deep
- **Ground** (`floor`): any of Finishes, above, that says floor
- **After rain** (`wet`): Dry / Damp / Wet, puddles
- **Ground** (`paths[].ground`): any of Finishes, above, that says floor
- **Style** (`streets[].style`): Town (blue-black asphalt, warm slabs) `town` / Plain (grey asphalt, concrete) `plain`
- **Centre line** (`streets[].centre`): None `none`, Dashed `dashed`, Solid `solid`, Double `double`
- **Guardrails** (`streets[].rails`): None, Both sides `both`, Left side `left`, Right side `right`
- **Fence along it** (`fenceRuns[].kind`): None, Picket fence `picket`, Farm fence `farm`, Steel bar fence `metal`, Chain-link fence `chain`
- **Closed off** (`closures[].kind`): No, Road works `roadworks`, Builder's hoarding `hoarding`, Chain-link fence `chainLink`, Stacked crates `crates`
- **Road type** (`streets[].width`): Two-lane street / One-way street / Four-lane road / Six-lane road / Divided highway, 4 lanes / Divided highway, 6 lanes / Divided highway, 8 lanes
- **Traffic keeps to the** (`streets[].drive`): Right, Left `left`
- **Speed class** (`streets[].speed`): From its lanes (Town), Residential (30 km/h) `residential`, Town (50 km/h) `town`, Main road (70 km/h) `main`, Highway (100 km/h) `highway`, From its lanes (Main road), From its lanes (Highway)
- **Laid** (`streets[].pieces[].kind`): Through points, In pieces (straights and curves) `straight`
- **Surface** (`tracks[].surface`): any of Finishes, above, that says floor
- **Road look** (`tracks[].surface`): Town streets' road `phAsphalt`, Plain streets' road `phAsphaltGrey`
- **Kerbs on the curves** (`tracks[].kerbs`): None `none`, Red and white `redWhite`, Blue and white `blueWhite`
- **Left side** (`tracks[].left`): None `none`, Guardrail `guardrail`, Concrete wall `concrete`, Tyre wall `tyres`, Wooden fence `fence`, Marker posts `posts`
- **Right side** (`tracks[].right`): the same as Left side on Page Room
- **Banner** (`tracks[].banner`): Racing stripes `stripes`, Chequered `chequer`, Sunburst `sunburst`, Zigzag `zigzag`
- **Kind** (`tracks[].pieces[].kind`): Straight `straight`, Curve `curve`, Jump `jump`
- **Where it runs** (`tracks[].pieces[].floats`): As the track, In the sky, On the ground
- **Its left side** (`tracks[].pieces[].left`): the same as Left side on Page Room
- **Its right side** (`tracks[].pieces[].right`): the same as Left side on Page Room
- **Sun glow** (`skyFade.glow`): None, Soft `#99FFD890`, Strong `#FFFFD890`, Pink `#CCFF8CB4`
- **Columns** (`decks[].columns`): Slim posts, Stone piers `pier`, Round columns `round`, Twisted columns `twisted`, Stacked blocks `blocks`
- **Arches** (`decks[].arches`): None, Round arches `round`, Pointed arches `pointed`, Low arches `low`
- **Edge** (`decks[].rail`): Solid parapet, Banister `banister`, Iron rail `iron`, Nothing `open`
- **Side**: Back, Left, Right, Front
- **Mural 1** (`streets[].murals[].art`): Graffiti: ZAP `zap` / Graffiti: BAM `bam` / Graffiti: NEO `neo` / Graffiti: SK8, a burst behind it `sk8` / Skater over the city `skater` / City and a long bridge `skyline` / Cat faces `cats` / Flames `flames` / Bolts `bolts` / Stars `stars` / Giant stickers `stickers` / Dripping paint `drips`
- **Its colours** (`streets[].murals[].colours`): Original `original`, Sunset `sunset`, Sea `sea`, Acid `acid`
- **It is on the** (`streets[].murals[].side`): Right `right`, Left `left`
- **Starts**: From its own start
- **Kind** (`streets[].pieces[].kind`): Straight `straight`, Curve `curve`
- **Under it**: The land (built up or cut away) / A mountain road: cut into the hill, a drop below / A bridge: a deck on piers / In a tunnel: the land closed over it
- **Hump** (`streets[].pieces[].crest.kind`): None / A crest: cars go light over it `crest` / A jump, the way it is laid `jump` / A jump, the way back
- **Where the hill is higher** (`streets[].pieces[].hill.up`): Cut rock `rock`, Retaining wall `wall`, Steep earth `earth`
- **Where it drops away** (`streets[].pieces[].hill.down`): Cut rock `rock`, Retaining wall `wall`, Open slope `earth`
- **Raise a hill beside it** (`streets[].pieces[].hill.side`): No: as the land lies, Left `left`, Right `right`
- **Fence look** (`walls`) [with Space: Outdoors]: any of Finishes, above, that says walls
- **That wall** (`wallTrim.wallFinish`) [with One wall different: Back]: any of Finishes, above, that says walls
- **Glow side** (`skyFade.glowTurn`) [with Time of day: Dawn]: Back, Right, Front, Left
- **Fence on** (`fenceRuns[].sides`) [with Fence along it: Picket fence]: Both sides `both`, Left side `left`, Right side `right`
- **Sky track look** (`tracks[].sky.look`) [with In the sky]: See-through plastic, Painted `painted`, Rounded panels `capsule`, Plain `plain`
- **Held up by** (`tracks[].sky.support`) [with In the sky]: Nothing, Thin pylons `pylons`, Balloons `balloons`, Masts and cables `cables`
- **Starts** [with Laid: In pieces (straights and curves)]: From its own start
- **Kind** (`streets[].pieces[].kind`) [with Laid: In pieces (straights and curves)]: Straight `straight`, Curve `curve`
- **Under it** [with Laid: In pieces (straights and curves)]: The land (built up or cut away) / A mountain road: cut into the hill, a drop below / A bridge: a deck on piers / In a tunnel: the land closed over it
- **Hump** (`streets[].pieces[].crest.kind`) [with Laid: In pieces (straights and curves)]: None / A crest: cars go light over it `crest` / A jump, the way it is laid `jump` / A jump, the way back
- **Its bridges** (`streets[].viaduct.light`) [with Under it: A bridge: a deck on piers]: Plain bridge / Viaduct: round piers, solid barriers `amber`
- **Tunnel mouths** (`streets[].tunnel.mouth`) [with Under it: In a tunnel: the land closed over it]: Concrete, Cut rock `rock`
- **Tunnel lamps** (`streets[].tunnel.light`) [with Under it: In a tunnel: the land closed over it]: Amber, White `white`, Green `green`, Blue `blue`, Pink `pink`
- **Rock** (`streets[].pieces[].hill.colourway`) [with Where the hill is higher: Cut rock]: Original, Sandstone `sandstone`, Blue slate `slate`, Red canyon `canyon`, Chalk `chalk`
- **Where the hill is higher** (`streets[].pieces[].hill.up`) [with Under it: A mountain road: cut into the hill, a drop below]: Cut rock `rock`, Retaining wall `wall`, Steep earth `earth`
- **Where it drops away** (`streets[].pieces[].hill.down`) [with Under it: A mountain road: cut into the hill, a drop below]: Cut rock `rock`, Retaining wall `wall`, Open slope `earth`
- **Raise a hill beside it** [with Under it: A mountain road: cut into the hill, a drop below]: No: as the land lies, Left, Right
- **Viaduct lamps** (`streets[].viaduct.light`) [with Its bridges: Viaduct: round piers, solid barriers]: the same as Tunnel lamps on Page Room
- **Sliders**: Width 3m to 40m, Depth 3m to 40m, Height 2.2m to 30m, Room light 10% to 100%, Lamp brightness 10% to 300%, Lamp reach 30% to 300%, Width 0.5m to 4m, Point 1 across 0m to 35.5m, Point 1 back to front 0m to 35.5m, Point 2 across 0m to 35.5m, Point 2 back to front 0m to 35.5m, Road width 3m to 36m, Pavement width none to 5m, Kerb height flush to 25 cm, Closed where along it 0% to 100%, Lanes the way it runs 0 to 4, Lanes the other way none (one-way) to 4, Lane width 2.5m to 3.8m, Median none to 8m, Width 4m to 20m, Start grid none to 16 cars, Start across 0m to 39.5m, Start back to front 0m to 39.5m, Start heading 0° to 345°, Length 4m to 200m, Rise (down − / up +) −2.8m to +2.8m, Width at its end as before to 20m, Turn (left − / right +) -180° to 180°, Radius 6m to 300m, Banking flat to 30°, Point 1 across 0m to 63.5m, Point 1 back to front 0m to 47.5m, Point 2 across 0m to 63.5m, Point 2 back to front 0m to 47.5m, Back to front 0m to 7m, Width 1m to 12m, Depth 1m to 10m, Height 1m to 24m, Along 0m to 10.5m, It starts 0 m to 60 m, It is long 3 m to 40 m, It is high 1.5m to 12m, It is off the road 0m to 20m, Start across 0m to 99.5m, Start back to front 0m to 99.5m, Length 2m to 100m, Lanes the way it runs, by its end as before to 4, Lanes the other way, by its end as before to 4, Climb (falls below 0) down 8.5 m to up 8.5 m, Slope of the drop 25° to 60°, How high over the road 2m to 30m, Median by its end as before to 8m, Band height 0.4m to 2m, Starts how high 3m to 400m, Laps 1 to 20, Kicker height 0.4m to 2m, Start across 0m to 63.5m, Start back to front 0m to 47.5m, Climb (falls below 0) down 6.7 m to up 6.7 m, Radius 6m to 600m, Bank (leans into its turn) level to 12.0°, How high 0.4m to 4.8m, How high 0.4m to 3.8m
- **Colours of your own**: Its coat behind, The wall's paint, Moulding colour, Deck colour, Second colour, Edge colour, Stone colour
- **Also**: Rough rock walls (a cave), Crumbled, open to the sky (a ruin), Arched ceiling (a tunnel, a vault), Add a deck, Add a pit, Add a pool, Add a patch, Add a path, Add a street, Add a roundabout, Add a track, A shortcut, Add a point, Remove path, Edge lines, Zebra crossings at junctions, Line it with street lamps, Line it with lantern posts, Line it with utility poles, Line it with bollards, Line it with hydrants, Remove street, In the sky, Chevron boards on the curves, Start/finish gantry, A loop (laps), Boost pad, Remove this piece, Add a straight, Add a curve right, Add a curve left, Add a jump, Remove track, Add an arena, Solid ledge, Add stairs, Add a ramp, Remove, Remove deck, Paint a mural on its wall, Paint over mural 1, Guardrail along the drop, Crumbled wall tops (a ruin), Rail along the band, Add a gap in its rails, A gate in it, Lit edges, Clouds round it, Lamps in its barriers, Lamps under its deck, Viaduct lamps on

### Page Room: Lower band (`wallTrim.band`)

- None
- Walnut boards `walnut`
- Concrete `concrete`
- Cream paint `cream`
- White paint `white`
- Mint paint `mint`
- Striped paper `stripes`
- Brick `brick`
- Office grey `officeGrey`
- White plaster `whitePlaster`
- Teal plaster, worn `skaterTeal`
- Peeling plaster `skaterPlaster`
- Bathroom tiles `pkBathroom`
- Chalkboard `pkChalkboard`
- Concrete, paint-spattered `pkConcrete`
- Corrugated metal `pkCorrugated`
- Kitchen tiles, border `pkKitchenBorder`
- Kitchen tiles `pkKitchen`
- Painted brick `pkPaintedBrick`
- Peeling brick `pkPeelingBrick`
- Bolt wallpaper `pkPaperBolts`
- Orbit wallpaper `pkPaperOrbit`
- Star wallpaper `pkPaperStars`
- Hedge `hedge`
- Pressboard panels `phBoardPanels`
- Lilac paper `phPaperLilac`
- Enamel tiles `phEnamelTiles`
- Padded leather `phLeatherWall`
- Paper plaster `phPaperCeiling`
- Cave rock `dgCaveRock`
- Ochre rock `dgCaveOchre`
- Crystal rock `dgCaveCrystal`
- Ruin blocks `dgRuinBlocks`
- Rose stone `dgRuinRose`
- Coursed stone `dgRuinCourses`
- Mossy stone `dgRuinMoss`
- Sooty brick `dgSewerBrick`
- Sewer tile `dgSewerTile`
- Grape tile `dgSewerGrape`
- Grimy tile `dgSewerTileGrimy`
- Stained concrete `dgSewerGrime`
- Rusted sheet `dgFactoryRust`
- Teal sheet `dgFactoryTeal`
- Dock concrete `dgFactoryConcrete`
- Oak boards `oak`
- Blue carpet `blueCarpet`
- Grey carpet `greyCarpet`
- Kitchen tiles (2) `checker`
- Terracotta `terracotta`
- Marble `marble`
- Palace checker `palaceChecker`
- Worn oak boards `skaterOak`
- Berry carpet `pkCarpet`
- Yellow linoleum `pkLinoleum`
- Rubber matting `pkRubber`
- Grass `grass`
- Paving slabs `paving`
- Asphalt `asphalt`
- Rubber floor `phRubberFloor`
- Carpet tiles `phCarpetTiles`
- Foam mats `phFoamMats`
- Board planks `phBoardFloor`
- Meadow grass `phMeadow`
- Dirt `phDirt`
- Sand `phSand`
- White sand `phSandWhite`
- Coral sand `phSandCoral`
- Gravel `phGravel`
- Park grass `phGrass`
- Bare earth `phEarth`
- Leaf litter `phLitter`
- Stony gravel `phStones`
- Pavement slabs `phSlabs`
- Shore pebbles `phPebbles`
- Town asphalt `phAsphalt`
- Asphalt (2) `phAsphaltGrey`
- Town pavement `phPavement`
- Concrete pavement `phConcrete`
- Kerbstone `phKerb`
- Wet sand `phSandWet`
- Rippled sand `phSandRipple`
- Wet mud `phMud`
- Pool paint, aqua `phPoolAqua`
- Pool paint, cream `phPoolCream`
- Pool paint, coral `phPoolCoral`
- Cave dirt `dgCaveDirt`
- Scree `dgCaveScree`
- Flagstones `dgRuinFlags`
- Cracked slab `dgFactoryCracked`
- Tread plate `dgTreadPlate`
- Fresh snow `snowFresh`
- Packed snow `snowPacked`
- Slush `snowSlush`
- Ice `snowIce`
- Icy brick paving `snowIcyBrick`
- Frosted cobbles `snowCobbles`
- Hard-pan dirt `wlHardpan`
- Pebbled sand `wlPebbleSand`
- Cracked earth `wlCracked`
- Dry rock `wlDryRock`
- Cobbles `wlCobbles`

### Page Room: Closure colours (`closures[].colourway`)

- As made
- Original `original`
- Red and white `red`
- Yellow and black `yellow`
- Blue and white `blue`
- Orange and white `orange`
- Teal, pink band `teal`
- Tangerine, navy band `tangerine`
- White, red band `white`
- Bare plywood `ply`
- Blue coated
- Green coated `green`
- Black coated `black`
- Rusted `rusty`
- Red painted
- Army green
- Blue painted
- Bare pine `pine`

### Page Room: Fence colours (`fenceRuns[].colourway`) [with Fence along it: Picket fence]

- As made
- Original `original`
- Mint pickets, white posts `mint`
- Bubblegum pickets, white posts `bubblegum`
- Sky blue pickets, navy posts `skyNavy`
- Bare pine `bare`
- Painted white `white`
- Barn red, white posts `barnRed`
- Black stain `black`
- Silvered old wood `silvered`
- Racing green, gold tips `racing`
- Teal, white tips `teal`
- White, silver tips
- Galvanised `galvanised`
- Blue coated `blue`
- Green coated `green`
- Black coated
- Rusted `rusty`

### Page Room: Colourway (`tracks[].sky.deck`) [with In the sky]

- Ice `#48C8E8`
- Grape `#8A5CF0`
- Tangerine `#FF8A2C`
- Lime `#86D838`
- Smoke `#7C8494`
- Block party `#2B2F6B`
- Sherbet `#178F92`
- Violet and lime `#5A2C82`
- Brick and sky `#9C3428`
- Ink and paper `#34343E`
- Cream and coral `#F2E6C8`
- Mint `#CDEBD6`
- Sky and mustard `#CFE4F6`
- Olive `#C8C890`
- Pink and plum `#F6CEDA`
- Concrete `#D8D2C6`
- Red sides `#C8483C`
- Blue sides `#3C6CB4`
- Green sides `#4C8C5C`

## Page Terrain

- **Brush**: Raise, Lower, Smooth, Flatten, Paint
- **Paint with**: any of Finishes, above, that says floor
- **Sliders**: Brush size 1m to 16m, Strength 1 to 10
- **Also**: Make a terrain, Weather it (erosion), Back to flat ground, Add a level, Add a ramp, Add a lake, Add a river

## Page Openings

- **Add**: Plain door, Plain window, Panel door, Plank door, Porthole door, Steel door, Louvred door, Roll-up shutter, Taped window, Sliding window, Round window, Glass blocks, Arched window, Factory window, Open passage, Open archway, Tall leaded window, Tall pointed window, Big round window, Tall coloured window
- **Wall** (`openings[].wall`): Back `back`, Left `left`, Right `right`, Front `front`
- **Opens** (`openings[].swing`): Into the room `in`, Outward `out`
- **Hinges** (`openings[].hinge`): Left `left`, Right `right`
- **Looks like** (`openings[].pane.look`): Its own glass, Dark glass `glass`, Plain glow `glow`, Curtains `curtains`, Blinds `blinds`, Dirty glass `dirty`
- **Stands on** [with Wall: Back]: The floor, The deck
- **Stands on** (`openings[].level`) [with Wall: Back]: The floor, The deck `1`
- **Sliders**: Along 0.5m to 8.5m, Width 0.5m to 3m, Along 0.5m to 10m
- **Colours of your own**: Light, Curtains and blinds
- **Also**: Move, Remove, Night outside, Boarded over

## Page Objects

- **Style**: All, Cartoon, Realistic

## Page Platforms

- **Add a platform**: Stone slab, Wooden boards, Metal grid, Floating magic
- **Moves**: Glide, Circle, Ride, Sink, Crumble, Spring, Swing, Blink, Path, Crush, Turn, Drop
- **Made of**: Stone slab, Wooden boards, Metal grid, Floating magic
- **Shape**: Square, Round
- **Look** (`objects[].flags.look`): Original, Ruin finish, Sewer finish `1`, Factory finish `2`
- **Sliders**: Chains 0.5m to 12m, Swings 6° to 69°, There and back in 1s to 12s, Starts part way 0% to 95%, Across 1m to 8m, Along 1m to 8m, Thick 0.1m to 3m, Its top 0.1m to 15m, Waits up 0.1s to 10s, Falls 0.5m to 15m, Stays down 0s to 10s, Winds up at 0.25m/s to 8m/s
- **Also**: Working, Goes through walls, Turn, Remove platform

## Page Battle

- **Backdrop** (`battle.backdrop`): None `none`, Far hills `hills`, Treeline `treeline`, Hills and trees `hillsAndTrees`
- **Sliders**: Party 1 to 4, Enemies 1 to 6, Huge enemy None to One, Parked vehicles None to 4
- **Also**: Set up a battle, Frame both sides, Take the battle set-up away

## Page Spots

- **Spot**: start_0
- **Also**: Add a start spot, Add an exit spot, Add a person spot, Add a chest spot, Add a shop counter spot, Add a bed spot, Add a parked vehicle spot

## Page Buildings

- **Add a building**: House, Corner shop, Brick main street shop, Market stall, Garage, Workshop, Auto shop, Japanese school (anime), Corrugated shack, Terraced row, Walk-up flats, City block, Narrow night block, Block with a big screen, Office tower, Round glass tower, Inn, Adobe house, Stacked desert house, Walled fort, Capsule block, House with a dome, Dome complex, Tower and wing, Arch hut, Stacked containers, Log cabin
- **Style** (`buildings[].accent`): Custom `#3E6A8C`, Round futurist `#2F7FD0`, Desert adobe `#2E6A8C`, Dense city `#E84AA0`, Storybook town `#7A3E2A`
- **Colours** (`buildings[].wallColour`): Custom / Capsule white, red cap `#F2F0EA` / Mint and coral `#9ED8C0` / Lemon and grape `#F2D24A` / Bubblegum and teal `#F4B4C8` / Tangerine and green `#F08A3C` / Sky and sun `#7EB8E8` / Night neon `#3A3450` / Plain `#E4D2AE`
- **Faces** (`buildings[].facing`): Front `front`, Back `back`, Left `left`, Right `right`
- **Form** (`buildings[].form`): Boxy `box`, Rounded ends `rounded`, Stacked containers `containers`, Dome `dome`, Half-dome `halfDome`, Cone dome `cone`, Arch hut `arch`, Round tower `tower`, Walled compound `walled`
- **Ground floor** (`buildings[].ground`): Shopfront `shop`, House front `house`, Lobby `lobby`, Garage (roll-up door) `garage`, Market stall `stall`, Service bays `bays`, School entrance `entrance`, Plain `plain`
- **Upper floors** (`buildings[].upper`): Windows `windows`, Outside walkways `walkways`, Balconies `balconies`, Band windows `bands`, Round windows `portholes`, Glass curtain wall `glass`, Classroom windows `classrooms`, Plain `plain`
- **Roof** (`buildings[].roof`): Flat, with a parapet `flat` / Pitched `pitched` / Shed (one slope) `shed` / Rounded edge `round` / Rounded overhang `overhang`
- **Roof finish** (`buildings[].roofFinish`): Standard `standard`, Concrete `concrete`, Shingles `shingle`, Corrugated metal `metal`, Thatch `thatch`, Sod (grass) `sod`
- **Walls** (`buildings[].wall`): Brick `brick`, Render `stucco`, Siding `siding`, Concrete `cast`, Tiles `tiles`, Corrugated metal `metal`, Timber boards `boards`, Cob `cob`, Logs `logs`, Smooth plaster `plaster`
- **Shutter** (`buildings[].shutter`): None `none`, Open `open`, Closed `closed`
- **Fence round its lot** (`fenceRuns[].kind`): the same as Fence along it on Page Room
- **Fence colours** (`fenceRuns[].colourway`): the same as Fence colours on Page Room
- **Walls that break** (`buildings[].breakWalls`): None, Its front `front`, All round `all`
- **Door leads to**: No room
- **Building**: 1 · Boxy, 1 floor / 2 · Boxy, 1 floor
- **Wing 1 door leads to**: No room
- **Joins** (`buildings[].wings[].side`): Left side `left`, Right side `right`, Back `back`, On the roof `top`
- **Shutter** (`buildings[].wings[].shutter`): None `none`, Open `open`, Closed `closed`
- **Garage leads to** [with Add a building: Garage]: No room
- **Bay 1 leads to** [with Add a building: Auto shop]: No room
- **Door left leads to** [with Add a building: Japanese school (anime)]: No room
- **Door right leads to** [with Add a building: Japanese school (anime)]: No room
- **House 1 door leads to** [with Add a building: Terraced row]: No room
- **Flat 201 leads to** [with Add a building: Walk-up flats]: No room
- **Gate leads to** [with Add a building: Walled fort]: No room
- **Back door leads to** [with Back door]: No room
- **Left door leads to** [with Left side door]: No room
- **Right door leads to** [with Right side door]: No room
- **One window** [with Dark glass]: 1 · front, ground floor / 2 · front, ground floor / 3 · back, ground floor / 4 · back, ground floor / 5 · left, ground floor / 6 · left, ground floor / 7 · right, ground floor / 8 · right, ground floor / 9 · front, floor 1 / 10 · front, floor 1 / 11 · back, floor 1 / 12 · back, floor 1 / 13 · left, floor 1 / 14 · left, floor 1 / 15 · right, floor 1 / 16 · right, floor 1
- **Its look** (`buildings[].windows.picks[].look`) [with Dark glass]: As the building, Dark glass `glass`, Plain glow `glow`, Curtains `curtains`, Blinds `blinds`, Dirty glass `dirty`
- **Its light at night** (`buildings[].windows.picks[].lit`) [with Dark glass]: As the building, Always lit, Always dark
- **Wing 1 gate leads to** [with Form: Walled compound]: No room
- **Wing 1 garage leads to** [with Ground floor: Garage (roll-up door)]: No room
- **Wing 1 bay 1 leads to** [with Ground floor: Service bays]: No room
- **Wing 1 back door leads to** [with Back door]: No room
- **Wing 1 left door leads to** [with Left side door]: No room
- **Wing 1 right door leads to** [with Right side door]: No room
- **One window** [with Dark glass]: 1 · back, ground floor
- **Its light at night** (`buildings[].wings[].windows.picks[].lit`) [with Dark glass]: As the building, Always lit, Always dark
- **Back gate leads to** [with Back gate]: No room
- **Left gate leads to** [with Left side gate]: No room
- **Right gate leads to** [with Right side gate]: No room
- **Wing 1 back gate leads to** [with Back gate]: No room
- **Wing 1 left gate leads to** [with Left side gate]: No room
- **Wing 1 right gate leads to** [with Right side gate]: No room
- **Sliders**: Across 0m to 27m, Back to front 0m to 28m, Width 3m to 40m, Depth 3m to 40m, Floors 1 to 30, Floor height 2.6m to 4.5m, Terraced houses off to 8, Pavement round its lot none to 6m, Fence out from its walls 0.5m to 8.0m, Along to the right -20m to 20m, Back from the middle -20m to 20m, Doors along the front 17m left to 17m right, Back from the front -20m to 20m, Lit at night 0% to 100%, Doors along the front 2.5m left to 2.5m right
- **Colours of your own**: Wall colour, Trim, Doors and frames, Roof colour, Curtains and blinds
- **Also**: Back door, Left side door, Right side door, Sign board, Rooftop clutter, Awning, Arched doors, Deck along the front, Beam ends, Timber framing, Air-conditioning units, Fire escape, Big screen, Side stairs to the walkways, Stairs up to the roof, Lit band round the roof, Fence round the roof, Dark glass, Plain glow, Curtains, Blinds, Dirty glass, A way in at its front, Windows lit (night), Add a wing, Remove building, Remove wing 1, Clock tower, Corner towers, Back gate, Left side gate, Right side gate, Remove wing 2, Boarded over, A gate at its front

### Page Buildings: Sign picture (`buildings[].signPicture`) [with Add a building: Corner shop]

- Blank
- Fish `fish`
- Noodle bowl `noodles`
- Burger `burger`
- Pizza slices `pizza`
- Bread `bread`
- Doughnuts `doughnuts`
- Ice creams `ices`
- Coffee cup `coffee`
- Fruit `fruit`
- Chilli `chilli`
- Flowers `flowers`
- Plants `cactus`
- Tyres `tyres`
- Spanner `spanner`
- Hammers `hammer`
- Key `key`
- Bicycle `bicycle`
- Skateboard `skateboard`
- Guitar `guitar`
- Records `records`
- Cassettes `tapes`
- Game pad `gamepad`
- Televisions `televisions`
- Cameras `cameras`
- Dice `dice`
- Bowling `bowling`
- Scissors `scissors`
- Boots `boots`
- T-shirts `shirts`
- Glasses `glasses`
- Washing `washing`
- Tooth `tooth`
- Cat and paws `paws`
- Books `books`
- Spray cans `paint`
- Bed and moon `bed`

## Page Surroundings

- **Backdrop** (`backdrop`): None, Far hills `hills`, Wooded hills `woodedHills`, Mountains `mountains`, City skyline `skyline`, Harbour `harbour`, Desert rocks `mesas`
- **Wires** (`wires`): Off, On
- **Add a wall** (`linings[].kind`): Wall of cedars `cedars`, Cut rock face `rock`, Wall of dark pines `pines`, Earth bank `bank`
- **Kind** (`linings[].kind`): Wall of cedars `cedars`, Cut rock face `rock`, Wall of dark pines `pines`, Earth bank `bank`
- **Colourway** (`linings[].colourway`): Original, Blue cedar, Gold cedar, Plum dusk, Frosted mint, Sandstone `sandstone`, Blue slate `slate`, Red canyon `canyon`, Chalk `chalk`, Rust and sky `rustSky`, Bubblegum chrome `bubblegum`, Grape soda `grapeSoda`, Mustard wood-panel `mustardPanel`, Mall teal `mallTeal`
- **Side** (`linings[].side`): Left `left`, Right `right`
- **Wall**: 1 · Wall of cedars, street 1, left / 2 · Cut rock face, street 2, left / 2 · Wall of cedars, street 1, right / 2 · Cut rock face, street 1, right / 2 · Wall of dark pines, street 1, right / 2 · Earth bank, street 1, right / 2 · Cut rock face, street 1, left
- **Along** (`linings[].street`): Street 1 `street1`, Street 2 `street2`
- **Sea level** (`waters[].level`) [with Sea at the back]: From the land, Set
- **Colour** (`waters[].colour`) [with Sea at the back]: Teal `#3E7C8C`, Blue `#3A68A8`, Green `#4A8A6A`, Murky `#6A7454`, Tropical `#2EA6B4`, Night `#2A3E62`
- **Shore** (`waters[].shore`) [with Sea at the back]: The land's own, Pebbles `phPebbles`, Sand `phSand`, White sand `phSandWhite`, Coral sand `phSandCoral`, Rippled sand `phSandRipple`, Gravel `phGravel`, Stony gravel `phStones`, Earth `phDirt`
- **Sliders**: From 0% to 100%, To 0% to 100%, Out from the road 0m to 12m, Height 8m to 18m, Back: how far in 0m to 12m, Depth 0.3m to 4m, Shore width 0m to 5m, Wet sand 0m to 2m, Right: how far in 0m to 12m, Front: how far in 0m to 12m, Left: how far in 0m to 12m, Height -10m to 30m
- **Also**: Sea at the back, Sea at the right, Sea at the front, Sea at the left, Remove this wall, Islets, Headland and lighthouse, Ships, Flat beach, Surf foam, Frozen
