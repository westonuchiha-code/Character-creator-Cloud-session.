// Approval sheets for stone on a monster: each of WHO (ready-made names)
// large in its frame, never running off it.
//   stills.png      front corner, side, back from above, and two close-ups
//   film/f_<n>.png  WHO playing MOVES side by side, 15 pictures a second
//
//   flutter test --enable-impeller --enable-flutter-gpu \
//     tool/rock_sheet_test.dart --dart-define=OUT=/some/dir \
//     --dart-define=TYPE=scorpionCrab --dart-define=WHO='Geode Crab' \
//     --dart-define=MODE=stills,film --dart-define=MOVES=idle,attack,ko
//   joints.png      MODE=joints: each of JOINTS close up, one above the other
//                   standing and as far as MOVES ever bend it
//   eyes.png        MODE=eyes: its head close up, from four sides
//   close/f_<n>.png MODE=close: the same joints all through the first of MOVES
// BIG=2 draws every picture twice as big.
// SET=slot:option;slot:option puts those parts on them instead.
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:character_kit/facet.dart' show FacetLook;
import 'package:engine3d/engine3d.dart';
import 'package:engine3d/gpu.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monster_kit/monster_kit.dart';

const _fov = 24.0;

/// How many times as big as a sheet's pictures they are drawn (BIG=2).
const _big = int.fromEnvironment('BIG', defaultValue: 1);

/// Every corner of [m] as it is posed now.
List<Vector3> _points(Monster m, [bool Function(MonsterPiece p)? which]) {
  final world = <Node, Matrix4>{};
  m.root.visit(Matrix4.identity(), (n, w) => world[n] = w.clone());
  return [
    for (final p in m.model.pieces)
      if (which == null || which(p))
        for (var i = 0; i + 2 < p.mesh.positions.length; i += 9)
          () {
            final pos = p.mesh.positions, skin = p.skin;
            final v = Vector3(pos[i], pos[i + 1], pos[i + 2]);
            if (skin == null) {
              return world[m.joints[p.joint]!]!.transform3(v);
            }
            final at = m.model.joint(p.joint).bind + v;
            final sum = Vector3.zero();
            for (var q = 0; q < 4; q++) {
              final w = skin.weight[i ~/ 3 * 4 + q];
              if (w == 0) continue;
              final j = skin.joints[skin.index[i ~/ 3 * 4 + q]];
              sum.add(
                world[m.joints[j]!]!.transform3(at - m.model.joint(j).bind) * w,
              );
            }
            return sum;
          }(),
  ];
}

/// A camera that looks along ([yaw], [pitch]) and holds all of [pts] in a
/// picture [wide] times as wide as high, with [room] round them.
Camera _frame(
  List<Vector3> pts,
  double yaw,
  double pitch,
  double wide, [
  double room = 1.1,
]) {
  final cam = Camera(yaw: yaw, pitch: pitch, fov: _fov, near: 0.01);
  final f = cam.forward;
  final r = f.cross(Vector3(0, 1, 0))..normalize();
  final u = r.cross(f);
  final t = math.tan(_fov / 2 * math.pi / 180) / room;
  // (Where the four sides of what it sees just touch the outermost ones.)
  (double, double) fit(Vector3 axis, double slope) {
    var lo = double.infinity, hi = -double.infinity;
    for (final p in pts) {
      final a = p.dot(axis), d = p.dot(f) * slope;
      hi = math.max(hi, a - d);
      lo = math.min(lo, a + d);
    }
    // At depth z0: hi = c - z0 * slope, lo = c + z0 * slope.
    return ((hi + lo) / 2, (lo - hi) / (2 * slope));
  }

  final (cx, zx) = fit(r, t * wide);
  final (cy, zy) = fit(u, t);
  cam.position = r * cx + u * cy + f * math.min(zx, zy);
  return cam;
}

