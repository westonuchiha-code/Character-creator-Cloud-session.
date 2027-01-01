/// Guardrails, bridge walls, concrete and fences breaking, as it is seen
/// (`world/rails.dart` says what breaks and when): a broken section's own
/// triangles go, the export's broken pieces stand in their place, a few
/// lengths fly off, and sparks and dust go up (EXPORTS.md, Guardrails that
/// break; Effects: Racing).
///
/// Costs nothing until something breaks; then the one mesh the section is
/// in is sent to the graphics card again, once.
library;

import 'dart:math' as math;
import 'dart:typed_data';

import 'package:engine3d/engine3d.dart';

import '../exports/effects_export.dart';
import '../exports/glb.dart';
import '../exports/world_source.dart';
import '../sim/car_body.dart';
import '../sim/ground.dart';
import '../sim/vec.dart';
import '../world/rails.dart';
import 'prepared.dart';
import 'tyre_smoke.dart' show SmokeKit;

/// The node the broken pieces hang under in an area's file and a world's
/// `pieces.glb`.
const _piecesNode = 'rail_pieces';

/// The groups [prepareModel] puts the pieces in: this and the piece's name.
const railPieceGroup = 'rail piece ';

/// The broken pieces' nodes in [glb], each with its group.
Map<int, Placing> railPiecePlaces(GlbFile glb) {
  final top = glb.nodeNamed(_piecesNode);
  final out = <int, Placing>{};
  if (top == null) return out;
  for (final piece in glb.childrenOf(top)) {
    final to = (group: '$railPieceGroup${glb.nameOf(piece)}', origin: piece);
    void under(int i) {
      out[i] = to;
      glb.childrenOf(i).forEach(under);
    }

    under(piece);
  }
  return out;
}

/// Reads a world's pieces file (a background job: [job] is where, and its
/// name).
Future<PreparedModel> prepareRailPieces((WorldSource, String) job) async {
  final (source, file) = job;
  final Uint8List bytes;
  try {
    bytes = await source.read(file);
  } on Object catch (e) {
    throw FormatException('$file: cannot be read ($e)');
  }
  final glb = GlbFile.parse(bytes);
  final places = railPiecePlaces(glb);
  return prepareModel(glb, bytes, place: (node, _) => places[node]);
}

/// The broken pieces ready to stand somewhere.
class RailPieces {
  RailPieces._(this._parts, this._info);

  /// From the nodes made of the prepared pieces ([meshes], their surfaces
  /// with their pictures on); [info]: the export's `railRuns.pieces`.
  factory RailPieces(
    Iterable<(String group, Mesh, Surface)> meshes,
    Json? info,
  ) {
    final own = Map<Surface, Surface>.identity();
    final parts = <String, List<(Mesh, Surface)>>{};
    for (final (group, mesh, s) in meshes) {
      if (!group.startsWith(railPieceGroup)) continue;
      // (Surfaces of their own: they take the hour's light as things.)
      final surface = own[s] ??= Surface(
        color: s.color,
        texture: s.texture,
        lit: false,
        doubleSided: s.doubleSided,
        name: s.name,
      );
      (parts[group.substring(railPieceGroup.length)] ??= []).add((
        mesh,
        surface,
      ));
    }
    return RailPieces._(parts, info ?? const {});
  }

  final Map<String, List<(Mesh, Surface)>> _parts;
  final Json _info;

  Iterable<String> get names => _parts.keys;
  List<(Mesh, Surface)> of(String piece) => _parts[piece] ?? const [];
  double? _number(String piece, String key) =>
      ((_info[piece] as Json?)?[key] as num?)?.toDouble();

  /// How long a piece is that runs along its section; a loose one's kg.
  double? lengthOf(String piece) => _number(piece, 'length');
  double massOf(String piece) => _number(piece, 'mass') ?? 10;

  int _light = 0xFFFFFFFF;
  bool _lit = false;

