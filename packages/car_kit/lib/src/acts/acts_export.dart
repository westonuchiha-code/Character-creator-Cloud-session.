/// A car's feelings and moves in its .glb (EXPORTS.md, Cars: Feelings and
/// moves): each act a clip that moves the car's own parts, and beside it
/// what a clip cannot hold (lamps, effects, colour) as cues with times.
library;

import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:character_kit/facet.dart' show turnNoseXToZ;
import 'package:engine3d/engine3d.dart';
import 'package:vfx_kit/vfx_kit.dart' as vfx;

import '../lights.dart';
import '../model.dart';
import 'acts.dart';

/// The nodes the clips move a car by. The car's own node is left to the
/// game: [actMoveNode] under it carries the whole car, [actBodyNode] the
/// body on its springs, `act.corner.*` what steers and
/// `act.roll.*` what rolls at each wheel. (`act.hold.*`, under those, never
/// move: they let a wheel keep its own place in the car, so that a game
/// finds a hub in the wheel's node with or without the clips.)
const actMoveNode = 'act.move', actBodyNode = 'act.body';

/// How far a key left out may be from where the car then is: metres, and
/// for a turn, parts of its quaternion (about a tenth of a degree).
const _near = 0.0005, _nearTurn = 0.0008;

double _r(double v, [int places = 10000]) => (v * places).round() / places;

/// [v] in the file's axes (nose +Z).
List<double> _v(Vector3 v) => [
  for (final c in turnNoseXToZ(v.x, v.y, v.z)) _r(c),
];

/// [q] in the file's axes.
List<double> _q(Quaternion q) => [...turnNoseXToZ(q.x, q.y, q.z), q.w];

/// Times and values of one channel, thinned: a key that the line between
/// its neighbours already gives within [near] is left out.
({List<double> t, List<List<double>> v}) _thin(
  List<double> t,
  List<List<double>> v,
  double near,
) {
  final keep = <int>[0];
  var a = 0;
  for (var b = 2; b < t.length; b++) {
    var ok = true;
    for (var i = a + 1; i < b && ok; i++) {
      final u = (t[i] - t[a]) / (t[b] - t[a]);
      for (var c = 0; c < v[i].length && ok; c++) {
        ok = (v[a][c] + (v[b][c] - v[a][c]) * u - v[i][c]).abs() <= near;
      }
    }
    if (!ok) keep.add(a = b - 1);
  }
  if (t.length > 1) keep.add(t.length - 1);
  return (t: [for (final i in keep) t[i]], v: [for (final i in keep) v[i]]);
}

/// Each turn the short way from the one before it.
List<List<double>> _shortWay(List<List<double>> q) {
  final out = [q.first];
  for (final n in q.skip(1)) {
    final p = out.last;
    var d = 0.0;
    for (var c = 0; c < 4; c++) {
      d += p[c] * n[c];
    }
    out.add(d < 0 ? [for (final c in n) -c] : n);
  }
  return out;
}

