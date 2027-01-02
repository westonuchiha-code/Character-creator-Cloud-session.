/// The mark over someone who has just seen you: one of the creators'
/// spotted marks, played as their file tells it.
library;

import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:engine3d/engine3d.dart';

import '../exports/glb.dart' show Json;

/// Every mark there is, by name: any of them can be set as
/// [SpottedMarkView.use] (or asked for by name in [SpottedMarkView.play]).
const spottedMarkNames = [
  'spray', 'eye', 'scratch', 'flash', 'stitched', 'cracked', 'crown', //
  'record', 'static', 'ink', 'keyhole', 'moth', //
  'tear', 'lost_blink', 'lost_smear',
];

/// The one over a Warden who sees you, and the one for your rival.
const wardenSpots = 'spray', rivalSpots = 'scratch';

/// The marks' file.
const spottedMarksPath = 'effects/spotted_marks.json';

class _Sheet {
  _Sheet(Json j, this.picture)
    : columns = j['columns']! as int,
      rows = j['rows']! as int,
      frames = j['frameCount']! as int,
      fps = (j['fps']! as num).toDouble(),
      wide = (j['billboardMetres']! as num).toDouble(),
      shape = (j['frameHeight']! as num) / (j['frameWidth']! as num);

  final ui.Image picture;
  final int columns, rows, frames;
  final double fps, wide, shape;

  final _of = <int, Surface>{};

  /// It in a colour.
  Surface of(int tint) => _of[tint] ??= Surface(
    color: tint,
    texture: picture,
    lit: false,
    doubleSided: true,
    clear: const Clear(tint: 0, cover: 1, edge: 0, shine: 0),
  );

  final _cards = <int, Mesh>{};

  /// Frame [k] as a card about its own middle.
  Mesh card(int k) => _cards[k] ??= () {
    final x = wide / 2, y = wide * shape / 2;
    final c = k % columns, w = k ~/ columns;
    // (Half a pixel inside its frame: no neighbour shows at the edge.)
    final side = 0.5 / picture.width, half = 0.5 / picture.height;
    final u0 = c / columns + side, u1 = (c + 1) / columns - side;
    final v0 = w / rows + half, v1 = (w + 1) / rows - half;
    return Mesh(
      positions: Float32List.fromList([
        -x, y, 0, x, y, 0, -x, -y, 0, x, -y, 0, //
      ]),
      normals: Float32List.fromList([0, 0, 1, 0, 0, 1, 0, 0, 1, 0, 0, 1]),
      uvs: Float32List.fromList([u0, v0, u1, v0, u0, v1, u1, v1]),
      indices: Uint32List.fromList([0, 2, 1, 1, 2, 3]),
    );
  }();
}

class SpottedMarkView {
  /// What is drawn: to be put in the scene once.
  final Node root = Node(name: 'spottedMarks');

  /// Which mark a Warden gets.
  String use = wardenSpots;

  Json? _file;
  final _sheets = <String, _Sheet>{};

  /// Whether the marks have been read (where the exports are older than
  /// they are, they have not, and the plain mark is shown as before).
  bool get ready => _file != null;

  /// The marks the file has.
  List<String> get names => [
    for (final m in (_file?['marks'] as List? ?? const []).cast<Json>())
      m['name']! as String,
  ];

  Future<void> load(Future<Uint8List> Function(String path) file) async {
    try {
      final j = jsonDecode(utf8.decode(await file(spottedMarksPath))) as Json;
      for (final n in (j['effects']! as List).cast<String>()) {
        _sheets[n] = _Sheet(
          jsonDecode(utf8.decode(await file('effects/$n.vfx.json'))) as Json,
          await imageFromBytes(
            Uint8List.fromList(await file('effects/$n.png')),
          ),
        );
      }
      _file = j;
    } on Object {
      _file = null;
    }
  }

  SpottedMarkPlayer? _player;
  Node? _person;
  double _height = 0, _time = 0;

