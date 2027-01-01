// The hands of the everyday moves (moves_everyday.dart: at a counter, on
// a stool, in bed, at work, with things): each move says, moment by
// moment, where the middle of each palm goes and how the hand is turned
// (a point on its furniture, on the figure's own lap, at its own lips or
// eyes, or held by the other hand), and the arms are solved to put them
// there on every figure, as the other placed hands are.
part of 'hand_place.dart';

/// Where a hand goes at one moment: the middle of its palm [at] (the
/// figure's space, metres), the way the palm [palm] faces and the
/// [fingers] point, the elbow towards [pole], [by] of the way from where
/// the move's keys have the arm (0: as keyed, 1: there).
class HandGoal {
  const HandGoal(
    this.at, {
    required this.palm,
    required this.fingers,
    this.pole,
    this.by = 1,
    this.reach = 0.96,
    this.fist = 0,
    this.face,
    this.lies = false,
  }) : wrist = null,
       turn = null;

  /// The hand joint itself put at [wrist], turned [turn] (the world): a
  /// hand on something it holds just so (a handset: hand_phone.dart).
  HandGoal.joint(
    Vector3 this.wrist,
    Quaternion this.turn, {
    this.pole,
    this.by = 1,
    this.reach = 0.96,
    this.face,
  }) : at = wrist,
       palm = Vector3(0, 0, 1),
       fingers = Vector3(0, -1, 0),
       fist = 0,
       lies = false;
  final Vector3? wrist;
  final Quaternion? turn;
  final Vector3 at;
  final Vector3 palm, fingers;
  final Vector3? pole;
  final double by;

  /// How far the hand is closed round what it holds (0 open, 1 a fist):
  /// [at] is then the middle of the grip, nearer the wrist.
  final double fist;

  /// Whether the palm itself lies on [at], at ease: a thumb that hangs
  /// below it goes to the side of what it lies on, and does not hold the
  /// palm off it.
  final bool lies;

  /// How much of the arm's length the wrist may be from the shoulder: a
  /// point further off is brought in level towards the shoulder.
  final double reach;

  /// The place of the figure's own face this hand belongs at (`mouth`,
  /// `chin`, `brow`, `eyes`, `head`, `ear`): how far short of it the arm stays is
  /// measured ([faceReach]). Null for any other goal.
  final String? face;
}

/// How far a hand stays from the place of its own face it belongs at: which
/// [hand] (`right`, `left`), which [place] ([HandGoal.face]) and how many
/// metres [short] at the worst moment (0: it gets there).
typedef FaceReach = ({String hand, String place, double short});

/// For each figure (its root node) the hands at the face of each move built
/// for it: measured on the solved arms, not known from the kind of body.
final faceReach = Expando<Map<String, List<FaceReach>>>();

/// For each everyday clip of a low-poly body: how much each arm (`L`, `R`)
/// is put where its hand belongs, key by key (0: it hangs as keyed), with
/// the keys' times.
final everydayPlaced =
    Expando<({List<double> times, Map<String, List<double>> by})>();

/// What a move's hand reads to say where it goes: the figure as it is
/// posed at this moment.
class HandScene {
  HandScene._(
    this.t,
    this.k,
    this.seatTop,
    this._w,
    this._lips,
    this._eyes,
    this._faces,
    this._phones, [
    Vector3? pulled,
    this.stack,
  ]) : pulled = pulled ?? Vector3.zero();

  /// The two monitors carried, where the arms have them now
  /// (moves_everyday_stack.dart); once let go, where they would be held.
  final StackPair? stack;

  /// How far the hand placed before this one (the right, when this is
  /// the left) was brought in from where it was asked to be, where the
  /// arm was too short: what both hands hold moved with it, so the
  /// second hand's place on it moves as much.
  final Vector3 pulled;

  /// The moment (seconds into the move).
  final double t;

  /// The figure's size against the base figure's (its hips' height): a
  /// move's furniture is this much bigger.
  final double k;

  /// The top of what the body sits or lies on (its own underside is put
  /// there: [restUnder]); null in a move that rests on nothing.
  final double? seatTop;
  final Map<String, Matrix4> _w;
  final Vector3 _lips, _eyes;
  final List<(Vector3, Vector3, Vector3)> Function(bool trunk) _faces;
  final PhoneHold Function(String side) _phones;

  /// How hand [side] (`L`, `R`) holds a phone's handset, and holds it to
  /// its ear, on this figure.
  PhoneHold phone(String side) => _phones(side);

  /// Joint [name] as it stands and is turned now.
  Matrix4 world(String name) => _w[name]!.clone();

