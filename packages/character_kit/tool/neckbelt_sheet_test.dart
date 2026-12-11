// Close-up sheets of where clothes meet the body: the neck under each
// collar with a choker on it, necklaces of each length, the trouser
// hems over the shoes, and belts on the waistband.
//
//   flutter test tool/neckbelt_sheet_test.dart --dart-define=OUT=/some/dir
//       (--dart-define=SET=neck|necklace|ankle|belt|juno
//        --dart-define=NAME=after)
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:character_kit/facet.dart';
import 'package:engine3d/engine3d.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

const cellW = 150.0, cellH = 150.0, labelH = 26.0;
const sky = 0xFF8C8C96;

Camera _orbit(Vector3 t, double deg, double dist, double lift) {
  final a = deg * math.pi / 180;
  return Camera(
    position: t + Vector3(math.sin(a) * dist, lift, math.cos(a) * dist),
    yaw: a,
    pitch: -math.atan2(lift, dist),
    fov: 30,
  );
}

/// A cell: its label, the design, where to look (a height on the
/// figure), how far off, from what height over it, and the angles.
typedef Shot = (
  String,
  CharacterDesign,
  double Function(FacetSpec),
  double,
  double,
  List<double>,
);

List<CharacterDesign> get _bodies => [
  ...facetBaseDesigns,
  CharacterDesign.random(17).copyWith(name: 'Rookie 2'),
];

CharacterDesign _neck(CharacterDesign d, String? part) => d.copyWith(
  accessories: {
    for (final e in d.accessories.entries)
      if (e.key != PartSlot.neck) e.key: e.value,
    PartSlot.neck: ?part,
  },
  necklaces: const [],
);

CharacterDesign _waist(CharacterDesign d, String? part) => d.copyWith(
  accessories: {
    for (final e in d.accessories.entries)
      if (e.key != PartSlot.waist) e.key: e.value,
    PartSlot.waist: ?part,
  },
);

double _neckAt(FacetSpec s) => s.neckY - 0.01;
double _chestAt(FacetSpec s) => s.chestY + 0.04;
double _ankleAt(FacetSpec s) => s.shoeH * 0.8;
double _waistAt(FacetSpec s) => s.spineY - 0.03;

