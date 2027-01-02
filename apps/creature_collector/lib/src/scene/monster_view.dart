/// A monster as the Monster Creator made it: its file, its moves and what
/// clings to it (embers, drips, spores).
library;

import 'dart:math' as math;
import 'dart:typed_data';

import 'package:engine3d/engine3d.dart';

import '../exports/glb.dart';
import 'effects_view.dart';
import 'model.dart';

/// One of its moves: how long, when it lands or goes off, and how far it
/// reaches (null: it touches nobody).
class Clip {
  Clip(Json j)
    : lasts = (j['duration']! as num).toDouble(),
      loops = j['loop'] == true,
      pace = (j['rootSpeed'] as num?)?.toDouble() ?? 0,
      reach = (j['range'] as num?)?.toDouble() ?? 0,
      lands = _first(j['events']);

  static double? _first(Object? events) => events is List && events.isNotEmpty
      ? ((events.first as Json)['time']! as num).toDouble()
      : null;

  final double lasts, pace, reach;
  final bool loops;
  final double? lands;
}

class MonsterView {
  MonsterView._(this._model, this.root, this._moves, Json extras)
    : size = (extras['size']! as List).cast<num>(),
      clips = {
        for (final e in (extras['clips']! as Json).entries)
          e.key: Clip(e.value! as Json),
      },
      _clings = ((extras['effects'] as List?) ?? const []).cast<Json>();

  static Future<MonsterView> load(Uint8List bytes) async {
    final m = await readModel(bytes, _about);
    final v = MonsterView._(
      m,
      Node(name: 'monster', children: [m.node]),
      Animator(m.animations)..play('idle'),
      m.also,
    );
    // (Its file says which go round and round: falling down does not.)
    for (final a in m.animations.values) {
      a.loop = v.clips[a.name]?.loops ?? a.loop;
    }
    return v;
  }

  static Json _about(GlbFile glb, Node _) => glb.extras;

  final Model<Json> _model;

  /// It is not to be drawn again.
  void drop() {
    letGo();
    _model.letGo();
  }

  final Node root;

  /// What of it is only its shadow on the ground.
  List<Node> get shadows {
    final all = <Node>[];
    root.visit(Matrix4.identity(), (n, _) {
      if (n.name.endsWith('shadow')) all.add(n);
    });
    return all;
  }

  final Animator _moves;
  final Map<String, Clip> clips;

  /// Across, up and along, metres.
  final List<num> size;

  /// How far it reaches in front of where it stands.
  late final double ahead = math.max(
    size[2] / 2,
    // (Its head may be further forward than half of it.)
    _local('head_top').z + size[2] * 0.1,
  );
  Vector3 _local(String point) {
    final at = where(point) - Vector3(x, y, z);
    return Quaternion.axisAngle(Vector3(0, 1, 0), -facing).rotated(at);
  }

  final List<Json> _clings;
  final _clinging = <(Json, Effect)>[];

  double x = 0, y = 0, z = 0, facing = 0;
  String _doing = 'idle';
  String get doing => _doing;

  /// The first of [names] it can do.
  String can(List<String> names) =>
      names.firstWhere(clips.containsKey, orElse: () => 'idle');

  /// How it runs or walks: what has wings flies.
  String _own(String clip) => clips.containsKey(clip)
      ? clip
      : can(switch (clip) {
          'run' => const ['trot', 'fly', 'walk'],
          'walk' => const ['fly', 'trot', 'run'],
          _ => const ['battleIdle'],
        });

  Clip play(String what, {double fade = 0.12}) {
    final clip = _own(what);
    if (clip != _doing || !clips[clip]!.loops) _moves.play(clip, fade: fade);
    _doing = clip;
    return clips[clip]!;
  }

  /// Puts what clings to it into [effects] (its names are the game pack's).
  void cling(EffectsView effects) {
    for (final c in _clings) {
      _clinging.add((
        c,
        effects.play(
          c['effect']! as String,
          where(c['at']! as String),
          wide: (c['metres']! as num).toDouble(),
          from: (c['start']! as num).toDouble(),
        ),
      ));
    }
  }

  void letGo() {
    for (final (_, e) in _clinging) {
      e.stop();
    }
    _clinging.clear();
  }

  /// Where a joint or attach point of its is now.
  Vector3 where(String point) {
    Vector3? at;
    root.visit(Matrix4.identity(), (n, w) {
      if (n.name == point) at ??= w.transformed3(Vector3.zero());
    });
    return at ?? Vector3(x, y + size[1] / 2, z);
  }

  Vector3 get middle => where('core');

  void advance(double dt, {double pace = 1}) {
    root
      ..position = Vector3(x, y, z)
      ..rotation = Quaternion.axisAngle(Vector3(0, 1, 0), facing);
    _moves.update(dt * pace);
    for (final (c, e) in _clinging) {
      e.at = where(c['at']! as String);
    }
  }
}
