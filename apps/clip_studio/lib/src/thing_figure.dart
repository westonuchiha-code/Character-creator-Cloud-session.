/// Anything else the creators export, on Clip Studio's stage as the file
/// has it: a car, a ride, an item, a weapon, a vehicle or a monster
/// (their .glb files, EXPORTS.md). It is placed and turned by its
/// actions (walking and running carry it along) and plays its own clips
/// by name (a monster's moves); a car seats character exports in its
/// `seat_<id>` nodes with their `carSeat_*` clips (car_kit's
/// [seatGlbCharacter], as a game sits them); a ride carries a character
/// export standing on it ([carry]).
library;

import 'dart:math' as math;
import 'dart:typed_data';

import 'package:car_kit/car_kit.dart' show seatGlbCharacter;
import 'package:engine3d/engine3d.dart';
import 'package:puppet_stage/clip_api.dart';

import 'export_figure.dart';

/// What a creator export is (`extras.kind`: car, ride, item...), or null.
String? exportKind(Uint8List glb) {
  try {
    final k = (glbChunks(glb).$1['extras'] as Map?)?['kind'];
    return k is String ? k : null;
  } on Object {
    return null;
  }
}

class ThingFigure extends Figure {
  ThingFigure._(this.glb, this.model, this.kind, this.extras, this.clips)
    : root = Node(name: 'actor')..add(Node(name: 'turn')..add(model.node));

  /// The file, and what was loaded from it.
  final Uint8List glb;
  final GltfModel model;

  /// Its `extras.kind` (car, ride, item, weapon, vehicle, monster...).
  final String kind;
  final Map extras;
  final Map<String, AnimationClip> clips;

  @override
  final Node root;

  @override
  Character? get rig => null;

  @override
  List<({String id, String label})> get moves => [
    for (final n in clips.keys) (id: n, label: n),
  ];

  /// Its size (metres: width, height, length), as the file says.
  List<double> get size => [
    for (final v in (extras['size'] as List?) ?? const [1, 1, 1])
      (v as num).toDouble(),
  ];

  /// The clip [move] plays (`own:<clip>`, its name; walking and running
  /// a clip named so, standing still an idle).
  AnimationClip? clipFor(String move) {
    final n = move.startsWith(ownPrefix)
        ? move.substring(ownPrefix.length)
        : move;
    final c = clips[n];
    if (c != null) return c;
    final words = switch (move) {
      'walk' => const ['walk', 'crawl', 'scuttle', 'hop'],
      'run' => const ['run', 'scuttle', 'walk'],
      'idle' => const ['idle', 'breath', 'stand'],
      _ => const <String>[],
    };
    for (final w in words) {
      for (final e in clips.entries) {
        if (e.key.toLowerCase().contains(w)) return e.value;
      }
    }
    return null;
  }

  @override
  void apply(ActorState st) {
    root
      ..position = Vector3(st.x, 0, st.z)
      ..rotation = Quaternion.axisAngle(
        Vector3(0, 1, 0),
        st.facing * math.pi / 180,
      );
    final clip = clipFor(st.move);
    if (clip == null) return;
    final prev = st.previous == null ? null : clipFor(st.previous!);
    if (prev != null && !identical(prev, clip) && st.blend < 1) {
      prev.apply(st.previousTime);
      clip.blend(st.moveTime, st.blend);
    } else {
      clip.apply(st.moveTime);
    }
  }

  /// The car's seats (`seat_<id>` nodes), by id.
  List<String> get seats => [
    for (final n in (glbChunks(glb).$1['nodes'] as List?) ?? const [])
      if (n is Map && '${n['name']}'.startsWith('seat_'))
        '${n['name']}'.substring(5),
  ];

  /// Sits [who] (a character export) in [seat] of this car, as the
  /// creator sits them: it rides along from then on. Throws if its file
  /// has no seated pose for this car's body and seat.
  void seat(ExportFigure who, String seat) {
    if (kind != 'car') throw FormatException('$kind has no seats');
    final e = seatGlbCharacter(
      carGlb: glb,
      car: model.node,
      characterGlb: who.glb,
      character: who.loaded,
      seat: seat,
    );
    if (e == null) {
      throw FormatException(
        '${who.name}: no seat "$seat" for this car in their file '
        '(seats: ${seats.join(', ')})',
      );
    }
    who.seated = e;
  }

  /// Puts [who] (a character export with riding clips) on this ride: the
  /// ride goes under their feet from then on, as their riding clips for
  /// its stance class put it (EXPORTS.md, "Riding").
  void carry(ExportFigure who) {
    if (kind != 'ride') throw FormatException('$kind is not a ride');
    final turn = root.children.first;
    turn.children.remove(model.node);
    who.standOn(model.node, extras);
  }

  /// Loads creator export [glb] ([name]: what to call it).
  static Future<ThingFigure> load(
    Uint8List glb, {
    String name = 'thing',
  }) async {
    final extras = (glbChunks(glb).$1['extras'] as Map?) ?? const {};
    final m = await loadGltfModel(glb, name: name);
    updateSkins(m.node);
    // Each clip loops as the file says.
    final info = extras['clips'];
    if (info is Map) {
      for (final e in m.animations.entries) {
        final i = info[e.key];
        if (i is Map && i['loop'] is bool) e.value.loop = i['loop'] as bool;
      }
    }
    return ThingFigure._(
      glb,
      m,
      '${extras['kind'] ?? 'model'}',
      extras,
      m.animations,
    );
  }
}
