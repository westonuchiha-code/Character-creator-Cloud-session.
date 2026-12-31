/// The soft shadow on the ground under everything that moves (cars,
/// vehicles, rides, characters, monsters; EXPORTS.md, Shadows under what
/// moves), put into a finished .glb whichever creator wrote it. The same
/// picture, material and fade as the shadows of a room's things
/// (shadow_picture.dart, room_kit's shadow_build.dart), laid along the
/// thing's own outline seen from above.
///
/// It is a node of its own straight under the file's top one, which no
/// clip moves (not in the body or on a joint), hidden, with
/// `extras.shadow`: nothing the thing is, looks like or measures changes,
/// and everything that was in the file keeps its bytes.
library;

import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:engine3d/engine3d.dart' show Matrix4, Quaternion, Vector3;

import 'gltf_export.dart' show argbToPng;
import 'shadow_picture.dart';

/// The shadows' material (as in a room's file).
const groundShadowMaterial = 'shade:$shadowTexture';

/// How far over the ground a shadow lies (metres): under a big thing as a
/// room's shadows do; under feet and boards less, not over them.
const groundShadowLift = 0.05, groundShadowLowLift = 0.02;

/// How much wider a shadow is by the height it is gone at.
const groundShadowSpread = 1.35;

/// Where the picture's contact blot starts to fade and where it is gone,
/// from its middle (0) to the picture's edge (1).
const _dark = 0.45, _gone = 0.92, _clear = 0.96;

/// Gaps in an outline up to twice this part of its length are shaded.
const _gap = 0.12;

double _r(double v) => (v * 10000).round() / 10000;

