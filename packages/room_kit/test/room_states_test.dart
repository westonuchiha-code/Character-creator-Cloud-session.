// Every state an object is drawn by is in the room's .glb (EXPORTS.md,
// Room .glb, "States"): each look's own parts under `<id>_look_<n>`
// (those not shown hidden), the glow parts with both materials, and the
// object's `switch` extras saying which flags and states show what. What
// the file shows by default is what the Room Creator draws.
import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';

/// The test room: a lamp on and one off, the clear TV on its colour
/// bars, a burger in its fourth look (a hot dog), a menu swapped, an arcade
/// cabinet broken.
RoomDesign statesRoom() {
  var d = const RoomDesign(name: 'States', width: 10, depth: 8);
  RoomDesign put(
    RoomDesign d,
    String type,
    int x,
    int z, {
    String? id,
    Map<String, Object?>? state,
    String? value,
  }) {
    final (next, why) = placeObject(d, type, x, z, 0, id: id, state: state);
    if (next == null) throw StateError('$type: $why');
    var o = next.object(id ?? next.objects.last.id)!;
    if (value != null) o = o.withValue(value);
    return next.withObject(o);
  }

  d = put(d, 'floorLamp', 0, 0, id: 'lampOn');
  d = put(d, 'floorLamp', 2, 0, id: 'lampOff', value: 'off');
  d = put(d, 'ctTv', 4, 0, id: 'tv', state: {'look': 1});
  d = put(d, 'fdBurger', 6, 0, id: 'burger', state: {'look': 2});
  d = put(d, 'fdMenu', 8, 0, id: 'menu', state: {'alt': true});
  d = put(d, 'acUprightBlank', 0, 4, id: 'arcade', value: 'broken');
  return d;
}

class _Glb {
  _Glb(this.j)
    : nodes = (j['nodes'] as List).cast<Map>(),
      meshes = (j['meshes'] as List).cast<Map>(),
      materials = [
        for (final m in (j['materials'] as List).cast<Map>()) '${m['name']}',
      ];
  final Map<String, Object?> j;
  final List<Map> nodes, meshes;
  final List<String> materials;

  int index(String name) => nodes.indexWhere((n) => n['name'] == name);
  Map node(String name) => nodes[index(name)];
  Map extras(String name) => node(name)['extras'] as Map;

  static bool hidden(Map n) =>
      ((n['extensions'] as Map?)?['KHR_node_visibility'] as Map?)?['visible'] ==
      false;

  /// The nodes under [i] (itself too) shown: none under a hidden one.
  Iterable<Map> shown(int i) sync* {
    final n = nodes[i];
    if (hidden(n)) return;
    yield n;
    for (final c in (n['children'] as List? ?? const []).cast<int>()) {
      yield* shown(c);
    }
  }

  /// Every node under [i], hidden or not.
  Iterable<Map> all(int i) sync* {
    final n = nodes[i];
    yield n;
    for (final c in (n['children'] as List? ?? const []).cast<int>()) {
      yield* all(c);
    }
  }

  String? material(Map n) {
    final m = n['mesh'];
    if (m is! int) return null;
    final p = (meshes[m]['primitives'] as List).single as Map;
    return materials[p['material'] as int];
  }
}

/// The materials the Creator draws object [id] of [m] in (a live build).
Set<String> liveMaterials(RoomModel m, String id) {
  RoomPart? find(RoomPart p) {
    if (p.name == 'obj_$id') return p;
    for (final c in p.children) {
      if (find(c) case final f?) return f;
    }
    return null;
  }

  final out = <String>{};
  void walk(RoomPart p) {
    if (p.mesh != null && p.mesh!.indices.isNotEmpty) {
      out.add(p.material == 'clear' ? 'glass' : p.material);
    }
    p.children.forEach(walk);
  }

  walk(find(m.root)!);
  return out;
}

