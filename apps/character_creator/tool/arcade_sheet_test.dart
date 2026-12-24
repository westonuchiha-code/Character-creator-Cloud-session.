// Review sheets: the arcade and lobby objects of master list 14a
// (room_kit arcade_floor.dart, arcade_racers.dart, town_arcade_more.dart),
// each drawn from its exported file: the object is placed in a room, the
// room's .glb written (once lit, once off, once on its attract screens),
// read back and its own node drawn by the GPU renderer. One row an
// object: front, three-quarter and side lit, three-quarter unlit, then
// attract (cabinets) or running (rides); a creator character beside the
// ones in JUNO (Juno, 1.54 m; Bo, the kid, by the kiddie rides).
//
//   flutter test --enable-impeller --enable-flutter-gpu \
//     tool/arcade_sheet_test.dart --dart-define=OUT=/some/dir
//   (IDS=acCarBackTangerineBlank,twAtm: just those; NAME=first: the
//   sheet is arcade_first.png; SCENE=true: the arcade room as well)
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:character_kit/facet.dart';
import 'package:engine3d/engine3d.dart';
import 'package:engine3d/flush_check.dart';
import 'package:engine3d/gpu.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';

import 'outdoor_fix_sheet_test.dart' show labelFont;
import 'terrain_sheet_test.dart' show sheet;

const _ids = String.fromEnvironment('IDS');
const _name = String.fromEnvironment('NAME', defaultValue: 'all');
const _scene = bool.fromEnvironment('SCENE');
const _ways = bool.fromEnvironment('WAYS');
const _juno = String.fromEnvironment(
  'JUNO',
  defaultValue:
      'acAtm,acGunPlainBlank,acClawGlassBlank,acCarBackTangerineBlank',
);
const _w = 420, _h = 420;

/// The first designs: one of each kind.
const arcadeFirst = [
  'acAtm',
  'acBillChanger',
  'acGunPlainBlank',
  'acClawGlassBlank',
  'acTrayBin',
  'acBrickPillar',
  'acUprightWideBlank',
  'acOffroadBlank',
  'acCarBackTangerineBlank',
  'acKiddieTangerine',
];

Camera _look(Vector3 from, Vector3 at, {double fov = 36}) {
  final f = at - from;
  final flat = math.sqrt(f.x * f.x + f.z * f.z);
  return Camera(
    yaw: math.atan2(-f.x, -f.z),
    pitch: math.atan2(f.y, flat),
    fov: fov,
    near: 0.05,
  )..position = from;
}

/// A camera [yaw] round the box [b] (0: in front of it, +z) and [up]
/// radians above it, far enough to see all of it.
Camera _frame(List<double> b, double yaw, double up, {double fov = 36}) {
  final mid = Vector3((b[0] + b[3]) / 2, (b[1] + b[4]) / 2, (b[2] + b[5]) / 2);
  final r = Vector3(b[3] - b[0], b[4] - b[1], b[5] - b[2]).length / 2 * 1.04;
  final dist = r / math.sin(fov / 2 * math.pi / 180);
  final dir = Vector3(
    math.sin(yaw) * math.cos(up),
    math.sin(up),
    math.cos(yaw) * math.cos(up),
  );
  return _look(mid + dir * dist, mid, fov: fov);
}

/// A room with one [type] in it, in state [value] ([alt]: its swapped
/// look, the attract screens).
RoomDesign _roomOf(
  RoomObjectType t,
  String? value, {
  bool alt = false,
  String? colourway,
}) {
  final w = t.w + 4, dd = t.d + 4;
  final (d, why) = placeObject(
    RoomDesign(name: 'One', width: w, depth: dd),
    t.id,
    2,
    2,
    0,
    id: 'o',
  );
  if (d == null) throw StateError('${t.id}: $why');
  // (Its own default flags kept: a state's value sets them.)
  var o = d.object('o')!;
  if (alt) o = o.copyWith(state: {...o.state, 'alt': true});
  if (colourway != null) o = o.copyWith(colourway: () => colourway);
  return d.withObject(value == null ? o : o.withValue(value));
}