  /// The hour's light on things, and whether lamps light them too.
  void light(int multiply, {required bool takesLight}) {
    final now = multiply | 0xFF000000;
    if (now == _light && takesLight == _lit) return;
    _light = now;
    _lit = takesLight;
    for (final parts in _parts.values) {
      for (final (_, s) in parts) {
        s
          ..color = now
          ..lit = takesLight;
      }
    }
  }
}

/// The rails of one loaded file as they are drawn: which nodes its
/// sections' triangles are in, and what is hidden and put there.
class RailMeshes {
  /// [nodes]: by the file's node name. [root]: the file's own space, where
  /// the pieces stand; [at]: where that is in the world.
  RailMeshes(this.sections, this.nodes, this.root, {this.at = Vec3.zero}) {
    for (final s in sections) {
      _of[s] = this;
    }
  }

  static final _of = Expando<RailMeshes>();
  static RailMeshes? of(RailSection s) => _of[s];

  final List<RailSection> sections;
  final Map<String, List<Node>> nodes;
  final Node root;
  final Vec3 at;

  /// How often each node's mesh was cut (a copy of it on its way to the
  /// graphics card meanwhile is out of date).
  final Map<Node, int> cuts = Map.identity();

  final _hidden = <(Uint32List, int, Uint32List)>[];
  final _gone = <(String, int)>{};
  final _standing = <String, Node>{};

  /// How many sections have broken pieces standing.
  int get broken => _standing.length;

  /// Shows every section as [book] has it (a tile that came back).
  void redo(RailBook book, RailPieces? pieces) {
    if (book.states.isEmpty) return;
    for (final s in sections) {
      final state = book.states[s.id];
      if (state != null) show(s, state, pieces);
    }
  }

  /// Everything as the file has it.
  void mend() {
    final again = <Node>{};
    for (final (indices, from, was) in _hidden) {
      indices.setAll(from, was);
    }
    for (final list in nodes.values) {
      for (final n in list) {
        if (cuts.containsKey(n)) again.add(n);
      }
    }
    again.forEach(_renew);
    _hidden.clear();
    _gone.clear();
    for (final n in _standing.values) {
      root.children.remove(n);
    }
    _standing.clear();
  }

  void _renew(Node n) {
    n.mesh = sameMesh(n.mesh!);
    cuts[n] = (cuts[n] ?? 0) + 1;
  }

  /// Section [s] looks as in [state] from now on.
  void show(RailSection s, RailState state, RailPieces? pieces) {
    final cut = <Node>{};
    for (final t in s.hidden(state)) {
      if (t.count <= 0 || !_gone.add((t.node, t.first))) continue;
      for (final n in nodes[t.node] ?? const <Node>[]) {
        final indices = n.mesh!.indices;
        final from = t.first * 3, to = from + t.count * 3;
        if (to > indices.length) continue;
        _hidden.add((indices, from, indices.sublist(from, to)));
        // (No area: nothing is drawn.)
        indices.fillRange(from, to, indices[from]);
        cut.add(n);
      }
    }
    cut.forEach(_renew);

    if (_standing.remove(s.id) case final old?) root.children.remove(old);
    if (pieces == null) return;
    final put = _Put();
    void stand(RailState look, Vec3 out) {
      for (final p in look.show) {
        final length = pieces.lengthOf(p.piece);
        if (p.at == 'section') {
          for (final (mesh, surface) in pieces.of(p.piece)) {
            put.add(
              mesh,
              surface,
              s.from + out,
              s.yaw,
              alongScale: length == null ? 1 : s.length / length,
              climb: (s.to.y - s.from.y) / s.length,
            );
          }
          continue;
        }
        for (final post in s.posts) {
          if (p.at == 'middlePosts' && !post.middle) continue;
          for (final (mesh, surface) in pieces.of(p.piece)) {
            put.add(
              mesh,
              surface,
              post.at + out,
              s.yaw,
              upScale: length == null ? 1 : post.height / length,
            );
          }
        }
      }
    }

    stand(state, Vec3.zero);
    if (state.parapet case final String wall) {
      for (final p in s.parapets) {
        // (The bridge's wall stands 0.3 m out behind its rail.)
        if (p.kind?.states[wall] case final RailState look) {
          stand(look, s.front * -0.3);
        }
      }
    }
    final node = put.node(s.id);
    if (node != null) _standing[s.id] = root.add(node);
  }
}

