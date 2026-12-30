/// An act played on a [Car] in a scene, and what of it is drawn over the
/// picture: its effects, its lamps' glow, the washers' water on its glass,
/// a sleeper's bubble, the strands that hold it. (The Car Creator's
/// preview and the acts' own GIFs.)
library;

import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:engine3d/engine3d.dart';
import 'package:vfx_kit/vfx_kit.dart' as vfx;

import '../lights.dart';
import '../model.dart';
import '../mounts.dart' show CarSide;
import '../parts/kit.dart' show lampWinkId;
import '../parts/wipers.dart' show ScreenPane, WiperPlan;
import '../pose.dart';
import 'acts.dart';

/// [v] turned by [q], the way a node with that rotation turns its
/// children.
Vector3 _turn(Quaternion q, Vector3 v) => q.asRotationMatrix().transformed(v);

int _mix(int a, int b, double k) {
  int ch(int s) =>
      (((a >> s) & 0xFF) + (((b >> s) & 0xFF) - ((a >> s) & 0xFF)) * k).round();
  return 0xFF000000 | ch(16) << 16 | ch(8) << 8 | ch(0);
}

/// Where places in the scene are in a picture of it.
class ActView {
  ActView(this.camera, this.width, this.height)
    : focal = height / 2 / math.tan(camera.fov * math.pi / 360),
      _view = camera.view;
  final Camera camera;
  final double width, height;

  /// How many pixels a metre is, a metre away.
  final double focal;
  final Matrix4 _view;

  /// A line's pixel in a picture 360 high.
  double get unit => height / 360;

  /// Across, down, and how far off [p] is.
  (double, double, double) project(Vector3 p) {
    final c = _view.transformed3(p.clone());
    final far = math.max(0.05, -c.z);
    return (width / 2 + c.x / far * focal, height / 2 - c.y / far * focal, far);
  }

  ui.Offset at(Vector3 p) {
    final (x, y, _) = project(p);
    return ui.Offset(x, y);
  }
}

/// A car set up to act: its body under one node on its springs, its
/// wheels on the ground.
class ActRig {
  ActRig(this.car) {
    final m = car.model;
    final byName = <String, Node>{};
    final parentOf = <Node, Node>{};
    void walk(Node n) {
      byName[n.name] = n;
      for (final c in n.children) {
        parentOf[c] = n;
        walk(c);
      }
    }

    walk(car.root);
    // (What stands on the ground: the wheels and what turns or stays
    // with them. Everything else is the body.)
    final grounded = <Node>{};
    final wheelPieces = <CarPiece>[];
    for (final p in m.pieces) {
      final n = byName[p.name];
      if (n == null) continue;
      if (p.wheel || p.unsprung || p.kingpin != null || p.ground) {
        grounded.add(n);
        if (!p.ground) _corners.add(_Corner(p, n, stance));
        if (p.wheel) wheelPieces.add(p);
      }
    }
    final hubs = [for (final p in wheelPieces) p.position];
    xF = hubs.map((h) => h.x).reduce(math.max);
    xR = hubs.map((h) => h.x).reduce(math.min);
    track = hubs.map((h) => h.z.abs()).reduce(math.max) * 2;
    final parent =
        car.root.children.length == 1 &&
            car.root.children.first.name == 'car.lean'
        ? car.root.children.first
        : car.root;
    for (final n in [...parent.children]) {
      if (grounded.contains(n)) continue;
      parent.children.remove(n);
      sprung.add(n);
    }
    parent.add(sprung);
    room = [for (final c in stance.corners) c.room].reduce(math.min);
    for (final p in m.pieces) {
      final l = p.lamp, n = byName[p.name];
      if (l == null || n == null || p.mesh.positions.isEmpty) continue;
      if (!const {
        LampKind.head,
        LampKind.high,
        LampKind.indicator,
        LampKind.tail,
        LampKind.reverse,
        LampKind.fog,
      }.contains(l.kind)) {
        continue;
      }
      final ps = p.mesh.positions;
      final mid = Vector3.zero();
      for (var i = 0; i + 2 < ps.length; i += 3) {
        mid.add(Vector3(ps[i], ps[i + 1], ps[i + 2]));
      }
      mid.scale(3 / ps.length);
      lamps.add((
        l,
        n.add(Node(name: 'point.${p.name}', position: mid)),
        p.position.x + mid.x > 0,
      ));
    }
    // Each side's pop-up lamp pieces.
    for (final p in m.pieces) {
      final n = byName[p.name];
      if (n == null || !(p.mover?.startsWith('wink.') ?? false)) continue;
      _lids.add((n, p.mover == lampWinkId(CarSide.right)));
    }
    stage.add(car.root);
  }

