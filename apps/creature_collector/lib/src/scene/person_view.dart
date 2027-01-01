/// Someone as the Character Creator (non-anime) made them: their file,
/// playing its moves at the pace of their own feet, with a face that
/// blinks and talks.
library;

import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:engine3d/engine3d.dart';

import '../exports/glb.dart';
import 'hands_view.dart';
import 'model.dart';

class PersonView {
  PersonView._(
    this.root,
    this._moves,
    this._face,
    this.hands,
    this._extras,
    this.rest,
    this._model,
    this.gear,
  ) : height = (_extras['height']! as num).toDouble(),
      walks = _speed(_extras, 'walk'),
      runs = _speed(_extras, 'run');

  static double _speed(Json extras, String clip) {
    // (0: one who only sits.)
    final c = (extras['clips']! as Json)[clip] as Json?;
    return ((c?['rootSpeed'] ?? 0) as num).toDouble();
  }

  static Future<PersonView> load(
    Uint8List bytes, {
    String rest = 'idle',
  }) async {
    final m = await readModel(bytes, _about, more: _faces);
    final (extras, faces, gear) = m.also;
    // (Its file says which go round and round.)
    final clips = extras['clips']! as Json;
    for (final a in m.animations.values) {
      a.loop = (clips[a.name] as Json?)?['loop'] as bool? ?? a.loop;
    }
    return PersonView._(
      Node(name: 'person', children: [m.node]),
      Animator(m.animations)..play(rest),
      _Face.of(extras, m.node, {
        for (final MapEntry(:key, :value) in faces.entries)
          key: m.pictures[value]!,
      }),
      HandsView(m.node, extras)..pose(rest),
      extras,
      rest,
      m,
      gear,
    );
  }

  static (Json, Map<String, int>, double) _about(GlbFile glb, Node _) {
    final grip = glb.nodeNamed('grip_R');
    final scale = grip == null ? null : glb.extrasOf(grip)['gearScale'];
    return (
      glb.extras,
      _Face.picturesOf(glb),
      ((scale ?? 1) as num).toDouble(),
    );
  }

  static Iterable<int> _faces(GlbFile glb) => _Face.picturesOf(glb).values;

  final Model<Object?> _model;

  /// All they are painted with.
  Iterable<Surface> get surfaces => _model.surfaces;

  /// They are not to be drawn again.
  void letGo() => _model.letGo();

  final Json _extras;

  /// What the file says of a move of theirs.
  Json clip(String name) => (_extras['clips']! as Json)[name]! as Json;

  final Node root;
  final Animator _moves;
  final _Face? _face;
  final HandsView hands;

  /// Metres, and metres a second of its walk and run.
  final double height, walks, runs;

  /// What they hold is this much of its own size.
  final double gear;

  /// What they do while nothing is asked of them.
  final String rest;
  late String _doing = rest;

  /// How far before their feet's middle the seat of [rest] is, metres: they
  /// are set down with that on the chair.
  double get before => -_seat;
  late final double _seat = () {
    final all = (clip(rest)['everyday'] as Json?)?['furniture'] as List?;
    for (final f in (all ?? const []).cast<Json>()) {
      if (f['kind'] == 'bench') return ((f['at']! as List)[2] as num) * 1.0;
    }
    return 0.0;
  }();

  /// ([seat]: which way what they sit on faces, if they have got up and
  /// turned from it.)
  void stand(double x, double y, double z, double facing, {double? seat}) =>
      root
        ..position = Vector3(
          x - math.sin(seat ?? facing) * _seat,
          y,
          z - math.cos(seat ?? facing) * _seat,
        )
        ..rotation = Quaternion.axisAngle(Vector3(0, 1, 0), facing);

  /// [speed]: metres a second over the ground; [pace]: how fast [move] goes.
  void advance(
    double dt, {
    double speed = 0,
    String move = 'idle',
    double pace = 1,
    bool talking = false,
  }) {
    final goes = speed > (walks + runs) / 2
        ? 'run'
        : speed > 0.05
        ? 'walk'
        : move;
    if (goes != _doing) {
      _moves.play(_doing = goes, fade: 0.18);
      hands.pose(goes);
    }
    final own = switch (goes) {
      'run' => runs,
      'walk' => walks,
      _ => 0.0,
    };
    final on = own == 0 ? dt * pace : dt * speed / own;
    _moves.update(on);
    hands.advance(on);
    _face?.advance(dt, talking: talking);
  }
}

/// The face's pictures, from the same file.
class _Face {
  _Face(this._material, this._pictures, this._mouths, Json timing)
    : _every = _number(timing, 'blinkEvery'),
      _phase = _number(timing, 'blinkPhase'),
      _length = _number(timing, 'blinkLength'),
      _rate = _number(timing, 'talkRate');

  static double _number(Json j, String k) => (j[k]! as num).toDouble();

  /// The pictures of the faces it makes, by their numbers in the file.
  static Map<String, int> picturesOf(GlbFile glb) {
    final about = glb.extras['faces'] as Json?;
    if (about == null) return const {};
    final textures = about['textures']! as Json;
    final list = (glb.json['textures']! as List).cast<Json>();
    return {
      for (final n in {
        about['default']! as String,
        'face_blink',
        ..._mouthsOf(about),
      })
        n: list[textures[n]! as int]['source']! as int,
    };
  }

  static List<String> _mouthsOf(Json about) => [
    for (final m in (about['lipSync']! as List).cast<Json>())
      m['face']! as String,
  ];

  static _Face? of(Json extras, Node root, Map<String, ui.Image> pictures) {
    final about = extras['faces'] as Json?;
    if (about == null) return null;
    Surface? material;
    root.visit(Matrix4.identity(), (n, _) {
      if (n.name == 'body_face' || n.name == 'mesh_body_face') {
        material ??= n.parts?.first.$3 ?? n.material;
      }
    });
    if (material == null) throw StateError('no face in the file');
    return _Face(
      material!,
      {...pictures, 'rest': pictures[about['default']]!},
      _mouthsOf(about),
      about['timing']! as Json,
    );
  }

  final Surface _material;
  final Map<String, ui.Image> _pictures;
  final List<String> _mouths;
  final double _every, _phase, _length, _rate;
  double _time = 0;

  void advance(double dt, {bool talking = false}) {
    _time += dt;
    var name = 'rest';
    if ((_time + _phase) % _every < _length) {
      name = 'face_blink';
    } else if (talking) {
      name = _mouths[(_time * _rate).floor() * 3 % _mouths.length];
    }
    _material.texture = _pictures[name];
  }
}