/// [file] with the shadow of what is in it (`<name>_shadow`).
///
/// [lift]: how far over the ground it lies. [upTo]: only what is lower
/// than this (of its height) makes the outline: a person's feet, not their
/// arms. [open]: what is thinner than this (metres) is left out of the
/// outline (an aerial, a mirror's arm). [pose]: the clip whose first
/// moment it stands as (none, or not in the file: as it is bound).
/// [reach]: how far round it the shadow goes, of a room's.
/// [follow]: the node it stays under as the thing moves in a clip.
Uint8List withGroundShadow(
  Uint8List file, {
  double lift = groundShadowLift,
  double? upTo,
  double open = 0,
  String? pose,
  String? follow,
  double reach = 1,
}) {
  final g = _File(file);
  final scene =
      (g.list('scenes')[(g.json['scene'] as int?) ?? 0])['nodes']! as List;
  final root = scene.first as int;
  final nodes = g.list('nodes');
  final look = g.pose(pose);
  final outline = _Outline.of(
    look.triangles,
    upTo: upTo == null ? null : upTo * look.top,
    open: open,
  );
  if (outline == null) return file;
  final mesh = outline.mesh(look.top, reach);
  if (mesh.indices.isEmpty) return file;

  final name = '${nodes[root]['name'] ?? 'thing'}_shadow';
  final n = mesh.positions.length ~/ 3;
  final lo = [double.infinity, 0.0, double.infinity];
  final hi = [-double.infinity, 0.0, -double.infinity];
  for (var i = 0; i < mesh.positions.length; i += 3) {
    for (final a in const [0, 2]) {
      lo[a] = math.min(lo[a], mesh.positions[i + a]);
      hi[a] = math.max(hi[a], mesh.positions[i + a]);
    }
  }
  final attributes = {
    'POSITION': g.accessor(
      mesh.positions,
      5126,
      n,
      'VEC3',
      target: 34962,
      more: {'min': lo, 'max': hi},
    ),
    // (No normals and no colours: it is unlit and all one shade.)
    'TEXCOORD_0': g.accessor(
      Uint16List.fromList([for (final t in mesh.uvs) (t * 65535).round()]),
      5123,
      n,
      'VEC2',
      target: 34962,
      more: {'normalized': true},
    ),
  };
  final indices = g.accessor(
    mesh.indices,
    5123,
    mesh.indices.length,
    'SCALAR',
    target: 34963,
  );
  g.add('images', {
    'name': 'tex:$shadowTexture',
    'mimeType': 'image/png',
    'bufferView': g.view(_png),
  });
  if ((g.json['extras'] as Map?)?['textureSizes'] case final Map sizes) {
    sizes['tex:$shadowTexture'] = [shadowSize, shadowSize * 2];
  }
  final texture = g.add('textures', {
    if (g.list('samplers').isNotEmpty) 'sampler': 0,
    'source': g.list('images').length - 1,
  });
  final material = g.add('materials', {
    'name': groundShadowMaterial,
    'pbrMetallicRoughness': {
      'baseColorTexture': {'index': texture},
      'metallicFactor': 0,
      'roughnessFactor': 1,
    },
    'extensions': {'KHR_materials_unlit': <String, Object?>{}},
    'alphaMode': 'BLEND',
    'extras': {
      'clear': {'tint': 1.0, 'cover': 0.0, 'edge': 0.0, 'shine': 0.0},
      'blend': 'multiply',
    },
  });
  final m = g.add('meshes', {
    'name': name,
    'primitives': [
      {'attributes': attributes, 'indices': indices, 'material': material},
    ],
  });
  final used = (g.json['extensionsUsed'] ??= <Object?>[]) as List;
  for (final x in const ['KHR_materials_unlit', 'KHR_node_visibility']) {
    if (!used.contains(x)) used.add(x);
  }
  // (Gone at two metres and the outline's own half width: a hop leaves a
  // person's faint, a big jump a car's.)
  final gone = _r(2 + outline.half);
  final own = g.addNode({
    'name': name,
    'mesh': m,
    'translation': [0.0, lift, 0.0],
    'extensions': {
      'KHR_node_visibility': {'visible': false},
    },
    'extras': {
      'shadow': true,
      'of': nodes[root]['name'],
      'kinds': ['contact'],
      'lift': lift,
      // (The whole blot, its faded rim with it.)
      'size': [_r(hi[0] - lo[0]), _r(hi[2] - lo[2])],
      'leaving': {'gone': gone, 'spread': groundShadowSpread},
      // (As every mesh node says it: EXPORTS.md, Depth bias.)
      'depthBias': 0.0,
      'follow': ?(g.nodeNamed(follow) == null ? null : follow),
      if (look.stands.isNotEmpty)
        'stands': [
          for (final (node, y) in look.stands)
            {'node': nodes[node]['name'], 'y': _r(y)},
        ],
    },
  });
  // (Asked for again: adding a node may have moved the root and made its
  // list of children anew.)
  final top =
      (g.list('scenes')[(g.json['scene'] as int?) ?? 0]['nodes']! as List).first
          as int;
  final under = g.list('nodes')[top];
  under['children'] = [...?(under['children'] as List?), own];
  return g.write();
}

/// A character's or monster's glTF [json] as it is without its shadow (its
/// node, mesh, material, texture and picture, the last of each): what a
/// file says of the thing itself, for checking it against another's.
Map<String, Object?> glbJsonWithoutShadow(Map<String, Object?> json) {
  final j = (jsonDecode(jsonEncode(json)) as Map).cast<String, Object?>();
  final nodes = (j['nodes']! as List).cast<Map<String, Object?>>();
  if ((nodes.last['extras'] as Map?)?['shadow'] != true) return j;
  final at = nodes.length - 1;
  for (final n in nodes) {
    final c = n['children'];
    if (c is! List || !c.remove(at)) continue;
    if (c.isEmpty) n.remove('children');
  }
  final picture = ((j['images']! as List).last as Map)['name'];
  final sizes = (j['extras'] as Map?)?['textureSizes'];
  if (sizes is Map) sizes.remove(picture);
  for (final key in const [
    'nodes',
    'meshes',
    'materials',
    'textures',
    'images',
  ]) {
    (j[key]! as List).removeLast();
  }
  return j;
}

/// How high up a person counts towards their shadow, of their height: the
/// feet, the shins, a hem that hangs that low (not a child's hands).
const personShadowUpTo = 0.15;

/// [withGroundShadow] of a character's [file], anime or non-anime: a soft
/// blot round the feet, as they stand, under the hips in a clip.
Uint8List withPersonShadow(Uint8List file) => withGroundShadow(
  file,
  lift: groundShadowLowLift,
  upTo: personShadowUpTo,
  pose: 'idle',
  follow: 'hips',
  reach: 0.6,
);

