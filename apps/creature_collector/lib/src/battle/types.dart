/// The seventeen types and what each does to each. Pure data.
library;

enum Element {
  normal('Normal'),
  fire('Fire', special: true),
  water('Water', special: true),
  electric('Electric', special: true),
  grass('Grass', special: true),
  ice('Ice', special: true),
  fighting('Fighting'),
  poison('Poison'),
  ground('Ground'),
  flying('Flying'),
  psychic('Psychic', special: true),
  bug('Bug'),
  rock('Rock'),
  ghost('Ghost'),
  dragon('Dragon', special: true),
  dark('Dark', special: true),
  steel('Steel');

  const Element(this.label, {this.special = false});
  final String label;

  /// Its moves go by the two special numbers, not by attack and defence.
  final bool special;
}

/// For each type of move: what it is strong on, weak on, and what it does
/// nothing to. Everything not named takes it as it comes. (The second
/// generation's chart.)
const _chart = <Element, (Set<Element>, Set<Element>, Set<Element>)>{
  .normal: ({}, {.rock, .steel}, {.ghost}),
  .fire: (
    {.grass, .ice, .bug, .steel},
    {.fire, .water, .rock, .dragon},
    {}, //
  ),
  .water: ({.fire, .ground, .rock}, {.water, .grass, .dragon}, {}),
  .electric: ({.water, .flying}, {.electric, .grass, .dragon}, {.ground}),
  .grass: (
    {.water, .ground, .rock},
    {.fire, .grass, .poison, .flying, .bug, .dragon, .steel},
    {},
  ),
  .ice: (
    {.grass, .ground, .flying, .dragon},
    {.fire, .water, .ice, .steel},
    {}, //
  ),
  .fighting: (
    {.normal, .ice, .rock, .dark, .steel},
    {.poison, .flying, .psychic, .bug},
    {.ghost},
  ),
  .poison: ({.grass}, {.poison, .ground, .rock, .ghost}, {.steel}),
  .ground: (
    {.fire, .electric, .poison, .rock, .steel},
    {.grass, .bug},
    {.flying}, //
  ),
  .flying: ({.grass, .fighting, .bug}, {.electric, .rock, .steel}, {}),
  .psychic: ({.fighting, .poison}, {.psychic, .steel}, {.dark}),
  .bug: (
    {.grass, .psychic, .dark},
    {.fire, .fighting, .poison, .flying, .ghost, .steel},
    {},
  ),
  .rock: ({.fire, .ice, .flying, .bug}, {.fighting, .ground, .steel}, {}),
  .ghost: ({.psychic, .ghost}, {.dark, .steel}, {.normal}),
  .dragon: ({.dragon}, {.steel}, {}),
  .dark: ({.psychic, .ghost}, {.fighting, .dark, .steel}, {}),
  .steel: ({.ice, .rock}, {.fire, .water, .electric, .steel}, {}),
};

/// How many times over a [move] of that type hurts something [of] these
/// types: 0, a quarter, a half, 1, 2 or 4.
double strength(Element move, List<Element> of) {
  final (strong, weak, none) = _chart[move]!;
  var k = 1.0;
  for (final t in of) {
    if (none.contains(t)) return 0;
    if (strong.contains(t)) k *= 2;
    if (weak.contains(t)) k /= 2;
  }
  return k;
}
