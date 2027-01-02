/// The rare colours of the ready-made rat monsters, by the monster's
/// name: the best first, then the alternates.
library;

import '../rare.dart';

const ratRares = <String, List<RareLook>>{
  // A black iron idol hooded in gold leaf that grows into a tarnished
  // king; or a nursery toy that grows into the thing left in the attic.
  'Hooded Rat': [
    RareLook(
      'gildedHood',
      'Gilded Hood',
      colors: {
        'fur': 0xFFE8B030,
        'belly': 0xFF2A2430,
        'marking': 0xFF241E2C,
        'skin': 0xFFD89A28,
        'eyes': 0xFFE83030,
        'teeth': 0xFFF8E8A0,
        'claws': 0xFFE8B030,
        'whiskers': 0xFFF0D060,
        'inner': 0xFF8A1C28,
      },
      parts: {'finish': 'gilt', 'eyeLook': 'bright'},
      about: 'A black iron idol with a hood of gold leaf and ruby eyes.',
    ),    RareLook(
      'ragDoll',
      'Rag Doll',
      colors: {
        'fur': 0xFF2E62B8,
        'belly': 0xFFF2E2C4,
        'marking': 0xFFF2E2C4,
        'skin': 0xFFF08AA0,
        'eyes': 0xFF101014,
        'teeth': 0xFFF8F0E0,
        'claws': 0xFFF08AA0,
        'whiskers': 0xFFD01E30,
        'inner': 0xFFF0B428,
      },
      parts: {'finish': 'plush'},
      about: 'A stitched nursery toy: denim hood, mustard patches, buttons.',
    ),

  ],
  'Plague King': [
    RareLook(
      'tarnishedKing',
      'Tarnished King',
      colors: {
        'fur': 0xFFE0A828,
        'belly': 0xFF8A6A20,
        'marking': 0xFFB07C18,
        'skin': 0xFFB88A28,
        'eyes': 0xFFE83030,
        'teeth': 0xFFF8E8A0,
        'claws': 0xFF141010,
        'whiskers': 0xFFE8C040,
        'inner': 0xFF6A1020,
      },
      parts: {'finish': 'tarnish'},
      about: 'The gold idol gone black and green, and come out in boils.',
    ),    RareLook(
      'atticToy',
      'Attic Toy',
      colors: {
        'fur': 0xFF3A62A8,
        'belly': 0xFFE0CFA8,
        'marking': 0xFF5A82C0,
        'skin': 0xFFC86A88,
        'eyes': 0xFF101014,
        'teeth': 0xFFE8D890,
        'claws': 0xFFC86A88,
        'whiskers': 0xFFC01828,
        'inner': 0xFFE0A020,
      },
      parts: {'finish': 'mothEaten'},
      about: 'The nursery toy years on: mouldy, holed, a button gone.',
    ),

  ],
};
