// Recipes name a character export's own clips: a character .glb plays
// its baked clips (own:<clip> and plain names pass the move check), and
// a Creator design is played from its export made in memory, so it does
// the Creator's own moves (the manners, climbing...) and the dances.
import 'dart:convert';
import 'dart:io';

import 'package:character_creator/exports_api.dart';
import 'package:character_kit/facet.dart';
import 'package:clip_studio/clip_studio.dart';
import 'package:clip_studio/src/export_figure.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:puppet_stage/clip_api.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory dir;
  setUpAll(() {
    dir = Directory.systemTemp.createTempSync('export_cast');
    File(
      p.join(dir.path, 'Juno.glb'),
    ).writeAsBytesSync(facetGlbJob((junoDesign.toJson(), FacetLook.ps1.index)));
    File(p.join(dir.path, 'kei.json'))
        .writeAsStringSync(jsonEncode(keiDesign.toJson()));
  });
  tearDownAll(() => dir.deleteSync(recursive: true));

  File scene(Map<String, Object?> j) =>
      File(p.join(dir.path, 'scene.json'))..writeAsStringSync(jsonEncode(j));

  test('own clips and Creator moves pass the move check', () async {
    final f = scene({
      'kind': 'scene',
      'set': 'studio',
      'cast': [
        {
          'name': 'Juno',
          'glb': 'Juno.glb',
          'at': [0, 0],
        },
        {
          'name': 'Kei',
          'design': 'kei.json',
          'at': [1.2, 0],
        },
      ],
      'actions': {
        'Juno': [
          {'move': 'own:drinkPotion'},
          {'move': 'ledgeHang', 'seconds': 1},
        ],
        'Kei': [
          {'move': 'keirei'},
          {'move': 'dogeza', 'seconds': 2},
        ],
      },
      'shots': [
        {'length': 4},
      ],
    });
    final job = await SceneJob.prepare(SceneRecipe.load(f.path));
    addTearDown(job.dispose);
    for (final a in job.people) {
      expect(job.figures[a], isA<ExportFigure>(), reason: a.name);
    }
    final juno = job.figures[job.actors['Juno']]! as ExportFigure;
    final kei = job.figures[job.actors['Kei']]! as ExportFigure;
    // (Kei's is the all-moves export: the dances are in it.)
    expect(kei.clipFor('twoStep'), 'twoStep');
    // drinkPotion lasts as long as the file says.
    final steps = plan(job.actors['Juno']!);
    expect(
      steps.first.end - steps.first.start,
      closeTo(juno.clipLength('drinkPotion')!.$1, 1e-6),
    );
  });

  test('a clip the file lacks is a recipe error', () async {
    final f = scene({
      'kind': 'scene',
      'cast': [
        {'name': 'Juno', 'glb': 'Juno.glb'},
      ],
      'actions': {
        'Juno': [
          {'move': 'own:noSuchClip'},
        ],
      },
      'shots': [
        {'length': 1},
      ],
    });
    await expectLater(
      SceneJob.prepare(SceneRecipe.load(f.path)),
      throwsA(isA<FormatException>()),
    );
  });
}
