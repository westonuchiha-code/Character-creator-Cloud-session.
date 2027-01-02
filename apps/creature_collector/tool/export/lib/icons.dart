/// A picture of each thing that can be in the bag: its own model from the
/// Item Creator or the Room Creator, all in one file, row by row.
library;

import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:character_kit/facet.dart' show FacetLook;
import 'package:engine3d/engine3d.dart';
import 'package:item_kit/item_kit.dart';
import 'package:room_kit/room_kit.dart';

import 'item_pictures.dart';

/// Pixels a picture is wide and high, and how many stand side by side.
const iconSize = 64, iconsAcross = 10;

Future<Node> _nodeOf(Pictured p) async {
  if (p.item case final name?) {
    final d = gameItemPresets.firstWhere((d) => d.name == name);
    return (await instantiateItem(buildItemModel(d, FacetLook.clean))).root;
  }
  final t = roomObjectType(p.object!)!;
  final ways = colourwaysOf(t);
  return objectNode(
    t,
    colourway: ways.isEmpty ? null : ways[p.colourway % ways.length].id,
  );
}

/// The picture (PNG), and which is where (`names`, in order).
Future<({Uint8List png, Uint8List json})> itemIcons() async {
  final r = Renderer();
  const big = iconSize * 4;
  final rows = (itemPictures.length / iconsAcross).ceil();
  final rec = ui.PictureRecorder();
  final c = ui.Canvas(rec);
  for (final (i, p) in itemPictures.values.indexed) {
    final node = await _nodeOf(p);
    final b = boundsOf(node)!;
    final mid = Vector3(
      (b[0] + b[3]) / 2,
      (b[1] + b[4]) / 2,
      (b[2] + b[5]) / 2,
    );
    final w = b[3] - b[0], h = b[4] - b[1], l = b[5] - b[2];
    // What lies flat is looked down on, what stands from a little above.
    final flat = h < 0.35 * math.max(w, l);
    final pitch = flat ? -1.05 : -0.3, yaw = flat ? 0.35 : 0.5;
    final camera = Camera(yaw: yaw, pitch: pitch, fov: 20, near: 0.001);
    final way = camera.forward;
    final right = Vector3(math.cos(yaw), 0, -math.sin(yaw));
    final up = right.cross(way)..normalize();
    // As near as all its corners allow.
    var reach = 0.0;
    for (var k = 0; k < 8; k++) {
      final v = Vector3(
        (k & 1 == 0 ? -w : w) / 2,
        (k & 2 == 0 ? -h : h) / 2,
        (k & 4 == 0 ? -l : l) / 2,
      );
      reach = math.max(reach, math.max(v.dot(right).abs(), v.dot(up).abs()));
    }
    camera.position = mid - way * (reach / math.tan(math.pi / 18) * 1.08);
    final scene = Scene(
      sky: 0x00000000,
      fogNear: 1000,
      fogFar: 2000,
      ambient: 0xFFA0A4AC,
    );
    scene.root.add(node);
    final img = await r.renderImage(
      scene,
      camera,
      RenderOptions.clean,
      width: big,
      height: big,
    );
    c.drawImageRect(
      img,
      const ui.Rect.fromLTWH(0, 0, big * 1.0, big * 1.0),
      ui.Rect.fromLTWH(
        (i % iconsAcross) * iconSize * 1.0,
        (i ~/ iconsAcross) * iconSize * 1.0,
        iconSize * 1.0,
        iconSize * 1.0,
      ),
      ui.Paint()..filterQuality = ui.FilterQuality.medium,
    );
  }
  final all = await rec.endRecording().toImage(
    iconSize * iconsAcross,
    iconSize * rows,
  );
  final png = await all.toByteData(format: ui.ImageByteFormat.png);
  return (
    png: png!.buffer.asUint8List(),
    json: utf8.encode(
      jsonEncode({
        'size': iconSize,
        'across': iconsAcross,
        'names': [...itemPictures.keys],
      }),
    ),
  );
}
