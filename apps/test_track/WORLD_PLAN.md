# The first map, on paper

Working names throughout; the owner names things. Drawn map and views (not in git):
`review/world/world_map.png`, `review/world/world_views.png`. The data, its checks and
the tools that draw both: `tool/world_plan/` (`plan.dart` roads, land, water, places;
`dressing.dart` buildings, objects, what is missing; `world_plan.json` all of it written
out with every street's pieces; `numbers.md` the tables below). Metres, the middle at
0,0, Y up, X east, Z south (north is the top of the map). Traffic keeps left.

## The idea

A small seaside town in a ring of road. The sea is south and east. A highway leaves the
west gate roundabout, climbs north, swings east in one big bend, crosses the top of the
town on a viaduct, dives into a tunnel under the hill and bursts out over the sea at
the cape; the coast road brings it back along the bay. That ring (1.16 km) is the map's
spine: every other loop hangs off it, so you are never lost. Inside it the town steps
up from the beach in three levels, cut by a concrete storm channel; east of the town
a hill carries the pass; behind everything stands the peak (74 m), with no road yet.

Nothing is flat ground with things on it: the town is on steps (3.8 m at the sea, 7.6 m
at the high street, 12 m at the crescent), every street that runs north falls toward
the sea, the highway is seen overhead from every street, and the hill and the peak
close the east. 480 x 384 m, 5 x 4 tiles; 3138 m of road and 1132 m of tracks and paths; land from -3 to 74 m; the lowest road is 2.8 m over the sea.

## Districts

| District | Character | Colours | Landmark |
|---|---|---|---|
| Beach strip | A boulevard along a curved bay: promenade, palms, striped umbrellas, low pastel shops and inns facing the sea. | coral pink, mint, lemon, sky blue, white sand | The jetty with the lifeguard tower; the rock islet off the avenue's end. |
| Town centre | The high street and the plaza ring: dense little city blocks, round white shops, the big screen and the glass tower over the ring. | tangerine, teal, plum, white, hot pink signs | The plaza ring under the big screen and the round glass tower. |
| Terraces | The upper town on stepped ground: dome houses and terraced rows on walls of stone, steep streets down to the sea, the canal between. | cream walls, turquoise roofs, brick red, lilac | The dome complex on the crescent; the home garage beside it. |
| Junction | The highway on its viaduct across the top of the town, the loop ramp round a lone tree, a lot in the shade under the deck. | concrete, sodium orange, yellow and black, grass green | The loop ramp and its tree; the viaduct seen from every street. |
| West quay | A small harbour at the west gate: sheds, containers, the crane, the chimney, the auto shop and the petrol station at the roundabout. | grape, cobalt, tangerine, rust, sea green | The gantry crane and the chimney with its beacon. |
| Cedar side | The west flank of the hill: the pass climbs through tall cedars, walls of trunks on both sides, a pond in the hollow. | deep green, red-brown bark, moss, grey guardrail | The great cedar with its rope and the shrine on the hilltop. |
| Sea-view hairpins | The south flank, open grass and rock: three stacked hairpins facing the sea, the lookout at the top. | sun-bleached grass, pink rock, white rail, sunset | The lookout at the summit. |
| Cape | Sea cliffs under the hill: the highway bursts out of the tunnel into the light and swings round the cape bend above the water. | pink and violet rock, deep sea blue, white, red | The lighthouse; the tunnel mouth in the cliff. |
| Windmill hills | Fields and woods outside the big bend, a windmill on the top, an old barn; the wooded ridge that closes the north. | yellow-green fields, dark woods, mint and coral mill | The windmill. |
| The peak | The high mountain in the north-east: no road yet, a mast on top, the wall behind every view east. | violet rock, dark cedars, pale top | The mast with its red lights. |

Buildings lean on the kit's Round futurist style (white, rounded, domes) in the beach
strip and the terraces, Dense city in the centre and the quay, Storybook on the hills;
colourways are never the muted ones.

## Routes

Times: "raced" is a 150 km/h car using all the grip the bends allow (0.92 g, a kei
car's pull, 0.8 g braking); "by day" keeps to 60 km/h.

| Route | Length | Raced | By day | What makes it fun |
|---|---|---|---|---|
| Town lap | 564 m | 22 s | 35 s | Four streets and the plaza ring: two drops toward the sea, the hump bridge, the long seafront to breathe on. |
| Highway sprint | 742 m | 27 s | 45 s | West gate to the cape: uphill out of the roundabout, the big bend, flat out over the viaduct, the tunnel bend, daylight and the sea, hard on the brakes for the cape bend. |
| The ring | 1160 m | 44 s | 72 s | The sprint and the whole coast road back: the fast lap, and the road every other loop touches. |
| Beach road | 352 m | 14 s | 22 s | The seafront from the cape to the west gate: one long curve round the bay, palms on one side, shop fronts on the other. |
| The pass, up and down | 649 m | 44 s | 47 s | Up through the cedars and the cedar hairpin, over the summit with the whole map below, down three stacked hairpins to the sea; back to the start through the town. |
| The long loop | 2031 m | 102 s | 134 s | Everything once: plaza, hump bridge, the pass up and down, the seafront, the west gate, the highway and the tunnel, the cape bend, and up the avenue home. |

The bends, from the cars' own numbers: the big bend (105 m) holds 111 km/h and the
tunnel bend (115 m) 116, so the slow cars take them flat and the fast ones (162) lift;
the cape bend (60 m) holds 84 after the longest straight, the one big braking point;
the loop (30 m, 270 degrees with the avenue's curve) and the four hairpins (14, 14, 14
and 12 m: 37 to 40 km/h on grip) sit at and under the measured drift radius (30 to
43 m at 60 km/h), so they are drift corners by nature. Town corners are right angles
taken at 40. Steepest street 11.9% (the kit allows 12).

Where the car goes light (a slope that falls away; air time at 50 / 80 km/h):
the avenue's drop 0.34 / 0.54 s, the upper drop 0.23 / 0.36 s, East street's two
0.29 / 0.46 s and 0.24 / 0.39 s, the two hump bridges 0.48 / 0.77 s (7 m / 17 m of
flight). No junction lies inside a landing.

## How you learn it

- **One ring, two cross streets.** The avenue (north-south) and the high street
  (east-west) cross at the plaza ring; both end on the ring road or the pass.
- **Something to steer by at the end of every road.** South: the sea and the islet.
  North: the viaduct. East: the hill, and the peak with its mast. West: the chimney's
  beacon and the crane. The lighthouse is seen from the whole seafront and straight
  ahead out of the tunnel.
- **Each district has its own colours and its own ground**: pastel and sand, tangerine
  and teal on slabs, cream and turquoise on walls of stone, concrete and sodium light,
  cedar dark, bleached grass and pink rock.
- **Day work teaches night routes.** Deliveries go to the lighthouse, the windmill,
  the shrine, the jetty and the dome complex: each lies at the end of a track or a
  shortcut that later wins a race or loses the police.

## Shortcuts and secrets

| | What |
|---|---|
| Back lane | A paved alley behind the seafront shops, from West street to East street: crosses the avenue and the channel (a low flat bridge), market crates stacked across it to smash through. |
| Storm channel | The canal is a concrete channel with a trickle of water: drive down its bed from the lot under the viaduct to the beach, under three bridges. |
| Beach run | The hard wet sand along the waterline, from the slipway at the quay to the ramp at the east end: slower, but no traffic and no kerbs. |
| Cedar cut | A dirt chute between the two legs of the cedar climb: cuts the cedar hairpin (about 120 m of road for 30 m of dirt). Steep: easy down, a scramble up. |
| Goat track | Straight down the open slope from the top leg to the middle leg of the sea-view hairpins: cuts the middle hairpin. |
| Lighthouse track | A gravel track from the coast road out to the lighthouse: a place to find, and where the cliff jump lands. |
| Mill lane | From the corner of West street under the big bend (an underpass in the embankment) and up to the windmill and the old barn. |
| Ridge track | From the windmill along the wooded ridge behind the highway to the loop: the only way from the west of the town to the junction that touches neither the avenue nor the highway. |
| Slipway | The boat ramp from the quay yard down onto the sand. |
| Shrine path | From the upper leg of the cedar climb to the hilltop: the great cedar and the shrine. |
| J1 Cliff jump | Off the outside of the bottom hairpin, over the coast road, down onto the lighthouse track. |
| J2 High street hump | The hump bridge over the channel: a hop at 50 km/h, a flight at 80. |
| J3 Crescent hump | The second hump bridge, on the crescent. |
| J4 Avenue drop | Downhill the avenue falls away at 12%: the sea fills the windscreen and the car goes light. |
| J5 Upper drop | The same from the upper avenue onto the plaza level. |
| J6 Quay ramp | A steel loading ramp in the yard, pointed over a row of containers. |
| J7 Sea wall kicker | A plank ramp at the east end of the promenade, off the sea wall onto the sand. |
| Half-built bridge | At the cape, a road end over the sea behind a hoarding: where the map grows to an island later. |
| Old barn | By the windmill: a hideout now, a second garage later. |

## Day and night

| When | What | Where |
|---|---|---|
| both | Home: Home garage | Terraces [50, -58] |
| day | Service: Auto shop | West quay [-178, 139] |
| both | Service: Petrol station | West quay [-226, 80] |
| day | Shop: Scrap and parts yard | West quay [-228, 132] |
| day | Work: Delivery depot | West quay [-218, 168] |
| day | Shop: Car lot | Town centre [-112, 6] |
| day | Shop: Plaza shops | Town centre [-38, 2] |
| day | Taxi: Taxi rank, plaza | Town centre [-78, 36] |
| day | Taxi: Taxi rank, beach inn | Beach strip [10, 92] |
| day | Taxi: Taxi rank, lookout | Sea-view hairpins [158, 30] |
| day | Work: Delivery: lighthouse | Cape [204, 156] |
| day | Work: Delivery: windmill | Windmill hills [-186, -118] |
| day | Work: Delivery: shrine | Cedar side [150, -14] |
| day | Work: Delivery: jetty kiosk | Beach strip [-96, 112] |
| day | Work: Delivery: dome complex | Terraces [10, -68] |
| night | Car meet: Car meet under the viaduct | Junction [-96, -86] |
| night | Car meet: Lookout meet | Sea-view hairpins [152, 30] |
| night | Car meet: Quay meet | West quay [-210, 146] |
| night | Race start: Start: seafront sprint | Beach strip [-170, 110] |
| night | Race start: Start: town lap | Town centre [-20, 21] |
| night | Race start: Start: the ring | Junction [-200, 60] |
| night | Race start: Start: the pass | Cedar side [70, 26] |
| both | Hideout: Old barn (a second garage later) | Windmill hills [-200, -128] |
| night | Hideout: Shed with walls that break | West quay [-226, 150] |
| both | Hideout: Pond clearing | Cedar side [84, -6] |
| both | View: Lookout | Sea-view hairpins [156, 31] |
| both | View: Lighthouse point | Cape [208, 162] |
| both | Later: Half-built bridge to the island (later) | Cape [226, 96] |

Drift spots: The loop (30 m); Cape bend (60 m); Cedar hairpin (14 m); Top hairpin (14 m); Middle hairpin (14 m); Bottom hairpin (12 m); Plaza ring (14 m); Quay yard (12 m); Big bend (105 m).
Police chases live on the ring; the ways to lose them are the channel, the back lane's
crates, the beach run, the mill lane and ridge track, the quay's shed and the two cuts
on the pass. Lamps, lit windows, the screen, the lighthouse, the beacon and the mast
carry the night; what is lit when stays the game's choice.

## What each tile holds

Rough triangles count today's exported costs (land 18,500 a tile, a two-lane street
130 a metre, the highway 190, a building 900, an object 350): the busiest stay under
100k only if roads get lighter.

| Tile | Holds | Road | Buildings | Objects | Triangles |
|---|---|---|---|---|---|
| 0_0 | Windmill hill, ridge woods | 0 m | 1 | 1 | 20k |
| 1_0 | Ridge woods, ridge track | 66 m | 0 | 41 | 41k |
| 2_0 | The loop and its on-ramp | 248 m | 0 | 14 | 47k |
| 3_0 | Ridge and the foot of the peak | 38 m | 0 | 0 | 21k |
| 4_0 | The peak | 0 m | 0 | 24 | 27k |
| 0_1 | Big bend, mill lane, fields | 144 m | 1 | 44 | 57k |
| 1_1 | Viaduct, meet lot, upper town west | 304 m | 10 | 29 | 79k |
| 2_1 | Junction, crescent, upper town east, home | 320 m | 10 | 14 | 74k |
| 3_1 | Tunnel mouth, cedar climb, hilltop shrine | 260 m | 3 | 32 | 84k |
| 4_1 | Tunnel, east cliff | 110 m | 0 | 12 | 44k |
| 0_2 | Highway west straight, petrol, West street | 178 m | 1 | 14 | 56k |
| 1_2 | High street west, plaza ring, lower town | 232 m | 17 | 30 | 74k |
| 2_2 | High street east, East street, channel | 188 m | 16 | 20 | 64k |
| 3_2 | Summit, lookout, sea-view hairpins | 200 m | 4 | 27 | 61k |
| 4_2 | Tunnel exit, cape straight and bend | 206 m | 1 | 14 | 60k |
| 0_3 | West gate, quay | 214 m | 5 | 35 | 56k |
| 1_3 | Seafront, jetty, beach | 98 m | 0 | 65 | 32k |
| 2_3 | Seafront, channel mouth, bay | 110 m | 0 | 82 | 39k |
| 3_3 | Foot of the pass, cliff jump, cape track | 170 m | 1 | 35 | 40k |
| 4_3 | Lighthouse, cape head | 74 m | 1 | 6 | 33k |

Views close themselves: the cedar climb between walls of trunks (40 to 60 m in view),
the tunnel, the town's blocks, the viaduct's deck and the hill hide most of the map
from any one spot. The open views are the summit, the seafront and the viaduct: cheap
ones, mostly sea, sky and far tiles.

## How it grows

This map is the south-east corner of the bigger world; the sea stays south and east.
- **West:** the west gate has a closed arm (road works): the coast road and the highway
  go on, to docks and an industrial district.
- **North:** over the ridge behind the loop (the avenue's curve gets a fourth way) to
  forest and farm valleys; the ridge track is the first hint.
- **Up:** a road from the pass's summit to the peak and its mast, the long touge.
- **East:** the half-built bridge at the cape, to an island.
Heights and the ring's ends were chosen for it: the west arm leaves level at 4.6 m.

## The exact numbers for what is being made

Generated by `tool/world_plan/plan_test.dart` (also in `tool/world_plan/numbers.md`).

**Banked bends** (outside up; eased in before the bend starts and out after it ends; stations are metres along the street from its start)

| Bend | Street | Radius | Turns | Angle | From station, place | To station, place | Eased over |
|---|---|---|---|---|---|---|---|
| Big bend | highway | 105 m | right | 6° | 85, [-200, 13] | 247, [-95, -90] | 30 m |
| Tunnel bend | highway | 115 m | right | 5° | 445, [102, -90] | 623, [215, 25] | 30 m |
| Cape bend | coast | 60 m | right | 5° | 1, [215, 59] | 87, [162, 117] | 15 m |
| Loop | loop | 30 m | left | 4° | 31, [-23, -100] | 121, [-25, -160] | 15 m |
| Cedar hairpin | pass | 14 m | right | 5° | 92, [104, -39] | 134, [132, -40] | 8 m |
| Top hairpin | pass | 14 m | right | 5° | 218, [166, 22] | 260, [164, 50] | 8 m |
| Middle hairpin | pass | 14 m | left | 5° | 314, [110, 50] | 356, [112, 78] | 8 m |
| Bottom hairpin | pass | 12 m | right | 5° | 388, [143, 78] | 424, [138, 102] | 8 m |

**Bridges** (deck heights are the road's; clear = deck over the land or road under its middle)

| Bridge | Street | From station, place | To station, place | Span | Road width | Deck at its ends | Rise in the middle | Clear under | Piers |
|---|---|---|---|---|---|---|---|---|---|
| Viaduct | highway | 175, [-162, -66] | 337, [-6, -90] | 162 m | 19.0 m | 15.0 / 19.4 m | none | 5.6 m | round, every 24 m |
| High street hump bridge | high_e | 15, [-29, 21] | 25, [-19, 21] | 10 m | 7.6 m | 8.1 / 8.2 m | 0.9 m over the street 10 m either side (crest 8.6 m) | 3.0 m | none |
| Crescent hump bridge | east | 210, [-19, -50] | 220, [-29, -50] | 10 m | 7.1 m | 12.8 / 12.6 m | 0.9 m over the street 10 m either side (crest 13.0 m) | 3.0 m | none |
| Stream bridge | pass | 75, [103, -22] | 85, [104, -32] | 10 m | 7.1 m | 15.4 / 16.2 m | none | 2.0 m | none |
| Low bridge | path lane | [-29, 80] | [-19, 80] | 10 m | 4.0 m | 4.1 / 4.1 m | none | 2.2 m | none |
| Underpass | path mill_lane under highway | [-162, -44] | [-172, -62] | 20 m | 4.5 m | lane at 9.5 m, highway over it at 13.5 m | none | 3.0 m | a concrete frame |

**Retaining walls** (the line is the foot of the face; a wall "along" a street stands that far out from its middle on that side)

| Wall | District | Line | Length | Height start / end | Faces | Finish | On top |
|---|---|---|---|---|---|---|---|
| Sea wall under the promenade | beach | coast, left side, 7.1 m out, station 149 [100, 122] to 412 [-160, 109] | 263 m | 1.8 / 1.8 m | the sea | cast concrete, coping | tsRailing |
| Terrace wall, lower town west | centre | [-143, 45] to [-66, 45] | 77 m | 2.4 / 3.4 m | south | stone, coping | tsRailing |
| Terrace wall, lower town east | centre | [-50, 45] to [-30, 45] | 20 m | 3.4 / 3.4 m | south | stone, coping | tsRailing |
| Terrace wall, upper town west | terraces | [-143, -5] to [-66, -5] | 77 m | 1.6 / 3.0 m | south | stone, coping | ntHedge |
| Second terrace wall, upper town west | terraces | [-138, -30] to [-66, -30] | 72 m | 1.5 / 1.5 m | south | stone, coping | ntHedge |
| Terrace wall, upper town east | terraces | [-12, -5] to [30, -5] | 42 m | 2.6 / 2.6 m | south | stone, coping | tsRailing |
| Under the summit road and the lookout | seaview | pass, right side, 4.2 m out, station 194 [142, 17] to 226 [173, 25] | 33 m | 2.0 / 3.5 m | south | stone, coping | guardrail |
| Under the top leg | seaview | pass, left side, 4.2 m out, station 255 [170, 49] to 318 [107, 51] | 63 m | 3.0 / 4.0 m | south | stone, coping | guardrail |
| Under the middle leg | seaview | pass, right side, 4.2 m out, station 349 [105, 76] to 390 [145, 79] | 41 m | 4.0 / 3.0 m | south | stone, coping | guardrail |
| Under the bottom leg | seaview | pass, left side, 4.2 m out, station 417 [145, 101] to 464 [98, 102] | 48 m | 3.0 / 1.5 m | south | stone, coping | guardrail |
| Between the big bend and its on-ramp | junction | ramp_a, right side, 2.4 m out, station 91 [-149, -57] to 128 [-176, -34] | 36 m | 3.0 / 0.3 m | south-east | cast concrete | guardrail |
| The channel's own sides | terraces | [-24, -76] to [-24, 99] | 175 m | 3.0 / 3.0 m | both, into the channel | cast concrete, sloping 60 degrees | tsRailing |

## What the Room Creator lacks for this plan

Most important first. Checked against the catalogue: traffic lights (`sfTrafficLight`),
the fuel pump (`wkFuelPump`), the reflector marker post and the straight level tunnel
(`rdTunnelMouth`, `rdTunnelBore`) exist and are used.

| # | What | Size | Where | How many | Why it matters | Instead, if it is not made |
|---|---|---|---|---|---|---|
| 1 | The sea: open water out to the world's edge and on to the horizon | the whole south and east: about 480 x 60 m inside the map, level 0, bed to -3 m; beyond the edge a sea backdrop with a far horizon and two or three far islands | south of the shoreline and east of the cape (plan: shore, eastShore) | 1 | The beach, the cape bend and the view down every street that falls south end in it. Lakes are rounded pools inside one area and backdrops are land. | A very large lake with a flat sand shore, cut by the edge, and the Harbour backdrop on the south and east. |
| 2 | A highway tunnel: a tunnel as "under it" for street pieces, curved and sloping | 185 m long on a curve of 115 m radius, falling 3.9%; bore for a divided four-lane road (19 m clear wide, 5.5 m high) or two bores of 9 m; lamps along the crown, lit by day; two mouths set in rock | highway, from [124, -87.5] to [209.4, -10.5] | 1 | The highway sprint ends in it and the ring closes through it; the hill and the pass lie on top. The tunnel there is: 8 m sections, level and straight, two lanes. | With today's tunnel (rdTunnelMouth, rdTunnelBore: straight, level, 9 m inside): two bores side by side, 50 m long, the two ways parting 5 m before them; both bends outside in open rock cuttings and tightened to 80 m (97 km/h, not 116). The corners are in plan.dart, tunnelWithTodaysPieces. The long lit bend in the dark is lost, the ring still closes. |
| 3 | Land above 30 m and a world bigger than one area | heights -3 to 74 m; 480 x 384 m; 15 streets and 2 roundabouts, up to 32 pieces a street, about 75 buildings, about 500 objects, 10 paths | the whole map | 1 | Today: land -10 to 30 m, 12 streets, 24 pieces, 48 buildings, 200 objects, 12 paths an area. | Lower the peak to 30 m (no road goes there). (Being made: land from -50 to 250 m, counts that grow with the ground.) |
| 4 | Banked street curves | 3 to 6 degrees, outside up, eased in over 15 m | big bend, tunnel bend, cape bend, the loop, the four hairpins (plan: streets[].banking) | 8 | A banked bend reads as a bend from far off, holds a slide and makes the highway bends flat out. Only race tracks bank. | Flat: every bend already holds its speed on grip unbanked. |
| 5 | Slip roads that leave or join a curve, and at a bridge | ramp_a joins the inside of the big bend (radius 105 m); the loop leaves the highway 4 m past the viaduct's east end | ramp_a end [-177, -32]; loop start [-54, -100] | 2 | Slip roads are only shown beside a straight road on the land. | ramp_a as a T onto the highway where the bend ends. |
| 6 | Retaining walls along a street on a slope | 1 to 6 m high, following the road, stone or cast concrete with coping, on the downhill side (holding the road up) as well as the uphill side | the sea-view hairpins (about 260 m), the terraces of the upper town (about 200 m), the sea wall along the promenade (300 m, 1.8 m high, steps down every 60 m) | 3 | Stacked roads 28 m apart with 6 to 8 m between their heights cannot be banks of grass at that slope; walls are what makes a hill town and a touge look built. Levels are square to the map and cut rock is uphill only. | Cut rock faces uphill, steep banks downhill; levels with walls for the sea wall where it runs straight. |
| 7 | A concrete storm channel | 9 m wide at the top, 5 m bed, 3 m deep, sloping sides a car can climb at its ramps, a 2 m trickle of water down the middle; 200 m; three ramps in | path channel, x -24 from z -76 to the beach | 1 | The best shortcut in the town and what the hump bridges cross. Rivers dig a natural bed with a shore. | A river with a concrete-painted shore 3.5 m wide, and levels with walls beside it. |
| 8 | Hump bridges | 10 m span, 7 m road, arched 0.9 m, low stone or painted steel sides | high street [-24, 20.8], crescent [-24, -50]; a flat low one on the back lane [-24, 80] | 3 | Small jumps in the middle of the town. | Bridge pieces that climb and fall (9%), flat deck. |
| 9 | A viaduct look for long bridges | 170 m, deck 19 m wide, 4 to 7 m over the land, round piers every 24 m, a solid barrier with lamps on it, a dark underside with lamps for the lot | highway from [-163, -67] to [-6, -90] | 1 | It is seen from every street of the town and the car meet is under it; today a bridge is marked when over 30 m without a pier and has low parapets. | Bridge pieces as they are, 28 m each. |
| 10 | A lighthouse | 5 m across at the foot, 20 m high, a turning lamp at night, red and white bands as colourways | [208, 162] | 1 | What you see ahead coming out of the tunnel and from the whole seafront. | The factory chimney in white and red with its beacon. |
| 11 | A petrol station's canopy and pump islands (the pump is there: wkFuelPump) | canopy 12 x 8 m, 5 m high, on four posts, lit underneath; two kerbed islands 6 x 1.2 m for two pumps each; a price board with a picture slot, no words | [-226, 80] at the west gate; later one a district | 1 | A place every car game needs: fuel, a meeting point, a light at night. | A workshop building with a flat roof on posts. |
| 12 | Sea cliffs and high rock | faces 10 to 20 m high, 8 m sections that follow the land and the shore, a wet dark foot; two sea stacks 6 and 9 m; a rock islet 14 m across with a pine | the cape's east and south shore (about 230 m), over the tunnel's east mouth, the islet at [-58, 166] | 30 | Cut rock faces stop at 9 m and follow streets only. | Cut rock faces in two steps, boulders at the foot. |
| 13 | Corner mirrors, and reflecting posts set out along a street's bend | a round mirror 0.8 m on an orange 2.6 m post; the reflector and marker post are there (track kit): wanted is "line it with" for them, every 8 m on the outside of a bend | the pass (4 mirrors, about 90 posts), the loop and the cape bend | 4 | They draw the line of a bend at night, when the pass is raced. | The track kit's marker posts and chevron boards. |
| 14 | A mast | lattice, 4 m foot, 28 m high, red lamps | the peak [186, -136] | 1 | Marks the peak at night from everywhere; the far end of a later road. | The factory chimney, or nothing. |
| 15 | An underpass through an embankment | 4.5 m wide, 3 m high, 20 m long, a concrete frame | mill lane under the big bend, about [-168, -56] | 1 | The secret way out to the windmill. | Start the viaduct 20 m earlier and pass under its first span. |
| 16 | Lighter roads | about 130 triangles a metre of two-lane street with pavements today (Town streets: 36,000 for 270 m) | every street | 1 | With 3.1 km of road the streets alone are 300,000 triangles; a tile with 250 m of road is over half its budget before anything stands on it. | Fewer rows across the road and no triangles without area (EXPORT_ISSUES 5 and 12). |

## Checked with numbers

`flutter test tool/world_plan/plan_test.dart` fails if any of these does not hold:
every bend holds its street's speed on 0.92 g; no slope over 12%; every curve between
6 and 250 m radius; corners' curves do not overlap; every end lies on the street or
ring it joins, at its height; where streets cross they meet level or pass at least
4.5 m apart on a bridge; no two streets run into each other; no road under 2.5 m over
the sea; at least 6 m of hill over the tunnel (10.4 m); no building on
a road, on a ring or across a tile line; no tile over 100k rough triangles; no more
than 3.2 km of road. Not done: the game's own physics has not driven these lines; the
times come from the measured grip and top speeds.
