/// The world as it is drawn: the place you are in, you in it, the camera
/// over it all and the light of the hour.
library;

import 'dart:math' as math;
import 'dart:typed_data';

import 'package:engine3d/engine3d.dart';

import '../world/place.dart';
import '../world/world.dart';
import 'effects_view.dart';
import 'person_view.dart';
import 'shadow.dart';

typedef ReadFile = Future<Uint8List> Function(String path);

/// The places the game has now, by their files.
const placeFiles = ['home_bedroom', 'home_downstairs', 'lab_inside'];

class WorldView {
  WorldView._(this.world, this._rooms, this.you, this._effects);

  static Future<WorldView> load(ReadFile file) async {
    final places = <String, Place>{}, rooms = <String, Node>{};
    for (final id in placeFiles) {
      final bytes = await file('$id.glb');
      places[id] = Place.read(id, bytes);
      rooms[id] = await loadGltf(bytes, name: id);
    }
    final you = await PersonView.load(await file('you.glb'));
    you.root.add(
      shadowUnder(await imageFromBytes(await file(shadowFile)), 0.95, 0.8),
    );
    final v = WorldView._(
      World(places, walks: you.walks, runs: you.runs),
      rooms,
      you,
      await EffectsView.load(const ['emote_exclaim'], file),
    );
    v.scene.root
      ..add(you.root)
      ..add(v._effects.root);
    v.advance(0);
    return v;
  }

  final World world;
  final Map<String, Node> _rooms;
  final PersonView you;
  final EffectsView _effects;

  final scene = Scene(sky: 0xFF07080A, fogNear: 200, fogFar: 400);
  final camera = Camera(fov: 34, near: 0.1);
  Place? _shown;

  /// Looked at from the front and well above, as the old game does.
  static const pitch = -44 * math.pi / 180;
  double aspect = 1.15;
  Vector3? _at;

  void advance(double dt) {
    final w = world, p = w.you;
    if (!identical(w.place, _shown)) _show(w.place);
    you
      ..stand(p.x, p.y, p.z, p.facing)
      ..advance(
        dt,
        speed: p.speed,
        move: w.calling ? 'listenNod' : 'idle',
        talking: w.speaking,
      );
    _ring();
    _follow(dt);
    _effects.advance(dt, camera);
  }

  /// One ring and the quiet after it, seconds.
  static const _ringFor = 1.1, _ringEvery = 2.2;
  int _rung = -1;

  /// The phone jumps on its table as it rings, a mark over it each time.
  void _ring() {
    final t = world.ringing;
    final node = _rooms[_shown!.id]!.find('obj_phone');
    if (node == null) return;
    _still ??= node.position;
    final on = t != null && t % _ringEvery < _ringFor;
    node
      ..rotation = Quaternion.axisAngle(
        Vector3(0, 1, 0),
        on ? math.sin(t * 60) * 0.16 : 0,
      )
      ..position =
          _still! + Vector3(0, on ? math.sin(t * 47).abs() * 0.025 : 0, 0);
    if (t == null || t ~/ _ringEvery == _rung) return;
    _rung = t ~/ _ringEvery;
    // (Well out towards the camera: it leans back, and the wall is near.)
    final over = _still! + Vector3(0, 0.25, 0);
    _effects.play(
      'emote_exclaim',
      over + (camera.position - over).normalized() * 1.2,
      size: 2.1,
    );
  }

  Vector3? _still;

  void _show(Place p) {
    if (_shown case final old?) scene.root.children.remove(_rooms[old.id]);
    final node = _rooms[p.id]!;
    scene.root.add(node);
    _shown = p;
    _at = null;
    if (p.extras['outdoor'] == true) return;
    // What stands between the camera and the room is cut away.
    for (final n in node.children.expand((n) => [n, ...n.children])) {
      if (n.name == 'ceiling' || n.name == 'wall_front') n.visible = false;
      if (n.name == 'stub_front') n.visible = true;
    }
  }

  void _follow(double dt) {
    final p = world.you;
    final about = _shown!.extras;
    final indoors = about['outdoor'] != true;
    // As far off as shows most of the room, never so far that you are small.
    final half = math.tan(camera.fov * math.pi / 360);
    var far = 8.0;
    final eye = (indoors && !_shown!.climbs ? 0 : p.y) + 0.9;
    var to = Vector3(p.x, eye, p.z);
    if (indoors) {
      final wide = (about['width']! as num) + 0.3;
      final deep = (about['depth']! as num).toDouble();
      far = (wide / 2 / (half * math.min(aspect, 1.6))).clamp(6.0, 9.0);
      // The picture stays on the room as you near its walls.
      double kept(double v, double room, double seen) {
        final most = math.max(0.0, room / 2 - seen);
        return v.clamp(-most, most);
      }

      to = Vector3(
        kept(p.x, wide, far * half * aspect),
        eye,
        kept(p.z, deep, far * half / math.sin(-pitch) * 0.8),
      );
    }
    final now = _at;
    _at = now == null ? to : now + (to - now) * (1 - math.exp(-7 * dt));
    camera
      ..yaw = 0
      ..pitch = pitch
      ..position =
          _at! + Vector3(0, -math.sin(pitch) * far, math.cos(pitch) * far);
  }

  /// How the hour colours the picture: red, green and blue times this.
  (double, double, double) get tint {
    final d = world.clock.daylight;
    double mix(double night, double day) => night + (day - night) * d;
    return (mix(0.42, 1), mix(0.5, 1), mix(0.78, 1));
  }
}
