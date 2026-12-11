// Dialogue-box and menu portraits of a character: a face (head and
// shoulders) and a bust (to mid-chest) for every mood (plus neutral),
// transparent background, one fixed camera (square-on, slightly turned)
// and light, in the PS1 and clean looks. Writes <OUT>/<name>/index.json
// (mood -> file, per look and size) and contact sheets of the moods.
//
//   cd apps/character_creator && flutter test tool/portraits_test.dart
//     --dart-define=CHAR=Juno --dart-define=OUT=/some/dir
//     [--dart-define=MOODS=joy,panic] [--dart-define=LOOK=ps1,clean]
//     [--dart-define=SIZES=256,128]
//
// CHAR: a design .json path, a Locker preset name, or Juno / Kei / Bo
// (several, comma separated). SIZES are face sides in pixels (the bust is
// 1.5 times as tall). LOOK: ps1, clean (default both). LOCKER= points at
// another Asset Locker folder.
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:character_kit/facet.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'portraits_lib.dart';

const _char = String.fromEnvironment('CHAR', defaultValue: 'Juno,Kei,Bo');
const _out = String.fromEnvironment('OUT', defaultValue: 'portraits');
const _moods = String.fromEnvironment('MOODS');
const _looks = String.fromEnvironment('LOOK', defaultValue: 'ps1,clean');
const _sizes = String.fromEnvironment('SIZES', defaultValue: '256');
const _locker = String.fromEnvironment('LOCKER');

const _perRow = 6;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('portraits', () async {
    final l = FontLoader('Sheet');
    final f = File(r'C:\Windows\Fonts\arial.ttf');
    if (f.existsSync()) {
      l.addFont(Future.value(ByteData.sublistView(f.readAsBytesSync())));
    }
    await l.load();

    final want = _moods.isEmpty
        ? null
        : _moods.split(',').map((s) => s.trim()).toList();
    final moods = <Mood?>[
      if (want == null || want.contains('neutral')) null,
      for (final m in Mood.values)
        if (want == null || want.contains(m.name)) m,
    ];
    final looks = [
      for (final n in _looks.split(',')) FacetLook.named(n.trim()),
    ];
    final sizes = [for (final s in _sizes.split(',')) int.parse(s.trim())];

    for (final ref in _char.split(',').map((s) => s.trim())) {
      final (design, name) = findCharacter(
        ref,
        lockerDir: _locker.isEmpty ? null : _locker,
      );
      final dir = '$_out/$name';
      Directory(dir).createSync(recursive: true);
      final index = <String, Object?>{
        'character': name,
        'camera': {'yaw': portraitYaw, 'background': 'transparent'},
        'looks': <String, Object?>{},
      };
      final sheets = <String, List<List<ui.Image>>>{};
      for (final look in looks) {
        final rig = await PortraitRig.build(design, look);
        final byKey = <String, Map<String, String>>{};
        final cells = <List<ui.Image>>[[], []];
        for (final m in moods) {
          final id = m?.name ?? 'neutral';
          await rig.setMood(m);
          for (final s in sizes) {
            for (final (kind, w, h) in [
              ('face', s, s),
              ('bust', s, (s * bustAspect).round()),
            ]) {
              final img = await rig.shot(bust: kind == 'bust', w: w, h: h);
              final rel = '${look.name}/${kind}_${s}_$id.png';
              File('$dir/$rel')
                ..createSync(recursive: true)
                ..writeAsBytesSync(await rig.png(img));
              byKey['${kind}_$s'] = {...?byKey['${kind}_$s'], id: rel};
              if (s == sizes.first) {
                cells[kind == 'face' ? 0 : 1].add(img);
              } else {
                img.dispose();
              }
            }
          }
        }
        (index['looks'] as Map)[look.name] = {
          for (final e in byKey.entries) e.key: e.value,
        };
        sheets[look.name] = cells;
        rig.dispose();
      }
      File(
        '$dir/index.json',
      ).writeAsStringSync(const JsonEncoder.withIndent('  ').convert(index));
      await _contact('$dir/contact_face.png', name, moods, sheets, 0);
      await _contact('$dir/contact_bust.png', name, moods, sheets, 1);
      for (final v in sheets.values) {
        for (final row in v) {
          for (final i in row) {
            i.dispose();
          }
        }
      }
    }
  }, timeout: const Timeout(Duration(minutes: 30)));
}

void _label(ui.Canvas c, String s, double x, double y, double size) {
  final p =
      (ui.ParagraphBuilder(
              ui.ParagraphStyle(fontFamily: 'Sheet', fontSize: size),
            )
            ..pushStyle(ui.TextStyle(color: const ui.Color(0xFFF2F2F4)))
            ..addText(s))
          .build()
        ..layout(const ui.ParagraphConstraints(width: 400));
  c.drawParagraph(p, ui.Offset(x, y));
}

/// The moods in a grid per look (six to a row), looks side by side, on a
/// grey ground so the transparent edges show.
Future<void> _contact(
  String path,
  String name,
  List<Mood?> moods,
  Map<String, List<List<ui.Image>>> sheets,
  int which,
) async {
  final first = sheets.values.first[which].first;
  const cw = 160.0, lab = 20.0, head = 36.0, gap = 12.0;
  final ch = cw * first.height / first.width;
  final rows = (moods.length / _perRow).ceil();
  const blockW = _perRow * cw;
  final w = sheets.length * (blockW + gap) + gap;
  final h = head + rows * (ch + lab) + gap;
  final rec = ui.PictureRecorder();
  final c = ui.Canvas(rec)
    ..drawRect(
      ui.Rect.fromLTWH(0, 0, w, h),
      ui.Paint()..color = const ui.Color(0xFF7C8088),
    );
  for (final (k, e) in sheets.entries.indexed) {
    final x0 = gap + k * (blockW + gap);
    _label(c, '$name  -  ${e.key}', x0, 6, 22);
    for (final (i, img) in e.value[which].indexed) {
      final x = x0 + (i % _perRow) * cw, y = head + (i ~/ _perRow) * (ch + lab);
      c.drawImageRect(
        img,
        ui.Rect.fromLTWH(0, 0, img.width.toDouble(), img.height.toDouble()),
        ui.Rect.fromLTWH(x, y, cw, ch),
        ui.Paint()..filterQuality = ui.FilterQuality.medium,
      );
      _label(c, moods[i]?.name ?? 'neutral', x + 3, y + ch + 2, 13);
    }
  }
  final img = await rec.endRecording().toImage(w.round(), h.round());
  final png = await img.toByteData(format: ui.ImageByteFormat.png);
  File(path).writeAsBytesSync(png!.buffer.asUint8List());
  img.dispose();
}
