/// Something somebody holds out to you: the Item Creator's own file, its
/// `grip` on the giver's, from when the hand closes until it is yours.
library;

import 'dart:math' as math;
import 'dart:typed_data';

import 'package:engine3d/engine3d.dart';

import 'person_view.dart';

class HeldView {
  HeldView._(this._item);

  static Future<HeldView> load(Uint8List bytes) async {
    final item = await loadGltf(bytes, name: 'item');
    final grip = item.find('grip')!.position;
    return HeldView._(
      Node(
        name: 'held',
        children: [item..position = Vector3(-grip.x, -grip.y, -grip.z)],
      ),
    );
  }

  final Node _item;
  Node? _on;

  /// In [who]'s right hand while that is closed (null: in nobody's): upright
  /// as it is held out, its front to who gets it.
  void show(PersonView? who) {
    final on = who?.hands.shown['R'] == 'grab'
        ? who!.root.find('grip_R')
        : null;
    if (identical(on, _on)) return;
    _on?.children.remove(_item);
    (_on = on)?.children.add(
      _item
        ..scale = Vector3.all(who!.gear)
        ..rotation = Quaternion.axisAngle(Vector3(1, 0, 0), math.pi / 2),
    );
  }
}
