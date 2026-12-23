// Fit conflicts report (racing): every yellow and red of every seat of
// every car body, for each base body over its height slider, read back
// from each car's exported .glb (extras.fitMarkers.racing), with what
// clips into what, by how many millimetres and where; and the same for a
// few characters' own files (hair, hats). To see which yellows are worth
// fixing.
//
//   flutter test tool/fit_conflict_report_test.dart \
//     --dart-define=OUT=/some/dir          (writes fit_conflicts.md)
import 'dart:io';

import 'package:car_kit/car_kit.dart';
import 'package:character_kit/facet.dart';
import 'package:flutter_test/flutter_test.dart';

const _out = String.fromEnvironment('OUT', defaultValue: '.');

String _band(Map b) {
  final cs = ((b['conflicts'] as List?) ?? const []).cast<Map>();
  return [
    for (final c in cs)
      '${(c['level'] as String).toUpperCase()} ${c['code']}: ${c['part']} '
          '${c['code'] == 'handsShort' ? 'short of' : 'into'} ${c['into']}'
          '${c['mm'] == null ? '' : ' ${(c['mm'] as List).join('..')} mm'}'
          '${c['node'] == null ? '' : ' (${c['node']})'}',
  ].join('; ');
}

void main() {
  test('fit conflicts report', () {
    final out = StringBuffer(
      '# Fit conflicts (racing)\n\n'
      'Every yellow and red band of every seat, for each base body over '
      'its height slider (heights in metres; mm: least..most over the '
      'band; for headInRoof below 0 is still under the lining). Cut-off: a clip up to ${(fitYellowClip * 1000).round()} mm '
      'is yellow, deeper red; hands short of the wheel are always red.\n',
    );
    var yellow = 0, red = 0;
    for (final m in plainCars) {
      final extras = glbJson(exportCarGlb(m))!['extras']! as Map;
      final r = (extras['fitMarkers']! as Map)[racingProfile]! as Map;
      out.writeln('\n## ${m.body.label} (${m.body.id})\n');
      for (final e in (r['seats']! as Map).entries) {
        for (final b in ((e.value as Map)['bodies']! as Map).entries) {
          for (final band in ((b.value as Map)['bands']! as List).cast<Map>()) {
            if (band['marker'] == 'green') continue;
            band['marker'] == 'red' ? red++ : yellow++;
            out.writeln(
              '- ${e.key}, ${b.key} ${band['from']}-${band['to']} m: '
              '**${band['marker']}**: ${_band(band)}',
            );
          }
        }
      }
    }
    // Characters with hair and hats, from their own files.
    out.writeln('\n## Characters with hair and hats (their own files)\n');
    for (final (name, d) in [
      ('Kei, afro', keiDesign.copyWith(hair: 'afro')),
      (
        'Kei, traffic cone',
        keiDesign.copyWith(
          accessories: {
            ...keiDesign.accessories,
            PartSlot.head: 'hat_traffic_cone',
          },
        ),
      ),
      ('Juno', junoDesign),
      ('Bo', boDesign),
    ]) {
      final model = FacetModel.holding(
        d.toSpec(),
        FacetLook.ps1,
        left: true,
        right: true,
      );
      final parts = seatedGlbParts(model);
      final r = (parts.extras['fitMarkers']! as Map)[racingProfile]! as Map;
      for (final s in (r['seats']! as List).cast<Map>()) {
        if (s['marker'] == 'green') continue;
        out.writeln(
          '- $name (${r['height']} m), ${s['body']} ${s['seat']}: '
          '**${s['marker']}**: '
          '${[for (final c in (s['conflicts'] as List).cast<Map>()) '${c['says']} (${c['level']})'].join('; ')}',
        );
      }
    }
    out.writeln('\n$yellow yellow and $red red bands across every body.');
    Directory(_out).createSync(recursive: true);
    File('$_out/fit_conflicts.md').writeAsStringSync(out.toString());
    // ignore: avoid_print
    print('$yellow yellow, $red red: $_out/fit_conflicts.md');
  }, timeout: const Timeout(Duration(minutes: 10)));
}