/// A new mesh over the lists of [m]: engine3d sends a mesh to the graphics
/// card once, by what it is.
Mesh sameMesh(Mesh m) => Mesh(
  positions: m.positions,
  normals: m.normals,
  uvs: m.uvs,
  indices: m.indices,
  colors: m.colors,
  sortOffsets: m.sortOffsets,
);

/// Pieces set down in a file's space, joined by their surface.
class _Put {
  final _by = Map<Surface, _Grown>.identity();

  void add(
    Mesh m,
    Surface surface,
    Vec3 at,
    double yaw, {
    double alongScale = 1,
    double upScale = 1,
    double climb = 0,
  }) {
    final g = _by[surface] ??= _Grown();
    final c = math.cos(yaw), s = math.sin(yaw);
    final base = g.p.length ~/ 3;
    final p = m.positions, n = m.normals;
    for (var i = 0; i < m.vertexCount; i++) {
      final x = p[i * 3] * alongScale, z = p[i * 3 + 2];
      final y = p[i * 3 + 1] * upScale + x * climb;
      g.p
        ..add(at.x + x * c + z * s)
        ..add(at.y + y)
        ..add(at.z - x * s + z * c);
      final nx = n[i * 3], nz = n[i * 3 + 2];
      g.n
        ..add(nx * c + nz * s)
        ..add(n[i * 3 + 1])
        ..add(-nx * s + nz * c);
      g.c.add(m.colors?[i] ?? 0xFFFFFFFF);
    }
    g.uv.addAll(m.uvs);
    for (final i in m.indices) {
      g.i.add(base + i);
    }
  }

  Node? node(String name) {
    if (_by.isEmpty) return null;
    final out = Node(name: 'broken $name');
    for (final e in _by.entries) {
      out.add(Node(material: e.key, mesh: e.value.mesh()));
    }
    return out;
  }
}

class _Grown {
  final p = <double>[], n = <double>[], uv = <double>[];
  final c = <int>[], i = <int>[];
  Mesh mesh() => Mesh(
    positions: Float32List.fromList(p),
    normals: Float32List.fromList(n),
    uvs: Float32List.fromList(uv),
    indices: Uint32List.fromList(i),
    colors: Uint32List.fromList(c),
  );
}

/// What flies when something breaks, and keeps the drawing with the
/// [RailBook] of a drive.
class RailBreaks {
  RailBreaks(this.book, {this.pieces, this.effects});

  final RailBook book;
  final RailPieces? pieces;

  /// The effects' pictures (null: no sparks and no dust).
  final SmokeKit? effects;

  /// The loose pieces and the effects, in the world.
  final Node root = Node(name: 'broken rails');

  /// The most pieces lying about, and effects at once; how long a piece
  /// lies there (seconds).
  static const mostLoose = 28, mostBursts = 10;
  static const _lies = 12.0;

  final _loose = <_Loose>[];
  final _bursts = <_Burst>[];
  final _random = math.Random(3);

  int get loose => _loose.length;
  int get bursts => _bursts.length;

