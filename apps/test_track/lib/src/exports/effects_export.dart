/// The creators' effects as the game reads them (EXPORTS.md, Effects):
/// a flipbook (`<name>.vfx.json` beside its picture) and a racing rig
/// (`<name>.racingrig.json`: flipbooks laid out round a seat of a car).
library;

import 'dart:convert';

import '../sim/vec.dart';
import 'glb.dart';

/// The grounds a wheel throws up something of, by the name in their rigs
/// (`racing_rig_tyre_spray_<ground>_<strength>`): what the asset tool
/// exports and `TyreSmoke` lays under the wheels.
const sprayedGrounds = ['dirt', 'gravel', 'grass', 'snow'];

/// An effect's sheet: square frames in rows.
class Flipbook {
  Flipbook._(Json j)
    : name = j['name']! as String,
      image = j['image']! as String,
      frames = (j['frameCount']! as num).toInt(),
      columns = ((j['columns'] ?? j['frameCount'])! as num).toInt(),
      rows = ((j['rows'] ?? 1) as num).toInt(),
      fps = (j['fps']! as num).toDouble(),
      loop = j['loop'] == true,
      additive = j['blend'] == 'additive',
      metres = (j['billboardMetres']! as num).toDouble(),
      pivotX = ((j['pivot']! as List)[0] as num).toDouble(),
      pivotY = ((j['pivot']! as List)[1] as num).toDouble(),
      aimDegrees = (j['aimDegrees'] as num?)?.toDouble() ?? 0 {
    if (j['format'] != 'vfx-flipbook/1') {
      throw FormatException('$name: not a flipbook (${j['format']})');
    }
  }

  factory Flipbook.parse(String text) =>
      Flipbook._(jsonDecode(text) as Map<String, Object?>);

  /// Its name and its picture's file.
  final String name, image;
  final int frames;

  /// How the picture lays its frames out, from the top left.
  final int columns, rows;
  final double fps;
  final bool loop;

  /// Its light is added to what is behind it (sparks, flashes).
  final bool additive;

  /// How much world a frame covers, and the point of it (from its top
  /// left) that stands on what it is laid on.
  final double metres, pivotX, pivotY;

  /// Which way it points in the sheet: 0 right, 180 left.
  final double aimDegrees;

  double get seconds => frames / fps;
}

/// How a rig's card turns (EXPORTS.md, Racing rig: facings).
enum CardFacing { upright, axis, side, end, ground }

class RigCard {
  RigCard._(Json j)
    : effect = j['effect']! as String,
      at = _vec(j['at']),
      scale = (j['scale']! as num).toDouble(),
      frame = (j['frame']! as num).toInt(),
      facing = CardFacing.values.byName(j['facing']! as String),
      dir = j['dir'] == null ? Vec3.unitZ : _vec(j['dir']).normalized(),
      opacity = (j['opacity'] as num?)?.toDouble() ?? 1;

  final String effect;

  /// Its place and the way it points, in the seat's space.
  final Vec3 at, dir;
  final double scale, opacity;
  final int frame;
  final CardFacing facing;
}

/// What a rig leaves along the car's path.
class RigTrail {
  RigTrail._(Json j)
    : effect = j['effect']! as String,
      every = (j['every']! as num).toDouble(),
      at = _vec(j['at']),
      scale = (j['scale']! as num).toDouble(),
      jitter = (j['jitter'] as num?)?.toDouble() ?? 0;

  final String effect;
  final double every, scale, jitter;
  final Vec3 at;
}

class RacingRigFile {
  RacingRigFile._(Json j)
    : name = j['name']! as String,
      cards = [for (final c in j['cards']! as List) RigCard._(c as Json)],
      trails = [
        for (final t in (j['trails'] as List?) ?? const [])
          RigTrail._(t as Json),
      ] {
    if (j['format'] != 'vfx-racing-rig/1') {
      throw FormatException('$name: not a racing rig (${j['format']})');
    }
  }

  factory RacingRigFile.parse(String text) =>
      RacingRigFile._(jsonDecode(text) as Map<String, Object?>);

  final String name;
  final List<RigCard> cards;
  final List<RigTrail> trails;
}

Vec3 _vec(Object? v) {
  final (x, y, z) = jsonXyz(v, 'effect');
  return Vec3(x, y, z);
}
