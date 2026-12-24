// Paintbrush moves in a character's .glb (glb_moves.dart bakes the
// clips): what each brush clip paints, when, and where the brush's paint
// tip really is while it does, read off the figure as the clip is baked
// with the very brush it holds; and whether the move came out right on
// this body with this brush (a marker, not a lock). EXPORTS.md,
// "Paintbrush moves".
import 'dart:math' as math;

import 'package:character_kit/facet.dart' show BrushSize, CharacterDesign;
import 'package:character_kit/facet.dart' as kit show brushInfo;
import 'package:engine3d/engine3d.dart';

import 'moves/gear_moves.dart' show Loadout;
import 'moves/moves_brush.dart';
import 'moves/rig.dart';

double _r(double v) => (v * 10000).round() / 10000;
List<double> _v(Vector3 v) => [_r(v.x), _r(v.y), _r(v.z)];

/// The size class of the brush design [d] holds in its right hand (none:
/// no brush there): which brush moves its export carries
/// ([brushPlays]).
BrushSize? brushSizeOf(CharacterDesign d) {
  final w = d.rightHand;
  return w == null ? null : kit.brushInfo(w)?.size;
}

/// Follows the brush's paint tip while a brush clip is baked: [sample]
/// at every key, with the rig posed.
class BrushPaintTrack {
  BrushPaintTrack._(
    this.id,
    this.use,
    this.rig,
    this.loadout,
    this.brush,
    this.solve,
    this.times,
  );

  /// For move [id] baked on [rig] at [times]; none for a move that is
  /// not a brush move. [solve]: how its clip was solved (moves_brush.dart's
  /// brushSolved).
  static BrushPaintTrack? of(
    String id,
    Character rig,
    List<double> times,
    Loadout loadout,
    BrushSolve? solve,
  ) {
    final use = brushPaint[id];
    final hand = rig.joints['handR'];
    if (use == null || hand == null) return null;
    final size = rig.hipsY / rig.liftRef;
    return BrushPaintTrack._(
      id,
      use,
      rig,
      loadout,
      heldBrush(hand, size),
      solve,
      times,
    );
  }

  final String id;
  final BrushUse use;
  final Character rig;
  final Loadout loadout;
  final HeldBrush brush;
  final BrushSolve? solve;
  final List<double> times;

  /// The tip, the way the brush points and the way its head is wide, key
  /// by key (the character's own axes, metres).
  final _tip = <Vector3>[], _axis = <Vector3>[], _wide = <Vector3>[];

  /// Whether the left hand holds the staff's second grip in this clip.
  bool get two => solve?.two ?? false;

  /// Key [k], the rig posed for it.
  void sample(int k, double t) {
    final hand = Matrix4.identity();
    rig.root.visit(Matrix4.identity(), (n, w) {
      if (n.name == 'handR') hand.setFrom(w);
    });
    final held = hand * Matrix4.compose(brush.grip, brush.seat, Vector3.all(1));
    final turn = held.getRotation();
    _tip.add(held.transformed3(brush.tip.clone()));
    _axis.add(turn.transformed(Vector3(0, 0, 1)));
    _wide.add(turn.transformed(Vector3(0, 1, 0)));
  }

  /// The key at (or just before) [t].
  int _key(double t) {
    var k = 0;
    while (k + 1 < times.length && times[k + 1] <= t + 1e-6) {
      k++;
    }
    return k;
  }

  final _why = <String>{};

