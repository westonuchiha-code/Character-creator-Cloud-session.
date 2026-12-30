/// An item as plain data (buildable off the UI thread), what a game needs
/// to hold and drink it ([ItemInfo]), and the item in a scene with its
/// floaties moving.
library;

import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:character_kit/facet.dart' show FacetLook, facetSortGroup;
import 'package:engine3d/engine3d.dart';

import 'build.dart';
import 'design.dart';

/// How a piece is drawn.
enum Surf {
  /// Painted, solid (caps, labels, cans, cartons).
  solid,

  /// The container's body: clear glass or plastic, or solid.
  body,

  /// The liquid: see-through by its clarity, or solid.
  liquid,

  /// Vape smoke: a pale see-through ribbon, both sides.
  smoke,

  /// Clear glass bits: a ramune marble, a crystal stopper, droplets.
  gem,
}

/// What moves a piece in the preview.
enum Motion { none, orbitz, boba, marble, bubble, smoke }

/// One piece: a mesh with the baked light in its colours.
class ItemPiece {
  ItemPiece(
    this.name,
    this.mesh,
    this.surf, {
    Vector3? position,
    this.motion = Motion.none,
    this.seed = 0,
    this.carrier = false,
    this.rotation,
  }) : position = position ?? Vector3.zero();
  final String name;
  final Mesh mesh;
  final Surf surf;

  /// Where it sits (a floatie: its rest place, in the item's frame).
  final Vector3 position;
  final Motion motion;

  /// A floatie's own randomness (phase, speed).
  final int seed;

  /// Part of the carton or opener, not the item.
  final bool carrier;

  /// How it is turned about [position] (null: not turned): a chest's lid
  /// is built shut round its hinge and turned open here, so a game turns
  /// the same node.
  final Quaternion? rotation;
}

/// Where floaties may be: for heights of the liquid (built upright), the
/// furthest a floatie's middle may go from the axis.
class FloatRoom {
  const FloatRoom(this.ys, this.rMax, this.rMin, this.ball);
  final List<double> ys, rMax;

  /// The closest to the axis (round a straw), and the floaties' radius.
  final double rMin, ball;

  double get lo => ys.first;
  double get hi => ys.last;

  double at(double y) {
    if (ys.isEmpty) return 0;
    if (y <= ys.first) return rMax.first;
    for (var i = 0; i + 1 < ys.length; i++) {
      if (y <= ys[i + 1]) {
        final t = (y - ys[i]) / math.max(1e-9, ys[i + 1] - ys[i]);
        return rMax[i] + (rMax[i + 1] - rMax[i]) * t;
      }
    }
    return rMax.last;
  }
}

/// How the built-upright item is placed: turned about Z by [turn]
/// (radians: a fish laid down, a blood bag hung) then moved by [offset].
class Placing {
  const Placing(this.turn, this.offset);
  final double turn;
  final Vector3 offset;

  static final none = Placing(0, Vector3.zero());

  Vector3 apply(Vector3 p) {
    if (turn == 0) return p + offset;
    final c = math.cos(turn), s = math.sin(turn);
    return Vector3(p.x * c - p.y * s, p.x * s + p.y * c, p.z) + offset;
  }

  Quaternion get rotation => Quaternion.axisAngle(Vector3(0, 0, 1), turn);
}

/// Floaties for a game: what they are, how many and how they behave.
class FloatieInfo {
  const FloatieInfo(this.kind, this.count, this.behaviour, this.color);
  final String kind, behaviour;
  final int count, color;
}

/// What a game needs to show, hold and drink an item (metres, +Y up,
/// its front +Z). Keys, coins and gems leave the drink's fields at rest
/// and carry their own data in [game] and their points in [points].
class ItemInfo {
  ItemInfo({
    required this.family,
    this.container = '',
    this.material = '',
    this.cap = 'none',
    this.volumeMl = 0,
    this.liquidMl = 0,
    this.liquidColor = 0,
    this.clarity = 'opaque',
    this.glow = false,
    this.fizz = false,
    this.smoke,
    this.floaties = const [],
    required this.hold,
    this.holdRadius = 0,
    Vector3? spout,
    required this.bounds,
    this.label = 'none',
    this.carrier = 'none',
    this.game = const {},
    this.points = const {},
    this.icon,
    this.bite,
  }) : spout = spout ?? hold;

