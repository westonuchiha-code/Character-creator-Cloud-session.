// The Character Creator (non-anime)'s preview: every slider, the beard and
// the moustache reach the body on show, changes come from one worker that
// stays, and a taller body looks taller.
import 'package:character_creator/src/realistic/realistic_jobs.dart';
import 'package:character_creator/src/realistic/realistic_stage.dart';
import 'package:character_creator/src/realistic/realistic_worker.dart';
import 'package:character_kit/facet.dart';
import 'package:character_kit/realistic.dart';
import 'package:engine3d/engine3d.dart' show Vector3;
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final base = RealisticDesign.dressed(sex: RealisticSex.male);

  testWidgets('a change reaches the body on show, even while the next is '
      'asked for', (tester) async {
    final key = GlobalKey<RealisticStageState>();
    final cam = RealisticCam();
    Future<void> show(RealisticDesign d) => tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: RealisticStage(key: key, design: d, cam: cam),
      ),
    );
    Future<void> until(bool Function() done) async {
      for (var i = 0; i < 600 && !done(); i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 50)),
        );
        await tester.pump(const Duration(milliseconds: 16));
      }
      expect(done(), isTrue);
    }

    RealisticStageState stage() => key.currentState!;
    await show(base);
    await until(() => !stage().busy);
    final first = stage().shownGlb!;
    final big = base.copyWith(proportions: const Proportions(head: 1.15));
    final small = base.copyWith(proportions: const Proportions(head: 0.85));
    await show(big);
    expect(find.byKey(const Key('realisticUpdating')), findsOneWidget);
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 20)),
    );
    await show(small);
    // The first of the two is shown on the way, not thrown away.
    await until(() => !identical(stage().shownGlb, first));
    expect(identical(stage().built, big), isTrue);
    await until(() => !stage().busy);
    expect(identical(stage().built, small), isTrue);
    expect(listEquals(stage().shownGlb, first), isFalse);
    expect(find.byKey(const Key('realisticUpdating')), findsNothing);
    await tester.pumpWidget(const SizedBox());
  });

  test('every slider, beard and the moustache change the file', () async {
    final worker = RealisticWorker();
    addTearDown(worker.close);
    Future<Uint8List> of(RealisticDesign d) => worker.preview(d.toJson());
    final plain = await of(base);
    // (What the worker makes is what the job makes.)
    expect(listEquals(plain, realisticPreviewJob(base.toJson())), isTrue);
    Future<void> changes(String what, RealisticDesign d) async =>
        expect(listEquals(await of(d), plain), isFalse, reason: what);
    for (final id in ['height', 'head', 'legs', 'shoulders', 'build']) {
      await changes(
        id,
        base.copyWith(proportions: Proportions.fromJson({id: 1.15})),
      );
    }
    for (final id in BodyTweaks.ids) {
      if (id == 'bust') continue; // (Women's bodies only.)
      await changes(id, base.copyWith(tweaks: base.tweaks.withValue(id, 1)));
    }
    for (final id in RBodyShape.labels.keys) {
      // (On bare skin: below.)
      if (id == 'abs' || id == 'tone') continue;
      await changes(id, base.copyWith(shape: base.shape.withValue(id, 1)));
    }
    final bare = RealisticDesign.fromJson({...base.toJson(), 'top': 'none'});
    for (final id in ['abs', 'tone']) {
      expect(
        listEquals(
          await of(bare),
          await of(bare.copyWith(shape: bare.shape.withValue(id, -1))),
        ),
        isFalse,
        reason: id,
      );
    }
    for (final beard in RBeard.values) {
      if (beard == base.face.beard) continue;
      await changes(
        beard.label,
        base.copyWith(face: base.face.copyWith(beard: beard)),
      );
    }
    await changes(
      'moustache',
      base.copyWith(face: base.face.copyWith(moustache: !base.face.moustache)),
    );
  }, timeout: const Timeout(Duration(minutes: 4)));

  test('a taller body looks taller', () {
    final cam = RealisticCam();
    double share(double height) {
      cam.height = height;
      cam.snap();
      final c = cam.camera;
      return height / (Vector3(0, height * 0.5, 0) - c.position).length;
    }

    expect(share(1.37), lessThan(share(1.75) * 0.85));
    expect(share(2.24), greaterThan(share(1.75) * 1.05));
  });
}