  /// This scene read as at another moment [time] (a move played
  /// backwards asks for its hands so).
  HandScene shifted(double time) => HandScene._(
    time,
    k,
    seatTop,
    _w,
    _lips,
    _eyes,
    _faces,
    _phones,
    pulled,
    stack,
  );

  /// Where joint [name] is.
  Vector3 at(String name) => _w[name]!.getTranslation();

  /// A point of joint [name]'s own space ([p], metres on the base
  /// figure), where it is now.
  Vector3 on(String name, Vector3 p) => _w[name]!.transformed3(p * k);

  /// A direction of joint [name]'s own space, as it points now.
  Vector3 way(String name, Vector3 d) =>
      (_w[name]!.transformed3(d.clone()) - _w[name]!.getTranslation())
        ..normalize();

  /// A point of the move's furniture: base figure metres from the root.
  Vector3 base(double x, double y, double z) => Vector3(x * k, y * k, z * k);

  /// The lips, and the middle between the eyes, as the head is now.
  Vector3 get lips => _w['head']!.transformed3(_lips.clone());
  Vector3 get eyes => _w['head']!.transformed3(_eyes.clone());

  /// The top of the lap (thighs, clothes and all) at ([x], [z]), or null
  /// where nothing of it is.
  double? lapTop(double x, double z) => _topAt(_faces(false), x, z);

  /// The top of the trunk (hips, belly, chest; clothes and all) at ([x],
  /// [z]): what a hand lies on in someone lying on the back.
  double? trunkTop(double x, double z) => _topAt(_faces(true), x, z);

  /// Where a line from [from] along [way] first meets the trunk's own
  /// surface (hips, belly, chest; clothes and all) as it is now: a hand
  /// laid on the hip, the chest or the small of the back lands there.
  /// Null where the line misses it.
  Vector3? onTrunk(Vector3 from, Vector3 way) {
    final d = way.normalized();
    double? best;
    for (final (a, b, c) in _faces(true)) {
      // (Moller-Trumbore)
      final e1 = b - a, e2 = c - a;
      final p = d.cross(e2);
      final det = e1.dot(p);
      if (det.abs() < 1e-12) continue;
      final t = from - a;
      final u = t.dot(p) / det;
      if (u < 0 || u > 1) continue;
      final q = t.cross(e1);
      final v = d.dot(q) / det;
      if (v < 0 || u + v > 1) continue;
      final at = e2.dot(q) / det;
      if (at > 0 && (best == null || at < best)) best = at;
    }
    return best == null ? null : from + d * best;
  }

  /// The lowest point of the trunk as it is now: what it lies or sits
  /// on is there.
  double get trunkLow {
    var y = double.infinity;
    for (final (a, b, c) in _faces(true)) {
      y = math.min(y, math.min(a.y, math.min(b.y, c.y)));
    }
    return y;
  }

  /// The top of thigh [side] ('L', 'R') [along] of the way from the hip
  /// to the knee (the lap's own surface there).
  Vector3 thigh(String side, double along) {
    final hip = at('upperLeg$side'), knee = at('lowerLeg$side');
    final c = hip + (knee - hip) * along;
    return Vector3(c.x, lapTop(c.x, c.z) ?? c.y + 0.06 * k, c.z);
  }
}

/// Feet standing on something higher than the floor the root is on (the
/// deck round a hatch): its [top], how far forward of the root they stand
/// ([z]) and where it ends ([edge]), base figure metres, and how much of the time each foot stands
/// there ([left], [right]: time, 0 to 1). A figure's own ankles are higher
/// or lower than the base figure's, so its soles are put on it here.
typedef DeckFeet = ({
  double top,
  double z,
  double edge,
  List<(double, double)> left,
  List<(double, double)> right,
});

/// A hand's aim: where it goes in the scene, or null to leave it as the
/// keys have it.
typedef HandAim = HandGoal? Function(HandScene s);

