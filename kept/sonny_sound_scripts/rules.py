p='lib/src/creator_table.dart'; s=open(p).read()
def r(a,b):
  global s
  assert s.count(a)==1,(a,s.count(a)); s=s.replace(a,b)
r("  'dungeon': 'Room Creator dungeon kinds',\n","""  'dungeon': 'Room Creator dungeon kinds',
  'room': 'Room Creator ready-made rooms and areas: the room\\'s name',
  'backdrop': 'Room Creator far backdrops round an area',
  'battleBackdrop': 'Room Creator far backdrops round a battle',
  'timeOfDay': 'Room Creator times of day (outdoors)',
  'look': 'Lighting looks: the look\\'s id',
  'weather': 'The `weather` a lighting look carries',
""")
r("  final id = e['id']! as String;\n  if (word == '*')","  // A room's id is its name: its spaces are written `_` here.\n  final id = (e['id']! as String).replaceAll(' ', '_');\n  if (word == '*')")
A='all the time'; N='now and then'; W='when it rains'; O='outside the windows'
R=[]
def add(k,sel,**kw): R.append((k,sel,kw['m']))
rooms=[
 ('Living_room Bedroom L-shaped_loft Mezzanine',{A:'place_home_loop place_home_night_loop place_room_tone_loop',N:'thing:clock_tick_loop world_door_close'}),
 ('Skater_bedroom Teen_bedroom,_1999',{A:'place_home_loop place_home_night_loop place_computers_loop place_room_tone_loop',N:'thing:page board_set_down'}),
 ('Kitchen',{A:'place_home_loop place_home_night_loop place_room_tone_loop',N:'world_fridge thing:tap_loop thing:kettle'}),
 ('Listening_den',{A:'place_home_night_loop place_room_tone_loop place_home_loop',N:'thing:needle_drop thing:radio_tune'}),
 ('Office_lobby',{A:'place_office_loop place_room_tone_loop place_computers_loop',N:'thing:phone_ring thing:copier world_door_auto'}),
 ('101_Office',{A:'place_office_loop place_computers_loop place_room_tone_loop',N:'thing:phone_ring thing:copier'}),
 ('Garage_hangout Tin_garage_hangout',{A:'place_tin_shed_loop place_neon_loop place_wind_loop',N:'thing:ratchet thing:clang'}),
 ('Big_hall',{A:'place_hallway_loop place_crowd_loop place_room_tone_loop',N:'world_door_close'}),
 ('Corner_shop_stock_room',{A:'place_shop_loop place_room_tone_loop place_neon_loop',N:'thing:wrapper world_locker'}),
 ('Arcade',{A:'place_arcade_loop place_crowd_loop place_neon_loop',N:'world_arcade_coin world_vending'}),
 ('Back_yard',{A:'place_garden_loop place_birds_loop place_wind_loop place_crickets_loop',N:'place_bird_call creature_dog_bark'}),
 ('RiverFlair_fun_park',{A:'place_fairground_loop place_crowd_loop place_city_loop',N:'thing:air_horn thing:capsule'}),
 ('RiverFlair_boat_pond',{A:'place_lapping_loop place_fairground_loop place_garden_loop',N:'body_splash place_bird_call'}),
 ('Meadow_hollow',{A:'place_garden_loop place_wind_loop place_birds_loop place_river_loop place_crickets_loop',N:'place_bird_call place_wind_gust'}),
 ('Lakeside_edge_of_town',{A:'place_lapping_loop place_city_loop place_city_night_loop place_wind_loop place_frogs_loop',N:'place_bird_call car_pass_by'}),
 ('Track_kit_circuit',{A:'place_race_day_loop place_wind_loop place_crowd_loop',N:'car_pass_by thing:air_horn'}),
 ('Road_network Interchange',{A:'place_highway_loop place_city_loop place_wind_loop',N:'car_pass_by car_horn'}),
 ('Town_streets',{A:'place_city_loop place_city_night_loop place_highway_loop place_crowd_loop',N:'car_pass_by thing:siren_loop creature_dog_bark'}),
 ('Cedar_pass',{A:'place_forest_loop place_wind_high_loop place_birds_loop place_river_loop',N:'place_owl place_crow car_pass_by'}),
 ('The_works',{A:'place_yard_loop place_machine_room_loop place_highway_loop',N:'thing:clang thing:crane_loop'}),
 ('108_Laundry',{A:'thing:washer_loop place_room_tone_loop place_hallway_loop',N:'world_door_close thing:tap_loop'}),
 ('Hall,* Stairs,*',{A:'place_hallway_loop place_room_tone_loop place_neon_loop',N:'world_door_close world_keys step_concrete'}),
 ('group=apartments -101_Office -108_Laundry -Hall,* -Stairs,*',{A:'place_home_loop place_home_night_loop place_room_tone_loop',N:'world_knock world_door_close'}),
 ('102_Mika_(gamer) 303_Zed_(sci-fi_nerd) 304_Lin_(student)',{A:'place_computers_loop'}),
 ('104_Rosa_(plant_lover)',{A:'place_garden_loop'}),
 ('203_Sunny_(arcade_collector)',{A:'place_arcade_loop'}),
 ('205_Kai_(night_owl_DJ) 107_Lou_(musician)',{N:'thing:needle_drop'}),
 ('207_Gus_(tinkerer)',{N:'thing:ratchet thing:hammer'}),
 ('305_Bea_(water_lover)',{A:'place_bubbles_loop place_lapping_loop'}),
 ('302_Marco_(chef)',{N:'thing:frying'}),
 ('208_Pip_(cat_person)',{N:'creature_cat_meow creature_cat_purr_loop'}),
]
indoor='Living_room Office_lobby Bedroom Skater_bedroom Kitchen L-shaped_loft Big_hall Mezzanine Teen_bedroom,_1999 Listening_den Corner_shop_stock_room Arcade group=apartments'
for a,b in rooms: R.append(('room',a,b))
R.append(('room',indoor,{W:'place_rain_window_loop place_rain_roof_loop'}))
R.append(('room','Garage_hangout Tin_garage_hangout',{W:'place_rain_roof_loop place_rain_window_loop'}))
R.append(('room','has=outdoor RiverFlair*',{W:'place_rain_loop place_rain_light_loop place_rain_heavy_loop place_rain_leaves_loop place_storm_loop'}))
for a,b in [
 ('hills',{A:'place_wind_loop place_garden_loop place_birds_loop'}),
 ('woodedHills',{A:'place_forest_loop place_wind_loop place_birds_loop'}),
 ('mountains',{A:'place_wind_high_loop place_forest_loop place_wind_loop'}),
 ('skyline',{A:'place_city_loop place_city_night_loop place_highway_loop'}),
 ('harbour',{A:'place_harbour_loop place_lapping_loop place_waves_loop'})]: R.append(('backdrop',a,b))
