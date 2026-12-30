/// The soft shadow everything that moves stands in: the creators' own
/// blots (`shadow_blots.png`), multiplied into the ground under it.
library;

import 'dart:convert';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:engine3d/engine3d.dart';

import '../exports/glb.dart' show Json;

class ShadowsView {
  ShadowsView._(this._picture, this._blots, this._lift);

  static Future<ShadowsView> load(
    Future<Uint8List> Function(String path) file,
  ) async {
    final about = jsonDecode(
      utf8.decode(await file('effects/shadow_blots.json')),
    ) as Json;
    return ShadowsView._(
      await imageFromBytes(
        Uint8List.fromList(await file('effects/shadow_blots.png')),
      ),
      (about['blots']! as List).cast<String>(),
      (about['lift']! as num).toDouble(),
    );
  }

  final ui.Image _picture;
  final List<String> _blots;
  final double _lift;
  final Node root = Node(name: 'shadows');
  final _meshes = <String, Mesh>{};

  /// One for a thing [wide] by [deep] on the ground.
  Shade add(
    double wide,
    double deep, {
    String blot = 'roundSoft',
    double strength = 0.8,
  }) {
    final n = Node(
      name: 'shadow',
      mesh: _meshes[blot] ??= _flat(_blots.indexOf(blot)),
      material: Surface(
        texture: _picture,
        lit: false,
        clear: Clear(tint: strength, cover: 0, edge: 0, shine: 0),
      ),
      depthBias: 0.03,
    );
    root.add(n);
    return Shade._(n, wide, deep, _lift);
  }

  /// A metre square lying flat, blot [k] of the picture on it.
  Mesh _flat(int k) {
    final edge = 0.5 / _picture.width, all = _blots.length;
    final v0 = (k + edge) / all, v1 = (k + 1 - edge) / all;
    return Mesh(
      positions: Float32List.fromList([
        -0.5, 0, -0.5, 0.5, 0, -0.5, -0.5, 0, 0.5, 0.5, 0, 0.5, //
      ]),
      normals: Float32List.fromList([0, 1, 0, 0, 1, 0, 0, 1, 0, 0, 1, 0]),
      uvs: Float32List.fromList([
        edge, v0, 1 - edge, v0, edge, v1, 1 - edge, v1, //
      ]),
      indices: Uint32List.fromList([0, 2, 1, 1, 2, 3]),
    );
  }
}

class Shade {
  Shade._(this._node, this._wide, this._deep, this._lift);
  final Node _node;
  final double _wide, _deep, _lift;

  /// On the ground at [y] under something [over] metres up (it draws in
  /// as the thing rises); none if there is no ground.
  void put(double x, double? y, double z, double facing, {double over = 0}) {
    _node.visible = y != null;
    if (y == null) return;
    final k = 1 / (1 + 0.25 * over);
    _node
      ..position = Vector3(x, y + _lift, z)
      ..rotation = Quaternion.axisAngle(Vector3(0, 1, 0), facing)
      ..scale = Vector3(_wide * k, 1, _deep * k);
  }
}
