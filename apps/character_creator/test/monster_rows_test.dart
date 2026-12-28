// The Monster Creator offers what changes the monster: a tail's sliders
// only on one with a tail, the tendrils' on one with tendrils, a glow's
// colour on one that glows, the points' on a coat that has some.
import 'dart:io';

import 'package:app_shell/app_shell.dart';
import 'package:character_creator/main.dart';
import 'package:character_creator/src/home.dart';
import 'package:character_creator/src/library.dart';
import 'package:character_creator/src/render.dart';
import 'package:character_creator/src/rows.dart';
import 'package:character_creator/src/sfx.dart';
import 'package:character_creator/src/subject.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monster_kit/monster_kit.dart';

void main() {
  testWidgets('rows of a part the monster has not got are not offered', (
    tester,
  ) async {
    final dir = Directory.systemTemp.createTempSync('monster_rows');
    addTearDown(() => dir.deleteSync(recursive: true));
    final services = (await tester.runAsync(
      () => ShellServices.create(appConfig, root: dir),
    ))!;
    final factory = ModelFactory(inline: true);
    await tester.pumpWidget(
      ShellApp(
        services: services,
        home: (_) => CreatorApp(
          factory: factory,
          thumbs: ThumbCache(factory, enabled: false),
          home: CreatorHome(
            sfx: Sfx(enabled: false),
            library: CharacterLibrary(services.storage)..loaded = true,
            startSubject: SubjectKind.monsters,
          ),
        ),
      ),
    );
    final home = tester.state<MonsterHomeState>(find.byType(MonsterHome));

    Set<String> rowsOf(MonsterDesign d) {
      home.ctl.load(d);
      final out = <String>{};
      for (var c = 0; ; c++) {
        home.goCategory(c, pageIndex: 0);
        if (home.cat != c) return out;
        for (var p = 0; p < home.pageCount; p++) {
          home.goPage(p);
          out.addAll([for (final r in home.panelNav.rows()) rowKey(r)]);
        }
      }
    }

    var checked = 0;
    for (final t in MonsterKit.types.values) {
      for (final (slot, rows) in const [
        ('tail', ['size:tail', 'size:tailLength', 'size:tailThickness']),
        ('teeth', ['size:fangs']),
        ('tendrils', ['size:tendrilLength']),
        ('inside', ['size:insideSize']),
        ('arms', ['size:armLength']),
        ('glow', ['colour:glow']),
        ('points', ['colour:points']),
        ('collar', ['colour:collar', 'colour:tag']),
      ]) {
        final options = [
          for (final s in t.slots)
            if (s.id == slot) ...s.options.map((o) => o.id),
        ];
        final off = options
            .where(const {'none', 'hidden', 'off'}.contains)
            .firstOrNull;
        if (off == null) continue;
        MonsterDesign with_(String o) => MonsterKit.repair(
          t.start.copyWith(parts: {...t.start.parts, slot: o}),
        );
        final on = rowsOf(with_(options.firstWhere((o) => o != off)));
        final without = rowsOf(with_(off));
        final its = rows.where(on.contains).toList();
        if (its.isEmpty) continue;
        checked++;
        expect(its.where(without.contains), isEmpty, reason: '${t.id} $slot');
      }
    }
    expect(checked, greaterThanOrEqualTo(10));
  });
}
