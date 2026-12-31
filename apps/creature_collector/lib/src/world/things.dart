/// What things say when they are looked at, by place and by the name the
/// room gives them (`obj_<name>`). A row here is all a thing needs.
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
    'jar_shelf': ['Jam from Mom. Every jar has a date on it.'],
    'table': ['A table for four. You use the one chair.'],
    'mug': ['Cold coffee.'],
    'cabinet': ['The good plates. They came with the house.'],
    'bin': ["It's full."],
    'notice_board': [
      'Bills, a bus schedule, and a note in your own writing:',
      '"FIRST DAY. DON\'T BE LATE."',
    ],
    'sofa': ['A soft old sofa. It is hard to get up from.'],
    'armchair': ['A good chair. It was the first thing you bought.'],
    'floor_lamp': ['A lamp.'],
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
    'scope': ['A microscope.'],
    'medicine_cabinet': ['Medicine for monsters.'],
    'notice_board': ['Photographs of tracks in the mud.'],
    'filing_1': ['It is locked.'],
    'filing_2': ['Field notes, going back thirty years.'],
    'filing_3': ['It is locked.'],
    'bookshelf_1': ['Books about monsters.'],
    'bookshelf_2': ['Books about monsters, all by the professor.'],
    'basin': ['A sink. It is spotless.'],
  },
  'town': {
    'rival_door': ['The door is locked. Nobody is home.'],
    'couple_door': ['The door is locked.'],
    'gamer_door': ['The door is locked. Something is beeping inside.'],
    'store_door': ['CLOSED. Back soon.'],
    'avWell1': ['An old stone well. It is a long way down.'],
    'vgNotice1': [
      'The town notice board.',
      '"The tall grass is off limits without a partner."',
    ],
    'vgSignpost1': ['North: the tall grass.', 'East: the laboratory.'],
    'sfPostBox1': ['A mailbox. It is empty.'],
    'bcRowboat1': ['A rowboat. It is tied up.'],
    'sfBench1': ['A bench by the water.'],
  },
};

/// These are more than looked at.
const wallClock = 'clock', phone = 'phone', partnerSpot = 'partner_';

/// In the bedroom: where everyone rests, and where things are stored.
const bed = 'bed', computer = 'computer';