final _png = argbToPng(
  shadowPicture(),
  shadowSize,
  shadowSize * 2,
  smallest: true,
);

/// A thing as it stands: its triangles (x, y, z a corner), its top, and
/// the joints it stands on (or hovers lowest by), each with how high it is
/// when what it holds touches the ground.
typedef _Look = ({
  List<double> triangles,
  double top,
  List<(int, double)> stands,
});

/// A .glb taken apart: what is added goes after what is there, whose
/// bytes stay as they are.
class _File {
  _File(Uint8List file) {
    final d = ByteData.sublistView(file);
    final n = d.getUint32(12, Endian.little);
    json = (jsonDecode(
      utf8.decode(Uint8List.sublistView(file, 20, 20 + n)),
    ) as Map).cast<String, Object?>();
    bin = Uint8List.sublistView(
      file,
      28 + n,
      28 + n + d.getUint32(20 + n, Endian.little),
    );
    _length = bin.length;
  }

  late final Map<String, Object?> json;
  late final Uint8List bin;
  final _more = BytesBuilder(copy: false);
  late int _length;

  List<Map<String, Object?>> list(String key) =>
      ((json[key] as List?) ?? const []).cast<Map<String, Object?>>();

  int add(String key, Map<String, Object?> value) {
    final l = (json[key] ??= <Object?>[]) as List..add(value);
    return l.length - 1;
  }

  int? nodeNamed(String? name) {
    final i = name == null
        ? -1
        : list('nodes').indexWhere((n) => n['name'] == name);
    return i < 0 ? null : i;
  }

  /// A node more; where the thing's own node is the file's last (cars,
  /// vehicles and rides) it stays the last.
  int addNode(Map<String, Object?> node) {
    final nodes = json['nodes']! as List;
    final last = nodes.length - 1;
    final scene =
        (list('scenes')[(json['scene'] as int?) ?? 0])['nodes']! as List;
    if (scene.first != last) return add('nodes', node);
    nodes.insert(last, node);
    int moved(Object? i) => i == last ? last + 1 : i! as int;
    for (final n in [...list('nodes'), ...list('scenes')]) {
      for (final key in const ['children', 'nodes']) {
        if (n[key] case final List<Object?> l) {
          n[key] = [for (final i in l) moved(i)];
        }
      }
    }
    for (final a in list('animations')) {
      for (final c in (a['channels']! as List).cast<Map<String, Object?>>()) {
        final t = c['target']! as Map;
        if (t['node'] == last) t['node'] = last + 1;
      }
    }
    for (final s in list('skins')) {
      s['joints'] = [for (final i in s['joints']! as List) moved(i)];
      if (s['skeleton'] == last) s['skeleton'] = last + 1;
    }
    return last;
  }

  int view(Uint8List bytes, {int? target}) {
    final pad = (4 - _length % 4) % 4;
    _more
      ..add(Uint8List(pad))
      ..add(bytes);
    _length += pad;
    final i = add('bufferViews', {
      'buffer': 0,
      'byteOffset': _length,
      'byteLength': bytes.length,
      'target': ?target,
    });
    _length += bytes.length;
    return i;
  }