/// [_handShape] read through each skin's own bind (a skin bound with the
/// arms out, a realistic body's, has its hand elsewhere than where the
/// joints stand at rest): how long the hand is, how far its palm stands
/// in from the wrist's middle, and its skin in the hand joint's frame.
(double, double, List<Vector3>) _ownHand(
  Node root,
  _Arm arm,
  Map<String, Matrix4> rest,
  double size,
) {
  final own = <Vector3>[];
  for (final child in root.children) {
    child.visit(Matrix4.identity(), (n, _) {
      final mesh = n.mesh, skin = n.skin;
      if (mesh == null || skin == null) return;
      final at = skin.joints.indexOf(arm.hand);
      if (at < 0) return;
      final inv = skin.inverseBind[at];
      final per = skin.jointIndices.length ~/ mesh.vertexCount;
      for (var v = 0; v < mesh.vertexCount; v++) {
        var w = 0.0;
        for (var q = 0; q < per; q++) {
          if (skin.jointIndices[v * per + q] == at) {
            w += skin.weights[v * per + q];
          }
        }
        if (w < 0.9) continue;
        own.add(
          inv.transformed3(
            Vector3(
              skin.bindPositions[v * 3],
              skin.bindPositions[v * 3 + 1],
              skin.bindPositions[v * 3 + 2],
            ),
          ),
        );
      }
    });
  }
  if (own.length < 8) return (0.17 * size, 0.02 * size, const []);
  // (as the hand hangs at rest: its bone down, its palm to the body)
  final hw = rest[arm.hand.name]!;
  final wrist = hw.getTranslation();
  final hung = [for (final p in own) hw.transformed3(p.clone())];
  var low = wrist.y;
  for (final p in hung) {
    low = math.min(low, p.y);
  }
  final long = wrist.y - low;
  if (long < 0.05 * size) return (0.17 * size, 0.02 * size, const []);
  var thick = 0.02 * size, inner = 0.0;
  for (final p in hung) {
    final down = (wrist.y - p.y) / long;
    if (down > 0.3 && down < 0.75) {
      inner = math.max(inner, (wrist.x - p.x) * arm.sign);
    }
  }
  if (inner > 0) thick = inner;
  return (long, thick, own);
}

/// The lowest point of the body's own surface (`skin:body`: the body
/// with the clothes that are painted on it, no hanging cloth) under the
/// hips, or with [lying] under the hips, the back and the chest, as the
/// figure under [root] is posed now: a seat's or a bed's top is there.
/// With [edge] what it sits on ends there (forward of it is a hatch's
/// opening): the thighs count too, and only what is behind the edge does.
/// Null on a figure without that skin.
double? restUnder(Node root, {bool lying = false, double? edge}) {
  final worlds = <Node, Matrix4>{};
  for (final child in root.children) {
    child.visit(Matrix4.identity(), (n, m) => worlds[n] = m.clone());
  }
  double? low;
  void take(double y) {
    if (low == null || y < low!) low = y;
  }

  for (final child in root.children) {
    final skin = child.skin, mesh = child.mesh;
    if (skin == null || mesh == null || child.name != 'skin:body') continue;
    skin.update(mesh, worlds[child]!, worlds);
    final per = skin.jointIndices.length ~/ mesh.vertexCount;
    final p = mesh.positions, m = worlds[child]!;
    final at = List<Vector3?>.filled(mesh.vertexCount, null);
    for (var v = 0; v < mesh.vertexCount; v++) {
      var best = 0;
      for (var q = 1; q < per; q++) {
        if (skin.weights[v * per + q] > skin.weights[v * per + best]) best = q;
      }
      final n = boneAt(skin, v * per + best).name;
      if (n != 'hips' &&
          !(edge != null && n.contains('upperLeg')) &&
          !(lying && (n == 'spine' || n == 'chest'))) {
        continue;
      }
      final a = at[v] = m.transformed3(
        Vector3(p[v * 3], p[v * 3 + 1], p[v * 3 + 2]),
      );
      if (edge == null || a.z < edge) take(a.y);
    }
    if (edge == null) continue;
    // (and where its surface passes the edge)
    final ix = mesh.indices;
    for (var f = 0; f < ix.length; f++) {
      final a = at[ix[f]], b = at[ix[f % 3 == 2 ? f - 2 : f + 1]];
      if (a == null || b == null || (a.z < edge) == (b.z < edge)) continue;
      take(a.y + (b.y - a.y) * (edge - a.z) / (b.z - a.z));
    }
  }
  return low;
}