void main() {
  testWidgets('arcade sheet', (tester) async {
    await tester.runAsync(() async {
      await labelFont();
      await GpuRenderer.prepare();
      final r = GpuRenderer();
      const look = RenderOptions.clean;
      final types = [
        for (final id in _ids.isEmpty ? arcadeFirst : _ids.split(','))
          ?roomObjectType(id),
      ];
      final juno = await instantiateFacet(
        FacetModel.build(junoDesign.toSpec()),
      );
      final bo = await instantiateFacet(FacetModel.build(boDesign.toSpec()));
      final withJuno = _juno.split(',').toSet();
      final pics = <(String, ui.Image)>[];
      var n = 0;

      Future<Node> exported(RoomDesign d) async {
        final glb = exportRoomGlb(d, look: FacetLook.clean);
        final node = (await loadGltfModel(glb, name: 'a${n++}')).node;
        // (Its own node alone: the rest of the room hidden.)
        bool only(Node n) {
          if (n.name == 'obj_o') return true;
          var has = false;
          for (final c in n.children) {
            if (only(c)) {
              has = true;
            } else {
              c.visible = false;
            }
          }
          return has;
        }

        if (!only(node)) throw StateError('no obj_o in the file');
        return node;
      }

      Scene stage(Node n) {
        final s = Scene(
          sky: 0xFF6E7488,
          ambient: roomAmbient,
          sunDirection: roomSunDirection.clone(),
          sunColor: roomSunColour,
          fogNear: 4000,
          fogFar: 5000,
        )..root.add(n);
        final b = visibleBounds(n)!;
        s.root.add(
          Node(
            name: 'ground',
            mesh: boxMesh(12, 0.02, 12),
            material: Surface(color: 0xFF8E8A92),
            position: Vector3((b[0] + b[3]) / 2, -0.012, (b[2] + b[5]) / 2),
            layer: -2,
          ),
        );
        return s;
      }

      for (final t in types) {
        final states = t.tags.states;
        final lit = states.contains('running')
            ? 'running'
            : states.contains('on')
            ? 'on'
            : null;
        final onNode = await exported(_roomOf(t, lit));
        final b = visibleBounds(onNode)!;
        final scene = stage(onNode);
        // (Not one whose player sits before it, as at an upright.)
        final sits =
            t.tags.seats.isNotEmpty &&
            lit == 'on' &&
            t.tags.seats.first.facing == 0;
        // (Sit-in machines from the seat's side: behind and beside.)
        final views = sits
            ? [
                ('front', math.pi, 0.12),
                ('3/4', 2.45, 0.32),
                ('side', math.pi / 2, 0.08),
                ('the seat', 1.15, 0.5),
              ]
            : [
                ('front', 0.0, 0.12),
                ('3/4', 0.65, 0.32),
                ('side', math.pi / 2, 0.08),
              ];
        final attract = sits ? (2.2, 0.45) : (0.0, 0.12);
        for (final (i, (name, yaw, up)) in views.indexed) {
          final who = t.id.startsWith('acKiddie') ? bo : juno;
          final beside = i == 1 && (withJuno.contains(t.id) || who == bo);
          var box = b;
          if (beside) {
            who.root.position = Vector3(b[3] + 0.42, 0, (b[2] + b[5]) / 2);
            who.root.rotation = Quaternion.axisAngle(
              Vector3(0, 1, 0),
              sits ? math.pi - 0.3 : 0.3,
            );
            scene.root.add(who.root);
            box = [b[0], 0, b[2], b[3] + 0.75, math.max(b[4], 1.56), b[5]];
          }
          final img = await r.renderImage(
            scene,
            _frame(box, yaw, up),
            look,
            width: _w,
            height: _h,
          );
          scene.root.children.remove(who.root);
          pics.add((i == 0 ? '${t.label} (${t.id}): $name' : name, img));
        }
        if (!sits) pics.add(('', await _blank()));
        if (lit != null) {
          final off = await exported(_roomOf(t, 'off'));
          pics.add((
            'off',
            await r.renderImage(
              stage(off),
              _frame(b, views[1].$2, views[1].$3),
              look,
              width: _w,
              height: _h,
            ),
          ));
        } else {
          pics.add(('', await _blank()));
        }
        if (t.tags.swap != null) {
          final alt = await exported(_roomOf(t, lit, alt: true));
          pics.add((
            'attract (alt)',
            await r.renderImage(
              stage(alt),
              _frame(b, attract.$1, attract.$2),
              look,
              width: _w,
              height: _h,
            ),
          ));
        } else {
          pics.add(('', await _blank()));
        }
      }
      await sheet('arcade_$_name.png', pics, cols: 6, cw: _w, ch: _h);
      if (_ways) {
        // Each machine in each of its colourways (its own first), lit.
        final ways = <(String, ui.Image)>[];
        for (final t in types) {
          final all = colourwaysOf(t);
          if (all.length < 2) continue;
          final lit = t.tags.states.contains('on') ? 'on' : null;
          for (var i = 0; i < 5; i++) {
            if (i >= all.length) {
              ways.add(('', await _blank()));
              continue;
            }
            final w = all[i];
            final node = await exported(
              _roomOf(t, lit, colourway: i == 0 ? null : w.id),
            );
            final back =
                t.tags.seats.isNotEmpty && t.tags.seats.first.facing == 0;
            ways.add((
              i == 0 ? '${t.label}: its own' : w.label,
              await r.renderImage(
                stage(node),
                _frame(visibleBounds(node)!, back ? 2.45 : 0.65, 0.32),
                look,
                width: _w,
                height: _h,
              ),
            ));
          }
        }
        await sheet('arcade_${_name}_ways.png', ways, cols: 5, cw: _w, ch: _h);
      }
      if (_scene) await _room(r);
    });
  }, timeout: const Timeout(Duration(minutes: 30)));
}