  int accessor(
    TypedData data,
    int componentType,
    int count,
    String type, {
    int? target,
    Map<String, Object?> more = const {},
  }) => add('accessors', {
    'bufferView': view(
      data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes),
      target: target,
    ),
    'componentType': componentType,
    'count': count,
    'type': type,
    ...more,
  });

  List<double> numbers(int a) {
    final acc = list('accessors')[a];
    final v = list('bufferViews')[acc['bufferView']! as int];
    final type = acc['componentType']! as int;
    final size = switch (type) {
      5120 || 5121 => 1,
      5122 || 5123 => 2,
      _ => 4,
    };
    final n = const {
      'SCALAR': 1,
      'VEC2': 2,
      'VEC3': 3,
      'VEC4': 4,
      'MAT4': 16,
    }[acc['type']]!;
    final from =
        ((v['byteOffset'] as int?) ?? 0) + ((acc['byteOffset'] as int?) ?? 0);
    final stride = (v['byteStride'] as int?) ?? size * n;
    final d = ByteData.sublistView(bin);
    // (Whole numbers stand for 0 to 1 where the file says so.)
    final by = acc['normalized'] == true
        ? const {5120: 127, 5121: 255, 5122: 32767, 5123: 65535}[type] ?? 1
        : 1;
    return [
      for (var i = 0; i < (acc['count']! as int); i++)
        for (var k = 0; k < n; k++)
          () {
            final o = from + i * stride + k * size;
            return switch (type) {
                  5120 => d.getInt8(o).toDouble(),
                  5121 => d.getUint8(o).toDouble(),
                  5122 => d.getInt16(o, Endian.little).toDouble(),
                  5123 => d.getUint16(o, Endian.little).toDouble(),
                  5125 => d.getUint32(o, Endian.little).toDouble(),
                  _ => d.getFloat32(o, Endian.little),
                } /
                by;
          }(),
    ];
  }

  /// The thing as clip [clip] starts: what of it is drawn.
  _Look pose(String? clip) {
    final nodes = list('nodes');
    final posed = <(int, String), List<double>>{};
    for (final a in list('animations')) {
      if (clip == null || a['name'] != clip) continue;
      final samplers = (a['samplers']! as List).cast<Map<String, Object?>>();
      for (final c in (a['channels']! as List).cast<Map<String, Object?>>()) {
        final t = c['target']! as Map;
        final node = t['node'], path = t['path'];
        if (node is! int || path == 'weights') continue;
        posed[(node, path! as String)] = numbers(
          samplers[c['sampler']! as int]['output']! as int,
        ).sublist(0, path == 'rotation' ? 4 : 3);
      }
    }
    final world = <int, Matrix4>{};
    final drawn = <int>[];
    List<double> part(int i, String path, List<double> or) =>
        posed[(i, path)] ??
        [for (final v in (nodes[i][path] as List?) ?? or) (v as num) + 0.0];
    void walk(int i, Matrix4 parent, bool shown) {
      final n = nodes[i];
      final x = (n['extensions'] as Map?)?['KHR_node_visibility'] as Map?;
      final seen =
          shown &&
          x?['visible'] != false &&
          (n['extras'] as Map?)?['shadow'] != true;
      final t = part(i, 'translation', const [0, 0, 0]);
      final r = part(i, 'rotation', const [0, 0, 0, 1]);
      final s = part(i, 'scale', const [1, 1, 1]);
      final at =
          parent *
          Matrix4.compose(
            Vector3(t[0], t[1], t[2]),
            Quaternion(r[0], r[1], r[2], r[3]),
            Vector3(s[0], s[1], s[2]),
          );
      world[i] = at;
      if (seen && n['mesh'] is int) drawn.add(i);
      for (final c in (n['children'] as List?) ?? const []) {
        walk(c as int, at, seen);
      }
    }

    final scene =
        (list('scenes')[(json['scene'] as int?) ?? 0])['nodes']! as List;
    for (final r in scene) {
      walk(r as int, Matrix4.identity(), true);
    }

    final triangles = <double>[];
    var top = 0.0;
    final low = <int, double>{};
    for (final i in drawn) {
      final skin = nodes[i]['skin'] is int
          ? list('skins')[nodes[i]['skin']! as int]
          : null;
      final joints = (skin?['joints'] as List?)?.cast<int>() ?? const <int>[];
      final bones = <Matrix4>[];
      if (skin != null) {
        final ibm = numbers(skin['inverseBindMatrices']! as int);
        for (final (k, j) in joints.indexed) {
          bones.add(
            world[j]! * Matrix4.fromList(ibm.sublist(k * 16, k * 16 + 16)),
          );
        }
      }
      for (final p
          in (list('meshes')[nodes[i]['mesh']! as int]['primitives']! as List)
              .cast<Map<String, Object?>>()) {
        final at = (p['attributes']! as Map).cast<String, Object?>();
        final pos = numbers(at['POSITION']! as int);
        final jn = skin == null ? null : numbers(at['JOINTS_0']! as int);
        final wt = skin == null ? null : numbers(at['WEIGHTS_0']! as int);
        for (var v = 0; v * 3 < pos.length; v++) {
          final from = Vector3(pos[v * 3], pos[v * 3 + 1], pos[v * 3 + 2]);
          var to = Vector3.zero();
          if (jn == null) {
            to = world[i]!.transform3(from);
          } else {
            var most = 0.0, holds = 0;
            for (var k = v * 4; k < v * 4 + 4; k++) {
              if (wt![k] <= 0) continue;
              to += bones[jn[k].toInt()].transform3(from.clone()) * wt[k];
              if (wt[k] > most) (most, holds) = (wt[k], joints[jn[k].toInt()]);
            }
            low[holds] = math.min(low[holds] ?? double.infinity, to.y);
          }
          pos[v * 3] = to.x;
          pos[v * 3 + 1] = to.y;
          pos[v * 3 + 2] = to.z;
          top = math.max(top, to.y);
        }
        final idx = p['indices'] is int
            ? [for (final x in numbers(p['indices']! as int)) x.toInt()]
            : [for (var v = 0; v * 3 < pos.length; v++) v];
        for (final v in idx) {
          triangles.addAll([pos[v * 3], pos[v * 3 + 1], pos[v * 3 + 2]]);
        }
      }
    }
    // (On the ground: as low as its lowest, a little more for a big
    // one's.)
    final floor = low.values.fold(double.infinity, math.min);
    return (
      triangles: triangles,
      top: top,
      stands: [
        for (final e in low.entries)
          if (e.value < floor + 0.03 + 0.01 * top)
            (e.key, world[e.key]!.getTranslation().y - e.value),
      ],
    );
  }

  Uint8List write() {
    final pad = (4 - _length % 4) % 4;
    _more.add(Uint8List(pad));
    final size = _length + pad;
    json['buffers'] = [
      {'byteLength': size},
    ];
    final text = utf8.encode(jsonEncode(json));
    final textPad = (4 - text.length % 4) % 4, textLen = text.length + textPad;
    final out = Uint8List(28 + textLen + size);
    final d = ByteData.sublistView(out);
    for (final (o, v) in [
      (0, 0x46546C67),
      (4, 2),
      (8, out.length),
      (12, textLen),
      (16, 0x4E4F534A),
      (20 + textLen, size),
      (24 + textLen, 0x004E4942),
    ]) {
      d.setUint32(o, v, Endian.little);
    }
    out
      ..setAll(20, text)
      ..fillRange(20 + text.length, 20 + textLen, 0x20)
      ..setAll(28 + textLen, bin)
      ..setAll(28 + textLen + bin.length, _more.takeBytes());
    return out;
  }
}

