/// Builds the junkyard bird: a scavenger out of car parts. Doors and rear
/// quarter panels for its wings, wiper blades for the tips of its
/// feathers, bonnets down its back and over its arms, a hot radiator in
/// its chest, a tyre for its ruff and smaller ones up its neck, springs
/// and exhaust pipes for its legs, a tow hook for its beak.
library;

import 'dart:math' as math;

import 'package:character_kit/facet.dart' show FacetLook;
import 'package:engine3d/engine3d.dart';

import '../design.dart';
import '../junk/assemble.dart';
import '../junk_snake/bits.dart';
import '../model.dart';
import 'moves.dart';
import 'rig.dart';

const junkBirdPaint = 0xFFFF5FA2;
const junkBirdPaint2 = 0xFF8FE3C0;
const junkBirdPaint3 = 0xFFF2B632;

/// What each of its slots starts as.
const junkBirdSlotStarts = <String, String>{
  'wear': 'scratched',
  'tips': 'wipers',
  'crest': 'wipers',
};

/// Everything it is made of, each in the space of the joint it is on.
List<JunkItem> _layout(JunkBin bin, String Function(String slot) opt) {
  final out = <JunkItem>[];
  void part(
    String name,
    String joint,
    String kind,
    int paint,
    JunkAt at, {
    Vector3? by,
    double round = 0,
    bool both = false,
  }) {
    var (solid, glass) = bin.part(kind, paint);
    if (by != null) {
      solid = junkStretch(solid, by);
      if (!glass.isEmpty) glass = junkStretch(glass, by);
    }
    if (both) solid = junkBothSides(solid, acrossY: kind == 'bonnet');
    out.add(
      JunkItem(
        name,
        joint,
        solid,
        at,
        glass: glass.isEmpty ? null : glass,
        round: round,
        axleZ: kind == 'wheel',
      ),
    );
  }

  void made(
    String name,
    String joint,
    JunkGeo g, {
    JunkAt? at,
    JunkGeo? lit,
    bool quiet = false,
  }) => out.add(
    JunkItem(name, joint, g, at ?? junkIn(0, 0, 0), extra: lit, quiet: quiet),
  );
  void tyre(String name, String joint, double r, double w, JunkAt at) =>
      out.add(JunkItem(name, joint, junkTyre(r, w), at, round: r));
  final up = vec(0, 1, 0), front = vec(0, 0, 1);

  // The body: a dark frame, a hot radiator in its chest, bonnets down
  // its back like shingles, panels round its sides and belly.
  made(
    'frame',
    'body',
    junkLoft([
      (vec(0, 0.1, -1.9), 0.42, 0.34),
      (vec(0, 0.0, -0.9), 0.8, 0.72),
      (vec(0, 0.0, 0.4), 0.92, 0.88),
      (vec(0, 0.2, 1.35), 0.66, 0.62),
    ]),
  );
  final radiator = JunkGeo(), core = JunkGeo();
  for (final x in [-0.78, 0.78]) {
    junkAdd(
      radiator,
      junkBar(vec(x, -0.72, 0), vec(x, 0.72, 0), 0.13, JunkSw.chrome),
    );
  }
  for (final y in [-0.66, 0.66]) {
    junkAdd(
      radiator,
      junkBar(vec(-0.8, y, 0), vec(0.8, y, 0), 0.12, JunkSw.steel),
    );
  }
  for (var i = 0; i < 6; i++) {
    final x = -0.56 + i * 0.224;
    junkAdd(
      radiator,
      junkBar(vec(x, -0.62, 0.05), vec(x, 0.62, 0.05), 0.055, JunkSw.rubber),
    );
  }
  junkAdd(
    core,
    junkBar(vec(0, -0.6, -0.42), vec(0, 0.6, -0.42), 0.66, JunkSw.glow),
  );
  // (Flat: a hot plate behind the fins.)
  final plate = junkStretch(core, vec(1.05, 1, 0.12));
  for (var i = 2; i < plate.p.length; i += 3) {
    plate.p[i] += 0.02;
  }
  made(
    'radiator',
    'body',
    radiator,
    at: facingFront(vec(0, -0.72, 1.12), vec(0, -0.62, 0.8), up),
    lit: plate,
  );
  for (final (k, (y, z, tip, w)) in [
    (0.98, 0.76, 0.1, 1.25),
    (0.98, 0.08, -0.02, 1.35),
    (0.8, -0.78, -0.2, 1.1),
    (0.55, -1.45, -0.24, 0.85),
  ].indexed) {
    part(
      'back_$k',
      'body',
      'bonnet',
      k == 1 ? 1 : 0,
      topY(vec(0, y, z), vec(0, 1, tip), vec(0, -tip, 1), 1),
      by: vec(1.55, 0.9, w),
    );
  }
  part(
    'belly',
    'body',
    'bonnet',
    2,
    topY(vec(0, -1.0, -0.15), vec(0, -1, 0), vec(0, 0, -1), 1),
    by: vec(1.9, 0.8, 0.66),
  );
  part(
    'rump',
    'body',
    'bumperR',
    2,
    facingX(vec(0, -0.32, -1.62), vec(0, -0.5, -1), up, 0.75),
  );

  // Its tail: a fan of bonnets.
  for (var k = 0; k < birdTailFeathers; k++) {
    part(
      'tail_plate_$k',
      'tail_$k',
      'bonnet',
      k.isEven ? 1 : 0,
      topY(vec(0, 0, -1.25 - (k == 2 ? 0.2 : 0)), up, vec(0, 0, -1), 1),
      by: vec(3.1, 0.45, 0.58),
      both: true,
    );
  }

  // The neck: a big tyre for a ruff, then smaller and smaller ones.
  tyre(
    'ruff',
    'neck',
    0.76,
    0.4,
    JunkAt(vec(0, 0, 0.46), front, up, vec(-1, 0, 0)),
  );
  made(
    'neck_rod',
    'neck',
    junkBar(vec(0, 0, 0), vec(0, 0, 1.25), 0.29, JunkSw.steel),
  );
  made(
    'neck_rod2',
    'neck2',
    junkBar(vec(0, 0, -0.1), vec(0, 0.05, 1.3), 0.27, JunkSw.steel),
  );
  for (final (k, (j, z, r)) in [
    ('neck', 0.86, 0.54),
    ('neck2', 0.26, 0.48),
    ('neck2', 0.48, 0.44),
    ('neck2', 0.71, 0.37),
  ].indexed) {
    tyre(
      'neck_tyre_$k',
      j,
      r,
      0.21,
      JunkAt(vec(0, 0, z), front, up, vec(-1, 0, 0)),
    );
  }

  // The head: a bonnet for its crown, headlamps under wing brows, and a
  // beak bent over into a tow hook.
  made(
    'skull',
    'head',
    junkLoft([
      (vec(0, 0.05, -0.35), 0.36, 0.34),
      (vec(0, 0.14, 0.15), 0.56, 0.44),
      (vec(0, 0.1, 0.85), 0.46, 0.34),
    ]),
  );
  part(
    'crown',
    'head',
    'bonnet',
    2,
    topY(vec(0, 0.62, 0.2), vec(0, 1, -0.12), vec(0, 0.12, 1), 1),
    by: vec(1.75, 1, 0.92),
  );
  final beak = junkLoft([
    (vec(0, 0.08, 0.75), 0.42, 0.3),
    (vec(0, 0.12, 1.35), 0.33, 0.27),
    (vec(0, 0.02, 1.95), 0.23, 0.23),
    (vec(0, -0.24, 2.3), 0.15, 0.17),
    (vec(0, -0.62, 2.36), 0.09, 0.1),
    (vec(0, -0.9, 2.24), 0.02, 0.02),
  ], chamfer: 0.45);
  final (cu, cv) = junkSw(JunkSw.chrome);
  for (var i = 0; i + 1 < beak.uv.length; i += 2) {
    beak.uv[i] = cu;
    beak.uv[i + 1] = cv;
  }
  made('beak', 'head', beak);
  part(
    'beak_top',
    'head',
    'bonnet',
    2,
    topY(vec(0, 0.42, 1.28), vec(0, 1, 0.1), vec(0, -0.1, 1), 1),
    by: vec(1.35, 0.8, 0.5),
  );
  final low = junkLoft([
    (vec(0, -0.04, 0.0), 0.32, 0.1),
    (vec(0, -0.04, 0.6), 0.25, 0.09),
    (vec(0, 0.0, 1.2), 0.1, 0.05),
  ]);
  final (su, sv) = junkSw(JunkSw.steel);
  for (var i = 0; i + 1 < low.uv.length; i += 2) {
    low.uv[i] = su;
    low.uv[i + 1] = sv;
  }
  made('beak_low', 'jaw', low);
  made(
    'tongue',
    'jaw',
    junkBar(vec(0, 0.1, 0.1), vec(0, 0.1, 1.0), 0.05, JunkSw.red),
  );
  // (Its hinge: a pin each side, up into the skull.)
  final hinge = JunkGeo();
  for (final x in [-0.3, 0.3]) {
    junkAdd(
      hinge,
      junkBar(vec(x, -0.06, 0.22), vec(x, 0.34, -0.12), 0.075, JunkSw.steel),
    );
  }
  made('jaw_hinge', 'jaw', hinge);
  if (opt('crest') != 'none') {
    final pipes = opt('crest') == 'pipes';
    for (var k = 0; k < 4; k++) {
      final tip =
          vec(0, 0.8 - 0.13 * k, -0.4 - 0.26 * k) * (pipes ? 0.75 : 1.0);
      made(
        'crest_$k',
        'head',
        junkBar(
          vec(0, 0, 0),
          tip,
          pipes ? 0.12 : 0.045,
          pipes ? JunkSw.chrome : JunkSw.rubber,
        ),
        at: junkIn(0, 0.62 - 0.03 * k, 0.45 - 0.3 * k),
      );
    }
  }

  for (final sx in [1.0, -1.0]) {
    final side = sx > 0 ? 'L' : 'R';
    final lamp = junkDisc(0.27, 0.1, JunkSw.chrome, inner: 0.86);
    junkAdd(lamp, junkDisc(0.09, 0.17, JunkSw.rubber));
    made(
      'eye_$side',
      'head',
      lamp,
      at: facingFront(vec(sx * 0.56, 0.22, 0.52), vec(sx, 0, 0.45), up),
      lit: junkDisc(0.21, 0.13, JunkSw.glow, inner: 0.8),
    );
    part(
      'brow_$side',
      'head',
      'bumperR',
      0,
      facingX(
        vec(sx * 0.6, 0.52, 0.48),
        vec(sx, 0.1, 0.4),
        vec(-sx * 0.25, 1, 0.42),
        0.62,
      ),
    );

    // Its flanks: rear quarter panels, one lapped over the other.
    for (final (k, (x, y, z, w)) in [
      (0.98, 0.2, 0.45, 1.15),
      (0.8, 0.26, -0.8, 1.1),
    ].indexed) {
      part(
        'flank_$k$side',
        'body',
        'quarter',
        k == 0 ? 0 : 1,
        facingZ(vec(sx * x, y, z), vec(sx, 0, k == 0 ? 0 : -0.22), up, 1),
        by: vec(w, k == 0 ? 1.3 : 1.1, 1),
      );
    }

    // The wing. The arm bones, a wheel at each joint, bonnets over them,
    // a bumper for the leading edge.
    final o = vec(sx, 0, 0);
    made(
      'collar_$side',
      'collar_$side',
      junkBar(vec(0, 0, 0), vec(-sx * 1.35, 0, 0), 0.1, JunkSw.chrome),
    );
    tyre(
      'shoulder_$side',
      'wing_$side',
      0.36,
      0.3,
      JunkAt(vec(0, 0.02, 0), up, vec(0, 0, 1), vec(1, 0, 0)),
    );
    made(
      'arm_$side',
      'wing_$side',
      junkBar(vec(0, 0, 0), o * birdArm, 0.15, JunkSw.frame),
    );
    part(
      'arm_cover_$side',
      'wing_$side',
      'bonnet',
      1,
      topY(vec(sx * 1.32, 0.24, -0.12), up, front, 1),
      by: vec(1.35, 0.7, 1.35),
    );
    made(
      'fore_$side',
      'fore_$side',
      junkBar(vec(0, 0, 0), o * birdFore, 0.14, JunkSw.frame),
    );
    part(
      'fore_cover_$side',
      'fore_$side',
      'bonnet',
      0,
      topY(vec(sx * 1.08, 0.26, -0.12), up, front, 1),
      by: vec(1.4, 0.7, 1.5),
    );
    part(
      'fore_edge_$side',
      'fore_$side',
      'bumper',
      2,
      facingX(vec(sx * 1.08, 0.07, 0.42), front, up, 1.2),
    );
    part(
      'wrist_$side',
      'hand_$side',
      'wheel',
      0,
      JunkAt(vec(0, 0.12, 0), vec(1, 0, 0), vec(0, 0, -1), up, 0.44 / 0.266),
      round: 0.44,
    );
    for (var k = 0; k < birdArmFeathers; k++) {
      // Doors, their windows to the wing's back edge.
      part(
        'feather_$k$side',
        'feather_${k}_$side',
        'door',
        k.isEven ? 0 : 1,
        JunkAt(o * (1.12 + (k == 4 ? 0.12 : 0)), vec(0, 0, sx), o, up),
        by: vec(0.98, 2.0 + 0.07 * k, 0.3),
        both: true,
      );
    }
    for (var k = 0; k < birdHandFeathers; k++) {
      final long = [2.0, 2.15, 2.25, 2.15, 1.9][k];
      part(
        'quill_$k$side',
        'quill_${k}_$side',
        'quarter',
        k.isEven ? 1 : 0,
        JunkAt(o * (0.3 + long * 0.65), o, vec(0, 0, -sx), up),
        by: vec(long, 1.12, 0.4),
        both: true,
      );
      if (opt('tips') == 'wipers') {
        final end = 0.3 + long * 1.3;
        final blade = junkBar(
          o * (end - 0.45),
          o * (end + 0.95) + vec(0, 0, -0.16),
          0.05,
          JunkSw.rubber,
        );
        junkAdd(
          blade,
          junkBar(
            o * (end - 0.45) + vec(0, 0, 0.1),
            o * (end + 0.5) + vec(0, 0, -0.02),
            0.035,
            JunkSw.steel,
          ),
        );
        // (Flat, to lie in its feather's own layer.)
        made(
          'tip_$k$side',
          'quill_${k}_$side',
          junkStretch(blade, vec(1, 0.45, 1)),
        );
      }
    }

    // The leg: a wing panel over the thigh, a spring down the shin.
    tyre('hip_$side', 'thigh_$side', 0.42, 0.3, junkIn(0, 0, 0));
    made(
      'thigh_$side',
      'thigh_$side',
      junkLoft([
        (vec(0, -0.1, 0), 0.32, 0.4),
        (vec(0, -0.9, 0.02), 0.27, 0.32),
        (vec(0, -birdThigh, 0), 0.14, 0.16),
      ]),
    );
    part(
      'thigh_plate_$side',
      'thigh_$side',
      sx > 0 ? 'wingL' : 'wing',
      1,
      facingZ(vec(sx * 0.35, -0.62, 0.05), vec(-1, 0, 0), vec(0, 1, 0), 1.5),
    );
    part(
      'heel_$side',
      'shin_$side',
      'wheel',
      0,
      JunkAt(vec(0, 0, 0), vec(0, 0, -sx), up, vec(sx, 0, 0), 0.27 / 0.266),
      round: 0.27,
    );
    final spring = junkBar(
      vec(0, -0.1, 0),
      vec(0, -birdShin, 0),
      0.1,
      JunkSw.chrome,
    );
    for (var k = 0; k < 6; k++) {
      final y = -0.42 - 0.17 * k;
      junkAdd(
        spring,
        junkBar(vec(0, y, 0), vec(0, y - 0.085, 0), 0.21, JunkSw.steel),
      );
    }
    made('spring_$side', 'shin_$side', spring);
    // The foot: a hub, pipes for toes, a claw on each.
    made(
      'hub_$side',
      'foot_$side',
      junkBar(vec(0, -0.18, 0), vec(0, 0.14, 0), 0.26, JunkSw.steel),
    );
    for (final (k, (turn, long)) in [
      (0.55, 0.9),
      (0.0, 1.1),
      (-0.55, 0.9),
      (math.pi - sx * 0.8, 0.6),
    ].indexed) {
      final d = vec(math.sin(turn), 0, math.cos(turn));
      final knuckle = d * long + vec(0, 0.02, 0);
      made(
        'toe_$k$side',
        'foot_$side',
        junkBar(d * 0.15 + vec(0, -0.05, 0), knuckle, 0.12, JunkSw.frame),
      );
      made(
        'claw_$k$side',
        'foot_$side',
        junkSpike(
          [
            knuckle - d * 0.08,
            knuckle + d * 0.32 + vec(0, 0.02, 0),
            knuckle + d * 0.58 + vec(0, -0.42, 0),
          ],
          0.14,
          JunkSw.chrome,
        ),
      );
    }
  }
  return out;
}

