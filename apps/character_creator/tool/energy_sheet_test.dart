// Energy attacks (vfx_kit's energy.dart), read back from their exported
// files and drawn by the graphics-card renderer: the balls, the three
// beams, a burst frame by frame, and a character charging and firing
// (its own .glb, read back, playing its clips).
//
//   cd apps/character_creator
//   flutter test --enable-impeller --enable-flutter-gpu \
//     tool/energy_sheet_test.dart --dart-define=OUT=/some/dir
//
// Writes OUT/export/ (the files a game gets) and OUT/energy_first.png.
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:character_creator/src/glb_moves.dart';
import 'package:character_creator/src/moves/moves_energy.dart';
import 'package:character_creator/src/render.dart';
import 'package:character_kit/facet.dart';
import 'package:engine3d/engine3d.dart';
import 'package:engine3d/gpu.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' hide Action;
import 'package:pixel_kit/pixel_kit.dart' show Frame, Sprite, spriteToGif;
import 'package:vfx_kit/vfx_kit.dart' hide BlendMode, Key;

import '../test/equip_fit_common.dart' show equipBases;

const _out = String.fromEnvironment('OUT', defaultValue: 'build/energy');
const _only = String.fromEnvironment('ONLY');
const _night = 0xFF0E1018, _day = 0xFF8FB4D8;

final _renderer = GpuRenderer();

/// A piece read back from its files.
class _Fx {
  _Fx(this.root, this.clips, this.info);
  final Node root;
  final Map<String, AnimationClip> clips;
  final Map<String, Object?> info;

  static Future<_Fx> read(String name) async {
    final m = await loadGltfModel(
      File('$_out/export/$name.glb').readAsBytesSync(),
      name: name,
    );
    final info = jsonDecode(
      File('$_out/export/$name.energy.json').readAsStringSync(),
    ) as Map<String, Object?>;
    return _Fx(m.node, m.animations, info);
  }

  Node node(String name) {
    Node? found;
    root.visit(Matrix4.identity(), (n, _) {
      if (n.name == name && n.mesh == null) found ??= n;
    });
    return found!;
  }

  /// Animation [name] at [t] seconds (a loop goes round).
  void pose(String name, double t) {
    final c = clips[name]!;
    final loop = ((info['animations'] as Map)[name] as Map)['loop'] == true;
    c.apply(loop ? t % c.duration : math.min(t, c.duration - 1e-6));
  }

  /// Its materials in [c], as a game recolours it: each material's base
  /// colour set to the colour its name stands for.
  void recolour(EnergyColours c) {
    root.visit(Matrix4.identity(), (n, _) {
      final s = n.material;
      if (s == null) return;
      final of = switch (s.name) {
        'energy_core' || 'energy_spark' => c.core,
        'energy_glow' => c.glow,
        'energy_aura' => c.aura,
        _ => null,
      };
      if (of != null) s.color = 0xFF000000 | of;
    });
  }

  /// Turns its billboards to face [cam] (what a game does each frame).
  void face(Camera cam) => faceCamera(root, cam, {
    for (final b in info['billboards'] as List) b as String,
  });
}

/// Turns every node of [root] named in [billboards] so its +z points at
/// [cam] and its +y is the camera's up.
void faceCamera(Node root, Camera cam, Set<String> billboards) {
  final toWorld = Matrix4.inverted(cam.view).getRotation();
  final want = Quaternion.fromRotation(toWorld);
  void walk(Node n, Matrix4 parent) {
    if (billboards.contains(n.name)) {
      final pr = Quaternion.fromRotation(parent.getNormalMatrix()..transpose());
      // (parents are scaled evenly: their turn is their matrix's, squared up)
      final p = Vector3.zero(), s = Vector3.zero();
      final q = Quaternion.identity();
      parent.decompose(p, q, s);
      n.rotation = (q.conjugated() * want)..normalize();
      pr.normalize();
    }
    final w = parent * Matrix4.compose(n.position, n.rotation, n.scale);
    for (final c in n.children) {
      walk(c, w);
    }
  }

  walk(root, Matrix4.identity());
}

Camera _look(Vector3 from, Vector3 at, double fov) {
  final d = (at - from).normalized();
  final cam = Camera(
    yaw: math.atan2(-d.x, -d.z),
    pitch: math.asin(d.y.clamp(-1.0, 1.0)),
    fov: fov,
    near: 0.05,
  );
  cam.position = from;
  return cam;
}

