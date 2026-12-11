// Guard junction sheets: where a sword's guard meets its grip (and the
// guard's jewel), close up, at eight tumbling angles (turned round,
// tipped from well above to well below, rolled to either side), in each
// look. One sheet per weapon: every sword, a few random mixes of parts
// (the same each run), and the giant fork's and spoon's second spots
// (the fork's throat, the spoon's heel), and every shield with a jewel
// (at the jewel: from behind too). Pitch in the labels: + from
// above.
//
//   cd apps/character_creator && flutter test tool/guard_junction_sheet_test.dart --dart-define=OUT=C:/some/dir
//
// Options (all --dart-define=...):
//   OUT=dir             where the sheets go (default guard_junction)
//   LOOKS=ps1,clean     FacetLook names (the default)
//   ONLY=katana,longSword   just these designs (ids or mix1..mix3)
//   SPAN=110            how much is in view, in mm
//   SET=leftovers       the guards and shields of the leftovers pass
//                       instead (baskets, lug cross, ball ends, knuckle
//                       bow on a wide blade, a pavise's jewel, legion
//                       and tourney whole, a small studded shield),
//                       or SET=odds: the weapon odds pass's (the swept
//                       hilt on the fork, shield backs' straps and
//                       battens, studded and riveted shields whole)
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:character_kit/facet.dart';
import 'package:engine3d/engine3d.dart';
import 'package:flutter/painting.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

const _outPath = String.fromEnvironment('OUT', defaultValue: 'guard_junction');
const _looks = String.fromEnvironment('LOOKS', defaultValue: 'ps1,clean');
const _only = String.fromEnvironment('ONLY');
const _span = int.fromEnvironment('SPAN', defaultValue: 110) / 1000;
const _set = String.fromEnvironment('SET');

/// The leftovers pass's weapons: guards at the guard, a jewelled pavise
/// at its jewel, whole shields (-4) for their rims and backs.
List<(String, WeaponDesign, double)> _leftovers() {
  WeaponDesign sw(String t, Map<String, String> p, [Map<String, double>? o]) =>
      WeaponDesign(t, '', '', p, o ?? const {}).normalized;
  return [
    ('basketBlade', const WeaponDesign('basketBlade'), 0.035),
    ('basket-leaf', sw('shortSword', {'guard': 'basket'}), 0.035),
    ('lugCross-long', sw('longSword', {'guard': 'lugCross'}), _guardAt),
    (
      'lugCross-wide',
      sw('longSword', {'guard': 'lugCross'}, {'blade.width': 1.8}),
      _guardAt,
    ),
    ('sweptHilt', sw('longSword', {'guard': 'sweptHilt'}), _guardAt),
    ('shellBow', sw('longSword', {'guard': 'shellBow'}), 0.04),
    (
      'knuckleBow-wide',
      sw('knuckleCleaver', {}, {'blade.width': 1.8}),
      0.05,
    ),
    (
      'knuckleBow-paddle',
      sw('shortSword', {'blade': 'paddle', 'guard': 'knuckleBow'}),
      0.05,
    ),
    ('pavise-jewel', sw('pavise', {'boss': 'jewel'}), -3),
    ('legion', sw('roundShield', {'shape': 'legion'}), -4),
    ('tourney', const WeaponDesign('tourneyShield'), -4),
    ('pavise-small', sw('pavise', {}, {'shape.size': 0.6}), -4),
  ];
}

/// The weapon odds pass's: the swept hilt on the fork at its guard,
/// shields whole (-4) for their backs' straps and battens and their
/// studs, bars, spokes and scrolls.
List<(String, WeaponDesign, double)> _odds() {
  WeaponDesign sh(Map<String, String> p) =>
      WeaponDesign('roundShield', '', '', p).normalized;
  final all = weaponPartsOf(WeaponSlot.extras).map((e) => e.id).join(',');
  return [
    (
      'fork-sweptHilt',
      const WeaponDesign('shortSword', '', '', {
        'blade': 'fork',
        'guard': 'sweptHilt',
        'grip': 'plain',
        'pommel': 'brazilNut',
      }).normalized,
      _guardAt,
    ),
    ('tourney', const WeaponDesign('tourneyShield'), -4),
    (
      'tourney-battens',
      const WeaponDesign('tourneyShield', '', '', {}, {
        'shape.back': 1,
      }).normalized,
      -4,
    ),
    ('round-spokes', sh({'rim': 'studded', 'extras': 'spokes'}), -4),
    ('round-bars', sh({'rim': 'studded', 'extras': 'bars'}), -4),
    ('round-scrolled', sh({'rim': 'scrolled', 'extras': 'sideStraps'}), -4),
    ('round-all', sh({'rim': 'studded', 'extras': all}), -4),
  ];
}