  /// Once a frame after the physics: shows what [car] broke, [dt] seconds
  /// on, over [ground].
  void follow(CarBody car, DriveGround ground, double dt) {
    if (book.changed.isNotEmpty) {
      // (A section may have gone twice in a frame: as it is now.)
      for (final s in book.changed.toSet()) {
        final meshes = RailMeshes.of(s);
        // (Not drawn yet: shown when its tile is, by the book.)
        meshes?.show(s, s.state, pieces);
        _fly(s, meshes?.at ?? Vec3.zero, car);
      }
      book.changed.clear();
    }
    _move(ground, dt);
    for (final b in _bursts) {
      b.age += dt;
    }
    _bursts.removeWhere((b) {
      if (b.age < b.book.seconds) return false;
      root.children.remove(b.node);
      return true;
    });
  }

  void _fly(RailSection s, Vec3 at, CarBody car) {
    // Where the car met it: the nearest place on it.
    final a = s.from + at, way = s.to - s.from;
    final o = car.origin;
    final t = ((o - a).dot(way) / math.max(1e-6, way.length2)).clamp(0.0, 1.0);
    final met = a + way * t + Vec3(0, math.min(0.5, s.height * 0.6), 0);
    final out = s.front * -1;
    final metal = s.kind.name == 'guardrail';
    if (metal) _burst('debris_sparks', met, 1);
    if (s.stops) return;
    if (metal) _burst('debris_metal', met, 1);
    _burst(
      'wreck_dust',
      Vec3(met.x, a.y + way.y * t, met.z),
      metal ? 0.3 : 0.5,
    );

    final wall = s.state.parapet;
    final all = [
      ...s.state.loose,
      if (wall != null)
        for (final p in s.parapets) ...?p.kind?.states[wall]?.loose,
    ];
    double r(double by) => (_random.nextDouble() - 0.5) * 2 * by;
    for (final l in all) {
      final heavy = (pieces?.massOf(l.piece) ?? 0) > 500;
      for (var k = 0; k < l.count; k++) {
        final parts = pieces?.of(l.piece) ?? const [];
        if (parts.isEmpty) continue;
        if (_loose.length >= mostLoose) {
          root.children.remove(_loose.removeAt(0).node);
        }
        final node = root.add(Node(name: l.piece));
        for (final (mesh, surface) in parts) {
          node.add(Node(mesh: mesh, material: surface));
        }
        final b = parts.first.$1.bounds;
        _loose.add(
          _Loose(
            node,
            heavy
                ? a + way * 0.5 + Vec3(0, s.height / 2, 0)
                : met + way.normalized() * r(1.2) + out * 0.3,
            car.velocity * (heavy ? 0.3 : 0.55 + r(0.25)) +
                out * (heavy ? 1 : 1.5 + r(1)) +
                Vec3(0, heavy ? 0.8 : 3 + r(1.5), 0),
            s.yaw,
            heavy ? r(0.4) : r(3),
            heavy ? 0 : r(7),
            math.max(0.04, -b[1]),
          ),
        );
      }
    }
  }

  void _burst(String effect, Vec3 at, double scale) {
    final kit = effects, book = kit?.books[effect];
    final picture = kit?.pictures[effect];
    if (book == null || picture == null) return;
    if (_bursts.length >= mostBursts) {
      root.children.remove(_bursts.removeAt(0).node);
    }
    final node = Node(name: effect)
      ..position = Vector3(at.x, at.y, at.z)
      ..scale = Vector3.all(book.metres * scale)
      ..material = Surface(
        color: book.additive ? 0xFFFFFFFF : _light,
        texture: picture,
        lit: false,
        doubleSided: true,
        clear: Clear(
          tint: 0,
          cover: book.additive ? 1 : 0.75,
          edge: 0,
          shine: 0,
          glow: book.additive,
        ),
        name: effect,
      );
    root.add(node);
    _bursts.add(_Burst(node, book));
  }