  /// Where a mouth holds it (null: it is not carried in one): the point
  /// that goes on a character's `mouth` attach point (at its -Z end, or at
  /// its +Z end: then it is held turned round), and how far its other end
  /// hangs down, radians.
  final (Vector3, double)? bite;

  /// How it stands on a character's `mouth` attach point: in that node's
  /// frame, before the node's `gearScale`.
  ({Vector3 position, Quaternion rotation})? get inMouth {
    if (bite == null) return null;
    final (point, hang) = bite!;
    final c = math.cos(hang / 2), s = math.sin(hang / 2);
    final turn = point.z > 0 ? Quaternion(0, c, s, 0) : Quaternion(s, 0, 0, c);
    // (Through a matrix: [Quaternion.rotated] turns the other way.)
    final at = Matrix4.compose(Vector3.zero(), turn, Vector3.all(1));
    return (position: -at.transformed3(point), rotation: turn);
  }

  /// Its own icon view (null: its whole-item shot's angle).
  final IconView? icon;

  /// The family's own game data (JSON values).
  final Map<String, Object?> game;

  /// Named points beside [hold] (a key's tip, a gem's mount): empty
  /// nodes in the .glb.
  final Map<String, Vector3> points;
  final String family, container, material, cap, clarity, label, carrier;
  final double volumeMl, liquidMl;
  final int liquidColor;
  final bool glow, fizz;

  /// The smoke's colour if it holds vape smoke.
  final int? smoke;
  final List<FloatieInfo> floaties;

  /// Where a hand grips it (the axis there) and how thick it is there.
  final Vector3 hold;
  final double holdRadius;

  /// Where a mouth goes to drink (the straw's tip, the opening).
  final Vector3 spout;

  /// The item alone (no carton or opener): min and max corners.
  final (Vector3, Vector3) bounds;
}

/// A camera shot of an item: looking at [target] across [span] metres.
class ItemShot {
  const ItemShot(this.target, this.span, this.pitch, this.yaw);
  final Vector3 target;
  final double span, pitch, yaw;

  Camera camera({double fov = 26}) {
    final cam = Camera(yaw: yaw, pitch: pitch, fov: fov, near: 0.005);
    cam.position =
        target - cam.forward * (span / 2 / math.tan(fov / 2 * math.pi / 180));
    return cam;
  }
}

/// How an item is turned for its inventory icon, the angle it is told
/// apart from at a glance: seen from [yaw] and [pitch] (0, 0: its front;
/// a pitch of -pi/2: straight down on it), then turned [roll] on the
/// picture, anticlockwise. A long thin thing lies corner to corner, so it
/// is drawn as big as the square lets it; a flat one is seen face on.
/// Radians.
class IconView {
  const IconView({this.yaw = 0, this.pitch = 0, this.roll = 0});
  final double yaw, pitch, roll;
}

/// An item as plain data: pieces and one texture page.
class ItemModel {
  ItemModel({
    required this.design,
    required this.look,
    required this.pieces,
    required this.page,
    required this.pageSize,
    required this.info,
    required this.shots,
    required this.room,
    required this.placing,
    required this.clearBody,
    required this.clarity,
    required this.frosted,
    this.realistic = false,
  });
  final GameItemDesign design;
  final FacetLook look;
  final List<ItemPiece> pieces;

  /// ARGB, premultiplied, [pageSize] square.
  final Uint32List page;
  final int pageSize;
  final ItemInfo info;
  final Map<String, ItemShot> shots;

  /// How it is turned for its inventory icon: its own ([ItemInfo.icon]),
  /// or its whole-item shot's angle.
  IconView get iconView {
    final s = shots['item'] ?? shots['full']!;
    return info.icon ?? IconView(yaw: s.yaw, pitch: s.pitch);
  }

  /// Where floaties may drift (null: none).
  final FloatRoom? room;
  final Placing placing;

