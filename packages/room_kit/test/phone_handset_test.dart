// The slim corded phone's handset and cord are parts of their own (a game
// takes the handset off: EXPORTS.md, "A phone's handset"). Unmoved, the
// phone is the one it was in one piece.
import 'dart:convert';
import 'dart:typed_data';

import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';

final _phone = roomObjects.firstWhere((t) => t.id == 'ctSlimPhone');

/// The same phone in one piece: every part on the body, as it was made
/// before its handset came off.
final _whole = RoomObjectType(
  _phone.id,
  _phone.label,
  _phone.group,
  _phone.w,
  _phone.d,
  _phone.height,
  (k) {
    final own = _phone.shape();
    ShapePart body(ShapePart p) => ShapePart(
      'body',
      p.mesh,
      p.colour,
      p.transform,
      half: p.half,
      tex: p.tex,
      altTex: p.altTex,
      lookTex: p.lookTex,
      map: p.map,
    );
    for (final p in own.parts) {
      final b = body(p);
      k.parts.add(b);
      if (own.solidOnly.contains(p)) k.solidOnly.add(b);
    }
    k.inside.addAll([for (final p in own.inside) body(p)]);
  },
  small: _phone.small,
  tags: _phone.tags,
);

typedef _Corner = (Vector3 at, Vector3 normal, double u, double v, int colour);

/// Every triangle drawn, by how it is drawn (its picture or clear), where
/// it stands.
Map<String, List<List<_Corner>>> _drawn(Node top) {
  final out = <String, List<List<_Corner>>>{};
  top.visit(Matrix4.identity(), (n, w) {
    final m = n.mesh;
    if (m == null) return;
    final s = n.material!;
    final how = s.clear != null
        ? 'clear'
        : n.name.contains('_ct_')
        ? n.name.substring(n.name.indexOf('ct_'))
        : 'plain';
    final turn = w.getRotation();
    _Corner corner(int i) => (
      w.transformed3(
        Vector3(
          m.positions[i * 3],
          m.positions[i * 3 + 1],
          m.positions[i * 3 + 2],
        ),
      ),
      turn.transformed(
        Vector3(m.normals[i * 3], m.normals[i * 3 + 1], m.normals[i * 3 + 2]),
      ),
      m.uvs[i * 2],
      m.uvs[i * 2 + 1],
      m.colors![i],
    );
    for (var t = 0; t < m.indices.length; t += 3) {
      (out[how] ??= []).add([
        for (var k = 0; k < 3; k++) corner(m.indices[t + k]),
      ]);
    }
  });
  return out;
}

void main() {
  test('unmoved, the phone is the one it was in one piece', () {
    for (final w in colourwaysOf(_phone)) {
      final now = _drawn(objectNode(_phone, colourway: w.id));
      final was = _drawn(objectNode(_whole, colourway: w.id));
      expect(now.keys.toSet(), was.keys.toSet(), reason: w.id);
      for (final how in was.keys) {
        final left = [...now[how]!];
        expect(left.length, was[how]!.length, reason: '${w.id} $how');
        for (final t in was[how]!) {
          final i = left.indexWhere((o) {
            for (var k = 0; k < 3; k++) {
              final (a, n, u, v, c) = t[k];
              final (b, m, u2, v2, c2) = o[k];
              if ((a - b).length > 2e-6 || (n - m).length > 2e-4) return false;
              if (u != u2 || v != v2 || c != c2) return false;
            }
            return true;
          });
          expect(i, isNonNegative, reason: '${w.id} $how: ${t[0].$1}');
          left.removeAt(i);
        }
      }
    }
  });

  test('the export has the handset and the cord as nodes to take', () {
    for (final way in [null, 'clearBlueberry', 'mintCherry']) {
      final glb = exportRoomGlb(
        RoomDesign(
          name: 'Phone',
          objects: [
            PlacedObject(
              id: 'phone',
              type: 'ctSlimPhone',
              x: 2,
              z: 2,
              colourway: way,
            ),
          ],
        ),
      );
      final long = ByteData.sublistView(glb).getUint32(12, Endian.little);
      final json = jsonDecode(
        utf8.decode(Uint8List.sublistView(glb, 20, 20 + long)),
      ) as Map;
      final nodes = (json['nodes'] as List).cast<Map>();
      Map node(String n) => nodes.singleWhere((e) => e['name'] == n);
      List<Map> under(Map n) => [
        n,
        for (final c in n['children'] as List? ?? const [])
          ...under(nodes[c as int]),
      ];
      final phone = node('obj_phone'), set = node('phone_handset');
      expect([
        for (final c in phone['children'] as List) nodes[c as int]['name'],
      ], containsAll(['phone_handset', 'phone_cord']));
      expect((set['extras'] as Map)['comesOff'], true);
      // Its own axes: the handset's length up, its face out, the middle of
      // its back at 0.
      final lo = [9.0, 9.0, 9.0], hi = [-9.0, -9.0, -9.0];
      final accessors = (json['accessors'] as List).cast<Map>();
      var clear = false;
      for (final n in under(set)) {
        if (n['mesh'] == null) continue;
        clear |= '${n['name']}'.endsWith('_clear');
        for (final p
            in ((json['meshes'] as List)[n['mesh'] as int] as Map)['primitives']
                as List) {
          final a =
              accessors[((p as Map)['attributes'] as Map)['POSITION'] as int];
          for (var i = 0; i < 3; i++) {
            lo[i] = [
              lo[i],
              (a['min'] as List)[i] as num,
            ].reduce((a, b) => a < b ? a : b).toDouble();
            hi[i] = [
              hi[i],
              (a['max'] as List)[i] as num,
            ].reduce((a, b) => a > b ? a : b).toDouble();
          }
        }
      }
      expect(clear, way == 'clearBlueberry', reason: '$way');
      expect(lo[0], closeTo(-0.0275, 1e-3));
      expect(hi[0], closeTo(0.0275, 1e-3));
      expect(lo[1], closeTo(-0.105, 1e-3));
      expect(hi[1], closeTo(0.105, 1e-3));
      expect(lo[2], closeTo(0, 1e-3));
      expect(hi[2], closeTo(0.0285, 1e-3));
      // The cord: leaves the base at its node's 0, its +y to the
      // handset's foot.
      final cord = node('phone_cord');
      expect((cord['extras'] as Map)['goesWith'], 'handset');
      Matrix4 placed(Map n) {
        final t = (n['translation'] as List).cast<num>(),
            r = (n['rotation'] as List).cast<num>();
        return Matrix4.compose(
          Vector3(t[0].toDouble(), t[1].toDouble(), t[2].toDouble()),
          Quaternion(
            r[0].toDouble(),
            r[1].toDouble(),
            r[2].toDouble(),
            r[3].toDouble(),
          ),
          Vector3.all(1),
        );
      }

      final at = ((set['extras'] as Map)['cordAt'] as List).cast<num>();
      final foot = placed(set).transformed3(
        Vector3(at[0].toDouble(), at[1].toDouble(), at[2].toDouble()),
      );
      final from = placed(cord);
      expect(
        (foot - from.getTranslation()).normalized().dot(
          from.transformed3(Vector3(0, 1, 0)) - from.getTranslation(),
        ),
        closeTo(1, 1e-4),
      );
    }
  });
}
