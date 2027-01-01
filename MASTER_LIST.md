# MASTER LIST: finishing the asset creator suite (APPROVED by the owner 2026-12-16)

THE one list. Read before starting and after finishing every task. Nothing off
this list is started until it is all finished. Each step still needs the owner's
yes, one at a time.

What this session does: finish the creators (Character, Item, Room, Outdoor,
Monster, Weapon, Effects, Game UI...) until they can make every asset a full
PS2/Dreamcast-era 3D JRPG needs. The JRPG itself (game code, rules, story,
soundtrack) is made in ANOTHER session from this repo; nothing about the game
is built here. References come from the Photo World repo
(westonuchiha-code/Photo-game). Everything already built is left off.

## ORDER FROM HERE (owner, 2026-12-25, verbatim: "I'm not will not add anything else for right now just finish all the stuff that's currently running then we'll tackle the six things you just listed and then we'll tie up any Loose Ends we might have and then we might start adding new stuff")
1. Finish everything running now (car parts 10m5, car paint/windows, lighting, skirt faults, realistic shoes/clothes, posters).
2. The six left: garage set and decorations (10j3, owner photos first), arcade and lobby objects (14a, ✅ done), more weapon families (15, owner ideas), more monster types (16, owner picks), boss monsters (17), realistic hair (10n3, last).
3. Loose ends. 4. Only then new things.

**THE STANDARD IS A PLAYSTATION 2 GAME, NOT PERFECT (owner, 2026-12-27, verbatim):** "You need to make sure it's not making changes like that if there's a change that needs to be made you need to be making that change all it's supposed to be doing is making clothes and do the things that are directly related to making clothes. There's no reason why it should have been changing a pose and not every pose is going to be perfect with every single thing that's just not how this is going to work you can't test every single thing against every single thing cuz some things aren't going to work and you're going to end up getting stuck like you did with the skirt and the Long Jacket working on something for 3 days that doesn't even need to be fixed in the first place. No crossed arm hand whatever you're talking about ever was perfect in a PlayStation 2 game that never happened ... it's fine if it's off a little bit you know a tough few centimeters or clipping in a few cases it's fine as long as it's not like jarring or something that wouldn't have happened in that era ... So we got to pull back the standard like a tiny little bit so you don't end up getting stuck doing nonsense like this again". So:
- A few centimetres off, or clipping in a few cases, is fine. Only what is jarring, or would not have passed in a game of that era, gets fixed.
- Not everything is tested against everything. A test that is red only for something that small gets its limit set to what is there, with a note; no work is started to make it green.
- A helper session does its own job only. A change it thinks is needed outside that job goes to the main session in one line; the main session decides and makes it.

**ASK BEFORE CHANGING A POSE; SMALL ADJUSTMENTS ARE FINE (owner, 2026-12-27, verbatim):** "You don't need my approval for micro adjustments but you definitely need my approval if you're changing a pose cuz the pose is literally a static thing that's one thing, don't over complicate this and try to make a bunch of rules that contradict other rules". Small fitting fixes: just do them, no pictures, no question.

## Steps
Character Creator
1. ✅ DONE (owner OK 2026-12-17; 337cbef..befcbb0) **Every face in the export**: exported characters carry only the neutral face;
   add every mood face and the lip-sync mouths (character_kit's `facePngs`
   exists but the export never writes it).
2. ✅ DONE (equip sets + armour, 2026-12-17) **Clothing as equippable pieces (armour = clothing)**: the owner's idea (2026-12-16): armour is clothing with
    stats. (a) NPC knights/guards are made in the Character Creator with armour on,
    like any outfit; add a few old-school armour pieces + variants (e.g. glass armour)
    as normal clothing options. (b) For player characters, a game must equip and
    unequip clothing: export a bare base body plus each garment as its own piece the
    game can put on, so no character creation moves into the game. ALL clothing and every new
    clothing/item made from now on works this way. One of the most important steps
    (owner, 2026-12-16): a game where you can't equip items and see them on the
    character has a big flaw. NEXT after the faces: a plan first, for the owner's
    approval, then build.
3. ✅ DONE (2026-12-17) **Japanese mannerism moves**: humbler bows, kneeling bow, dogeza, shrine
   clapping, prayer hands, nodding (owner, 2026-12-11; never built).
3a. 🔧 IN PROGRESS (owner 2026-12-23: "start the clothing physics after the bodies are done": resumes when the 10n realistic bodies are finished) (moved to Fable, owner 2026-12-24, verbatim: "We'll Crank It Up to f****** Fable then dude because it's been we've been working on the skirt for a goddamn week it's always causing f****** problems it just needs to get f****** fixed") (cloth bones in every export; now fixing legs through skirts in kicks/jumps/sits, kneeling flare, export size) **Clothing physics for every move** (owner, 2026-12-17: "we need to make sure all the
   clothing looks good doing this... if someone was trying to make a more modern game with
   this they would run into way more problems"): long and loose clothes (coats, skirts, baggy
   trousers, capes...) get hidden cloth bones and a simple physics pass that keeps the cloth
   off the legs and body, on every move and every base; baked into every exported move (old-school
   games need nothing more) and the cloth bones + swing settings exported for games that run
   their own live physics. Replaces per-move drape patches. Must also bring the stage-only drape/knee bend
   (393a7d2) and climb cloth fixes into the export.
   Must cover (climb agent's findings): linked cloth (points don't split when a knee is high), more
   rows/columns on coat_long's skirt and long skirts, cloth over raised knees and feet near hip height
   with foot collision, hide the hem 'shade' underside, no gap beside a lifted thigh, seated cloth on
   the cabin floor; all baked into the export (morph targets per move or cloth bones). Big job: warn the cost first.
   Start after the climbing/ledge moves are finished.
4. ✅ DONE (2026-12-19) **Icons for worn things**: inventory icons for hats, clothes and jewellery
   (icons exist only for weapons and items).
5. ✅ DONE (owner approved 2026-12-20, 4d84b1a + b55b7f7) **Colour variants in the export**: one character or monster, several
   colour/texture sets in the file (for enemy and NPC variants).

Outdoor Creator
6. ✅ DONE (2026-12-20: owner approved the town-edge sample) **Make outdoor areas look good**: one sample area (terrain, nature, paths),
   fixed until the owner approves it. Known: fences/doors ignore terrain height,
   the brush rebuilds on the main thread, Classic draws terrain unsorted.
7. ✅ DONE (2026-12-19: streets 34ddb42; levels, ramps, banks 872a97d) **Roads and streets**: roads, kerbs, pavements, crossings from our asphalt
   textures redrawn in our style.
8. ✅ DONE (owner approved 2026-12-20) **Water**: rivers, lakes and shore on the terrain (only a pond object exists).
9. ✅ DONE (owner approved 2026-12-20; seams fixed 14bc04a) **Building exteriors**: houses, shops, apartment blocks from outside, with
   doors that lead into Room Creator rooms.
10. ✅ DONE (owner approved 2026-12-20, 463bb53: 16 street objects; no newspaper box, phone booth, vending machine or post box: no reference) **Street and outdoor objects**: lamps, signs, bins, bus stop... only after
   step 6 is approved.
10b. ✅ DONE (owner approved 2026-12-21; 9993344, 9040ed0, 88e0016, c4af392) **Beach town set** (owner added 2026-12-21): more palms, beach props (umbrellas,
   loungers, towels, surfboards, life ring, volleyball net, sandcastle, starfish,
   shells), lifeguard tower, pier/jetty with rope and nets, rowboat, beach ground and
   water-edge looks; from review/refs/beach (18 photos), in our Y2K/Dreamcast style.
10d. ✅ DONE (owner approved 2026-12-21; b1623c7) **Car damage states** (owner added 2026-12-21, started now): 4 stages (good, beat
   up, damaged, wrecked) for bumpers, bonnet, boot, doors, wings, windows and lights,
   on all 9 car bodies, each part's stage swappable on its own in the export (games
   damage each part separately: a car "health" you can see).
10c. ✅ DONE (owner approved 2026-12-21; 57245cf, 466b351, 61253dd) **Snowy mountain town** (owner added 2026-12-21; start the moment 10b is done,
   owner's choice): snow settling on everything already made (roofs, ledges, objects,
   trees, ground) plus snow/slush/ice ground, icicles, drifts, snowmen, warm lit
   windows; from review/refs/snow (19 photos), in our Y2K/Dreamcast style.
