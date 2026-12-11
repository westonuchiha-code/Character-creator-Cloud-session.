// Moves sheet: the potion bottle through drinkPotion (front and 3/4), and
// the largest kite shield's battle idle as the stage plays it beside the
// .glb export's baked clip (before: baked at normal size; now: held out
// as on the stage). The Moves page's gear-away mark is a screenshot of
// its own (moves_page.png).
//
//   cd apps/character_creator && flutter test tool/movesb_sheet_test.dart
//     --dart-define=OUT=/some/dir
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:app_shell/app_shell.dart';
import 'package:character_creator/main.dart';
import 'package:character_creator/src/glb_moves.dart';
import 'package:character_creator/src/home.dart';
import 'package:character_creator/src/library.dart';
import 'package:character_creator/src/moves/gear_moves.dart';
import 'package:character_creator/src/moves/moves.dart';
import 'package:character_creator/src/moves/potion_prop.dart';
import 'package:character_creator/src/moves/rig.dart';
import 'package:character_creator/src/pad_core.dart';
import 'package:character_creator/src/render.dart';
import 'package:character_creator/src/sfx.dart';
import 'package:character_creator/src/tabs.dart';
import 'package:character_kit/facet.dart';
import 'package:engine3d/engine3d.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' hide Action;
import 'package:pad_input/pad_input.dart';

const _out = String.fromEnvironment('OUT', defaultValue: 'build/movesb');
const _flutter = String.fromEnvironment(
  'FLUTTER_ROOT',
  defaultValue: 'C:/src/flutter-3.50.1',
);

const _cell = 330, _gap = 4, _head = 34, _label = 24;
const _bg = 0xFF3A3F47;

const _bigShield = WeaponDesign('kiteShield', '', '', {}, {'shape.size': 1.35});

Mesh _disc(double r, [int n = 28]) {
  final b = MeshBuilder();
  final c = b.vertex(0, 0, 0, 0, 1, 0, 0, 0);
  for (var i = 0; i <= n; i++) {
    final a = 2 * math.pi * i / n;
    b.vertex(math.cos(a) * r, 0, -math.sin(a) * r, 0, 1, 0, 0, 0);
  }
  for (var i = 0; i < n; i++) {
    b.triangle(c, c + 2 + i, c + 1 + i);
  }
  return b.build();
}