/// A thing's outline seen from above: how far every spot round it is
/// outside it (less than 0: inside).
class _Outline {
  _Outline(this.x0, this.z0, this.step, this.w, this.h, this.far)
    : half = -far.reduce(math.min);
  final double x0, z0, step;
  final int w, h;
  final Float64List far;

  /// How far its deepest spot is from its edge.
  final double half;

  static _Outline? of(List<double> tri, {double? upTo, double open = 0}) {
    final keep = <double>[];
    for (var i = 0; i + 8 < tri.length; i += 9) {
      if (upTo != null &&
          math.min(tri[i + 1], math.min(tri[i + 4], tri[i + 7])) > upTo) {
        continue;
      }
      for (final k in const [0, 2, 3, 5, 6, 8]) {
        keep.add(tri[i + k]);
      }
    }
    if (keep.isEmpty) return null;
    var ax = double.infinity, bx = -double.infinity;
    var az = double.infinity, bz = -double.infinity;
    for (var i = 0; i < keep.length; i += 2) {
      ax = math.min(ax, keep[i]);
      bx = math.max(bx, keep[i]);
      az = math.min(az, keep[i + 1]);
      bz = math.max(bz, keep[i + 1]);
    }
    // (As far round it as a shadow reaches at the most.)
    final round = 2.4 + math.max(bx - ax, bz - az) * _gap;
    final step = math.max(0.02, math.max(bx - ax, bz - az) / 110);
    final x0 = ax - round, z0 = az - round;
    final w = ((bx - ax + 2 * round) / step).ceil() + 1;
    final h = ((bz - az + 2 * round) / step).ceil() + 1;
    var on = Uint8List(w * h);
    for (var i = 0; i < keep.length; i += 6) {
      final p = [
        for (var k = 0; k < 6; k += 2)
          ((keep[i + k] - x0) / step, (keep[i + k + 1] - z0) / step),
      ];
      final area =
          (p[1].$1 - p[0].$1) * (p[2].$2 - p[0].$2) -
          (p[2].$1 - p[0].$1) * (p[1].$2 - p[0].$2);
      // (Its corners always: a sliver has no spot inside it.)
      for (final (x, z) in p) {
        on[z.round() * w + x.round()] = 1;
      }
      if (area.abs() < 1e-9) continue;
      final xs = [for (final c in p) c.$1], zs = [for (final c in p) c.$2];
      for (var z = zs.reduce(math.min).ceil(); z <= zs.reduce(math.max); z++) {
        for (
          var x = xs.reduce(math.min).ceil();
          x <= xs.reduce(math.max);
          x++
        ) {
          var inside = true;
          for (var k = 0; k < 3 && inside; k++) {
            final a = p[k], b = p[(k + 1) % 3];
            final s = (b.$1 - a.$1) * (z - a.$2) - (b.$2 - a.$2) * (x - a.$1);
            inside = s * area >= -1e-9;
          }
          if (inside) on[z * w + x] = 1;
        }
      }
    }
    if (open > 0) {
      // (Thinned by half of it and grown back: what was thinner is gone.)
      final r = open / 2 / step;
      final inner = _away(on, w, h, 0);
      final core = Uint8List(w * h);
      for (var i = 0; i < core.length; i++) {
        if (inner[i] > r) core[i] = 1;
      }
      if (core.contains(1)) {
        final out = _away(core, w, h, 1);
        for (var i = 0; i < core.length; i++) {
          if (out[i] <= r) core[i] = 1;
        }
        on = core;
      }
    }
    // (What is narrow between its parts is in shade too: between wheels,
    // legs, a coil's turns. Grown and thinned back again.)
    final gap = math.max(bx - ax, bz - az) * _gap / step;
    final grown = _away(on, w, h, 1), wide = Uint8List(w * h);
    for (var i = 0; i < wide.length; i++) {
      if (grown[i] <= gap) wide[i] = 1;
    }
    if (wide.contains(0)) {
      final back = _away(wide, w, h, 0);
      for (var i = 0; i < wide.length; i++) {
        if (back[i] > gap) on[i] = 1;
      }
    }
    final out = _away(on, w, h, 1), inside = _away(on, w, h, 0);
    return _Outline(
      x0,
      z0,
      step,
      w,
      h,
      Float64List.fromList([
        for (var i = 0; i < on.length; i++)
          (on[i] == 1 ? 0.5 - inside[i] : out[i] - 0.5) * step,
      ]),
    );
  }