/// The arcade room: the machines together, exported and read back.
Future<void> _room(GpuRenderer r) async {
  var d = const RoomDesign(name: 'Arcade', width: 34, depth: 26);
  RoomDesign put(String type, int x, int z, int turn) {
    final (next, why) = placeObject(d, type, x, z, turn);
    if (next == null) throw StateError('$type: $why');
    return next;
  }

  for (final (type, x, z, turn) in arcadeRoomLayout) {
    if (roomObjectType(type) == null) continue;
    d = put(type, x, z, turn);
  }
  final glb = exportRoomGlb(d, look: FacetLook.clean);
  final pics = <(String, ui.Image)>[];
  for (final (name, from, at) in [
    ('The arcade', Vector3(11.5, 2.4, 12.4), Vector3(6.5, 0.6, 3.5)),
    ('The back wall: left', Vector3(5.2, 1.7, 4.6), Vector3(4.4, 0.95, 0.4)),
    ('The back wall: right', Vector3(12.0, 1.7, 4.6), Vector3(12.4, 0.95, 0.4)),
    ('The drivers', Vector3(6.2, 2.1, 2.6), Vector3(1.2, 0.6, 5.2)),
    ('The car-back racers', Vector3(6.4, 2.1, 12.2), Vector3(1.6, 0.6, 9.4)),
    ('The kiddie rides', Vector3(5.4, 1.8, 9.6), Vector3(9.2, 0.45, 5.8)),
    ('The right wall', Vector3(10.4, 2.1, 11.6), Vector3(15.2, 0.7, 6.4)),
  ]) {
    final node = (await loadGltfModel(glb, name: 'room$name')).node;
    final b = visibleBounds(node)!;
    final o = Vector3(b[0], 0, b[2]);
    // ignore: avoid_print
    if (pics.isEmpty) print('room bounds $b');
    final s = Scene(
      sky: 0xFF1E1A2A,
      ambient: roomAmbient,
      sunDirection: roomSunDirection.clone(),
      sunColor: roomSunColour,
      fogNear: 4000,
      fogFar: 5000,
    )..root.add(node);
    pics.add((
      name,
      await r.renderImage(
        s,
        _look(from + o, at + o, fov: 56),
        RenderOptions.clean,
        width: 960,
        height: 600,
      ),
    ));
  }
  await sheet('arcade_room.png', pics, cols: 1, cw: 960, ch: 600);
}

/// Where each thing stands in the arcade room: (type, cell x, cell z,
/// quarter turns).
const arcadeRoomLayout = <(String, int, int, int)>[
  // Along the back wall.
  ('acBrickPillar', 0, 0, 0),
  ('acAtm', 2, 0, 0),
  ('acBillChanger', 4, 0, 0),
  ('acClawCandyBlank', 6, 0, 0),
  ('acClawGlassBlank', 8, 0, 0),
  ('acClawSquatBlank', 11, 0, 0),
  ('acClawTwinBlank', 13, 0, 0),
  ('acTrayBin', 16, 0, 0),
  ('acGunPlainBlank', 18, 0, 0),
  ('acGunTallBlank', 20, 0, 0),
  ('acUprightWideBlank', 22, 0, 0),
  ('acUprightSlimBlank', 25, 0, 0),
  ('acUprightDriverBlank', 27, 0, 0),
  ('acCandyCabBlank', 29, 0, 0),
  ('acBrickPillar', 32, 0, 0),
  // Down the left wall, their cabinets at it.
  ('acOffroadBlank', 0, 4, 3),
  ('acBucketDriverBlank', 0, 7, 3),
  ('acTwinRacerBlank', 0, 10, 3),
  ('acCarBackTangerineBlank', 0, 14, 3),
  ('acCarBackHatchGrapeBlank', 0, 18, 3),
  ('acCarBackCoupeLemonBlank', 0, 22, 3),
  // The right wall.
  ('acCockpitSimBlank', 29, 5, 1),
  ('acCarBackHatchNightBlank', 28, 11, 1),
  ('acCarBackCoupeMintBlank', 28, 15, 1),
  ('acCarBackLilacBlank', 28, 19, 1),
  // The kiddie rides on the floor.
  ('acKiddieTangerine', 13, 8, 3),
  ('acKiddieJeepLilac', 18, 10, 3),
  ('acKiddieTruckMint', 13, 13, 3),
  ('acKiddieJeepTangerine', 18, 15, 3),
  ('acKiddieTruckLemon', 13, 18, 3),
  ('acKiddieCoral', 18, 20, 3),
];

Future<ui.Image> _blank() async {
  final rec = ui.PictureRecorder();
  ui.Canvas(rec);
  return rec.endRecording().toImage(4, 4);
}
