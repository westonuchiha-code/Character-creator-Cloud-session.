/// The fifteen types and what each does to each. Pure data.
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
  dragon('Dragon', special: true);

  const Element(this.label, {this.special = false});
  final String label;

  /// Its moves go by the special number, not by attack and defence.
  final bool special;
}

/// For each type of move: what it is strong on, weak on, and what it does
/// nothing to. Everything not named takes it as it comes.
const _chart = <Element, (Set<Element>, Set<Element>, Set<Element>)>{
  .normal: ({}, {.rock}, {.ghost}),
  .fire: ({.grass, .ice, .bug}, {.fire, .water, .rock, .dragon}, {}),
  .water: ({.fire, .ground, .rock}, {.water, .grass, .dragon}, {}),
  .electric: ({.water, .flying}, {.electric, .grass, .dragon}, {.ground}),
  .grass: (
    {.water, .ground, .rock},
    {.fire, .grass, .poison, .flying, .bug, .dragon},
    {},
  ),
  .ice: ({.grass, .ground, .flying, .dragon}, {.water, .ice}, {}),
  .fighting: (
    {.normal, .ice, .rock},
    {.poison, .flying, .psychic, .bug},
    {.ghost},
  ),
  .poison: ({.grass, .bug}, {.poison, .ground, .rock, .ghost}, {}),
  .ground: ({.fire, .electric, .poison, .rock}, {.grass, .bug}, {.flying}),
  .flying: ({.grass, .fighting, .bug}, {.electric, .rock}, {}),
  .psychic: ({.fighting, .poison}, {.psychic}, {}),
  .bug: ({.grass, .poison, .psychic}, {.fire, .fighting, .flying, .ghost}, {}),
  .rock: ({.fire, .ice, .flying, .bug}, {.fighting, .ground}, {}),
  .ghost: ({.psychic, .ghost}, {}, {.normal}),
  .dragon: ({.dragon}, {}, {}),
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
