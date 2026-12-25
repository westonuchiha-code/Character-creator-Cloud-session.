// The lighting look of a design in the creators' previews (MANUAL.md,
// Lighting): the Start menu's Lighting row steps through none, every look
// and every shot set-up; the stage shows the look the design names (the
// character, the car and the room take its light) and goes back to its
// own light with none; the look is undone like any change, and is in the
// design's .glb.
//
//   --dart-define=OUT=dir writes a sheet of the previews under a few
//   looks (lighting_previews.png).
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:app_shell/app_shell.dart';
import 'package:car_kit/car_kit.dart';
import 'package:character_creator/main.dart';
import 'package:character_creator/src/backdrops/backdrop.dart';
import 'package:character_creator/src/cars/car_stage.dart';
import 'package:character_creator/src/home.dart';
import 'package:character_creator/src/library.dart';
import 'package:character_creator/src/render.dart';
import 'package:character_creator/src/rooms/room_stage.dart';
import 'package:character_creator/src/sfx.dart';
import 'package:character_creator/src/stage.dart';
import 'package:character_creator/src/subject.dart';
import 'package:character_kit/facet.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lighting_kit/lighting_kit.dart';
import 'package:material_ui/material_ui.dart' show BuildContext, Size;
import 'package:room_kit/room_kit.dart' hide glbJson;

const out = String.fromEnvironment('OUT');

/// The looks on the sheet.
const _shown = <String?>[
  null,
  'goldenHour',
  'moonlight',
  'neonNight',
  'torchlight',
  'stageSpotlight',
  'flashback',
  'threePoint',
  'silhouette',
];

final _sheet = <String, List<Uint8List>>{};

Future<void> _pump(WidgetTester tester, SubjectKind subject) async {
  tester.view.physicalSize = const Size(1280, 800);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final dir = Directory.systemTemp.createTempSync('creator_lighting_test');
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
          startSubject: subject,
        ),
      ),
    ),
  );
  await tester.pump(const Duration(milliseconds: 50));
}

/// Pumps until [done] (the models are built for real: two minutes at
/// most).
Future<void> _until(WidgetTester tester, bool Function() done) async {
  final waited = Stopwatch()..start();
  while (waited.elapsed < const Duration(minutes: 2) && !done()) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 5)),
    );
    await tester.pump(const Duration(milliseconds: 35));
  }
  expect(done(), isTrue, reason: 'the stage built it');
}

/// The Start menu's Lighting row for [subject], as its home sets it up.
MenuEntryProbe _row(
  BuildContext context,
  SubjectKind subject,
  String? lighting,
  void Function(int) onLighting,
) {
  final pages = creatorMenuPages(
    context,
    subject: subject,
    name: 'x',
    canUndo: false,
    canRedo: false,
    look: FacetLook.ps1,
    backdrop: Backdrop.dark,
    shot: 'Full',
    onLook: (_) {},
    onBackdrop: (_) {},
    onShot: (_) {},
    lighting: lighting,
    onLighting: onLighting,
  );
  final e = pages.expand((p) => p.entries).where((e) => e.id == 'lighting');
  expect(e.length, 1);
  return (value: e.single.value!(), step: e.single.onStep!);
}

typedef MenuEntryProbe = ({String value, void Function(int) step});

bool _differ(Uint8List a, Uint8List b) {
  if (a.length != b.length) return true;
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return true;
  }
  return false;
}