  Map<String, Object?> _mark(BrushMark m) {
    final k0 = _key(m.from), k1 = _key(m.to);
    final start = _tip[k0], end = _tip[k1];
    final normal = switch (m.surface) {
      'wall' => Vector3(0, 0, -1),
      'ground' => Vector3(0, 1, 0),
      _ => null,
    };
    final normalAt = normal == null ? null : _v(normal);
    final mid = (k0 + k1) ~/ 2;
    // How fast the tip comes to it (m/s): over the key before.
    final a = math.max(0, k0 - 1), b = a + 1;
    final speed = (_tip[b] - _tip[a]) / (times[b] - times[a]);
    if (m.kind == 'stroke') {
      // The width it lays: the head's across the way it goes, on the
      // surface.
      final way = end - start;
      var wide = brush.width;
      if (way.length2 > 1e-8) {
        final w = _wide[mid];
        final along = way.normalized();
        var side = w - along * w.dot(along);
        if (normal != null) side -= normal * side.dot(normal);
        final thick = brush.info?.headThickness ?? brush.width;
        final scale = brush.info == null
            ? 1.0
            : brush.width / brush.info!.headWidth;
        wide = math.max(thick * scale, brush.width * side.length);
      }
      // A stroke on a surface runs straight along it.
      if (normal != null && way.length2 > 1e-8) {
        final along = way.normalized();
        for (var k = k0; k <= k1; k++) {
          final d = _tip[k] - start;
          if ((d - along * d.dot(along)).length > 0.015) _why.add('strokeBent');
        }
      }
      return {
        'kind': m.kind,
        'surface': m.surface,
        'from': m.from,
        'to': m.to,
        'start': _v(start),
        'end': _v(end),
        'length': _r(way.length),
        'width': _r(wide),
        'across': _v(_wide[mid]),
        'normal': ?normalAt,
        // (the tip at each key from start to end: [t, x, y, z])
        'path': [
          for (var k = k0; k <= k1; k++) [_r(times[k]), ..._v(_tip[k])],
        ],
      };
    }
    if (m.surface == 'ground' && start.y.abs() > 0.04) {
      _why.add('tipOffGround');
    }
    return {
      'kind': m.kind,
      'surface': m.surface,
      't': m.from,
      'point': _v(start),
      'width': _r(brush.width),
      'across': _v(_wide[k0]),
      'axis': _v(_axis[k0]),
      'normal': ?normalAt,
      'dir': ?m.dir,
      if (m.kind == 'splatter') 'tipVelocity': _v(speed),
    };
  }

  late final List<Map<String, Object?>> _marks = [
    for (final m in use.marks) _mark(m),
  ];

  /// The clip's `paint` extras.
  Map<String, Object?> get extras {
    final marks = _marks;
    final s = solve;
    final why = [
      if (brush.info == null) 'noBrush',
      if (s != null && s.leftFull) 'leftHandFull',
      if (loadout == Loadout.swordShield || loadout == Loadout.dualSword)
        'leftArmCarries',
      if (s != null && s.rightOff > 0.02) 'armShort',
      if (s != null && s.leftOff > 0.02) 'secondHandOff',
      ..._why,
    ];
    return {
      // The node on the brush's own .glb (on `grip_R`) the marks are
      // laid from.
      'tool': 'paint_tip',
      'hands': two ? 2 : 1,
      if (two) 'secondHand': 'grip_second',
      'sizeClass': ?brush.info?.size.name,
      'poseAt': use.held,
      'hitAt': ?use.hit,
      'headWidth': _r(brush.width),
      'fits': why.isEmpty,
      if (why.isNotEmpty) 'why': why,
      'marks': marks,
    };
  }

  /// The clip's cues, as the other effects': a mark starts (`paint`,
  /// `mark`: its index in `paint.marks`), a stroke ends (`paintEnd`), the
  /// blow lands (`hit`).
  List<Map<String, Object?>> get events => [
    for (final (i, m) in use.marks.indexed) ...[
      {
        't': m.from,
        'event': 'paint',
        'kind': m.kind,
        'mark': i,
        'at': 'paint_tip',
      },
      if (m.kind == 'stroke') {'t': m.to, 'event': 'paintEnd', 'mark': i},
    ],
    if (use.hit case final t?) {'t': t, 'event': 'hit'},
  ]..sort((a, b) => (a['t']! as double).compareTo(b['t']! as double));
}

/// The brush clips by what they are for, as the file's
/// `extras.clipSet.paint` lists them for the brush carried.
Map<String, Object?> brushClipSet(BrushSize size) {
  List<String> of(bool Function(BrushUse u) f) => [
    for (final e in brushPaint.entries)
      if (brushPlays(e.key, size) && f(e.value)) e.key,
  ];
  bool has(BrushUse u, String kind) => u.marks.any((m) => m.kind == kind);
  return {
    'tool': 'paint_tip',
    'hands': size == BrushSize.staff ? 2 : 1,
    'clips': of((_) => true),
    'stroke': of((u) => has(u, 'stroke')),
    'dab': of((u) => has(u, 'dab')),
    'splatter': of((u) => has(u, 'splatter')),
    'attack': of((u) => u.hit != null),
  };
}
