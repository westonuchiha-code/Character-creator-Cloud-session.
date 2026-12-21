/// A ride as plain data (buildable off the UI thread), and in a scene.
library;

import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:character_kit/facet.dart' show FacetLook, facetSortGroup;
import 'package:engine3d/engine3d.dart';

import 'design.dart';
import 'facets.dart';
import 'skateboard/build.dart';
import 'stickers.dart';

/// One piece of a ride: a mesh with the baked light in its colours.
class RidePiece {
  RidePiece(
    this.name,
    this.mesh, {
    Vector3? position,
    this.depthBias = 0,
    this.wheel = false,
  }) : position = position ?? Vector3.zero();
  final String name;
  final Mesh mesh;
  final Vector3 position;

  /// As `Node.depthBias` (there is no depth buffer: what is under the
  /// deck is sorted as further away than its top, nearer than its
  /// underside).
  final double depthBias;

  /// It rolls: turns about its own Z axis.
  final bool wheel;
}

/// Where a rider goes. The ride is life-size, in metres, like the
/// characters (scale them together); it lies along X with its front at
/// +X, and a rider standing sideways on it faces +Z.
class RideAttach {
  RideAttach({
    required this.frontFoot,
    required this.backFoot,
    required this.tailFoot,
    Vector3? frontInner,
    Vector3? backInner,
    this.stance,
    this.seat,
    this.pivotBack = 0,
    this.snow,
  }) : frontInner = frontInner ?? frontFoot,
       backInner = backInner ?? backFoot;

  /// Where the soles go, on the deck's top: over the front bolts and
  /// the back ones, and (for a foot ready to pop the tail) on the tail.
  final Vector3 frontFoot, backFoot, tailFoot;

  /// How far inward from [frontFoot] and [backFoot] a rider may stand
  /// (stance.dart): each foot's zone runs from its bolts to these.
  final Vector3 frontInner, backInner;

  /// The stance class whose riding moves fit it (stance.dart; null: a
  /// ride that is sat on).
  final String? stance;

  /// Where a seated rider's hips go (scooters and bikes; null on a
  /// board, which is stood on).
  final Vector3? seat;

  /// How far behind [backFoot] the deck tips about in an ollie (metres
  /// along it): 0 the back wheels; a snowboard tips about its tail.
  final double pivotBack;

  /// A snowboard's bindings (null on wheels).
  final SnowAttach? snow;

  /// How high the rider stands.
  double get standY => (frontFoot.y + backFoot.y) / 2;
}

/// A snowboard's numbers for a game: what its rider is strapped into
/// (the binding style; how each foot is turned towards the nose, degrees,
/// front and back), its length and widest width, its bend ([profile]),
/// the bindings' stance width and how far they are set back (metres).
class SnowAttach {
  const SnowAttach({
    required this.bindings,
    required this.frontYaw,
    required this.backYaw,
    required this.length,
    required this.width,
    required this.profile,
    required this.stanceWidth,
    required this.setback,
    this.fitTo,
  });
  final String bindings, profile;
  final double frontYaw, backYaw, length, width, stanceWidth, setback;

  /// The rider's shoe the bindings were fitted to (null: sized by the
  /// board's length).
  final RideFoot? fitTo;
}

/// A camera shot of a ride: looking at [target] across [span] metres,
/// from [pitch] and [yaw] (as a character's shots; a view that can only
/// look at the origin's height can move the ride by -target.x and
/// -target.z).
class RideShot {
  const RideShot(this.target, this.span, this.pitch, this.yaw);
  final Vector3 target;
  final double span, pitch, yaw;

  /// The camera for it.
  Camera camera({double fov = 26}) {
    final cam = Camera(yaw: yaw, pitch: pitch, fov: fov, near: 0.02);
    cam.position =
        target - cam.forward * (span / 2 / math.tan(fov / 2 * math.pi / 180));
    return cam;
  }
}

/// A ride as plain data: pieces and one texture page. The same every
/// time for the same design and look.
class RideModel {
  RideModel({
    required this.design,
    required this.look,
    required this.pieces,
    required this.page,
    required this.pageSize,
    required this.attach,
    required this.shots,
    required this.wheelRadius,
  });
  final ItemDesign design;
  final FacetLook look;
  final List<RidePiece> pieces;

  /// The texture page: ARGB, premultiplied, [pageSize] square.
  final Uint32List page;
  final int pageSize;
  final RideAttach attach;
  final Map<String, RideShot> shots;
  final double wheelRadius;

  /// Whether any of it is see-through (a clear deck, urethane wheels).
  late final bool seeThrough = page.any((c) => (c >> 24) & 255 != 255);

  int get triangleCount => pieces.fold(0, (n, p) => n + p.mesh.triangleCount);
}

/// Builds [d]'s model (pure: run it with `runInBackground`). A design
/// that does not validate is built as `RideKit.repair` would make it.
/// [pictures]: the art of decals that show pictures of the owner's
/// (Asset Locker pictures), by [ItemDecal.art].
RideModel buildRideModel(
  ItemDesign d, [
  FacetLook look = FacetLook.ps1,
  Map<String, RidePicture> pictures = const {},
  RideFoot? foot,
]) => switch (d.type) {
  _ => buildSkateboard(d, look, pictures, foot),
};