10e. ✅ DONE (owner approved 2026-12-21; 01516e5, 1252782, 42d22d1) **Snowboards in the skateboard creator** (owner added 2026-12-21; start after 10c is
   approved, owner's choice): snowboard options in the ride creator (board shapes,
   bindings, graphics, colourways), exported like skateboards; from the owner's
   snowboard photos (review/refs/snowboards, 23). One creator, mixed (owner, verbatim):
   "you could be able to use those same shapes and boards and stuff is skateboards as
   well just putting trucks on them, and regular skateboard deck should be able to be
   used like snowboards we just have to add the bendability as well as make them longer
   and perhaps thinner. I don't think that the two are different enough to necessitate to
   different creators, we just have to use our judgment when building so things that
   don't make sense don't end up in the Creator since we're mixing these two but it's
   okay as long as it works and video game logic world". Owner (2026-12-21): "you don't
   have to do the Rope handles, I just want to make sure all the styles are accounted for".
   Owner (2026-12-21): "don't forget that one that's like two skis put together I think
   that was like a prototype for the first snowboard, it would be cool to have a reference
   to that and have some color ways so we can make it look really cool" (the twin-ski
   board photo in review/refs/snowboards).
10f. ✅ DONE (owner approved 2026-12-21; 5ceda67, 46ccb6a) **Skid marks** (owner added 2026-12-21; start after 10e is approved, owner's choice).
   Owner, verbatim: "I'm wondering if we can do tire track skid marks for the cars, some
   way to add skid marks across each different texture, like for instance if it's a grass
   texture maybe we do dirt skid marks but if it's an asphalt texture or a sidewalk texture
   or something we'll do like the generic black rubber coming off skid marks". Plan agreed:
   a skid-mark texture for every ground type, and room/area exports say which mark goes on
   which ground (the game draws the marks as cars drive). Owner, verbatim: "And also
   different types too so like burnout skid marks and breaking Skidmarks Etc". Owner is
   sending skid-mark photos
   (review/refs/skid_marks, 18: braking, yaw, scuff, burnout/oil, ABS dashes,
   tread patterns). Treads first, owner verbatim: "I'm also including some references for
   tread types A lot of these come specifically from Kei cars so they would fit our cars,
   I'm not saying to get rid of any of the current Treads we already have but I think it
   would be interesting to add a few more and then we can analyze all the Treads we have
   before we make the skid marks so that our skid marks match our Tire treads"
   (review/refs/tyre_treads, 11). So: add a few tread patterns to the tyres (keep every
   existing one), then make skid marks that match each tread.
10g. DONE (363f1e2). **Vehicle glass export fix** (owner said "Fix it now", 2026-12-21): the Vehicle
   Creator's .glb has one material, set to alpha blend whenever there is glass, so a game
   draws the whole vehicle see-through. Give the glass its own blend material and keep
   the body opaque, with a test reading the export back.
10h. **Car check-up** (owner said "Start the check-up", 2026-12-21; owner: "Let's go over the
   cars and make sure that there's nothing we need to fix"): render all 9 cars from their
   exports (every angle, day/night, doors and bonnet, damage, drivers, kits, wheels) and
   list anything wrong. No fixes until the owner picks from the list.
   Report done (90fc080 tool; sheets in scratchpad/carcheck). Owner picked: "Seating fit"
   (the seat check refuses drivers whose hands do reach the wheel in the small cars, tall
   knees go through the rim; fix the check and the seat on every body). Not picked: hat
   check, lamp touches, tread look-alikes.
   Seating fix done (13ad452). Then the owner saw the Micro Van has one middle seat and
   the wheel in the middle (my mistake from car step 1). Owner: "Yeah the cars have two
   f****** seats its a kei van, the Vans I'm sent the van's I was sending you are literally
   the same f****** thing as the truck they just are shaped like a f****** van". Fix: two
   front seats, driver on the Kei Truck's side, sized like a kei van.
   Micro Van two seats done (7f7f445). Then the owner: "Fix it" - the seven small bodies go
   to real kei size (3.40 x 1.48 m) like the Tall Wagon and Roadster; driver only, checked
   only on what a player sees (head under the roof, body inside, hands on the wheel; no feet,
   no pedals, no kids); a hat too tall comes off onto the passenger seat. No height cap: the
   Character Creator keeps every height. Running. Left after it: four Micro Van parts that
   broke with the two-seat change (window sticker, roll-cage feet, skid plates, underglow).
10h2. ✅ DONE (owner approved 2026-12-24: "Yes"; 2026-12-23: racing profile in every car and character export + game packs' fit_profiles/racing.json; green/yellow/red with explained conflicts; report tool; feet no longer judged in the seat check) **Fit markers: the software says what works with what** (owner, 2026-12-21: "the
   software would tell it what size characters are the best for the cars and what range you
   can and can't create characters Within, then that way when that game is coming up with its
   own art style and ideas it can make those judgments but it isn't actually locked out of
   anything"; "we want to simplify the work we're doing by not trying so much to get things
   that we will never use to work, and we need to be able to communicate through the software
   that to the AI that are using the software"). Never blocks anything; marks it, in the
   export. It's a profile per kind of game, not item-by-item tags (owner: "it's just a way of
   telling people what things work best with other things, like technically you can put a
   7-ft person in a car but their heads going to stick out the top, and the Creator is able
   to do that as a feature but it also needs to be able to warn the AI or human using it that
   those two things aren't technically compatible. And when we make something reliant on
   compatibility with something else we can keep that in mind."). First: the racing/driving
   profile (which character sizes look right in which cars; hats come off onto the seat).
   Levels (owner, 2026-12-23, verbatim): "a red warning is something that will absolutely look bad and then a yellow warning is something like a small clip somewhere that's very barely barely visible so it technically works, and then like a green that just means there are no conflicts and it works the best. That way each game can make its own choice ... just cuz some things yellow doesn't necessarily mean that you shouldn't use it". Graded by how visible, with each problem's size in the data; explained in MANUAL.md. Feet and pedals never count (also fixed at the root in car_kit's seat check).
   Explained conflicts (owner, verbatim): "make it to where it points out what the conflict is so it's not just like yellow without explaining why ... then we can decide if the yellow is worth fixing until it's green ... it'll help us improve the software over time". Every yellow and red names what clips into what, by how much and where, in plain words; plus a report of all yellows and reds.
10i. **Full car demo in the racing session** (owner, 2026-12-21: "if you wanted to that other
   session we created before that created this sort of mini racing game concept demo we
   could prompt it to make a more full-fledged demo that shows off all the features of
   these cars that way you could use it to more fully test the cars against a real game
   scenario"). Owner's choice: start AFTER the 10h check-up fixes are done and pushed.
   Session "Racing game: test the cars" (session_01TQrqJn7fVjWMJakJZwZkyF; apps/test_track).
   It only uses the exports, never edits creators, reports problems to the main session
   (fixed at the root here). Rough cost: about $30+ of Opus (its last job).
   Now also AFTER 10j-10m (owner added them "before the car demo starts").
Racing / demolition set (owner, 2026-12-21, verbatim: "Yeah let's do all of these but let's
do them one at a time and anything that you will need reference photos for ask me about
that way I can direct the style a little bit with the references I send you"). One at a
time, in this order; ask the owner for reference photos before each that needs them.
10j. **Track kit**: track pieces (curves, banked turns, ramps and jumps, boost pads,
   barriers, tyre walls, start/finish gantry); checkpoints, racing line, laps and respawn
   points in the export; arena pieces (explosive barrels, breakable props). Needs photos.
   Refs: 14 racing game screenshots (review/refs/track_kit; style only, never copy brands,
   banners or cars). Road surfaces come from the Photo World textures and the look we
   already have; no road photos needed.
   DONE (2ab0d37, 3d2f6e8, e8ab1a5). Grandstands were started, then dropped by the owner
   ("Just f****** forget it ... throw it away I don't even want it"); never committed.
10i2. **Car interiors** (owner, 2026-12-21: "I don't think we have much interior customization
   options so I would like interior customization options a bunch of options for the seats like
   materials and colors and patterns. And for the case of the things that don't have seats
   behind the front seats I'd like to be able to customize that interior to, at least like the
   color and maybe you can make it the back half like a camper van or you could put like a bunch
   of tools in the back or maybe it's like a bicycle and some skateboards or something ... you
   could even build one out with like a couch and some carpet lining the inside so and then some
   like little fairy lights ... and the trucks too their beds are always empty and I think that
   you could throw some cosmetic customizations in there too ... And then of course material
   condition as well for the Upholstery and the seats and just the general cosmetic condition of
   the inside so that if you play a game where you're renovating a car you will be able to see a
   difference between a non-renovated interior and a renovated in. it's similarly how we have the
   conditions for damage of the exterior of the car"; confirmed: "yeah that's right"). Three
   parts: seat material/colour/pattern options; what fills the empty back and truck beds
   (colour, camper, tools, bikes and skateboards, couch with carpet and fairy lights); interior
   condition, worn to renovated. Every car. Before the road system (cars are fresh). Needs photos.
   Photos: review/refs/car_interiors (46: seats, dashes, camper builds), review/refs/truck_beds
   (7 loads: parts, ATVs, lumber under a net, crates, hay, sacks, firewood). Part 1 (seats) started.
   Interior condition, no photos (owner: "I don't want you to make the damaged versions look gross,
   just maybe give him a little bit of char if the car is really damaged like maybe they you know
   absorb some smoke ... add some like ripped seams and stuff on seats ... it would be cool to have
   cosmetically damaged versions of everything ... just do common sense cosmetic damage you know
   stuff that's been like heavily used or been in part of an accident or maybe a few stains or
   something, maybe stuff like the stereo missing knobs ... maybe part of this seat is broken I don't
   know you could have to just be sensible and creative").
10j2. **Open-world road system** (owner, 2026-12-22: the racing game session starts building the game once this and 10j4 are done) (owner said "Add, after Track kit", 2026-12-21; owner: "Are
   you also create a modular Road system that would be able to be used to create a intricate
   Road system in an open world game like Grand Theft Auto or some of the open world Need for
   Speed games? Something that could work with a variety of different buildings maybe a
   series or sets of sidewalks and guardrails and street signs and stuff"): build on the
   existing streets (streets.dart and street_*.dart): highways and multi-lane roads, slip roads,
   bridges and overpasses, roundabouts, guardrails, sets of pavements and signs that fit any
   building lot, roads across a whole open world, lane and traffic data in the export.
   Starts after 10j. Refs: 15 pictures of signs and street scenes (review/refs/road_system;
   owner: "This should only be used as references because they are other people's work"):
   study only, never copy their models, text, place names or brands. Signs plus other street
   furniture in them: lamp posts, traffic lights, utility poles, hydrants, post boxes, bus
   shelters, bollards, cones, barricades.
10j4. **Weather and time-of-day assets** (right after the lamp light pools, before the racing game starts; owner, 2026-12-22, verbatim: "I'd like to also add a few
   more things to make the world feel better things like a weather system , puddles of water after
   the rain that maybe reflect light they don't have to reflect like images like a highly detailed
   game cuz we're doing like old school PlayStation 1 Vibes but it would be cool if they kind of
   reflected a little bit of a light around so like if they were in front of a shop with a open
   sign that had a red light like the puddle on the outside of the wet sidewalk would also kind of
   have a tint of red"; "And then obviously a day and night cycle type of thing"; "I'm just having
   you create the assets for all this stuff you don't actually have to create this systems cuz the
   game will do that"). Assets only: wet roads and pavements, puddles tinted by nearby lights,
   rain/sky looks, dawn/day/dusk/night looks, lamps and signs on at dusk, and the data a game
   needs to place and blend them. The weather and the clock themselves run in the game.
10j5. **Fun roads and things to smash** (owner, 2026-12-22, verbatim: "Next we need to make these roads
   more fun like ramps and closed off sections that you can break through and you know interesting
   short cuts maybe we can make some like breakable walls for buildings so you could like smash
   their buildings if you wanted to, destructible fences like metal gated fences as well as like
   wooden like Farm fences and like house you know picket fences, and obviously all this stuff
   would have to be done in multiple states of Destruction"). In steps, each checked by the owner:
   destructible fences (metal gates, farm wood, picket) in several damage states; breakable
   building walls; ramps, closed-off sections to break through, and shortcuts on the roads.
   Reuse the Track kit's ramps and breakable props. Assets and break data only; the game does
   the physics.
10j6. **Popped tyres, rim sparks and their marks** (owner, 2026-12-22, verbatim: "I forgot we should
   also probably do like popped tires as well so like you know tires that are just rims and effects
   where you know like spark effects we could use for the rim scraping against the asphalt and
   potentially different skid marks or different markings we could do if someone has popped
   tires"). Every wheel on every car: a flat tyre and a bare rim; spark effects for a rim on the
   road; rim scrape and flat-tyre marks alongside the existing skid marks (skid_kit). Assets and
   data only; the game decides when.
10j7. **Fire, several kinds** (owner, 2026-12-22, verbatim: "Other just realized fire is probably a
   good thing we probably should make some fire different kinds of Fire too like electrical fires
   gas fires engine fires"). Fire effects as assets: electrical, gas, engine and other kinds, at
   sizes from small to big, that cars, buildings and rooms can use. Assets and data only; the game
   decides when and where.
10j3. **Garage set and garage building** (owner, 2026-12-21: "We need to do some car related
   objects. For room creators are obviously garages are going to be some of the rooms will be
   creating so these will definitely need to be there somewhere"; "we'll probably need to make
   a garage style building too"; on the list below: "that's pretty much what I was asking
   for"; order: "use your judgment" - after the road system). Refs: review/refs/garage_tools
   (25 pictures; shapes only, never brand names or logos). Plain Room Creator models with a
   few colourways each: rolling tool chests and top boxes, pegboard wall with tools,
   workbench with vise, socket-set case and small hand tools, floor jack, jack stands,
   creeper, wheel chocks, two-post car lift, air compressor, oil drain, engine hoist, tire
   changer. A garage building: a small auto shop with roll-up bay doors and a sign band.

10m6. **Blood, mud, bullet holes and paint on the cars; damage on every piece** (owner, 2026-12-27, verbatim: "I just want to make sure as many pieces as possible have all the damage conditions"; "If those parts that never got damaged also never get bloody I'd like you to do the blood stuff for those parts as well ... I definitely want it to have options just in case especially if the game has things like flipping over and stuff"; "it would be fun to do like paint splatter effects like for instance if there was like a barrel full of paint and you drove through it it would like splatter the paint all over your car or all over the pieces of your car"; "Bullet holes would also be good too ... I don't have to be in every single spot but just maybe a few different patterns and amounts of bullet holes on different parts that would be like to be hit with bullets"; "Mud is another thing we could do mud splatters for every single one of these things especially if we do like a derby game"). Inside too (owner, 2026-12-27, verbatim: "Could you also do the blood effects on the inside of the car? I was just thinking we could have a car with a clean exterior but blood just on the interior and that could be used for like a horror game or something, all it would really be is just levels of blood detail on all of the interior designs so just kind of how we have the damaged interior we can have a bloody interior, I think I'm muddy interior would be okay just light on the mud just like give the look like if you had a truck like someone walking in and out of the truck when they're muddy."). Refs: review/refs/bullet_holes/. Cars: main session. Paint and mud splatter patterns and the research on how paint moves (vfx_kit): the Dogs session.
10m7. **More paint jobs** (owner, 2026-12-27, verbatim: "here's some inspiration for more paint jobs"). Refs: review/refs/paint_jobs/ (19). Local agent. DONE: owner approved the 19, 2026-12-28 ("Yeah they're fine").
10m8. **Car weapons and car armour: two new sections of the Car Creator** (owner, 2026-12-27, verbatim: "I'm also including pictures of cars with guns so you can make a few of those as options to start with for if we decide to use that"; "So we could have two new customization things for cars which would be options for weapons and options for armor so we could do you know like reinforce the doors reinforced hood that kind of stuff reinforce windshield with like wire in front of them you know we could do even like reinforced tires if we wanted to make them have like metal studs on them or something I don't know."). Refs: review/refs/car_guns/ (18). After 10m6. A few of each to start with.
10m8b. **Armour to unlock: grades, materials and fun pieces** (owner, 2026-12-27, about the weapons and armour pictures, verbatim: "They look good, i want more though, think about it like a jrpg and come up with different grades and materials and levels of armor that we could put on like imagine if someone was playing a game and they could slowly unlock better and better armor. We could even make probably a few different like car pieces that are just like extra modified versions of those car pieces or just replace them with like riveted hevay metal versions. We could take inspiration from classic like medieval armor and stuff that we could sort of reimagine into different car parts, like a hood made from welded together medieval Shields with like a scrap metal welded coat of arms on it or something you know what I mean? I just kind of want to have a little bit of fun with it and think of just different fun creative pieces we could make that would be fun for someone to unlock in a video game to customize their car with"). Weapons and armour of 10m8: approved by the same message.
    Eight sets, weakest first; every piece can also be mixed freely, in any material, on all nine bodies:
    1. Junkyard: corrugated sheet, pan lids and an old sign welded on; dustbin-lid hubs.
    2. Riveted: whole doors, bonnet and bumpers replaced by heavy riveted plate.
    3. Chainmail: mail hung over the windows and sills under leather straps and studs.
    4. Shield wall: a bonnet of welded medieval shields with a scrap-metal coat of arms; kite shields on the doors; round shields on the wheels.
    5. Knight: fluted plate, a helmet visor over the windscreen, shoulder plates over the wheel arches, a plume on the roof.
    6. Samurai: lacquered plates laced with cord, a horned crest over the roof, a fanged mask on the nose.
    7. Dragon: scales, horns and a jaw for a front ram.
    8. Royal: gilded plate, a crown round the roof, set stones.
    Materials: rust, iron, steel, bronze, blackened steel, lacquer, silver, gold, and a made-up crystal metal; colours changeable. The file gives each piece its set, grade (1 to 8), material and weight as data; what unlocks when is the game's choice.
    Owner's correction on the first pictures of the Shield wall (2026-12-27, verbatim): "I'm not really a big fan of the way you did the Shields and my head I was thinking more like they reshaped a few different fields and welded them together to use as a hood or a door, not that they would just weld them two a hood or a door." So the shields ARE the panel: a few different shields cut, bent and welded edge to edge into a hood or a door, with no car panel behind them.
    Approved as pictured (2026-12-27, verbatim): "this is good and you don't have to fix the doors they're fine I mean it's not exactly what I had in mind but it's good enough for now". No more shape work on the shield hood and doors.
10m9. **Derby and racing extras for the cars** (owner, 2026-12-27, verbatim: "There's a bunch of Derby pictures from video games and from real life and you can take inspiration for more stuff we could do for the cars that would help out in a racing and or Derby Style game."). Refs: review/refs/derby/ (30). After 10m8; first check what the cars already have.
10m10. **Asked in the Dogs session, 2026-12-27; divided by the main session at the owner's request** ("could you like talk to that other session and divide up the work between you it and another session probably just make sure each session is working on the most appropriate thing"). Full words are in the Dogs session's PLAN.md (branch paint-spatter).
    - Dogs session: tyre tracks in mud and paint (done), wall and pavement blood and bloody left and right shoe prints (done), small localized blood on characters in both creators (done, tests running); snow tracks on every ground; "every different type of road sign for North America Europe and also Japan"; cars with feelings (hydraulic emotion animations; six test GIFs wait on the owner) and "a feature to lift or lower your vehicle".
    - Main session: "one or two layers of like frostiness or snowy iciness for the car", with "ice over windshields"; paint splatter on the cars; the car files say a game fades broken parts with one opacity number.
    - Session "Non-anime clothes, shoes, hair, accessories" (session_01TQrqJmcurnUjEJPHDV8uR9, branch nonanime-clothes; made 2026-12-27, waits for the owner's photos). Owner, verbatim: "Basically I'm going to send photos to that session and it's going to create shirts and pants and jackets and shoes and hairstyles and glasses and accessories based on the pictures I send it specifically designed for the non-anime Character Creator and its bodies and proportions". Owner, same day: "make sure that the session I have creating the clothes understands how the anime Creator works with the clothes so it doesn't end up building a whole separate system to do the same thing we already do in the other creator". Then, to that session (18:28 UTC, verbatim, the rule): "I don't want you to use the clothing from the anime creator, we are already on we're making separate clothing for this creator. I just don't want you creating a whole separate system we already have a system in place for putting clothes on a character switching between clothes ... I'm giving it to you cuz I want you to create a like a PlayStation 2 more realistic version of a hat instead of the cartoon one from the anime creator ... a lot of that code is already written and we can just copy it over here from the anime Creator and adapt it for the new bodies or whatever. I just don't want you rewriting code we don't need to be rewriting". So: new garments, the existing code for wearing, switching, colouring and saving them.
      Owner, 2026-12-27 21:37 UTC, verbatim: "I don't know what you're changing about the poses but it looks better before"; "Are you supposed to be making clothes what are you doing dude?"; to the main session: "get this session that's trying to make clothes back on track it was over there like remaking poses and stuff which I never asked it to do". The pose work came from the main session's own request about a hand limit; withdrawn. The poses stay as they were; that session makes clothes only: skirts now, then tops and jackets, shoes, hair and hats, accessories.
10m2. **Taxi and police car parts** (owner, 2026-12-23: from the racing game's vision, apps/test_track/GAME_VISION.md: day taxi jobs, night police pursuits; owner, verbatim: "yes start the taxi and police car parts with Fable"). Parts for every car body in the Car Creator, exported with their data.
10m3. **Parts from the owner's Japan photos** (owner, 2026-12-23: "These are some photos I took when I was in Japan with some cool vehicles in them so maybe we could use them for some inspiration for additional parts and pieces for our creator"; then "add all of them to the list"). Refs: review/refs/japan_vehicles/ (git-ignored; style only, no real logos or names). Every part on every body it fits; each step gets the owner's yes:
   a. Tall box body for the kei truck (mobile-shop box, with side hatch) and a retro front-end kit (ribbed grille panel, round headlamps, chunky bumper) (photo 1).
   b. Business stripe livery along the side, for shop and trade vans (photo 2).
   c. (The three-wheeler itself was built and TAKEN OUT, owner 2026-12-27: "we should just get rid of the three wheeler option stuff"; its add-ons stay on every body.) The show truck's add-ons: big painted art panels on the box, a fancy sign topper over the cab, decorations (ivy, gear sculptures) (photos 3, 4).
   d. Ladder rack over the cab, a guard behind the cab, and a tied-down bed load (paper bundles, boxes, rope) (photo 5).
   Fable approved for these (owner, 2026-12-23, verbatim): "And you can use Fable for the new car stuff".
   Queued (owner, 2026-12-23: "yes queue them after taxi and police"): starts when 10m2 is finished.
10m4. **Car variety check, then more parts** (owner, 2026-12-23: "extra car parts we can add more distinctive features maybe if there's a part we don't have a lot of variation for we could come up with more variations I could send more photos ... fable could probably even go over any problem areas that we have with the Creator when it comes to cars"; plan approved: "yes start that plan"). First a report (every slot's option count, thin or weak slots, problem areas, which photos to ask for); new parts after taxi/police (10m2) and the Japan parts (10m3), each with the owner's yes. First new parts, approved (owner, 2026-12-24): whole new car fronts (asked: big round "frog-eye" lamps, pop-up lamps for the low cars, and so on, with face photos); the owner sent 14 face photos (review/refs/car_faces/, git-ignored; style only, no badges, names or plates) and said, verbatim: "Maybe these can help and if they have any other parts that stand out to you as parts we could incorporate into the Creator I would approve those as well". So: whole fronts on every body (round retro eyes with a chrome bar grille, frog-eye pods, pop-up and cut-in lamp pods, boxy four-lamp and slim modern faces, chrome bumper with overriders, wide-mouth intercooler front), plus the extra parts the photos show (wing-mounted mirrors on stalks, bonnet scoop and vents, wide arch flares, side louvres, whitewall tyres, tall whip antenna, corner indicators in the bumper). Starts after 10m3 b (both are car_kit fronts/kit files).
10m5. **Parts from the owner's 20 Japanese car-culture photos** (owner, 2026-12-24, verbatim: "There are a lot of variety here and a lot of culturally significant thing for Japanese cars and a lot of unique interesting things we can take from these photos and turn into parts for our car creator so be very meticulous about going over these things"; earlier the same day: "if they have any other parts that stand out to you as parts we could incorporate into the Creator I would approve those as well"). Refs: review/refs/car_mods/ (git-ignored; style only, no brands, sponsors or real decals). The full parts list: style kits (bosozoku/kaido racer with takeyari pipes and deppa chin spoiler, itasha wrap using OUR characters' pictures, stance/oni-camber, time attack, kei overlanding) and parts (GT and bed wings, riveted over-fenders, vented carbon bonnet, canards, diffuser, halo lamps, LED strips, light bar, underglow, deep-dish/gold/steel rims, camber and stretched tyres, six wheels, quad/takeyari/side exhausts, exposed intercooler, external roll cage, roof basket, bed rack, recovery boards, roof tent, pop-up camper, tool boxes, gull-wing work box, tonneau cover, colour-shift paint, race livery with numbers, stripes, script decals, bucket seats, windscreen banner). Photos 21-40 added (owner, 2026-12-24, verbatim: "Look over these just as thoroughly I like your list so far but let's continue expanding it"): more kits (Super Silhouette racer, shakotan sedan with itappane and bakkumira, bosozoku van with roof horn fins and airbrush murals, retro van with quad lamps and curtains); every form of takeyari, deppa nose, whale-tail and tall wings, exposed oil cooler, roof mirror ball, dash ornaments, shark-nose lamp covers, louvred bonnet/rear panel/rear window, splitter rods, yellow fog covers, box flares, retro 8/4-spoke and gold mesh rims; paint patterns (polka dots, stars, diagonal stripes, flames, pinstripes, two-tone splits, number boards). Photos 41-60 added (owner, 2026-12-24: "More here to expand the list with"): vanning kit (bubble windows, side pipes, slot mags, murals, candy paint with scallops and lace), long-nose/long-tail silhouette, bosozoku patrol, kei fire/rescue van, old 4x4 van style (as parts on existing bodies), nose spare wheel, air ride, looping intercooler hoses, musical air horns, flag poles, rear window mural, van speaker wall, roof fins on every van, zigzag and belt-line liveries, candy/metal-flake paint. Photos 61-74 added, the last set (owner, 2026-12-24: "The last set of photos."): forward-over-roof, zigzag and clustered takeyari, rainbow horn rack, roof spike crown, tusked front blocks, billboard nose, goal-post wing, lit scrolling windscreen sign, sun visor, bus mirrors, open top (a roof option on the existing bodies), door roundels, tufted custom van interior with checker floor and bed, shakotan rears. Photos 75-94 added (owner: "Fe more"): camper kit (pop-top, high roof, camp interior, roof loads), modern van light strip, Art Deco streamline (speed lines, fender skirts), roof ad sign, cargo box with double doors, radio car antennas and beacon, expedition van, jaw scoops, butterfly rear flaps, rear light bar, front/back rim colours, roof pod, woodgrain panels, side louvres, fat rear arches. Photos 95-102, the final set (owner: "I think this is it."): ice cream van kit, signwriting, corrugated panels, twin rear doors with windows, barn-find patina, 80s van lamp band, three-wheel layout, microcar front. 102 photos in all. Full list: packages/car_kit/CAR_MODS_PLAN.md. Every part on every body it fits. Starts after 10m4's new fronts, one step at a time, each step shown to the owner.
10j8. **Forest and industrial district** (owner, 2026-12-23, plan approved: "yes start that plan"): the two world areas the racing game's vision names that we lack (apps/test_track/GAME_VISION.md: "neighborhoods, beaches, mountains, forests, industrial districts, and city streets designed as enjoyable racetracks first"). First designs (owner, 2026-12-23, verbatim): "The forest and Industrial District both look to plain, they just kind of look like flat ground with stuff placed on them ... I want this to feel like a game where you're really driving around in the world." Refs: review/refs/race_environments/ (20 race-game shots; style only). So the sample areas are rebuilt as real driving places: the road lined and enclosed (barriers, walls, cliffs, dense tree walls, buildings close to the road), backdrops on the horizon, atmosphere and lighting. Owner, verbatim: "if we don't have things that you need to create in order to make a game that looks similar to the game that I'm sending pictures of then we need to make those assets. Now our game has like a little more of a cutesy aesthetic ... but there's no reason why it should be less detailed."
10j9. **Outdoor areas: flaw list against the race-game references, then the fixes** (owner, 2026-12-24, verbatim: "I would like Fable to go over the outdoor areas in the industrial areas just all these areas and point out all the flaws that make it still different from the screenshots, Then we'll start working on that list so we can improve these areas even further. I still think we need a lot of stuff that isn't in these images necessarily and we need to have more variety so that we can improve the scenery"). Fable writes the list (every outdoor sample area against review/refs/race_environments/), plus the pieces and variety the world still lacks; then the fixes, one step at a time. Fixes approved with Fable (owner, 2026-12-24, verbatim: "Yes use Fable for the outdoor fixes"), in order: night lighting, wet roads, shadows, skies, backdrops, each shown before the next.
10k. **Combat and pickups** (BACK BURNER, owner 2026-12-23, verbatim: "I wouldn't worry about combat I think it's mostly going to be racing and upgrading your car and stuff I think there will be like a derby but I think it will be more like crashing but I don't know yet weapons are on the back burner and light combat in general."; not before the car demo): car-mounted weapons (guns, rocket pods, flamethrower, mines,
   rams) and their projectiles; item boxes; health, ammo and boost pickups. Needs photos.
10l. **Wreck and racing effects**: damage smoke and fire, parts breaking off and flying,
   wreck explosion, drift sparks, boost flames, dirt spray, muzzle flashes. No photos (owner,
   2026-12-23: "I don't even know how I would go about sending reference photos for those things";
   built in the style of the approved fire, smoke and sparks). Owner: "Yeah go ahead and use Fable
   for it": Fable makes the looks; Opus after (car_kit parts breaking off as chunks, tests, docs).
   Muzzle flashes wait with combat (back burner).
10m. **HUD, drivers, kart damage**: racing HUD pieces (speed, lap, position, mini-map, item
   slot, health/ammo, countdown); driver moves (lean, look back, throw, spin out,
   celebrate); battle damage for Vehicle Creator karts. Ask for photos (HUD style, karts).
   HUD, owner 2026-12-23: the first look is approved (Street Sticker, f321ef8). Then: "the goal is
   options here we want to give the person creating the game with this software the most options";
   "the whole point is to be able to make like 10 really good distinct Styles and then people can
   mix and match"; "yes that's it, use Fable for the HUD styles". So: 10 styles, each its own visual
   language (lettering, line weight, plates or none, glow, glass, pixel or smooth); every style
   covers every kind of racing information (incl. leaderboard list, progress/distance, drift score,
   fuel/damage, maps flat/tilted/outline/progress line); pieces mix across styles; per piece:
   position, size, see-through, show/hide. Refs: review/refs/hud_styles, review/refs/hud_styles2
   (style only, no logos). Item slot and health/ammo still wait with combat.
   Status 2026-12-23: DONE for the HUD styles: the 10 styles are saved (cb47c34), all 10 browsable
   and exportable on the creator's Game UI page (Racing HUD: Style row), documented in EXPORTS.md
   ("Racing HUD: ten styles") and MANUAL.md section 22, read back by tests. Driver moves and kart
   damage are not part of this.
   Status 2026-12-23: driver moves BUILT, waiting on the owner's look (GIFs sent): lean left/right,
   look back over each shoulder, throw out of the driver's window, spin out, celebrate, in the
   driver's seat of all 9 bodies for every character (car_kit driver_moves.dart); exported as
   carDrive_<body>_<move> clips + driverMoves extras (wheel turn per key, the throw's release), each
   graded green/yellow/red from the seat's own fit markers with its conflicts explained; read back
   by driver_moves_export_test (Juno, Kei, Bo small/middle/tall); EXPORTS.md "Driver moves",
   MANUAL.md. Kart damage not started.
10n. **A second character creator: painted-texture characters** (owner, 2026-12-23, verbatim:
   "there's another look from like the PlayStation 2 where they have like painted faces and I'm
   wondering if we could use the same skeleton and stuff and reuse a lot of the same work we
   already have but also be able to create characters in that style as well without actually
   having to build much new other than like the characters for the new textures for the new
   characters"; on the in-between picture: "This is sort of the middle of the road thing that I
   think is somewhere about halfway between our style and this other Style"; "Okay so if it's easy
   I would like to do that but I want to keep it a little separate so we have our character
   creator that we've already done and then we can call this one something else so it'll still
   be a character creator and it'll have a lot of the same features and do a lot of the same stuff
   but it will be specifically for creating this style instead of the other Style"). Target: the
   in-between look (our proportions, painted face, shading painted into clothes). Same skeleton,
   moves, bodies, clothes and accessories; its own creator with its own name (name later).
   Refs: review/refs/painted_faces (4 early-2000s painted-texture games, 1 in-between; style
   only, never copy characters, faces or logos).
   Owner, 2026-12-23, the real goal (verbatim): "Ideally I would like this character creator to be
   able to create all three different styles ... So when I go to create a character I can pick a
   style first and then go into the customization ... I get all the same options all the same
   Dances all that kind of stuff it would just be a different aesthetic different hair different
   faces on a different model". Three styles in ONE creator: cartoon (ours, Skies-of-Arcadia-like),
   in-between (smaller calmer anime face, moodier painting, new faces/eyes/brows/hair), realistic
   (GTA-era painted real faces, layered clothes, few moods). The repainted cartoon look Fable made
   is wanted as an export option too if cheap ("I would love to have both of these styles").
   Step 1, owner: "yes use Fable to test the first photo": one realistic head from the owner's own
   photo (review/refs/owner_faces, private, never in git).
   Owner after the test (2026-12-23, verbatim): "let's pause the in between style cuz unless work
   there shares work with the work we're doing on the realistic style we should just do one thing
   at a time"; the head is not "anywhere close to looking good enough to be in a game ... the beard
   and hairstyles are too drastically different colors ... the beard looks like bark the hairline is
   wrong and weird ... you're probably going to have to send me a gif of it working, and we after we
   get done with the face we'll probably have to do the body and then we'll have to do a test with
   some of the dances ... we have to prove that it's going to look good before we put a bunch of
   effort into solidifying it". So: a PROOF first, in steps: face good enough (+ GIF), then body,
   then a dance test; only then decide if it becomes part of the creator. In-between style paused.
   Fable for the realistic style (owner, 2026-12-23, verbatim): "while we're building this realistic
   Creator use Fable whenever it would be significantly beneficial so that we can make sure it looks
   the best we can make it". Standing yes for Fable on the realistic style's looks only; Opus still
   does tests, docs and plumbing; each step still gets the owner's yes.
   Base head approved (2026-12-23, verbatim): "This looks pretty good now build the whole body, we
   should also do a female so we need to do a male and female. Just the basic body and just will do
   them with underwear like we did the other Style ... Obviously the clothes and stuff should be
   equippable and the hair too so it should all work just like the Creator works for the other style
   ... fully build out the mail body and then also do a female body no hair just the basic body
   template and some underwear ... Obviously it'll work with sliders and everything just like the
   other one does". Refs: review/refs/realistic_body/ (git-ignored). Next: male + female bodies in
   underwear on the same skeleton, sliders, then the dance test.
   Faces (owner, 2026-12-24): the realistic style uses the SAME face system as the cartoon style ("this is just a second style for the Character Creator we already have"): mix-and-match eyes, brows, mouths, every expression, lip-sync shapes (English and Japanese). Refs: review/refs/realistic_body/faces/ (git-ignored). Owner: "Those faces sheets are mine, some of them are actually me, They were generated by chat GPT". The owner allows them in the repo, knowing it is public (owner, 2026-12-24, verbatim: "you're allowed to put the in the repo it's fine I don't care I'm the basis for some of these characters it's fine"; asked if sure since the repo is public: "Yeah that's fine"). So the face job may use these sheets directly as the realistic style's parts (each file under 5 MB), or draw from them where that works better. Starts after the waist/hip/crotch rebuild.

10n1b. **Better skin and faces for the non-anime people, with textures the owner has GPT repaint** (owner, 2026-12-28, verbatim: "since GPT seems to be pretty decent at making textures if there's anything else you want me to have it remake send me the textures and I can send it to it"; "I want to continue working GPT so if you have more things you'd like it to work on for you let me know and pass me a zip to hand over"; "We could also expand the expression and also ask for like transition in between Expressions so we can make a more robust face system"; "the faces seem to hop around and feel a little jarring so I think a little few more Transitions and a variety of different faces could go a long way").
   - Done: men's own mouths (three sheets), in the export.
   - Being made (branch better-skin): repainted skin on both bodies, ears, hands and scalp, guided by the repainted sheets ("Oh yeah go ahead"); and a "shaved head" hairstyle ("you could also make a shaved head hairstyle to use on the basic body").
   - Done: men's eyes, halfway eyes and halfway mouths, in the export (GIF: "Wow yeah this looks great!").
   - Back from GPT, to build in: 16 new mouths and 16 new eyes for men and for women, 16 skin creases.
   - With GPT: fantasy eyes (16 irises, a cyclops), halfway sheets for the women and for the new expressions, fantasy teeth and tongues (vampire, shark, serpent, orc, robot). Owner: "we can still do some cool like fantasy or sci-fi stuff within this as long as it's as long as it's still fits this aesthetic"; "things that we could change just in the mouth that wouldn't change elsewhere".
   - Second zip for GPT (new expressions: 16 mouths and 16 eyes for men and for women, 16 skin creases), from the owner's 16 reference pictures (private: review/refs/expressions, never in git).
   - The emotion system (plan: docs/EMOTION_SYSTEM.md; the owner has not approved it yet): "I think it should be more or less Universal unless it's totally necessary to gender it up"; "we should try to cover as many of them as we can label them however we can maybe we're going to have to come up with a system"; "a guide for the emotions and animations and games and stuff like emotional orders".

10n2. **Extra body sliders for both styles** (owner, 2026-12-24, verbatim: "For the more bodies thing can't we just add sliders so we don't actually have to add more bodies we can just reproportion the bodies we already have?"; then "Yeah let's do extra sliders and anything that can carry over back to the cartoon one let's do that. For instance we could have a breast size later and I don't believe that's in the cartoon one so we could make it work for both."). No new bodies: kids, elders, heavier and muscular builds come from sliders on the two realistic bodies. New sliders (belly, muscle tone, breast size, and whatever else the builds need) work on BOTH the realistic and the cartoon style, and clothes follow them. In the export, with read-back tests. Starts after the realistic faces (same files).

10n3. **Realistic style: accessories, then shoes, then clothes, then hair** (owner, 2026-12-24, verbatim: "Let's save the hair and stuff for later let's go ahead and finish up the things we're doing now and then once everything we're doing now is finished we'll probably start with accessories then do shoes then do clothes and we'll save the hair for the last cuz that'll probably be the most annoying thing to do."). Starts only once everything now running is finished; each step gets the owner's look.

Room Creator
11. ✅ DONE (owner approved 2026-12-20, 13b53ad: shop, mall, arcade; no inn yet: no reference) **Town interiors**: shop, inn, mall and arcade objects, from Photo World
    references, one batch at a time.
12. ✅ DONE (owner approved 2026-12-20: Echo Cave, Moss Ruin, Old Drain, Rust Works) **Dungeons**: cave, ruin, sewer or factory rooms: wall/floor finishes and
    layouts over several rooms and levels.
13. ✅ DONE (owner approved 2026-12-20) **Marked spots in the export**: doors/exits, start spots, NPC spots and chest
    spots saved as named points in rooms and outdoor areas (like the battle spots).

Item and Weapon Creators
14. ✅ DONE (owner approved 2026-12-20) **Chests**: treasure chests, crates, barrels (item_kit lists 'chest' as
    coming; the PC may have it half-done: check first).
14a. ✅ DONE (owner approved 2026-12-25; 5e128a6, docs 67c98f7) **Arcade and lobby objects from the owner's photos** (owner, 2026-12-23: "Here's some inspiration for items you can add to the room creator"; then "add all of them to the list, you can also make variations of the claw machine if you want"). Refs: review/refs/arcade_machines/ (git-ignored; style only, no real names, logos or game art; cabinet art goes in blank art slots like the existing arcade cabinets). Plain Room Creator models with colourways:
   a. ATM (tall freestanding, lit screen).
   b. Bill changer (bill slot, coin cup).
   c. Light-gun cabinet with a pump gun on a cable: a plain one and a tall curved-top one.
   d. Claw machines: the big glass one with LED strips, the slim candy crane, the squat prize cabinet, plus a few variations of our own.
   e. Stainless trash-and-tray bin; brick pillar with a stone cap.
   f. Variations of the existing upright cabinet and sit-down driver (owner: "Same with the upright Covenant [cabinet] and the sit-down driver"), e.g. the photo's driver with the big padded ribbed seat.
   g. Racing arcade machines built from our cars (owner, 2026-12-23, verbatim: "we have all that car stuff we could dip into to sort of like create different stylized sit-down arcade machines, like the back half of a car with the front half of an arcade machine screen thing"; "so we could build out a really cool flushed out arcade without just repeating the same machine over and over again"). Refs: review/refs/arcade_racers/ (12 pictures; style only, no names or logos): car-back cabinets, twin-seat racers with lit pods, a cockpit sim on a stepped stage, seats of several kinds (bucket, padded ribbed, open frame), single and twin screens, upright drivers with pedals.
   h. Coin-op kiddie rides: scaled-down versions of our cars on a base, a little kids' ride (owner: "those little coin operated little baby cars you could do scaled down versions of our cars on like a little stick").
15. **More weapon families and their moves**: creative ones that fit our look,
    like the vape wand, NOT a set of generic RPG weapons. Careful with anything the
    low-poly hands can't hold (brass knuckles, bow and arrow would need new hands):
    each family is chosen with the owner. (owner, 2026-12-16)
    Owner, 2026-12-23, verbatim: "For the weapons you're going to have to stop and ask me about them because it's I don't want to make anything too generic I'm going to have to come up with some ideas. The garage decorations are probably also going to have to have some input from me so put those two last and tell me when you're doing them so I can send some photos and stuff and Direction and inspiration and ideas". So weapons and garage decorations come LAST, and only after the owner sends ideas and photos; I tell the owner before starting either.
    First family chosen (owner, 2026-12-24, verbatim): "I've decided I want to build a paintbrush weapon in the weapon creator, I am going to be sending even more pictures for variety so you can start building it as a weapon Style in the weapon creator". Refs: review/refs/weapons/paintbrush/ (39 so far; 22-39 are brush strokes and splatters).
    Owner, 2026-12-24, verbatim: "I want the paintbrush to actually be able to paint on walls and enemies and I want it to be able to Splatter and I think that the brush strokes and stuff will be a good for reference". The creator makes the paint marks (strokes, splatters, drips; their shapes, colours and textures) and exports them with the data a game needs to put them on walls and enemies; the game does the painting itself.
Monster Creator
15b. **Energy attacks and their poses** (owner, 2026-12-24, verbatim: "I want to also create a series of battle effects that are sort of reminiscent of like Dragon Ball Z or otger shonen anime energy blasts and I also want to make poses for using those sort of like beam moves like small little energy blasts like balls of energy and little flaming balls of energy and a couple of different sizes of energy beam, maybe a few different origin points and some special effects for when it hits stuff like little energy release. I'd like these effects to be compatible with like if they were to work in like a 3D fighting game or if they were to be moves that could be used in like a turn-based game I really wanted to just be something that's able to be used by these sorts of models"). Fable (owner: "Use Fable for the energy effects"). In vfx_kit, style only: no copied designs.
16. **More monster types**, one at a time, the owner picks each (humanoids,
    robots, bugs, birds, snakes, plants, golems...).
    Owner (2026-12-20): kinds built from segments / swappable parts like the spider.
    - ✅ Scorpion / crab (owner approved 2026-12-21; 650e111, 68d3176, 0d38db0)
16b. **Bigger monster roster** (owner, 2026-12-31, verbatim: "I'd like to make more individual creature creators that are large and diverse like our spider Creator is, I would also like to make more elements ... maybe we could use Pokemon Gold and Silver as the standard for elements across the board ... The weird ones are like flying you know and that's just going to be like bats and birds and stuff you don't actually have to make crabs look like they could be a flying creature, if we're going to do that we would probably just find a way to add like little wings to it ... the main thing is I would want like all of the elemental ideas to be done across all of the different monster types ... they would also show some sort of detail and it could be different for each animal type you know you don't have to just slap a Tesla coil on everything ... maybe one of them is like bioluminescent and one of them has like actual electricity coming off of it"): IN PROGRESS (Gunner, branch monster-roster). Electric first, then one element at a time.
    First electric look (owner, 2026-12-31; loose ideas, not exact direction: "those were like loose instructions about the electricity stuff it wasn't like specific Direction"): "I like the electricity sparking in between stuff but I think it needs to make a little more sense. Maybe we should tie it to the parts for instance like claws or pincers or mandibles could have electricity going in between them like a taser ... something that just Sparks off every once in a while as part of one of their animations not even something that's there all the time"; more subtle, with yellows and blues; a scorpion's tail that zaps the ground, glows, or is like a novelty electric orb; "we can't just use like a lightning effect on everything cuz that's really lazy". The electric dog is cluttered. The slime "just needs more work in general ... too low poly ... you see the edges too much": smoother, for every slime. Fire stays.
    New kinds of creature: the owner picks each one and how it's made (owner, 2026-12-31, verbatim: "I need to be consulted on what like animals and creatures were doing ... I just want to be consulted on what different types we create and how we create them and I want to be able to send photos and stuff so just make sure I'm involved with the process a little bit"). Gunner first writes the owner the ideas for each type (textures, pieces, effects) and which photos would help; the owner sends photos in Gunner's chat, as with Chloe and Kurt.
    Correction (owner, 2026-12-31, verbatim): "not every single animal type needs to be able to be every single monster type right so crabs don't ever need to have the flying type ... some stuff you don't need to make a ton of things like even Darkness ... glowing red eyes or different dark textures or maybe like a sort of ethereal black mist ... rocks would be way easier cuz you could take crabs and then just make a different texture for each different type of rock ... crystal crabs and mud crabs and slate crabs and gravel crabs and Boulder crabs and Sandstone crabs ... a geode crab ... a Fool's Gold crab ... do the things that we can do good and when it comes to like flying don't f****** worry about it cuz ... if we want a monster to be flying we'll just make it a bird or will make it a bat". So: no wings, no flying options; many choices where an element is rich, a few where it's limited, none where it doesn't suit; what we make works on any build of that animal.
    Jelly cube, the main slime (owner, 2026-12-31, verbatim, in Gunner's chat): "I think instead of a regular rounded slime we could do like a jelly Cube, something more like the gelatinous Ooze or whatever Cube slime from D&D ... this is so versatile cuz we could make it solid we could make it made out of stone we can make a makeup made out of fruit or flesh even ... some creepy or cute stuff like this all at the same time so I think the cube slime is probably the best way to go ... most of the work will be in the variations cuz it's literally just a clear Cube and then we got to do a bunch of animations for it cuz like a lot of like squash and stretch sort of animations we could do cute stuff we could do scary stuff we could do menacing stuff". The round slimes stay in the creator. Style only, nothing copied. First look: one plain cube, up to four variations, about five moves.
    Rock monsters (owner, 2027-01-01, verbatim, on the first look): "I think I was misunderstood about the rock thing I thought they would be made out of rocks not that they would just have rocks f****** copy pasted on to them". So the creature's own shapes are stone, geode, fool's gold or crystal; one scorpion first, shown before any more.
    The scorpion made wholly of rock (owner, 2027-01-01, verbatim): "Yes pretty much just be
    mindful of the clipping that's going on there". Look right; clipping fixed first, then the
    stone cube slime and the geode, fool's gold and crystal ones built the same way; then lava.
    Fairy (owner, in Gunner's chat: "New monster Creator idea. A new monster in the monster
    Creator should be the fairy"): four first looks made (butterfly, root, rotten, coal); more
    parts being made from the owner's own list (ears, antennas, torn wings, faces, limbs, tails).
16c. **30 to 50 ready-made non-anime characters from the owner's photos** (owner, 2026-12-31, verbatim: "make a large selection of like 30 to 50 characters ... have a session that will make characters based on photos of people that I sent it."). Penny. Inspiration, not likenesses.
17. **Boss monsters**: big enemies sized for a battle setting.
17b. **Junkyard monsters** (owner, 2026-12-26, verbatim: "I am absolutely loving this machine monster especially the falling apart animation so I think we should really keep going with that and try to create a bunch of different monsters in this style that are like sort of made out of like junkyard parts. We can even just use like basic animal shapes but just build them with car parts."): basic animal shapes built from car parts, each its own way of moving, all falling apart when beaten like the ape. IN PROGRESS (cloud, branch boss-junkyard).

Effects
18. ✅ DONE (2026-12-19) **Field effects**: rain, snow, save-point glow, treasure sparkle, exit
    markers (2D + voxel, like the battle effects).

JRPG demo gaps (owner, 2026-12-26, verbatim: "I want to start filling in any gaps that we have in this Creator so that we could create a jrpg with this game as the reference"; asked whether to start these four jobs: "Yes"). Source: apps/character_creator/docs/JRPG_GAP_STUDY.md
J1. **Unstick finished work**: whole dungeons/buildings with their join file, item icons, fonts, screen pieces, fresh dungeons, all exportable. IN PROGRESS (cloud, branch unstick-exports).
J2. **Assets from the owner's Metal Saga screenshots** (owner, 2026-12-26, verbatim: "the whole point of this session is for you to make assets based on the images I'm sending you"): everything in the pictures our creators can't make yet, of EVERY kind (rooms, shops, town, vehicles, items, clothes, monsters, effects, menus, outdoors), each in its own creator, our own designs. The owner picks weapons, monsters, the dog and the tank from numbered sheets. IN PROGRESS (cloud, branch wasteland). Not wasteland only: that was the main session's mistake.
J3. **Town rooms**: part of J2 now.
J4. **Shooting effects and screen pieces**: gun flashes, tracers, cannon blasts, hits; wanted poster, item and command icons, vehicle panel, mail. When a session is free.
J5. **Short jobs before the usage reset** (owner, 2026-12-26, verbatim: "anything that we need we need to start sessions like if we meet need more items for the item Creator or if there's any bug checks that we need to work on anything that we can run in parallel across multiple sessions we should be trying to do as long as it's jobs that we can do short and short bursts"), each its own cloud session and branch: JRPG items (jrpg-items), everyday moves (everyday-moves), old men and women (older-people), export test drive (export-test-drive), bug check (bug-check).
J6. **Dogs, then cats** (owner, 2026-12-26, verbatim: "could we start it on making cats and dogs? They could just be another monster in the monster Creator just like bats and rats ... we're going to do dogs and then we're going to do cats"): branch dogs-cats, Fable.
J7. **Poses from the owner's photos** (owner, 2026-12-26, verbatim: "Here are some poses I would like to put into the Creator and we can use these as test poses when you're modeling stuff off"): branch photo-poses, Fable. Also: run the PS2-look bodies through every move, dance and pose and fix what clips (main session).
J8. **Ammo, casings, firing effects, reloads, a shooting range** (owner, 2026-12-29, verbatim: "I want to make sure we also have bullets and ammo types and ammo boxes and ammo cases and ammo crates ... and anything else that you would expect to see it like a shooting range or somewhere where someone would take a gun"; "all the firing effects like the muzzle flash"; "reloading animations"; whole message: PLAN 264). DONE, approved by the owner 2026-12-29 ("Yes, all good").
J9. **More guns for first person shooters** (owner, 2026-12-29, verbatim: "I'd like to expand our assets for that type of game"; whole message and list: PLAN 278). MADE and on main (2026-12-29): rocket launcher, double barrel, sniper rifle, heavy machine gun, four-rocket box, jar of energy balls, wound coil stock, three grenades, three mines, with throwing and placing moves. APPROVED by the owner 2026-12-29 ("Yes, all good").
J10. **Pickups for first person games** (owner, 2026-12-29: asked for "health kits, armor, ammo and power-ups to grab in a first person game", "Yes, start pickups"). The first ten DONE and kept ("They look great for the anime style"). IN PROGRESS (Gunner, branch ammo-range): a second set for the realistic characters: "I would like some that are more suited to the realistic characters, and I don't want just recolors of the stuff you're currently working on to make them look more dull I would like them to actually look like more real world stuff so that it fits with our characters". About four shown first.
J11. **Enemies that shoot back** (owner, 2026-12-29: "Yes, start them" to "a few enemy types for first person games that hold the new guns, with aiming, shooting, getting hit and falling moves"). The first six kept: "Keep all, that's enough" (no more made). IN PROGRESS (Marco, branch shooting-enemies): finishing them up.
J12. **New clothes for the realistic characters** (owner, 2026-12-29: "New clothes instead", asked about repainting the old ones), from the owner's photos, our own cloth; the first three kept (suit jacket, jersey, dungarees): "Good, make more". IN PROGRESS (Chloe, branch nonanime-clothes).
Waiting on the owner's ideas, one at a time (NOT started): the fighting vehicle, guns on foot, the dog and machine enemies, wasteland clothes. (The dog is J6 now.)

## Questions for the owner (not steps until the owner says)
- More body types (older people, very large)?
- A boat or airship for world travel? (The JRPG probably has no cars.)

## Dropped by the owner
- NPC maker (2026-12-15). Puppet Stage (old hat, 2026-12-16). Zombies/vampires
  for now (2026-12-16). Redoing home/office objects (2026-12-16). Street/outdoor
  objects until outdoors look good (2026-12-16, see step 10). Low-poly and glow
  effects for now (2026-12-16). Animal head types / cat head (2026-12-09).
  Tattoos (2026-12-16). Carry/hold defaults (2026-12-16). Rival cast
  (2026-12-07). 16 colours per piece (2026-12-06). Elf ears (2026-12-06).
  Scrolls (2026-12-13). Toy/RC polish (shelved 2026-12-13). Parody Pack
  (2026-12-09). Engine customisation (kept as built, never extended).
Not now: world map (a 2D-JRPG thing; maybe later), healing food (potions + cookies cover it), sprite sheets, LODs, texture memory counter. 3D Lab test scene (owner, 2026-12-16: off the list; pieces fit together by building to the export standard). Soundtrack: never this session's job.

**SOUNDS ARE NEVER ATTACHED TO ASSETS (owner, 2026-12-28, verbatim):** "I never wanted to match any sounds with any of the assets we can name them similar things but I don't want to do actually be attached because I want the game to be able to decide that." So similar names are fine; no matching work, ever.

**CHIP SOUNDS ARE FOR MENUS, NOT MONSTERS (owner, 2026-12-28, on the junkyard dog and snake voices, verbatim):** "none of these sound good, the sound tools are good for menu effects and stuff but they're all based on really old sound chips so none of these would be good enough for the sound effect for a monster in a PlayStation 2 game." So: no more monster or animal sounds made with the chip tools. The ones already in the app stay (asked, owner: "No, I think we eventually will have sound effects that would suit those things eventually we just don't really have the tools or ability to make them right now I think").

**THE MODERN SYNTHESIZER, first piece started 2026-12-28 (owner: "Yeah send it the plan and start on the first piece") (owner, 2026-12-28, verbatim):** "if we could create some tools that are more like robust modern fully featured synthesizers then we could incorporate that into our tool usage and then we would maybe be able to make a lot of really good much higher quality sounds"; "if you add some sort of like modulation into that synthesizer that allows me to upload my own sound effects and modify and edit them, then I could go around and record real sound effects in the real world and then feed it to that synthesizer and make them more suited for like a game"; "So if we want to continue down the sound route that's what I would have that session be doing is creating tools that would allow us to make higher quality more modern sound effects for video games." The Sound effects session does it. First piece only: the warm analog engine plus loading recordings; it sends 4 or 5 sounds and stops until the owner has listened. Each later piece needs the owner's yes.
No more sound effects library work (owner, 2026-12-28, verbatim): "I'm less concerned about the sound effect Library like we're already building the synthesizer thing so that'll cover a lot of stuff and then anything else that synthesizer should be able to make the sound effect from itself without having to have you do it. So the once the synthesizer is done you won't really have to do anymore sound effects stuff except I might hand you files to put into the Creator that I make with the synthesizer."
What it is (owner, 2026-12-28, verbatim): "I don't want it to be purely a tool for turning sound effects into game sounds I just want that to be a feature of the tool. Otherwise I wanted to be like a fully featured, robust modern high quality synthesizer. I'm talking about something like the Yamaha Montage M8x, or Sequential Prophet-10, the Arturia PolyBrute 12, or the Roland Fantom 8 EX. I'm talking about like creating a software that would be like having the closest you can get to one of these things in like an Android app." 
Its sound library (owner, 2026-12-28, verbatim): "I was thinking we could make a pretty robust Sound Library by adapting maybe some classical or other public domain music. I'm sure there's some like cool old you know rhythm and blues or some cool classical music that we could sort of adapt somehow ... we could definitely try using things that are just publicly available to us". Rules found (US): the RECORDING must be free, not only the song: recordings published through 1925 are public domain now, 1926 from 2027-01-01; Library of Congress Citizen DJ (free to use, credit suggested) and Musopen (public domain classical recordings, check each). Every sound's source and licence is written down; big sound files stay out of git.
Changed by the owner (2026-12-28, verbatim): "Do we actually need the original recordings or do we just need the original music? Like if we're building a fully featured synthesizer wouldn't we be able to just throw in sheet music and sort of make our own? It's not like I want to be using the public domain music or whatever to like just put in there as is, it would just be a way to build our own Library". So: public domain SHEET MUSIC (US: published through 1930 now, 1931 from 2027-01-01; the old editions, not modern arrangements), played by our own synthesizer; the recordings made that way are ours.
Realistic instruments (owner, 2026-12-28, verbatim): "I want the realistic instruments in there too"; "let's start with the free sets just make sure we are only using sets where the terms are clear that we can use them. And then make me a list of what the gaps still are, as well as continuing doing research online to fill them". So: only sets whose own page or licence file clearly allows use inside our synthesizer and in games that are sold; the owner is willing to "pay a little money" for a real gap, asked first.
An AI can use it too (owner, 2026-12-28, verbatim): "make sure that an AI would also be able to use it so that if I wanted to use it in like my vibe coding workflow I would be able to do so with the least amount of friction that doesn't actually change anything for the end user." So: the sound engine is one package the app and an AI both use; every sound is a readable text file; a command makes a WAV from it without opening the app; a written guide lists every control; the command reports what an AI can't hear (loudness, clipping, pitch, brightness, length). Nothing extra shows in the app. The owner: "I think that pretty much covers it".
Free sets, gaps and ways to fill them: docs/SYNTH_INSTRUMENT_SOUNDS.md (2026-12-28). Each set's licence file is read again and kept beside its sounds before it goes in.

## Old lists to delete once this list is approved
TODO.md, ROADMAP.md, HANDOFF_SESSION.md, PLAN.md's old list sections ("The list",
"Where we are", "Next 10", "JRPG-READY"), apps/character_creator/FABLE_LIST.md,
UI_PLAN.md, packages/character_kit/REFERENCE_INBOX.md, review/queue.md,
review/photos_wanted.md, review/*_plan.md, review/room_objects_*.md.
Kept (reference docs, not lists): CLAUDE.md, EXPORTS.md, MANUAL.md, ROOM_STYLE.md,
ROOM_CREATOR.md, SELF_TEST.md, TESTING_CHECKLIST.md, UI_NOTES.md, README files,
docs/MODEL_RULES.md, WARDROBE_CATALOG.md, FACES_SHORTLIST.md, GPU_PLAN.md, and
PLAN.md's status log + mistakes.