/// Rests the body on its seat or bed: in each key, by as much as
/// [rests] (time, 0 to 1) says its weight is on it, the hips are moved
/// up or down until the body's own underside ([restUnder]) is at [top],
/// and the legs are bent again so each ankle stays exactly where it was
/// (on the floor, on a stool's rest, on the bed). So a thick body does
/// not sink into its seat nor a thin one hover over it. The feet that
/// stand on a [deck] are put flat on it in the same way (no [top]: only
/// they are).
void _restOn(
  Node root,
  Map<String, Node> joints,
  AnimationClip clip,
  int count,
  double? top,
  List<(double, double)> rests, {
  DeckFeet? deck,
  Map<String, Matrix4> rest = const {},
  double k = 1,
}) {
  final hips = joints['hips'];
  Channel? of(Node? n, AnimPath path) {
    for (final ch in clip.channels) {
      if (ch.target == n && ch.path == path) return ch;
    }
    return null;
  }

  final travel = of(hips, AnimPath.translation);
  if (hips == null || travel == null) return;
  if (rests.isEmpty && deck == null) return;
  final legs = [
    for (final side in ['L', 'R'])
      (
        joints['upperLeg$side'],
        joints['lowerLeg$side'],
        joints['foot$side'],
        of(joints['upperLeg$side'], AnimPath.rotation),
        of(joints['lowerLeg$side'], AnimPath.rotation),
        of(joints['foot$side'], AnimPath.rotation),
        side == 'L' ? deck?.left : deck?.right,
      ),
  ];
  void put(Channel c, int i, Quaternion q) {
    q.normalize();
    if (i > 0) {
      final v = c.values;
      final dot =
          v[i * 4 - 4] * q.x +
          v[i * 4 - 3] * q.y +
          v[i * 4 - 2] * q.z +
          v[i * 4 - 1] * q.w;
      if (dot < 0) q = Quaternion(-q.x, -q.y, -q.z, -q.w);
    }
    c.values.setAll(i * 4, [q.x, q.y, q.z, q.w]);
  }

  final keys = math.min(count, travel.times.length);
  // (a loop's last key is its first: copied at the end)
  final last = clip.loop && keys > 2 ? keys - 1 : keys;
  // How far up each key's hips go to have the weight on it.
  double lift(int i) {
    final t = travel.times[i];
    final by = top == null || rests.isEmpty ? 0.0 : _eased(rests, t);
    if (by <= 0) return 0;
    clip.apply(t);
    final under = restUnder(
      root,
      lying: true,
      edge: deck == null ? null : deck.edge * k,
    );
    // (null: none of it over the deck any more, nothing to rest)
    return under == null ? 0 : by * (top! - under);
  }

  final lifts = [for (var i = 0; i < last; i++) lift(i)];
  if (deck != null) {
    // Coming off a deck's edge the last of the body leaves it all at once:
    // the hips go up before it and down after it no faster than a metre a
    // second, and round the corners of that.
    final want = [...lifts];
    for (var i = 1; i < last; i++) {
      final step = (travel.times[i] - travel.times[i - 1]) * k;
      want[i] = math.max(want[i], want[i - 1] - step);
    }
    for (var i = last - 2; i >= 0; i--) {
      final step = (travel.times[i + 1] - travel.times[i]) * k;
      want[i] = math.max(want[i], want[i + 1] - step);
    }
    final most = [
      for (var i = 0; i < last; i++)
        [for (var d = -3; d <= 3; d++) want[(i + d).clamp(0, last - 1)]]
            .reduce(math.max),
    ];
    for (var i = 0; i < last; i++) {
      var sum = 0.0, all = 0.0;
      for (var d = -6; d <= 6; d++) {
        final w = 7.0 - d.abs();
        sum += w * most[(i + d).clamp(0, last - 1)];
        all += w;
      }
      lifts[i] = sum / all;
    }
  }
  for (var i = 0; i < last; i++) {
    final t = travel.times[i];
    final dy = lifts[i];
    if (dy.abs() < 1e-4 && deck == null) continue;
    clip.apply(t);
    final w = _worlds(root);
    travel.values[i * 3 + 1] += dy;
    final above = _turn(w['hips']!);
    for (final (upper, lower, foot, cu, cl, cf, on) in legs) {
      if (upper == null || lower == null || foot == null) continue;
      if (cu == null || cl == null || cf == null) continue;
      final h = w[upper.name]!.getTranslation();
      final kn = w[lower.name]!.getTranslation();
      final a = w[foot.name]!.getTranslation();
      final qu = _turn(w[upper.name]!), ql = _turn(w[lower.name]!);
      var qf = _turn(w[foot.name]!);
      final way = _rot(qf, Vector3(0, 0, 1));
      var a1 = a;
      final flat = on == null ? 0.0 : _eased(on, t);
      if (flat > 0) {
        // (flat on the deck, its toes the way they point)
        final own = rest[foot.name]!;
        final toes = _rot(_turn(own), Vector3(0, 0, 1));
        final level = Quaternion.axisAngle(
          Vector3(0, 1, 0),
          math.atan2(way.x, way.z) - math.atan2(toes.x, toes.z),
        );
        qf = _nlerpQ(qf, level * _turn(own), flat);
        final ankle = own.getTranslation();
        final there = Vector3(
          a.x,
          deck!.top * k + ankle.y,
          deck.z * k + ankle.z,
        );
        a1 = a + (there - a) * flat;
      }
      if (deck != null) {
        // (a leg hanging in the opening goes up with the hips)
        a1 = a1 + Vector3(0, dy * (1 - flat), 0);
        // (over the deck, and just past its edge, the sole stays above it)
        // (the heel is most of an ankle's height behind the ankle)
        final sole = rest[foot.name]!.getTranslation().y;
        final past = math.max(0.0, a1.z - deck.edge * k - 0.85 * sole);
        final low = deck.top * k + sole;
        if (a1.y < low - 5 * past) a1 = Vector3(a1.x, low - 5 * past, a1.z);
      }
      final l1 = (kn - h).length, l2 = (a - kn).length;
      final h2 = h + Vector3(0, dy, 0);
      var to = a1 - h2;
      var d = to.length;
      final most = (l1 + l2) * 0.999;
      if (d > most) {
        to = to * (most / d);
        d = most;
      }
      final along = to / d;
      // (the knee stays on the side of the leg's line it is on)
      var out = (kn - h) - along * (kn - h).dot(along);
      if (out.length2 < 1e-8) {
        out = way.clone();
        out -= along * out.dot(along);
      }
      if (out.length2 < 1e-8) continue;
      out.normalize();
      final x = (d * d + l1 * l1 - l2 * l2) / (2 * d);
      final high = math.sqrt(math.max(0, l1 * l1 - x * x));
      final k2 = h2 + along * x + out * high;
      final a2 = h2 + to;
      final nu = _arc((kn - h).normalized(), (k2 - h2).normalized()) * qu;
      final nl = _arc((a - kn).normalized(), (a2 - k2).normalized()) * ql;
      put(cu, i, above.conjugated() * nu);
      put(cl, i, nu.conjugated() * nl);
      put(cf, i, nl.conjugated() * qf);
    }
  }
  if (last < keys) _closeLoop(clip, keys);
}

