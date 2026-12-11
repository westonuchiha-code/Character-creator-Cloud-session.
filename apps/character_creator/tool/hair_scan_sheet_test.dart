// Hair scan sheet (third-person back, back 3/4 above, top-down, side): one hair style per picture, big, on a base
// character, the head from the front, a 3/4 view, the side, the back and
// from below, in the PS1 look then the clean one, at most four cells to
// a row (so it can be looked at zoomed in, a view at a time).
//
//   cd apps/character_creator && flutter test tool/hair_scan_sheet_test.dart --dart-define=OUT=/some/dir --dart-define=HAIRS=pompadour,victoryRolls
//
// Options (all --dart-define=...):
//   OUT=dir               the folder the pictures go in (one <hair>.png each)
//   HAIRS=pompadour,twa   hair part ids (default: every registered style)
//   CAST=Juno,Kei         base characters (default: Juno)
//   LOOKS=ps1,clean       FacetLook names (the default)
//   CELL=192              a picture's size on the sheet (drawn at twice it)
//   VIEWS=front,side      views to draw (default: front, 3/4, side, back, below)
//   PER_ROW=4             cells to a row
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:character_creator/src/render.dart';
import 'package:character_kit/facet.dart';
import 'package:engine3d/engine3d.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

const _outDir = String.fromEnvironment('OUT', defaultValue: 'hair_polish');
const _hairs = String.fromEnvironment('HAIRS');
const _cast = String.fromEnvironment('CAST', defaultValue: 'Juno');
const _looks = String.fromEnvironment('LOOKS', defaultValue: 'clean');
const _cell = int.fromEnvironment('CELL', defaultValue: 320);
const _viewNames = String.fromEnvironment('VIEWS');
const _perRow = int.fromEnvironment('PER_ROW', defaultValue: 4);

const _gap = 4, _head = 24, _label = 18, _margin = 8;
const _bg = 0xFF3A3F47;

// (Name, turn round the character, pitch: below looks up.)
const _allViews = [
  ('back', math.pi, -0.03),
  ('back 3/4 above', math.pi + 0.5, -0.32),
  ('top-down', math.pi, -1.45),
  ('side', math.pi / 2, -0.03),
  // (Only when asked for by name; spaces as underscores.)
  ('front', 0.0, -0.03),
  ('front 3/4', 0.5, -0.12),
];

final _views = _viewNames.isEmpty
    ? _allViews.take(4).toList()
    : [
        for (final n in _viewNames.split(','))
          _allViews.firstWhere((v) => v.$1.replaceAll(' ', '_') == n),
      ];

/// The head and what hangs from it to the shoulders, from [yaw]/[pitch].
Camera _headCamera(FacetSpec s, double yaw, double pitch, {double fov = 26}) {
  final hh = s.head.height;
  final target = Vector3(0, s.height - hh * 0.5, 0);
  final span = hh * 2.0;
  final dist = span / 2 / math.tan(fov / 2 * math.pi / 180);
  final cam = Camera(yaw: yaw, pitch: pitch, fov: fov);
  cam.position = target - cam.forward * dist;
  return cam;
}

TextPainter _text(String s, double size, {double? maxWidth}) => TextPainter(
  text: TextSpan(
    text: s,
    style: TextStyle(
      fontFamily: 'Inter',
      fontSize: size,
      color: const Color(0xFFF2F2F4),
    ),
  ),
  textDirection: TextDirection.ltr,
)..layout(maxWidth: maxWidth ?? double.infinity);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('hair scan sheet', () async {
    final watch = Stopwatch()..start();
    final l = FontLoader('Inter');
    for (final path in [
      '/usr/share/fonts/opentype/inter/Inter-Regular.otf',
      r'C:\Windows\Fonts\segoeui.ttf',
    ]) {
      final f = File(path);
      if (!f.existsSync()) continue;
      l.addFont(Future.value(ByteData.sublistView(f.readAsBytesSync())));
      break;
    }
    await l.load();

    final hairs = _hairs.isEmpty
        ? [for (final p in FacetParts.inSlot(PartSlot.hair)) p.id]
        : _hairs.split(',');
    final cast = _cast.split(',');
    final looks = [for (final n in _looks.split(',')) FacetLook.named(n)];
    final stage = _cell * 2;
    final rowsPerBlock = (_views.length + _perRow - 1) ~/ _perRow;
    final blockH = _head + rowsPerBlock * (_cell + _label + _gap);
    final width = _margin * 2 + _perRow * (_cell + _gap) - _gap;
    final height = _margin + cast.length * looks.length * blockH;
    final r = Renderer();
    Directory(_outDir).createSync(recursive: true);
    for (final hair in hairs) {
      final rec = ui.PictureRecorder();
      final canvas = ui.Canvas(rec)
        ..drawRect(
          ui.Rect.fromLTWH(0, 0, width.toDouble(), height.toDouble()),
          ui.Paint()..color = const ui.Color(0xFF1C1F24),
        );
      final keep = <ui.Image>[];
      for (final (ci, who) in cast.indexed) {
        final d = facetBaseDesigns
            .firstWhere((d) => d.name == who)
            .copyWith(hair: hair);
        for (final (li, look) in looks.indexed) {
          final by = (_margin + (ci * looks.length + li) * blockH).toDouble();
          _text(
            '${FacetParts.hair(hair)?.label ?? hair} ($hair): $who, '
            '${look.label}',
            13,
            maxWidth: width - 2.0 * _margin,
          ).paint(canvas, ui.Offset(_margin.toDouble(), by + 4));
          final model = FacetModel.build(d.toSpec(), look);
          final c = await instantiateFacet(model);
          relaxArms(c);
          final scene = Scene(sky: _bg, fogNear: 50, fogFar: 90)
            ..root.add(c.root);
          final o = look.render.copyWith(fog: false);
          for (final (k, (name, yaw, pitch)) in _views.indexed) {
            final pr = ui.PictureRecorder();
            r.paint(
              ui.Canvas(pr),
              ui.Size(stage + 0.0, stage + 0.0),
              scene,
              _headCamera(model.spec, yaw, pitch),
              o,
            );
            final pic = pr.endRecording();
            final img = await pic.toImage(stage, stage);
            pic.dispose();
            keep.add(img);
            final x = (_margin + (k % _perRow) * (_cell + _gap)).toDouble();
            final y = by + _head + (k ~/ _perRow) * (_cell + _label + _gap);
            _text(name, 11).paint(canvas, ui.Offset(x, y + 2));
            canvas.drawImageRect(
              img,
              ui.Rect.fromLTWH(0, 0, stage + 0.0, stage + 0.0),
              ui.Rect.fromLTWH(x, y + _label, _cell + 0.0, _cell + 0.0),
              ui.Paint()..filterQuality = ui.FilterQuality.medium,
            );
          }
          r.clearCache();
          c.dispose();
        }
      }
      final pic = rec.endRecording();
      final sheet = await pic.toImage(width, height);
      final png = await sheet.toByteData(format: ui.ImageByteFormat.png);
      final out = File('$_outDir/$hair.png');
      out.writeAsBytesSync(png!.buffer.asUint8List());
      for (final i in keep) {
        i.dispose();
      }
      sheet.dispose();
      pic.dispose();
    }
    // ignore: avoid_print
    print(
      '${hairs.length} styles x ${cast.length} characters x '
      '${looks.length} looks x ${_views.length} views -> $_outDir '
      '(${watch.elapsed.inSeconds} s)',
    );
  }, timeout: const Timeout(Duration(minutes: 60)));
}
