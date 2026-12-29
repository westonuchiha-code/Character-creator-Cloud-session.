// The gun moves, played from the exported files: a character's .glb with
// its gun clips, the gun's own .glb on `grip_R`, its parts moved as the
// clip says (`extras.gun.parts`). Either a sheet (a row a gun: the held
// moments of each move) or, with GIF, the frames of one person firing.
//
//   flutter test --enable-impeller --enable-flutter-gpu \
//     tool/gun_moves_sheet_test.dart --dart-define=OUT=/some/dir \
//     [--dart-define=WHO=woman,man,anime,kid] [--dart-define=TYPES=pistol]
//     [--dart-define=YAW=-0.9] [--dart-define=GIF=true]
//     [--dart-define=PARTS=@soda:magazine.cartridge~shape=12]
//     [--dart-define=MOVES=gunReload] [--dart-define=FIRST=true]
//
// LINEUP=true: the enemies that carry guns (lib/src/realistic/shooters.dart),
// numbered, ready and aiming, on one sheet. SHOOTER=drummer: the frames of
// that one from ready to aim, firing and back. HITS=true: being hit and
// falling with the gun in hand, a sheet for each of SHOOTER (or all), a row
// a move (HITMOVES=hit,ko).
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:character_creator/src/first_person.dart';
import 'package:character_creator/src/glb_moves.dart';
import 'package:character_creator/src/moves/gear_moves.dart' show Loadout;
import 'package:character_creator/src/moves/moves_gun.dart';
import 'package:character_creator/src/realistic/shooters.dart';
import 'package:character_creator/src/realistic_moves.dart';
import 'package:character_creator/src/render.dart' show buildModelJob;
import 'package:character_kit/facet.dart';
import 'package:character_kit/realistic.dart';
import 'package:engine3d/engine3d.dart';
import 'package:engine3d/gpu.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:item_kit/item_kit.dart' as items;
import 'package:material_ui/material_ui.dart'
    show Color, FontWeight, TextPainter, TextSpan, TextStyle;
import 'package:vfx_kit/vfx_kit.dart' as fx;

const _out = String.fromEnvironment('OUT', defaultValue: 'build/gun_moves');
const _who = String.fromEnvironment('WHO', defaultValue: 'woman');
const _types = String.fromEnvironment('TYPES');
const _gif = bool.fromEnvironment('GIF');
const _lineup = bool.fromEnvironment('LINEUP');
const _hits = bool.fromEnvironment('HITS');
const _hitMoves = String.fromEnvironment('HITMOVES');
const _shooter = String.fromEnvironment('SHOOTER');

/// Other parts on the guns, options and colourway with them:
/// `@soda:barrel.prongs+magazine.cartridge~shape=12`.
const _parts = String.fromEnvironment('PARTS');

WeaponDesign _gun(String id) {
  if (_parts.isEmpty) return WeaponDesign(id);
  final [colours, parts] = _parts.split(':');
  var d = WeaponDesign(id, colours.replaceFirst('@', ''));
  for (final one in parts.split('+')) {
    final [name, ...options] = one.split('~');
    final [slot, which] = name.split('.');
    final s = WeaponSlot.values.byName(slot);
    final part = weaponPartsOf(s).firstWhere((p) => p.id == which);
    d = d.withPart(part);
    for (final [option, value] in options.map((o) => o.split('='))) {
      d = d.withOption(s, part.option(option)!, double.parse(value));
    }
  }
  return d;
}

/// The first-person file, seen through its own camera (with GIF).
const _first = bool.fromEnvironment('FIRST');
const _yaw = String.fromEnvironment('YAW', defaultValue: '-0.9');

/// How much of the figure a sheet's pictures show (1: all of it).
const _near = String.fromEnvironment('NEAR', defaultValue: '1');
const _bg = 0xFF9A9CA2;