/// A loop's last key made its first again, in every channel of [count]
/// keys.
void _closeLoop(AnimationClip clip, int count) {
  for (final ch in clip.channels) {
    final per = ch.path == AnimPath.rotation ? 4 : 3;
    if (ch.values.length != count * per) continue;
    ch.values.setAll((count - 1) * per, ch.values.sublist(0, per));
  }
}

/// The points of a hand's [skin] in the middle of its palm: between the
/// wrist and the fingers ([long]: the whole hand), away from the thumb.
List<Vector3> _palmOf(List<Vector3> skin, double long) => [
  for (final p in skin)
    if (-p.y > 0.25 * long && -p.y < 0.6 * long && p.z.abs() < 0.2 * long) p,
];

void _everyday(
  Node root,
  Map<String, Node> joints,
  AnimationClip clip,
  int count,
  void Function() toRest,
  ({
    HandAim? left,
    HandAim? right,
    double? top,
    List<(double, double)> rests,
    DeckFeet? deck,
    StackPlay? stack,
  })
  aims,
) {
  final left = _Arm.of('L', joints, clip), right = _Arm.of('R', joints, clip);
  final head = joints['head'];
  if (left == null || right == null || head == null) return;
  toRest();
  final rest = _worlds(root);
  left.measure(rest);
  right.measure(rest);
  final k = rest['hips']!.getTranslation().y / 0.865;
  final size = left.l2 / 0.235;
  final shapes = {
    for (final a in [left, right]) a: _ownHand(root, a, rest, size),
  };
  // The lips and the eyes, in the head's own space.
  final hr = rest[head.name]!;
  final back = Matrix4.inverted(hr);
  final lipsAt = _lips(root, head, hr.getTranslation(), size);
  final lips = back.transformed3(lipsAt.clone());
  var top = lipsAt.y;
  for (final p in _skinOf(root, head, only: 'head')) {
    top = math.max(top, p.y);
  }
  final eyes = back.transformed3(
    Vector3(lipsAt.x, lipsAt.y + (top - lipsAt.y) * 0.42, lipsAt.z),
  );
  // What lies on the lap (skin, trousers, a coat's skirts: the faces
  // that follow the hips and the thighs) and the trunk's (hips, spine
  // and chest).
  Map<Node, List<int>> facesOf(bool Function(String joint) which) {
    final out = <Node, List<int>>{};
    for (final child in root.children) {
      final skin = child.skin, mesh = child.mesh;
      if (skin == null || mesh == null) continue;
      final per = skin.jointIndices.length ~/ mesh.vertexCount;
      final keep = <int>{};
      for (var v = 0; v < mesh.vertexCount; v++) {
        var best = 0;
        for (var q = 1; q < per; q++) {
          if (skin.weights[v * per + q] > skin.weights[v * per + best]) {
            best = q;
          }
        }
        if (which(boneAt(skin, v * per + best).name)) keep.add(v);
      }
      final ix = mesh.indices, faces = <int>[];
      for (var t = 0; t + 2 < ix.length; t += 3) {
        if (keep.contains(ix[t]) &&
            keep.contains(ix[t + 1]) &&
            keep.contains(ix[t + 2])) {
          faces.addAll([ix[t], ix[t + 1], ix[t + 2]]);
        }
      }
      if (faces.isNotEmpty) out[child] = faces;
    }
    return out;
  }

  final lap = facesOf((n) => n == 'hips' || n.startsWith('upperLeg'));
  final trunk = facesOf((n) => n == 'hips' || n == 'spine' || n == 'chest');
  double? seatTop;
  if (aims.top case final top?) seatTop = top * k;
  if (seatTop != null || aims.deck != null) {
    _restOn(
      root,
      joints,
      clip,
      count,
      seatTop,
      aims.rests,
      deck: aims.deck,
      rest: rest,
      k: k,
    );
  }
  final phones = <String, PhoneHold>{};
  PhoneHold phoneOf(String side) => phones[side] ??= _phoneHolds(
    root,
    side,
    () => _HeadFront(facesOf((n) => n == 'head'), back),
    lips: lips,
    eyes: eyes,
    head: hr.getTranslation(),
  );
  final last = clip.loop && count > 2 ? count - 1 : count;
  final track = aims.stack == null
      ? null
      : _stackRoom(root, clip, aims.stack!, k, [
          for (final (arm, aim) in [(right, aims.right), (left, aims.left)])
            (arm, aim, shapes[arm]!),
        ]);
  final short = <(_Arm, String), double>{};
  final by = {
    if (aims.left != null) 'L': List.filled(count, 0.0),
    if (aims.right != null) 'R': List.filled(count, 0.0),
  };
  // (the low-poly bodies: a hand at the brow goes out to the head it is
  // on. How far, key by key, is read off the arm as it was put there, and
  // it is put there again that much further ahead.)
  final brow = measuredClosely(root)
      ? _HeadFront(facesOf((n) => n == 'head'), back)
      : null;
  final ahead = List.filled(last, 0.0), inHead = List.filled(last, 0.0);
  final keyed = brow == null
      ? null
      : [for (final c in clip.channels) Float32List.fromList(c.values)];
  for (var pass = 0, i = 0; i < last; i++) {
    final t = left.cu.times[i];
    final pulled = Vector3.zero();
    for (final (arm, aim) in [(right, aims.right), (left, aims.left)]) {
      if (aim == null) continue;
      clip.apply(t);
      final w = _worlds(root);
      final made = <bool, List<(Vector3, Vector3, Vector3)>>{};
      List<(Vector3, Vector3, Vector3)> facesNow(bool ofTrunk) =>
          made[ofTrunk] ??= () {
            final worlds = <Node, Matrix4>{};
            for (final child in root.children) {
              child.visit(Matrix4.identity(), (n, m) => worlds[n] = m.clone());
            }
            final out = <(Vector3, Vector3, Vector3)>[];
            for (final MapEntry(key: node, value: ix)
                in (ofTrunk ? trunk : lap).entries) {
              node.skin!.update(node.mesh!, worlds[node]!, worlds);
              final p = node.mesh!.positions, m = worlds[node]!;
              Vector3 at(int v) =>
                  m.transformed3(Vector3(p[v * 3], p[v * 3 + 1], p[v * 3 + 2]));
              for (var f = 0; f + 2 < ix.length; f += 3) {
                out.add((at(ix[f]), at(ix[f + 1]), at(ix[f + 2])));
              }
            }
            return out;
          }();

      final goal = aim(
        HandScene._(
          t,
          k,
          seatTop,
          w,
          lips,
          eyes,
          facesNow,
          phoneOf,
          pulled.clone(),
          track == null ? null : stackHeld(w, k, track.out, track.play.sway(t)),
        ),
      );
      if (goal == null || goal.by <= 0) continue;
      by[identical(arm, left) ? 'L' : 'R']![i] = goal.by.clamp(0.0, 1.0);
      final s = arm.sign;
      final (long, thick, skin) = shapes[arm]!;
      final palm = goal.palm.normalized();
      final fingers = (goal.fingers - palm * goal.fingers.dot(palm))
        ..normalize();
      // The hand's own axes: its palm side is -x on the left hand, +x on
      // the right; its bone runs down -y.
      final x = palm * -s, y = -fingers;
      final z = x.cross(y);
      final turn = (goal.turn ?? _frame(x, y, z)) * arm.rh.conjugated();
      // How far the wrist's middle stands off what the palm lies on.
      // (lying at ease: under the palm's own middle, thumb left out)
      final palmSkin = goal.lies ? _palmOf(skin, long) : skin;
      final under = palmSkin.isEmpty
          ? thick
          : palmSkin
                .map((p) => (x * p.x + y * p.y + z * p.z).dot(palm))
                .reduce(math.max);
      var wrist =
          goal.wrist?.clone() ??
          goal.at -
              fingers * (long * (0.5 - 0.17 * goal.fist)) -
              palm * (under + 0.012 * size * goal.fist);
      final atBrow = brow != null && goal.face == 'brow';
      if (atBrow) {
        wrist += _rot(_turn(w[head.name]!), Vector3(0, 0, ahead[i]));
      }
      // (what the arm falls short of: the brow's own surface, not the place
      // guessed from the lips and the eyes, which can lie inside the head)
      final asked = wrist;
      final shoulder = w[arm.upper.name]!.getTranslation();
      final most = goal.reach * (arm.l1 + arm.l2);
      if ((wrist - shoulder).length > most) {
        // Brought in level towards the shoulder until the arm reaches.
        final dy = wrist.y - shoulder.y;
        final flat = Vector3(wrist.x - shoulder.x, 0, wrist.z - shoulder.z);
        final far = math.sqrt(math.max(0.0, most * most - dy * dy));
        if (flat.length > 1e-6 && far > 0) {
          final to = shoulder + flat.normalized() * far + Vector3(0, dy, 0);
          if (identical(arm, right)) pulled.setFrom(to - wrist);
          wrist = to;
        }
      }
      _placeBy(
        arm,
        i,
        w,
        wrist,
        turn,
        goal.pole ?? Vector3(s * 0.7, -0.5, -0.5),
        goal.by,
        clip: clip,
        root: root,
      );
      if (goal.face case final place? when goal.by > 0.999) {
        clip.apply(t);
        final off =
            (_worlds(root)[arm.hand.name]!.getTranslation() - asked).length;
        final key = (arm, place);
        short[key] = math.max(short[key] ?? 0, off);
      }
      if (atBrow) {
        clip.apply(t);
        inHead[i] = brow.depth(
          _worlds(root),
          arm,
          skin,
          arm.thick(root, rest) * 0.8,
        );
      }
    }
    if (i == last - 1 && brow != null && pass < 5) {
      if (inHead.every((d) => d < 0.006 * size)) break;
      // (as far as each key needs, begun and ended over a few keys)
      for (var k = 0; k < last; k++) {
        ahead[k] += inHead[k];
      }
      final gentle = roomEased(ahead, left.cu.times, loop: clip.loop);
      ahead.setAll(0, gentle);
      inHead.fillRange(0, last, 0);
      for (final (c, v) in keyed!.indexed) {
        clip.channels[c].values.setAll(0, v);
      }
      short.clear();
      pass++;
      i = -1;
    }
  }
  if (short.isNotEmpty) {
    (faceReach[root] ??= {})[clip.name] = [
      for (final MapEntry(key: (arm, place), value: off) in short.entries)
        (hand: arm == right ? 'right' : 'left', place: place, short: off),
    ];
  }
  if (last < count) _closeLoop(clip, count);
  if (measuredClosely(root)) {
    for (final v in by.values) {
      if (last < count) v[last] = v[0];
    }
    everydayPlaced[clip] = (times: List.of(left.cu.times), by: by);
  }
}