  final Car car;

  /// The pop-up lamps' one lid, and each piece on it: where it is on the
  /// lid, and whether it is the right one's.
  final _lids = <(Node, bool)>[];

  /// How the whole car is turned on the ground, as posed.
  Quaternion turned = Quaternion.identity();

  /// The ground under its middle, as posed.
  Vector3 where = Vector3.zero();

  /// Each lamp that shines: what it is, a point at its middle, and
  /// whether it faces forward.
  final lamps = <(CarLamp, Node, bool)>[];

  /// The whole car (add this to the scene), and its body in it.
  final stage = Node(name: 'stage');
  final sprung = Node(name: 'sprung');

  /// Its windscreen (null: none).
  late final pane = ScreenPane.of(car.model.pieces);

  /// Where its parts are for a pose.
  late final stance = CarStance(car.model);
  final _corners = <_Corner>[];
  late final double xF, xR, track, room;

  void apply(Pose p) {
    final now = stance.of(p);
    turned = Quaternion.axisAngle(Vector3(0, 1, 0), p.yaw);
    where = Vector3(p.x, 0, p.z);
    stage
      ..position = now.at
      ..rotation = now.turn;
    sprung
      ..position = now.bodyAt
      ..rotation = now.bodyTurn;
    for (final cn in _corners) {
      final c = now.corners[cn.at];
      if (cn.piece.name.startsWith('axle.')) {
        // (Up and down with its wheel; it does not steer.)
        final home = cn.piece.position;
        cn.node.position =
            home + Vector3(0, c.at.y - stance.corners[cn.at].hub.y, 0);
        continue;
      }
      cn.node
        ..position =
            c.at + _turn(c.steer, cn.piece.position - stance.corners[cn.at].hub)
        ..rotation = cn.piece.wheel
            ? c.steer * Quaternion.axisAngle(cn.piece.axle, c.spin)
            : c.steer;
    }
    car.pose = CarPose(now.open, p.lights);
    // (Its blush: the fog lamps' own lenses, lit pink.)
    for (final (lamp, point, _) in lamps) {
      if (lamp.kind != LampKind.fog) continue;
      final lens = _lensOf(point);
      final own = _lenses[lens] ??= lens.material!;
      if (p.blush <= 0) {
        lens.material = p.lights.fogs ? lens.material : own;
        continue;
      }
      lens.material = Surface(
        color: _mix(0xFFFFFFFF, 0xFFFF5C94, p.blush.clamp(0.0, 1.0)),
        texture: own.texture,
        lit: false,
      );
    }
  }

  Node _lensOf(Node point) {
    late Node lens;
    car.root.visit(Matrix4.identity(), (n, _) {
      if (n.children.contains(point)) lens = n;
    });
    return lens;
  }

  /// The fog lamps' lenses as they are unlit.
  final _lenses = <Node, Surface>{};

  /// [v] of the car's own space, on its body as posed.
  Vector3 onBody(Vector3 v) =>
      stage.position +
      _turn(stage.rotation, _turn(sprung.rotation, v) + sprung.position);

  /// Where the point [name] of the car is in the scene, as posed.
  Vector3 at(String name, [Vector3? off]) {
    // (Offsets are along the car as it stands on the ground; 'ground' is
    // under its middle, whichever way up it is.)
    final far = off == null ? Vector3.zero() : _turn(turned, off);
    if (name == 'ground') return where + far;
    final p = stance.points[name];
    return onBody(p ?? stance.points['mid']!) + far;
  }

  /// Stood as it was built, its body level and its wheels straight. (What
  /// is open and lit is the next [Car.pose]'s.)
  void rest() => apply(Pose());

  /// How far up the lid is that the lamp at [point] is on (1: on none).
  double lidOf(Node point, Pose p) {
    for (final (n, isRight) in _lids) {
      if (identical(n, point) || n.children.contains(point)) {
        return (isRight ? p.lidR : p.lidL) ?? 1;
      }
    }
    return 1;
  }
}

