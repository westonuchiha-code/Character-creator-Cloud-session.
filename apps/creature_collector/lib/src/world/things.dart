/// What things say when they are looked at, by place and by the name the
/// room gives them (`obj_<name>`). A row here is all a thing needs.
///
/// PLACEHOLDER WORDS (owner, 2027-01-02: "all the descriptions and dialogue
/// and stuff is pretty bad so we're going to have to rewrite all that"):
/// every text here is to be rewritten. Nothing depends on how it is worded.
library;

const things = <String, Map<String, List<String>>>{
  'home_bedroom': {
    'bed': ["Your bed. It's still warm."],
    'bed_lamp': ['The lamp is on. You left it on all night.'],
    'tv': [
      'The TV is on.',
      'A man in a gray suit points at a gray map. Fog again, he says.',
    ],
    'console': ["Your game console. You're stuck on the last boss."],
    'gamepad': ['The controller. One of the buttons sticks.'],
    'computer': [
      'Your computer. One message is open.',
      '"Your first day as a Warden is today. Please be on time."',
      "You've read it nine times.",
    ],
    'poster': ["A poster of a bridge. You've never been there."],
    'bookshelf': [
      "A book about looking after monsters. You've read the first chapter "
          'three times and the rest not at all.',
    ],
    'wardrobe': ["You're already dressed. You were dressed by five."],
    'dresser': ['Clean shirts, all folded. You were nervous last night.'],
    'dresser_radio': ['An old radio. It only gets the one station.'],
  },
  'home_downstairs': {
    'phone': ["The telephone. Mom's number is the only one you know by heart."],
    'tv': [
      'The TV is on.',
      'A cooking show. She says to leave it in for four hours.',
    ],
    'radio': ["It's off. It hums a little anyway."],
    'kitchen': ["Last night's dishes."],
    'kettle': ["It's still hot. You've had three cups already."],
    'fridge': ['Milk, eggs, and half a pizza.', 'Breakfast, if you like.'],
    'stove': ["It's off. You checked twice."],
    'table': ['A table for four. You use the one chair.'],
    'mug': ['Cold coffee.'],
    'cabinet': ['The good plates. They came with the house.'],
    'notice_board': [
      'Bills, a bus schedule, and a note in your own writing:',
      '"FIRST DAY. DON\'T BE LATE."',
    ],
    'sofa': ['A soft old sofa. It is hard to get up from.'],
    'floor_lamp': ['A lamp.'],
    'bookshelf': ['Cookbooks from Mom. The backs have never been bent.'],
    'plant': ['A house plant. It could use some water.'],
  },
  'rival_house': {
    'tv': ['The TV is on.', 'Two people are racing a boat.'],
    'kitchen': ['The dishes are done.'],
    'stove': ['Something was fried here this morning.'],
    'kettle': ["It's empty."],
    'fridge': ['Eggs, soda, and a lot of hot sauce.'],
    'table': ['A table for four.'],
    'cabinet': ['Plates and glasses. No two match.'],
    'sofa': ['A sofa. There are coins between the cushions.'],
    'floor_lamp': ['A lamp.'],
    'bookshelf': ['Road maps and old magazines.'],
    'plant': ["It didn't make it."],
    'sewing_machine': ['A sewing machine. A jacket sleeve is half done.'],
  },
  'rival_bedroom': {
    'bed': ["{rival}'s bed. It isn't made."],
    'bed_lamp': ['A lamp.'],
    'tv': ['The TV is off.'],
    'console': ["The same game console as yours. {rival} is further along."],
    'gamepad': ['The controller. This one works.'],
    'computer': ["{rival}'s computer. It wants a password."],
    'poster': ['A poster of a lightning bolt.'],
    'bookshelf': ['Books about monsters. Every one has been read.'],
    'wardrobe': ['Black jackets, mostly.'],
    'dresser': ['Socks. None of them match.'],
    'dresser_radio': ['An old radio.'],
    'empty_cage': ['An empty cage. The door is open.'],
  },
  'gamer_house': {
    'tv': ['A game is paused.'],
    'console': ['A game console. It is hot.'],
    'gamepad': ['The controller. The buttons are worn smooth.'],
    'beanbag': ['A beanbag chair. It has a dent in it.'],
    'rat_cage': ['A cage, a wheel, and a water bottle.'],
    'fridge': ['Soda. Only soda.'],
    'noodles_1': ['Instant noodles. They went cold a while ago.'],
    'noodles_2': ['More instant noodles.'],
    'fan': ['A fan. It pushes the warm air around.'],
    'bed': ['A bed. There is a game under the pillow.'],
    'computer': ['Pages and pages of notes about one boss.'],
    'rubbish': ['Trash bags. It has been a few weeks.'],
    'tapes': ['A box of tapes. None of them are labeled.'],
    'lamp': ["It's off."],
  },
  'neighbour_house': {
    'table': ['The table is set for four.'],
    'sink': ['The dishes are done.'],
    'stove': ['A pot of soup was on here. It smells good.'],
    'kettle': ['The kettle is still warm.'],
    'fridge': ['Vegetables, and a cake with a slice gone.'],
    'cabinet': ['Bowls, stacked by size.'],
    'bookshelf_1': ['Books about gardens.'],
    'bookshelf_2': ['Books about the weather.'],
    'sofa': ['A soft old sofa.'],
    'floor_lamp': ['A lamp.'],
    'plant_1': ['A house plant. The leaves have been dusted.'],
    'plant_2': ['A house plant. It gets the good light.'],
  },
  'couple_house': {
    'tv': ['Static. The sound is all the way up.'],
    'armchair_1': ['An old armchair. The cushion never sprang back.'],
    'armchair_2': ['An armchair. This is the comfortable one.'],
    'table': ['The table has just been wiped.'],
    'stove': ['An old stove, scrubbed clean.'],
    'kettle': ["It's full."],
    'sink': ['The sink is spotless.'],
    'fridge': ['Leftovers, with the day written on each one.'],
    'cabinet': ['The good plates.'],
    'floor_lamp': ['A lamp.'],
    'plant_1': ['A house plant. Somebody talks to it.'],
  },
  'couple_bedroom': {
    'bed': ['The bed is made. The corners are perfect.'],
    'bed_lamp': ['A lamp.'],
    'wardrobe': ['Winter coats, and it smells like mothballs.'],
    'dresser': ['Folded handkerchiefs.'],
    'radio': ['A radio. It is set to the news.'],
  },
  'lab_inside': {
    'tube_1': ['Something is asleep in the tube.'],
    'tube_2': ['Something is asleep in the tube.'],
    'tube_3': ['The tube is full of bubbles.'],
    'tube_4': ['Something is asleep in the tube.'],
    'tube_5': ['The tube is empty.'],
    'tube_6': ['Something is asleep in the tube.'],
    'computer': ['A list of monsters. Most of the pages are blank.'],
    'whiteboard': ['Fire beats grass. Grass beats water. Water beats fire.'],
    'control_panel': ['Rows of switches. A note says DO NOT TOUCH.'],
    'scope_desk': ['A microscope. Something in the dish is moving.'],
    'desk': ["The professor's desk. The notes are hard to read."],
    'bench': ['Instruments, all switched on.'],
    'cage_1': ['Something small is moving in the straw.'],
    'cage_2': ['The cage is empty.'],
    'cage_3': ['The cage is empty.'],
    'generator': ['A generator. It hums.'],
    'medicine_cabinet': ['Medicine for monsters.'],
    'notice_board': ['Photographs of tracks in the mud.'],
    'filing_1': ['It is locked.'],
    'filing_2': ['Field notes, going back thirty years.'],
    'bookshelf_1': ['Books about monsters.'],
    'bookshelf_2': ['Books about monsters, all by the professor.'],
    'basin': ['A sink. It is spotless.'],
  },
  'town': {
    'avWell1': ['An old stone well. It is a long way down.'],
    'vgNotice1': [
      'The town notice board.',
      '"The tall grass is off limits without a partner."',
    ],
    'vgSignpost1': ['North: the tall grass.', 'East: the laboratory.'],
    'bcRowboat1': ['A rowboat. It is tied up.'],
    'sfBench1': ['A bench by the water.'],
  },
  'road_1': {
    'vgSignpost1': ['South: the first town.', 'North: the second town.'],
  },
  'town_2': {
    'hall_door': ['It is locked.'],
    'vgSignpost1': [
      'East: the shop.',
      'South: the healing house.',
      'West: the road out of town.',
    ],
  },
  'heal_inside': {
    'healing_machine': ['The healing machine. It hums.'],
    'healing_tank_1': ['The tank is full of bubbles.'],
    'healing_tank_2': ['The tank is full of bubbles.'],
    'terminal': ['The computer is on.'],
    'notice_board': ['"Monsters are treated for free, day and night."'],
    'medicine_cabinet': ['Medicine for monsters.'],
    'basin': ['A sink. It is spotless.'],
  },
  'store_inside': {
    'cooler_1': ['Cold drinks.'],
    'cooler_2': ['Cold drinks.'],
    'magazines': ['Magazines. Most of them are about monsters.'],
    'notice_board': ['Lost things, found things, and a bus schedule.'],
    'barrel': ['A barrel. It is full.'],
    'bin': ['A trash can.'],
    'fruit_1': ['Fresh fruit.'],
    'fruit_2': ['Fresh fruit.'],
    'shelves_1': ['Cans, jars and boxes.'],
    'shelves_2': ['Cans, jars and boxes.'],
    'shelves_3': ['Cans, jars and boxes.'],
    'shelves_4': ['Cans, jars and boxes.'],
    'shelves_5': ['Cans, jars and boxes.'],
    'shelves_6': ['Cans, jars and boxes.'],
  },
  'ochre_house': {
    'bookshelf_1': ['Books about names, and where they come from.'],
    'bookshelf_2': ['Books about monsters.'],
    'radio': ['The radio is on, very low.'],
    'sofa': ['A soft old sofa.'],
    'fridge': ['Leftovers, and a jar of pickles.'],
    'sink': ['Two cups, upside down to dry.'],
    'stove': ['An old stove.'],
    'bed_1': ['The bed is made.'],
    'bed_2': ['The bed is made.'],
  },
  'plum_house': {
    'bookshelf': ['Schoolbooks.'],
    'armchair': ['An old armchair.'],
    'fridge': ['Juice, and a cake nobody has cut yet.'],
    'stove': ['An old stove. Something was baked in it.'],
    'sink': ['The dishes are done.'],
  },
  'plum_bedroom': {
    'bed': ['The bed is made.'],
    'dresser': ['Folded shirts.'],
    'radio': ['An old radio.'],
    'wardrobe': ['Coats, all of them made at home.'],
  },
};

/// These are more than looked at.
/// Whether that is a clock on a wall (`clock`, `clock_1`...).
bool isClock(String name) => _clock.hasMatch(name);
final _clock = RegExp(r'^clock(_\d+)?$');

const wallClock = 'clock', phone = 'phone', partnerSpot = 'partner_';

/// In the bedroom: where everyone rests, and where things are stored.
const bed = 'bed', computer = 'computer';

/// In a healing house: where anyone's monsters are stored.
const terminal = 'terminal';
