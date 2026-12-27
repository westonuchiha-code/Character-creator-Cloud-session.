// Items in the hand: each at its exported grip (`hold`) on the hand's
// attach point (grip_R, scaled by its gearScale), as a game puts it, in
// the smallest and the biggest hand there is and one between, seen from the
// palm's side and from the back of the hand, the arm held out.
//
//   cd apps/character_creator && flutter test tool/item_hold_sheet_test.dart
//     --enable-impeller --enable-flutter-gpu
//     --dart-define=OUT=/some/dir       (writes item_hold.png)
//     --dart-define=ITEMS=flashlight    (default: every one in _turns)
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:character_kit/facet.dart';
import 'package:engine3d/engine3d.dart';
import 'package:engine3d/gpu.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:item_kit/item_kit.dart';

import '../test/equip_fit_common.dart' show equipBases;

const _out = String.fromEnvironment('OUT', defaultValue: 'build/item_hold');
const _items = String.fromEnvironment('ITEMS');
const _cell = 260;

/// How each lies in the hand: the item's own axis that points on along the
/// grip (+Z), and the one that faces away from the palm or up the arm.
final _turns = <String, Quaternion>{
  // (Lens forward, switch under the thumb.)
  'flashlight': Quaternion.axisAngle(Vector3(0, 1, 0), -math.pi / 2),
  // (Nozzle at the thumb's end.)
  'sprayCan': Quaternion.axisAngle(Vector3(1, 0, 0), math.pi / 2),
  // (Its back on the palm, its screen out at the thumb's end.)
  'barPhone': _phone,
  'flipPhone': _phone,
};
final _phone = Quaternion.axisAngle(Vector3(1, 1, 0).normalized(), math.pi);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('item hold sheet', () async {
    expect(await GpuRenderer.prepare(), isTrue);
    final gpu = GpuRenderer();
    final kinds = _items.isEmpty ? _turns.keys.toList() : _items.split(',');
    double hand(CharacterDesign d) => d.toSpec().handW;
    final by = [...equipBases]
      ..sort((a, b) => hand(a.$2).compareTo(hand(b.$2)));
    final rows = [by.first, by[by.length ~/ 2], by.last];
    final rec = ui.PictureRecorder();
    final canvas = ui.Canvas(rec);
    for (final (i, (name, d)) in rows.indexed) {
      final spec = d.toSpec();
      // ignore: avoid_print
      print(
        'row $i: $name, hand ${(spec.handW * 1000).round()} mm, '
        'gear x${weaponScale(spec).toStringAsFixed(2)}',
      );
      for (final (j, id) in kinds.indexed) {
        final k = plainKind(id)!;
        final v = await buildItemNode(
          ItemKit.repair(
            GameItemDesign(
              name: k.label,
              family: k.family,
              parts: {
                '${k.family}Kind': k.id,
                '${k.family}Way': '${k.id}.${k.ways.first.id}',
              },
            ),
          ),
        );
        final c = await instantiateFacet(
          FacetModel.holding(spec, FacetLook.ps1, rightHand: HandShape.claw),
        );
        final seat = facetAttachPoints(spec)
            .firstWhere((p) => p.name == 'grip_R');
        final turn = seat.rotation * _turns[id]!;
        final s = seat.gearScale!;
        v.root
          ..rotation = turn
          ..scale = Vector3.all(s)
          ..position =
              seat.offset -
              Matrix4.compose(
                Vector3.zero(),
                turn,
                Vector3.all(s),
              ).transformed3(v.model.info.hold);
        c.joints['handR']!.children.add(v.root);
        // (The arm held out in front, clear of the legs.)
        final arm = c.joints['upperArmR']!;
        arm.rotation =
            Quaternion.axisAngle(Vector3(1, 0, 0), -1.45) * arm.rotation;
        c.animate(0);
        final scene = Scene(sky: 0xFF3A3F47)..root.add(c.root);
        late Matrix4 at;
        c.root.visit(Matrix4.identity(), (n, m) {
          if (n == c.joints['handR']) at = m.clone();
        });
        final target = at.transformed3(seat.offset);
        final span = 0.34 * s;
        for (final (n, yaw) in const [-0.7, 1.2].indexed) {
          final cam = Camera(yaw: yaw, pitch: -0.25, fov: 26);
          cam.position =
              target - cam.forward * (span / 2 / math.tan(13 * math.pi / 180));
          canvas.drawImage(
            await gpu.renderImage(
              scene,
              cam,
              FacetLook.ps1.render.copyWith(fog: false),
              width: _cell,
              height: _cell,
            ),
            ui.Offset((j * 2.0 + n) * _cell, i * _cell + 0.0),
            ui.Paint(),
          );
        }
        c.dispose();
      }
    }
    final sheet = await rec.endRecording().toImage(
      _cell * 2 * kinds.length,
      _cell * rows.length,
    );
    final png = await sheet.toByteData(format: ui.ImageByteFormat.png);
    Directory(_out).createSync(recursive: true);
    File('$_out/item_hold.png').writeAsBytesSync(png!.buffer.asUint8List());
  }, timeout: Timeout.none);
}
