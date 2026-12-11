// Before/after pictures for the character-fix pass.
//   flutter test tool/charfix_sheet_test.dart --dart-define=OUT=dir --dart-define=MODE=face|hands|prints --dart-define=TAG=before
import 'dart:io';
import 'dart:ui' as ui;

import 'package:character_creator/src/render.dart';
import 'package:character_kit/facet.dart';
import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';

const _out = String.fromEnvironment('OUT', defaultValue: '.');
const _mode = String.fromEnvironment('MODE', defaultValue: 'face');
const _tag = String.fromEnvironment('TAG', defaultValue: 'after');
const _cell = 360;

Future<ui.Image> _shot(Renderer r, CharacterDesign d, Framing f) async {
  final look = FacetLook.named('ps1');
  final model = FacetModel.build(d.toSpec(), look);
  final c = await instantiateFacet(model);
  relaxArms(c);
  final scene = Scene(sky: 0xFF3A3F47, fogNear: 50, fogFar: 90)
    ..root.add(c.root);
  final cam = frameCamera(model.spec, f);
  final pr = ui.PictureRecorder();
  r.paint(
    ui.Canvas(pr),
    ui.Size(_cell + 0.0, _cell + 0.0),
    scene,
    cam,
    look.render.copyWith(fog: false),
  );
  final pic = pr.endRecording();
  final img = await pic.toImage(_cell, _cell);
  pic.dispose();
  r.clearCache();
  c.dispose();
  return img;
}

CharacterDesign _face(CharacterDesign d, Map<String, Object?> over) =>
    d.copyWith(face: FaceDesign.fromJson({...d.face.toJson(), ...over}));

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('sheet', () async {
    final base = junoDesign;
    final knit = base.copyWith(top: 'knit_crewneck_chunky');
    final tee = base.copyWith(top: 'tee_boxy_oversized');
    final shots = <(Framing, CharacterDesign)>[
      if (_mode == 'face') ...[
        for (final v in [0.5, 2.0])
          (Framing.face, _face(base, {'noseStyle': 'tick', 'noseW': v})),
        for (final v in [0.5, 2.0])
          (Framing.face, _face(base, {'browStyle': 'thinArch', 'browThick': v})),
      ],
      if (_mode == 'hands') ...[
        for (final id in FacetParts.inSlot(PartSlot.hands).take(1))
          (Framing.hands, base.copyWith(accessories: {PartSlot.hands: id.id})),
      ],
      if (_mode == 'prints') ...[
        // Knit, crop tee, knit again: before (print gone), after (kept).
        (Framing.torso, knit),
        (Framing.torso, knit.copyWith(allOver: allOverIds.first, print: 'knit_dragon_crest')),
        // Word, then no word: before (picture gone), after (back).
        (Framing.torso, tee),
        (Framing.torso, tee.copyWith(print: printArtIds.first)),
      ],
    ];
    final r = Renderer();
    final imgs = [for (final s in shots) await _shot(r, s.$2, s.$1)];
    final rec = ui.PictureRecorder();
    final cv = ui.Canvas(rec);
    for (final (i, img) in imgs.indexed) {
      cv.drawImage(img, ui.Offset(i * (_cell + 4.0), 0), ui.Paint());
    }
    final pic = rec.endRecording();
    final sheet = await pic.toImage(imgs.length * (_cell + 4), _cell);
    final png = await sheet.toByteData(format: ui.ImageByteFormat.png);
    final f = File('$_out/${_mode}_$_tag.png')..parent.createSync(recursive: true);
    f.writeAsBytesSync(png!.buffer.asUint8List());
    // ignore: avoid_print
    print(f.path);
  }, timeout: const Timeout(Duration(minutes: 10)));
}
