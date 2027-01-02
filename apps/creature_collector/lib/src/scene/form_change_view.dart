/// A monster changing form, on a screen of its own: nothing there but the
/// one that changes, a backdrop, and what the creators' scene for it says
/// happens (`effects/form_changes.json`, played by engine3d's player).
library;

import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:engine3d/engine3d.dart';

import '../battle/monsters.dart' as monster;
import '../exports/glb.dart' show Json;
import 'battle_camera.dart' show Part;
import 'effects_view.dart';
import 'monster_view.dart';
import 'world_view.dart' show ReadFile;

/// The scenes as their file tells them.
const formChangesPath = 'effects/form_changes.json';

/// The scene of a kind that does not go by its type's (the file's
/// `elements` gives each type one). Every scene of the file can be named
/// here: cocoon, shed, storm, bones, mirror, forge, tar, bloom.
const formChangeOf = <String, String>{
  // (A mushroom: it withers to a seed and grows anew.)
  'poisonMushroom': 'bloom',
};

class FormChangeView {
  FormChangeView._(this._file, this._effects);

  /// Null where the scenes have not been written out: then there are
  /// none to show.
  static Future<FormChangeView?> load(ReadFile file) async {
    try {
      final scenes =
          jsonDecode(utf8.decode(await file(formChangesPath))) as Json;
      return FormChangeView._(
        scenes,
        await EffectsView.load(
          (scenes['effects']! as List).cast<String>(),
          file,
        ),
      );
    } on Object {
      return null;
    }
  }

  final Json _file;
  final EffectsView _effects;

  /// Every scene's name.
  List<String> get names => [
    for (final s in (_file['scenes']! as List).cast<Json>())
      s['name']! as String,
  ];

  /// This one whoever changes (null: each its own).
  String? always;

  /// The scene [kind] changes by.
  String sceneOf(String kind) =>
      always ??
      formChangeOf[kind] ??
      FormChangePlayer.sceneFor(
        _file,
        monster.kinds[kind]!.elements.first.name,
      ) ??
      names.first;

  FormChangePlayer? _player;
  MonsterView? _old, _next;
  Scene? _scene;
  (int, int?, int, int, int)? _was;
  double _time = 0, _clock = 0;
  bool _fast = false, _proud = false;

  final _floor = Node(name: 'floor', layer: -1);
  final _rim = Node(name: 'floorRim', layer: -2);
  final _add = Node(name: 'screenAdd');
  final _multiply = Node(name: 'screenMultiply');
  // (As a film lying on the ground, so that nothing standing in it is
  // cut off at it.)
  static const _lying = Clear(
    tint: 0,
    cover: 1,
    edge: 0,
    shine: 0,
    ground: true,
  );
  final _floorPaint = Surface(lit: false, fogged: false, clear: _lying);
  final _rimPaint = Surface(lit: false, fogged: false, clear: _lying);
  final _addPaint = Surface(
    lit: false,
    fogged: false,
    doubleSided: true,
    clear: const Clear(tint: 0, cover: 1, edge: 0, shine: 0, glow: true),
  );
  final _multiplyPaint = Surface(
    lit: false,
    fogged: false,
    doubleSided: true,
    clear: const Clear(tint: 1, cover: 0, edge: 0, shine: 0),
  );

  /// Whether one is being shown.
  bool get playing => _player != null;

  /// How far into it, and how long it is.
  double get time => _time;
  double get seconds => _player?.seconds ?? 0;

  /// All of it seen.
  bool get over => _player == null || _time >= _player!.seconds;

  /// Whether it can still be stopped.
  bool get holds => playing && !_player!.held && _time < _player!.holdUntil;

  /// It was stopped: the old one stays.
  bool get held => _player?.held ?? false;

  /// [old] starts to become [next] in [scene], where both stand on one
  /// spot and nothing else is. ([kind]: what [old] is.)
  void begin(String kind, MonsterView old, MonsterView next, Scene scene) {
    end();
    _old = old;
    _next = next;
    _scene = scene;
    _time = _clock = 0;
    _fast = _proud = false;
    for (final v in [old, next]) {
      v.advance(0);
    }
    if (!scene.root.children.contains(next.root)) scene.root.add(next.root);
    // (The model itself, not what carries it about: that is put in its
    // place anew each step. Its shadow is beside it.)
    _player = FormChangePlayer(
      _file,
      sceneOf(kind),
      old.root.children.first,
      next.root.children.first,
    );
    for (final v in [old, next]) {
      for (final n in v.shadows) {
        n.visible = false;
      }
    }
    _was = (
      scene.sky,
      scene.skyHorizon,
      scene.ambient,
      scene.sunColor,
      scene.fogColor,
    );
    final wide = _player!.floorWide, at = _player!.floorMiddle;
    _floor
      ..mesh = _disc(wide)
      ..material = _floorPaint
      ..position = at + Vector3(0, 0.004, 0);
    _rim
      ..mesh = _disc(wide * 1.7)
      ..material = _rimPaint
      ..position = at;
    _add
      ..mesh = _pane
      ..material = _addPaint;
    _multiply
      ..mesh = _pane
      ..material = _multiplyPaint;
    scene.root.children.addAll([_rim, _floor, _effects.root, _multiply, _add]);
    _set();
  }

  /// A press of the button that hurries things: the rest goes by quickly.
  void hurry() {
    if (playing) _fast = true;
  }

  /// Stops it, if it can still be stopped: the old one comes back.
  void keep() {
    if (holds) _player!.holdBack(_time);
  }