Future<ui.Image> _shot(
  List<Node> nodes,
  Camera cam,
  int w,
  int h, {
  int sky = _night,
  RenderOptions look = const RenderOptions(fog: false, wobble: false),
}) async {
  final scene = Scene(
    sky: sky,
    fogNear: 150,
    fogFar: 200,
    ambient: 0xFF9098A0,
    sunDirection: Vector3(-0.5, -1, -0.45),
    sunColor: 0xFFE8E0D0,
  );
  for (final n in nodes) {
    scene.root.add(n);
  }
  final img = await _renderer.renderImage(
    scene,
    cam,
    look,
    width: w,
    height: h,
  );
  scene.root.children.clear();
  return img;
}

TextPainter _text(
  String s,
  double size,
  double width, [
  int colour = 0xFFF2F2F4,
]) => TextPainter(
  text: TextSpan(
    text: s,
    style: TextStyle(fontFamily: 'Sheet', fontSize: size, color: Color(colour)),
  ),
  textDirection: TextDirection.ltr,
)..layout(maxWidth: width);

Node _floor(int colour) => Node(
  name: 'floor',
  mesh: planeMesh(40, 40, split: 20),
  material: Surface(color: colour, lit: false, fogged: false),
  layer: -1,
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('energy sheet', () async {
    expect(
      await GpuRenderer.prepare(),
      isTrue,
      reason: GpuRenderer.unavailableReason,
    );
    final l = FontLoader('Sheet');
    for (final f in [
      File(r'C:\Windows\Fonts\arial.ttf'),
      File('/usr/share/fonts/opentype/inter/Inter-Regular.otf'),
      File('/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf'),
    ]) {
      if (f.existsSync()) {
        l.addFont(Future.value(ByteData.sublistView(f.readAsBytesSync())));
        break;
      }
    }
    await l.load();
    exportEnergy('$_out/export');

    const pad = 6.0, label = 22.0;
    const width = 1800.0;
    final rec = ui.PictureRecorder();
    final canvas = ui.Canvas(rec);
    final cells = <(ui.Image, ui.Rect, String)>[];
    var y = 44.0;

    Future<void> row(
      double h,
      List<(String, double, Future<ui.Image> Function(int w, int h))> items,
    ) async {
      final total = items.fold(0.0, (s, e) => s + e.$2);
      var x = pad;
      final free = width - pad * (items.length + 1);
      for (final (name, share, make) in items) {
        final w = (free * share / total).floorToDouble();
        final img = await make(w.round() * 1, h.round() * 1);
        cells.add((img, ui.Rect.fromLTWH(x, y + label, w, h), name));
        x += w + pad;
      }
      y += label + h + pad;
    }

    if (_only.isEmpty) {
      // ---- the balls and the charge
      final ball = await _Fx.read('energy_ball');
      final flame = await _Fx.read('energy_ball_flame');
      final charge = await _Fx.read('energy_charge');
      Future<ui.Image> flying(_Fx fx, double t, double span, int w, int h) {
        final cam = _look(
          Vector3(-span * 1.5, span * 0.35, -span * 0.35),
          Vector3(0, 0, -span * 0.32),
          30,
        );
        fx
          ..pose('fly', t)
          ..face(cam);
        return _shot([fx.root], cam, w, h);
      }

      await row(300, [
        (
          'Energy ball (9 cm), flying right to left',
          1,
          (w, h) => flying(ball, 0.0, 0.62, w, h),
        ),
        ('Flaming ball (16 cm)', 1, (w, h) => flying(flame, 0.07, 1.25, w, h)),
        (
          'Flaming ball, a moment later',
          1,
          (w, h) => flying(flame, 0.2, 1.25, w, h),
        ),
        (
          'Charge-up glow: gathering, then held',
          1.3,
          (w, h) async {
            final cam = _look(
              Vector3(-0.9, 0.25, -1.6),
              Vector3(0.36, 0, 0),
              30,
            );
            final other = await _Fx.read('energy_charge');
            charge
              ..pose('gather', 0.42)
              ..face(cam);
            other.root.position = Vector3(0.75, 0, 0);
            other
              ..pose('hold', 0.21)
              ..face(cam);
            return _shot([charge.root, other.root], cam, w, h);
          },
        ),
      ]);

      // ---- the beams
      Future<ui.Image> beam(String name, double len, int w, int h) async {
        final fx = await _Fx.read(name);
        final r = (fx.info['radius'] as num).toDouble();
        fx.pose('flow', 0.13);
        fx.node('body').scale = Vector3(1, 1, len);
        fx.node('head').position = Vector3(0, 0, len);
        final cam = _look(
          Vector3(-len * 1.05 - 0.5 - r * 6, r * 2 + 0.3, len * 0.36),
          Vector3(0, 0, len * 0.5),
          32,
        );
        fx.face(cam);
        return _shot([fx.root], cam, w, h);
      }

      await row(330, [
        (
          'Thin beam (7 cm across), 3 m long',
          1,
          (w, h) => beam('energy_beam_thin', 3.0, w, h),
        ),
        (
          'Medium beam (26 cm)',
          1,
          (w, h) => beam('energy_beam_medium', 3.6, w, h),
        ),
        ('Big wave (80 cm)', 1, (w, h) => beam('energy_beam_wave', 4.4, w, h)),
      ]);

      // ---- the burst
      final hit = await _Fx.read('energy_impact_medium');
      await row(280, [
        for (final t in [0.02, 0.07, 0.14, 0.23, 0.34])
          (
            'Impact burst, ${t.toStringAsFixed(2)} s',
            1,
            (w, h) {
              final cam = _look(Vector3(-3.2, 0.5, -1.6), Vector3.zero(), 34);
              hit
                ..pose('burst', t)
                ..face(cam);
              return _shot([hit.root], cam, w, h);
            },
          ),
      ]);

      // ---- colourways
      await row(150, [
        for (final e in energyColourways.entries)
          (
            e.key,
            1,
            (w, h) {
              ball.recolour(e.value);
              final cam = _look(
                Vector3(-0.8, 0.18, -0.25),
                Vector3(0, 0, -0.16),
                30,
              );
              ball
                ..pose('fly', 0.07)
                ..face(cam);
              return _shot([ball.root], cam, w, h);
            },
          ),
      ]);
    }
    // ---- characters playing the clips
    await _characters(row);

    final height = y + pad;
    canvas.drawRect(
      ui.Rect.fromLTWH(0, 0, width, height),
      ui.Paint()..color = const ui.Color(0xFF1C1F24),
    );
    _text(
      'Energy attacks: read back from the exported files, drawn by the '
      'graphics-card renderer',
      20,
      width - 20,
    ).paint(canvas, const ui.Offset(10, 10));
    for (final (img, r, name) in cells) {
      _text(
        name,
        14,
        r.width,
      ).paint(canvas, ui.Offset(r.left + 2, r.top - label + 3));
      canvas.drawImageRect(
        img,
        ui.Rect.fromLTWH(0, 0, img.width.toDouble(), img.height.toDouble()),
        r,
        ui.Paint()..filterQuality = ui.FilterQuality.none,
      );
    }
    if (_only == 'gif') return;
    final pic = rec.endRecording();
    final sheet = await pic.toImage(width.round(), height.round());
    final png = await sheet.toByteData(format: ui.ImageByteFormat.png);
    File('$_out/${_only.isEmpty ? 'energy_first' : 'energy_$_only'}.png')
      ..createSync(recursive: true)
      ..writeAsBytesSync(png!.buffer.asUint8List());
  }, timeout: const Timeout(Duration(minutes: 20)));
}

