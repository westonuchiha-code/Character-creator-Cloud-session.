/// Another Warden: one who looks out for you, fights you once, and pays if
/// you win. Pure Dart. (None is in the game yet: who they are, where they
/// stand and what they have is still to be settled.)
library;

import 'dart:math' as math;

import '../battle/monsters.dart';
import 'people.dart';
import 'place.dart';
import 'walker.dart';

class Warden extends Someone {
  Warden(
    super.id,
    super.place,
    super.x,
    super.y,
    super.z,
    super.facing, {
    required this.name,
    required this.looks,
    required this.has,
    required this.pays,
    required this.before,
    required this.beatenSays,
    required this.after,
    this.sight = 5,
  }) : _home = (x, y, z, facing);

  /// What they are called, and whose file they are drawn from.
  final String name;
  @override
  final String looks;

  /// Their monsters (kind and level), in the order they come out.
  final List<(String, int)> has;

  /// What they pay for each level of the last of them.
  final int pays;
  int get prize => pays * has.last.$2;

  /// How far they see, metres: straight ahead only.
  final double sight;

  /// What they say before the fight, on being beaten, and from then on.
  final List<String> before, after;
  final String beatenSays;

  /// You have won: they do not fight again.
  bool beaten = false;

  final (double, double, double, double) _home;

  /// Back to where they stood, for another try.
  void goBack() {
    x = _home.$1;
    y = _home.$2;
    z = _home.$3;
    facing = _home.$4;
    speed = 0;
  }

  /// Their monsters, all well.
  List<Monster> team() => [
    for (final (kind, level) in has) Monster(kind, level),
  ];

  /// Whether you are in the straight line before them, with nothing between.
  bool sees(Walker you, Place p) {
    if (beaten || p.id != place || (you.y - y).abs() > 0.8) return false;
    final dx = you.x - x, dz = you.z - z;
    final s = math.sin(facing), c = math.cos(facing);
    final ahead = dx * s + dz * c, aside = dx * c - dz * s;
    if (ahead < 0.3 || ahead > sight || aside.abs() > 0.45) return false;
    // (Nor a low thing they could not walk past.)
    for (final h in const [0.4, 1.2]) {
      if (p.solids.clear(x, y + h, z, you.x, you.y + h, you.z) < 1) {
        return false;
      }
    }
    return true;
  }
}
