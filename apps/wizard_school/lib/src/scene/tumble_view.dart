/// Shows somebody knocked down and getting up: the fall on the back, then
/// the getting up, joined where the body lies.
library;

import 'dart:math' as math;

import 'package:engine3d/engine3d.dart';

import '../sim/tumble.dart';

const fallClip = 'fallThrownBack', upClip = 'getUp';

/// Where in the getting up the body first stirs, and how the two are
/// blended together.
const _upFrom = 0.62, _blend = 0.28;

class TumbleView {
  TumbleView(this._moves, this._root, this._hips) {
    double lies(String clip, double at) {
      _moves
        ..play(clip, fade: 0)
        ..update(at);
      return _hips.position.z;
    }

    for (final c in [fallClip, upClip]) {
      _moves.clips[c]!.loop = false;
    }
    const fall = 1.45;
    moves = TumbleMoves(
      back: lies(upClip, _upFrom) - lies(fallClip, fall),
      fall: fall,
      up: _moves.clips[upClip]!.duration - _upFrom - 0.12,
    );
    _moves.play('idle', fade: 0);
  }

  final Animator _moves;
  final Node _root, _hips;
  late final TumbleMoves moves;
  bool _up = false;

  /// [t] now, standing at ([x], [y], [z]).
  void pose(Tumble t, double x, double y, double z, double dt) {
    if (t.rising != _up || _moves.playing != (_up ? upClip : fallClip)) {
      _up = t.rising;
      _moves.play(
        _up ? upClip : fallClip,
        fade: _up ? _blend : 0.06,
        from: _up ? _upFrom : 0,
      );
    }
    _moves.update(dt);
    // (The fall itself carries the body back; who stands there has gone
    // back as far. Getting up, the body lies where they stand.)
    final left = _up
        ? math.max(0.0, 1 - (t.time - t.moves.fall) / _blend)
        : 1.0;
    final on = moves.back * t.slid * left;
    _root
      ..position = Vector3(
        x + math.sin(t.facing) * on,
        y,
        z + math.cos(t.facing) * on,
      )
      ..rotation = Quaternion.axisAngle(Vector3(0, 1, 0), t.facing);
  }

  void over() => _up = false;
}