/// Two everyday bodies, a slim woman and a man, and two anime ones.
RealisticDesign _body(String who) => who == 'woman'
    ? RealisticDesign.dressed(sex: RealisticSex.female).copyWith(
        proportions: Proportions(
          legs: 1.03,
          shoulders: 0.96,
          height: 1.01,
          head: 1.15,
        ),
        tweaks: const BodyTweaks(
          torsoWidth: -0.1,
          torsoLength: 0.05,
          hips: -0.2,
          armWidth: -0.15,
          neckWidth: -0.15,
          belly: -0.2,
          bust: 0.4,
          hands: 0.15,
        ),
        shape: const RBodyShape(
          waist: -0.65,
          thighs: 0.1,
          calves: 0.1,
          abs: -0.4,
          tone: -0.3,
          shoulderHeight: 0.45,
        ),
      )
    : RealisticDesign.dressed(sex: RealisticSex.male).copyWith(
        proportions: Proportions(
          legs: 0.98,
          shoulders: 1.02,
          build: 1.05,
          height: 1.03,
          head: 1.1,
        ),
        tweaks: const BodyTweaks(
          torsoWidth: -0.2,
          torsoLength: -0.1,
          neckWidth: -0.1,
          feet: 0.2,
          hands: 0.2,
        ),
        shape: const RBodyShape(
          waist: -0.15,
          seat: -0.3,
          thighs: -0.2,
          calves: 0.1,
          abs: -0.5,
          tone: -0.2,
          shoulderHeight: 0.4,
        ),
      );

({Uint8List glb, double tall}) _person(String who, WeaponDesign gun) {
  if (_first) {
    final d = _body(who).withWeapon(WeaponCarry.rightHand, gun);
    return (
      glb: realisticFirstPersonJob((d.toJson(), 512))!,
      tall: d.spec.height,
    );
  }
  final ids = [
    for (final id in gunHolds.keys)
      if (gunPlays(id, gunInfo(gun))) id,
    if (_hits)
      for (final id in _hitIds)
        if (!gunHolds.containsKey(id)) id,
  ];
  final enemy = shooters.where((s) => s.id == who).firstOrNull?.design;
  if (enemy != null || who == 'woman' || who == 'man') {
    final d = enemy ?? _body(who).withWeapon(WeaponCarry.rightHand, gun);
    final rig = realisticRig(RealisticBody.build(d));
    final e = exportRealisticBody(
      d,
      picture: 512,
      faces: false,
      clips: [for (final id in ids) bakeRealisticClip(id, rig)],
    );
    return (glb: e.glb, tall: d.spec.height);
  }
  final d = (who == 'kid' ? boDesign : junoDesign).withWeapon(
    WeaponCarry.rightHand,
    gun,
  );
  final model = buildModelJob((d.toJson(), FacetLook.clean.index));
  final rig = facetRig(model, skinned: true, rightHand: rightHandGear(d));
  return (
    glb: exportFacetGlb(
      model,
      faces: false,
      clips: [
        for (final id in ids)
          bakeGlbClip(
            id,
            rig,
            sword: true,
            loadout: Loadout.sword,
            use: clipUse(id),
            handShapes: {'L': model.handL.name, 'R': model.handR.name},
          ),
      ],
    ),
    tall: d.toSpec().height,
  );
}

Iterable<Node> _all(Node n) sync* {
  yield n;
  for (final c in n.children) {
    yield* _all(c);
  }
}

Node? _named(Node root, String name) {
  for (final n in _all(root)) {
    if (n.name == name) return n;
  }
  return null;
}

/// Shows hand shape [shape] on [side], as a game does.
void _hand(Node root, String side, String shape) {
  for (final n in _all(root)) {
    if (n.name.startsWith('mesh_hand_${side}_')) {
      n.visible = n.name == 'mesh_hand_${side}_$shape';
    }
  }
  // (EXPORTS.md, Hands: a hand that was hidden takes the body's skin.)
  final from = _all(root)
      .firstWhere((n) => n.skin != null && !n.name.startsWith('mesh_hand_'))
      .skin;
  for (final n in _all(root)) {
    final old = n.skin;
    if (n.name != 'mesh_hand_${side}_$shape' || old == null) continue;
    if (identical(old.inverseBind, from!.inverseBind)) continue;
    final now = Skin(
      joints: from.joints,
      inverseBind: from.inverseBind,
      jointIndices: old.jointIndices,
      weights: old.weights,
      mesh: n.mesh!,
    );
    now.bindPositions.setAll(0, old.bindPositions);
    now.bindNormals.setAll(0, old.bindNormals);
    n.skin = now;
  }
}

double _at(List keys, double t) {
  double d(Object? n) => (n! as num).toDouble();
  if (t <= d((keys.first as List)[0])) return d((keys.first as List)[1]);
  for (var i = 1; i < keys.length; i++) {
    final a = keys[i - 1] as List, b = keys[i] as List;
    if (t < d(b[0])) {
      final f = (t - d(a[0])) / (d(b[0]) - d(a[0]));
      return d(a[1]) + (d(b[1]) - d(a[1])) * f;
    }
  }
  return d((keys.last as List)[1]);
}

