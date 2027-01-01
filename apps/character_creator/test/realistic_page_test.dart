// The Character Creator (non-anime)'s page: opens from the Start menu,
// shows the body it will export, its sliders change the design, and the
// design is saved, loaded and exported as a .glb that reads back.
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:app_shell/app_shell.dart';
import 'package:character_creator/main.dart';
import 'package:character_creator/src/exports.dart';
import 'package:character_creator/src/home.dart';
import 'package:character_creator/src/library.dart';
import 'package:character_creator/src/realistic/realistic_home.dart';
import 'package:character_creator/src/realistic/realistic_jobs.dart';
import 'package:character_creator/src/realistic/realistic_stage.dart';
import 'package:character_creator/src/realistic/realistic_wear.dart';
import 'package:character_creator/src/realistic/shooters.dart';
import 'package:character_creator/src/render.dart';
import 'package:character_creator/src/row_panel.dart';
import 'package:character_creator/src/rows.dart';
import 'package:character_creator/src/sfx.dart';
import 'package:character_kit/facet.dart';
import 'package:character_kit/realistic.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pad_input/pad_input.dart';

Map<String, Object?> _glbJson(List<int> glb) {
  final b = ByteData.sublistView(Uint8List.fromList(glb));
  final len = b.getUint32(12, Endian.little);
  return jsonDecode(utf8.decode(glb.sublist(20, 20 + len)))
      as Map<String, Object?>;
}

