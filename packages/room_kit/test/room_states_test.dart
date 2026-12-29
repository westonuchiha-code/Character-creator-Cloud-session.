// Every state an object is drawn by is in the room's .glb (EXPORTS.md,
// Room .glb, "States"): each look's own parts under `<id>_look_<n>`
// (those not shown hidden), the glow parts with both materials, and the
// object's `switch` extras saying which flags and states show what. What
// the file shows by default is what the Room Creator draws.
import 'package:engine3d/engine3d.dart';
import 'package:engine3d/flush_check.dart';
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
      // (A dark glow part is its dark copy in the file, its dim shade
      // baked in: the plain material, or its texture's.)
      final m = p.material;
      out.add(
        m == 'clear'
            ? 'glass'
            : m == 'dim'
            ? 'objects'
            : m.startsWith('dim:')
            ? 'tex:${m.substring(4)}'
            : m,
      );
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
      // (A big tree's crown needs a bigger room.)
      for (final (x, z, size) in [
        (2, 2, 6),
        (2, 0, 6),
        (0, 2, 6),
        (5, 5, 12),
        // (A leaning palm's crown, 4 m out to one side.)
        (10, 10, 20),
        // (A long thing on a wall: a shopfront's shutter.)
        (2, 0, 12),
        // (An 8 m wall of cedars, a rock face, a verge.)
        (6, 8, 30),
      ]) {
        for (var turn = 0; turn < 4 && d0 == null; turn++) {
          d0 = placeObject(
            RoomDesign(name: 'x', width: size, depth: size),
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
        // (What opens is in the file whole, uncut by what it opens out of:
        // open_state_test.dart.)
        final whole =
            t.tags.container != null ||
            t.shape().moving.values.any(
              (m) => (m.info['at'] as Map?)?.containsKey('open') ?? false,
            );
        if (!whole) {
          expect(
            _lookTriangles(f, obj, 'o', l),
            _liveTriangles(m, 'o'),
            reason: why,
          );
        }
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
        // (Lit, shown in the states it glows in; its dark copy, the
        // room's light baked in, in the others.)
        expect(g.material(n), on);
        final lit = glowIn.contains(o.value);
        expect(_Glb.hidden(n), !lit, reason: id);
        final copy = g.node('${n['name']}_off');
        expect((copy['extras'] as Map)['glowOff'], isTrue);
        expect(_Glb.hidden(copy), lit, reason: id);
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

  test('a broken arcade cabinet: its cracked screen, on every cabinet and '
      'art set, switched in the file and live', () async {
    // (Every lit machine with a screen: the eight first cabinets, the two
    // light-gun cabinets, the wide and the small upright, the low
    // sit-down cabinet, the stand-up, off-road and bucket-seat drivers,
    // the twin racer, the cockpit sim and the seven car-back racers of
    // each art set, and the cash machine. The claw machines, the bill
    // changer and the kiddie rides have none.)
    final cabinets = [
      for (final t in arcadeObjects)
        if (t.tags.light != null &&
            t.shape().parts.any((p) => p.tex?.contains('_screen_') ?? false))
          t,
    ];
    expect(cabinets.length, arcadeArtSets.length * 25 + 1);
    for (final t in cabinets) {
      // (The cash machine is one model: its slots are the first set's.)
      final set = arcadeArtSets.firstWhere(
        (s) => t.id.toLowerCase().endsWith(s),
        orElse: () => arcadeArtSets.first,
      );
      expect(t.tags.states, ['off', 'on', 'broken'], reason: t.id);
      for (final value in t.tags.states) {
        RoomDesign? d0;
        for (var turn = 0; turn < 4 && d0 == null; turn++) {
          d0 = placeObject(
            const RoomDesign(name: 'x', width: 8, depth: 8),
            t.id,
            1,
            1,
            turn,
            id: 'o',
          ).$1;
        }
        final d = d0!.withObject(d0.object('o')!.withValue(value));
        final why = '${t.id} $value';
        final f = _Glb(glbJson(exportRoomGlb(d)));
        final sw = f.extras('obj_o')['switch'] as Map;
        expect(sw['stateParts'], [
          {
            'node': 'o_state_broken',
            'shownIn': ['broken'],
          },
        ], reason: why);
        final nodes = [
          for (final n in f.all(f.index('obj_o')))
            if (n['name'] == 'o_state_broken') n,
        ];
        expect(nodes, hasLength(1), reason: why);
        final n = nodes.single;
        expect((n['extras'] as Map)['shownIn'], ['broken']);
        expect(_Glb.hidden(n), value != 'broken', reason: why);
        // (The cracked glass, in the set's own slot.)
        final mats = {
          for (final x in f.all(f.index('o_state_broken'))) ?f.material(x),
        };
        expect(mats.single, matches(RegExp('^tex:ac_\\w+_broken_$set\$')));
        // Live: the same node, shown as the state has it, and switched
        // in place.
        final view = await instantiateRoom(buildRoomModel(d));
        final live = view.root.find('o_state_broken');
        expect(live!.visible, value == 'broken', reason: why);
        for (final to in t.tags.states) {
          expect(view.setState('o', to), isTrue);
          expect(live.visible, to == 'broken', reason: '$why to $to');
        }
        view.dispose();
      }
    }
    expect(roomTextures['ac_up_broken_blank'], isNotNull);
  });

  test('a broken cabinet is drawn unlike an off one', () async {
    // (Before: broken drew exactly as off, 0 pixels apart. Seen from all
    // round, its screen in some views.)
    for (final type in ['acUprightBlank', 'acSimBlank']) {
      Future<List<int>> shot(String value, double yaw, double pitch) async {
        var d = placeObject(
          const RoomDesign(name: 'x', width: 8, depth: 8),
          type,
          1,
          1,
          0,
          id: 'o',
        ).$1!;
        d = d.withObject(d.object('o')!.withValue(value));
        final view = await instantiateRoom(buildRoomModel(d));
        final obj = view.root.find('obj_o')!;
        final scene = Scene(sky: 0xFF808080)..root.add(obj);
        final cam = flushCamera(visibleBounds(obj)!, yaw, pitch);
        final img = await Renderer().renderImage(
          scene,
          cam,
          const RenderOptions(fog: false, wobble: false),
          width: 128,
          height: 128,
        );
        final px = (await img.toByteData())!.buffer.asUint8List().toList();
        img.dispose();
        view.dispose();
        return px;
      }

      var differ = 0;
      for (final (yaw, pitch) in flushViews(turns: 4, pitches: [-0.1, -0.6])) {
        final off = await shot('off', yaw, pitch);
        final broken = await shot('broken', yaw, pitch);
        for (var i = 0; i < off.length; i += 4) {
          if (off[i] != broken[i] || off[i + 1] != broken[i + 1]) differ++;
        }
      }
      // (The upright: about 400 pixels; the sim's screen, inside its
      // hood, about 100.)
      expect(differ, greaterThan(60), reason: type);
    }
  });
}

/// Whether node [n] is the copy of a glow part the object's light state
/// does not show: the lit one while it is dark, the dark one (`_off`)
/// while it is lit. The Creator draws a glow part once, as the copy
/// shown; the file has both (a lit picture that changes with the look:
/// the bus stop's poster).
bool _otherGlowCopy(Map n) {
  final x = n['extras'] as Map?;
  return (x?['glow'] == true || x?['glowOff'] == true) &&
      x?['visible'] == false;
}

/// The materials of object [id]'s nodes in look [l]: those every look
/// shares and look [l]'s own.
Set<String> _lookMaterials(_Glb g, int obj, String id, int l) {
  final out = <String>{};
  void walk(int i) {
    final n = g.nodes[i];
    final name = '${n['name']}';
    if (name.startsWith('${id}_look_') && name != '${id}_look_$l') return;
    if (_otherGlowCopy(n)) return;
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
    if (_otherGlowCopy(n)) return;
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