for a,b in [('hills',{A:'place_wind_loop place_garden_loop place_wind_strong_loop'}),('treeline hillsAndTrees',{A:'place_forest_loop place_wind_loop place_crickets_loop'})]: R.append(('battleBackdrop',a,b))
for a,b in [
 ('dawn',{A:'place_birds_loop place_mist_loop',N:'place_bird_call place_crow'}),
 ('day',{A:'place_garden_loop place_birds_loop place_city_loop place_cicadas_loop',N:'place_bird_call car_pass_by'}),
 ('dusk',{A:'place_cicadas_loop place_crickets_loop place_wind_loop',N:'place_crow place_owl'}),
 ('night',{A:'place_crickets_loop place_city_night_loop place_frogs_loop',N:'place_owl place_wolf_howl'})]: R.append(('timeOfDay',a,b))
for a,b in [
 ('clearDay goldenHour',{A:'place_garden_loop place_birds_loop place_wind_loop place_city_loop'}),
 ('harshNoon',{A:'place_cicadas_loop place_wind_desert_loop'}),
 ('overcast',{A:'place_wind_loop place_city_loop place_harbour_loop'}),
 ('sunsetBacklight',{A:'place_cicadas_loop place_waves_loop place_wind_loop'}),
 ('blueHour',{A:'place_city_night_loop place_crickets_loop place_wind_high_loop'}),
 ('moonlight',{A:'place_crickets_loop place_frogs_loop place_home_night_loop',N:'place_owl place_wolf_howl'}),
 ('neonNight',{A:'place_city_night_loop place_neon_loop place_highway_loop'}),
 ('bloodMoon',{A:'place_wind_strong_loop place_ruins_loop place_cave_loop',N:'place_wolf_howl place_crow'}),
 ('spookyGreen',{A:'place_mist_loop place_ruins_loop place_dungeon_drips_loop',N:'place_owl place_wolf_howl'}),
 ('campfire',{A:'place_fire_loop place_crickets_loop'}),
 ('torchlight',{A:'place_torch_loop place_cave_loop place_dungeon_drips_loop place_ruins_loop'}),
 ('forgeGlow',{A:'place_lava_loop place_machine_room_loop place_fire_loop'}),
 ('underwater',{A:'place_underwater_loop place_bubbles_loop'}),
 ('cosyLamp',{A:'place_home_loop place_home_night_loop place_room_tone_loop place_fire_loop',W:'place_rain_window_loop place_rain_roof_loop'}),
 ('fluorescent',{A:'place_office_loop place_shop_loop place_hallway_loop place_room_tone_loop'}),
 ('brokenTube',{A:'place_neon_loop place_tin_shed_loop place_hallway_loop'}),
 ('tvRoom',{A:'place_room_tone_loop place_home_night_loop place_computers_loop'}),
 ('arcadeGlow',{A:'place_arcade_loop place_crowd_loop'}),
 ('sciFiBlue',{A:'place_control_room_loop place_computers_loop place_machine_room_loop'}),
 ('redAlert',{A:'place_control_room_loop place_machine_room_loop thing:siren_loop'}),
 ('policeLights',{A:'place_city_night_loop place_highway_loop',N:'thing:siren_loop'}),
 ('clubLights stageSpotlight',{A:'place_crowd_loop place_neon_loop place_hallway_loop'}),
]: R.append(('look',a,b))
wx={
 'rain':{A:'place_rain_light_loop place_rain_loop place_rain_heavy_loop place_rain_leaves_loop place_storm_loop','under a roof':'place_rain_roof_loop place_rain_window_loop',N:'place_thunder_far place_thunder_near'},
 'fog':{A:'place_mist_loop place_harbour_loop',N:'place_drip place_crow'},
 'mist':{A:'place_mist_loop place_birds_loop place_forest_loop',N:'place_drip place_bird_call'},
 'snow':{A:'place_snow_loop place_blizzard_loop place_wind_high_loop',N:'place_wind_gust'},
 'dust':{A:'place_wind_desert_loop place_sandstorm_loop',N:'place_wind_gust'},
 'bubbles':{A:'place_bubbles_loop place_underwater_loop'}}
