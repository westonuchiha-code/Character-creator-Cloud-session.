/// The creators' effects (flipbooks) as cards that face the camera
/// or lie on the ground.
library;

import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:engine3d/engine3d.dart';

import '../exports/glb.dart' show Json;

class _Book {
  _Book(Json j, this.picture)
    : columns = j['columns']! as int,
      rows = j['rows']! as int,
      frames = j['frameCount']! as int,
      fps = (j['fps']! as num).toDouble(),
      loops = j['loop'] == true,
      wide = (j['billboardMetres']! as num).toDouble(),
      shape = (j['frameHeight']! as num) / (j['frameWidth']! as num),
      px = ((j['pivot']! as List)[0] as num).toDouble(),
      py = ((j['pivot']! as List)[1] as num).toDouble(),
      adds = j['blend'] == 'additive',
      lies = j['flat'] != null;

  final ui.Image picture;
  final int columns, rows, frames;
  final double fps, wide, shape, px, py;

  /// [lies]: made to lie on the ground.
  final bool loops, adds, lies;

  late final surface = of(0xFFFFFFFF);
  final _of = <int, Surface>{};

  /// It in another colour.
  Surface of(int tint) => _of[tint] ??= Surface(
    color: tint,
    texture: picture,
    lit: false,
    doubleSided: true,
    clear: Clear(tint: 0, cover: 1, edge: 0, shine: 0, glow: adds),
  );

  final _cards = <(int, bool), Mesh>{};

  /// Frame [k] as a card, its pivot at the middle of things.
  Mesh card(int k, bool mirrored) => _cards[(k, mirrored)] ??= () {
    final l = -px * wide, r = l + wide;
    final t = py * wide * shape, b = t - wide * shape;
    final c = k % columns, w = k ~/ columns;
    final side = 0.5 / picture.width;
    var u0 = c / columns + side, u1 = (c + 1) / columns - side;
    // (Half a pixel inside its frame: no neighbour shows at the edge.)
    final half = 0.5 / picture.height;
    final v0 = w / rows + half, v1 = (w + 1) / rows - half;
    if (mirrored) (u0, u1) = (u1, u0);
    final (x0, x1) = mirrored ? (-r, -l) : (l, r);
    return Mesh(
      positions: Float32List.fromList([
        x0, t, 0, x1, t, 0, x0, b, 0, x1, b, 0, //
      ]),
      normals: Float32List.fromList([0, 0, 1, 0, 0, 1, 0, 0, 1, 0, 0, 1]),
      uvs: Float32List.fromList([u0, v0, u1, v0, u0, v1, u1, v1]),
      indices: Uint32List.fromList([0, 2, 1, 1, 2, 3]),
    );
  }();
}

/// One playing.
class Effect {
  Effect._(this._book, this._node, this.at, this.size, this._way, this._flat);
  final _Book _book;
  final Node _node;
  Vector3 at;
  double size;

  /// Which way it goes in the world (aimed ones), or null.
  final Vector3? _way;

  /// Flat on the ground, its right side turned this way (across, to the
  /// front), or null.
  final (int, int)? _flat;
  double _time = 0, _held = 0;
  bool _over = false;

  void stop() => _over = true;
}

/// How monsters are caught and come out again, as their file tells it.
const catchLooksPath = 'effects/catch_looks.json';

class EffectsView {
  EffectsView._(this._books);

  static Future<EffectsView> load(
    List<String> names,
    Future<Uint8List> Function(String path) file,
  ) async => EffectsView._({
    for (final n in names)
      n: _Book(
        jsonDecode(utf8.decode(await file('effects/$n.vfx.json'))) as Json,
        await imageFromBytes(Uint8List.fromList(await file('effects/$n.png'))),
      ),
  });

  final Map<String, _Book> _books;

  /// Those a catching look has now, drawn anew each frame.
  final _cues = Node(name: 'cues');
  final Node root = Node(name: 'effects');
  final _playing = <Effect>[];
  int _made = 0;
  int get playing => _playing.length;

  Effect play(
    String name,
    Vector3 at, {
    double size = 1,
    double? wide,
    double from = 0,
    Vector3? way,
    (int, int)? flat,
    double held = 0,
  }) {
    final b = _books[name]!;
    // (Each a little before the last: two at one spot never cut each other.)
    final n = Node(
      name: name,
      material: b.surface,
      depthBias: 0.05 + 0.04 * (_made++ % 12),
    );
    root.add(n);
    // ([held]: how long its last picture stays; [wide]: drawn so many metres
    // across; [from]: seconds in.)
    final e = Effect._(b, n, at, wide == null ? size : wide / b.wide, way, flat)
      .._time = from
      .._held = held;
    _playing.add(e);
    return e;
  }

  /// What a catching look shows at this moment, and nothing of it from before.
  void show(List<CatchCueNow> cues, Camera c) {
    _cues.children.clear();
    if (!root.children.contains(_cues)) root.add(_cues);
    for (final (i, q) in cues.indexed) {
      final b = _books[q.effect]!;
      final n = Node(
        name: q.effect,
        material: b.of(q.tint),
        depthBias: 0.05 + 0.04 * i,
      );
      _cues.add(n);
      _put(
        Effect._(
          b,
          n,
          q.position,
          q.size,
          b.lies ? null : q.direction,
          b.lies ? (1, 0) : null,
        ),
        q.frame(b.frames, b.fps),
        c,
      );
    }
  }

  void advance(double dt, Camera c) {
    for (final e in _playing) {
      final b = e._book;
      var k = (e._time * b.fps).floor();
      e._time += dt;
      if (b.loops) {
        k %= b.frames;
      } else if (k >= b.frames) {
        if (e._time - dt >= b.frames / b.fps + e._held) e._over = true;
        k = b.frames - 1;
      }
      if (e._over) {
        root.children.remove(e._node);
        continue;
      }
      _put(e, k, c);
    }
    _playing.removeWhere((e) => e._over);
  }

  /// Frame [k] of [e] in its place, turned to the camera.
  void _put(Effect e, int k, Camera c) {
    final b = e._book;
    var mirrored = false;
    var turn =
        Quaternion.axisAngle(Vector3(0, 1, 0), c.yaw) *
        Quaternion.axisAngle(Vector3(1, 0, 0), c.pitch);
    if (e._way case final Vector3 way) {
      // An aimed one lies along its way, turned about it to the camera.
      final to = c.position - e.at;
      final out = (to - way * to.dot(way)).normalized();
      var x = way, y = out.cross(way);
      if (y.y < 0) {
        // (Going left on the screen: the picture turned over.)
        mirrored = true;
        x = -x;
        y = -y;
      }
      turn = Quaternion.fromRotation(
        Matrix4(
          x.x,
          x.y,
          x.z,
          0,
          y.x,
          y.y,
          y.z,
          0,
          out.x,
          out.y,
          out.z,
          0,
          0,
          0,
          0,
          1,
        ).getRotation(),
      );
    }
    if (e._flat case (final x, final z)) {
      turn =
          Quaternion.axisAngle(
            Vector3(0, 1, 0),
            math.atan2(-z.toDouble(), x.toDouble()),
          ) *
          Quaternion.axisAngle(Vector3(1, 0, 0), -math.pi / 2);
    }
    e._node
      ..mesh = b.card(k, mirrored)
      ..position = e.at
      ..scale = Vector3.all(e.size)
      ..rotation = turn;
  }
}