/// When piece [l] lets go: feather by feather from the wings' tips in,
/// the tail, then the legs give way; the body bursts as it lands, the
/// head last.
double _letGo(JunkLoose l, int k) {
  final n = l.name, h = junkHash(k, 1);
  final digit = int.tryParse(RegExp(r'_([0-9])').firstMatch(n)?.group(1) ?? '');
  if (n.startsWith('tip')) return 0.5 + 0.09 * (4 - digit!) + 0.08 * h;
  if (n.startsWith('quill')) return 0.7 + 0.11 * (4 - digit!) + 0.08 * h;
  if (n.startsWith('feather')) return 1.15 + 0.1 * (4 - digit!) + 0.08 * h;
  if (n.startsWith('tail')) return 1.0 + 0.12 * digit! + 0.05 * h;
  if (n.startsWith('crest')) return 0.8 + 0.1 * h;
  final j = l.parent;
  if (j.startsWith('collar') ||
      j.startsWith('wing') ||
      j.startsWith('fore') ||
      j.startsWith('hand')) {
    return 1.6 + 0.35 * h;
  }
  if (n.startsWith('thigh_plate')) return 1.58 + 0.08 * h;
  if (j.startsWith('thigh') || j.startsWith('shin') || j.startsWith('foot')) {
    return 1.68 + 0.2 * h;
  }
  if (j == 'body') return 2.08 + 0.12 * h;
  if (j.startsWith('neck')) return 2.15 + 0.15 * h;
  return 2.3 + 0.14 * h;
}