typedef _Row = Future<void> Function(
  double h,
  List<(String, double, Future<ui.Image> Function(int w, int h))> items,
);

/// What each clip fires on the sheets: the attack (energy_attacks.json)
/// and its colourway.
const _fires = <String, (String, String)>{
  'energyCharge': ('beam_wave', 'azure'),
  'energyFire': ('beam_wave', 'azure'),
  'energyHold': ('beam_wave', 'azure'),
  'energyRecoil': ('beam_wave', 'azure'),
  'energyBlast': ('ball', 'gold'),
  'energyHand': ('beam_medium', 'jade'),
  'energyFinger': ('beam_thin', 'violet'),
  'energyChest': ('beam_medium', 'crimson'),
  'energyMouth': ('flame_ball', 'ember'),
};

/// A character's own export (its .glb with the energy clips), read back.
class _Actor {
  _Actor(this.model, this.node, this.clips, this.info, this.height);
  final FacetModel model;
  final Node node;
  final Map<String, AnimationClip> clips;

  /// Each clip's `energy` extras, from the file.
  final Map<String, Map<String, Object?>> info;
  final double height;

  static Future<_Actor> of(CharacterDesign design, {bool write = false}) async {
    final job = (design.toJson(), FacetLook.ps1.index);
    final model = buildModelJob(job);
    final rig = facetRig(model, skinned: true);
    final glb = exportFacetGlb(
      model,
      clips: [
        for (final id in energyMoveIds)
          bakeGlbClip(id, rig, use: gameClips[id]),
      ],
      design: design.toJson(),
    );
    if (write) {
      File('$_out/export/${model.spec.name}.glb').writeAsBytesSync(glb);
    }
    final back = await loadGltfModel(glb, name: 'character');
    final json = glbJson(glb)!;
    return _Actor(model, back.node, back.animations, {
      for (final a in json['animations'] as List)
        (a as Map)['name'] as String: ((a['extras'] as Map)['energy'] as Map)
            .cast<String, Object?>(),
    }, model.spec.height);
  }