class _Corner {
  _Corner(this.piece, this.node, CarStance s)
    : at = s.corners.indexWhere(
        (c) => c.wheel == CarStance.cornerOf(piece.name),
      );
  final CarPiece piece;
  final Node node;

  /// Its corner in the stance.
  final int at;
}

/// [card] laid on a surface: [at] says where each part of it is (across
/// and down, 0..1).
void _laid(
  ui.Canvas canvas,
  ui.Image card,
  ui.Offset Function(double u, double v) at, {
  int tint = 0xFFFFFFFF,
  bool glows = false,
}) {
  const n = 12;
  final on = <ui.Offset>[], of = <ui.Offset>[];
  for (var j = 0; j <= n; j++) {
    for (var i = 0; i <= n; i++) {
      on.add(at(i / n, j / n));
      of.add(ui.Offset(i / n * card.width, j / n * card.height));
    }
  }
  canvas.drawVertices(
    ui.Vertices(
      ui.VertexMode.triangles,
      on,
      textureCoordinates: of,
      indices: [
        for (var j = 0; j < n; j++)
          for (var i = 0; i < n; i++)
            for (final (a, b) in const [
              (0, 0),
              (1, 0),
              (1, 1),
              (0, 0),
              (1, 1),
              (0, 1),
            ])
              (j + b) * (n + 1) + i + a,
      ],
    ),
    ui.BlendMode.srcOver,
    ui.Paint()
      ..shader = ui.ImageShader(
        card,
        ui.TileMode.clamp,
        ui.TileMode.clamp,
        Matrix4.identity().storage,
        filterQuality: ui.FilterQuality.none,
      )
      ..blendMode = glows ? ui.BlendMode.plus : ui.BlendMode.srcOver
      ..colorFilter = ui.ColorFilter.mode(
        ui.Color(tint),
        ui.BlendMode.modulate,
      ),
  );
}

/// An effect that lies on the ground ([vfx.VfxEffect.flat]): its picture
/// laid down round [at], in perspective.
void _drawFlat(
  ui.Canvas canvas,
  ActView view,
  Fx f,
  ui.Image card,
  Vector3 at,
  int tint, {
  required bool glows,
}) {
  final side = f.fx.frameMetres * f.scale;
  _laid(
    canvas,
    card,
    (u, v) => view.at(
      at +
          Vector3(
            (u - f.fx.framePivotX) * side,
            0,
            (v - f.fx.framePivotY) * side,
          ),
    ),
    tint: tint,
    glows: glows,
  );
}

/// [a] times [b], channel by channel (0xAARRGGBB).
int _times(int a, int b) {
  int ch(int s) => ((a >> s & 255) * (b >> s & 255) / 255).round() << s;
  return ch(24) | ch(16) | ch(8) | ch(0);
}

/// [card], the picture of [f] now, where it is ([at]) in the scene, the
/// scene's light on things being [light] (0xFFRRGGBB): what of it takes
/// the scene's light is multiplied by it, what glows is not (vfx_kit's
/// `layerLight`). [glow]: of an effect with both in it, the part of
/// [card] that glows ([glowPart]).
void drawActEffect(
  ui.Canvas canvas,
  ActView view,
  ActRig rig,
  Fx f,
  ui.Image card,
  Vector3 at, {
  int light = 0xFFFFFFFF,
  ui.Image? glow,
}) {
  final how = vfx.pictureLight(f.fx);
  final adds = f.fx.blend == vfx.BlendMode.additive;
  if (how == vfx.PictureLight.glow || light & 0xFFFFFF == 0xFFFFFF) {
    return _drawCard(canvas, view, rig, f, card, at, f.tint, glows: adds);
  }
  final dimmed = _times(f.tint, light);
  _drawCard(canvas, view, rig, f, card, at, dimmed, glows: adds);
  if (how == vfx.PictureLight.mixed && glow != null) {
    // (What the light took off what glows, put back.)
    final rest = 0xFF000000 | (0xFFFFFF - (light & 0xFFFFFF));
    _drawCard(
      canvas,
      view,
      rig,
      f,
      glow,
      at,
      _times(f.tint, rest),
      glows: true,
    );
  }
}