/// A person with a gun in hand, loaded from the two files.
class _Shown {
  _Shown(this.model, this.gun, this.gunJson, this.clips, this.tall);
  final GltfModel model;
  final Node gun;
  final Map gunJson;
  final Map<String, Map> clips;
  final double tall;
  final rest = <String, Vector3>{};

  /// The item models a reload brings, by id.
  final loose = <String, Node>{};

  static Future<_Shown> load(String who, WeaponDesign d) async {
    final p = _person(who, d);
    final m = await loadGltfModel(p.glb, name: who);
    final json = glbJson(p.glb)!;
    final nodes = (json['nodes']! as List).cast<Map>();
    final k = nodes.firstWhere((n) => n['name'] == 'grip_R');
    final glb = exportGearGlb(d)!;
    final gun = (await loadGltfModel(glb, name: d.type)).node
      ..scale = Vector3.all(
        ((k['extras'] as Map)['gearScale'] as num).toDouble(),
      );
    _named(m.node, 'grip_R')!.add(gun);
    final shown = _Shown(
      m,
      gun,
      (glbJson(glb)!['extras']! as Map)['gun'] as Map,
      {
        for (final a in (json['animations']! as List).cast<Map>())
          a['name'] as String: a['extras'] as Map,
      },
      p.tall,
    );
    for (final e in shown.clips.values) {
      for (final one in ((e['gun'] as Map?)?['things'] as List?) ?? const []) {
        final id = (one as Map)['item'] as String?;
        if (id == null) continue;
        // (Two of the same at once: one more of it.)
        for (final key in [id, '$id 2']) {
          if (shown.loose.containsKey(key)) continue;
          final n = Node(name: 'loose $key', children: [await _case(id)])
            ..visible = false;
          shown.loose[key] = n;
          gun.add(n);
        }
      }
    }
    return shown;
  }

  /// Clip [id] at [t]; [from] and [mix]: that much of it over another
  /// clip's place, as a game blends from one to the next.
  void pose(String id, double t, {(String, double)? from, double mix = 1}) {
    final e = clips[id]!;
    if (from != null && mix < 1) {
      model.animations[from.$1]!.apply(from.$2);
      final was = {
        for (final n in _all(model.node))
          n: (n.position.clone(), n.rotation.clone()),
      };
      model.animations[id]!.apply(t);
      for (final MapEntry(key: n, value: (at, turn)) in was.entries) {
        final to = n.rotation;
        final sign =
            turn.x * to.x + turn.y * to.y + turn.z * to.z + turn.w * to.w < 0
            ? -mix
            : mix;
        double of(double a, double b) => a * (1 - mix) + b * sign;
        n
          ..position = at * (1 - mix) + n.position * mix
          ..rotation = (Quaternion(
            of(turn.x, to.x),
            of(turn.y, to.y),
            of(turn.z, to.z),
            of(turn.w, to.w),
          )..normalize());
      }
    } else {
      model.animations[id]!.apply(t);
    }
    final hands = {...e['hands'] as Map};
    for (final c in (e['handChanges'] as List? ?? const []).cast<Map>()) {
      if (_d(c['at']) <= t + 1e-6) hands[c['hand']] = c['shape'];
    }
    for (final s in ['L', 'R']) {
      _hand(model.node, s, hands[s] as String);
    }
    final parts = ((e['gun'] as Map?)?['parts'] as Map?) ?? const {};
    for (final m in (gunJson['parts'] as Map).entries) {
      final n = _named(gun, m.key as String);
      if (n == null) continue;
      n.visible = true;
      final at = rest[m.key as String] ??= n.position.clone();
      final how = m.value as Map;
      final k = parts[m.key] == null ? 0.0 : _at(parts[m.key] as List, t);
      final a = [for (final v in how['axis'] as List) (v as num).toDouble()];
      final axis = Vector3(a[0], a[1], a[2]);
      if (how['move'] == 'turn') {
        n.rotation = Quaternion.axisAngle(
          axis,
          k * (how['degrees'] as num) * math.pi / 180,
        );
        n.position = at.clone();
      } else {
        n.position = at + axis * (k * (how['metres'] as num)).toDouble();
      }
    }
    // What is loose in a reload: on its own path, or put away.
    for (final n in loose.values) {
      n.visible = false;
    }
    final used = <String>{};
    for (final one
        in (((e['gun'] as Map?)?['things'] as List?) ?? const []).cast<Map>()) {
      final n = one['node'] != null
          ? _named(gun, one['node'] as String)!
          : loose[used.add(one['item'] as String)
                ? one['item']
                : '${one['item']} 2']!;
      final keys = (one['keys'] as List).cast<List>();
      final seen = (one['show'] as List).cast<List>().any(
        (s) => t >= _d(s[0]) - 1e-6 && t <= _d(s[1]) + 1e-6,
      );
      n.visible = seen;
      if (!seen) continue;
      var i = keys.lastIndexWhere((k) => _d(k[0]) <= t + 1e-6);
      if (i < 0) i = 0;
      final a = keys[i], b = keys[math.min(i + 1, keys.length - 1)];
      final gap = _d(b[0]) - _d(a[0]);
      final f = gap <= 0 ? 0.0 : ((t - _d(a[0])) / gap).clamp(0.0, 1.0);
      double at(int c) => _d(a[c]) * (1 - f) + _d(b[c]) * f;
      n
        ..position = Vector3(at(1), at(2), at(3))
        ..rotation = (Quaternion(at(4), at(5), at(6), at(7))..normalize());
    }
    updateSkins(model.node);
  }

