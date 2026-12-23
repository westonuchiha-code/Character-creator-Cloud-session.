// Review sheets of the painted look (master list 10n): characters in the
// look they have and in the painted one side by side, each drawn from
// its exported .glb read back (the Creator's own export job), on the
// graphics card.
//
//   flutter test --enable-impeller --enable-flutter-gpu \
//     tool/painted_look_sheet_test.dart --dart-define=OUT=/some/dir \
//     [--dart-define=SHEETS=early,bodies,outfits,faces,pages]
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:character_creator/src/render.dart';
import 'package:character_kit/facet.dart';
import 'package:engine3d/engine3d.dart';
import 'package:engine3d/gpu.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

const _out = String.fromEnvironment('OUT', defaultValue: 'build/painted');
const _sheets = String.fromEnvironment('SHEETS', defaultValue: 'early');
const _lookName = String.fromEnvironment('LOOK', defaultValue: 'clean');

/// Cast characters for the faces sheet (other eyes, skins, beards).
const _faceCastNames = String.fromEnvironment(
  'CAST',
  defaultValue: 'Cola,Lima,Root',
);
final _faceCast = _faceCastNames.split(',');

/// Cast characters for the outfits sheets.
const _outfitCast = String.fromEnvironment(
  'OUTFITS',
  defaultValue:
      'Root,Ginger,Grape,Cherry,Volt,Zest,'
      'Midnight,Doc,Mallow,Hush,Hibiscus,Comet',
);

const _bg = 0xFF3A3F47;
const _gap = 8, _labelH = 26, _top = 54;

final _look = FacetLook.named(_lookName);

Map<String, Object?> _json(Uint8List glb) {
  final len = ByteData.sublistView(glb).getUint32(12, Endian.little);
  return jsonDecode(utf8.decode(glb.sublist(20, 20 + len)))
      as Map<String, Object?>;
}

Uint8List _image(Map<String, Object?> json, Uint8List glb, int i) {
  final len = ByteData.sublistView(glb).getUint32(12, Endian.little);
  final bin = 20 + len + 8;
  final im = (json['images'] as List)[i] as Map;
  final v = (json['bufferViews'] as List)[im['bufferView'] as int] as Map;
  final off = bin + ((v['byteOffset'] as int?) ?? 0);
  return glb.sublist(off, off + (v['byteLength'] as int));
}

Node? _find(Node n, String name) {
  if (n.name == name && n.mesh != null) return n;
  for (final c in n.children) {
    final f = _find(c, name);
    if (f != null) return f;
  }
  return null;
}

void _text(
  ui.Canvas c,
  String t,
  double x,
  double y,
  double w,
  double size, {
  bool centre = true,
}) {
  final tp = TextPainter(
    text: TextSpan(
      text: t,
      style: TextStyle(
        fontFamily: 'Inter',
        fontSize: size,
        fontWeight: FontWeight.bold,
        color: const Color(0xFFFFFFFF),
      ),
    ),
    textDirection: TextDirection.ltr,
    maxLines: 1,
    ellipsis: '…',
  )..layout(maxWidth: w);
  tp.paint(c, ui.Offset(centre ? x + (w - tp.width) / 2 : x, y));
}

/// What a tile shows of a character.
enum _View { body, back, face, faceSide, bust }

/// A tile: a design, drawn painted or not, a view, and the face picture
/// of the export to wear (null: the neutral one).
typedef _Tile = (String label, CharacterDesign d, _View view, String? face);

CharacterDesign _cast(String n) => castDesigns.firstWhere((d) => d.name == n);

CharacterDesign _painted(CharacterDesign d) =>
    d.copyWith(style: FacetStyle.painted);

final _glbs = <String, Uint8List>{};

/// A character's export: its model built and written as the Creator's
/// export job does (FULL=true: that job itself, with every game move
/// baked; else the same file without the clips and with the small set
/// of faces, which takes a fraction of the time).
const _full = bool.fromEnvironment('FULL');

Uint8List _glb(CharacterDesign d) => _glbs[jsonEncode(d.toJson())] ??= _full
    ? facetGlbJob((d.toJson(), _look.index))
    : exportFacetGlb(
        buildModelJob((d.toJson(), _look.index)),
        design: d.toJson(),
        faceSets: FaceSets.small,
      );

/// FAST=true: the stage's own character, not its export read back (for
/// trying things: a sheet in a fraction of the time).
const _fast = bool.fromEnvironment('FAST');