  /// The body's see-through look (null: solid); the liquid's clarity.
  final Clear? clearBody;
  final String clarity;
  final bool frosted;

  /// Made for the realistic characters: painted and lit as they are, its
  /// page drawn blended whatever the [look] ([nearest]).
  final bool realistic;

  /// Whether its page is drawn in crisp texels.
  bool get nearest => look.nearest && !realistic;

  /// [o] as this item is drawn with: a realistic one's page is blended in
  /// every look, as its file says.
  RenderOptions options(RenderOptions o) =>
      realistic ? o.copyWith(smoothTextures: true) : o;

  late final bool seeThrough = page.any((c) => (c >> 24) & 255 != 255);
  int get triangleCount => pieces.fold(0, (n, p) => n + p.mesh.triangleCount);
}

/// Builds [d]'s model (pure: run it with `runInBackground`).
ItemModel buildItemModel(GameItemDesign d, [FacetLook look = FacetLook.ps1]) =>
    buildItem(d, look);

/// Gaps between an item's layers that still decide the draw order.
const itemSortSlack = 0.0004;

/// The liquid's see-through look for [clarity] (null: solid).
Clear? liquidClear(String clarity, {bool glow = false}) {
  final g = glow ? 0.2 : 0.0;
  return switch (clarity) {
    'clear' => Clear(tint: 0.55, cover: 0.04 + g, edge: 0.3, shine: 0.4),
    'translucent' => Clear(tint: 0.85, cover: 0.22 + g, edge: 0.3, shine: 0.35),
    'cloudy' => Clear(
      tint: 0.35,
      cover: 0.62 + g * 0.5,
      edge: 0.2,
      shine: 0.25,
    ),
    _ => null,
  };
}

/// How fast smoke turns about its own up axis (radians a second).
const smokeSpin = 0.7;

const smokeClear = Clear(tint: 0.2, cover: 0.8, edge: 0.7, shine: 0.0);

/// Where floatie [p] is at [time] ([shake]: seconds since a shake, or
/// null), in the built-upright frame.
Vector3 floatieAt(ItemPiece p, FloatRoom? room, double time, double? shake) {
  final base = p.position;
  if (room == null) return base;
  final r = math.Random(p.seed);
  final speed = 0.6 + r.nextDouble() * 0.8, phase = r.nextDouble() * 6.3;
  final kick = shake == null || shake < 0 ? 0.0 : math.exp(-shake * 2.2);
  switch (p.motion) {
    case Motion.orbitz:
      // Hangs and drifts round and up and down; never settles.
      final a0 = math.atan2(base.x, base.z);
      final d0 = math.sqrt(base.x * base.x + base.z * base.z);
      final span = (room.hi - room.lo) * 0.18;
      var y =
          base.y +
          span * math.sin(time * 0.35 * speed + phase) -
          span * math.sin(phase);
      y = y.clamp(room.lo, room.hi);
      final lim = room.at(y);
      final d = math.min(math.max(d0, room.rMin), lim);
      final a = a0 + time * 0.22 * speed + kick * math.sin(time * 9) * 0.6;
      return Vector3(d * math.sin(a), y, d * math.cos(a));
    case Motion.boba:
      // Sits on the bottom; bounces when shaken.
      final hop =
          kick *
          room.ball *
          4 *
          (0.5 + r.nextDouble()) *
          (math.sin((shake ?? 0) * 11 * speed)).abs();
      final y = math.min(
        base.y + hop + room.ball * 0.05 * math.sin(time * speed + phase),
        room.hi,
      );
      return Vector3(base.x, math.max(room.lo, y), base.z);
    case Motion.marble:
      final j = kick * room.ball * 0.3;
      return Vector3(
        base.x + j * math.sin((shake ?? 0) * 23),
        base.y + j * math.cos((shake ?? 0) * 17),
        base.z,
      );
    case Motion.bubble:
      final rise = room.hi - room.lo;
      final y = room.lo + ((base.y - room.lo + time * 0.012 * speed) % rise);
      final w = room.ball * 0.6 * math.sin(time * 3 * speed + phase);
      final lim = room.at(y);
      final d = math.sqrt(base.x * base.x + base.z * base.z);
      final k = d + w.abs() > lim ? lim / math.max(1e-6, d + w.abs()) : 1.0;
      return Vector3((base.x + w) * k, y, base.z * k);
    case Motion.none || Motion.smoke:
      return base;
  }
}