/// How far out the two monitors of [play] are held all through [clip] on the
/// figure under [root] ([k]: its size): clear of its chest, belly, face and
/// hair as they are in it, but no further than its [arms] put both hands
/// under them. Kept for whoever draws or writes them ([stackTracks]).
StackTrack _stackRoom(
  Node root,
  AnimationClip clip,
  StackPlay play,
  double k,
  List<(_Arm, HandAim?, (double, double, List<Vector3>))> arms,
) {
  // The skin that is not an arm's or a leg's.
  final parts = <(Node, List<int>)>[];
  for (final child in root.children) {
    final skin = child.skin, mesh = child.mesh;
    if (skin == null || mesh == null) continue;
    final on = stackOwners(skin, mesh.vertexCount);
    final keep = [
      for (final (v, j) in on.indexed)
        if (!j.contains('Arm') && !j.startsWith('hand') && !j.contains('foot'))
          v,
    ];
    if (keep.isNotEmpty) parts.add((child, keep));
  }
  final until = math.min(play.release ?? clip.duration, clip.duration - 1e-4);
  final n = math.max(2, (until / 0.1).ceil());
  var out = 0.0;
  final worlds = <(double, Map<String, Matrix4>)>[];
  for (var i = 0; i <= n; i++) {
    final t = until * i / n;
    clip.apply(t);
    final w = _worlds(root);
    worlds.add((t, w));
    final nodes = <Node, Matrix4>{};
    for (final child in root.children) {
      child.visit(Matrix4.identity(), (q, m) => nodes[q] = m.clone());
    }
    final points = <Vector3>[];
    for (final (node, keep) in parts) {
      node.skin!.update(node.mesh!, nodes[node]!, nodes);
      final p = node.mesh!.positions, m = nodes[node]!;
      for (final v in keep) {
        points.add(
          m.transformed3(Vector3(p[v * 3], p[v * 3 + 1], p[v * 3 + 2])),
        );
      }
    }
    out = math.max(out, stackNeeds(w, k, play.sway(t), points));
  }
  out += 0.008 * k;
  // As far as the arms reach under it: drawn in till both hands are there.
  bool reaches(double at) {
    for (final (t, w) in worlds) {
      final scene = HandScene._(
        t,
        k,
        null,
        w,
        Vector3.zero(),
        Vector3.zero(),
        (_) => const [],
        // (No move carries the stack and holds a phone.)
        (_) => throw StateError('no phone in a move with the stack'),
        null,
        stackHeld(w, k, at, play.sway(t)),
      );
      for (final (arm, aim, (long, thick, _)) in arms) {
        final g = aim?.call(scene);
        // (a hand that leaves it, or goes up to steady the upper one, is as
        // far as it gets)
        if (g == null || g.by < 0.999 || g.reach >= 0.99) continue;
        final palm = g.palm.normalized();
        final fingers = (g.fingers - palm * g.fingers.dot(palm))..normalize();
        final wrist = g.at - fingers * (long * 0.5) - palm * thick;
        final far = (wrist - w[arm.upper.name]!.getTranslation()).length;
        if (far > g.reach * (arm.l1 + arm.l2)) return false;
      }
    }
    return true;
  }

  var pulled = 0.0;
  while (pulled < 0.3 * k && !reaches(out - pulled)) {
    pulled += 0.004 * k;
  }
  return stackTracks[clip] = StackTrack(play, k, out - pulled, pulled);
}