/// [glb] (from `exportCarGlb` of [m]) with [acts] in it as clips. The car
/// stands exactly as it did: its parts are only put under the nodes the
/// clips move ([actMoveNode] and those under it).
Uint8List withCarActs(Uint8List glb, CarModel m, {List<Act>? acts}) {
  final list = acts ?? carActs;
  final head = ByteData.sublistView(glb);
  final jsonLen = head.getUint32(12, Endian.little);
  final json = jsonDecode(
    utf8.decode(Uint8List.sublistView(glb, 20, 20 + jsonLen)),
  ) as Map<String, Object?>;
  final binAt = 20 + jsonLen;
  final binLen = head.getUint32(binAt, Endian.little);
  final data = BytesBuilder(copy: false)
    ..add(Uint8List.sublistView(glb, binAt + 8, binAt + 8 + binLen));
  var length = binLen;

  final nodes = (json['nodes'] as List).cast<Map<String, Object?>>();
  final views = json['bufferViews'] as List;
  final accessors = json['accessors'] as List;
  final root =
      nodes[(((json['scenes'] as List).first as Map)['nodes'] as List).first
          as int];
  final stance = CarStance(m);

  // ---- the nodes.
  int node(String name, List<int> children, {List<double>? at}) {
    nodes.add({
      'name': name,
      'translation': ?at,
      'children': children,
      'extras': {'act': true},
    });
    return nodes.length - 1;
  }

  final body = <int>[], stays = <int>[], ground = <int>[];
  final steers = <String, List<int>>{}, rolls = <String, List<int>>{};
  final axles = <String, List<int>>{};
  final hubs = {for (final c in stance.corners) c.wheel: _v(c.hub)};
  for (final i in (root['children'] as List).cast<int>()) {
    final n = nodes[i];
    final corner = CarStance.cornerOf(n['name'] as String);
    final extras = n['extras'] as Map?;
    if (hubs.containsKey(corner) && '${n['name']}'.startsWith('axle.')) {
      (axles[corner!] ??= []).add(i);
    } else if (hubs.containsKey(corner)) {
      final turns = extras?['wheel'] == true && extras?['rolls'] != false;
      ((turns ? rolls : steers)[corner!] ??= []).add(i);
    } else if (extras?['shadow'] == true) {
      // (Flat on the ground while the car hops and tilts.)
      ground.add(i);
    } else if (extras?['underglow'] == true) {
      stays.add(i);
    } else {
      body.add(i);
    }
  }
  final bodyNode = node(actBodyNode, body);
  final cornerNodes = <int>[], rollNodes = <int>[];
  for (final c in stance.corners) {
    final back = [for (final x in hubs[c.wheel]!) -x];
    int hold(String what, List<int> children) =>
        node('act.hold.$what.${c.wheel}', children, at: back);
    final roll = node('act.roll.${c.wheel}', [
      hold('wheel', rolls[c.wheel] ?? const []),
    ]);
    rollNodes.add(roll);
    cornerNodes.add(
      node('act.corner.${c.wheel}', [
        roll,
        if (steers[c.wheel] case final still?) hold('still', still),
      ], at: hubs[c.wheel]),
    );
  }
  // (A high car's axle: up and down with its wheel, never steered.)
  final axleNodes = {
    for (final e in axles.entries) e.key: node('act.axle.${e.key}', e.value),
  };
  final move = node(actMoveNode, [
    bodyNode,
    ...cornerNodes,
    ...axleNodes.values,
    ...stays,
  ]);
  root['children'] = [move, ...ground];
  // The parts that open, by their id.
  final opens = <String, (int, Map<String, Object?>)>{
    for (final (i, n) in nodes.indexed)
      if ((n['extras'] as Map?)?['opens'] == true)
        n['name'] as String: (i, n['extras'] as Map<String, Object?>),
  };

  // ---- the clips.
  final times = <String, int>{};
  int accessor(List<double> flat, String shape, int count) {
    final bytes = Float32List.fromList(flat).buffer.asUint8List();
    views.add({'buffer': 0, 'byteOffset': length, 'byteLength': bytes.length});
    data.add(bytes);
    length += bytes.length;
    accessors.add({
      'bufferView': views.length - 1,
      'componentType': 5126,
      'count': count,
      'type': shape,
      if (shape == 'SCALAR') ...{
        // (Float32's own values: a reader checks them against the data.)
        'min': [
          Float32List.fromList([flat.first])[0],
        ],
        'max': [
          Float32List.fromList([flat.last])[0],
        ],
      },
    });
    return accessors.length - 1;
  }

  final animations = <Map<String, Object?>>[];
  final cues = <Map<String, Object?>>[];
  for (final act in list) {
    final samplers = <Map<String, Object?>>[];
    final channels = <Map<String, Object?>>[];
    void channel(
      int node,
      String path,
      List<double> t,
      List<List<double>> values,
      List<double> rest, {
      bool always = false,
    }) {
      final turn = path == 'rotation';
      final near = turn ? _nearTurn : _near;
      final v = turn ? _shortWay(values) : values;
      // (Never away from where it stands: not in the clip.)
      bool still(List<double> a) {
        var same = true, turned = turn;
        for (var c = 0; c < rest.length; c++) {
          same = same && (a[c] - rest[c]).abs() <= near;
          turned = turned && (a[c] + rest[c]).abs() <= near;
        }
        return same || turned;
      }

      if (!always && v.every(still)) return;
      final k = _thin(t, v, near);
      final key = k.t.join(' ');
      samplers.add({
        'input': times[key] ??= accessor(k.t, 'SCALAR', k.t.length),
        'interpolation': 'LINEAR',
        'output': accessor(
          [for (final x in k.v) ...x],
          turn ? 'VEC4' : 'VEC3',
          k.v.length,
        ),
      });
      channels.add({
        'sampler': samplers.length - 1,
        'target': {'node': node, 'path': path},
      });
    }

    final n = (act.seconds * actRate).round();
    final t = [for (var i = 0; i <= n; i++) i / actRate];
    final poses = [for (final x in t) stance.poseOf(act, x)];
    final at = [for (final p in poses) stance.of(p)];
    const none = [0.0, 0.0, 0.0], level = [0.0, 0.0, 0.0, 1.0];
    channel(move, 'translation', t, [for (final s in at) _v(s.at)], none);
    channel(move, 'rotation', t, [for (final s in at) _q(s.turn)], level);
    channel(bodyNode, 'translation', t, [
      for (final s in at) _v(s.bodyAt),
    ], none);
    channel(bodyNode, 'rotation', t, [
      for (final s in at) _q(s.bodyTurn),
    ], level);
    for (final (i, c) in stance.corners.indexed) {
      channel(cornerNodes[i], 'translation', t, [
        for (final s in at) _v(s.corners[i].at),
      ], hubs[c.wheel]!);
      if (axleNodes[c.wheel] case final axle?) {
        channel(axle, 'translation', t, [
          for (final s in at) [0, s.corners[i].at.y - c.hub.y, 0],
        ], none);
      }
      channel(cornerNodes[i], 'rotation', t, [
        for (final s in at) _q(s.corners[i].steer),
      ], level);
      // (A wheel spun fast turns more than half way round between two
      // poses: as many keys between them as show which way.)
      final rt = <double>[], rv = <List<double>>[];
      for (var k = 0; k <= n; k++) {
        final now = at[k].corners[i].spin;
        if (k > 0) {
          final was = at[k - 1].corners[i].spin;
          final parts = ((now - was).abs() / 1.2).ceil();
          for (var s = 1; s < parts; s++) {
            rt.add(t[k - 1] + (t[k] - t[k - 1]) * s / parts);
            rv.add(
              _q(Quaternion.axisAngle(c.axle, was + (now - was) * s / parts)),
            );
          }
        }
        rt.add(t[k]);
        rv.add(_q(Quaternion.axisAngle(c.axle, now)));
      }
      channel(rollNodes[i], 'rotation', rt, rv, level);
    }
    for (final MapEntry(key: id, value: (i, ex)) in opens.entries) {
      final by = ex['opensWith'] as String?;
      final amount = [for (final s in at) s.open[id] ?? s.open[by] ?? 0.0];
      if (amount.every((a) => a == 0)) continue;
      if (ex['axis'] case final List axis?) {
        final a = Vector3(
          (axis[0] as num).toDouble(),
          (axis[1] as num).toDouble(),
          (axis[2] as num).toDouble(),
        );
        final far = (ex['openAngle'] as num).toDouble();
        channel(i, 'rotation', t, [
          for (final k in amount)
            () {
              final q = Quaternion.axisAngle(a, far * k);
              return [q.x, q.y, q.z, q.w];
            }(),
        ], level);
      }
      if (ex['slide'] case final List slide?) {
        final home = [
          for (final c in (nodes[i]['translation'] as List? ?? none))
            (c as num).toDouble(),
        ];
        channel(i, 'translation', t, [
          for (final k in amount)
            [for (var c = 0; c < 3; c++) home[c] + (slide[c] as num) * k],
        ], home);
      }
    }
    if (channels.isEmpty) {
      // (An act of its lamps alone, on this car: it stands still for as
      // long. A clip must hold something.)
      channel(
        bodyNode,
        'translation',
        [0, act.seconds],
        [none, none],
        none,
        always: true,
      );
    }
    animations.add({
      'name': act.name,
      'samplers': samplers,
      'channels': channels,
    });
    cues.add(_cues(act, t, poses, at));
  }
  json['animations'] = [...?(json['animations'] as List?), ...animations];
  (json['buffers'] as List).first['byteLength'] = length;
  (json['extras'] as Map)['acts'] = {
    'rate': actRate,
    'move': actMoveNode,
    'body': actBodyNode,
    'corners': {
      for (final c in stance.corners)
        c.wheel: {
          'node': 'act.corner.${c.wheel}',
          'roll': 'act.roll.${c.wheel}',
          if (axleNodes.containsKey(c.wheel)) 'axle': 'act.axle.${c.wheel}',
          'room': _r(c.room),
        },
    },
    // Where the effects start: on the body, in its node's space;
    // 'ground' is the move node's own origin.
    'points': {
      for (final e in stance.points.entries) e.key: _v(e.value),
      'ground': [0, 0, 0],
    },
    // What holds it down where an act has `strands`: from its body, in its
    // node's space, to the ground, in the car's own.
    'strands': [
      for (final (from, to) in stance.strands) {'from': _v(from), 'to': _v(to)},
    ],
    'list': cues,
  };

  final text = utf8.encode(jsonEncode(json));
  final jPad = (4 - text.length % 4) % 4, bPad = (4 - length % 4) % 4;
  final jLen = text.length + jPad, bLen = length + bPad;
  final out = Uint8List(28 + jLen + bLen);
  ByteData.sublistView(out)
    ..setUint32(0, 0x46546C67, Endian.little)
    ..setUint32(4, 2, Endian.little)
    ..setUint32(8, out.length, Endian.little)
    ..setUint32(12, jLen, Endian.little)
    ..setUint32(16, 0x4E4F534A, Endian.little)
    ..setUint32(20 + jLen, bLen, Endian.little)
    ..setUint32(24 + jLen, 0x004E4942, Endian.little);
  out
    ..setRange(20, 20 + text.length, text)
    ..fillRange(20 + text.length, 20 + jLen, 0x20)
    ..setRange(28 + jLen, 28 + jLen + length, data.takeBytes());
  return out;
}