/// The shoe of the rider a snowboard's bindings are fitted to, in metres
/// in the foot's own axes from the middle of its sole (where the binding
/// puts it): how far its heel reaches back and its toe forward, half its
/// width, and how high its top is along it ([tops]: (along, height),
/// heel to toe). Null for a board on its own: bindings sized by its
/// length.
class RideFoot {
  const RideFoot({
    required this.heelBack,
    required this.toeFront,
    required this.halfWidth,
    required this.openFront,
    required this.tops,
  });
  final double heelBack, toeFront, halfWidth;

  /// Where the shoe's opening (the leg going in) ends at the front: the
  /// instep strap goes just in front of it, never through the leg.
  final double openFront;
  final List<(double, double)> tops;

  /// The shoe's highest top between [a0] and [a1] along it.
  double topOver(double a0, double a1) {
    var best = math.max(topAt(a0), topAt(a1));
    for (final (a, y) in tops) {
      if (a >= a0 - 0.005 && a <= a1 + 0.005 && y > best) best = y;
    }
    return best;
  }

  /// The shoe's top at [a] along it (between [tops]' points; 0 past its
  /// ends).
  double topAt(double a) {
    for (var i = 0; i + 1 < tops.length; i++) {
      final (a0, y0) = tops[i];
      final (a1, y1) = tops[i + 1];
      if (a >= a0 && a <= a1) {
        return a1 == a0
            ? math.max(y0, y1)
            : y0 + (y1 - y0) * (a - a0) / (a1 - a0);
      }
    }
    return 0;
  }

  Map<String, Object> toJson() => {
    'heelBack': _r(heelBack),
    'toeFront': _r(toeFront),
    'halfWidth': _r(halfWidth),
    'openFront': _r(openFront),
    'tops': [
      for (final (a, y) in tops) [_r(a), _r(y)],
    ],
  };

  factory RideFoot.fromJson(Map j) => RideFoot(
    heelBack: (j['heelBack'] as num).toDouble(),
    toeFront: (j['toeFront'] as num).toDouble(),
    halfWidth: (j['halfWidth'] as num).toDouble(),
    openFront: (j['openFront'] as num).toDouble(),
    tops: [
      for (final t in j['tops'] as List)
        (((t as List)[0] as num).toDouble(), (t[1] as num).toDouble()),
    ],
  );

  static double _r(double v) => (v * 10000).round() / 10000;
}

/// A ride in a scene.
class Ride {
  Ride._(this.model, this.root, this.wheels, this._page);
  final RideModel model;
  final Node root;
  final List<Node> wheels;
  final ui.Image _page;

  RideAttach get attach => model.attach;

  /// The shot called [name] ('full' if there is none).
  RideShot shot(String name) => model.shots[name] ?? model.shots['full']!;

  /// Turns the wheels to [angle] (radians; rolling towards +X is
  /// negative).
  void roll(double angle) {
    final q = Quaternion.axisAngle(Vector3(0, 0, 1), angle);
    for (final w in wheels) {
      w.rotation = q;
      rebake(w.mesh!, q);
    }
  }

  /// Rolls the wheels as if it had gone [metres] forward (a snowboard
  /// has none).
  void travel(double metres) {
    if (model.wheelRadius > 0) roll(-metres / model.wheelRadius);
  }

  /// Idle motion for a preview: the wheels turning slowly.
  void animate(double time) => roll(-time * 1.2);

  void dispose() => releaseImage(_page);
}

/// Gaps between a ride's layers that still decide the draw order (see
/// `Node.sortSlack`; docs/MODEL_RULES.md).
const rideSortSlack = 0.0005;

/// Makes [model]'s texture and nodes. Like the characters, a ride
/// carries its own light (painted, and baked into its facets) unless
/// [lit] asks for the scene's.
Future<Ride> instantiateRide(RideModel model, {bool lit = false}) async {
  final page = await imageFromArgb(model.page, model.pageSize, model.pageSize);
  // (The fog pass covers whole triangles: a see-through ride goes
  // without.)
  final surface = Surface(
    texture: page,
    lit: lit,
    fogged: !model.seeThrough,
    name: 'ride',
  );
  final root = Node(name: 'ride');
  final wheels = <Node>[];
  for (final p in model.pieces) {
    final n = root.add(
      Node(
        name: p.name,
        mesh: p.mesh,
        material: surface,
        position: p.position.clone(),
        depthBias: p.depthBias,
        // (Its pieces sorted truly with each other and with whoever
        // rides it: feet on the deck, a hand on the bar.)
        sortGroup: facetSortGroup,
        sortSlack: rideSortSlack,
      ),
    );
    if (p.wheel) wheels.add(n);
  }
  return Ride._(model, root, wheels, page);
}

/// [d] built and put in a scene in one go (on this thread).
Future<Ride> buildRide(
  ItemDesign d, {
  FacetLook look = FacetLook.ps1,
  bool lit = false,
  Map<String, RidePicture> pictures = const {},
}) => instantiateRide(buildRideModel(d, look, pictures), lit: lit);

/// [page] (ARGB) with its colours multiplied by their alpha, as
/// `imageFromArgb` wants them.
void premultiply(Uint32List page) {
  for (var i = 0; i < page.length; i++) {
    final c = page[i], a = (c >> 24) & 255;
    if (a == 255) continue;
    int ch(int s) => (((c >> s) & 255) * a + 127) ~/ 255;
    page[i] = (a << 24) | (ch(16) << 16) | (ch(8) << 8) | ch(0);
  }
}