/// [need] at every key of [times], and no sudden start: each key at least
/// what it needs, falling off from it over [by] seconds.
List<double> roomEased(
  List<double> need,
  List<double> times, {
  required bool loop,
  double by = 0.25,
}) {
  final n = need.length, d = times.last;
  return [
    for (var i = 0; i < n; i++)
      () {
        var most = 0.0;
        for (var k = 0; k < n; k++) {
          if (need[k] <= 0) continue;
          var off = (times[k] - times[i]).abs();
          if (loop) off = math.min(off, d - off);
          final x = (1 - off / by).clamp(0.0, 1.0);
          most = math.max(most, need[k] * x * x * (3 - 2 * x));
        }
        return most;
      }(),
  ];
}

/// The front of a head (its hair and hat with it), in the head's own axes.
class _HeadFront {
  _HeadFront(Map<Node, List<int>> faces, Matrix4 back) {
    for (final MapEntry(key: node, value: ix) in faces.entries) {
      final p = node.skin!.bindPositions;
      Vector3 at(int v) =>
          back.transformed3(Vector3(p[v * 3], p[v * 3 + 1], p[v * 3 + 2]));
      for (var f = 0; f + 2 < ix.length; f += 3) {
        _faces.add((at(ix[f]), at(ix[f + 1]), at(ix[f + 2])));
      }
    }
  }
  final _faces = <(Vector3, Vector3, Vector3)>[];

