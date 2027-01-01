p='apps/character_creator/lib/src/moves/hand_place.dart'; s=open(p).read()
def r(a,b,n=1):
    global s
    assert s.count(a)==n,(a,s.count(a)); s=s.replace(a,b)
r("""  final clap = _clapMoves[id];
  if (placedHands(id).isEmpty) return;
""","""  final clap = _clapMoves[id];
  if (placedHands(id).isEmpty) {
    // (nothing placed; a wand in the hand is kept out of the figure)
    final hand = joints['handR'];
    if (hand == null || _heldWand(hand) == null) return;
    final was = {for (final e in joints.entries) e.key: e.value.rotation.clone()};
    final hips = joints['hips'], at = hips?.position.clone();
    _vape(root, joints, clip, count, toRest, (_) => 0);
    for (final e in was.entries) {
      joints[e.key]!.rotation = e.value;
    }
    if (at != null) hips!.position = at;
    return;
  }
""")
r("""  // The keys at the lips, a few of them to choose by.
""","""  // The keys the move has the arm in: where a wand as big as this one goes
  // into the fore arm, the wrist is straightened, and where it goes into
  // the trunk, the arm is turned out at the shoulder; as far as it takes
  // and no further, so a wand with room is held as keyed.
  if (wandAll.isNotEmpty) {
    final room = 0.004 * fig;
    for (var i = 0; i < count; i++) {
      if (weight(arm.cu.times[i]) > 0) continue;
      clip.apply(arm.cu.times[i]);
      final w = _worlds(root);
      final uw = _turn(w[arm.upper.name]!), lw = _turn(w[arm.lower.name]!);
      var hw = _turn(w[arm.hand.name]!);
      final fore = lw * arm.rl.conjugated();
      final bent = fore.conjugated() * (hw * arm.rh.conjugated());
      if (sleeve.holds(wandAll, bent) > 0) {
        final by = _halfTurn(bent.radians), axis = bent.axis;
        var least = bent, into = double.infinity;
        for (var n = 19; n >= 0; n--) {
          final less = Quaternion.axisAngle(axis, by * n / 20);
          final own = sleeve.holds(wandAll, less);
          if (own < into) (into, least) = (own, less);
          if (own <= 0) break;
        }
        hw = (fore * least * arm.rh)..normalize();
        arm._put(arm.ch, i, (lw.conjugated() * hw)..normalize());
      }
      final shoulder = w[arm.upper.name]!.getTranslation();
      final hung = w[arm.hand.name]!.getTranslation() - shoulder;
      var turned = Quaternion.identity();
      for (var n = 0; n < 16; n++) {
        final at = shoulder + _rot(turned, hung.clone());
        final m = handAt(at, turned * hw * arm.rh.conjugated());
        var deepest = -room;
        Vector3? out;
        for (final p in wandAll) {
          final (d, o) = inTrunk(w, m.transformed3(p.clone()), 0);
          if (o != null && d > deepest) (deepest, out) = (d, o);
        }
        if (out == null) break;
        final arc = (at - shoulder).cross(out);
        if (arc.length < 0.1 * hung.length) break;
        final by = math.min(0.3, (deepest + room) / arc.length);
        turned = (Quaternion.axisAngle(arc.normalized(), by) * turned)
          ..normalize();
      }
      if (turned.w.abs() < 0.9999999) {
        final above = uw * arm.upper.rotation.conjugated();
        arm._put(arm.cu, i, (above.conjugated() * turned * uw)..normalize());
      }
    }
  }

  // The keys at the lips, a few of them to choose by.
""")
open(p,'w').write(s)