TextPainter _text(String s, double size, {double wide = _cell - 6.0}) =>
    TextPainter(
      text: TextSpan(
        text: s,
        style: TextStyle(
          fontFamily: 'Sheet',
          fontSize: size,
          color: const Color(0xFFF2F2F4),
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout(maxWidth: wide);

final _r = Renderer();

/// One cell: [pose] puts the figure in its pose; [close] frames the
/// head and the right hand, else the whole body.
typedef _Cell = (
  String label,
  double yaw,
  bool close,
  bool shield,
  void Function(FacetCharacter c, Character rig) pose,
);

Future<ui.Image> _shoot(_Cell s) async {
  final (_, yaw, close, shield, pose) = s;
  final design = facetBaseDesigns.firstWhere((d) => d.name == 'Juno');
  final look = FacetLook.ps1;
  final c = await instantiateFacet(
    FacetModel.holding(design.toSpec(), look, right: shield),
  );
  final carried = <Weapon>[
    if (shield) ...[
      await instantiateWeapon(
        buildWeaponModel(const WeaponDesign('shortSword'))!,
      ),
      await instantiateWeapon(buildWeaponModel(_bigShield)!),
    ],
  ];
  for (final w in carried) {
    attachWeapon(c, w);
  }
  final rig = Character(
    'human',
    c.root,
    c.joints,
    c.rest,
    c.hipsY,
    liftRef: FacetCharacter.liftRef,
  );
  restPose(rig);
  pose(c, rig);
  c.animate(0);
  final scene = Scene(sky: _bg, fogNear: 50, fogFar: 90)
    ..root.add(
      Node(
        mesh: _disc(1.6),
        material: Surface(color: 0xFF5A6070, lit: false),
        position: Vector3(0, -0.003, 0),
        layer: -1,
      ),
    )
    ..root.add(c.root);
  final h = c.model.spec.height;
  Vector3 target;
  double span;
  if (close) {
    Matrix4? head;
    c.root.visit(Matrix4.identity(), (n, w) {
      if (identical(n, c.joints['head'])) head = w.clone();
    });
    target = head!.getTranslation() - Vector3(0, h * 0.16, 0);
    span = h * 0.62;
  } else {
    target = Vector3(0, h * 0.55, 0);
    span = h * 1.35;
  }
  const fov = 26.0;
  final cam = Camera(yaw: yaw, pitch: -0.08, fov: fov);
  cam.position =
      target - cam.forward * (span / 2 / math.tan(fov / 2 * math.pi / 180));
  final pr = ui.PictureRecorder();
  _r.paint(
    ui.Canvas(pr),
    const ui.Size(_cell * 2.0, _cell * 2.0),
    scene,
    cam,
    look.render.copyWith(fog: false),
  );
  final pic = pr.endRecording();
  final img = await pic.toImage(_cell * 2, _cell * 2);
  pic.dispose();
  _r.clearCache();
  for (final w in carried) {
    w.dispose();
  }
  c.dispose();
  return img;
}

Future<void> _sheet(String name, String title, List<_Cell> cells) async {
  const cols = 5;
  final rows = (cells.length / cols).ceil();
  final width = _gap + cols * (_cell + _gap);
  final height = _head + rows * (_cell + _label + _gap) + _gap;
  final rec = ui.PictureRecorder();
  final canvas = ui.Canvas(rec)
    ..drawRect(
      ui.Rect.fromLTWH(0, 0, width.toDouble(), height.toDouble()),
      ui.Paint()..color = const ui.Color(0xFF1C1F24),
    );
  _text(title, 18, wide: width - 16.0).paint(canvas, const ui.Offset(8, 7));
  final keep = <ui.Image>[];
  for (final (i, s) in cells.indexed) {
    final img = await _shoot(s);
    keep.add(img);
    final x = _gap + (i % cols) * (_cell + _gap) + 0.0;
    final y = _head + (i ~/ cols) * (_cell + _label + _gap) + 0.0;
    canvas.drawImageRect(
      img,
      ui.Rect.fromLTWH(0, 0, _cell * 2.0, _cell * 2.0),
      ui.Rect.fromLTWH(x, y, _cell + 0.0, _cell + 0.0),
      ui.Paint()..filterQuality = ui.FilterQuality.medium,
    );
    _text(s.$1, 14).paint(canvas, ui.Offset(x + 3, y + _cell + 3.0));
  }
  final sheet = await rec.endRecording().toImage(width, height);
  final bytes = await sheet.toByteData(format: ui.ImageByteFormat.png);
  File('$_out/$name.png').writeAsBytesSync(bytes!.buffer.asUint8List());
  sheet.dispose();
  for (final i in keep) {
    i.dispose();
  }
}

/// [clip]'s key [k] put on [c]'s joints (as a game plays the .glb).
void _key(FacetCharacter c, FacetClip clip, int k) {
  for (final e in clip.rotations.entries) {
    final r = e.value;
    c.joints[e.key]!.rotation = Quaternion(
      r[k * 4],
      r[k * 4 + 1],
      r[k * 4 + 2],
      r[k * 4 + 3],
    );
  }
  final hips = clip.hips;
  c.joints['hips']!.position = Vector3(
    hips[k * 3],
    hips[k * 3 + 1],
    hips[k * 3 + 2],
  );
}

Future<void> _fonts() async {
  final sheet = FontLoader('Sheet');
  final f = File(r'C:\Windows\Fonts\arial.ttf');
  if (f.existsSync()) {
    sheet.addFont(Future.value(ByteData.sublistView(f.readAsBytesSync())));
  }
  await sheet.load();
  for (final (fam, files) in [
    ('PixelifySans', ['assets/fonts/PixelifySans.ttf']),
    ('Barlow', ['assets/fonts/Barlow-600.ttf', 'assets/fonts/Barlow-700.ttf']),
    (
      'MaterialIcons',
      ['$_flutter/bin/cache/artifacts/material_fonts/materialicons-regular.otf'],
    ),
    (
      'Roboto',
      ['$_flutter/bin/cache/artifacts/material_fonts/roboto-regular.ttf'],
    ),
  ]) {
    final l = FontLoader(fam);
    for (final p in files) {
      if (!File(p).existsSync()) continue;
      l.addFont(Future.value(ByteData.sublistView(File(p).readAsBytesSync())));
    }
    await l.load();
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('potion and big-gear export sheet', () async {
    await _fonts();
    Directory(_out).createSync(recursive: true);
    final drink = moveById('drinkPotion')!;
    void drinkAt(FacetCharacter c, Character rig, double t) {
      buildClip(drink, rig).apply(t);
      holdPotion(c, potionBottle());
    }

    final d = junoDesign
        .withWeapon(WeaponCarry.rightHand, const WeaponDesign('shortSword'))
        .withWeapon(WeaponCarry.leftForearm, _bigShield);
    final big = carriedBigness(d);
    final model = buildModelJob((d.toJson(), FacetLook.ps1.index));
    final frig = facetRig(model);
    FacetClip bake(double bl) => bakeGlbClip(
      'battleIdle',
      frig,
      sword: true,
      shield: true,
      loadout: Loadout.swordShield,
      bigRight: big.right,
      bigLeft: bl,
    );
    final before = bake(0), now = bake(big.left);
    const t = 0.5;
    final k = (t * glbClipFps).round();
    final stage = gearMove(
      moveById('battleIdle')!,
      sword: true,
      shield: true,
      loadout: Loadout.swordShield,
      bigRight: big.right,
      bigLeft: big.left,
    );
    const front = 0.0, threeQ = -0.65;
    await _sheet(
      'movesB',
      'drinkPotion with the bottle; largest kite shield: stage vs .glb bake '
          '(bigness ${big.left.toStringAsFixed(2)})',
      [
        for (final f in [0.1, 0.35, 0.6, 0.9, 1.0])
          (
            'drink ${(f * drink.duration).toStringAsFixed(2)} s, front',
            front,
            true,
            false,
            (c, rig) => drinkAt(c, rig, f * drink.duration),
          ),
        for (final f in [0.1, 0.35, 0.6, 0.9, 1.0])
          (
            'drink ${(f * drink.duration).toStringAsFixed(2)} s, 3/4',
            threeQ,
            true,
            false,
            (c, rig) => drinkAt(c, rig, f * drink.duration),
          ),
        for (final yaw in [0.65, threeQ]) ...[
          (
            'stage, battleIdle ${yaw > 0 ? 'shield side' : '3/4'}',
            yaw,
            false,
            true,
            (c, rig) => buildClip(stage, rig).apply(t),
          ),
          (
            '.glb before (normal size)',
            yaw,
            false,
            true,
            (c, rig) => _key(c, before, k),
          ),
          (
            '.glb now (held out)',
            yaw,
            false,
            true,
            (c, rig) => _key(c, now, k),
          ),
        ],
      ],
    );
  }, timeout: const Timeout(Duration(minutes: 10)));

  testWidgets('the Moves page with a sword held', (tester) async {
    tester.view.physicalSize = const Size(1920, 1080);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final dir = Directory.systemTemp.createTempSync('movesb_page');
    final services = (await tester.runAsync(() async {
      await _fonts();
      return ShellServices.create(appConfig, root: dir);
    }))!;
    await tester.pumpWidget(
      RepaintBoundary(
        key: const Key('s'),
        child: ShellApp(
          services: services,
          home: (_) => CreatorApp(
            home: CreatorHome(
              sfx: Sfx(enabled: false),
              library: CharacterLibrary(services.storage)..loaded = true,
              startCategory: categories.indexWhere((c) => c.id == 'moves'),
            ),
          ),
        ),
      ),
    );
    final home = tester.state<CreatorHomeState>(find.byType(CreatorHome));
    Future<void> wait(int n) async {
      for (var i = 0; i < n; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 12)),
        );
        await tester.pump(const Duration(milliseconds: 16));
      }
    }

    home.padKindOverride = PadKind.xbox;
    home.setInputMode(InputMode.pad);
    home.ctl.set(
      home.ctl.design.withWeapon(
        WeaponCarry.rightHand,
        const WeaponDesign('shortSword'),
      ),
    );
    await wait(300);
    // (The Actions row's list: the stage puts the sword away for its
    // empty-hand moves.)
    home.handlePad(PadButton.down);
    await wait(6);
    home.handlePad(PadButton.south);
    await wait(60);
    final b = tester.renderObject<RenderRepaintBoundary>(
      find.byKey(const Key('s')),
    );
    await tester.runAsync(() async {
      final img = await b.toImage(pixelRatio: 1);
      final png = await img.toByteData(format: ui.ImageByteFormat.png);
      Directory(_out).createSync(recursive: true);
      File('$_out/moves_page.png').writeAsBytesSync(png!.buffer.asUint8List());
    });
    await tester.pumpWidget(const SizedBox());
    dir.deleteSync(recursive: true);
  }, timeout: const Timeout(Duration(minutes: 5)));
}
