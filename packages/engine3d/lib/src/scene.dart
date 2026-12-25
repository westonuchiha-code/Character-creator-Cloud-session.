import 'package:vector_math/vector_math_64.dart';

import 'animation.dart';
import 'mesh.dart';

/// Something in the world: a transform, maybe a mesh, and children.
class Node {
  Node({
    this.name = '',
    this.mesh,
    this.material,
    Vector3? position,
    Quaternion? rotation,
    Vector3? scale,
    List<Node>? children,
    this.visible = true,
    this.layer = 0,
    this.depthBias = 0,
    this.sortGroup = 0,
    this.sortSlack,
  }) : position = position ?? Vector3.zero(),
       rotation = rotation ?? Quaternion.identity(),
       scale = scale ?? Vector3.all(1),
       children = children ?? [];

  String name;
  Mesh? mesh;
  Surface? material;
  Vector3 position;
  Quaternion rotation;
  Vector3 scale;
  final List<Node> children;
  bool visible;

  /// Draw order group: lower layers are drawn first, whatever their
  /// distance. Put floors and terrain on -1 so things standing on them are
  /// never covered (the PS1's ordering table had the same trick).
  int layer;

  /// Metres this node's triangles count as nearer the camera when sorted:
  /// for things worn flat on a bigger surface (glasses on a face, a cap on
  /// hair), so they never sink behind it. Keep it small (a few cm): from the
  /// other side the surface is still far nearer.
  double depthBias;

  /// Nodes sharing a sort group other than 0 (a character's head, hair
  /// and what is worn on them) are drawn in true front-to-back order
  /// where their triangles overlap on screen: each such pair is ordered
  /// by which is nearer where they overlap, not by their middles, so
  /// pieces of different sizes lying close (hair over a face, a bun
  /// beside a cheek, an ear on the side of a head) never swap as the
  /// view turns. Each counts as nearer by its [depthBias] there too;
  /// where two then lie within [Renderer.exactSortSlack] of each other
  /// the higher [depthBias] wins (worn on top), else the nearer.
  int sortGroup;

  /// Within its [sortGroup]: how close (scene units) two overlapping
  /// triangles may lie before they count as lying on each other (then the
  /// higher [depthBias] wins, else the sorted order). Null:
  /// [Renderer.exactSortSlack] (hair on a scalp). Hard models built with
  /// real gaps between their layers (a screen in its frame, a door on its
  /// cabinet: a few mm) use a smaller one, so every such gap decides.
  double? sortSlack;

  /// Bends [mesh] to a skeleton (animated glTF characters).
  Skin? skin;

  /// Mesh materials by triangle range, for models with several (glTF).
  List<(int start, int count, Surface material)>? parts;

  Matrix4 get local => Matrix4.compose(position, rotation, scale);

  Node add(Node child) {
    children.add(child);
    return child;
  }

  /// Calls [f] for this node and every descendant with its world matrix.
  void visit(Matrix4 parent, void Function(Node n, Matrix4 world) f) {
    if (!visible) return;
    final world = parent * local;
    f(this, world);
    for (final c in children) {
      c.visit(world, f);
    }
  }

  /// The first node called [name] under (and including) this one.
  Node? find(String name) {
    if (this.name == name) return this;
    for (final c in children) {
      final f = c.find(name);
      if (f != null) return f;
    }
    return null;
  }

  /// Every node under (and including) this one by name.
  Map<String, Node> byName() {
    final out = <String, Node>{};
    void walk(Node n) {
      out.putIfAbsent(n.name, () => n);
      for (final c in n.children) {
        walk(c);
      }
    }

    walk(this);
    return out;
  }

  /// Turns around the Y axis by [radians].
  void spinY(double radians) =>
      rotation = Quaternion.axisAngle(Vector3(0, 1, 0), radians) * rotation;
}

/// A light that fades with distance.
class PointLight {
  PointLight({
    required this.position,
    this.color = 0xFFFFE0B0,
    this.range = 6,
    this.intensity = 1,
  });
  Vector3 position;
  int color;
  double range;
  double intensity;
}

/// A spotlight: a [PointLight] that only lights inside a cone round
/// [direction] (the way its light travels), whole within [inner] degrees
/// of it and fading to nothing at [outer] degrees (both measured from the
/// middle of the beam).
class SpotLight extends PointLight {
  SpotLight({
    required super.position,
    required Vector3 direction,
    super.color,
    super.range,
    super.intensity,
    this.inner = 18,
    this.outer = 28,
  }) : direction = direction.normalized();

  /// The way its light travels.
  Vector3 direction;

  /// The beam's whole part and its edge, degrees from its middle.
  double inner, outer;
}

/// A second light from far away (a fill light, a back light, the moon
/// beside a street's glow): like the sun, without a place.
class DirectionalLight {
  DirectionalLight({
    required Vector3 direction,
    this.color = 0xFFFFFFFF,
    this.intensity = 1,
  }) : direction = direction.normalized();

  /// The way its light travels.
  Vector3 direction;
  int color;
  double intensity;
}

/// A coloured rim: light along the edges of things, where their surface
/// turns away from the camera. With a [direction] (the way the light
/// travels) only the edges that face that light take it (a back light's
/// outline); without, every edge.
class RimLight {
  RimLight({
    this.color = 0xFFFFFFFF,
    this.intensity = 1,
    this.power = 2.5,
    Vector3? direction,
  }) : direction = direction?.normalized();
  int color;
  double intensity;

  /// How thin the rim is (higher: only the very edge).
  double power;
  Vector3? direction;
}

/// Everything to draw, and how it is lit.
class Scene {
  Scene({
    Node? root,
    this.sky = 0xFF2A3550,
    this.skyHorizon,
    this.skyGlow,
    this.skyGlowDirection,
    this.skyFadeAngle,
    this.ambient = 0xFF505868,
    Vector3? sunDirection,
    this.sunColor = 0xFFE8E0D0,
    this.fogColor = 0xFF2A3550,
    this.fogNear = 12,
    this.fogFar = 40,
    List<PointLight>? lights,
    List<DirectionalLight>? moreSuns,
    this.rim,
  }) : root = root ?? Node(name: 'root'),
       sunDirection = (sunDirection ?? Vector3(-0.4, -1, -0.3))..normalize(),
       lights = lights ?? [],
       moreSuns = moreSuns ?? [];

  final Node root;
  int sky, ambient;

  /// If set, the sky fades from [sky] overhead to this at the horizon.
  int? skyHorizon;

  /// If set, the sky glows this colour toward [skyGlowDirection] (a sun
  /// low in a late sky); its alpha is how strong (sky.dart).
  int? skyGlow;

  /// Where the glow is (toward it; null: where the sun shines from).
  Vector3? skyGlowDirection;

  /// If set (degrees), the fade to [skyHorizon] goes by how high the view
  /// looks: the horizon colour at the horizon, [sky] from this high up,
  /// whatever the camera's tilt (sky.dart); null: it fades down the
  /// screen.
  double? skyFadeAngle;

  /// Direction the sunlight travels.
  Vector3 sunDirection;
  int sunColor;
  int fogColor;

  /// Fog starts at [fogNear] and hides everything by [fogFar].
  double fogNear, fogFar;

  /// Point lights and spotlights ([SpotLight]).
  final List<PointLight> lights;

  /// Lights from far away beside the sun (fill, back; up to
  /// [maxMoreSuns] are drawn).
  final List<DirectionalLight> moreSuns;
  static const maxMoreSuns = 4;

  /// A coloured rim along things' edges (null: none).
  RimLight? rim;
}
