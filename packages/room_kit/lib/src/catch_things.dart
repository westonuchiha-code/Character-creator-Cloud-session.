/// Things a creature is caught in: small hand-held objects that open, take
/// something in, shake, hold shut or break open, and open again to let it
/// out ([catchThings]). Ideas to pick from: none is a ball.
///
/// Each thing comes in four grades ([CatchThing.grades]), told apart by
/// shape as well as colour, each a Room Creator object of its own
/// (`<id>1` to `<id>4`, group `Catching`), with at least one clear
/// colourway that shows its modelled inside. Its moves are data
/// ([CatchClip]: keys on its moving parts and on the whole thing), played
/// on a node by [poseCatchThing] and written into its .glb as glTF
/// animations by [catchThingGlb], with the same keys in the node's extras.
library;

import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:character_kit/facet.dart' show FacetLook;
import 'package:engine3d/engine3d.dart';

import 'build.dart';
import 'catalogue.dart';
import 'catch_batch_a.dart';
import 'catch_batch_b.dart';
import 'catch_batch_c.dart';
import 'catch_matchbox.dart';
import 'colourways.dart';
import 'design.dart';
import 'finishes.dart' show RoomFinish;
import 'glb_export.dart';

/// The moves every thing has, in the order a catch plays them: in the
/// hand; thrown (or [catchSetDown], whichever suits it); opening; taking
/// the creature in; three nervous shakes; holding shut; or breaking open;
/// and, another time, opening to let the creature out (a move of its own,
/// never taking in played backwards).
const catchHeld = 'held',
    catchThrown = 'thrown',
    catchSetDown = 'setDown',
    catchOpen = 'open',
    catchTakeIn = 'takeIn',
    catchShake1 = 'shake1',
    catchShake2 = 'shake2',
    catchShake3 = 'shake3',
    catchHold = 'hold',
    catchBreakOpen = 'breakOpen',
    catchLetOut = 'letOut';

/// The moves each thing must have (and one of thrown or set down).
const catchClipNames = [
  catchHeld,
  catchOpen,
  catchTakeIn,
  catchShake1,
  catchShake2,
  catchShake3,
  catchHold,
  catchBreakOpen,
  catchLetOut,
];

/// The track of the whole thing in a [CatchClip] (the others are its
/// moving parts, by their [ShapeKit.movable] names).
const catchBody = 'body';

/// Where a part (or the whole thing) is at [t] seconds into a clip.
///
/// A moving part: [open] of its [Movable]'s travel (0 shut, 1 open; it
/// may pass either end: a lid bouncing), and on top of that moved [at]
/// metres and turned [turn] degrees about x, y and z, in that order (a
/// lid jumping on its hinge). The whole thing ([catchBody]): only [at]
/// and [turn], from where the game has put it, about its own middle
/// ([CatchThing.middle]).
///
/// Between keys everything goes evenly; [ease]: slow out of the key
/// before and slow into this one.
class CatchKey {
  const CatchKey(this.t, {this.open, this.at, this.turn, this.ease = false});
  final double t;
  final double? open;
  final List<double>? at, turn;
  final bool ease;

  Map<String, Object?> toJson() => {
    't': t,
    'open': ?open,
    'at': ?at,
    'turn': ?turn,
    if (ease) 'ease': true,
  };
}

/// One move: [seconds] long, its keys by part ([tracks]; a part with no
/// track stays shut and still), and the moments a game acts on ([marks],
/// seconds in): `in` (the creature is gone into it), `out` (it is out),
/// `snap` (it shuts), `burst` (it breaks open), `land` (it touches down),
/// `tick` (a rattle to make a sound on; any number: `tick1`, `tick2`).
class CatchClip {
  const CatchClip(
    this.name,
    this.seconds,
    this.tracks, {
    this.loop = false,
    this.marks = const {},
  });
  final String name;
  final double seconds;
  final bool loop;
  final Map<String, List<CatchKey>> tracks;
  final Map<String, double> marks;

  Map<String, Object?> toJson() => {
    'name': name,
    'seconds': seconds,
    if (loop) 'loop': true,
    if (marks.isNotEmpty) 'marks': marks,
    'tracks': {
      for (final e in tracks.entries)
        e.key: [for (final k in e.value) k.toJson()],
    },
  };
}

