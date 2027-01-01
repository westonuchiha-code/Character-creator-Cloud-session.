// Saving and exporting from each creator: a save that can't be written
// (the disk full, the folder gone) is told, as nothing said would look
// like it worked; an export and the file that goes with it are a pair.
import 'dart:async';
import 'dart:io';

import 'package:app_shell/app_shell.dart';
import 'package:character_creator/main.dart';
import 'package:character_creator/src/exports.dart';
import 'package:character_creator/src/home.dart';
import 'package:character_creator/src/library.dart';
import 'package:character_creator/src/render.dart';
import 'package:character_creator/src/sfx.dart';
import 'package:character_creator/src/subject.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../test/name_answer.dart';

void main() {
  Future<ShellServices> pump(WidgetTester tester, SubjectKind kind) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final dir = Directory.systemTemp.createTempSync('creator_trouble');
    addTearDown(() => dir.deleteSync(recursive: true));
    final services = (await tester.runAsync(
      () => ShellServices.create(appConfig, root: dir),
    ))!;
    final factory = ModelFactory(inline: true);
    final chars = CharacterLibrary(services.storage);
    await tester.runAsync(chars.load);
    await tester.pumpWidget(
      ShellApp(
        services: services,
        home: (_) => CreatorApp(
          factory: factory,
          thumbs: ThumbCache(factory, enabled: false),
          home: CreatorHome(
            sfx: Sfx(enabled: false),
            library: chars,
            startSubject: kind,
          ),
        ),
      ),
    );
    await answerName(tester, '', ask: false);
    return services;
  }

  for (final (kind, type, side) in const [
    (SubjectKind.items, ItemHome, '.item.json'),
    (SubjectKind.vehicles, VehicleHome, '.vehicle.json'),
  ]) {
    testWidgets('${kind.name}: an export and its game data are a pair', (
      tester,
    ) async {
      final services = await pump(tester, kind);
      final out = Directory('${services.storage.directory.path}/exports');
      Exports.folderOverride = out;
      Exports.directOverride = true;
      addTearDown(() {
        Exports.folderOverride = null;
        Exports.directOverride = null;
      });
      // (Game data left from an export whose model was moved away.)
      out.createSync(recursive: true);
      File('${out.path}/Rex$side').writeAsStringSync('old');
      final v = tester.state(find.byType(type)) as dynamic;
      v.ctl.rename('Rex');
      var done = false;
      unawaited(
        (v.exportGlb() as Future<void>).then((_) => debugPrint('DONE'), onError: (Object e, StackTrace s) => debugPrint('THROWN $e $s')).whenComplete(() => done = true),
      );
      await settleSave(tester, () => done);
      expect(
        [for (final f in out.listSync()) f.uri.pathSegments.last]..sort(),
        unorderedEquals(['Rex$side', 'Rex 2.glb', 'Rex 2$side']),
      );
      expect(File('${out.path}/Rex$side').readAsStringSync(), 'old');
    });
  }

  for (final (kind, type) in const [
    (SubjectKind.character, CreatorHome),
    (SubjectKind.items, ItemHome),
    (SubjectKind.vehicles, VehicleHome),
    (SubjectKind.cars, CarHome),
    (SubjectKind.monsters, MonsterHome),
    (SubjectKind.rides, RideHome),
    (SubjectKind.weapons, WeaponHome),
  ]) {
    testWidgets('${kind.name}: a save that fails is told', (tester) async {
      final services = await pump(tester, kind);
      final v = tester.state(find.byType(type)) as dynamic;
      // (A file where the app's folder was: nothing can be written.)
      final root = services.storage.directory;
      if (root.existsSync()) root.deleteSync(recursive: true);
      File(root.path).writeAsStringSync('in the way');
      Object? thrown;
      var done = false;
      unawaited(
        (v.save() as Future<void>)
            .catchError((Object e) {
              thrown = e;
            })
            .then((_) => debugPrint('DONE'), onError: (Object e, StackTrace s) => debugPrint('THROWN $e $s')).whenComplete(() => done = true),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      if (kind != SubjectKind.character) await answerName(tester, 'Mine');
      // (Not settleSave: the message would have come and gone.)
      for (var i = 0; i < 200 && !done; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 10)),
        );
        await tester.pump(const Duration(milliseconds: 5));
      }
      expect(thrown, isA<FileSystemException>(), reason: 'still in the log');
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.textContaining('Could not finish saving'), findsOneWidget);
      expect(find.textContaining('Saved "'), findsNothing);
    });
  }
}