  Matrix4 world(String name) {
    Matrix4? m;
    node.visit(Matrix4.identity(), (n, w) {
      if (n.name == name) m ??= w.clone();
    });
    return m!;
  }

  void pose(String clip, double t) {
    final c = clips[clip]!;
    c.apply(t.clamp(0, c.duration - 1e-6));
  }
}

/// The effect pieces, read back once, and the attack table.
class _Kit {
  final pieces = <String, _Fx>{};
  late final Map<String, Object?> table = jsonDecode(
    File('$_out/export/energy_attacks.json').readAsStringSync(),
  ) as Map<String, Object?>;
  late final Map<String, EnergyColours> colours = {
    for (final e
        in ((jsonDecode(
                  File('$_out/export/energy_colourways.json')
                      .readAsStringSync(),
                ) as Map)['colourways']
                as Map)
            .entries)
      e.key as String: EnergyColours.fromJson(
        (e.value as Map).cast<String, Object?>(),
      ),
  };

  Map<String, Object?> attack(String id) =>
      ((table['attacks'] as List).firstWhere(
        (a) => (a as Map)['id'] == id,
      ) as Map).cast<String, Object?>();

  Future<_Fx> piece(String name) async => pieces[name] ??= await _Fx.read(name);

  /// The effects of [clip] at [t] on [a], as a game would run them from
  /// the files alone: the clip's `energy` times, the `energy_origin`
  /// node and the attack's table entry. [since]: how long the beam has
  /// been out before this clip began (a held beam); [reach]: how far the
  /// target is.
  Future<List<Node>> effects(
    _Actor a,
    String clip,
    double t,
    Camera cam, {
    double reach = 4,
    double since = 0,
    (String, String)? fires,
  }) async {
    final e = a.info[clip]!;
    final (attackId, colour) = fires ?? _fires[clip]!;
    final atk = attack(attackId);
    final pieceOf = (atk['pieces'] as Map).cast<String, String>();
    final size = (e['scale'] as num).toDouble();
    final o = a.world(e['node'] as String);
    final at = o.getTranslation();
    final turn = Quaternion.fromRotation(o.getRotation());
    final way = o.getRotation().transformed(Vector3(0, 0, 1));
    final gather = (e['gatherAt'] as num?)?.toDouble();
    final release = (e['releaseAt'] as num?)?.toDouble();
    final end = (e['endAt'] as num?)?.toDouble();
    final role = e['role'] as String;
    final out = <Node>[];
    // The glow.
    final charge = await piece(pieceOf['charge']!);
    final cs = (atk['chargeScale'] as num).toDouble() * size;
    void glow(String anim, double at0) {
      charge.root
        ..position = at
        ..rotation = Quaternion.identity()
        ..scale = Vector3.all(cs);
      charge
        ..recolour(colours[colour]!)
        ..pose(anim, at0)
        ..face(cam);
      out.add(charge.root);
    }

    if (gather != null && t >= gather && (release == null || t < release)) {
      // (a short wind-up plays the gathering faster)
      final window = release == null ? 1.0 : release - gather;
      final rate = math.max(1.0, 1.0 / window);
      final g = (t - gather) * rate;
      g < 1 ? glow('gather', g) : glow('hold', g - 1);
    } else if (role == 'fire' && release != null && t < release) {
      // (the glow gathered by the charge clip is held until it goes)
      glow('hold', t);
    } else if (release != null && t >= release && t < release + 0.12) {
      glow('release', t - release);
    }
    // What flies.
    final fired = release != null
        ? t - release
        : role == 'hold' || role == 'recoil'
        ? since + t
        : -1.0;
    if (fired < 0) return out;
    final p = await piece(pieceOf['projectile']!);
    final real = (atk['realtime'] as Map).cast<String, Object?>();
    p.recolour(colours[colour]!);
    p.root
      ..position = at
      ..rotation = turn
      ..scale = Vector3.all(size);
    if (atk['kind'] == 'beam') {
      final len =
          math.min(reach, fired * (real['extendSpeed'] as num).toDouble()) /
          size;
      final ended = end != null && t >= end;
      if (ended && t - end > (real['endSeconds'] as num).toDouble()) {
        return out;
      }
      ended ? p.pose('end', t - end) : p.pose('flow', fired);
      p.node('body').scale = Vector3(1, 1, math.max(len, 0.01));
      p.node('head').position = Vector3(0, 0, len);
      p.face(cam);
      out.add(p.root);
      if (len * size >= reach - 1e-6 && !ended) {
        out.addAll(
          await _burst(atk, colour, at, turn, way, reach, size, fired, cam),
        );
      }
    } else {
      final gone = fired * (real['speed'] as num).toDouble();
      if (gone < reach) {
        p.root.position = at + way * gone;
        p
          ..pose('fly', fired)
          ..face(cam);
        out.add(p.root);
      } else {
        out.addAll(
          await _burst(
            atk,
            colour,
            at,
            turn,
            way,
            reach,
            size,
            fired - reach / (real['speed'] as num),
            cam,
            once: true,
          ),
        );
      }
    }
    return out;
  }