Future<Node> _node(_Tile t) async {
  final (_, d, _, face) = t;
  if (_fast) {
    final c = await instantiateFacet(buildModelJob((d.toJson(), _look.index)));
    relaxArms(c);
    if (face != null) {
      final mood = Mood.values.firstWhere((m) => 'mood_${m.name}' == face);
      await c.setFaceState(FaceState.mood(mood));
    }
    c.animate(0);
    return c.root;
  }
  final glb = _glb(d);
  final model = await loadGltfModel(glb, name: d.name);
  if (face != null) {
    final json = _json(glb);
    final faces = (json['extras'] as Map)['faces'] as Map;
    final textures = (faces['textures'] as Map).cast<String, int>();
    final texList = (json['textures'] as List).cast<Map>();
    final source = texList[textures[face]!]['source'] as int;
    final tex = await imageFromBytes(_image(json, glb, source));
    _find(model.node, 'mesh_face')!.material!.texture = tex;
  }
  return model.node;
}

Future<ui.Image> _shot(GpuRenderer r, _Tile t, int w, int h) async {
  final (_, d, view, _) = t;
  final node = await _node(t);
  final spec = d.toSpec();
  final hgt = spec.height, hh = spec.head.height;
  const fov = 24.0;
  final (target, span, yaw, pitch) = switch (view) {
    _View.body => (Vector3(0, hgt * 0.5, 0), hgt * 1.12, 0.42, -0.04),
    _View.back => (Vector3(0, hgt * 0.5, 0), hgt * 1.12, 2.6, -0.04),
    _View.face => (Vector3(0, hgt - hh * 0.5, 0), hh * 1.55, 0.3, -0.03),
    _View.faceSide => (Vector3(0, hgt - hh * 0.5, 0), hh * 1.55, 0.95, -0.03),
    _View.bust => (Vector3(0, hgt - hh * 1.25, 0), hh * 3.3, 0.38, -0.05),
  };
  final cam = Camera(yaw: yaw, pitch: pitch, fov: fov, near: 0.02);
  cam.position =
      target - cam.forward * (span / 2 / math.tan(fov / 2 * math.pi / 180));
  final scene = Scene(sky: _bg, fogNear: 50, fogFar: 90)..root.add(node);
  final img = await r.renderImage(
    scene,
    cam,
    _look.render.copyWith(fog: false),
    width: w,
    height: h,
  );
  r.clearCache();
  return img;
}

Future<void> _sheet(
  GpuRenderer r,
  String name,
  String title,
  List<List<_Tile>> rows, {
  int w = 300,
  int h = 420,
}) async {
  final cols = rows.fold(0, (n, row) => math.max(n, row.length));
  final width = _gap + cols * (w + _gap);
  final height = _top + rows.length * (h + _labelH + _gap) + _gap;
  final rec = ui.PictureRecorder();
  final canvas = ui.Canvas(rec)
    ..drawRect(
      ui.Rect.fromLTWH(0, 0, width.toDouble(), height.toDouble()),
      ui.Paint()..color = const ui.Color(0xFF1C1F24),
    );
  _text(canvas, title, 0, 14, width.toDouble(), 24);
  final keep = <ui.Image>[];
  for (final (ri, row) in rows.indexed) {
    for (final (ci, t) in row.indexed) {
      final img = await _shot(r, t, w, h);
      keep.add(img);
      final x = (_gap + ci * (w + _gap)).toDouble();
      final y = (_top + ri * (h + _labelH + _gap)).toDouble();
      canvas.drawImage(img, ui.Offset(x, y), ui.Paint());
      _text(canvas, t.$1, x, y + h + 3.0, w.toDouble(), 16);
    }
  }
  final pic = rec.endRecording();
  final out = await pic.toImage(width, height);
  final png = await out.toByteData(format: ui.ImageByteFormat.png);
  Directory(_out).createSync(recursive: true);
  File('$_out/$name.png').writeAsBytesSync(png!.buffer.asUint8List());
  for (final i in keep) {
    i.dispose();
  }
  // ignore: avoid_print
  print('-> $_out/$name.png');
}