/// The part of [frame] (one of an effect that partly glows) that glows,
/// its colours times how much they do.
vfx.FxImage glowPart(vfx.FxImage frame) {
  final out = vfx.FxImage(frame.width, frame.height);
  final glow = frame.glow!;
  for (var i = 0; i < glow.length; i++) {
    for (var c = 0; c < 3; c++) {
      out.rgba[i * 4 + c] = (frame.rgba[i * 4 + c] * glow[i] / 255).round();
    }
    out.rgba[i * 4 + 3] = frame.rgba[i * 4 + 3];
  }
  return out;
}

void _drawCard(
  ui.Canvas canvas,
  ActView view,
  ActRig rig,
  Fx f,
  ui.Image card,
  Vector3 at,
  int tint, {
  required bool glows,
}) {
  if (f.fx.flat) {
    return _drawFlat(canvas, view, f, card, at, tint, glows: glows);
  }
  final (sx, sy, depth) = view.project(at);
  final side = f.fx.frameMetres * f.scale * view.focal / depth;
  final dst = ui.Rect.fromLTWH(
    sx - f.fx.framePivotX * side,
    sy - f.fx.framePivotY * side,
    side,
    side,
  );
  canvas.save();
  if (f.behind && f.on == 'ground') {
    // (The ground hides what of it would be under it.)
    canvas.clipRect(
      ui.Rect.fromLTRB(
        0,
        0,
        view.width,
        view.project(Vector3(at.x, 0, at.z)).$2,
      ),
    );
  }
  if (f.aim case final aim?) {
    final (tx, ty, _) = view.project(at + _turn(rig.turned, aim) * 0.3);
    canvas
      ..translate(sx, sy)
      ..rotate(
        math.atan2(ty - sy, tx - sx) + (f.fx.aimDegrees ?? 0) * math.pi / 180,
      )
      ..translate(-sx, -sy);
  }
  canvas.drawImageRect(
    card,
    ui.Rect.fromLTWH(0, 0, card.width.toDouble(), card.height.toDouble()),
    dst,
    ui.Paint()
      ..filterQuality = ui.FilterQuality.none
      ..blendMode = glows ? ui.BlendMode.plus : ui.BlendMode.srcOver
      ..colorFilter = ui.ColorFilter.mode(
        ui.Color(tint),
        ui.BlendMode.modulate,
      ),
  );
  canvas.restore();
}

/// The washers' water on the windscreen [age] seconds after they began,
/// cleared where the wipers have been. [card]: `washer_drops` now.
void drawWater(
  ui.Canvas canvas,
  ActView view,
  ActRig rig,
  ui.Image card,
  double age, {
  int light = 0xFFFFFFFF,
}) {
  final pane = rig.pane;
  if (pane == null) return;
  ui.Offset on(double z, double v) => view.at(rig.onBody(pane.at(z, v, 0.012)));
  final glass = ui.Path()
    ..addPolygon([
      on(-pane.footHalf, 0),
      on(pane.footHalf, 0),
      on(pane.topHalf, pane.tall),
      on(-pane.topHalf, pane.tall),
    ], true);
  // (How far over the blades have been so far.)
  final gone = age - washerSoak > wipeEach / 2 ? 1.0 : wipedAt(age);
  var wet = glass;
  if (gone > 0.01) {
    final side = rig.car.model.mounts.cabin.driverSide;
    for (final w in WiperPlan.of(pane, side)) {
      const n = 14;
      ui.Offset tip(double r, int i) {
        final a = w.parked + w.sweep * gone * i / n;
        return on(w.z - w.side * r * math.cos(a), w.v + r * math.sin(a));
      }

      wet = ui.Path.combine(
        ui.PathOperation.difference,
        wet,
        ui.Path()..addPolygon([
          for (var i = 0; i <= n; i++) tip(w.to, i),
          for (var i = n; i >= 0; i--) tip(w.from, i),
        ], true),
      );
    }
  }
  canvas
    ..save()
    ..clipPath(wet);
  final fx = vfx.washerDrops;
  _laid(canvas, card, (u, v) {
    final p = pane.at(
      (u - fx.framePivotX) * fx.frameMetres,
      pane.tall / 2 + (fx.framePivotY - v) * fx.frameMetres,
      0.012,
    );
    return view.at(rig.onBody(p));
  }, tint: light);
  canvas.restore();
}

