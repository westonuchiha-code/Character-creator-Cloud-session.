/// Someone standing in a place: idles, talks, listens.
library;

import 'dart:typed_data';

import 'package:engine3d/engine3d.dart';

import '../exports/glb.dart';
import 'faces.dart';

class PersonView {
  PersonView._(this.root, this._moves, this._faces, this.height);

  static Future<PersonView> load(
    Uint8List bytes, {
    required double x,
    required double y,
    required double z,
    required double facing,
  }) async {
    final m = await loadGltfModel(bytes, name: 'person');
    final glb = GlbFile.parse(bytes);
    return PersonView._(
      Node(
        name: 'person',
        position: Vector3(x, y, z),
        rotation: Quaternion.axisAngle(Vector3(0, 1, 0), facing),
        children: [m.node],
      ),
      Animator(m.animations)..play('idle'),
      await Faces.load(glb, m.node),
      (glb.extras['height']! as num).toDouble(),
    );
  }

  final Node root;
  final Animator _moves;
  final Faces? _faces;
  final double height;
  String _doing = 'idle';

  void advance(double dt, {String move = 'idle', bool talking = false}) {
    if (move != _doing) _moves.play(_doing = move, fade: 0.3);
    _moves.update(dt);
    _faces?.advance(dt, talking: talking);
  }
}
