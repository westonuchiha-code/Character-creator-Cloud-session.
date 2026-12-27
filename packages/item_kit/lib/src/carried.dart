/// The Room Creator's pocket things as items a character carries: a pager,
/// a cassette player (without its headphones), a disposable camera, two handheld
/// games. Each is the room object's own model and colourways, never drawn
/// twice: item_kit cannot build a room object (room_kit depends on
/// item_kit), so they are kept in carried.g.dart, baked and checked by
/// room_kit (tool/carried_bake.dart, test/carried_test.dart). Here they
/// get what an item has: a page of its own, wear, a hand's hold, an icon.
library;

import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:engine3d/engine3d.dart';

import 'carried.g.dart';
import 'geometry.dart';
import 'plain_build.dart';
import 'plain_shapes.dart';

final Map<String, PlainBuilder> carriedBuilders = {
  'pager': (b) => _carried(b, at: v3(0, 0.023, 0.005), radius: 0.023),
  'cassettePlayer': (b) => _carried(b, radius: 0.04),
  'disposableCamera': (b) => _carried(b, radius: 0.03),
  'handheldGame': (b) => _carried(b, radius: 0.04),
  'tallHandheld': (b) => _carried(b, radius: 0.035),
};

final Map<String, dynamic> _data = jsonDecode(
  utf8.decode(zlib.decode(base64Decode(carriedData))),
);

/// Kind [kind]'s room object and its colourways' ids, as baked.
(String, List<String>) carriedThing(String kind) {
  final t = (_data['things'] as Map)[kind] as Map;
  return (t['object'] as String, [...(t['ways'] as Map).keys.cast<String>()]);
}

int _times(int a, int b) {
  int ch(int s) => (a >> s & 0xFF) * (b >> s & 0xFF) ~/ 255;
  return 0xFF000000 | ch(16) << 16 | ch(8) << 8 | ch(0);
}

void _carried(PlainBuild b, {Vector3? at, required double radius}) {
  final thing = (_data['things'] as Map)[b.kind.id] as Map;
  final way = (thing['ways'] as Map)[b.way.id] as List;
  final shape = (thing['shapes'] as List)[way[0] as int] as List;
  final looks = way[1] as List;
  final pos = (shape[0] as List).cast<int>();
  final uvs = (shape[1] as List).cast<int>();
  final group = (shape[2] as List).cast<int>();
  // (Moved to stand centred on y = 0.)
  final lo = [1 << 30, 1 << 30, 1 << 30], hi = [-1 << 30, -1 << 30, -1 << 30];
  for (var i = 0; i < pos.length; i++) {
    lo[i % 3] = math.min(lo[i % 3], pos[i]);
    hi[i % 3] = math.max(hi[i % 3], pos[i]);
  }
  final off = [(lo[0] + hi[0]) / 2, lo[1].toDouble(), (lo[2] + hi[2]) / 2];
  Vector3 p(int k) => v3(
    (pos[k * 3] - off[0]) / 1e5,
    (pos[k * 3 + 1] - off[1]) / 1e5,
    (pos[k * 3 + 2] - off[2]) / 1e5,
  );
  // (A triangle's place on its picture, a repeating one's moved into the
  // first repeat.)
  List<(double, double)> uv(int t) {
    final us = [for (var k = 0; k < 3; k++) uvs[(t * 3 + k) * 2] / 1e3];
    final vs = [for (var k = 0; k < 3; k++) uvs[(t * 3 + k) * 2 + 1] / 1e3];
    final u0 = us.reduce(math.min).floor(), v0 = vs.reduce(math.min).floor();
    return [for (var k = 0; k < 3; k++) (us[k] - u0, vs[k] - v0)];
  }

  // How much of each look's picture is used, in repeats.
  final far = [
    for (final _ in looks) [0.0, 0.0],
  ];
  for (var t = 0; t < group.length; t++) {
    for (final (u, v) in uv(t)) {
      final f = far[group[t]];
      f[0] = math.max(f[0], u);
      f[1] = math.max(f[1], v);
    }
  }
  final tex = <Tex>[];
  for (final (i, l) in looks.indexed) {
    final [String id, int colour, int _] = l as List;
    if (id.isEmpty) {
      tex.add(b.mat('plastic', colour, w: 16, h: 16, edge: 'none'));
      continue;
    }
    final [int pw, int ph, List px] = (_data['pictures'] as Map)[id] as List;
    final [fu, fv] = far[i];
    // (At its own texels, a big one at half.)
    final half = pw > 100 || ph > 100 ? 2 : 1;
    final w = math.max(2, (fu * pw / half).ceil());
    final h = math.max(2, (fv * ph / half).ceil());
    tex.add(
      b.art(
        'print',
        colour,
        w,
        h,
        (a) {
          for (var y = 0; y < h; y++) {
            for (var x = 0; x < w; x++) {
              final sx = ((x + 0.5) / w * fu * pw).floor() % pw;
              final sy = ((y + 0.5) / h * fv * ph).floor() % ph;
              a.px(x, y, _times(px[sy * pw + sx] as int, colour));
            }
          }
        },
        edge: 'none',
        wearK: 0.7,
      ),
    );
  }
  for (var t = 0; t < group.length; t++) {
    final g = group[t], l = looks[g] as List;
    final tri = [for (var k = 0; k < 3; k++) p(t * 3 + k)];
    final n = (tri[1] - tri[0]).cross(tri[2] - tri[0]);
    if (n.length < 1e-12) continue;
    n.normalize();
    final m = (tri[0] + tri[1] + tri[2]) / 3;
    final at = uv(t), x = tex[g];
    final [fu, fv] = far[g];
    var k = 0;
    final f = switch (l[2]) {
      1 => b.shell,
      2 => b.inside,
      _ => b.s,
    };
    f.face(tri, (_) {
      if ((l[0] as String).isEmpty) return x.mid;
      final (u, v) = at[k++];
      return x.at(fu == 0 ? 0 : u / fu, fv == 0 ? 0 : v / fv);
    }, inside: m - n);
  }
  if (looks.any((l) => (l as List)[2] == 1)) b.shellLook = PlainBuild.tinted;
  b.hold = at;
  b.holdRadius = radius;
  b.game['roomObject'] = thing['object'];
}