/// Everywhere its glass (its windscreen alone: [screenOnly]) faces the
/// camera, in the picture.
ui.Path glassPath(ActView view, ActRig rig, {bool screenOnly = false}) {
  final out = ui.Path();
  rig.stage.visit(Matrix4.identity(), (n, world) {
    final m = n.mesh;
    if (m == null) return;
    if (screenOnly
        ? n.name != 'glass.windscreen'
        : !n.name.startsWith('glass.')) {
      return;
    }
    ui.Offset p(int i) => view.at(
      world.transformed3(
        Vector3(
          m.positions[i * 3],
          m.positions[i * 3 + 1],
          m.positions[i * 3 + 2],
        ),
      ),
    );
    for (var i = 0; i + 2 < m.indices.length; i += 3) {
      final a = p(m.indices[i]), b = p(m.indices[i + 1]);
      final c = p(m.indices[i + 2]);
      final e = b - a, f = c - a;
      // (Down is positive in the picture: a front face turns this way.)
      if (e.dx * f.dy - e.dy * f.dx >= 0) continue;
      out.addPolygon([a, b, c], true);
    }
  });
  return out;
}

final _still = math.Random(7);
final _spots = [
  for (var i = 0; i < 64; i++)
    (_still.nextDouble(), _still.nextDouble(), _still.nextDouble()),
];

/// The washers' two jets, up off the bonnet and onto the glass.
void drawJets(
  ui.Canvas canvas,
  ActView view,
  ActRig rig,
  double age, {
  int light = 0xFFFFFFFF,
}) {
  const spray = 0.75, fly = 0.22;
  if (age <= 0 || age >= spray + fly) return;
  final s = rig.pane;
  if (s == null) return;
  final (_, _, depth) = view.project(rig.onBody(s.at(0, s.tall / 2)));
  final m = view.focal / depth;
  for (final w in rig.car.model.pieces) {
    if (!w.name.startsWith('washer.')) continue;
    final b = w.mesh.bounds;
    final nozzle =
        Vector3((b[0] + b[3]) / 2, b[4], (b[2] + b[5]) / 2) + w.position;
    for (final (i, (a, b, c)) in _spots.indexed) {
      final born = spray * i / 64, k = (age - born) / fly;
      if (k <= 0 || k >= 1) continue;
      final to = s.at(
        nozzle.z + (a - 0.5) * 0.42 * 2 * s.footHalf,
        (0.4 + 0.55 * b) * s.tall,
      );
      final p =
          nozzle +
          (to - nozzle) * k +
          Vector3(0.05, 0.42, 0) * (4 * k * (1 - k) * 0.5);
      final (x, y, _) = view.project(rig.onBody(p));
      final size = (0.045 + 0.04 * c) * m;
      canvas.drawRect(
        ui.Rect.fromCenter(
          center: ui.Offset(x, y),
          width: size,
          height: size * 1.4,
        ),
        ui.Paint()
          ..isAntiAlias = false
          ..color = ui.Color(_times(c > 0.6 ? 0xFFFFFFFF : 0xFFA8DCFF, light)),
      );
    }
  }
}

/// The glow over each lit lamp that faces the camera: what makes them
/// read as eyes.
void drawLampGlow(ui.Canvas canvas, ActView view, ActRig rig, Pose pose) {
  // The lamps' glow: what makes them read as eyes. Only those
  // that face the camera.
  final worlds = <Node, Vector3>{};
  rig.stage.visit(Matrix4.identity(), (n, world) {
    if (n.name.startsWith('point.light')) {
      worlds[n] = world.transformed3(Vector3.zero());
    }
  });
  for (final (lamp, node, forward) in rig.lamps) {
    final rosy = lamp.kind == LampKind.fog && pose.blush > 0;
    final level = rosy ? LampLevel.full : pose.lights.level(lamp);
    if (level == LampLevel.off) continue;
    if (lamp.kind == LampKind.tail && level != LampLevel.full) continue;
    final lid = rig.lidOf(node, pose);
    if (lid < 0.12) continue;
    final at = worlds[node];
    if (at == null) continue;
    final facing = _turn(rig.stage.rotation, Vector3(forward ? 1 : -1, 0, 0));
    final to = (view.camera.position - at)..normalize();
    if (facing.dot(to) < 0.25) continue;
    final (gx, gy, depth) = view.project(at);
    final k = rosy ? pose.blush.clamp(0.0, 1.0) : 1.0;
    final (size, colour) = switch (lamp.kind) {
      LampKind.fog when rosy => (0.42, 0xFFFF3C80),
      LampKind.head => (level == LampLevel.full ? 0.36 : 0.2, 0xFFFFF6D8),
      LampKind.high => (0.3, 0xFFFFFFFF),
      LampKind.indicator => (0.2, 0xFFFFA820),
      LampKind.tail => (0.2, 0xFFFF3020),
      LampKind.fog => (0.16, 0xFFFFE8A0),
      _ => (0.14, 0xFFFFFFFF),
    };
    final pr = size * (0.55 + 0.45 * lid) * view.focal / depth;
    final c = ui.Offset(gx, gy);
    canvas.drawCircle(
      c,
      pr,
      ui.Paint()
        ..blendMode = ui.BlendMode.plus
        ..shader = ui.Gradient.radial(
          c,
          pr,
          [
            ui.Color(colour).withValues(alpha: (rosy ? 0.4 : 0.85) * k),
            ui.Color(colour).withValues(alpha: 0.28 * k),
            ui.Color(colour).withValues(alpha: 0),
          ],
          [0, 0.35, 1],
        ),
    );
  }
}

