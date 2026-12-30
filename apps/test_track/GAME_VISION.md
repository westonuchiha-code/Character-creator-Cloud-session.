# The racing game: the owner's vision (2026-12-22, word for word)

This is the game the racing session builds (apps/test_track, working name Test Track).
The owner added: "Some of the stuff specifically regarding appearance you can disregard
since we're using the vehicle Creator and it already has the art style set but the spirit
of most of this is correct". The cars come from the Car Creator (packages/car_kit); the
game only uses the creators' exports and never edits the creators (problems are reported
to the main session and fixed there).

---

Hi I am giving you a fuller idea here of the racing game we will be building in this session we are going to Create an open-world arcade racing game centered around Japanese kei cars, trucks, and vans, combining the street racing and vehicle customization of Need for Speed Carbon, the cozy progression and personalization of Animal Crossing, and the playful driving experience of a kart racer. The vehicle is the player's avatar, and virtually all gameplay takes place behind the wheel or through vehicle-focused menus. The world should be colorful, charming, and slightly exaggerated, featuring interconnected neighborhoods, beaches, mountains, forests, industrial districts, and city streets designed as enjoyable racetracks first and believable environments second.

The game revolves around a dynamic day and night cycle. During the day, players earn money and community reputation through taxi services, package deliveries, transportation jobs, and other driving-based activities. They can visit shops, purchase vehicles, perform repairs, customize their cars, and explore the world. At night, the underground racing community emerges, offering street races, drifting competitions, time trials, illegal deliveries, police pursuits, and higher-risk opportunities. Both lifestyles contribute to a shared economy and interconnected storyline, with separate community, racing, and police reputation systems.

Players begin in debt with a worn-out starter vehicle and a modest garage. Through gameplay, they gradually acquire wealth, collect vehicles, upgrade mechanical components, customize appearances, purchase properties, and expand their garage collection. Garages function as personalized homes that players can decorate with furniture, lighting, flooring, equipment, accessories, and memorabilia. Vehicle damage, maintenance, restoration, specialization, and customization encourage emotional attachment and long-term ownership, with even the cheapest starter vehicle remaining viable and desirable throughout the game.

The core gameplay loop revolves around exploring, completing activities, earning money and reputation, acquiring possessions, customizing and upgrading them, and unlocking new opportunities. Players should always have short-term objectives and long-term personal projects while retaining complete freedom over how they spend their time. The experience should balance cozy everyday routines with exhilarating nighttime competition, supported by recurring characters, community events, hidden discoveries, collectibles, and meaningful progression. The ultimate goal is to give players a world they love driving through, vehicles they become emotionally attached to, and a personalized automotive life they continually want to improve and return to.

The driving experience should be inherently entertaining, even without an active objective. Vehicles should have playful, responsive arcade physics with exaggerated suspension movement, satisfying drifting, jumps, and distinct handling characteristics. The open world should be filled with shortcuts, alternative routes, interactive scenery, elevation changes, and discoverable locations. Players should naturally learn the geography through everyday driving, allowing knowledge gained during daytime deliveries to become a competitive advantage during nighttime races and police pursuits.

The world should feel alive and socially interconnected without requiring the player to leave their vehicle. Recurring characters should be recognizable through their distinctive vehicles, businesses, personalities, and driving habits. Relationships and storylines should develop through drive-up interactions, messages, calls, cinematic sequences, and shared activities. Dynamic weather, seasonal changes, rotating shop inventories, vehicle auctions, community festivals, underground car meets, rare discoveries, and recurring events should give players reasons to revisit familiar locations and anticipate future opportunities.

The game's progression should emphasize emotional attachment, personal expression, and the satisfaction of building something from nothing. Every vehicle should have its own persistent condition, history, appearance, and potential for improvement. Different vehicle types should remain useful for different activities throughout the game, encouraging players to build specialized collections. Multiple overlapping progression systems should ensure that nearly every activity contributes toward several personal goals, while maintenance, debt, and economic management provide meaningful decisions without becoming tedious obligations. Ultimately, players should return because they genuinely enjoy inhabiting the world and continuously improving the automotive life they've created..