/// One idea. [shape] builds grade [g] (0 to 3) in object space: standing
/// or lying on y = 0 as it would on a table, its front +z, true size in
/// metres, shut, its opening parts as [ShapeKit.movable]s, its inside
/// modelled where it opens (what only a clear shell shows as
/// [ShapeKit.inside]). [slots] names grade [g]'s colours for colourways;
/// [ways] are its colourways after its own look, at least one of them
/// clear. [clips] are its moves (grades may differ: a heavier lid).
///
/// [mouth]: where the creature goes in and comes out (object space, the
/// thing shut and at rest); [mouthWay]: the way out of it (a unit
/// vector). [grip]: where the fingers hold it. [middle]: what it tumbles
/// about. [gradeLooks]: what tells each grade apart, in a few words.
class CatchThing {
  const CatchThing({
    required this.id,
    required this.label,
    required this.idea,
    required this.grades,
    required this.gradeLooks,
    required this.shape,
    required this.slots,
    required this.ways,
    required this.clips,
    required this.mouth,
    required this.mouthWay,
    required this.grip,
    required this.middle,
    this.delivered = catchThrown,
  });
  final String id, label, idea;

  /// The four grades' names, plainest first.
  final List<String> grades, gradeLooks;
  final void Function(ShapeKit k, int g) shape;
  final List<ColourSlot> Function(int g) slots;
  final List<RoomColourway> Function(int g) ways;
  final List<CatchClip> Function(int g) clips;
  final List<double> mouth, mouthWay, grip, middle;

  /// [catchThrown] or [catchSetDown]: how it gets to the creature.
  final String delivered;

  /// Grade [g]'s object id.
  String typeId(int g) => '$id${g + 1}';

  CatchClip clip(int g, String name) =>
      clips(g).firstWhere((c) => c.name == name);

  Map<String, Object?> toJson(int g) => {
    'thing': id,
    'label': label,
    'grade': g + 1,
    'gradeName': grades[g],
    'delivered': delivered,
    'mouth': mouth,
    'mouthWay': mouthWay,
    'grip': grip,
    'middle': middle,
    'clips': [for (final c in clips(g)) c.toJson()],
  };
}

/// Every idea.
final catchThings = <CatchThing>[
  catchMatchbox,
  ...catchThingsA,
  ...catchThingsB,
  ...catchThingsC,
];

/// How many grades each has.
const catchGrades = 4;

double _topOf(void Function(ShapeKit k) shape) {
  final k = ShapeKit();
  shape(k);
  var top = 0.01;
  for (final p in [...k.parts, ...k.inside]) {
    final pos = p.mesh.positions;
    for (var i = 0; i + 2 < pos.length; i += 3) {
      final v = p.transform.transformed3(
        Vector3(pos[i], pos[i + 1], pos[i + 2]),
      );
      if (v.y > top) top = v.y;
    }
  }
  return top;
}

/// The Room Creator's objects of them: every grade of every idea.
final catchObjects = <RoomObjectType>[
  for (final t in catchThings)
    for (var g = 0; g < catchGrades; g++)
      RoomObjectType(
        t.typeId(g),
        '${t.label}: ${t.grades[g]}',
        'Catching',
        1,
        1,
        _topOf((k) => t.shape(k, g)),
        (k) => t.shape(k, g),
        small: true,
      ),
];

final _byType = <String, (CatchThing, int)>{
  for (final t in catchThings)
    for (var g = 0; g < catchGrades; g++) t.typeId(g): (t, g),
};

/// The idea and grade (0 to 3) object [typeId] is, or null.
(CatchThing, int)? catchThingOf(String typeId) => _byType[typeId];

/// Their colour slots and colourways (colourways.dart reads them).
final catchSlots = <String, List<ColourSlot>>{
  for (final t in catchThings)
    for (var g = 0; g < catchGrades; g++) t.typeId(g): t.slots(g),
};
final catchColourways = <String, List<RoomColourway>>{
  for (final t in catchThings)
    for (var g = 0; g < catchGrades; g++) t.typeId(g): t.ways(g),
};

// ------------------------------------------------------------- playing

double _mix(double a, double b, double k) => a + (b - a) * k;

/// A track's values [time] seconds in: how far open, moved and turned.
(double, Vector3, Vector3) catchTrackAt(List<CatchKey> keys, double time) {
  var open = 0.0;
  var at = Vector3.zero(), turn = Vector3.zero();
  if (keys.isEmpty) return (open, at, turn);
  // (A value a key leaves out is what the key before it had.)
  double? o;
  List<double>? a, r;
  final full = <(double, double, Vector3, Vector3, bool)>[];
  for (final k in keys) {
    o = k.open ?? o;
    a = k.at ?? a;
    r = k.turn ?? r;
    full.add((
      k.t,
      o ?? 0,
      a == null ? Vector3.zero() : Vector3(a[0], a[1], a[2]),
      r == null ? Vector3.zero() : Vector3(r[0], r[1], r[2]),
      k.ease,
    ));
  }
  if (time <= full.first.$1) {
    final f = full.first;
    return (f.$2, f.$3, f.$4);
  }
  for (var i = 1; i < full.length; i++) {
    final p = full[i - 1], n = full[i];
    if (time <= n.$1) {
      var k = n.$1 == p.$1 ? 1.0 : (time - p.$1) / (n.$1 - p.$1);
      if (n.$5) k = k * k * (3 - 2 * k);
      open = _mix(p.$2, n.$2, k);
      at = p.$3 + (n.$3 - p.$3) * k;
      turn = p.$4 + (n.$4 - p.$4) * k;
      return (open, at, turn);
    }
  }
  final l = full.last;
  return (l.$2, l.$3, l.$4);
}

