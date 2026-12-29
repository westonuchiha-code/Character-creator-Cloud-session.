// Builds the race tracks: each one's Room Creator design, and its area
// exported as the game reads it.
//
//   flutter test tool/world_build/build_test.dart \
//     --dart-define=OUT=<folder for the exports> \
//     [--dart-define=TRACKS=switchback,ridge_run] [--dart-define=EXPORT=false]
//
// Designs go to tool/world_build/designs/ (only those under 1 MB are kept
// in git), exports to OUT (never in git).
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:character_kit/facet.dart' show FacetLook;
import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';

import 'kit_wishes.dart';
import 'race_tracks.dart';
import 'road_line.dart';
import 'to_design.dart';

const _out = String.fromEnvironment('OUT');
const _only = String.fromEnvironment('TRACKS');
const _openOnly = bool.fromEnvironment('OPEN_ONLY');
const _export = bool.fromEnvironment('EXPORT', defaultValue: true);

void main() {
  for (final make in [switchback, ridgeRun]) {
    final t = make();
    if (_only.isNotEmpty && !_only.split(',').contains(t.id)) continue;
    test(t.id, () {
      final clock = Stopwatch()..start();
      void say(String s) {
        // ignore: avoid_print
        print('[${(clock.elapsedMilliseconds / 1000).toStringAsFixed(1)}] $s');
      }

      final b = buildTrack(t);
      final l = t.line;
      say('${t.name}: ${l.length.round()} m, ${l.pieces.length} pieces');
      final (ex, ez, eh) = l.at(l.length);
      say(
        'ends at ${ex.toStringAsFixed(2)}, ${ez.toStringAsFixed(2)} '
        'heading ${eh.toStringAsFixed(1)}',
      );
      for (final p in l.pieces) {
        say(
          '  ${p.s.toStringAsFixed(0).padLeft(5)}  '
          '${p.length.toStringAsFixed(1).padLeft(6)} m  '
          '${p.radius == 0 ? 'straight        ' : 'r ${p.radius.toStringAsFixed(0).padLeft(3)} ${p.angle.toStringAsFixed(0).padLeft(4)} deg'}  '
          '${p.y0.toStringAsFixed(1).padLeft(6)}  '
          '${(p.grade * 100).toStringAsFixed(1).padLeft(6)}%',
        );
      }
      for (final n in b.notes) {
        say('NOTE $n');
      }
      final ter = b.design.terrain!;
      var mixed = 0;
      final perTile = <(int, int), int>{};
      for (var j = 0; j + 8 < ter.nz; j += 8) {
        for (var i = 0; i + 8 < ter.nx; i += 8) {
          var some = false, all = true;
          for (var b = 0; b <= 8; b++) {
            for (var a = 0; a <= 8; a++) {
              final v = ter.weight(0, i + a, j + b);
              some |= v > 0;
              all &= v == 255;
            }
          }
          if (some && !all) {
            mixed++;
            perTile.update((i ~/ 96, j ~/ 96), (v) => v + 1, ifAbsent: () => 1);
          }
        }
      }
      say(
        '${b.design.objects.length} trees, ${b.design.buildings.length} blocks',
      );
      say(
        '$mixed squares where grounds meet, at most ${perTile.values.fold(0, math.max)} in a tile',
      );
      final wishes = KitWishes.of(b, WorldPlan.read(WorldPlan.file));
      File('tool/world_build/designs/${t.id}.wishes.json')
        ..parent.createSync(recursive: true)
        ..writeAsStringSync(
          const JsonEncoder.withIndent(' ').convert(wishes.toJson()),
        );
      final json = jsonEncode(b.design.toJson());
      final file = File('tool/world_build/designs/${t.id}.room.json')
        ..parent.createSync(recursive: true)
        ..writeAsStringSync(json);
      say('${file.path}: ${json.length ~/ 1024} KB');
      if (!_export || _out.isEmpty) return;
      // (With its rails, and without: to drive off its edges.)
      for (final (tag, d) in [
        if (!_openOnly) ('', b.design),
        (
          '_open',
          b.design.copyWith(
            backdrop: AreaBackdrop.none,
            streets: [
              b.design.streets.single.copyWith(rails: StreetRails.none),
            ],
          ),
        ),
      ]) {
        final glb = exportRoomGlb(d, look: FacetLook.clean);
        final f = File('$_out/${t.id}$tag.glb')
          ..parent.createSync(recursive: true)
          ..writeAsBytesSync(glb);
        say('${f.path}: ${glb.length ~/ 1024} KB');
        if (tag.isEmpty) {
          for (final p in roomSkidCompanions(glb).entries) {
            File('$_out/${t.id}${p.key}').writeAsBytesSync(p.value);
          }
        }
      }
    }, timeout: const Timeout(Duration(minutes: 40)));
  }
  test('Any road of the plan goes through', () {
    final plan = WorldPlan.read(WorldPlan.file);
    final roads = (plan.json['roads']! as List).cast<Map<String, Object?>>();
    final bad = <String>[];
    var most = 0.0;
    for (final r in roads) {
      final id = r['id']! as String;
      final l = plan.line(id);
      final line = (r['line']! as List).cast<List<Object?>>();
      final (x, z, _) = l.at(l.length);
      final off =
          (x - (line.last[0]! as num)).abs() +
          (z - (line.last[1]! as num)).abs() +
          math.max(0, (l.length / (r['length']! as num) - 1).abs() - 0.01) *
              100;
      if (off > most) most = off;
      if (off > 1) bad.add('$id ${off.toStringAsFixed(1)} m');
    }
    // ignore: avoid_print
    print(
      '${roads.length} roads, furthest off its end ${most.toStringAsFixed(2)} m $bad',
    );
    expect(bad, isEmpty);
  });
}