List<Shot> _set(String set) {
  final out = <Shot>[];
  switch (set) {
    case 'neck':
      const tops = [
        'tee_boxy_oversized',
        'knit_crewneck_chunky',
        'hoodie_pullover_kangaroo',
        'shirt_chambray_button',
        'jacket_track_stripe',
        'jersey_hockey',
      ];
      for (final b in _bodies) {
        for (final t in tops) {
          final d = _neck(b.copyWith(top: t), 'neck_choker_spiked');
          out.add(('${b.name} · $t', d, _neckAt, 0.75, 0.1, [0, 40]));
        }
      }
    case 'collar':
      // The stand collars with a choker on (their front opens), then
      // Juno's with nothing at the neck (zipped as ever) and with chains.
      const tops = [
        'jacket_track_stripe',
        'jacket_windbreaker_colourblock',
        'jacket_crop_denim',
        'jacket_crop_bomber',
        'jacket_crop_track',
        'jacket_crop_puffer',
      ];
      for (final b in _bodies) {
        for (final t in tops) {
          final d = _neck(b.copyWith(top: t), 'neck_choker_spiked');
          out.add(('${b.name} · $t', d, _neckAt, 0.75, 0.1, [0, 40]));
        }
      }
      for (final t in tops) {
        final d = _neck(junoDesign.copyWith(top: t), null);
        out.add(('Juno · $t · none', d, _neckAt, 0.75, 0.1, [0, 40]));
      }
      for (final t in tops) {
        final d = _neck(junoDesign.copyWith(top: t), null).copyWith(
          necklaces: const [
            Necklace(length: NecklaceLength.collarbone, thickness: 0.5),
          ],
        );
        out.add(('Juno · $t · chain', d, _neckAt, 0.85, 0.1, [0, 40]));
      }
    case 'necklace':
      const necks = [
        'neck_choker_spiked',
        'neck_choker_flower',
        'neck_choker_tattoo',
      ];
      for (final b in _bodies) {
        for (final t in ['knit_crewneck_chunky', 'jacket_track_stripe']) {
          for (final n in necks) {
            final d = _neck(b.copyWith(top: t), n);
            out.add(('${b.name} · $t · $n', d, _neckAt, 0.75, 0.1, [0, 40]));
          }
          final d = b.copyWith(
            top: t,
            accessories: {
              for (final e in b.accessories.entries)
                if (e.key != PartSlot.neck) e.key: e.value,
            },
            necklaces: const [
              Necklace(length: NecklaceLength.collarbone, thickness: 0.5),
              Necklace(length: NecklaceLength.midChest, pendant: 'peace'),
            ],
          );
          out.add(('${b.name} · $t · chains', d, _chestAt, 0.8, 0.1, [0, 40]));
        }
      }
    case 'ankle':
      const bottoms = [
        'pants_cargo_baggy',
        'jeans_baggy_wide',
        'pants_parachute_shiny',
        'jeans_flared',
        'overalls_denim_baggy',
        'pants_jogger_cuffed',
      ];
      const shoes = [
        'skate',
        'platform',
        'shoe_sneaker_white_chunky',
        'shoe_skate_puffy',
        'shoe_work_boot_timber',
      ];
      for (final b in _bodies) {
        for (final bt in bottoms) {
          for (final sh in shoes) {
            final d = b.copyWith(bottom: bt, shoes: sh);
            out.add(('${b.name} · $bt · $sh', d, _ankleAt, 0.7, 0.05, [0, 50]));
          }
        }
      }
    case 'belt':
      const bottoms = [
        'pants_cargo_baggy',
        'jeans_skinny',
        'pants_jogger_cuffed',
        'shorts_skater_baggy',
        'skirt_pleated_mini',
        'skirt_long_flowy',
      ];
      for (final b in _bodies) {
        for (final bt in bottoms) {
          for (final belt in ['belt_studded', 'belt_star_buckle']) {
            final d = _waist(b.copyWith(top: 'top_crop_tee', bottom: bt), belt);
            out.add((
              '${b.name} · $bt · $belt',
              d,
              _waistAt,
              0.7,
              0.05,
              [0, 40],
            ));
          }
        }
        for (final t in ['tee_boxy_oversized', 'knit_crewneck_chunky']) {
          final d = _waist(
            b.copyWith(top: t, bottom: 'pants_cargo_baggy'),
            'chain_wallet_double',
          );
          out.add(('${b.name} · $t · chains', d, _waistAt, 0.8, 0.05, [0, 40]));
        }
      }
    case 'shoes':
      // Every shoe under the trousers that come down onto them.
      final shoes = [for (final p in FacetParts.inSlot(PartSlot.shoes)) p.id];
      for (final b in _bodies) {
        for (final bt in ['pants_cargo_baggy', 'jeans_baggy_wide']) {
          for (final sh in shoes) {
            final d = b.copyWith(bottom: bt, shoes: sh);
            out.add(('${b.name} · $bt · $sh', d, _ankleAt, 0.7, 0.05, [0, 50]));
          }
        }
      }
    case 'own':
      // A character of the owner's, read (never written) from the
      // creator's saves: --dart-define=OWN=path/to/characters.json.
      const path = String.fromEnvironment('OWN');
      final list =
          (jsonDecode(File(path).readAsStringSync()) as Map)['characters']
              as List;
      for (final j in list) {
        final b = CharacterDesign.fromJson(j);
        out
          ..add((b.name, b, (s) => s.height * 0.5, 2.6, 0.3, [0, 35]))
          ..add(('${b.name} neck', b, _neckAt, 0.75, 0.1, [0, 40]))
          ..add(('${b.name} ankles', b, _ankleAt, 0.8, 0.3, [0, 50]))
          ..add(('${b.name} waist', b, _waistAt, 0.8, 0.1, [0, 40]));
        for (final sh in FacetParts.inSlot(PartSlot.shoes)) {
          final d = b.copyWith(shoes: sh.id);
          out.add(('${b.name} · ${sh.id}', d, _ankleAt, 0.8, 0.3, [0, 50]));
        }
      }
    case 'gaps':
      // The combinations the ankle check found a gap in, standing.
      final byName = {for (final b in _bodies) b.name: b};
      for (final (b, bt, sh) in const [
        ('Kei', 'baggyPants', 'shoe_skate_mid'),
        ('Kei', 'baggyPants', 'shoe_work_boot_timber'),
        ('Kei', 'baggyPants', 'shoe_platform_hi_quilted'),
        ('Kei', 'baggyPants', 'skate'),
        ('Bo', 'pants_cargo_baggy', 'shoe_platform_hi_quilted'),
        ('Bo', 'jeans_baggy_wide', 'shoe_skate_suede_low'),
        ('Bo', 'overalls_denim_baggy', 'shoe_platform_hi_quilted'),
        ('Bo', 'pants_cargo_baggy', 'shoe_skate_suede_low'),
        ('Juno', 'jeans_flared', 'shoe_platform_hi_quilted'),
        ('Kei', 'pants_cargo_baggy', 'skate'),
        ('Rookie 2', 'pants_cargo_baggy', 'shoe_skate_puffy'),
        ('Juno', 'pants_cargo_baggy', 'shoe_grind_plate'),
      ]) {
        final d = byName[b]!.copyWith(bottom: bt, shoes: sh);
        out.add(('$b · $bt · $sh', d, _ankleAt, 0.8, 0.3, [0, 50]));
      }
    case 'juno':
      final d = junoDesign;
      out
        ..add(('Juno', d, (s) => s.height * 0.55, 2.8, 0.05, [0, 35]))
        ..add(('Juno neck', d, _neckAt, 0.75, 0.1, [0, 40]))
        ..add(('Juno ankles', d, _ankleAt, 0.7, 0.05, [0, 50]));
  }
  return out;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const out = String.fromEnvironment('OUT', defaultValue: '.');
  const set = String.fromEnvironment('SET', defaultValue: 'neck');
  const name = String.fromEnvironment('NAME', defaultValue: 'sheet');
  test('neck and belt sheet', () async {
    final l = FontLoader('Inter');
    var f = File('/usr/share/fonts/opentype/inter/Inter-Regular.otf');
    if (!f.existsSync()) f = File('C:/Windows/Fonts/segoeui.ttf');
    if (f.existsSync()) {
      l.addFont(Future.value(ByteData.sublistView(f.readAsBytesSync())));
    }
    await l.load();
    final shots = [
      for (final sh in _set(set))
        if (sh.$2.validate().isEmpty) sh,
    ];
    final perRow = set == 'ankle' || set == 'shoes' ? 6 : 6;
    final views = shots.first.$6.length;
    final cols = perRow * views;
    final rows = (shots.length / perRow).ceil();
    final w = cellW * cols, h = rows * (cellH + labelH);
    final rec = ui.PictureRecorder();
    final canvas = ui.Canvas(rec);
    canvas.drawRect(
      ui.Rect.fromLTWH(0, 0, w, h),
      ui.Paint()..color = const ui.Color(0xFF16161C),
    );
    final r = Renderer();
    final look = FacetLook.values.byName(
      const String.fromEnvironment('LOOK', defaultValue: 'clean'),
    );
    final o = look.render.copyWith(fog: false);
    for (final (i, (label, d, at, dist, lift, angles)) in shots.indexed) {
      final spec = d.toSpec();
      final c = await buildFacet(spec, look: look);
      c.restPose();
      for (final (j, sgn) in [('L', 1.0), ('R', -1.0)]) {
        c.joints['upperArm$j']!.rotation = Quaternion.axisAngle(
          Vector3(0, 0, 1),
          sgn * 14 * math.pi / 180,
        );
      }
      updateSkins(c.root);
      final scene = Scene(
        sky: sky,
        ambient: 0xFFB4B4B8,
        sunDirection: Vector3(0.45, -0.6, -0.66),
        sunColor: 0xFF5C5A54,
        fogNear: 50,
        fogFar: 90,
      )..root.add(c.root);
      final target = Vector3(0, at(spec), 0);
      final col = i % perRow, row = i ~/ perRow;
      for (final (j, deg) in angles.indexed) {
        final x = (col * views + j) * cellW;
        final y = row * (cellH + labelH) + labelH;
        canvas.save();
        canvas.translate(x, y);
        canvas.clipRect(const ui.Rect.fromLTWH(0, 0, cellW - 2, cellH - 2));
        r.paint(
          canvas,
          const ui.Size(cellW - 2, cellH - 2),
          scene,
          _orbit(target, deg, dist, lift),
          o,
        );
        canvas.restore();
      }
      final pb =
          ui.ParagraphBuilder(
              ui.ParagraphStyle(fontFamily: 'Inter', fontSize: 10),
            )
            ..pushStyle(ui.TextStyle(color: const ui.Color(0xFFF2F2F4)))
            ..addText(label);
      final p = pb.build()
        ..layout(ui.ParagraphConstraints(width: cellW * views - 8));
      canvas.drawParagraph(
        p,
        ui.Offset(col * views * cellW + 4, row * (cellH + labelH) + 1),
      );
      r.clearCache();
      c.dispose();
    }
    final img = await rec.endRecording().toImage(w.round(), h.round());
    final png = await img.toByteData(format: ui.ImageByteFormat.png);
    Directory(out).createSync(recursive: true);
    File('$out/$name.png').writeAsBytesSync(png!.buffer.asUint8List());
    // ignore: avoid_print
    print('${shots.length} shots -> $out/$name.png');
  }, timeout: const Timeout(Duration(minutes: 30)));
}