  void _move(DriveGround ground, double dt) {
    if (_loose.isEmpty) return;
    final h = math.min(dt, 0.05);
    _loose.removeWhere((l) {
      l.age += dt;
      if (l.age > _lies) {
        root.children.remove(l.node);
        return true;
      }
      if (l.still) return false;
      l
        ..velocity += Vec3(0, -9.81 * h, 0)
        ..at += l.velocity * h
        ..yaw += l.turn * h
        ..roll += l.tumble * h;
      final fell = math.max(0.0, -l.velocity.y * h);
      if (ground.surfaceBelow(l.at.x, l.at.z, l.at.y + 0.3 + fell, _hit) &&
          l.at.y - l.low <= _hit.y) {
        l.at = Vec3(l.at.x, _hit.y + l.low, l.at.z);
        final v = l.velocity;
        l
          ..velocity = Vec3(
            v.x * 0.55,
            v.y < -1.5 ? -v.y * 0.25 : 0,
            v.z * 0.55,
          )
          ..turn *= 0.6
          ..tumble = 0
          // (It comes to lie on its side, not on an end.)
          ..roll = (l.roll / math.pi).roundToDouble() * math.pi
          ..still = l.velocity.length < 0.25;
      }
      final q =
          Quat.axisAngle(Vec3.unitY, l.yaw) *
          Quat.axisAngle(Vec3.unitZ, l.roll);
      l.node
        ..position = Vector3(l.at.x, l.at.y, l.at.z)
        ..rotation = Quaternion(q.x, q.y, q.z, q.w);
      return false;
    });
  }

  final _hit = GroundHit();
  int _light = 0xFFFFFFFF;
  final _squares = <(String, int), Mesh>{};

  /// Before it is drawn: in the hour's light, the effects turned to
  /// [camera].
  void show(Camera camera, int onThings, {required bool takesLight}) {
    _light = onThings | 0xFF000000;
    pieces?.light(onThings, takesLight: takesLight);
    for (final b in _bursts) {
      final frame = (b.age * b.book.fps).floor().clamp(0, b.book.frames - 1);
      final to = camera.position - b.node.position;
      b.node
        ..mesh = _squares[(b.book.name, frame)] ??= flipbookSquare(
          b.book,
          frame,
        )
        ..rotation = Quaternion.axisAngle(
          Vector3(0, 1, 0),
          math.atan2(to.x, to.z),
        );
    }
  }
}

/// [book]'s frame [frame] as a square a metre across, its pivot at the
/// middle of its space, to the right along +X.
Mesh flipbookSquare(Flipbook book, int frame, {bool mirrored = false}) {
  final l = -book.pivotX, r = 1 - book.pivotX;
  final t = book.pivotY, b = book.pivotY - 1;
  final column = frame % book.columns, row = frame ~/ book.columns;
  var u0 = (column + 0.004) / book.columns;
  var u1 = (column + 0.996) / book.columns;
  final v0 = (row + (row == 0 ? 0 : 0.004)) / book.rows;
  final v1 = (row + (row == book.rows - 1 ? 1 : 0.996)) / book.rows;
  if (mirrored) (u0, u1) = (u1, u0);
  return Mesh(
    positions: Float32List.fromList([l, t, 0, r, t, 0, l, b, 0, r, b, 0]),
    normals: Float32List.fromList([0, 0, 1, 0, 0, 1, 0, 0, 1, 0, 0, 1]),
    uvs: Float32List.fromList([u0, v0, u1, v0, u0, v1, u1, v1]),
    indices: Uint32List.fromList([0, 2, 1, 1, 2, 3]),
    // (Both halves sort where the square's middle is.)
    sortOffsets: Float32List.fromList([
      for (final side in [1.0, -1.0]) ...[side / 6, -side / 6, 0],
    ]),
  );
}

class _Burst {
  _Burst(this.node, this.book);
  final Node node;
  final Flipbook book;
  double age = 0;
}

class _Loose {
  _Loose(
    this.node,
    this.at,
    this.velocity,
    this.yaw,
    this.turn,
    this.tumble,
    this.low,
  );
  final Node node;
  Vec3 at, velocity;
  double yaw, turn, roll = 0, tumble, age = 0;

  /// How far its lowest point is under its middle.
  final double low;
  bool still = false;
}
