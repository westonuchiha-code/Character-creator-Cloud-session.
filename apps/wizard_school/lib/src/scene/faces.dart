/// A character's face pictures, from its own file: blinking and talking.
library;

import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:engine3d/engine3d.dart';

import '../exports/glb.dart';

class Faces {
  Faces._(this._material, this._pictures, this._mouths, Json timing)
    : _every = _number(timing, 'blinkEvery'),
      _phase = _number(timing, 'blinkPhase'),
      _length = _number(timing, 'blinkLength'),
      _rate = _number(timing, 'talkRate');

  static double _number(Json j, String k) => (j[k]! as num).toDouble();

  static Future<Faces?> load(GlbFile glb, Node root) async {
    final about = glb.extras['faces'] as Json?;
    final node = root.find('mesh_face');
    if (about == null || node == null) return null;
    final material = node.parts?.first.$3 ?? node.material;
    if (material == null) return null;
    final textures = about['textures']! as Json;
    final list = (glb.json['textures']! as List).cast<Json>();
    final mouths = [
      for (final m in (about['lipSync']! as List).cast<Json>())
        m['face']! as String,
    ];
    final pictures = <String, ui.Image>{};
    for (final n in {about['default']! as String, 'face_blink', ...mouths}) {
      final source = list[textures[n]! as int]['source']! as int;
      pictures[n] = await imageFromBytes(
        Uint8List.fromList(glb.imageBytes(source)),
      );
    }
    pictures['rest'] = pictures[about['default']]!;
    return Faces._(material, pictures, mouths, about['timing']! as Json);
  }

  final Surface _material;
  final Map<String, ui.Image> _pictures;
  final List<String> _mouths;

  /// Kept while something is between the lips: its mouth, not blinking
  /// (a blink has a mouth of its own).
  String? held;
  final double _every, _phase, _length, _rate;
  double _time = 0;

  void advance(double dt, {bool talking = false}) {
    _time += dt;
    var name = held ?? 'rest';
    if (held != null) {
      // (As it is.)
    } else if ((_time + _phase) % _every < _length) {
      name = 'face_blink';
    } else if (talking) {
      name = _mouths[(_time * _rate).floor() * 3 % _mouths.length];
    }
    _material.texture = _pictures[name];
  }
}