for w,m in wx.items():
  R.append(('weather',w,m))
R+= [('look','rain',wx['rain']),('look','storm',{A:'place_storm_loop place_rain_heavy_loop place_wind_strong_loop','under a roof':'place_rain_roof_loop place_rain_window_loop',N:'place_thunder_near place_thunder_far'}),('look','fog',wx['fog']),('look','dawnMist',wx['mist']),('look','snowDay',wx['snow']),('look','desertHeat',wx['dust'])]
R+= [('dungeon','ruin',{A:'place_ruins_loop'})]
def q(x): return "'"+x.replace("'","\\'")+"'"
out="".join("  (%s, %s, {%s}),\n"%(q(k),q(a),", ".join(q(x)+": "+q(y) for x,y in m.items())) for k,a,m in R)
marker="  // ------------------------------------------------------ rides, cars\n"
r(marker,"  // ------------------------------- rooms, areas, skies and weather\n"+out+"\n"+marker)
i=s.index("const creatorSilent") if "const creatorSilent" in s else s.index("creatorSilent =")
j=s.index("[\n",i)+2
s=s[:j]+"  (\n    'look',\n    'sideLight flashback dream',\n    'a way of lighting a scene, not a place: use the place\\'s own sounds',\n  ),\n"+s[j:]
open(p,'w').write(s)