/// The sleeper's bubble, [t] seconds into the act.
void drawBubble(
  ui.Canvas canvas,
  ActView view,
  ActRig rig,
  Pose pose,
  double t,
) {
  if (pose.bubble > 0.005) {
    // The sleeper's bubble: out of one side of its nose, clear of
    // the car, so that it is seen against the ground.
    final r = pose.bubble;
    final nostril = bubbleFrom;
    final (nx, ny, _) = view.project(rig.at('nose', nostril));
    final (bx, by, depth) = view.project(
      rig.at(
        'nose',
        nostril + Vector3(0.62, 0.42, 0.66).normalized() * (r + 0.03),
      ),
    );
    final pr = r * view.focal / depth;
    final wob = 1 + 0.035 * math.sin(t * 9);
    final c = ui.Offset(bx, by);
    final oval = ui.Rect.fromCenter(
      center: c,
      width: pr * 2 * wob,
      height: pr * 2 / wob,
    );
    canvas.drawLine(
      ui.Offset(nx, ny),
      c,
      ui.Paint()
        ..strokeWidth = 2.4 * view.unit
        ..color = const ui.Color(0xD0A8DCFF),
    );
    canvas.drawOval(
      oval,
      ui.Paint()
        ..shader = ui.Gradient.radial(
          c,
          pr * 1.05,
          const [
            ui.Color(0x309CD8FF),
            ui.Color(0x669CD8FF),
            ui.Color(0xD078C4FF),
          ],
          const [0, 0.7, 1],
        ),
    );
    canvas.drawOval(
      oval,
      ui.Paint()
        ..style = ui.PaintingStyle.stroke
        ..strokeWidth = 1.4 * view.unit
        ..color = const ui.Color(0xF0E4F6FF),
    );
    canvas.drawOval(
      ui.Rect.fromCenter(
        center: ui.Offset(bx - pr * 0.4, by - pr * 0.42),
        width: pr * 0.5,
        height: pr * 0.3,
      ),
      ui.Paint()..color = const ui.Color(0xF0FFFFFF),
    );
  }
}

/// The strands that hold it to pegs in the ground.
void drawStrands(ui.Canvas canvas, ActView view, ActRig rig, Pose pose) {
  if (pose.web > 0) {
    // Strands from its edges down to pegs that do not move.
    for (final (i, (from, to)) in rig.stance.strands.indexed) {
      final (ax, ay, _) = view.project(rig.onBody(from));
      final (bx, by, _) = view.project(to);
      for (final (off, wide) in const [(0.0, 3.0), (7.0, 1.6), (-6.0, 1.6)]) {
        canvas.drawPath(
          ui.Path()
            ..moveTo(ax + off * 0.4 * view.unit, ay)
            ..quadraticBezierTo(
              (ax + bx) / 2,
              (ay + by) / 2 + (12 + i % 3 * 4) * view.unit,
              bx + off * view.unit,
              by,
            ),
          ui.Paint()
            ..style = ui.PaintingStyle.stroke
            ..strokeWidth = wide * view.unit
            ..color = const ui.Color(0xE8F4F4FF),
        );
      }
    }
  }
}