  /// How far [q] is behind the front of the head and still in it (0: it is
  /// out of it).
  double behind(Vector3 q) {
    double? front, rear;
    for (final (a, b, c) in _faces) {
      final bx = b.x - a.x, by = b.y - a.y, cx = c.x - a.x, cy = c.y - a.y;
      final d = bx * cy - by * cx;
      if (d.abs() < 1e-12) continue;
      final px = q.x - a.x, py = q.y - a.y;
      final u = (px * cy - py * cx) / d, v = (bx * py - by * px) / d;
      if (u < 0 || v < 0 || u + v > 1) continue;
      final z = a.z + (b.z - a.z) * u + (c.z - a.z) * v;
      if (front == null || z > front) front = z;
      if (rear == null || z < rear) rear = z;
    }
    if (front == null || q.z >= front || q.z <= rear!) return 0;
    return front - q.z;
  }

  /// How far [arm] as posed in [w] is in the head: its hand's own [skin]
  /// (in the hand's axes), and its fore arm, [r] thick, by the wrist.
  double depth(Map<String, Matrix4> w, _Arm arm, List<Vector3> skin, double r) {
    final head = w['head']!, back = Matrix4.inverted(head);
    final hand = w[arm.hand.name]!;
    var most = 0.0;
    for (final p in skin) {
      most = math.max(
        most,
        behind(back.transformed3(hand.transformed3(p.clone()))),
      );
    }
    final wrist = back.transformed3(hand.getTranslation());
    final elbow = back.transformed3(w[arm.lower.name]!.getTranslation());
    for (final q in const [0.0, 0.15, 0.3, 0.45]) {
      final p = wrist + (elbow - wrist) * q;
      most = math.max(most, behind(p - Vector3(0, 0, r)));
    }
    return most;
  }
}