/// A design's pair of tiles: as it is, and painted.
List<_Tile> _pair(String label, CharacterDesign d, _View v, [String? face]) => [
  ('$label: now', d, v, face),
  ('$label: painted', _painted(d), v, face),
];

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('painted look sheets', () async {
    final l = FontLoader('Inter');
    final f = File('/usr/share/fonts/opentype/inter/Inter-Bold.otf');
    if (f.existsSync()) {
      l.addFont(Future.value(ByteData.sublistView(f.readAsBytesSync())));
    }
    await l.load();
    expect(await GpuRenderer.prepare(), isTrue);
    final r = GpuRenderer();
    final which = _sheets.split(',').toSet();
    final juno = junoDesign, kei = keiDesign, bo = boDesign;
    CharacterDesign bare(CharacterDesign d, Underclothes u) =>
        bareBodyDesign(d, u);

    if (which.contains('early')) {
      final lima = _cast('Lima'), cola = _cast('Cola');
      await _sheet(
        r,
        'painted_1_early',
        'Painted look: each pair is the look now, then painted '
            '(drawn from the exported .glb)',
        [
          [
            ..._pair('Juno', juno, _View.body),
            ..._pair('Cola', cola, _View.body),
            ..._pair(
              'Juno bare',
              bare(juno, Underclothes.braAndUnderwear),
              _View.body,
            ),
          ],
          [
            ..._pair('Juno', juno, _View.face),
            ..._pair('Cola', cola, _View.face),
            ..._pair('Lima', lima, _View.face),
          ],
          [
            ..._pair('Lima', lima, _View.body),
            ..._pair(
              'Kei bare',
              bare(kei, Underclothes.boxerShorts),
              _View.body,
            ),
            ..._pair('Bo', bo, _View.body),
          ],
        ],
      );
    }
    if (which.contains('bodies')) {
      // Every body at its small, own and big size, and one with every
      // slider at its end, bare in underclothes: front, then back.
      final cols = <(String, CharacterDesign)>[
        for (final (body, name, under) in const [
          ('slim', 'Small frame', Underclothes.braAndUnderwear),
          ('lean', 'Large frame', Underclothes.boxerShorts),
          ('kid', 'Mini frame', Underclothes.vestAndShorts),
        ])
          for (final (size, p) in const [
            ('small', Proportions(height: 0.88, build: 0.88)),
            ('', Proportions()),
            ('big', Proportions(height: 1.1, build: 1.15)),
          ])
            (
              size.isEmpty ? name : '$name, $size',
              bare(
                facetBaseDesigns
                    .firstWhere((d) => d.body == body)
                    .copyWith(proportions: p),
                under,
              ),
            ),
        (
          'Sliders at their ends',
          bare(
            kei.copyWith(
              proportions: const Proportions(
                height: Proportions.max,
                head: Proportions.min,
                legs: Proportions.max,
                shoulders: Proportions.max,
                build: Proportions.min,
              ),
              tweaks: const BodyTweaks(
                torsoWidth: 1,
                torsoLength: 1,
                hips: -1,
                armWidth: -1,
                armLength: 1,
                hands: 1,
                legWidth: -1,
                feet: 1,
                neckLength: 1,
                neckWidth: -1,
              ),
            ),
            Underclothes.underwear,
          ),
        ),
      ];
      await _sheet(
        r,
        'painted_2_bodies',
        'Painted look: the bare body in underclothes on every frame and '
            'size (front, back), from the exported .glb',
        [
          for (final v in [_View.body, _View.back])
            [for (final (n, d) in cols) (n, _painted(d), v, null)],
        ],
        w: 210,
        h: 400,
      );
    }
    if (which.contains('outfits')) {
      final who = _outfitCast.split(',');
      await _sheet(
        r,
        'painted_3_outfits',
        'Painted look: clothes, hair and accessories as they are, painted '
            '(from the exported .glb)',
        [
          for (var i = 0; i < who.length; i += 6)
            [
              for (final n in who.skip(i).take(6))
                (n, _painted(_cast(n)), _View.body, null),
            ],
        ],
      );
      await _sheet(
        r,
        'painted_4_outfit_faces',
        'Painted look: the same characters close up',
        [
          for (var i = 0; i < who.length; i += 6)
            [
              for (final n in who.skip(i).take(6))
                (n, _painted(_cast(n)), _View.bust, null),
            ],
        ],
        h: 320,
      );
    }
    if (which.contains('moods')) {
      const moods = [
        null,
        'joy',
        'anger',
        'sadness',
        'surprise',
        'crying',
        'mischief',
        'flirtyWink',
      ];
      await _sheet(
        r,
        'painted_5_moods',
        'Painted faces can emote: a few moods, each its own picture in the '
            'exported .glb',
        [
          for (final (n, d) in [
            ('Juno', juno),
            ('Cola', _cast('Cola')),
            ('Bo', bo),
          ])
            [
              for (final m in moods)
                (
                  '$n: ${m ?? 'neutral'}',
                  _painted(d),
                  _View.face,
                  m == null ? null : 'mood_$m',
                ),
            ],
        ],
        w: 230,
        h: 230,
      );
    }
    if (which.contains('faces')) {
      final who = [
        ('Juno', juno),
        ('Kei', kei),
        ('Bo', bo),
        for (final n in _faceCast) (n, _cast(n)),
      ];
      await _sheet(
        r,
        'painted_faces',
        'Painted faces: the look now (top of each pair), painted (under it)',
        [
          for (var i = 0; i < who.length; i += 6)
            for (final painted in [false, true])
              [
                for (final (n, d) in who.skip(i).take(6))
                  (
                    painted ? '$n: painted' : '$n: now',
                    painted ? _painted(d) : d,
                    _View.face,
                    null,
                  ),
              ],
        ],
        w: 300,
        h: 300,
      );
    }
  }, timeout: const Timeout(Duration(minutes: 40)));
}
