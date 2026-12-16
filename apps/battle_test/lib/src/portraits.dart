/// Little pictures of each fighter's face (a monster's front) for the
/// party panel and the turn order, drawn once when the fight is built.
library;

import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:engine3d/engine3d.dart';

import 'field.dart';

/// Pixels across a portrait.
const portraitSize = 96;

Future<Map<String, ui.Image>> renderPortraits(BattleField field) async {
  final r = Renderer();
  final out = <String, ui.Image>{};
  for (final a in field.actors.values) {
    final scene = Scene(
      sky: 0xFF2A3A58,
      skyHorizon: 0xFF6A7C98,
      fogNear: 50,
      fogFar: 90,
    )..root.add(a.root);
    final person = a is PersonActor;
    final f = Vector3(math.sin(a.yaw), 0, math.cos(a.yaw));
    final side = Vector3(f.z, 0, -f.x);
    // A face close up; a monster from a little above its front.
    final look = person
        ? a.pos + Vector3(0, a.height - 0.2, 0)
        : a.pos + Vector3(0, a.middle, 0) + f * (a.reach * 0.5);
    final eye = person
        ? look + f * 0.75 + side * 0.22 + Vector3(0, 0.03, 0)
        : look + f * (a.reach * 1.25 + 0.35) + side * 0.3 + Vector3(0, 0.3, 0);
    final d = look - eye;
    final cam = Camera(
      fov: person ? 30 : 40,
      near: 0.05,
      yaw: math.atan2(-d.x, -d.z),
      pitch: math.atan2(d.y, math.sqrt(d.x * d.x + d.z * d.z)),
    )..position = eye;
    out[a.id] = await r.renderImage(
      scene,
      cam,
      RenderOptions.clean,
      width: portraitSize,
      height: portraitSize,
    );
    scene.root.children.clear();
  }
  r.clearCache();
  return out;
}