void main() {
  late final d = statesRoom();
  late final g = _Glb(glbJson(exportRoomGlb(d)));

  Set<String> shownMaterials(String id) => {
    for (final n in g.shown(g.index('obj_$id'))) ?g.material(n),
  };

  test('what the file shows is what the Creator draws', () {
    final live = buildRoomModel(d);
    for (final o in d.objects) {
      expect(
        shownMaterials(o.id),
        liveMaterials(live, o.id),
        reason: '${o.id} (${o.type})',
      );
    }
  });

  test('every look is in the file, each with its flags', () {
    for (final o in d.objects) {
      final t = roomObjectType(o.type)!;
      final n = lookCount(t);
      final sw = g.extras('obj_${o.id}')['switch'] as Map?;
      if (n < 2) {
        expect(sw?['looks'], isNull, reason: o.id);
        continue;
      }
      final looks = (sw!['looks'] as List).cast<Map>();
      expect(looks.length, n, reason: o.id);
      expect(sw['lookNow'], lookIndex(o.state), reason: o.id);
      final obj = g.index('obj_${o.id}');
      for (var l = 0; l < n; l++) {
        expect(looks[l]['flags'], lookFlags(l), reason: '${o.id} $l');
        expect(looks[l]['node'], '${o.id}_look_$l');
        // (Its look nodes: shown only while it is the look shown.)
        final mine = [
          for (final x in g.all(obj))
            if (x['name'] == '${o.id}_look_$l') x,
        ];
        for (final x in mine) {
          expect(_Glb.hidden(x), l != lookIndex(o.state), reason: '$l');
          expect((x['extras'] as Map)['look'], l);
          expect((x['extras'] as Map)['shownWhen'], lookFlags(l));
        }
        // What the Creator draws in look l: the parts the file has for
        // it (those every look shares and look l's own).
        final lookState = {...o.state, ...lookFlags(l)};
        final drawn = liveMaterials(
          buildRoomModel(d.withObject(o.copyWith(state: lookState))),
          o.id,
        );
        expect(
          _lookMaterials(g, obj, o.id, l),
          drawn,
          reason: '${o.id} look $l',
        );
      }
    }
  });

  test('every type with looks: each look as the Creator draws it', () {
    // (Its triangles and materials in each look: the parts every look
    // shares and that look's own, against the Creator's own build.)
    final missed = <String>[];
    for (final t in roomObjects) {
      final n = lookCount(t);
      if (n < 2) continue;
      RoomDesign? d0;
      for (final (x, z) in [(2, 2), (2, 0), (0, 2)]) {
        for (var turn = 0; turn < 4 && d0 == null; turn++) {
          d0 = placeObject(
            const RoomDesign(name: 'x', width: 6, depth: 6),
            t.id,
            x,
            z,
            turn,
            id: 'o',
          ).$1;
        }
      }
      if (d0 == null) {
        missed.add(t.id);
        continue;
      }
      final f = _Glb(glbJson(exportRoomGlb(d0)));
      final obj = f.index('obj_o');
      final o = d0.object('o')!;
      for (var l = 0; l < n; l++) {
        final m = buildRoomModel(
          d0.withObject(o.copyWith(state: {...o.state, ...lookFlags(l)})),
        );
        final why = '${t.id} look $l';
        expect(
          _lookTriangles(f, obj, 'o', l),
          _liveTriangles(m, 'o'),
          reason: why,
        );
        expect(
          _lookMaterials(f, obj, 'o', l),
          liveMaterials(m, 'o'),
          reason: why,
        );
      }
    }
    expect(missed, isEmpty);
  });

  test('a light: glow parts with both materials, by its states', () {
    for (final id in ['lampOn', 'lampOff', 'arcade']) {
      final o = d.object(id)!;
      final sw = g.extras('obj_$id')['switch'] as Map;
      final glowIn = (sw['glowIn'] as List).cast<String>();
      expect(glowIn, contains('on'), reason: id);
      expect(glowIn, isNot(contains('off')));
      expect(glowIn, isNot(contains('broken')));
      final glows = [
        for (final n in g.all(g.index('obj_$id')))
          if ((n['extras'] as Map?)?['glow'] == true) n,
      ];
      expect(glows, isNotEmpty, reason: id);
      for (final n in glows) {
        final x = n['extras'] as Map;
        final on = g.materials[x['materialOn'] as int];
        final off = g.materials[x['materialOff'] as int];
        expect(on, startsWith('glow'), reason: id);
        expect(off, startsWith('dim'), reason: id);
        expect(x['glowIn'], glowIn);
        // (Drawn as its state has it: on lit, off and broken dark.)
        expect(g.material(n), glowIn.contains(o.value) ? on : off);
      }
    }
    expect(d.object('arcade')!.value, 'broken');
    expect(d.object('lampOff')!.value, 'off');
  });

  test('a room built with every look switches them (RoomView.setLook)', () {
    // (The same nodes as the file: one look shown at a time.)
    final m = buildRoomModel(d, allLooks: true);
    final names = <String, int>{};
    void walk(RoomPart p) {
      if (p.name.startsWith('burger_look_')) {
        names[p.name] = (names[p.name] ?? 0) + 1;
        expect(p.extras['visible'] == false, p.name != 'burger_look_3');
      }
      p.children.forEach(walk);
    }

    walk(m.root);
    expect(names.keys, contains('burger_look_3'));
    expect(names.length, greaterThan(2));
  });
}

/// The materials of object [id]'s nodes in look [l]: those every look
/// shares and look [l]'s own.
Set<String> _lookMaterials(_Glb g, int obj, String id, int l) {
  final out = <String>{};
  void walk(int i) {
    final n = g.nodes[i];
    final name = '${n['name']}';
    if (name.startsWith('${id}_look_') && name != '${id}_look_$l') return;
    if (g.material(n) case final m?) out.add(m);
    for (final c in (n['children'] as List? ?? const []).cast<int>()) {
      walk(c);
    }
  }

  walk(obj);
  return out;
}

/// The triangles of object [id]'s nodes in look [l] (as [_lookMaterials]).
int _lookTriangles(_Glb g, int obj, String id, int l) {
  final accessors = (g.j['accessors'] as List).cast<Map>();
  var out = 0;
  void walk(int i) {
    final n = g.nodes[i];
    final name = '${n['name']}';
    if (name.startsWith('${id}_look_') && name != '${id}_look_$l') return;
    if (n['mesh'] case final int m) {
      final p = (g.meshes[m]['primitives'] as List).single as Map;
      out += (accessors[p['indices'] as int]['count'] as int) ~/ 3;
    }
    for (final c in (n['children'] as List? ?? const []).cast<int>()) {
      walk(c);
    }
  }

  walk(obj);
  return out;
}

/// The triangles the Creator draws object [id] of [m] with.
int _liveTriangles(RoomModel m, String id) {
  int count(RoomPart p) =>
      (p.mesh?.triangleCount ?? 0) + p.children.fold(0, (a, c) => a + count(c));
  RoomPart? find(RoomPart p) {
    if (p.name == 'obj_$id') return p;
    for (final c in p.children) {
      if (find(c) case final f?) return f;
    }
    return null;
  }

  return count(find(m.root)!);
}