/// Every sword design (the named ones first, as the owner listed them).
List<(String, WeaponDesign, double)> _designs() {
  const first = [
    'shortSword',
    'longSword',
    'twinFang',
    'knuckleCleaver',
    'katana',
  ];
  final ids = [
    ...first,
    for (final t in weaponTypesOf(WeaponKind.sword))
      if (!first.contains(t.id)) t.id,
  ];
  return [
    for (final id in ids) (id, WeaponDesign(id), _guardAt),
    ..._mixes(),
    // The utensils' second spots: the fork's throat (its jewel and where
    // the tines leave it), the spoon's heel (the jewel on its back).
    ('giantFork-throat', const WeaponDesign('giantFork'), -1),
    ('giantSpoon-heel', const WeaponDesign('giantSpoon'), -2),
    // Every shield with a jewel on it (a jewel boss, eyes), at the jewel.
    for (final t in weaponTypesOf(WeaponKind.shield))
      if (buildWeaponModel(WeaponDesign(t.id))!.pieces
          .any((p) => p.kind == 'jewel'))
        ('${t.id}-jewel', WeaponDesign(t.id), -3),
  ];
}

const _guardAt = 0.066;

/// Three mixes of parts, picked at random (the same every run).
List<(String, WeaponDesign, double)> _mixes() {
  final rnd = math.Random(20261207);
  WeaponPart pick(WeaponSlot s) {
    final l = weaponPartsOf(s);
    return l[rnd.nextInt(l.length)];
  }

  return [
    for (var i = 1; i <= 3; i++)
      () {
        final parts = {
          for (final s in [
            WeaponSlot.blade,
            WeaponSlot.guard,
            WeaponSlot.grip,
            WeaponSlot.pommel,
          ])
            s.name: pick(s).id,
        };
        return (
          'mix$i',
          WeaponDesign('shortSword', '', '', parts).normalized,
          _guardAt,
        );
      }(),
  ];
}

/// Where to look on the weapon for [focus]: a sword's guard (its z), a
/// utensil's second spot (-1, -2: its blade's jewel) or a shield's
/// jewel (-3: its boss's, else the first).
Vector3 _focus(WeaponModel m, double focus) {
  if (focus >= 0) return Vector3(0, 0, focus);
  if (focus == -4) {
    final pos = m.mesh.positions;
    final lo = Vector3.all(double.infinity);
    final hi = Vector3.all(-double.infinity);
    for (var i = 0; i + 2 < pos.length; i += 3) {
      final q = Vector3(pos[i], pos[i + 1], pos[i + 2]);
      Vector3.min(lo, q, lo);
      Vector3.max(hi, q, hi);
    }
    return (lo + hi)..scale(0.5);
  }
  final pos = m.mesh.positions, idx = m.mesh.indices;
  final lo = Vector3.all(double.infinity), hi = Vector3.all(-double.infinity);
  final shield = focus == -3;
  final boss = m.pieces.any(
    (p) => p.kind == 'jewel' && p.slot == WeaponSlot.boss,
  );
  int? first;
  for (var t = 0; t < m.triangleCount; t++) {
    final pi = m.trianglePieces[t];
    final p = m.pieces[pi];
    if (p.kind != 'jewel') continue;
    if (!shield && p.slot != WeaponSlot.blade) continue;
    if (shield && boss && p.slot != WeaponSlot.boss) continue;
    first ??= pi;
    if (shield && pi != first) continue;
    for (var k = 0; k < 3; k++) {
      final v = idx[t * 3 + k] * 3;
      final q = Vector3(pos[v], pos[v + 1], pos[v + 2]);
      Vector3.min(lo, q, lo);
      Vector3.max(hi, q, hi);
    }
  }
  if (!lo.x.isFinite) return Vector3(0, 0, 0.3);
  final c = (lo + hi)..scale(0.5);
  // (The fork: its throat jewel, a little up toward the tines.)
  if (focus == -1) c.z += 0.03;
  return c;
}

/// The eight views, tumbling as a held sword does: (yaw, pitch, roll),
/// uneven turns round, from well above to well below, the sword rolled
/// over to either side.
const _views = [
  (0.35, -0.85, 0.0),
  (1.9, 0.7, 0.45),
  (3.5, -0.25, -0.6),
  (5.05, 1.05, 0.2),
  (1.15, 0.15, 0.9),
  (2.7, -1.15, -0.35),
  (4.3, 0.45, -0.95),
  (5.85, -0.55, 0.7),
];

int _deg(double a) => (a * 180 / math.pi).round();

const _cell = 300, _gap = 4, _lab = 22, _head = 40, _perRow = 4;