  /// How far each spot is from the nearest one that is [what] (in steps).
  static Float64List _away(Uint8List on, int w, int h, int what) {
    final d = Float64List(w * h);
    for (var i = 0; i < d.length; i++) {
      d[i] = on[i] == what ? 0 : 1e12;
    }
    void line(int from, int by, int n) {
      final f = Float64List(n), v = Int32List(n), z = Float64List(n + 1);
      for (var i = 0; i < n; i++) {
        f[i] = d[from + i * by];
      }
      var k = 0;
      z[0] = -1e20;
      z[1] = 1e20;
      double meet(int q, int p) =>
          ((f[q] + q * q) - (f[p] + p * p)) / (2 * q - 2 * p);
      for (var q = 1; q < n; q++) {
        var s = meet(q, v[k]);
        while (s <= z[k]) {
          k--;
          s = meet(q, v[k]);
        }
        k++;
        v[k] = q;
        z[k] = s;
        z[k + 1] = 1e20;
      }
      k = 0;
      for (var q = 0; q < n; q++) {
        while (z[k + 1] < q) {
          k++;
        }
        d[from + q * by] = (q - v[k]) * (q - v[k]) + f[v[k]];
      }
    }

    for (var x = 0; x < w; x++) {
      line(x, w, h);
    }
    for (var y = 0; y < h; y++) {
      line(y * w, 1, w);
    }
    for (var i = 0; i < d.length; i++) {
      d[i] = math.sqrt(d[i]);
    }
    return d;
  }