  /// On to where it is when the show's clock says [clock] seconds.
  void advance(double clock, Camera camera) {
    final p = _player;
    if (p == null) return;
    final dt = math.max(0.0, clock - _clock);
    _clock = clock;
    final step = dt * (_fast ? 4 : 1);
    _time = math.min(p.seconds, _time + step);
    // (The old one is moved on by whoever shows the fight.)
    _next!.advance(step);
    if (!_proud && !p.held && _time >= p.proudAt) {
      _proud = true;
      _next!.play('victory', fade: 0.15);
    }
    _set();
    _effects.show(p.cues(_time, camera.position), camera);
  }

  void _set() {
    final p = _player!, scene = _scene!;
    p.apply(_time);
    final b = p.backdropAt(_time);
    scene
      ..sky = b.sky
      ..skyHorizon = b.horizon
      ..fogColor = b.horizon
      ..ambient = b.ambient
      ..sunColor = b.light;
    _floorPaint.color = b.floor;
    _rimPaint.color = _between(b.floor, b.horizon);
    final add = p.addAt(_time), multiply = p.multiplyAt(_time);
    _addPaint.color = add;
    _multiplyPaint.color = multiply;
    _add.visible = add & 0xFFFFFF != 0;
    _multiply.visible = multiply & 0xFFFFFF != 0xFFFFFF;
  }

  static int _between(int a, int b) {
    var out = 0;
    for (var s = 0; s < 32; s += 8) {
      out |= ((((a >> s) & 0xFF) + ((b >> s) & 0xFF)) ~/ 2) << s;
    }
    return out;
  }

  /// Puts [camera] where the scene has it, in what [boxes] leave free of
  /// a picture [aspect] times as wide as high. False: nothing is shown.
  bool look(Camera camera, double aspect, List<Part> boxes) {
    final p = _player;
    if (p == null) return false;
    // (What the words' box leaves free of the height.)
    var top = 0.0, bottom = 1.0;
    final widest = boxes.fold(0.0, (w, b) => math.max(w, b.right - b.left));
    for (final b in boxes) {
      if (b.right - b.left < widest * 0.9) continue;
      if (b.bottom > 0.9) bottom = math.min(bottom, b.top);
      if (b.top < 0.1) top = math.max(top, b.bottom);
    }
    final free = math.max(0.3, bottom - top);
    final pose = p.cameraAt(
      _time,
      room: math.max(1 / free, 1 / math.max(0.3, aspect)),
    );
    final t = math.tan(pose.fov * math.pi / 360);
    camera
      ..position = pose.position
      ..yaw = pose.yaw
      // (Its middle in the middle of the free part.)
      ..pitch = pose.pitch - math.atan(t * (1 - top - bottom))
      ..fov = pose.fov;
    // What lies over the whole picture: just in front of the camera.
    final turn =
        Quaternion.axisAngle(Vector3(0, 1, 0), camera.yaw) *
        Quaternion.axisAngle(Vector3(1, 0, 0), camera.pitch);
    for (final (i, n) in [_multiply, _add].indexed) {
      final far = camera.near * (3 - i);
      n
        ..position = camera.position + camera.forward * far
        ..rotation = turn
        ..scale = Vector3(
          far * t * math.max(1, aspect) * 1.5,
          far * t * 1.5,
          1,
        );
    }
    return true;
  }

  /// It is over (or broken off): both as they were, and the scene too.
  /// The one that came of it is still to be shown by whoever asked.
  void end() {
    final p = _player;
    if (p == null) return;
    p.restore();
    _player = null;
    final scene = _scene!;
    for (final v in [_old!, _next!]) {
      for (final n in v.shadows) {
        n.visible = true;
      }
    }
    scene.root.children
      ..remove(_next!.root)
      ..removeWhere([_rim, _floor, _effects.root, _multiply, _add].contains);
    _effects.show(const [], Camera());
    final (sky, horizon, ambient, sun, fog) = _was!;
    scene
      ..sky = sky
      ..skyHorizon = horizon
      ..ambient = ambient
      ..sunColor = sun
      ..fogColor = fog;
    _old = _next = null;
    _scene = null;
  }

  /// A flat round floor, [r] in radius.
  static Mesh _disc(double r) {
    const n = 28;
    final pos = <double>[0, 0, 0],
        nor = <double>[0, 1, 0],
        uvs = <double>[0, 0];
    final idx = <int>[];
    for (var i = 0; i < n; i++) {
      final a = i * 2 * math.pi / n;
      pos.addAll([math.cos(a) * r, 0, math.sin(a) * r]);
      nor.addAll([0, 1, 0]);
      uvs.addAll([0, 0]);
      idx.addAll([0, 1 + (i + 1) % n, 1 + i]);
    }
    return Mesh(
      positions: Float32List.fromList(pos),
      normals: Float32List.fromList(nor),
      uvs: Float32List.fromList(uvs),
      indices: Uint32List.fromList(idx),
    );
  }

  /// A square facing +z, two across.
  static final _pane = Mesh(
    positions: Float32List.fromList([-1, 1, 0, 1, 1, 0, -1, -1, 0, 1, -1, 0]),
    normals: Float32List.fromList([0, 0, 1, 0, 0, 1, 0, 0, 1, 0, 0, 1]),
    uvs: Float32List.fromList([0, 0, 1, 0, 0, 1, 1, 1]),
    indices: Uint32List.fromList([0, 2, 1, 1, 2, 3]),
  );
}