/// An item in a scene.
class Item {
  Item._(this.model, this.root, this._moving, this._smoke, this._page);
  final ItemModel model;
  final Node root;
  final List<(Node, ItemPiece)> _moving;
  final List<Node> _smoke;
  final ui.Image _page;
  double _time = 0;
  double? _shakeAt;

  ItemInfo get info => model.info;
  ItemShot shot(String name) => model.shots[name] ?? model.shots['full']!;

  /// Shakes it: boba bounce, a marble rattles, Orbitz swirl.
  void shake() => _shakeAt = _time;

  /// Idle motion for a preview.
  void animate(double time) {
    _time = time;
    final s = _shakeAt == null ? null : time - _shakeAt!;
    final pl = model.placing;
    for (final (n, p) in _moving) {
      final at = floatieAt(p, model.room, time, s);
      n.position = pl.apply(at);
    }
    for (final n in _smoke) {
      n.rotation =
          pl.rotation *
          Quaternion.axisAngle(Vector3(0, 1, 0), time * smokeSpin);
    }
  }

  void dispose() => releaseImage(_page);
}

/// How [model]'s pieces of [surf] are seen through, on the stage and by
/// its .glb's `extras.clear` (null: solid).
Clear? itemClear(ItemModel model, Surf surf) => switch (surf) {
  Surf.solid => null,
  Surf.body => model.clearBody,
  Surf.liquid => liquidClear(model.clarity, glow: model.info.glow),
  Surf.smoke => smokeClear,
  Surf.gem => Clear.glass,
};

/// Makes [model]'s texture and nodes (drawn in the characters' sort
/// group: a hand holds it).
Future<Item> instantiateItem(ItemModel model, {bool lit = false}) async {
  final page = await imageFromArgb(model.page, model.pageSize, model.pageSize);
  final fogged = !model.seeThrough;
  final solid = Surface(texture: page, lit: lit, fogged: fogged, name: 'item');
  final bodyClear = itemClear(model, Surf.body);
  final body = bodyClear == null
      ? solid
      : Surface(texture: page, lit: lit, clear: bodyClear, name: 'item body');
  final lc = itemClear(model, Surf.liquid);
  final liquid = lc == null
      ? solid
      : Surface(texture: page, lit: lit, clear: lc, name: 'item liquid');
  final smoke = Surface(
    texture: page,
    lit: lit,
    clear: itemClear(model, Surf.smoke),
    doubleSided: true,
    name: 'item smoke',
  );
  final gem = Surface(
    texture: page,
    lit: lit,
    clear: itemClear(model, Surf.gem),
    name: 'item gem',
  );
  final root = Node(name: 'item');
  final moving = <(Node, ItemPiece)>[];
  final smokes = <Node>[];
  for (final p in model.pieces) {
    final n = root.add(
      Node(
        name: p.name,
        mesh: p.mesh,
        material: switch (p.surf) {
          Surf.solid => solid,
          Surf.body => body,
          Surf.liquid => liquid,
          Surf.smoke => smoke,
          Surf.gem => gem,
        },
        position: p.motion == Motion.none || p.motion == Motion.smoke
            ? p.position.clone()
            : model.placing.apply(p.position),
        rotation: p.motion == Motion.smoke
            ? model.placing.rotation
            : p.rotation?.clone(),
        sortGroup: facetSortGroup,
        sortSlack: itemSortSlack,
      ),
    );
    if (p.motion == Motion.smoke) {
      n.position = model.placing.offset.clone();
      smokes.add(n);
    } else if (p.motion != Motion.none) {
      moving.add((n, p));
    }
  }
  return Item._(model, root, moving, smokes, page);
}

/// [d] built and put in a scene in one go (on this thread).
Future<Item> buildItemNode(
  GameItemDesign d, {
  FacetLook look = FacetLook.ps1,
  bool lit = false,
}) => instantiateItem(buildItemModel(d, look), lit: lit);