void main() {
  testWidgets('Character Creator (non-anime): from the Start menu, sliders, '
      'saved, loaded and exported', (tester) async {
    tester.view.physicalSize = const Size(1280, 720);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final dir = Directory.systemTemp.createTempSync('realistic_page');
    addTearDown(() => dir.deleteSync(recursive: true));
    Exports.folderOverride = Directory('${dir.path}/exports');
    addTearDown(() => Exports.folderOverride = null);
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
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 50));
    final home = tester.state<CreatorHomeState>(find.byType(CreatorHome));

    Future<void> press(PadButton b) async {
      home.handlePad(b);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 60));
    }

    Future<void> real([int ms = 300]) async {
      await tester.runAsync(
        () => Future<void>.delayed(Duration(milliseconds: ms)),
      );
      await tester.pump(const Duration(milliseconds: 50));
    }

    // Start, down to its row, A.
    await press(PadButton.start);
    for (
      var i = 0;
      i < 30 && find.byType(RealisticHome).evaluate().isEmpty;
      i++
    ) {
      final c = FocusManager.instance.primaryFocus?.context;
      String? t;
      void look(Element e) {
        if (t == null && e.widget is Text) t = (e.widget as Text).data;
        e.visitChildren(look);
      }

      (c as Element?)?.visitChildren(look);
      if (t == realisticCreatorName) {
        await press(PadButton.south);
        break;
      }
      await press(PadButton.down);
    }
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.byType(RealisticHome), findsOneWidget);
    final page = tester.state<RealisticHomeState>(find.byType(RealisticHome));
    final stage = page.stageKey.currentState!;

    Future<void> pad(PadButton b) async {
      expect(page.onPad(b), isTrue);
      await tester.pump();
    }

    /// Waits for the preview to show the design on the page.
    Future<void> shown() async {
      for (var i = 0; i < 1500 && stage.busy; i++) {
        await real(100);
      }
      expect(stage.busy, isFalse, reason: 'the preview was not built');
      expect(identical(stage.built, page.seen), isTrue);
    }

    // (It opens on the main man; these pages are tried on a plain new
    // character, whose clothes are in their own colours.)
    expect(page.shown.toJson(), mainMan().toJson());
    page.set(RealisticDesign.dressed());
    await tester.pump();

    // The preview is the exported file read back: it carries the design.
    await shown();
    expect(
      jsonEncode(realisticGlbDesign(stage.shownGlb!)!.toJson()),
      jsonEncode(page.shown.toJson()),
    );
    expect(find.text('LOADING…'), findsNothing);

    // Blood: on the clothes' first page, on the figure and in its file.
    ChoiceRow blood(String l) =>
        page.wearRows().whereType<ChoiceRow>().firstWhere((r) => r.label == l);
    expect(page.wearPage, 0);
    expect(page.wearRows().map((r) => r.label), isNot(contains('Blood fade')));
    expect(blood('Blood').step(1), isTrue);
    await tester.pump();
    expect(blood('Blood colour').step(1), isTrue);
    await tester.pump();
    expect(blood('Blood fade').step(1), isTrue);
    await tester.pump();
    await shown();
    final bled = realisticGlbDesign(stage.shownGlb!)!.blood!;
    expect(bled.toJson(), page.design.blood!.toJson());
    expect(bled.opacity, 0.75);
    expect(blood('Blood').step(-1), isTrue);
    await tester.pump();
    await shown();
    expect(page.design.blood, isNull);

    // Every page has rows; every slider row moves its value both ways
    // and comes back.
    for (var p = 0; p < realisticPages.length; p++) {
      if (realisticPages[p] == 'Clothes') continue;
      expect(page.rowsOf(p), isNotEmpty, reason: realisticPages[p]);
    }
    expect(page.shown.sex, RealisticSex.male);
    await pad(PadButton.right);
    expect(page.shown.sex, RealisticSex.female);
    for (var p = 0; p < 2; p++) {
      page.selectPage(p);
      await tester.pump();
      for (var i = 0; i < page.rows.length; i++) {
        if (page.rows[i].slider == null) continue;
        page.moveTo(i);
        final label = page.rows[i].label;
        final was = page.rows[i].slider!.value;
        await pad(PadButton.right);
        final up = page.rows[i].slider!.value;
        expect(up, greaterThan(was), reason: label);
        await pad(PadButton.left);
        await pad(PadButton.left);
        expect(page.rows[i].slider!.value, lessThan(was), reason: label);
        await pad(PadButton.right);
        expect(page.rows[i].slider!.value, closeTo(was, 1e-9), reason: label);
      }
    }

    // A taller woman with a changed part: the preview follows.
    page.selectPage(0);
    page.moveTo(1);
    await pad(PadButton.right);
    await pad(PadButton.right);
    await pad(PadButton.r1);
    expect(page.page, 1);
    await pad(PadButton.right);
    // The face's page: a beard style and the moustache, looking at the
    // face; back on another page the view is the body's again.
    await pad(PadButton.r1);
    expect(realisticPages[page.page], 'Face');
    expect(page.cam.shot, RealisticShot.face);
    while (page.nav.current?.label != 'Beard') {
      await pad(PadButton.down);
    }
    expect(page.shown.face.beard, RBeard.none);
    for (final b in [...RBeard.values.skip(1), RBeard.none]) {
      await pad(PadButton.right);
      expect(page.shown.face.beard, b);
    }
    await pad(PadButton.left);
    await pad(PadButton.left);
    expect(page.shown.face.beard, RBeard.circle);
    await pad(PadButton.down);
    await pad(PadButton.south);
    expect(page.shown.face.moustache, isTrue);
    // Creatures' and machines' eyes and teeth: each one there is, and its
    // own again; the cat's and the orc's are kept (saved and exported below).
    await pad(PadButton.down);
    for (final e in [...RIris.values, null]) {
      await pad(PadButton.right);
      expect(page.shown.face.iris, e);
    }
    await pad(PadButton.right);
    expect(page.shown.face.iris, RIris.cat);
    await pad(PadButton.down);
    for (final t in [...RTeeth.values, null]) {
      await pad(PadButton.right);
      expect(page.shown.face.teeth, t);
    }
    await pad(PadButton.left);
    await pad(PadButton.left);
    expect(page.shown.face.teeth, RTeeth.orc);
    await pad(PadButton.l1);
    expect(page.cam.shot, RealisticShot.body);
    final made = page.shown;
    expect(made.face.beard, RBeard.circle);
    expect(made.face.iris, RIris.cat);
    expect(made.face.teeth, RTeeth.orc);
    expect(made.proportions.height, greaterThan(1));
    expect(made.tweaks[BodyTweaks.ids.first], greaterThan(0));
    await shown();
    expect(
      jsonEncode(realisticGlbDesign(stage.shownGlb!)!.toJson()),
      jsonEncode(made.toJson()),
    );

    // The clothes: the Character Creator's own pages. On each, every row
    // changes what is worn and comes back, every part there is can be
    // picked, and the triggers go to the next.
    page.selectPage(realisticPages.indexOf('Clothes'));
    await tester.pump();
    expect(
      find.descendant(
        of: find.byType(RealisticHome),
        matching: find.byType(RowPanel),
      ),
      findsOneWidget,
    );
    final before = page.shown;
    for (final (n, wear) in realisticWearPages.indexed) {
      expect(page.wearPage, n);
      final slot = wear.slot;
      if (slot == PartSlot.beard) {
        // (The note on a beard that arms go through: a long one's only.)
        final bare = page.shown;
        for (final (id, said) in const [
          ('low_beard_short', findsNothing),
          ('low_beard_long', findsOneWidget),
        ]) {
          page.set(bare.copyWith(clothes: {...bare.clothes, 'beard': id}));
          await tester.pump();
          expect(find.byKey(const Key('beardFitNote')), said, reason: id);
        }
        page.set(bare);
        await tester.pump();
      }
      final rows = page.wearRows();
      if (slot != null) {
        final names = [
          for (final c in (rows.first as ChoiceRow).choices) c.label,
        ];
        for (final p in FacetParts.lowIn(slot)) {
          expect(names, contains(p.label), reason: wear.label);
        }
        expect(
          names.contains('None'),
          !LowWear.neededOn(before.sex).contains(slot.name),
          reason: wear.label,
        );
      }
      // (What is worn, and the blood on it.)
      String worn() =>
          '${page.shown.wear!.paintKey} ${page.shown.pictures} '
          '${jsonEncode(page.shown.blood?.toJson())}';
      for (var i = 0; i < rows.length; i++) {
        if (!rows[i].steps) continue;
        final label = '${wear.label}: ${rows[i].label}';
        final was = worn();
        page.nav.stepRow(page.wearRows(), i, 1);
        await tester.pump();
        expect(worn(), isNot(was), reason: label);
        page.set(before);
        await tester.pump();
        page.nav.stepRow(page.wearRows(), i, -1);
        await tester.pump();
        expect(worn(), isNot(was), reason: label);
        page.set(before);
        await tester.pump();
      }
      await pad(PadButton.r2);
    }
    expect(page.wearPage, 0);

    // A opens the grid of pictures; the cursor on one shows it on the big
    // model alone, B puts the model back, A chooses.
    page.selectWear(realisticWearPages.indexWhere((p) => p.label == 'Bottoms'));
    await tester.pump();
    page.nav.setCursor(page.wearRows(), 0);
    await pad(PadButton.south);
    expect(page.nav.layer, isA<GridLayer>());
    expect(find.byType(KeptPicture), findsWidgets);
    await pad(PadButton.right);
    expect(page.shown, same(before));
    final looked = page.seen.wear!.at(PartSlot.bottom)!.id;
    expect(looked, isNot(before.wear!.at(PartSlot.bottom)!.id));
    await pad(PadButton.east);
    expect(page.nav.layer, isNull);
    expect(page.seen, same(before));
    await pad(PadButton.south);
    await pad(PadButton.right);
    await pad(PadButton.south);
    expect(page.nav.layer, isNull);
    expect(page.shown.wear!.at(PartSlot.bottom)!.id, looked);
    // Its colour, changed and reset.
    final own = page.shown.wear!.paintKey;
    final ch = page.shown.wear!.at(PartSlot.bottom)!.channels.first;
    int rowOf(String id) => page.wearRows().indexWhere((r) => r.id == id);
    page.nav.stepRow(page.wearRows(), rowOf('colour:$ch'), 1);
    expect(page.shown.wear!.paintKey, isNot(own));
    await tester.pump();
    page.nav.setCursor(page.wearRows(), rowOf('Reset colours'));
    await pad(PadButton.south);
    expect(page.shown.wear!.paintKey, own);
    // Another cloth, and back to the one they are made of.
    page.nav.stepRow(page.wearRows(), rowOf('Cloth'), 1);
    expect(LowCloths.isOwn(page.shown.pictures['bottom']), isFalse);
    expect(page.shown.pictures['bottom'], isNotNull);
    page.nav.stepRow(page.wearRows(), rowOf('Cloth'), -1);
    expect(page.shown.pictures, isEmpty);
    // Finer denim, right after the plain paint, on the pairs that have it.
    final other = page.shown;
    List<Choice> cloths() =>
        (page.wearRows()[rowOf('Cloth')] as ChoiceRow).choices;
    String clothOn() => cloths().firstWhere((c) => c.selected).label;
    void putOn(String id) => page.set(
      page.shown.copyWith(clothes: {...page.shown.clothes, 'bottom': id}),
    );
    putOn('low_jeans_flared');
    await tester.pump();
    expect(cloths()[0].label, 'Its own paint');
    expect(cloths()[1].label, LowCloths.finerName);
    expect(clothOn(), 'Its own paint');
    page.nav.stepRow(page.wearRows(), rowOf('Cloth'), 1);
    await tester.pump();
    expect(page.shown.pictures, {'bottom': LowCloths.finer});
    expect(page.shown.wear!.finer, isTrue);
    expect(clothOn(), LowCloths.finerName);
    expect(rowOf('Take your picture off'), -1);
    putOn('low_track_striped');
    await tester.pump();
    expect([for (final c in cloths()) c.label], isNot(contains('Finer denim')));
    expect(clothOn(), 'Its own paint');
    putOn('low_jeans_flared');
    page.nav.stepRow(page.wearRows(), rowOf('Cloth'), -1);
    expect(page.shown.pictures, isEmpty);
    page.set(other);
    await tester.pump();
    // A picture of your own on them, and off again.
    expect(rowOf('Take your picture off'), -1);
    expect(rowOf('Save the template to paint on'), isNonNegative);
    final ctx = RealisticWearCtx(
      design: () => page.shown,
      slot: PartSlot.bottom,
      look: FacetLook.ps1,
      onSet: page.set,
      onPreview: (_) {},
    );
    final here = tester.element(find.byType(RealisticHome));
    await tester.runAsync(() => wearPicture(here, ctx, LowPanels.template()));
    await tester.pump();
    expect(page.shown.pictures['bottom'], isNotEmpty);
    // One on the top is kept beside it.
    await tester.runAsync(
      () => wearPicture(here, ctx, LowTopStrip.template(), slot: PartSlot.top),
    );
    await tester.pump();
    expect(page.shown.pictures['top'], isNotEmpty);
    ctx.set(
      page.shown.copyWith(pictures: {'bottom': page.shown.pictures['bottom']!}),
    );
    await tester.pump();
    page.nav.setCursor(page.wearRows(), rowOf('Take your picture off'));
    await pad(PadButton.south);
    expect(page.shown.pictures, isEmpty);
    // Underwear is seen without the clothes over it; they stay on.
    page.selectWear(
      realisticWearPages.indexWhere((p) => p.label == 'Underwear'),
    );
    await tester.pump();
    expect(page.seen.wear!.at(PartSlot.bottom), isNull);
    expect(page.shown.wear!.at(PartSlot.bottom)!.id, looked);
    page.set(before);
    page.selectWear(0);
    await tester.pump();

    // An outfit goes on whole and stays on through a change of body.
    page.nav.setCursor(page.wearRows(), 0);
    for (var i = 0; i < 4 && page.shown.outfit != ROutfit.stripedTee; i++) {
      await pad(PadButton.right);
    }
    expect(page.shown.wear!.top.id, 'low_tee_layered');
    page.selectPage(0);
    await pad(PadButton.right);
    expect(page.shown.sex, isNot(before.sex));
    expect(page.shown.outfit, ROutfit.stripedTee);
    page.set(before);
    await tester.pump();

    // X looks at the face and back; Y turns the view.
    await pad(PadButton.west);
    expect(page.cam.shot, RealisticShot.face);
    await pad(PadButton.west);
    expect(page.cam.shot, RealisticShot.body);
    await pad(PadButton.north);

    // Export (a controller: straight into the exports folder): the
    // .glb reads back as this design, with every game move and the
    // clips' sidecar beside it.
    await tester.runAsync(page.exportGlb);
    await tester.pump();
    final files = Exports.folderOverride!.listSync().whereType<File>().toList();
    final glbFile = files.singleWhere(
      (f) => f.path.endsWith('.glb') && !f.path.contains(' - prop - '),
    );
    final glb = glbFile.readAsBytesSync();
    expect(
      jsonEncode(realisticGlbDesign(glb)!.toJson()),
      jsonEncode(made.toJson()),
    );
    final images = [
      for (final i in (_glbJson(glb)['images'] as List).cast<Map>()) i['name'],
    ];
    // (A new character is the low-poly figure: one picture, the face at
    // rest in it, the moustache with it, and the face's own pictures to
    // swap.)
    expect(images.first, 'body');
    expect(images, containsAll(['face_neutral', 'face_blink', 'mouth_laugh']));
    final low = RealisticBody.build(made).ps2!;
    expect(
      Ps2Picture.of(low, made.face, size: 256).rgba,
      isNot(
        equals(
          Ps2Picture.of(
            low,
            made.face.copyWith(moustache: false),
            size: 256,
          ).rgba,
        ),
      ),
      reason: 'the moustache',
    );
    final anims = [
      for (final a in (_glbJson(glb)['animations'] as List).cast<Map>())
        a['name'],
    ];
    expect(anims.toSet(), realisticMoveIds().toSet());
    expect(
      files.where((f) => f.path.endsWith(clipsSidecarSuffix)),
      hasLength(1),
    );
    // (The props its clips show, a file each beside it.)
    final props = realisticPropsJob((made.toJson(), false));
    expect({
      for (final (suffix, _) in props) suffix,
    }, containsAll([' - prop - potion.glb', ' - prop - phoneHandset.glb']));
    expect(
      files.where((f) => f.path.contains(' - prop - ')),
      hasLength(props.length),
    );
    for (final (suffix, bytes) in props) {
      final f = files.singleWhere((f) => f.path.endsWith(suffix));
      expect(f.readAsBytesSync(), bytes, reason: suffix);
    }
    expect(find.textContaining('Something went wrong'), findsNothing);

    // Saved to the Asset Locker as a realistic character, with a
    // picture; a new character; loaded back the same.
    await tester.runAsync(page.save);
    await tester.pump();
    final kept = (await tester.runAsync(
      () => services.locker.list(type: AssetType.preset),
    ))!;
    expect(kept, hasLength(1));
    expect(kept.single.extra['kind'], RealisticDesign.kind);
    expect(kept.single.extra['model'], RealisticDesign.model);
    expect(kept.single.tags, contains('realistic'));
    final bytes = (await tester.runAsync(
      () => services.locker.read(kept.single),
    ))!;
    expect(isRealisticBytes(bytes), isTrue);
    page.selectPage(realisticPages.indexOf('Save'));
    page.moveTo(page.rows.indexWhere((r) => r.label == 'New character'));
    await pad(PadButton.south);
    await tester.pump();
    expect(page.shown.proportions.height, 1);
    expect(page.shown.sex, made.sex);
    page.loadBytes(bytes);
    await tester.pump();
    expect(jsonEncode(page.shown.toJson()), jsonEncode(made.toJson()));

    // The Gear page: a gun in the right hand and a sword in the left, each
    // on the figure at the size its file says; saved with the character.
    page.selectPage(realisticPages.indexOf('Gear'));
    await tester.pump();
    ChoiceRow gear(String id) =>
        page.carriedRows().whereType<ChoiceRow>().firstWhere((r) => r.id == id);
    void choose(String id, String label) =>
        gear(id).choices.firstWhere((c) => c.label == label).pick();
    choose('rightHand', 'Pistol');
    await tester.pump();
    choose('leftHand', 'Short sword');
    await tester.pump();
    expect(gear('rightColours').label, 'Gun colours');
    expect(gear('rightColours').step(1), isTrue);
    await tester.pump();
    final armed = page.shown;
    expect(armed.rightHand!.type, 'pistol');
    expect(armed.leftHand!.type, 'shortSword');
    await shown();
    final file = _glbJson(stage.shownGlb!);
    expect(((file['extras']! as Map)['hands'] as Map)['default'], {
      'L': 'fist',
      'R': 'trigger',
    });
    for (final (node, mesh) in [('grip_R', 'trigger'), ('grip_L', 'mesh')]) {
      final held = stage.body!.find(node)!.children.single;
      final says = (file['nodes']! as List).cast<Map>().firstWhere(
        (n) => n['name'] == node,
      );
      expect(held.scale.x, (says['extras'] as Map)['gearScale']);
      if (mesh == 'trigger') expect(held.find(mesh), isNotNull);
    }
    final written = realisticFromBytes(realisticBytes(armed));
    expect(jsonEncode(written.toJson()), jsonEncode(armed.toJson()));
    expect(written.rightHand, armed.rightHand);
    // Exported with it: a file each, beside the character's.
    await tester.runAsync(page.exportGlb);
    await tester.pump();
    final out = Directory('${dir.path}/exports').listSync(recursive: true);
    for (final (slot, type) in [
      ('rightHand', 'pistol'),
      ('leftHand', 'shortSword'),
    ]) {
      final f = out.whereType<File>().firstWhere(
        (f) => f.path.endsWith(' - carried $slot.glb'),
      );
      final x = _glbJson(f.readAsBytesSync())['extras']! as Map;
      expect(x['type'], type);
    }
    // And what it looks like from its own eyes, the gun being one.
    final eyes = out.whereType<File>().singleWhere(
      (f) => f.path.endsWith(' - first person.glb'),
    );
    final first = _glbJson(eyes.readAsBytesSync())['extras']! as Map;
    expect(first['kind'], 'firstPerson');
    expect(((first['clipSet'] as Map)['firstPerson'] as Map)['aim'], 'fpAim');
    // A shield takes the left hand's place, and Nothing empties a hand.
    choose('leftArm', 'Round shield');
    await tester.pump();
    expect(page.shown.leftHand, isNull);
    choose('leftArm', 'Nothing');
    choose('rightHand', 'Nothing');
    await tester.pump();
    expect(jsonEncode(page.shown.toJson()), jsonEncode(made.toJson()));

    // The ready-made characters, from the Save page: a picture each; the
    // one picked is itself, its gun in hand, to be saved as any.
    page.selectPage(realisticPages.indexOf('Save'));
    await tester.pump();
    page.moveTo(page.rows.indexWhere((r) => r.label.startsWith('Ready-made')));
    await pad(PadButton.south);
    await tester.pump(const Duration(milliseconds: 300));
    for (final s in shooters) {
      expect(find.text(s.label), findsWidgets);
    }
    await tester.tap(find.text(shooters[2].label).last);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    final ready = shooters[2].design;
    expect(jsonEncode(page.shown.toJson()), jsonEncode(ready.toJson()));
    await shown();
    expect(stage.body!.find('grip_R')!.children, isNotEmpty);
    expect(
      jsonEncode(realisticFromBytes(realisticBytes(page.shown)).toJson()),
      jsonEncode(ready.toJson()),
    );
    page.set(made);
    await tester.pump();

    // A base-set character is not loaded here.
    page.loadBytes(characterBytes(junoDesign));
    await tester.pump();
    expect(jsonEncode(page.shown.toJson()), jsonEncode(made.toJson()));
    expect(find.textContaining('base set'), findsOneWidget);

    await shown();
    await tester.pumpWidget(const SizedBox());
    await real(100);
  }, timeout: const Timeout(Duration(minutes: 10)));
}
