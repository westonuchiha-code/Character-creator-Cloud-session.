/// A creator's file read off the screen's own time: its shapes, bones and
/// moves on another core, then its pictures one by one.
library;

import 'dart:convert';
import 'dart:isolate';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:engine3d/engine3d.dart';

import '../exports/glb.dart';

class Model<T> {
  Model._(this.node, this.animations, this.also, this.pictures, this.surfaces);
  final Node node;
  final Map<String, AnimationClip> animations;

  /// What else was read of the file.
  final T also;

  /// Its pictures, by their number in the file.
  final Map<int, ui.Image> pictures;

  /// All it is painted with.
  final List<Surface> surfaces;

  /// It is not to be drawn again.
  void letGo() => pictures.values.forEach(releaseImage);
}

typedef _Read<T> = ({
  Node node,
  Map<String, AnimationClip> animations,
  T also,
  List<(Surface, int?)> painted,
  Map<int, Uint8List> pictures,
});

/// Reads [bytes] (a .glb). [also]: what else is wanted of it, done on the
/// other core too (it may hold on to nothing but plain values). [more]:
/// pictures wanted besides those its shapes are painted with.
Future<Model<T>> readModel<T>(
  Uint8List bytes,
  T Function(GlbFile, Node) also, {
  Iterable<int> Function(GlbFile)? more,
}) =>
    // (Nothing here holds on to [bytes] while it waits: an area is 70 MB.)
    _made(_elsewhere(TransferableTypedData.fromList([bytes]), also, more));

Future<Model<T>> _made<T>(Future<_Read<T>> reading) async {
  final read = await reading;
  final pictures = <int, ui.Image>{};
  // (Each let go of as soon as it is a picture.)
  for (final i in [...read.pictures.keys]) {
    pictures[i] = await imageFromBytes(read.pictures.remove(i)!);
  }
  for (final (surface, picture) in read.painted) {
    if (picture != null) surface.texture = pictures[picture];
  }
  return Model._(read.node, read.animations, read.also, pictures, [
    for (final (s, _) in read.painted) s,
  ]);
}

// (By itself: what is sent holds only what is named here.)
Future<_Read<T>> _elsewhere<T>(
  TransferableTypedData bytes,
  T Function(GlbFile, Node) also,
  Iterable<int> Function(GlbFile)? more,
) => Isolate.run(() => _read(bytes, also, more));

Future<_Read<T>> _read<T>(
  TransferableTypedData sent,
  T Function(GlbFile, Node) also,
  Iterable<int> Function(GlbFile)? more,
) async {
  final bytes = sent.materialize().asUint8List();
  final glb = GlbFile.parse(bytes);
  final materials = (glb.json['materials'] as List? ?? const []).cast<Json>();
  // (Pictures can only be made on the screen's own core: the shapes are read
  // from a file without any, its materials called by their numbers.)
  final model = await loadGltfModel(
    _with(bytes, {
      ...glb.json,
      'images': [
        for (final _ in glb.json['images'] as List? ?? const [])
          const <String, Object?>{},
      ],
      'materials': [
        for (final (i, m) in materials.indexed) {...m, 'name': '$i'},
      ],
    }),
  );
  final textures = (glb.json['textures'] as List? ?? const []).cast<Json>();
  final painted = <Surface, int?>{};
  void paint(Surface? s) {
    if (s == null || painted.containsKey(s)) return;
    final m = s.name.isEmpty ? null : materials[int.parse(s.name)];
    final t = (m?['pbrMetallicRoughness'] as Json?)?['baseColorTexture'];
    painted[s] = t is Json
        ? textures[t['index']! as int]['source'] as int?
        : null;
    s.name = (m?['name'] as String?) ?? '';
  }

  void walk(Node n) {
    paint(n.material);
    for (final p in n.parts ?? const <(int, int, Surface)>[]) {
      paint(p.$3);
    }
    n.children.forEach(walk);
  }

  walk(model.node);
  return (
    node: model.node,
    animations: model.animations,
    also: also(glb, model.node),
    painted: [for (final e in painted.entries) (e.key, e.value)],
    pictures: {
      for (final i in {...painted.values.nonNulls, ...?more?.call(glb)})
        i: glb.imageBytes(i),
    },
  );
}

/// The same .glb saying [json] instead (written over what it said, if that
/// has the room).
Uint8List _with(Uint8List glb, Json json) {
  final said = utf8.encode(jsonEncode(json));
  final d = ByteData.sublistView(glb);
  final room = d.getUint32(12, Endian.little);
  if (said.length <= room) {
    return glb
      ..setRange(20, 20 + said.length, said)
      ..fillRange(20 + said.length, 20 + room, 0x20);
  }
  final rest = Uint8List.sublistView(glb, 20 + room);
  final long = (said.length + 3) ~/ 4 * 4;
  final out = Uint8List(20 + long + rest.length)
    ..setRange(0, 20, glb)
    ..setRange(20, 20 + said.length, said)
    ..fillRange(20 + said.length, 20 + long, 0x20)
    ..setRange(20 + long, 20 + long + rest.length, rest);
  ByteData.sublistView(out)
    ..setUint32(8, out.length, Endian.little)
    ..setUint32(12, long, Endian.little);
  return out;
}