void main() {
  testWidgets('a character: the look goes on, changes, comes off', (
    tester,
  ) async {
    await _pump(tester, SubjectKind.character);
    final home = tester.state<CreatorHomeState>(find.byType(CreatorHome));
    final stage = tester.state<CharacterStageState>(
      find.byType(CharacterStage),
    );
    final ctl = home.ctl;
    await _until(tester, () => identical(stage.built, ctl.design));
    expect(stage.lightingLook, isNull);
    final plain = (await tester.runAsync(() => home.picture(160)))!;
    final pics = [plain];

    // The menu's row: None first, a step on is the first look.
    final row = _row(
      tester.element(find.byType(CreatorHome)),
      SubjectKind.character,
      ctl.design.lighting,
      (d) => ctl.set(
        ctl.design.withLighting(stepLighting(ctl.design.lighting, d)),
        group: 'lighting',
      ),
    );
    expect(row.value, 'None');
    row.step(1);
    expect(ctl.design.lighting, lightingLooks.first.id);
    await _until(tester, () => identical(stage.built, ctl.design));
    expect(stage.lightingLook?.id, lightingLooks.first.id);
    final lit = stage.character;

    for (final id in _shown.skip(1)) {
      ctl.set(ctl.design.withLighting(id), group: 'lighting');
      await tester.pump(const Duration(milliseconds: 50));
      // (Another look on the same character: nothing is built again.)
      expect(identical(stage.built, ctl.design), isTrue, reason: id);
      expect(stage.character, same(lit));
      expect(stage.lightingLook?.id, id);
      final pic = (await tester.runAsync(() => home.picture(160)))!;
      expect(_differ(pic, plain), isTrue, reason: id);
      pics.add(pic);
    }
    _sheet['character'] = pics;

    // Its .glb names it.
    final glb = exportFacetGlb(
      FacetModel.build(ctl.design.toSpec(), FacetLook.ps1),
      design: ctl.design.toJson(),
    );
    expect((glbJson(glb)!['extras'] as Map)['lighting'], _shown.last);

    // Undone like any change; none: the stage's own light again.
    ctl.set(ctl.design.withLighting(null), group: 'lighting');
    await _until(tester, () => identical(stage.built, ctl.design));
    expect(stage.lightingLook, isNull);
    ctl.undo();
    expect(ctl.design.lighting, isNotNull);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a car: the look goes on, changes, comes off', (tester) async {
    await _pump(tester, SubjectKind.cars);
    final car = tester.state<CarHomeState>(find.byType(CarHome));
    final stage = tester.state<CarStageState>(find.byType(CarStage));
    final ctl = car.ctl;
    await _until(tester, () => stage.car != null && stage.built == ctl.design);
    expect(stage.lightingLook, isNull);
    final plain = (await tester.runAsync(() => car.picture(160)))!;
    final pics = [plain];

    final row = _row(
      tester.element(find.byType(CarHome)),
      SubjectKind.cars,
      ctl.design.lighting,
      (d) => ctl.set(
        ctl.design.withLighting(stepLighting(ctl.design.lighting, d)),
        group: 'lighting',
      ),
    );
    expect(row.value, 'None');
    row.step(-1);
    expect(ctl.design.lighting, lightingShots.last.id);
    await _until(tester, () => identical(stage.built, ctl.design));
    expect(stage.lightingLook?.id, lightingShots.last.id);
    final lit = stage.car;

    for (final id in _shown.skip(1)) {
      ctl.set(ctl.design.withLighting(id), group: 'lighting');
      await tester.pump(const Duration(milliseconds: 50));
      expect(identical(stage.built, ctl.design), isTrue, reason: id);
      expect(stage.car, same(lit));
      expect(stage.lightingLook?.id, id);
      final pic = (await tester.runAsync(() => car.picture(160)))!;
      expect(_differ(pic, plain), isTrue, reason: id);
      pics.add(pic);
    }
    _sheet['car'] = pics;

    final glb = exportCarGlb(buildCarModel(ctl.design));
    expect((glbJson(glb)!['extras'] as Map)['lighting'], _shown.last);

    ctl.set(ctl.design.withLighting(null), group: 'lighting');
    await _until(tester, () => identical(stage.built, ctl.design));
    expect(stage.lightingLook, isNull);
    ctl.undo();
    expect(ctl.design.lighting, isNotNull);
    expect(tester.takeException(), isNull);
  });

  for (final (what, sample) in [
    ('room', livingRoomSample),
    ('area', townEdgeSample),
  ]) {
    testWidgets('a $what: the look goes on, changes, comes off', (
      tester,
    ) async {
      await _pump(tester, SubjectKind.rooms);
      final room = tester.state<RoomHomeState>(find.byType(RoomHome));
      final stage = tester.state<RoomStageState>(find.byType(RoomStage));
      final ctl = room.ctl;
      ctl.load(sample);
      await _until(
        tester,
        () => stage.shown != null && identical(stage.built, ctl.shownDesign),
      );
      expect(stage.lightingLook, isNull);
      final plain = (await tester.runAsync(() => room.picture(160)))!;
      final pics = [plain];
      final view = stage.shown;
      final lamps = [for (final l in view!.lights) l.intensity];

      final row = _row(
        tester.element(find.byType(RoomHome)),
        SubjectKind.rooms,
        ctl.design.lighting,
        (d) => ctl.set(
          ctl.design.copyWith(
            lighting: () => stepLighting(ctl.design.lighting, d),
          ),
        ),
      );
      expect(row.value, 'None');
      row.step(1);
      expect(ctl.design.lighting, lightingLooks.first.id);

      for (final id in _shown.skip(1)) {
        ctl.set(ctl.design.copyWith(lighting: () => id));
        await _until(tester, () => identical(stage.built, ctl.shownDesign));
        // (Only the look changed: the room is not built again.)
        expect(stage.shown, same(view));
        expect(stage.lightingLook?.id, id);
        final pic = (await tester.runAsync(() => room.picture(160)))!;
        expect(_differ(pic, plain), isTrue, reason: id);
        pics.add(pic);
      }
      _sheet[what] = pics;

      final glb = exportRoomGlb(ctl.design);
      expect((glbJson(glb)!['extras'] as Map)['lighting'], _shown.last);

      // None: the room's own light and lamps again.
      ctl.set(ctl.design.copyWith(lighting: () => null));
      await _until(tester, () => identical(stage.built, ctl.shownDesign));
      expect(stage.lightingLook, isNull);
      expect([for (final l in view.lights) l.intensity], lamps);
      ctl.undo();
      expect(ctl.design.lighting, isNotNull);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('the sheet', (tester) async {
    if (out.isEmpty || _sheet.isEmpty) return;
    await tester.runAsync(() async {
      const cell = 160.0;
      final rec = ui.PictureRecorder();
      final canvas = ui.Canvas(rec);
      var y = 0.0;
      for (final pics in _sheet.values) {
        for (final (i, png) in pics.indexed) {
          final codec = await ui.instantiateImageCodec(png);
          final img = (await codec.getNextFrame()).image;
          canvas.drawImage(img, ui.Offset(i * cell, y), ui.Paint());
        }
        y += cell;
      }
      final img = await rec.endRecording().toImage(
        (_shown.length * cell).round(),
        y.round(),
      );
      final bytes = await img.toByteData(format: ui.ImageByteFormat.png);
      Directory(out).createSync(recursive: true);
      File('$out/lighting_previews.png')
          .writeAsBytesSync(bytes!.buffer.asUint8List());
    });
  });
}