  // Their body under the node they are placed by (their shadow, beside
  // it, stays on the ground), and how it sat there.
  Node? _body;
  Vector3 _bodyAt = Vector3.zero();
  Quaternion _bodyTurn = Quaternion.identity();

  // What was last done to the camera, to be taken back.
  double? _fov;
  Camera? _camera;
  double _yaw = 0, _pitch = 0;

  bool get playing => _player != null;

  /// Shows [mark] (or the one in [use]) over [person], who is [height]
  /// metres tall: the node they are placed by, its first child their
  /// body. False: there is none to show.
  bool play(Node person, double height, {String? mark}) {
    final file = _file, name = mark ?? use;
    if (file == null || !names.contains(name)) return false;
    stop();
    _player = SpottedMarkPlayer(file, name);
    _person = person;
    final body = _body = person.children.firstOrNull ?? person;
    _bodyAt = body.position.clone();
    _bodyTurn = body.rotation.clone();
    _height = height;
    _time = 0;
    return true;
  }

  /// Takes it away at once; all is as it was.
  void stop() {
    if (_fov case final fov?) _camera?.fov = fov;
    root.children.clear();
    if (_body case final body? when !identical(body, _person)) {
      body
        ..position = _bodyAt
        ..rotation = _bodyTurn;
    }
    _player = null;
    _person = null;
    _body = null;
    _fov = null;
    _camera = null;
  }

  /// Once each frame, after everyone and the camera have been placed.
  void advance(double dt, Camera c) {
    final p = _player, who = _person;
    if (p == null || who == null) return;
    final turn =
        Quaternion.axisAngle(Vector3(0, 1, 0), c.yaw) *
        Quaternion.axisAngle(Vector3(1, 0, 0), c.pitch);
    final right = turn.rotated(Vector3(1, 0, 0));
    final up = turn.rotated(Vector3(0, 1, 0));
    final now = p.at(_time, feet: who.position, height: _height, right: right);
    _time += dt;
    root.children.clear();
    if (now.over) {
      stop();
      return;
    }
    for (final (i, q) in now.cues.indexed) {
      final s = _sheets[q.effect];
      if (s == null) continue;
      final n = Node(
        name: q.effect,
        material: s.of(q.tint),
        mesh: s.card(q.frame(s.frames, s.fps)),
        // (Before what stands near it, and before the one under it.)
        depthBias: q.ground ? 0.12 : 0.3 + 0.04 * i,
      );
      if (q.ground) {
        n
          ..position = q.position
          ..rotation = Quaternion.axisAngle(Vector3(1, 0, 0), -math.pi / 2);
      } else {
        n
          ..position = q.position + up * (s.wide * s.shape * q.size / 2)
          ..rotation = turn * Quaternion.axisAngle(Vector3(0, 0, 1), q.tilt);
      }
      n.scale = Vector3.all(q.size);
      root.add(n);
    }
    // They start: off their heels, tipped back from what they look at.
    final body = _body!;
    if (identical(body, who)) {
      // (Placed anew each frame by whoever places them.)
      who
        ..position = who.position + Vector3(0, now.hop, 0)
        ..rotation =
            who.rotation * Quaternion.axisAngle(Vector3(1, 0, 0), -now.lean);
    } else {
      body
        ..position = _bodyAt + Vector3(0, now.hop, 0)
        ..rotation =
            Quaternion.axisAngle(Vector3(1, 0, 0), -now.lean) * _bodyTurn;
    }
    // The camera is nudged, from where it was put this frame.
    _fov ??= c.fov;
    _camera = c;
    if (c.yaw == _yaw && c.pitch == _pitch) {
      // (Nobody has placed it since: not nudged twice.)
    } else {
      c
        ..yaw += now.joltYaw
        ..pitch += now.joltPitch;
      _yaw = c.yaw;
      _pitch = c.pitch;
    }
    c.fov = _fov! * now.zoom;
  }
}
