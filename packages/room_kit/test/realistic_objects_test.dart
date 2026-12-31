// The style each object is made in ([ObjectStyle]) and the realistic
// style's own objects: labelled everywhere, light, their own colours in
// a realistic room, and all of them in the .glb read back.
import 'dart:convert';
import 'dart:typed_data';

import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';

final _real = [
  for (final t in roomObjects)
    if (t.isRealistic) t,
];

Map<String, Object?> _json(Uint8List glb) {
  final n = ByteData.sublistView(glb).getUint32(12, Endian.little);
  return jsonDecode(utf8.decode(glb.sublist(20, 20 + n)))
      as Map<String, Object?>;
}

RoomDesign _roomWith(
  RoomObjectType t, {
  String? value,
  String? colourway,
  RoomStyle style = RoomStyle.realistic,
}) {
  final (d, why) = placeObject(
    RoomDesign(name: 'One', width: 14, depth: 14, height: 4, style: style),
    t.id,
    5,
    t.mount == RoomMount.wall ? 0 : 5,
    0,
    id: 'it',
  );
  if (d == null) fail('${t.id} cannot be placed: $why');
  var o = d.object('it')!;
  if (value != null) o = o.withValue(value);
  return d.withObject(o.copyWith(colourway: () => colourway));
}

/// Every node under node [i], itself too.
Iterable<Map<String, Object?>> _under(List<Object?> nodes, int i) sync* {
  final n = nodes[i]! as Map<String, Object?>;
  yield n;
  for (final c in n['children'] as List? ?? const []) {
    yield* _under(nodes, c as int);
  }
}

/// The node of the object in [d]'s file, and those under it.
List<Map<String, Object?>> _exported(Map<String, Object?> json) {
  final nodes = json['nodes']! as List;
  final at = nodes.indexWhere((n) => (n as Map)['name'] == 'obj_it');
  expect(at, isNonNegative);
  return _under(nodes, at).toList();
}

Iterable<Mesh> _meshes(RoomPart p) sync* {
  if (p.mesh case final m?) yield m;
  for (final c in p.children) {
    yield* _meshes(c);
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('every object is of a style, and versions know each other', () {
    expect(_real, isNotEmpty);
    for (final t in roomObjects) {
      final json = objectStyleJson(t);
      expect(json['style'], t.style.name, reason: t.id);
      final of = t.versionOf;
      if (of == null) continue;
      final old = roomObjectType(of);
      expect(old, isNotNull, reason: '${t.id}: $of');
      expect(old!.style, isNot(t.style), reason: t.id);
      expect(otherStylesOf(t)[old.style], contains(old), reason: t.id);
      expect(otherStylesOf(old)[t.style], contains(t), reason: of);
    }
    // (Items, cars and moving platforms are of none.)
    expect(objectStyleJson(roomObjectType('item-1x1-30')!), isEmpty);
  });

  test('the file says which style, and what else there is', () {
    for (final t in [roomObjectType('ktRange')!, roomObjectType('reStove')!]) {
      for (final style in RoomStyle.values) {
        final node = _exported(_json(exportRoomGlb(_roomWith(t, style: style))))
            .first;
        final extras = node['extras']! as Map;
        expect(extras['object'], t.id);
        expect(extras['style'], t.style.name);
        expect(extras['otherStyles'], {
          if (t.isRealistic)
            'cartoon': ['ktRange']
          else
            'realistic': ['reStove'],
        });
      }
    }
  });

  test('realistic ones are light, in their size and on the ground', () {
    for (final t in _real) {
      final k = t.shape();
      var n = 0;
      final lo = Vector3.all(1e9), hi = Vector3.all(-1e9);
      for (final p in k.parts) {
        n += p.mesh.triangleCount;
        for (var i = 0; i < p.mesh.vertexCount; i++) {
          final v = p.transform.transformed3(
            Vector3(
              p.mesh.positions[i * 3],
              p.mesh.positions[i * 3 + 1],
              p.mesh.positions[i * 3 + 2],
            ),
          );
          Vector3.min(lo, v, lo);
          Vector3.max(hi, v, hi);
        }
        // (Each says what it is made of, or is a picture of its own.)
        expect(p.tex, isNotNull, reason: t.id);
        expect(
          p.tex!.startsWith('rl_') || p.tex!.startsWith('re_'),
          isTrue,
          reason: '${t.id}: ${p.tex}',
        );
        expect(roomTexture(p.tex!), isNotNull, reason: '${t.id}: ${p.tex}');
      }
      expect(n, lessThan(3000), reason: t.id);
      if (t.mount == RoomMount.floor) {
        expect(lo.y, inInclusiveRange(-1e-6, 0.005), reason: t.id);
      }
      const c = RoomDesign.cell / 2 + 1e-6;
      expect(lo.x, greaterThanOrEqualTo(-t.w * c), reason: '${t.id}: $lo');
      expect(hi.x, lessThanOrEqualTo(t.w * c), reason: '${t.id}: $hi');
      expect(lo.z, greaterThanOrEqualTo(-t.d * c), reason: '${t.id}: $lo');
      expect(hi.z, lessThanOrEqualTo(t.d * c), reason: '${t.id}: $hi');
    }
  });

  test('a realistic room keeps their own colours', () {
    for (final t in _real) {
      for (final p in t.shape().parts) {
        if (p.group == 'glow') continue;
        final s = realStuffOf(t.id, p.tex, p.colour);
        expect(realColourOf(s, p.colour, t.id), p.colour, reason: t.id);
        if (p.tex!.startsWith('rl_')) expect(s.texture, p.tex);
      }
    }
  });

  test('all of each is in the .glb, in every state and colourway', () {
    for (final t in _real) {
      final states = t.tags.states.isEmpty ? <String?>[null] : t.tags.states;
      String? before;
      for (final (value, way) in [
        for (final v in states) (v, null),
        for (final w in colourwaysOf(t).skip(1)) (null, w.id),
      ]) {
        final why = '${t.id} $value $way';
        final d = _roomWith(t, value: value, colourway: way);
        final json = _json(exportRoomGlb(d));
        final nodes = _exported(json);
        final extras = nodes.first['extras']! as Map;
        expect(extras['style'], 'realistic', reason: why);
        expect(extras['colourway'], way, reason: why);
        if (value != null) expect(extras['state'], value, reason: why);
        // (As many triangles as it has, all looks and states of it.)
        final meshes = json['meshes']! as List;
        final accessors = json['accessors']! as List;
        var n = 0;
        for (final node in nodes) {
          final m = node['mesh'] as int?;
          if (m == null) continue;
          for (final p in (meshes[m] as Map)['primitives'] as List) {
            final at = (p as Map)['indices'] as int;
            n += ((accessors[at] as Map)['count'] as int) ~/ 3;
          }
        }
        var made = 0;
        for (final p in t.shape().parts) {
          made += p.mesh.triangleCount;
        }
        expect(n, greaterThanOrEqualTo(made), reason: why);
        // (Its opening part is a node of its own.)
        if (t.tags.container case final part?) {
          expect(
            nodes.any((x) => (x['extras'] as Map?)?['moves'] == part),
            isTrue,
            reason: why,
          );
        }
        if (way != null) {
          final colours = {
            for (final m in _meshes(buildRoomModel(d).root)) ...?m.colors,
          }.toString();
          expect(colours, isNot(before), reason: why);
          before = colours;
        }
      }
    }
  });
}