  Future<ui.Image> draw(
    GpuRenderer r,
    double yaw, {
    required int w,
    required int h,
    double span = 0,
    double? y,
  }) async {
    const fov = 22.0;
    final cam = Camera(yaw: yaw, pitch: -0.08, fov: fov, near: 0.02);
    final s = span == 0 ? tall * 1.1 : span;
    cam.position =
        Vector3(0, y ?? tall / 2, 0.12) -
        cam.forward * (s / 2 / math.tan(fov / 2 * math.pi / 180));
    final scene = Scene(sky: _bg, fogNear: 50, fogFar: 90)
      ..root.add(model.node);
    final img = await r.renderImage(
      scene,
      cam,
      FacetLook.clean.render.copyWith(fog: false),
      width: w,
      height: h,
    );
    scene.root.children.remove(model.node);
    r.clearCache();
    return img;
  }
}

/// Only the moves that start so (`gunReload`), between two aims.
const _only = String.fromEnvironment('MOVES');

final _flips = <String, List<ui.Image>>{};

/// The pictures of an effect, as its exported sheet has them.
Future<List<ui.Image>> _flip(fx.VfxEffect e) async {
  final had = _flips[e.name];
  if (had != null) return had;
  final out = <ui.Image>[];
  for (final f in fx.renderFrames(e, size: fx.drawnFrameSize(e), room: true)) {
    final b = await ui.ImmutableBuffer.fromUint8List(
      Uint8List.fromList(fx.encodePng(f)),
    );
    final d = await ui.ImageDescriptor.encoded(b);
    out.add((await (await d.instantiateCodec()).getNextFrame()).image);
  }
  return _flips[e.name] = out;
}

/// The exported model of the empty case [id].
Future<Node> _case(String id) async {
  final kind = items.plainKinds.firstWhere((k) => k.id == id);
  final d = items.ItemKit.repair(
    items.GameItemDesign(
      name: kind.label,
      family: kind.family,
      parts: {
        '${kind.family}Kind': id,
        '${kind.family}Way': '$id.${kind.ways.first.id}',
      },
    ),
  );
  final glb = items.exportItemGlb(items.buildItemModel(d));
  return (await loadGltfModel(glb, name: id)).node;
}

Vector3 _v(Object? l) {
  final v = [for (final x in l! as List) (x as num).toDouble()];
  return Vector3(v[0], v[1], v[2]);
}

double _d(Object? n) => (n! as num).toDouble();