TextPainter _text(String s, double size) => TextPainter(
  text: TextSpan(
    text: s,
    style: TextStyle(
      fontFamily: 'Inter',
      fontSize: size,
      color: const Color(0xFFF2F2F4),
    ),
  ),
  textDirection: TextDirection.ltr,
)..layout(maxWidth: 1400);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('guard junction sheets', () async {
    final l = FontLoader('Inter');
    for (final path in const [
      '/usr/share/fonts/opentype/inter/Inter-Regular.otf',
      'C:/Windows/Fonts/segoeui.ttf',
      'C:/Windows/Fonts/arial.ttf',
    ]) {
      final f = File(path);
      if (!f.existsSync()) continue;
      l.addFont(Future.value(ByteData.sublistView(f.readAsBytesSync())));
      break;
    }
    await l.load();
    final dir = Directory(_outPath)..createSync(recursive: true);
    final looks = [for (final n in _looks.split(',')) FacetLook.named(n)];
    final designs = switch (_set) {
      'leftovers' => _leftovers(),
      'odds' => _odds(),
      _ => _designs(),
    };
    final r = Renderer();
    for (final (id, d, focus) in designs) {
      if (_only.isNotEmpty && !_only.split(',').contains(id)) continue;
      final model = buildWeaponModel(d)!;
      final rows = looks.length * (_views.length / _perRow).ceil();
      const width = _perRow * (_cell + _gap) + _gap;
      final height = _head + rows * (_cell + _lab + _gap) + _gap;
      final rec = ui.PictureRecorder();
      final canvas = ui.Canvas(rec)
        ..drawRect(
          ui.Rect.fromLTWH(0, 0, width.toDouble(), height.toDouble()),
          ui.Paint()..color = const ui.Color(0xFF1C1F24),
        );
      final parts = [
        for (final s in weaponSlotsOf(model.type.kind))
          if (s != WeaponSlot.extras) '${s.name} ${d.partAt(s)?.id}',
        if (d.extras.isNotEmpty)
          'extras ${d.extras.map((e) => e.id).join('+')}',
      ].join(', ');
      _text(
        '$id: ${d.label} ($parts)',
        18,
      ).paint(canvas, const ui.Offset(8, 10));
      final keep = <ui.Image>[];
      var cell = 0;
      for (final look in looks) {
        final o = look.render.copyWith(fog: false);
        for (final (yaw, pitch, roll) in _views) {
          final w = await instantiateWeapon(model);
          // (A sword stands blade up; a shield faces the camera at yaw 0.)
          w.node.rotation =
              Quaternion.axisAngle(Vector3(0, 0, 1), roll) *
              (model.type.kind == WeaponKind.sword
                  ? Quaternion.axisAngle(Vector3(1, 0, 0), -math.pi / 2)
                  : Quaternion.axisAngle(Vector3(0, 1, 0), math.pi / 2));
          final scene = Scene(sky: 0xFF3A3F47, fogNear: 50, fogFar: 90)
            ..root.add(w.node);
          // (The blade goes up the screen, rolled: the camera looks at
          // the spot wherever the roll puts it.)
          // (The node turns a point the other way from rotated().)
          final at = w.node.rotation.conjugated().rotated(_focus(model, focus));
          const fov = 26.0;
          final cam = Camera(yaw: yaw, pitch: pitch, fov: fov, near: 0.01);
          // (A utensil's second spot is a broad throat or bowl.)
          final span = focus == -4
              ? 0.72
              : focus >= 0 && _set.isNotEmpty
              ? 0.19
              : focus < 0
              ? _span * 2.2
              : _span;
          final dist = span / 2 / math.tan(fov / 2 * math.pi / 180);
          cam.position = at - cam.forward * dist;
          final x = _gap + (cell % _perRow) * (_cell + _gap);
          final y = _head + (cell ~/ _perRow) * (_cell + _lab + _gap);
          final pr = ui.PictureRecorder();
          r.paint(
            ui.Canvas(pr),
            const ui.Size(_cell * 2.0, _cell * 2.0),
            scene,
            cam,
            o,
          );
          final pic = pr.endRecording();
          final img = await pic.toImage(_cell * 2, _cell * 2);
          pic.dispose();
          keep.add(img);
          canvas.drawImageRect(
            img,
            const ui.Rect.fromLTWH(0, 0, _cell * 2.0, _cell * 2.0),
            ui.Rect.fromLTWH(x + 0.0, y + 0.0, _cell + 0.0, _cell + 0.0),
            ui.Paint()..filterQuality = ui.FilterQuality.medium,
          );
          _text(
            '${look.label}  yaw ${_deg(yaw)}°  pitch ${_deg(-pitch)}°  '
            'roll ${_deg(roll)}°',
            13,
          ).paint(canvas, ui.Offset(x + 4.0, y + _cell + 3.0));
          r.clearCache();
          w.dispose();
          cell++;
        }
      }
      final pic = rec.endRecording();
      final sheet = await pic.toImage(width, height);
      final png = await sheet.toByteData(format: ui.ImageByteFormat.png);
      File('${dir.path}/$id.png').writeAsBytesSync(png!.buffer.asUint8List());
      for (final i in keep) {
        i.dispose();
      }
      sheet.dispose();
      pic.dispose();
      // ignore: avoid_print
      print('$id -> ${dir.path}/$id.png');
    }
  }, timeout: const Timeout(Duration(minutes: 30)));
}