  Future<List<Node>> _burst(
    Map<String, Object?> atk,
    String colour,
    Vector3 at,
    Quaternion turn,
    Vector3 way,
    double reach,
    double size,
    double t,
    Camera cam, {
    bool once = false,
  }) async {
    final imp = await piece((atk['pieces'] as Map)['impact'] as String);
    final seconds =
        (((atk['realtime'] as Map)['impact'] as Map)['seconds'] as num)
            .toDouble();
    if (once && t > seconds) return [];
    imp.root
      ..position = at + way * reach
      ..rotation = turn
      ..scale = Vector3.all(size);
    imp
      ..recolour(colours[colour]!)
      ..pose('burst', once ? t : t % seconds)
      ..face(cam);
    return [imp.root];
  }
}

/// [px] in its 255 commonest colours (a GIF frame holds no more): every
/// other colour becomes the nearest of them.
Uint32List _fewColours(Uint32List px) {
  final count = <int, int>{};
  for (final c in px) {
    count[c] = (count[c] ?? 0) + 1;
  }
  if (count.length <= 255) return px;
  final kept =
      (count.keys.toList()..sort((a, b) => count[b]!.compareTo(count[a]!)))
          .sublist(0, 255);
  final to = <int, int>{for (final c in kept) c: c};
  int near(int c) {
    var best = kept.first, bestD = 1 << 30;
    for (final k in kept) {
      final r = ((c >> 16) & 255) - ((k >> 16) & 255);
      final g = ((c >> 8) & 255) - ((k >> 8) & 255);
      final b = (c & 255) - (k & 255);
      final d = r * r + g * g + b * b;
      if (d < bestD) {
        bestD = d;
        best = k;
      }
    }
    return best;
  }

  return Uint32List.fromList([for (final c in px) to[c] ??= near(c)]);
}

final _look3d = FacetLook.ps1.render.copyWith(fog: false, wobble: false);