/// The pieces of [m] under ([px], [py]) of a picture (0 to 1), nearest first:
/// which, which of its triangles, how far.
List<String> _hits(Monster m, Camera cam, double px, double py, double wide) {
  final f = cam.forward;
  final r = f.cross(Vector3(0, 1, 0))..normalize();
  final u = r.cross(f), t = math.tan(_fov / 2 * math.pi / 180);
  final way = f + r * ((px * 2 - 1) * t * wide) + u * ((1 - py * 2) * t);
  final world = <Node, Matrix4>{};
  m.root.visit(Matrix4.identity(), (n, w) => world[n] = w.clone());
  final out = <(double, String)>[];
  for (final p in m.model.pieces) {
    if (p.skin != null) continue;
    final w = world[m.joints[p.joint]!]!, pos = p.mesh.positions;
    Vector3 at(int i) =>
        w.transform3(Vector3(pos[i * 3], pos[i * 3 + 1], pos[i * 3 + 2]));
    for (var i = 0; i + 2 < p.mesh.indices.length; i += 3) {
      final a = at(p.mesh.indices[i]);
      final b = at(p.mesh.indices[i + 1]) - a;
      final c = at(p.mesh.indices[i + 2]) - a;
      final q = way.cross(c), det = b.dot(q);
      if (det.abs() < 1e-14) continue;
      final s = cam.position - a, x = s.dot(q) / det;
      final v = s.cross(b), y = way.dot(v) / det;
      if (x < 0 || y < 0 || x + y > 1) continue;
      final n = b.cross(c).normalized();
      out.add((c.dot(v) / det, '${p.name}#${i ~/ 3} faces $n'));
    }
  }
  out.sort((a, b) => a.$1.compareTo(b.$1));
  return [for (final (d, n) in out.take(5)) '${d.toStringAsFixed(4)} $n'];
}

final _renderer = GpuRenderer();

Future<void> _draw(
  ui.Canvas canvas,
  ui.Rect at,
  Monster m,
  Camera cam, {
  double along = 0,
}) async {
  final (lo, hi) = m.model.bounds;
  final step = math.max(hi.x - lo.x, hi.z - lo.z) * 0.2;
  final scene = Scene(sky: 0xFF24222A, fogNear: 200, fogFar: 400);
  scene.root.add(
    Node(
      name: 'ground',
      mesh: planeMesh(200, 200),
      material: Surface(color: 0xFF4A464E, lit: false),
      layer: -2,
    ),
  );
  for (var k = -10; k < 12; k++) {
    scene.root.add(
      Node(
        name: 'stripe',
        mesh: planeMesh(200, step),
        material: Surface(color: 0xFF4F4B53, lit: false),
        layer: -1,
      )..position.setValues(0, 0, 2 * step * k - along % (2 * step)),
    );
  }
  m.faceEffects(cam);
  scene.root.add(m.root);
  final img = await _renderer.renderImage(
    scene,
    cam,
    RenderOptions.clean,
    width: at.width.round(),
    height: at.height.round(),
  );
  canvas.drawImage(img, at.topLeft, ui.Paint());
  img.dispose();
}