  double at(double x, double z) {
    final u = ((x - x0) / step).clamp(0.0, w - 1.001);
    final v = ((z - z0) / step).clamp(0.0, h - 1.001);
    final i = u.floor(), j = v.floor();
    final s = u - i, t = v - j;
    double f(int a, int b) => far[b * w + a];
    return (f(i, j) * (1 - s) + f(i + 1, j) * s) * (1 - t) +
        (f(i, j + 1) * (1 - s) + f(i + 1, j + 1) * s) * t;
  }

  /// The shadow of a thing [top] metres tall with this outline, flat at
  /// height 0: a net of squares, each corner at its place in the
  /// picture's fade by how far outside the outline it is.
  ({Float32List positions, Float32List uvs, Uint16List indices}) mesh(
    double top,
    double reach,
  ) {
    // (How wide a room's blot is under a thing this thick and tall:
    // room_kit's _objectShadow.)
    final wide =
        half +
        reach *
            (math.min(half * 0.5, 0.8) +
                // (Less round what is small: a skateboard, a rat.)
                math.min(0.3, 0.06 + 0.8 * half + 0.15 * top) +
                0.12 * math.min(top, 4));
    final dark = wide * _dark - half, gone = wide * _gone - half;
    final edge = dark + (gone - dark) * (_clear - _dark) / (_gone - _dark);
    var ax = double.infinity, bx = -double.infinity;
    var az = double.infinity, bz = -double.infinity;
    for (var i = 0; i < far.length; i++) {
      if (far[i] >= edge) continue;
      final x = x0 + i % w * step, z = z0 + i ~/ w * step;
      ax = math.min(ax, x);
      bx = math.max(bx, x);
      az = math.min(az, z);
      bz = math.max(bz, z);
    }
    // (Two squares over the fade; no more than twenty along it.)
    final cell = math.max((gone - dark) / 1.8, math.max(bx - ax, bz - az) / 20);
    final nx = math.max(3, ((bx - ax) / cell).ceil());
    final nz = math.max(3, ((bz - az) / cell).ceil());
    final sx = (bx - ax) / nx, sz = (bz - az) / nz;
    // (Its corners' distances, a square more all round it.)
    final d = [
      for (var j = -1; j <= nz + 1; j++)
        [
          for (var i = -1; i <= nx + 1; i++)
            (i < 0 || j < 0 || i > nx || j > nz)
                ? edge
                : math.min(edge, at(ax + i * sx, az + j * sz)),
        ],
    ];
    final positions = <double>[], uvs = <double>[], indices = <int>[];
    final corner = <(int, int), int>{};
    int add(int i, int j) => corner[(i, j)] ??= () {
      positions.addAll([ax + (i - 1) * sx, 0, az + (j - 1) * sz]);
      final t = (d[j][i] - dark) / (gone - dark);
      final r = math.max(0.0, _dark + (_gone - _dark) * t);
      // (Along the picture's middle row, from the blot's heart out.)
      uvs.addAll([0.5 + 0.5 * math.min(r, _clear), 0.25]);
      return positions.length ~/ 3 - 1;
    }();
    for (var j = 0; j < nz + 2; j++) {
      for (var i = 0; i < nx + 2; i++) {
        final a = d[j][i], b = d[j][i + 1];
        final c = d[j + 1][i], e = d[j + 1][i + 1];
        if (a >= edge && b >= edge && c >= edge && e >= edge) continue;
        final va = add(i, j), vb = add(i + 1, j);
        final vc = add(i, j + 1), ve = add(i + 1, j + 1);
        // (Cut along the way its two corners are most alike: the fade
        // runs smoothly round a bend.)
        if ((a - e).abs() <= (b - c).abs()) {
          indices.addAll([va, vc, ve, va, ve, vb]);
        } else {
          indices.addAll([va, vc, vb, vb, vc, ve]);
        }
      }
    }
    return (
      positions: Float32List.fromList(positions),
      uvs: Float32List.fromList(uvs),
      indices: Uint16List.fromList(indices),
    );
  }
}