---

**On the world's map (owner, 2026-12-29, word for word, turning down the first drawing):** "So I don't like it. I think this is too simplistic and it's too much of a town. I know the point is that it's a town but we're trying to build a town for cars not for people. Need for Speed Carbon is one of the main inspirations for the racing game I want to build. And the main reason is cuz it's got this big open world map but the big open world map is basically just like a bunch of overlapping race tracks that are thoughtfully put together."

The owner sent four pictures of Carbon's map with it (not in git). They are for learning how such a map works; its roads, outlines and names are never copied.

**On the second drawing (owner, 2026-12-29, word for word; roads only, 1.92 x 1.73 km):** "Oh yeah this looks a lot more like I had imagined. These are all the main roads I'm assuming correct? The note I have though I think is that while this is a big map and it's good I think it's a lot better than before these roads still seem a lot more like normal roads meant from for getting from point A to point B and a lot less like racetracks."

**"Game Feel inspiration" (owner, 2026-12-29, with 20 short moving clips, not in git).** What they show, as Dale read them (the owner's only words are the title):
- Small old cars sliding through corners with thick tyre smoke; flames from the exhaust on a boost; a hero view of the car parked, lamps on, before the race.
- Cars side by side and touching: bumps, sparks, one car knocked into the air.
- A low camera close behind the car that swings wide and tilts in a slide; blurred edges at speed; cameras low by the road as cars fly past.
- Big jumps with hang time and a heavy, dusty landing; a tumble you drive out of.
- Dirt and gravel: rally slides, dust trails, a road along a cliff.
- Wet streets at night with lamps and brake lights shining on the road and mist; a mountain road in the rain with guard rails; a storm.
- Kart racing colour: steep banked bends, big lit arrows, glowing boosts. A "drift total" score on screen while sliding.
- Things over the road to drive through (an arch, a tunnel, a giant tyre); a calm daytime highway with a mountain and blossom.
References for feel only: no cars, characters, brands or places from them.

**"More game feel inspiration" (owner, 2026-12-29, 8 more moving clips, not in git).** As Dale read them: nearly all are mountain roads. Two lanes cut into a hillside, rock on one side, a guard rail and a drop on the other, one bend hiding the next; two cars nose to tail through the bends; pop-up lamps; a hairpin drift that fills the whole road with smoke while people watch; one jump in deep snow. The camera is either low behind the rail as cars pass, or high behind the car so the next bend can be read.

**On the third drawing (owner, 2026-12-29):** chose "Mix the two": the second drawing's dense, winding roads with the third's hairpins, straights and forks, plus dirt and cliff roads and big jumps.

**"A few more" for game feel (owner, 2026-12-29, 6 more moving clips, not in git).** As Dale read them: mud and off-road. Tyres throwing mud and water; a car caked in dirt with a back wheel broken loose and still being driven; chunky trucks with lamp bars on a muddy rally ground under a start gantry; a race through gates across wet grass, reeds and puddles, with small praise and points on screen ("great air", "drift", "clean racing"); a kart sliding on sand at sunset with a glowing boost; a bright cartoon ravine run on dirt, with planked bridges.

**The philosophy of the tracks and the kinds of play (owner, 2026-12-29, word for word):** "Yeah I think that's mostly what Need for Speed Carbon was it was like cities surrounded by mountains so there are a lot of really cool Mountain tracks with a lot of drifting after opportunities and a lot of cool like downhill you know High adrenaline stuff but you could also be in the city which had more like traditional style racetrack roads and you could be there like running from cops and stuff.

The game had like multiple gameplay Loops like there were different challenges on different tracks some of them focused on drifting some of them focused on like time trials some of them focused on like beating other Racers our game would have additional ones like Derby modes where you like destroy the other Racers and stuff like that and our game would feel a lot more like a Mario Kart Style game or like an f-zero just because of the tiny cars and the more cute feel but when it comes to the tracks and stuff we could use that same sort of philosophy we could sort of make Mario Kart or whatever Style Kart race tracks and then turn those tracks into a cohesive world with like a city and mountains and stuff like that and not all Mountain tracks have to be mountains you could do like a rainbow road type of thing with a the Giant floating sky track or whatever have like a creative idea that way but still just like follow the philosophy of a downhill track you know what I mean?"

**The game in one breath, and its size (owner, 2026-12-29, word for word):** "I don't want to like scope creep the game until like this giant f****** thing but that is the whole philosophy was that it's a Need for Speed Carbon type of game with a Mario Kart type of feel and then a day and night cycle and then we were also going to add some like daily you know life stuff and you're going to be able to go to the garage and customize your car and during the day I wanted to have stuff like delivery missions and stuff to give it sort of like a Crazy Taxi feel so it would go between like Mario Kart / Crazy Taxi to a Mario Kart / Need for Speed Carbon type game between the day and night."

**On size, and on driving anywhere (owner, 2026-12-29, word for word):** "But what I was going to say is when I was saying about the size I wasn't necessarily talking about the size of the world map I was talking about the scope of the game.

I don't want to expand the scope of the game Beyond what we need to build just a really cool basic game like we are trying to build.

But the map size being bigger isn't necessarily a bad thing as long as it's fun to drive around.

I also don't want the tracks to be a total limiter like I'm thinking in the game you can easily drive off road so even the space in between the tracks will a lot of the time be drivable unless there's like buildings or something that you can't get through or mountains or whatever but you'll be able to drive off the track as well.

So basically the size of the map is the size of the space the player can drive minus you know the objects on the map that the car can't drive through.

So like on a mountain race that would be make it even harder or not necessarily harder but more technical because not only do you have to drift around these tight corners but if you hit the railing and it breaks like you could also just fly off the edge and you know explode your car or whatever falling down to lower parts of the track or even make your own shortcuts depending if you have a durable car and you drive off the side of the track and land several hundred feet down but you're driving like a really beefed-out car with lots of armor and stuff then maybe you can survive it so I guess ultimately we're building like a open World sandbox game with all that other stuff as Design Elements like you were talking about"

**On the fourth drawing (owner, 2026-12-29, word for word):** "I think that this is good enough it's going to be hard to tell until I can start seeing real tracks like the overall map seems like it could work out but it just really depends on the implementation".

**Every asset comes from the creators (owner, 2026-12-29, word for word, to the main session, for all game sessions):** "make sure they understand the instructions because Willow was creating coins and they looked really bad horrible crappy coins for that game when we literally have a whole coin Creator in the creation thing I've already corrected her but we need to make sure that when we're building these demos we need to be using the character creator like we shouldn't be building new stuff it's like assets that we aren't pulling from the Character Creator if they need an asset they should not be drawing a new one they should be going to the Character Creator and if they can't figure out if the character creator has something like that or not they need to be coming to you and they also just need to be fully aware of everything that the Character Creator does so that they can do it when they're designing the games same with the Fable agents that they deploy those agents need to be aware of all the things that the Character Creator does because if it's responsible for creating any aspect of a game it needs to be aware of all of the options that it has available otherwise this whole entire demo experiment is pointless."

So, for every job here: cars, drivers, roads, scenery, effects, HUD, menus, icons, fonts and sounds come from the creators' exports; the game's code only loads, places and plays them. Not sure whether something exists: ask the main session (QUESTION:), and do something else meanwhile. Every agent's prompt carries these words and starts with apps/character_creator/EXPORTS.md "Start here for a racing game" and the contents of MANUAL.md.

**On the sky track (owner, 2026-12-30, word for word, to the main session, after seeing its four looks):** "It looks okay but I feel like the sky track should be like a separate thing I feel like including it in the world map like in the open world is weird." So it is a course of its own, picked from the list and loaded by itself. The fourth map's Sky ribbon (race 14) and the strip of open sea kept for it fall away when that part of the world is built; West pass keeps its own summit.

The owner added (same day, word for word): "You know what I mean like it's a level maybe you can get to somehow in the game but it's not like somewhere you can drive to". So it is a special level, reached some other way than by driving there; how is settled with the owner when it is built.