/// [d] as plain data (pure: run it with `runInBackground`). [moves]
/// false leaves its clips out (a quick build for a thumbnail).
MonsterModel buildJunkBirdModel(
  MonsterDesign d, [
  FacetLook look = FacetLook.ps1,
  bool moves = true,
]) {
  int colour(String id, int start) => 0xFF000000 | (d.colors[id] ?? start);
  String opt(String slot) =>
      d.parts[slot] ?? junkBirdSlotStarts[slot] ?? (throw ArgumentError(slot));
  final bin = JunkBin([
    colour('paint', junkBirdPaint),
    colour('paint2', junkBirdPaint2),
    colour('paint3', junkBirdPaint3),
  ], opt('wear'));
  return assembleJunk(
    design: d,
    look: look,
    bin: bin,
    lamp: colour('lamps', junkSwatches[JunkSw.glow]!),
    items: _layout(bin, opt),
    bodyJoints: junkBirdJoints,
    bind: junkBirdMove('battleIdle')!.frame(0),
    moves: moves ? junkBirdMoves : const [],
    letGo: _letGo,
    attachAt: [
      ('core', 'body', vec(0, 0, 0)),
      ('chest', 'body', vec(0, -0.7, 1.3)),
      ('back', 'body', vec(0, 1.2, -0.2)),
      ('head', 'head', vec(0, 0.2, 0.3)),
      ('head_top', 'head', vec(0, 0.9, 0.2)),
      ('mouth', 'head', vec(0, -0.3, 2.2)),
      ('castPoint', 'head', vec(0, -0.2, 2.9)),
      ('wingtip_L', 'hand_L', vec(3.4, -0.5, -0.6)),
      ('wingtip_R', 'hand_R', vec(-3.4, -0.5, -0.6)),
      ('claw_L', 'foot_L', vec(0, -0.2, 1.4)),
      ('claw_R', 'foot_R', vec(0, -0.2, 1.4)),
      ('feet', 'root', vec(0, 0, 0)),
    ],
    facts: {
      'rig': 'junkBird',
      'boss': true,
      'flies': true,
      'sizeClass': 'huge',
    },
  );
}
