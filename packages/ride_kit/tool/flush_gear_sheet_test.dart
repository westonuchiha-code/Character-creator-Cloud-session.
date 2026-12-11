// Pictures for the gear flush fixes: weapons and ride presets, each from
// its worst view (the one with the most wrong pixels), the wrong pixels
// in magenta, and from the side (<name>_look.png). One run draws one
// state into OUT/<MODE>/ (PNGs per model, numbers.tsv: name, per 10000
// over all views, the worst view's per 10000).
// The views are kept in OUT/views.tsv by the first run, so a later run
// (the other state) draws the same ones. A script puts them side by side.
//
//   flutter test tool/flush_gear_sheet_test.dart \
//     --dart-define=OUT=... --dart-define=MODE=before|after
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:character_kit/facet.dart';
import 'package:engine3d/engine3d.dart';
import 'package:engine3d/flush_check.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ride_kit/ride_kit.dart';

const _weapons = [
  'glassPaddle',
  'sevenBranch',
  'kopis',
  'twinFang',
  'crescentSabre',
  'knuckleCleaver',
  'basketBlade',
];
const _rides = ['Bubblegum Pop'];
const _cell = 240;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const outRoot = String.fromEnvironment('OUT', defaultValue: 'build/gear');
  const mode = String.fromEnvironment('MODE', defaultValue: 'after');
  test('gear flush sheet', () async {
    final out = '$outRoot/$mode';
    Directory(out).createSync(recursive: true);
    final viewsFile = File('$outRoot/views.tsv');
    final views = <String, int>{
      if (viewsFile.existsSync())
        for (final l in viewsFile.readAsLinesSync())
          if (l.contains('\t')) l.split('\t')[0]: int.parse(l.split('\t')[1]),
    };
    final numbers = StringBuffer();
    final r = Renderer();
    final vs = flushViews();

    Future<FlushFrame> draw(
      String name,
      Scene scene,
      Node subject,
      int k,
    ) async {
      final (yaw, pitch) = vs[k];
      final cam = flushCamera(visibleBounds(subject)!, yaw, pitch);
      final rec = ui.PictureRecorder();
      final canvas = ui.Canvas(rec)
        ..drawRect(
          ui.Rect.fromLTWH(0, 0, _cell.toDouble(), _cell.toDouble()),
          ui.Paint()..color = const ui.Color(0xFF8C8C96),
        );
      final f = flushFrame(r, scene, cam, _cell, canvas: canvas);
      final p = ui.Paint()..color = const ui.Color(0xFFFF00FF);
      for (var i = 0; i < f.wrong.length; i++) {
        if (f.wrong[i] == 0) continue;
        canvas.drawRect(
          ui.Rect.fromLTWH(
            (i % _cell).toDouble(),
            (i ~/ _cell).toDouble(),
            1,
            1,
          ),
          p,
        );
      }
      final img = await rec.endRecording().toImage(_cell, _cell);
      final b = await img.toByteData(format: ui.ImageByteFormat.png);
      File('$out/$name.png').writeAsBytesSync(Uint8List.sublistView(b!));
      img.dispose();
      return f;
    }

    Future<void> shoot(String name, Scene scene, Node subject) async {
      final all = flushCheck(name, scene, subject: subject);
      final k = views.putIfAbsent(name, () => all.worstView);
      // (And from the side, a little above: how it looks.)
      await draw('${name}_look', scene, subject, 4);
      final f = await draw(name, scene, subject, k);
      numbers.writeln(
        '$name\t${all.per10k.toStringAsFixed(1)}\t'
        '${f.per10k.toStringAsFixed(0)}',
      );
    }

    for (final id in _weapons) {
      final w = await instantiateWeapon(buildWeaponModel(WeaponDesign(id))!);
      await shoot(id, Scene(sky: 0xFF000000)..root.add(w.node), w.node);
      w.dispose();
    }
    for (final type in RideKit.types.values) {
      for (final d in type.presets) {
        if (!_rides.contains(d.name)) continue;
        final ride = await buildRide(d);
        await shoot(
          d.name,
          Scene(sky: 0xFF000000)..root.add(ride.root),
          ride.root,
        );
        ride.dispose();
      }
    }
    File('$out/numbers.tsv').writeAsStringSync(numbers.toString());
    viewsFile.writeAsStringSync(
      [for (final e in views.entries) '${e.key}\t${e.value}'].join('\n'),
    );
  }, timeout: const Timeout(Duration(minutes: 10)));
}