/// The frames of [p] with the gun up, fired and found empty: the flash,
/// smoke and cases where the clip's own events say.
Future<void> _film(GpuRenderer r, _Shown p, String name, double yaw) async {
  const fps = 25;
  final whole = _shooter.isNotEmpty;
  final w = 560, h = whole ? 560 : 400;
  final auto = (p.gunJson['shot'] as Map)['auto'] == true;
  // (A rocket tube holds one; two barrels are fired twice and loaded once.)
  final two = (p.gunJson['reload'] as Map)['rounds'] == 2;
  final times = (p.gunJson['shot'] as Map)['leaves'] != null
      ? 1
      : (two ? 2 : 3);
  final play =
      [
        if (_shooter.isNotEmpty) ...[
          ('gunReady', 1.0),
          ('gunAim', 0.8),
          for (var i = 0; i < times; i++)
            auto ? ('gunFireHold', 0.4) : ('gunFire', 0.8),
          ('gunAim', 0.4),
          ('gunReady', 0.8),
        ] else if (_first) ...[
          ('fpIdle', 0.8),
          for (var i = 0; i < times; i++)
            auto ? ('fpFireHold', 0.4) : ('fpFire', 0.8),
          ('fpIdle', 0.2),
          ('fpAim', 0.5),
          for (var i = 0; i < 2; i++)
            auto ? ('fpAimFireHold', 0.4) : ('fpAimFire', 0.8),
          ('fpEmpty', 1.12),
          ('fpReload', 2.2),
          ('fpReloadCylinder', 2.52),
          ('fpReloadStart', 0.52),
          for (var i = 0; i < (two ? 1 : times); i++) ('fpReloadShell', 0.76),
          ('fpReloadEnd', 0.92),
          ('fpIdle', 0.4),
        ] else ...[
          ('gunReady', 0.7),
          ('gunAim', 0.4),
          for (var i = 0; i < times; i++)
            auto ? ('gunFireHold', 0.4) : ('gunFire', 0.8),
          ('gunEmpty', 1.12),
          ('gunReload', 2.2),
          ('gunReloadCylinder', 2.52),
          ('gunReloadStart', 0.52),
          for (var i = 0; i < (two ? 1 : times); i++) ('gunReloadShell', 0.76),
          ('gunReloadEnd', 0.92),
          if (_only.isNotEmpty) ('gunAim', 0.4),
        ],
      ]..removeWhere(
        (c) =>
            !p.clips.containsKey(c.$1) ||
            (_only.isNotEmpty && c.$1 != 'gunAim' && !c.$1.startsWith(_only)),
      );
  final library = {for (final e in fx.vfxLibrary) e.name: e};
  final shot = p.gunJson['shot'] as Map;
  final casing = shot['casing'] as Map?;
  final shell = casing == null ? null : await _case(casing['item'] as String);
  final flash = shot['flash'] as Map;
  final pick = (flash['pick'] as List).cast<String>();
  final muzzle = _named(p.gun, 'muzzle')!;
  final eject = _named(p.gun, 'eject');
  final span = p.tall * (whole ? 1.12 : 0.62) * double.parse(_near);
  final fov = _first ? 60.0 : 22.0;
  final cam = Camera(
    yaw: _first ? 0 : yaw,
    pitch: _first ? 0 : -0.06,
    fov: fov,
    near: 0.02,
  );
  final target = Vector3(0, p.tall * (whole ? 0.52 : 0.76), p.tall * 0.2);
  final tan = math.tan(fov / 2 * math.pi / 180);
  if (_first) {
    if (cam.forward.z < 0) cam.yaw = math.pi;
    cam.position = _named(p.model.node, 'eye')!.position.clone();
  } else {
    cam.position = target - cam.forward * (span / 2 / tan);
  }
  final right = cam.forward.cross(Vector3(0, 1, 0)).normalized();
  final up = right.cross(cam.forward).normalized();
  // Where a point is in the picture, and how many pixels a metre is there.
  (double, double, double) seen(Vector3 v) {
    final d = v - cam.position;
    final ppm = h / 2 / tan / d.dot(cam.forward);
    return (w / 2 + d.dot(right) * ppm, h / 2 - d.dot(up) * ppm, ppm);
  }

  final shots = <(double, Vector3, Vector3)>[];
  final cases = <(double, Vector3, Vector3)>[];
  final drops = <(double, Vector3, Quaternion, Node, double)>[];
  var f = 0, base = 0.0;
  for (final (c, (id, long)) in play.indexed) {
    final events = (p.clips[id]!['events'] as List? ?? const []).cast<Map>();
    final done = <int>{};
    for (var k = 0; k < (long * fps).round(); k++) {
      final t = k / fps, now = base + t;
      final last = c > 0 ? play[c - 1] : null;
      final blend =
          last != null && (last.$1 == 'gunReady') != (id == 'gunReady');
      final m = (t / 0.3).clamp(0.0, 1.0);
      p.pose(
        id,
        t,
        from: blend ? last : null,
        mix: _shooter.isEmpty ? 1 : m * m * (3 - 2 * m),
      );
      final at = <Node, Matrix4>{};
      p.model.node.visit(Matrix4.identity(), (n, m) => at[n] = m.clone());
      final held = at[p.gun]!;
      Vector3 way(Vector3 v) => held.getRotation().transformed(v);
      for (final (i, e) in events.indexed) {
        if (_d(e['t']) > t + 0.5 / fps || !done.add(i)) continue;
        if (e['event'] == 'shot') {
          shots.add((
            now,
            at[muzzle]!.getTranslation(),
            way(_v(p.gunJson['aim'])),
          ));
        } else if (e['event'] == 'casing' && eject != null) {
          cases.add((
            now,
            at[eject]!.getTranslation(),
            way(_v(casing!['velocity'])),
          ));
        } else if (e['drop'] case final String what) {
          // (What drops: a copy, let go where it was.)
          final own = _named(p.gun, what);
          final from = own != null
              ? at[own]!
              : e['event'] == 'casesOut'
              ? at[_named(p.gun, e['from'] as String)!]!
              : at[p.loose[what]!]!;
          final count = (e['count'] as int?) ?? 1;
          for (var n = 0; n < count; n++) {
            final a = n * math.pi / 3;
            drops.add((
              now,
              from.getTranslation() +
                  (count == 1
                      ? Vector3.zero()
                      : way(Vector3(math.cos(a), 0, math.sin(a))) * 0.015),
              Quaternion.fromRotation(from.getRotation())..normalize(),
              own == null
                  ? await _case(what)
                  : Node(mesh: own.mesh, children: [...own.children]),
              p.gun.scale.x,
            ));
          }
        }
      }
      final scene = Scene(sky: _bg, fogNear: 50, fogFar: 90)
        ..root.add(p.model.node);
      for (final (s, from, v) in cases) {
        final a = now - s;
        if (a > 0.7) continue;
        scene.root.add(
          Node(
            position:
                from +
                v * a -
                Vector3(0, _d(casing!['gravity']) / 2 * a * a, 0),
            rotation: Quaternion.axisAngle(
              Vector3(0.3, 0.2, 1).normalized(),
              a * _d(casing['turnsPerSecond']) * 2 * math.pi,
            ),
            children: [shell!],
          ),
        );
      }
      for (final (i, (s, from, turn, made, k)) in drops.indexed) {
        final a = now - s;
        if (a > 0.6) continue;
        scene.root.add(
          Node(
            position:
                from + Vector3((i % 3 - 1) * 0.12 * a, -4.9 * a * a, 0.05 * a),
            rotation:
                Quaternion.axisAngle(Vector3(1, 0, 0), a * (3 + i % 4)) * turn,
            scale: Vector3.all(k),
            children: [made],
          ),
        );
      }
      // The effects: over the picture from outside; in the first-person view
      // stood in the scene at the muzzle, facing the eye, so the gun and
      // the hands hide what is behind them, as in a game.
      ui.Canvas? canvas;
      Future<void> effects() async {
        for (final (i, (s, from, aim)) in shots.indexed) {
          Future<void> put(
            String name,
            double scale,
            Vector3 at,
            Vector3 a,
          ) async {
            final e = library[name]!;
            final n = ((now - s) * e.fps).floor();
            if (n >= e.frames) return;
            final im = (await _flip(e))[n];
            if (_first) {
              final turn = name == flash['behind'] ? i * 2.4 : -math.pi / 2;
              final side = e.frameMetres * scale;
              final x = right * math.cos(turn) - up * math.sin(turn);
              final y = right * -math.sin(turn) - up * math.cos(turn);
              final b = MeshBuilder();
              for (final (u, v) in const [(0, 0), (1, 0), (1, 1), (0, 1)]) {
                final p =
                    at +
                    x * ((u - e.framePivotX) * side) +
                    y * ((v - e.framePivotY) * side);
                final n = cam.forward;
                b.vertex(p.x, p.y, p.z, -n.x, -n.y, -n.z, u * 1.0, v * 1.0);
              }
              b
                ..triangle(0, 1, 2)
                ..triangle(0, 2, 3);
              scene.root.add(
                Node(
                  mesh: b.build(),
                  material: Surface(
                    texture: im,
                    lit: false,
                    doubleSided: true,
                    fogged: false,
                    crisp: true,
                  ),
                ),
              );
              return;
            }
            final (x, y, ppm) = seen(at);
            final side = e.frameMetres * ppm * scale;
            canvas!
              ..save()
              ..translate(x, y)
              ..rotate(-math.atan2(a.dot(up), a.dot(right)))
              ..drawImageRect(
                im,
                ui.Rect.fromLTWH(0, 0, im.width * 1.0, im.height * 1.0),
                ui.Rect.fromLTWH(
                  -e.framePivotX * side,
                  -e.framePivotY * side,
                  side,
                  side,
                ),
                ui.Paint(),
              )
              ..restore();
          }

          if (shot['smoke'] case final Map m) {
            await put(m['shot'] as String, 0.6, from, aim);
          }
          // (The flash goes with the muzzle.)
          await put(
            _first
                ? flash['behind'] as String
                : pick[(i * 5 + 2) % pick.length],
            _d(flash['scale']),
            at[muzzle]!.getTranslation(),
            way(_v(p.gunJson['aim'])),
          );
        }
      }

      if (_first) await effects();
      final img = await r.renderImage(
        scene,
        cam,
        FacetLook.clean.render.copyWith(fog: false),
        width: w,
        height: h,
      );
      scene.root.children.clear();
      final rec = ui.PictureRecorder();
      canvas = ui.Canvas(rec)..drawImage(img, ui.Offset.zero, ui.Paint());
      if (!_first) await effects();
      final out = await rec.endRecording().toImage(w, h);
      final png = await out.toByteData(format: ui.ImageByteFormat.png);
      File('$_out/${name}_${'${f++}'.padLeft(3, '0')}.png')
          .writeAsBytesSync(png!.buffer.asUint8List());
      r.clearCache();
    }
    base += long;
  }
}

