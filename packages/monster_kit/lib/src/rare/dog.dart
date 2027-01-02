/// The rare colours of the ready-made dog monsters, by the monster's
/// name: the best first, then the alternates.
library;

import '../rare.dart';

// One family, one idea: each is a made thing, not a born one. The terrier
// is a tin toy; what it turns into is a neon sign, a glass ornament, a
// bronze out of the river, a marble off a tomb.
const dogRares = <String, List<RareLook>>{
  'Scruffy Terrier': [
    RareLook(
      'tinToy',
      'Tin Toy',
      parts: {'finish': 'tin'},
      colors: {
        'coat': 0xFFF0BC20,
        'pattern': 0xFFD82C20,
        'under': 0xFFF8E8B0,
        'points': 0xFFF8E8B0,
        'nose': 0xFF1A1618,
        'eyes': 0xFF2060D0,
        'claws': 0xFF1A1618,
        'tongue': 0xFFD82C20,
        'collar': 0xFF2060D0,
      },
      about: 'A wind-up toy printed yellow and red, scratched and rusting at the seams.',
    ),
    RareLook(
      'mantelDog',
      'Mantel Dog',
      parts: {'finish': 'porcelain'},
      colors: {
        'coat': 0xFFFAF8F2,
        'pattern': 0xFFD0601C,
        'under': 0xFFFFFFFF,
        'nose': 0xFF1A1410,
        'eyes': 0xFF1A1410,
        'claws': 0xFFE8C040,
        'collar': 0xFFE8C040,
      },
      about: 'A china dog off a mantelpiece: white, rust ears, a gilt collar, crazed.',
    ),
  ],
  'Lightning Hound': [
    RareLook(
      'neonSign',
      'Neon Sign',
      parts: {'finish': 'neon'},
      colors: {
        'coat': 0xFF100C18,
        'pattern': 0xFF08060C,
        'under': 0xFF181220,
        'points': 0xFF181220,
        'nose': 0xFF08060C,
        'eyes': 0xFF30FFD0,
        'claws': 0xFFFF2A8A,
        'tongue': 0xFFFF2A8A,
        'glow': 0xFFFF2A8A,
        'glowHot': 0xFFFFF4C8,
      },
      about:
          'Black, wired with hot pink tubes: the lightning, bent into a sign.',
    ),
    RareLook(
      'radiograph',
      'Radiograph',
      parts: {'finish': 'xray'},
      colors: {
        'coat': 0xFF0A1622,
        'points': 0xFFCCE8FF,
        'nose': 0xFF04080C,
        'eyes': 0xFFFFFFFF,
        'claws': 0xFFCCE8FF,
        'glow': 0xFFFFC820,
        'glowHot': 0xFFFFFFE0,
      },
      about: 'Lit through by the strike: its bones show, and the scar is gold.',
    ),
    RareLook(
      'redSprite',
      'Red Sprite',
      colors: {
        'coat': 0xFF6A1422,
        'pattern': 0xFF3A0A14,
        'under': 0xFF8A2434,
        'points': 0xFF8A2434,
        'nose': 0xFF1C060A,
        'eyes': 0xFFFFE848,
        'claws': 0xFF1C060A,
        'glow': 0xFFFFD830,
        'glowHot': 0xFFFFFFF0,
      },
      about: 'Blood red, the lightning in it gone gold.',
    ),
  ],
  'Snow Fox Dog': [
    RareLook(
      'frostedGlass',
      'Frosted Glass',
      parts: {'finish': 'frost'},
      colors: {
        'coat': 0xFF8CC8F0,
        'pattern': 0xFF3A5AB0,
        'under': 0xFFE8F8FF,
        'points': 0xFF24348A,
        'nose': 0xFF24348A,
        'eyes': 0xFFFF3858,
        'claws': 0xFFE8F8FF,
        'tongue': 0xFF8CA8F0,
      },
      about: 'A glass ornament with frost grown over it, and red eyes inside.',
    ),
    RareLook(
      'ink',
      'Ink',
      colors: {
        'coat': 0xFF18161E,
        'pattern': 0xFF0A0A10,
        'under': 0xFF0E0C14,
        'points': 0xFFF6F2EA,
        'nose': 0xFFF6F2EA,
        'eyes': 0xFFF0A020,
        'claws': 0xFFF6F2EA,
      },
      about: 'The other way round: black as ink, in a white mask.',
    ),
  ],
  'Woolly Water Dog': [
    RareLook(
      'drownedBronze',
      'Drowned Bronze',
      parts: {'finish': 'verdigris'},
      colors: {
        'coat': 0xFFB87830,
        'pattern': 0xFF5A341A,
        'under': 0xFFC89048,
        'points': 0xFFC89048,
        'nose': 0xFF2A1A10,
        'eyes': 0xFFF4E860,
        'claws': 0xFF2A1A10,
        'tongue': 0xFF3A8A78,
      },
      about: 'A bronze dog pulled out of the river, green where the water sat.',
    ),
    RareLook(
      'oilOnWater',
      'Oil on Water',
      parts: {'finish': 'oilSlick'},
      colors: {
        'coat': 0xFF141820,
        'pattern': 0xFF2A3040,
        'under': 0xFF1C2230,
        'nose': 0xFF0A0A10,
        'eyes': 0xFFF4F0E8,
      },
      about: 'Black curls, with a rainbow film over them.',
    ),
  ],
  'White Bulldog': [
    RareLook(
      'mendedMarble',
      'Mended Marble',
      parts: {'finish': 'marble'},
      colors: {
        'coat': 0xFFF0F0F4,
        'pattern': 0xFFB8BCCC,
        'under': 0xFFFFFFFF,
        'points': 0xFFD8D8E0,
        'nose': 0xFF7A8094,
        'eyes': 0xFFE8C040,
        'claws': 0xFFE8C040,
        'tongue': 0xFFC8C8D4,
        'collar': 0xFFE8C040,
        'tag': 0xFFE8C040,
      },
      about:
          'A statue off a tomb, broken once and put back together with gold.',
    ),
    RareLook(
      'tinBulldog',
      'Tin Bulldog',
      parts: {'finish': 'tin'},
      colors: {
        'coat': 0xFF28A060,
        'pattern': 0xFF106038,
        'under': 0xFFF0E8C0,
        'points': 0xFFF0E8C0,
        'nose': 0xFF1A1618,
        'eyes': 0xFFE02828,
        'collar': 0xFFE02828,
      },
      about: 'The toy-box bulldog: printed green tin, rust coming through.',
    ),
    RareLook(
      'blackGlass',
      'Black Glass',
      parts: {'finish': 'obsidian'},
      colors: {
        'coat': 0xFF221830,
        'pattern': 0xFF0A0810,
        'under': 0xFF30243E,
        'points': 0xFF30243E,
        'nose': 0xFF0A0810,
        'eyes': 0xFFFF3040,
        'claws': 0xFFD0D8FF,
        'collar': 0xFF0A0810,
        'tag': 0xFFD0D8FF,
      },
      about: 'Knapped out of black glass, every edge a white line.',
    ),
  ],
};