String _hex(int c) =>
    '#${(c & 0xFFFFFF).toRadixString(16).padLeft(6, '0').toUpperCase()}';

/// What [act] does that a clip cannot hold: the lamps, the effects, the
/// car's colour, each with its times.
Map<String, Object?> _cues(
  Act act,
  List<double> t,
  List<Pose> poses,
  List<Stance> at,
) {
  // A number over the act ([[seconds, value], ...]), or null if it is 0
  // all along.
  List<List<double>>? track(double Function(Pose p) of) {
    final v = [
      for (final p in poses) [_r(of(p), 1000)],
    ];
    if (v.every((x) => x[0] == 0)) return null;
    final k = _thin(t, v, 0.01);
    return [
      for (var i = 0; i < k.t.length; i++) [_r(k.t[i]), k.v[i][0]],
    ];
  }

  // A thing that holds, then changes: from when each is.
  List<Map<String, Object?>> changes(Map<String, Object?> Function(Pose) of) {
    final out = <Map<String, Object?>>[];
    String? last;
    for (final (i, p) in poses.indexed) {
      final now = of(p), text = jsonEncode(now);
      if (text != last) out.add({'at': _r(t[i]), ...now});
      last = text;
    }
    return out;
  }

  // Seconds since something began, as when it did.
  double? began(double? Function(Pose p) age) {
    for (final (i, p) in poses.indexed) {
      if (age(p) case final a? when a >= 0) return _r(t[i] - a);
    }
    return null;
  }

  final wash = began((p) => p.wash);
  final marks = track((p) => p.marks);
  return {
    'clip': act.name,
    'group': act.group,
    'seconds': act.seconds,
    // (One that does not end as it began: hold its last pose.)
    'loops': act.dissolve == 0,
    'lights': changes(
      (p) => {
        'beam': p.lights.beam.name,
        if (p.lights.brake) 'brake': true,
        if (p.lights.reverse) 'reverse': true,
        if (p.lights.fogs) 'fogs': true,
        if (p.lights.indicate != Indicate.off)
          'indicate': p.lights.indicate.name,
      },
    ),
    'effects': [
      for (final f in act.fx)
        {
          'effect': f.fx.name,
          'at': _r(f.at),
          if (f.until.isFinite) 'until': _r(f.until),
          'point': f.on,
          'offset': ?(f.off == null ? null : _v(f.off!)),
          if (f.scale != 1) 'scale': _r(f.scale),
          if (f.tint != 0xFFFFFFFF) 'tint': _hex(f.tint),
          if (f.tint != 0xFFFFFFFF) 'opacity': _r((f.tint >>> 24) / 255),
          if (f.rate != 1) 'rate': _r(f.rate),
          'aim': ?(f.aim == null ? null : _v(f.aim!)),
          'drift': ?(f.drift == null ? null : _v(f.drift!)),
          if (f.stay) 'follows': true,
          if (f.fx.flat) 'flat': true,
          if (f.behind) 'behind': true,
          if (f.inside) 'inside': true,
        },
    ],
    'fogPink': ?track((p) => p.blush),
    'grey': ?track((p) => p.grey),
    if (track((p) => p.tintK) case final k?) ...{
      'tint': k,
      'tintColor': _hex(
        poses.reduce((a, b) => a.tintK >= b.tintK ? a : b).tint,
      ),
    },
    'flash': ?track((p) => p.flash),
    if (poses.any((p) => p.emote != null && p.emoteK > 0))
      'emote': {
        'id': poses.firstWhere((p) => p.emote != null && p.emoteK > 0).emote,
        'size': track((p) => p.emoteK),
      },
    if (track((p) => p.bubble) case final k?) ...{
      'bubble': k,
      'bubbleFrom': {'point': 'nose', 'offset': _v(bubbleFrom)},
    },
    'strands': ?track((p) => p.web),
    if (wash != null)
      'washers': {
        'at': wash,
        'wipeFrom': _r(wash + washerSoak),
        'wipeEach': wipeEach,
        'wipes': 2,
        'drops': {'effect': vfx.washerDrops.name, 'at': _r(wash + washerWets)},
      },
    if (act.release case (final at, final off)?)
      'release': {'at': _r(at), 'point': 'nose', 'offset': _v(off)},
    if (marks != null)
      'tyreMarks': {
        'from': _r(poses.map((p) => p.marksFrom).reduce(math.max)),
        'opacity': marks,
      },
  };
}