Future<void> _font() async {
  final font = File('/usr/share/fonts/opentype/inter/Inter-Bold.otf');
  if (font.existsSync()) {
    final l = FontLoader('Inter')
      ..addFont(Future.value(ByteData.sublistView(font.readAsBytesSync())));
    await l.load();
  }
}

/// Being hit and falling: what [_hits] draws.
final _hitIds = _hitMoves.isNotEmpty
    ? _hitMoves.split(',')
    : [
        for (final e in gameClips.entries)
          if (const {
                'damage',
                'knockback',
                'down',
                'fall',
              }.contains(e.value.group) &&
              e.key != 'skyDive')
            e.key,
      ];

/// [s] in each of [_hitIds], from left to right in time.
Future<void> _hitSheet(GpuRenderer r, Shooter s) async {
  await _font();
  const w = 260, h = 200, cols = 8;
  final p = await _Shown.load(s.id, s.design.rightHand!);
  final rec = ui.PictureRecorder();
  final canvas = ui.Canvas(rec)
    ..drawColor(const ui.Color(_bg), ui.BlendMode.src);
  for (final (row, id) in _hitIds.indexed) {
    final g = p.clips[id]!['gun'] as Map?;
    if (g != null && g['fits'] != true) {
      // ignore: avoid_print
      print('${s.id} $id: ${g['why']}');
    }
    final long = p.model.animations[id]!.duration;
    for (var c = 0; c < cols; c++) {
      p.pose(id, long * c / (cols - 1));
      canvas.drawImage(
        await p.draw(r, double.parse(_yaw), w: w, h: h, span: 2.1, y: 0.85),
        ui.Offset(c * w * 1.0, row * h * 1.0),
        ui.Paint(),
      );
    }
    (TextPainter(
      text: TextSpan(
        text: id,
        style: const TextStyle(
          fontFamily: 'Inter',
          color: Color(0xFF202028),
          fontSize: 14,
        ),
      ),
      textDirection: ui.TextDirection.ltr,
    )..layout()).paint(canvas, ui.Offset(4, row * h + 2));
  }
  final out = await rec.endRecording().toImage(cols * w, _hitIds.length * h);
  final png = await out.toByteData(format: ui.ImageByteFormat.png);
  File('$_out/hits_${s.id}.png').writeAsBytesSync(png!.buffer.asUint8List());
}