Future<void> _save(
  ui.PictureRecorder rec,
  double w,
  double h,
  String to,
) async {
  final img = await rec.endRecording().toImage(w.round(), h.round());
  final png = await img.toByteData(format: ui.ImageByteFormat.png);
  File(to)
    ..parent.createSync(recursive: true)
    ..writeAsBytesSync(png!.buffer.asUint8List());
  img.dispose();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const out = String.fromEnvironment('OUT', defaultValue: '.');
  const type = String.fromEnvironment('TYPE', defaultValue: 'scorpionCrab');
  const who = String.fromEnvironment('WHO', defaultValue: 'Geode Crab');
  const set = String.fromEnvironment('SET');
  const moves = String.fromEnvironment('MOVES', defaultValue: 'idle,attack,ko');
  const mode = String.fromEnvironment('MODE', defaultValue: 'stills');

  const joints = String.fromEnvironment(
    'JOINTS',
    defaultValue: 'thighL2,shinL2,fingerL,handL,tail3,back,body',
  );

  test('rock sheets', () async {
    await GpuRenderer.prepare();
    final kind = MonsterKit.of(type)!;
    final swaps = set.isEmpty ? const [''] : set.split('|');
    final cast = [
      for (final n in who.split(','))
        for (final s in swaps)
          await instantiateMonster(
            buildMonsterModel(
              MonsterKit.repair(() {
                final d = [
                  kind.start,
                  ...kind.presets,
                ].firstWhere((d) => d.name == n);
                return d.copyWith(
                  parts: {
                    ...d.parts,
                    if (s.isNotEmpty)
                      for (final p in s.split(';'))
                        p.split(':').first: p.split(':').last,
                  },
                );
              }()),
              FacetLook.clean,
            ),
          ),
    ];
    for (final m in cast) {
      // ignore: avoid_print
      print('${m.model.design.name}: ${m.model.triangles} triangles');
    }
    if (mode.contains('stills')) {
      const w = 760.0 * _big, h = 620.0 * _big;
      final rec = ui.PictureRecorder(), canvas = ui.Canvas(rec);
      for (final (r, m) in cast.indexed) {
        m.pose('idle', 0.4);
        final all = _points(m);
        bool stone(MonsterPiece p) =>
            p.name.startsWith('rock_') || p.name.startsWith('crystal_');
        final on = {
          for (final p in m.model.pieces)
            if (stone(p)) p.joint,
        };
        List<Vector3> near(List<String> joints) {
          final j = joints.where(on.contains).firstOrNull;
          if (j == null) return all;
          return _points(m, (p) => stone(p) && p.joint == j);
        }

        final shots = [
          (_frame(all, 0.75, -0.3, w / h)),
          (_frame(all, math.pi / 2, -0.1, w / h)),
          (_frame(all, 2.6, -0.6, w / h)),
          (_frame(near(['body', 'root']), 0.5, -0.75, w / h, 1.25)),
          (_frame(near(['tailTip', 'handL', 'body']), 1.0, -0.3, w / h, 1.35)),
          (_frame(all, 0.0, -0.2, w / h)),
          // (BEHIND=true: what is behind and under it.)
          if (const bool.fromEnvironment('BEHIND')) ...[
            (_frame(all, math.pi, -0.3, w / h)),
            (_frame(all, 3.7, 0.25, w / h)),
          ],
        ];
        // (PICK="x,y;x,y": what the first picture shows there, in order.)
        const pick = String.fromEnvironment('PICK');
        for (final at in pick.split(';').where((p) => p.isNotEmpty)) {
          final [px, py] = at.split(',').map(double.parse).toList();
          // ignore: avoid_print
          print('$at: ${_hits(m, shots.first, px / w, py / h, w / h)}');
        }
        for (final (c, cam) in shots.indexed) {
          await _draw(canvas, ui.Rect.fromLTWH(c * w, r * h, w, h), m, cam);
        }
      }
      await _save(
        rec,
        (const bool.fromEnvironment('BEHIND') ? 8 : 6) * w,
        cast.length * h,
        '$out/stills.png',
      );
    }
    // A joint close up: what hangs on it and what it hangs on, [r] round it.
    List<Vector3> about(Monster m, String joint, double r) {
      final world = <Node, Matrix4>{};
      m.root.visit(Matrix4.identity(), (n, w) => world[n] = w.clone());
      final c = world[m.joints[joint]!]!.getTranslation();
      return [
        for (final x in const [-1.0, 1.0])
          for (final y in const [-1.0, 1.0])
            for (final z in const [-1.0, 1.0]) c + Vector3(x, y, z) * (r * 0.6),
      ];
    }

    // (Where each is looked at from: yaw, pitch, how much round it.)
    (double, double, double) view(String j) => switch (j) {
      _ when j.startsWith('thigh') => (1.2, -0.75, 0.24),
      _ when j.startsWith('shin') => (1.0, -0.45, 0.24),
      _ when j.startsWith('finger') => (0.35, -0.8, 0.2),
      _ when j.startsWith('hand') => (0.8, -0.6, 0.25),
      _ when j.startsWith('tail') => (1.45, -0.1, 0.27),
      'back' => (2.5, -0.8, 0.28),
      _ => (0.0, -0.35, 0.2),
    };
    if (mode.contains('joints')) {
      const w = 420.0 * _big;
      final rec = ui.PictureRecorder(), canvas = ui.Canvas(rec);
      final names = joints.split(',');
      for (final m in cast) {
        final (_, hi) = m.model.bounds;
        for (final (c, j) in names.indexed) {
          var bent = ('idle', 0.0), most = -1.0;
          for (final id in moves.split(',')) {
            final clip = m.model.clip(id)!, r = clip.rotations[j]!;
            for (var k = 0; k < clip.times.length; k++) {
              final a = 1 - r[k * 4 + 3].abs();
              if (a > most) {
                most = a;
                bent = (id, clip.times[k]);
              }
            }
          }
          // ignore: avoid_print
          print('$j bends most in ${bent.$1} at ${bent.$2}');
          for (final (row, at) in [('idle', 0.4), bent].indexed) {
            m.pose(at.$1, at.$2);
            final (yaw, pitch, size) = view(j);
            await _draw(
              canvas,
              ui.Rect.fromLTWH(c * w, row * w, w, w),
              m,
              _frame(about(m, j, size * 1.1 * hi.z), yaw, pitch, 1),
            );
          }
        }
      }
      await _save(rec, names.length * w, 2 * w, '$out/joints.png');
    }
    if (mode.contains('eyes')) {
      const w = 620.0 * _big;
      final rec = ui.PictureRecorder(), canvas = ui.Canvas(rec);
      for (final (r, m) in cast.indexed) {
        m.pose('idle', 0.4);
        final world = <Node, Matrix4>{};
        m.root.visit(Matrix4.identity(), (n, w) => world[n] = w.clone());
        // (Round the top of its mouth's side of the body.)
        final a = m.model.attach.firstWhere((a) => a.name == 'mouth');
        final t = m.model.attach.firstWhere((a) => a.name == 'head_top');
        Vector3 at(MonsterAttach a) =>
            world[m.joints[a.joint]!]!.transformed3(a.offset);
        final c = at(a);
        c.y = (at(a).y + 2 * at(t).y) / 3;
        final (lo, hi) = m.model.bounds;
        final s =
            double.parse(
              const String.fromEnvironment('ROOM', defaultValue: '0.07'),
            ) *
            (hi.z - lo.z);
        final pts = [
          for (final x in const [-1.0, 1.0])
            for (final y in const [-1.0, 1.0])
              for (final z in const [-1.0, 1.0]) c + Vector3(x, y, z) * s,
        ];
        for (final (k, (yaw, pitch)) in const [
          (0.75, -0.3),
          (-0.75, -0.3),
          (0.0, -0.2),
          (0.0, -0.8),
        ].indexed) {
          await _draw(
            canvas,
            ui.Rect.fromLTWH(k * w, r * w, w, w),
            m,
            _frame(pts, yaw, pitch, 1),
          );
        }
      }
      await _save(rec, 4 * w, cast.length * w, '$out/eyes.png');
    }
    if (mode.contains('close')) {
      const w = 420.0 * _big;
      final m = cast.first, id = moves.split(',').first;
      final clip = m.model.clip(id)!, names = joints.split(',');
      final (_, hi) = m.model.bounds;
      final frames = (clip.duration * (clip.loop ? 2 : 1) * 15).ceil();
      for (var f = 0; f < frames; f++) {
        final t = f / 15;
        m.pose(id, clip.loop ? t % clip.duration : math.min(t, clip.duration));
        final rec = ui.PictureRecorder(), canvas = ui.Canvas(rec);
        for (final (c, j) in names.indexed) {
          final (yaw, pitch, size) = view(j);
          await _draw(
            canvas,
            ui.Rect.fromLTWH(c % 2 * w, c ~/ 2 * w, w, w),
            m,
            _frame(about(m, j, size * 1.1 * hi.z), yaw, pitch, 1),
          );
        }
        await _save(
          rec,
          2 * w,
          (names.length + 1) ~/ 2 * w,
          '$out/close/f_${f.toString().padLeft(3, '0')}.png',
        );
      }
    }
    if (mode.contains('film')) {
      const w = 600.0 * _big, h = 500.0 * _big;
      var n = 0;
      for (final id in moves.split(',')) {
        double at(Monster m, double t) {
          final c = m.model.clip(id)!;
          return c.loop ? t % c.duration : math.min(t, c.duration);
        }

        final secs = [
          for (final m in cast)
            m.model.clip(id)!.loop
                ? math.max(2.0, m.model.clip(id)!.duration)
                : m.model.clip(id)!.duration + 0.5,
        ].reduce(math.max);
        final frames = (secs * 15).ceil();
        // (One camera a move, that holds all of it.)
        final cams = [
          for (final m in cast)
            _frame(
              [
                for (var f = 0; f < frames; f += 2) ...[
                  ...() {
                    m.pose(id, at(m, f / 15));
                    return _points(m);
                  }(),
                ],
              ],
              0.95,
              -0.25,
              w / h,
              1.06,
            ),
        ];
        for (var f = 0; f < frames; f++, n++) {
          final rec = ui.PictureRecorder(), canvas = ui.Canvas(rec);
          for (final (c, m) in cast.indexed) {
            m
              ..pose(id, at(m, f / 15))
              ..playEffects(n / 15);
            await _draw(canvas, ui.Rect.fromLTWH(c * w, 0, w, h), m, cams[c]);
          }
          await _save(
            rec,
            cast.length * w,
            h,
            '$out/film/f_${n.toString().padLeft(3, '0')}.png',
          );
        }
        // ignore: avoid_print
        print('$id ends at picture $n');
      }
    }
    for (final m in cast) {
      m.dispose();
    }
  }, timeout: const Timeout(Duration(minutes: 20)));
}
