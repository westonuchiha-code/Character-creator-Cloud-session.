/// The cast to pick from: Wardens for the roads, the wood, the cave and the
/// hall, and people for the two towns, each dressed in the Character Creator
/// (non-anime). Nobody here is in the game until they are picked: they
/// replace nobody. The export writes each as `cast_<id>.glb` with the moves
/// named here (`ONLY=cast`); WARDENS.md lists them.
library;

import 'package:character_kit/realistic.dart';

import 'cast_road.dart';
import 'cast_town.dart';
import 'cast_wild.dart';

/// Where somebody of the cast belongs.
enum CastPlace {
  road1('The first road', true),
  wood('The wood', true),
  cave('The cave', true),
  road2('The second road', true),
  hall('The hall', true),
  town1('The first town', false),
  town2('The second town', false);

  const CastPlace(this.label, this.warden);
  final String label;

  /// Whether those here fight you.
  final bool warden;
}

class CastMember {
  const CastMember(
    this.id,
    this.design, {
    required this.place,
    required this.who,
    required this.stand,
    required this.talk,
    this.walk = 'walk',
    this.monsters = const [],
    this.win,
    this.lose,
    this.more = const [],
  });

  /// Its file's name after `cast_`.
  final String id;
  final RealisticDesign Function() design;
  final CastPlace place;

  /// One line on who they are.
  final String who;

  /// The monsters that suit them (the export's names: `hoodedRat`).
  final List<String> monsters;

  /// How they stand waiting (before a fight, for a Warden), walk up and
  /// have their say.
  final String stand, walk, talk;

  /// What a Warden does on winning and on losing.
  final String? win, lose;

  /// Any other move of theirs (a seat, something handed over).
  final List<String> more;

  /// The name they go by: their design's.
  String get name => design().name;

  /// Every move in their file.
  List<String> get moves =>
      {'idle', stand, walk, talk, ?win, ?lose, ...more}.toList();
}

/// Everybody, the Wardens first, in the order you would meet them.
final cast = <CastMember>[
  for (final place in CastPlace.values)
    for (final c in [...castRoad, ...castWild, ...castTown])
      if (c.place == place) c,
];

CastMember castNamed(String id) => cast.firstWhere((c) => c.id == id);