/// The enemies side by side, numbered: standing ready, and aiming.
Future<void> _sheet(GpuRenderer r) async {
  await _font();
  const w = 520, h = 640, foot = 44;
  final rec = ui.PictureRecorder();
  final canvas = ui.Canvas(rec)
    ..drawColor(const ui.Color(_bg), ui.BlendMode.src);
  for (final (i, s) in shooters.indexed) {
    final p = await _Shown.load(s.id, s.design.rightHand!);
    for (final e in p.clips.entries) {
      final g = e.value['gun'] as Map?;
      if (g != null && g['fits'] != true) {
        // ignore: avoid_print
        print('${s.id} ${e.key}: ${g['why']}');
      }
    }
    for (final (row, (id, yaw)) in const [
      ('gunReady', 0.35),
      ('gunAim', -0.75),
    ].indexed) {
      p.pose(id, 0);
      canvas.drawImage(
        // (One size for all, so the big ones are big.)
        await p.draw(r, yaw, w: w, h: h, span: 2.12, y: 0.96),
        ui.Offset(i * w * 1.0, row * h * 1.0),
        ui.Paint(),
      );
    }
    final text = TextPainter(
      text: TextSpan(
        text: '${i + 1}  ${s.label}',
        style: const TextStyle(
          fontFamily: 'Inter',
          fontSize: 28,
          fontWeight: FontWeight.bold,
          color: Color(0xFF1C1F24),
        ),
      ),
      textDirection: ui.TextDirection.ltr,
    )..layout();
    text.paint(canvas, ui.Offset((i + 0.5) * w - text.width / 2, h * 2 + 4));
  }
  final img = await rec.endRecording().toImage(
    w * shooters.length,
    h * 2 + foot,
  );
  final png = await img.toByteData(format: ui.ImageByteFormat.png);
  File('$_out/lineup.png').writeAsBytesSync(png!.buffer.asUint8List());
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('the gun moves', () async {
    expect(await GpuRenderer.prepare(), isTrue);
    final r = GpuRenderer();
    Directory(_out).createSync(recursive: true);
    final yaw = double.parse(_yaw), near = double.parse(_near);
    if (_lineup) return _sheet(r);
    if (_hits) {
      for (final s in shooters) {
        if (_shooter.isEmpty || s.id == _shooter) await _hitSheet(r, s);
      }
      return;
    }
    if (_shooter.isNotEmpty) {
      final s = shooters.firstWhere((s) => s.id == _shooter);
      final p = await _Shown.load(s.id, s.design.rightHand!);
      return _film(r, p, s.id, yaw);
    }
    final types = [
      for (final t in weaponTypesOf(WeaponKind.gun))
        if (_types.isEmpty || _types.split(',').contains(t.id)) t.id,
    ];
    for (final who in _who.split(',')) {
      const w = 250, h = 330;
      const cells = [
        ('gunReady', 0.6), ('gunAim', 0.0), ('gunFire', 0.13), //
        ('gunFire', 0.5), ('gunEmpty', 0.65), ('gunAim', 0.0),
      ];
      final rec = ui.PictureRecorder();
      final canvas = ui.Canvas(rec)
        ..drawColor(const ui.Color(_bg), ui.BlendMode.src);
      for (final (row, type) in types.indexed) {
        final p = await _Shown.load(who, _gun(type));
        for (final id
            in _first
                ? p.clips.keys
                : ['gunReady', 'gunAim', 'gunFire', 'gunEmpty']) {
          // (Thrown and put down: no gun in them.)
          final g = p.clips[id]!['gun'] as Map?;
          if (g != null && g['fits'] != true) {
            // ignore: avoid_print
            print('$who $type $id: ${g['why']}');
          }
        }
        if (_gif) {
          await _film(r, p, '${who}_$type', yaw);
          continue;
        }
        for (final (x, (id, t)) in cells.indexed) {
          p.pose(id, t);
          final front = x == cells.length - 1;
          canvas.drawImage(
            await p.draw(
              r,
              front ? 0.25 : yaw,
              w: w,
              h: h,
              span: near < 1 ? p.tall * near : 0,
              y: near < 1 ? p.tall * 0.78 : null,
            ),
            ui.Offset(x * w * 1.0, row * h * 1.0),
            ui.Paint(),
          );
        }
      }
      if (_gif) continue;
      final img = await rec.endRecording().toImage(
        w * cells.length,
        h * types.length,
      );
      final png = await img.toByteData(format: ui.ImageByteFormat.png);
      File('$_out/$who.png').writeAsBytesSync(png!.buffer.asUint8List());
    }
  }, timeout: const Timeout(Duration(minutes: 10)));
}