Future<void> _characters(_Row row) async {
  final kit = _Kit();
  final floor = _floor(0xFF5C6470);
  final nightFloor = _floor(0xFF2A2E38);
  if (_only.isEmpty) {
    final a = await _Actor.of(junoDesign, write: true);
    final h = a.height;
    Future<ui.Image> shot(
      String clip,
      double t,
      int w,
      int hh,
      Vector3 from,
      Vector3 at, {
      bool night = false,
      double since = 0,
    }) async {
      a.pose(clip, t);
      final cam = _look(from, at, 30);
      return _shot(
        [
          night ? nightFloor : floor,
          a.node,
          ...await kit.effects(
            a,
            clip,
            t,
            cam,
            reach: 3.2,
            since: since,
            fires: clip == 'energyHold' ? const ('beam_medium', 'azure') : null,
          ),
        ],
        cam,
        w,
        hh,
        sky: night ? _night : _day,
        look: _look3d,
      );
    }

    final mid = Vector3(0, h * 0.5, 0);
    await row(520, [
      (
        'Charge pose (clip energyCharge), day',
        1,
        (w, hh) =>
            shot('energyCharge', 1.2, w, hh, Vector3(-2.9, h * 0.75, 3.0), mid),
      ),
      (
        'Charge pose, night',
        1,
        (w, hh) => shot(
          'energyCharge',
          1.5,
          w,
          hh,
          Vector3(-4.0, h * 0.6, 1.2),
          mid,
          night: true,
        ),
      ),
      (
        'Fire pose (clip energyHold) with the medium beam, day',
        1.7,
        (w, hh) => shot(
          'energyHold',
          0.1,
          w,
          hh,
          Vector3(-6.4, h * 0.95, 4.6),
          Vector3(0, h * 0.5, 1.45),
          since: 1,
        ),
      ),
      (
        'Fire pose, night',
        1.7,
        (w, hh) => shot(
          'energyHold',
          0.25,
          w,
          hh,
          Vector3(-7.4, h * 0.7, 1.5),
          Vector3(0, h * 0.5, 1.5),
          night: true,
          since: 1,
        ),
      ),
    ]);
    return;
  }
  if (_only == 'pose') {
    // Every move's pose alone, from four sides (two moves a row).
    final a = await _Actor.of(junoDesign);
    final h = a.height;
    final mid = Vector3(0, h * 0.5, 0);
    for (var i = 0; i < energyMoveIds.length; i += 2) {
      await row(330, [
        for (final clip in energyMoveIds.skip(i).take(2))
          for (final (name, from) in [
            ('front', Vector3(0, h * 0.6, 4.4)),
            ('its right', Vector3(-4.4, h * 0.6, 0.3)),
            ('three quarters', Vector3(-3.1, h * 0.75, 3.1)),
            ('above', Vector3(-0.6, 4.4, 1.2)),
          ])
            (
              '$clip, $name',
              1,
              (w, hh) async {
                a.pose(clip, (a.info[clip]!['poseAt'] as num).toDouble());
                return _shot(
                  [floor, a.node],
                  _look(from, mid, 30),
                  w,
                  hh,
                  sky: _day,
                  look: _look3d,
                );
              },
            ),
      ]);
    }
    return;
  }
  if (_only == 'moves') {
    // Every move with its attack, run from the files' own data.
    final a = await _Actor.of(junoDesign);
    final h = a.height;
    for (var i = 0; i < energyMoveIds.length; i += 3) {
      await row(400, [
        for (final clip in energyMoveIds.skip(i).take(3))
          (
            '$clip: ${_fires[clip]!.$1} off ${a.info[clip]!['origin']} '
                '(${_fires[clip]!.$2})',
            1,
            (w, hh) async {
              final e = a.info[clip]!;
              final role = e['role'] as String;
              final wide = e['origin'] == 'palms';
              final t = role == 'recoil'
                  ? 0.1
                  : _fires[clip]!.$1.contains('ball')
                  ? (e['releaseAt'] as num) + 0.1
                  : (e['poseAt'] as num).toDouble();
              a.pose(clip, t);
              final cam = _look(
                Vector3(-5.2, h * 0.9, 3.6) * (wide ? 1.5 : 1),
                Vector3(0, h * 0.5, wide ? 2.0 : 1.3),
                30,
              );
              return _shot(
                [
                  nightFloor,
                  a.node,
                  ...await kit.effects(
                    a,
                    clip,
                    t,
                    cam,
                    reach: wide ? 5.0 : 3.0,
                    since: 1,
                  ),
                ],
                cam,
                w,
                hh,
                look: _look3d,
              );
            },
          ),
      ]);
    }
    return;
  }
  if (_only == 'gif') {
    // Moving pictures: each a run of clips with its attack, 15 a second.
    final a = await _Actor.of(junoDesign);
    final h = a.height;
    Future<void> gif(
      String name,
      List<(String, double)> run,
      Vector3 from,
      Vector3 at, {
      double reach = 5,
    }) async {
      const w = 480, hh = 270;
      final sprite = Sprite.blank(w, hh);
      sprite.frames.clear();
      final cam = _look(from, at, 30);
      var fired = -1.0;
      for (final (clip, seconds) in run) {
        final e = a.info[clip]!;
        for (var t = 0.0; t < seconds - 1e-6; t += 1 / 15) {
          a.pose(clip, e['role'] == 'hold' ? t % 0.4 : t);
          final img = await _shot(
            [
              _floor(0xFF2A2E38),
              a.node,
              ...await kit.effects(
                a,
                clip,
                t,
                cam,
                reach: reach,
                since: math.max(fired, 0),
              ),
            ],
            cam,
            w,
            hh,
            look: _look3d,
          );
          final px = (await img.toByteData())!;
          final cel = Uint32List(w * hh);
          for (var i = 0; i < cel.length; i++) {
            cel[i] =
                0xFF000000 |
                px.getUint8(i * 4) << 16 |
                px.getUint8(i * 4 + 1) << 8 |
                px.getUint8(i * 4 + 2);
          }
          sprite.frames.add(Frame([_fewColours(cel)], durationMs: 70));
        }
        // (how long the beam has been out when the next clip starts)
        final release = (e['releaseAt'] as num?)?.toDouble();
        fired = release != null ? seconds - release : fired + seconds;
      }
      File('$_out/$name.gif').writeAsBytesSync(spriteToGif(sprite));
    }

    await gif(
      'energy_wave',
      [
        ('energyCharge', 1.6),
        ('energyFire', 0.5),
        ('energyHold', 1.2),
        ('energyRecoil', 0.9),
      ],
      Vector3(-5.0, h * 0.9, 2.9),
      Vector3(0, h * 0.5, 1.5),
      reach: 3.6,
    );
    await gif(
      'energy_blast',
      [('energyBlast', 1.2)],
      Vector3(-5.0, h * 0.9, 2.9),
      Vector3(0, h * 0.5, 1.5),
      reach: 3.6,
    );
    await gif(
      'energy_origins',
      [
        ('energyHand', 1.6),
        ('energyFinger', 1.25),
        ('energyChest', 1.6),
        ('energyMouth', 1.6),
      ],
      Vector3(-5.0, h * 0.9, 2.9),
      Vector3(0, h * 0.5, 1.5),
      reach: 3.6,
    );
    return;
  }
  if (_only == 'bases') {
    // Every base: the cupped charge, the two-hand push, the finger, the
    // chest and the mouth, each with its attack.
    const shown = [
      ('energyCharge', 1.3),
      ('energyHold', 0.1),
      ('energyHand', 0.9),
      ('energyFinger', 0.7),
      ('energyChest', 0.95),
      ('energyMouth', 0.74),
    ];
    for (final (name, design) in equipBases) {
      final a = await _Actor.of(design);
      final h = a.height;
      final marks = [
        for (final e in a.info.entries)
          if (e.value['fits'] == false) '${e.key} ${e.value['why']}',
      ];
      await row(250, [
        for (final (clip, t) in shown)
          (
            clip == shown.first.$1
                ? '$name${marks.isEmpty ? '' : '  MARKED: ${marks.join(', ')}'}'
                : clip,
            1,
            (w, hh) async {
              a.pose(clip, t);
              final cam = _look(
                Vector3(-3.6, h * 0.8, 3.2),
                Vector3(0, h * 0.52, 0.75),
                30,
              );
              return _shot(
                [
                  floor,
                  a.node,
                  ...await kit.effects(
                    a,
                    clip,
                    t,
                    cam,
                    reach: 1.6,
                    since: 1,
                    fires: clip == 'energyHold'
                        ? const ('beam_medium', 'azure')
                        : null,
                  ),
                ],
                cam,
                w,
                hh,
                sky: _day,
                look: _look3d,
              );
            },
          ),
      ]);
    }
    return;
  }
}
