part of 'hand_place.dart';

/// Stands the cartwheel on the figure's own hands and feet, one after the
/// other (moves_wheel.dart says when): a foot that is down is flat on the
/// floor and stays on its spot, each palm is set down flat where the arms
/// reach and the shoulders go over it, and the trunk is carried by
/// whatever is down.
void wheelOver(
  Node root,
  Map<String, Node> joints,
  AnimationClip clip,
  int count,
  void Function() toRest,
) {
  final left = _Arm.of('L', joints, clip), right = _Arm.of('R', joints, clip);
  final hips = joints['hips'];
  final feet = {'L': joints['footL'], 'R': joints['footR']};
  Channel? turns(Node? n) {
    for (final ch in clip.channels) {
      if (ch.target == n && ch.path == AnimPath.rotation) return ch;
    }
    return null;
  }

  final footTurns = {for (final e in feet.entries) e.key: turns(e.value)};
  if (left == null ||
      right == null ||
      hips == null ||
      feet.containsValue(null) ||
      footTurns.containsValue(null)) {
    return;
  }
  toRest();
  final rest = _worlds(root);
  left.measure(rest);
  right.measure(rest);
  final size = left.l2 / 0.235, reach = 0.98 * (left.l1 + left.l2);
  // (each foot's own skin, as its joint sees it)
  final soles = {
    for (final e in feet.entries)
      e.key: () {
        final inv = Matrix4.inverted(rest[e.value!.name]!);
        return [
          for (final p in _skinOf(root, e.value!)) inv.transformed3(p.clone()),
        ];
      }(),
  };
  final restFoot = {
    for (final e in feet.entries) e.key: _turn(rest[e.value!.name]!),
  };
  final restOwn = {
    for (final e in feet.entries) e.key: e.value!.rotation.clone(),
  };
  final times = left.cu.times;
  final yaws = {'L': wheelYawL, 'R': wheelYawR};
  final downs = {'L': wheelFootL, 'R': wheelFootR};

  // The feet: flat while they are down, pointed in the air.
  for (var i = 0; i < count; i++) {
    final t = times[i];
    toRest();
    clip.apply(t);
    final w = _worlds(root);
    final from = ((t - 0.5) / 0.1).clamp(0.0, 1.0);
    if (from <= 0) continue;
    for (final side in const ['L', 'R']) {
      final node = feet[side]!, shin = _turn(w['lowerLeg$side']!);
      final flat =
          shin.conjugated() *
          Quaternion.axisAngle(
            Vector3(0, 1, 0),
            wheelAt(yaws[side]!, t) * math.pi / 180,
          ) *
          restFoot[side]!;
      final free =
          restOwn[side]! *
          Quaternion.axisAngle(Vector3(1, 0, 0), 42 * math.pi / 180);
      final q = _nlerpQ(
        node.rotation,
        _nlerpQ(free, flat, wheelAt(downs[side]!, t)),
        from,
      );
      footTurns[side]!.values.setAll(i * 4, [q.x, q.y, q.z, q.w]);
    }
  }

  // The body: where each thing that is down would have the hips.
  final move = Float32List(count * 3);
  final spots = <String, Vector3>{};
  Vector3? palmR, palmL;
  var first = 0.0, wide = 0.0, wristUp = 0.0;
  final turned = <String, Quaternion>{};
  for (var i = 0; i < count; i++) {
    final t = times[i];
    toRest();
    clip.apply(t);
    final keyed = hips.position.clone();
    final w = _worlds(root);
    final at = Vector3.zero();
    // (from the hips to a foot's middle, and to its lowest)
    Vector3 foot(String side) {
      final m = w[feet[side]!.name]!;
      final p = m.getTranslation() - keyed;
      var low = double.infinity;
      for (final q in soles[side]!) {
        low = math.min(low, m.transformed3(q.clone()).y);
      }
      return Vector3(p.x, low - keyed.y, p.z);
    }

    final sl = w[left.upper.name]!.getTranslation() - keyed;
    final sr = w[right.upper.name]!.getTranslation() - keyed;
    final mid = (sl + sr) * 0.5;
    // Where [what] has the hips now; [last]: where they were so far.
    Vector3 carried(String what) {
      switch (what) {
        case 'keys':
          final low = math.min(foot('L').y, foot('R').y);
          return Vector3(keyed.x, -low, keyed.z);
        case 'hands':
          final was = Vector3(move[i * 3 - 3], 0, move[i * 3 - 1]);
          if (palmR == null) {
            // (the first palm goes down a little ahead of the shoulders,
            // the other a shoulders' width on)
            first = was.z + mid.z;
            wide =
                (rest[left.upper.name]!.getTranslation() -
                        rest[right.upper.name]!.getTranslation())
                    .length;
            // (as far apart as the figure's own head needs between the arms)
            final face = joints['head'],
                skull = <double>[
                  if (face != null)
                    for (final p in _skinOf(root, face)) p.x.abs(),
                ];
            final apart = [
              wide * 1.1,
              0.3 * size,
              if (skull.isNotEmpty) 2 * skull.reduce(math.max) + 0.14 * size,
            ].reduce(math.max);
            final middle =
                first + 0.13 * size + math.max(wide * 1.1, 0.3 * size) / 2;
            for (final (arm, z) in [
              (right, middle - apart / 2),
              (left, middle + apart / 2),
            ]) {
              final (long, thick, skin) = _handShape(root, arm, rest, size);
              // (the fingers to the back's side, turned out a little)
              final s = arm.sign;
              final fingers = Vector3(-1, 0, s * 0.25)..normalize();
              final x = Vector3(0, s, 0), y = -fingers, c = x.cross(y);
              turned[arm.side] = _frame(x, y, c) * arm.rh.conjugated();
              wristUp = skin.isEmpty
                  ? thick
                  : -skin
                        .map((p) => (x * p.x + y * p.y + c * p.z).y)
                        .reduce(math.min);
              final p = Vector3(was.x + mid.x, wristUp + 0.002 * size, z)
                ..sub(fingers * (long * 0.4));
              s < 0 ? palmR = p : palmL = p;
            }
          }
          // (the shoulders over the first palm, between the two, and past
          // the second)
          final z = wheelAt([
            (0.92, first),
            (1.26, (palmR!.z + palmL!.z) / 2),
            (1.68, palmL!.z + 0.12 * size),
          ], t);
          final u = [wheelAt(wheelHandR, t), wheelAt(wheelHandL, t)];
          // (as high as the arm that is shortest of the floor lets them,
          // each arm counting as its palm comes down)
          final highs = <double>[];
          for (final (n, (palm, s)) in [(palmR!, sr), (palmL!, sl)].indexed) {
            final d = Vector3(
              palm.x - spots['x']!.x,
              0,
              z + s.z - mid.z - palm.z,
            );
            final r = math.max(0.3 * reach * reach, reach * reach - d.length2);
            highs.add(
              palm.y + math.sqrt(r) - (s.y - mid.y) + (1 - u[n]) * 0.5 * size,
            );
          }
          final apart = (highs[0] - highs[1]).abs(), soft = 0.04 * size;
          final high =
              math.min(highs[0], highs[1]) -
              (apart < soft ? math.pow(soft - apart, 2) / (4 * soft) : 0);
          return Vector3(spots['x']!.x - mid.x, high - mid.y, z - mid.z);
        default:
          final side = what == 'footL' ? 'L' : 'R', f = foot(side);
          final spot = spots[what] ??= Vector3(
            move[i * 3 - 3] + f.x,
            0,
            move[i * 3 - 1] + f.z,
          );
          return Vector3(spot.x - f.x, -f.y, spot.z - f.z);
      }
    }

    var sum = 0.0;
    for (final e in wheelCarry.entries) {
      final by = wheelAt(e.value, t);
      if (by <= 0) continue;
      if (e.key == 'hands') {
        spots['x'] ??= Vector3(move[i * 3 - 3] + mid.x, 0, 0);
      }
      at.add(carried(e.key) * by);
      sum += by;
    }
    at.scale(1 / sum);
    move.setAll(i * 3, [at.x, at.y, at.z]);
  }
  clip.channels
    ..removeWhere((c) => c.target == hips && c.path == AnimPath.translation)
    ..add(
      Channel(hips, AnimPath.translation, Float32List.fromList(times), move),
    );

  // A leg on its way up or down whose foot would be in the floor bends
  // until it is not.
  final legs = {
    for (final side in const ['L', 'R'])
      side: (joints['upperLeg$side']!, joints['lowerLeg$side']!),
  };
  final legTurns = {
    for (final n in [
      for (final l in legs.values) ...[l.$1, l.$2],
    ])
      n: turns(n)!,
  };
  // (how far each has to, a moment at a time; then eased in and out over a
  // tenth of a second, so no knee snaps)
  final bends = {for (final side in legs.keys) side: Float32List(count)};
  final eased = 0.13 * (count - 1) / clip.duration;
  for (final ease in const [false, true]) {
    if (ease) {
      for (final side in bends.keys) {
        final need = bends[side]!;
        bends[side] = Float32List.fromList([
          for (var i = 0; i < count; i++)
            math.max(
              need[i],
              // (never in a foot that stands)
              (1 - wheelAt(downs[side]!, times[i])) *
                  [
                    for (var k = 0; k < count; k++)
                      if ((k - i).abs() < eased)
                        need[k] *
                            (0.5 +
                                0.5 *
                                    math.cos(math.pi * (k - i).abs() / eased)),
                  ].reduce(math.max),
            ),
        ]);
      }
    }
    for (var i = 0; i < count; i++) {
      toRest();
      clip.apply(times[i]);
      for (final e in legs.entries) {
        final foot = feet[e.key]!;
        final (upper, lower) = e.value;
        final u0 = upper.rotation.clone(), l0 = lower.rotation.clone();
        final flat = _turn(_worlds(root)[foot.name]!);
        double low(double bend) {
          Quaternion x(double deg) =>
              Quaternion.axisAngle(Vector3(1, 0, 0), deg * math.pi / 180);
          upper.rotation = (u0 * x(-bend / 2))..normalize();
          lower.rotation = (l0 * x(bend))..normalize();
          // (the foot keeps the way it is turned)
          foot.rotation =
              (_turn(_worlds(root)[lower.name]!).conjugated() * flat)
                ..normalize();
          final m = _worlds(root)[foot.name]!;
          return soles[e.key]!.fold(
            double.infinity,
            (a, p) => math.min(a, m.transformed3(p.clone()).y),
          );
        }

        if (!ease) {
          if (low(0) < -0.002 * size) {
            var least = 0.0, most = 110.0;
            for (var k = 0; k < 12; k++) {
              final m = (least + most) / 2;
              low(m) < 0 ? least = m : most = m;
            }
            bends[e.key]![i] = most;
          }
          continue;
        }
        if (bends[e.key]![i] < 0.01) continue;
        low(bends[e.key]![i]);
        for (final n in [upper, lower]) {
          final q = n.rotation;
          legTurns[n]!.values.setAll(i * 4, [q.x, q.y, q.z, q.w]);
        }
        final q = foot.rotation;
        footTurns[e.key]!.values.setAll(i * 4, [q.x, q.y, q.z, q.w]);
      }
    }
  }

  // The palms, set down and kept there.
  for (var i = 0; i < count; i++) {
    final t = times[i];
    toRest();
    clip.apply(t);
    final w = _worlds(root);
    for (final (arm, palm, keys) in [
      (right, palmR, wheelHandR),
      (left, palmL, wheelHandL),
    ]) {
      if (palm == null) continue;
      // (the elbows out, away from the head)
      _placeBy(
        arm,
        i,
        w,
        palm,
        turned[arm.side]!,
        Vector3(0.35, 0.1, arm.sign.toDouble()),
        wheelAt(keys, t).clamp(0.0, 1.0),
        clip: clip,
        root: root,
      );
    }
  }
  toRest();
}