Quaternion _turned(Vector3 degrees) {
  const d = math.pi / 180;
  return Quaternion.axisAngle(Vector3(0, 0, 1), degrees.z * d) *
      Quaternion.axisAngle(Vector3(0, 1, 0), degrees.y * d) *
      Quaternion.axisAngle(Vector3(1, 0, 0), degrees.x * d);
}

/// Where moving part [m] is and how it is turned, [open] of its travel,
/// moved [at] and turned [turn] (degrees) on top (its parent's space).
(Vector3, Quaternion) catchPartPose(
  Movable m,
  Map<String, Movable> all,
  double open,
  Vector3 at,
  Vector3 turn,
) {
  final base = m.parent == null
      ? Vector3.zero()
      : all[m.parent!]?.pivot ?? Vector3.zero();
  final own = m.axis == null
      ? Quaternion.identity()
      : Quaternion.axisAngle(m.axis!, m.rest + m.angle * open);
  return (
    m.pivot - base + (m.slide ?? Vector3.zero()) * open + at,
    own * _turned(turn),
  );
}

/// Where the whole thing is and how it is turned by its [catchBody]
/// track's [at] and [turn] (turned about [middle]).
(Vector3, Quaternion) catchBodyPose(
  List<double> middle,
  Vector3 at,
  Vector3 turn,
) {
  final q = _turned(turn);
  final c = Vector3(middle[0], middle[1], middle[2]);
  return (c - q.rotated(c) + at, q);
}

Node? _find(Node n, String name) {
  if (n.name == name) return n;
  for (final c in n.children) {
    if (_find(c, name) case final f?) return f;
  }
  return null;
}

/// Poses [root] (an [objectNode] of one of [catchObjects]) as [clip] has
/// it [time] seconds in, from [home] (where it stands at rest).
void poseCatchThing(
  Node root,
  String typeId,
  CatchClip clip,
  double time, {
  Vector3? home,
}) {
  final (thing, g) = catchThingOf(typeId)!;
  final k = ShapeKit();
  thing.shape(k, g);
  for (final e in k.moving.entries) {
    final node = _find(root, 'x_${e.key}');
    if (node == null) continue;
    final (open, at, turn) = catchTrackAt(clip.tracks[e.key] ?? const [], time);
    final (p, q) = catchPartPose(e.value, k.moving, open, at, turn);
    node.position = p;
    node.rotation = q;
  }
  final (_, at, turn) = catchTrackAt(clip.tracks[catchBody] ?? const [], time);
  final (p, q) = catchBodyPose(thing.middle, at, turn);
  root.position = (home ?? Vector3.zero()) + p;
  root.rotation = q;
}

// ------------------------------------------------------------ the file

Map<String, (RoomFinish, Uint32List)>? _bare;

/// How many times a second a clip is sampled into the file.
const catchGlbRate = 30;

