/// The hands someone shows. Their file has every shape a hand takes, one
/// shown a side and the others hidden, and each move says the two it is
/// posed for.
library;

import 'package:engine3d/engine3d.dart';

import '../exports/glb.dart';

class HandsView {
  HandsView(Node figure, Json extras)
    : _clips = extras['clips']! as Json,
      _own = _sides((extras['hands']! as Json)['default']! as Json) {
    final about = extras['hands']! as Json;
    for (final side in _own.keys) {
      final shapes = {
        for (final MapEntry(key: shape, value: name)
            in (about[side]! as Json).entries)
          shape: ?figure.find(name! as String),
      };
      // (A hidden one hangs on joints of no size: it gets the joints of
      // the one that is shown.)
      final live = _skinned(shapes[_own[side]]!).first.skin!;
      for (final hand in shapes.values.toSet()) {
        for (final n in _skinned(hand)) {
          final s = n.skin!;
          n.skin = Skin(
            joints: live.joints,
            inverseBind: live.inverseBind,
            jointIndices: s.jointIndices,
            weights: s.weights,
            mesh: n.mesh!,
          );
        }
      }
      _shapes[side] = shapes;
    }
    pose('idle');
  }

  final Json _clips;
  final Map<String, String> _own;
  final _shapes = <String, Map<String, Node>>{};

  /// The shape each hand (`L`, `R`) has now.
  Map<String, String> shown = const {};

  static Map<String, String> _sides(Json j) => {
    for (final e in j.entries) e.key: e.value! as String,
  };

  static List<Node> _skinned(Node of) => [
    if (of.skin != null) of,
    for (final c in of.children) ..._skinned(c),
  ];

  /// The hands [clip] is posed for, as it starts.
  void pose(String clip) {
    final c = _clips[clip] as Json?;
    _starts = {
      ..._own,
      if (c?['hands'] case final Json hands) ..._sides(hands),
    };
    _changes = [
      for (final h in (c?['handChanges'] as List? ?? const []).cast<Json>())
        (
          at: (h['at']! as num).toDouble(),
          hand: h['hand']! as String,
          shape: h['shape']! as String,
        ),
    ];
    _length = c?['loop'] == true ? (c!['duration']! as num).toDouble() : null;
    _show(_starts);
    _time = 0;
  }

  Map<String, String> _starts = const {};
  List<({double at, String hand, String shape})> _changes = const [];
  double? _length;
  double _time = 0;

  /// [dt] on in the move: what a hand opens or closes to on the way.
  void advance(double dt) {
    if (_changes.isEmpty) return;
    _time += dt;
    final t = _length == null ? _time : _time % _length!;
    _show({
      ..._starts,
      for (final c in _changes)
        if (c.at <= t) c.hand: c.shape,
    });
  }

  void _show(Map<String, String> hands) {
    shown = hands;
    for (final MapEntry(key: side, value: shapes) in _shapes.entries) {
      final on = shapes[shown[side]]!;
      for (final hand in shapes.values) {
        hand.visible = identical(hand, on);
      }
    }
  }
}