/// Object [typeId] (one of [catchObjects]) on its own as a .glb, in
/// [colourway] (null: its own look): node `obj_x` (the whole thing; its
/// extras' `catch` has [CatchThing.toJson]: the mouth, the grip and every
/// clip's keys and marks), its moving parts in nodes `x_<part>` on their
/// pivots, and each clip as a glTF animation of that name turning and
/// moving those nodes.
Uint8List catchThingGlb(
  String typeId, {
  String? colourway,
  FacetLook look = FacetLook.clean,
}) {
  final (thing, g) = catchThingOf(typeId)!;
  final t = roomObjectType(typeId)!;
  final part = objectPart(t, colourway: colourway);
  // (The room exporter's file of a room with nothing in it but the
  // thing: its materials, pictures and clear plastic as in any room.)
  final design = RoomDesign(name: typeId, width: 4, depth: 4, height: 3);
  final model = RoomModel(
    design,
    RoomPart('room', children: [part]),
    _bare ??= buildRoomModel(design).textures,
    const [],
  );
  final glb = exportRoomModelGlb(model, look: look);
  final data = ByteData.sublistView(glb);
  final jsonLength = data.getUint32(12, Endian.little);
  final json = jsonDecode(
    utf8.decode(Uint8List.sublistView(glb, 20, 20 + jsonLength)),
  ) as Map<String, Object?>;
  final binStart = 20 + jsonLength + 8;
  final bin = BytesBuilder(copy: false)
    ..add(Uint8List.sublistView(glb, binStart));
  var length = glb.length - binStart;

  final nodes = (json['nodes']! as List).cast<Map<String, Object?>>();
  int nodeOf(String name) => nodes.indexWhere((n) => n['name'] == name);
  final views = (json['bufferViews']! as List);
  final accessors = (json['accessors']! as List);

  int floats(List<double> values, String type, {bool range = false}) {
    final bytes = Float32List.fromList(values).buffer.asUint8List();
    views.add({'buffer': 0, 'byteOffset': length, 'byteLength': bytes.length});
    bin.add(bytes);
    length += bytes.length;
    final per = switch (type) {
      'SCALAR' => 1,
      'VEC3' => 3,
      _ => 4,
    };
    accessors.add({
      'bufferView': views.length - 1,
      'componentType': 5126,
      'count': values.length ~/ per,
      'type': type,
      if (range) 'min': [values.reduce(math.min)],
      if (range) 'max': [values.reduce(math.max)],
    });
    return accessors.length - 1;
  }

  final k = ShapeKit();
  thing.shape(k, g);
  final root = nodeOf('obj_x');
  final home = ((nodes[root]['translation'] as List?) ?? const [0, 0, 0])
      .cast<num>();
  final animations = <Map<String, Object?>>[];
  for (final clip in thing.clips(g)) {
    final steps = math.max(1, (clip.seconds * catchGlbRate).ceil());
    final times = [for (var i = 0; i <= steps; i++) clip.seconds * i / steps];
    final input = floats(times, 'SCALAR', range: true);
    final samplers = <Map<String, Object?>>[];
    final channels = <Map<String, Object?>>[];
    void track(int node, List<(Vector3, Quaternion)> poses) {
      if (node < 0) return;
      samplers.add({
        'input': input,
        'interpolation': 'LINEAR',
        'output': floats([
          for (final (p, _) in poses) ...[p.x, p.y, p.z],
        ], 'VEC3'),
      });
      channels.add({
        'sampler': samplers.length - 1,
        'target': {'node': node, 'path': 'translation'},
      });
      samplers.add({
        'input': input,
        'interpolation': 'LINEAR',
        'output': floats([
          for (final (_, q) in poses) ...[q.x, q.y, q.z, q.w],
        ], 'VEC4'),
      });
      channels.add({
        'sampler': samplers.length - 1,
        'target': {'node': node, 'path': 'rotation'},
      });
    }

    track(root, [
      for (final time in times)
        () {
          final (_, at, turn) = catchTrackAt(
            clip.tracks[catchBody] ?? const [],
            time,
          );
          final (p, q) = catchBodyPose(thing.middle, at, turn);
          return (
            p +
                Vector3(
                  home[0].toDouble(),
                  home[1].toDouble(),
                  home[2].toDouble(),
                ),
            q,
          );
        }(),
    ]);
    for (final e in k.moving.entries) {
      track(nodeOf('x_${e.key}'), [
        for (final time in times)
          () {
            final (open, at, turn) = catchTrackAt(
              clip.tracks[e.key] ?? const [],
              time,
            );
            return catchPartPose(e.value, k.moving, open, at, turn);
          }(),
      ]);
    }
    animations.add({
      'name': clip.name,
      'samplers': samplers,
      'channels': channels,
    });
  }
  json['animations'] = animations;
  (nodes[root]['extras'] as Map<String, Object?>)['catch'] = thing.toJson(g);
  (json['buffers']! as List)[0] = {'byteLength': length};

  final jsonBytes = utf8.encode(jsonEncode(json));
  final jsonPad = (4 - jsonBytes.length % 4) % 4;
  final binBytes = bin.takeBytes();
  final binPad = (4 - binBytes.length % 4) % 4;
  final total =
      12 + 8 + jsonBytes.length + jsonPad + 8 + binBytes.length + binPad;
  final out = ByteData(total);
  out.setUint32(0, 0x46546C67, Endian.little);
  out.setUint32(4, 2, Endian.little);
  out.setUint32(8, total, Endian.little);
  out.setUint32(12, jsonBytes.length + jsonPad, Endian.little);
  out.setUint32(16, 0x4E4F534A, Endian.little);
  final bytes = out.buffer.asUint8List();
  bytes.setRange(20, 20 + jsonBytes.length, jsonBytes);
  bytes.fillRange(20 + jsonBytes.length, 20 + jsonBytes.length + jsonPad, 0x20);
  final b = 20 + jsonBytes.length + jsonPad;
  out.setUint32(b, binBytes.length + binPad, Endian.little);
  out.setUint32(b + 4, 0x004E4942, Endian.little);
  bytes.setRange(b + 8, b + 8 + binBytes.length, binBytes);
  return bytes;
}
