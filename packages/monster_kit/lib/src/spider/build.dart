/// Builds a spider: hard faceted pieces in the style of the characters
/// (every face flat, the light baked into it, detail painted), one rigid
/// piece a joint, as an arthropod's shell is: thigh, shin and foot, a
/// knuckle at each joint so no gap opens as it bends.
library;

import 'dart:math' as math;
import 'dart:typed_data';

import 'package:character_kit/facet.dart' show FacetLook;
import 'package:engine3d/engine3d.dart';

import '../design.dart';
import '../mesher.dart';
import '../model.dart';
import 'moves.dart';
import 'paint.dart';
import 'rig.dart';
import 'spec.dart';

/// [d] as plain data (pure: run it with `runInBackground`).
MonsterModel buildSpiderModel(MonsterDesign d, FacetLook look) {
  final s = SpiderSpec(d);
  final rig = SpiderRig(s);
  final u = s.u;
  final body = rig.bodyRest;
  final pieces = <MonsterPiece>[];
  void piece(String name, String joint, Mesher m, {bool clear = false}) {
    if (m.triangles == 0) return;
    pieces.add(MonsterPiece(name, joint, m.build(), clear: clear));
  }

  final hairCount = switch (s.hair) {
    'shaggy' => 5,
    'bristly' => 2,
    _ => 0,
  };
  final hairLen = switch (s.hair) {
    'bristly' => 0.16,
    _ => 0.09,
  };

  // The front section, its eyes and (a beak's) mouth.
  final front = Mesher(body);
  loftSection(
    front,
    s.carapace,
    body,
    const [-0.84, -0.48, 0, 0.48, 0.84],
    8,
    SpiderTex.carapace,
  );
  for (final e in s.eyes) {
    eyeDome(front, e.at + body, e.normal, e.radius, SpiderTex.eye);
  }
  final turret = s.turret;
  if (turret != null) {
    final (foot, top, rad) = turret;
    tubeAlong(
      front,
      [foot + body, top + body],
      [rad, rad * 0.85],
      Vector3(0, 0, 1),
      6,
      SpiderTex.turret,
      pointed: false,
    );
  }
  if (s.jawKind == 'beak') {
    final base = s.carapace.point(0.92, math.pi) + body;
    final l = s.jawLength;
    tubeAlong(
      front,
      [
        base,
        base + Vector3(0, -0.2 * l, 0.5 * l),
        base + Vector3(0, -0.35 * l, l),
      ],
      [s.jawRadius, s.jawRadius * 0.85, s.jawRadius * 0.55],
      Vector3(0, 1, 0),
      6,
      SpiderTex.jaw,
      pointed: false,
    );
  }
  if (hairCount > 0) {
    for (var i = 0; i < 10; i++) {
      final sv = -0.6 + 1.2 * (i ~/ 2) / 4;
      final a = (i.isEven ? 1 : -1) * (0.9 + 0.25 * (i % 3));
      final p = s.carapace.point(sv, a) + body;
      spikeAt(
        front,
        p,
        s.carapace.normal(sv, a),
        Vector3(0, 0, -1),
        hairLen * u,
        0.018 * u,
        SpiderTex.spike,
      );
    }
  }
  piece('front', 'body', front);

  // The abdomen, its waist and spinnerets, hair.
  final abAt = rig.bind['abdomen']!;
  final back = Mesher(abAt);
  final ab = s.abdomen;
  final tiny = s.abdomenKind == 'tiny';
  loftSection(
    back,
    ab,
    abAt,
    tiny ? const [-0.7, 0, 0.7] : const [-0.86, -0.58, -0.22, 0.2, 0.56, 0.86],
    tiny ? 6 : 10,
    SpiderTex.abdomen,
  );
  if (s.waist == 'long') {
    tubeAlong(
      back,
      [
        abAt + Vector3(0, 0, 0.02 * u),
        ab.point(0.92, 0) + abAt - Vector3(0, ab.height * 0.45, 0),
      ],
      [0.05 * u, 0.06 * u],
      Vector3(0, 1, 0),
      5,
      SpiderTex.under,
      pointed: false,
    );
  }
  final tail = ab.point(-0.97, math.pi * 0.7) + abAt;
  final tailOut = (ab.point(-1, 0) - ab.point(-0.8, 0)).normalized();
  for (final side in const [-1.0, 0.0, 1.0]) {
    final at = tail + Vector3(side * 0.03 * u, -0.01 * u * side.abs(), 0);
    tubeAlong(
      back,
      [
        at - tailOut * (0.02 * u),
        at + tailOut * (0.06 * u) + Vector3(side * 0.02 * u, -0.02 * u, 0),
      ],
      [0.025 * u * math.max(0.4, ab.width / u), 0.006 * u],
      Vector3(0, 1, 0),
      4,
      SpiderTex.under,
    );
  }
  if (hairCount > 0 && !tiny) {
    for (var i = 0; i < 14; i++) {
      final sv = -0.7 + 1.4 * (i ~/ 2) / 6;
      final a = (i.isEven ? 1 : -1) * (0.35 + 0.55 * ((i ~/ 2) % 3) / 2);
      final p = ab.point(sv, a) + abAt;
      spikeAt(
        back,
        p,
        ab.normal(sv, a),
        Vector3(0, 0, -1),
        hairLen * u,
        0.02 * u,
        SpiderTex.spike,
      );
    }
  }
  piece('abdomen', 'abdomen', back);

  // The fan, folded over the abdomen's back.
  if (s.fan) {
    final hinge = rig.bind['fan']!;
    final topMid = ab.point(0, 0) + abAt + Vector3(0, 0.035 * u, 0);
    final dir = (topMid - hinge)..x = 0;
    dir.normalize();
    final fm = Mesher(hinge);
    final rad = s.fanRadius;
    final th = 0.012 * u;
    final up = Vector3(0, 1, 0) - dir * dir.y;
    up.normalize();
    const segs = 8;
    List<Vector3> arc(double lift) => [
      for (var i = 0; i <= segs; i++)
        hinge +
            up * lift +
            dir * (rad * math.cos(-1.35 + 2.7 * i / segs)) +
            Vector3(rad * 0.95 * math.sin(-1.35 + 2.7 * i / segs), 0, 0),
    ];
    final top = arc(th), under = arc(-th);
    final ct = hinge + up * th, cu = hinge - up * th;
    final inside = hinge + dir * (rad * 0.4);
    final tt = SpiderTex.fanTop, tu = SpiderTex.fanUnder;
    for (var i = 0; i < segs; i++) {
      (double, double) fuv(int i) => tt.at(
        0.5 + 0.5 * math.sin(-1.35 + 2.7 * i / segs),
        math.cos(-1.35 + 2.7 * i / segs).abs(),
      );
      fm.face(
        [ct, top[i], top[i + 1]],
        [tt.at(0.5, 0), fuv(i), fuv(i + 1)],
        inside: inside - up * th * 2,
        sort: up * (0.03 * u),
      );
      fm.face(
        [cu, under[i + 1], under[i]],
        [tu.at(0.5, 0), tu.at(0.2, 0.9), tu.at(0.8, 0.9)],
        inside: inside + up * th * 2,
      );
      fm.face(
        [top[i], under[i], under[i + 1], top[i + 1]],
        [tu.at(0, 0), tu.at(0, 1), tu.at(1, 1), tu.at(1, 0)],
        inside: inside,
      );
    }
    piece('fan', 'fan', fm);
  }

  // Jaws.
  if (s.jawKind != 'beak') {
    final shape = s.jawShape;
    for (final side in const [1, -1]) {
      final name = side > 0 ? 'jawL' : 'jawR';
      final at = rig.bind[name]!;
      final jm = Mesher(at);
      final l = s.jawLength;
      final path = [
        for (final (x, y, z, _) in shape)
          at + Vector3(side * x * l, y * l, z * l),
      ];
      tubeAlong(
        jm,
        path,
        [for (final p in shape) p.$4 * s.jawRadius],
        Vector3(0, 0, 1),
        6,
        SpiderTex.jaw,
      );
      if (s.jawKind == 'crushers') {
        for (final f in const [0.45, 0.7]) {
          final p = path[1] + (path[2] - path[1]) * f;
          spikeAt(
            jm,
            p + Vector3(-side * s.jawRadius * 0.6, 0, 0),
            Vector3(-side * 1.0, -0.3, 0),
            Vector3(0, 0, 1),
            0.06 * u,
            0.015 * u,
            SpiderTex.spike,
          );
        }
      }
      piece(name, name, jm);
    }
  }

  // Feelers.
  if (s.palpLeft != null) {
    for (final side in const [1, -1]) {
      final sx = side > 0 ? 'L' : 'R';
      final a = rig.bind['palp$sx']!, b = rig.bind['palpTip$sx']!;
      final pm = Mesher(a);
      final r = s.palpRadius;
      tubeAlong(
        pm,
        [a, (a + b) / 2, b],
        [r, r * 0.95, r * 0.9],
        Vector3(0, 1, 0),
        5,
        SpiderTex.palp,
        pointed: false,
      );
      piece('palp$sx', 'palp$sx', pm, clear: s.clearLegs);
      final tm = Mesher(b);
      final dir =
          (rig.palpDir(side) +
                  Vector3(0, s.palpKind == 'long' ? -0.5 : -0.2, 0.2))
              .normalized();
      final end = b + dir * s.palpTipLength;
      knuckleAt(tm, b, dir, r * 1.05, SpiderTex.palp);
      if (s.palpKind == 'clubs') {
        tubeAlong(
          tm,
          [b, end],
          [r * 0.9, r * 1.2],
          Vector3(0, 1, 0),
          5,
          SpiderTex.palp,
          pointed: false,
        );
        knuckleAt(tm, end + dir * (r * 0.9), dir, r * 2.3, SpiderTex.palp);
      } else {
        tubeAlong(
          tm,
          [b, (b + end) / 2, end],
          [r * 0.85, r * 0.7, r * 0.2],
          Vector3(0, 1, 0),
          5,
          SpiderTex.palp,
        );
      }
      piece('palpTip$sx', 'palpTip$sx', tm, clear: s.clearLegs);
    }
  }

  // Legs.
  final k = switch (s.legType) {
    'stilts' => 4,
    'furry' || 'stout' || 'paddle' => 6,
    _ => 5,
  };
  final spiny = s.legType == 'spiny' ? 4 : 0;
  for (final l in s.legs) {
    final p = [
      for (final q in rig.legPoints(l, rig.restAngles[l.suffix]!)) q + body,
    ];
    final up = Vector3(0, 1, 0);
    final r = l.radius;
    final knob = s.legType == 'knobbed' ? 2.3 : 1.12;
    final outward = Vector3(l.side.toDouble(), 0, 0);
    void hair(
      Mesher m,
      Vector3 a,
      Vector3 b,
      double r0,
      double r1,
      int n,
      double len,
    ) {
      final d = (b - a).normalized();
      final side = d.cross(up)..normalize();
      for (var i = 0; i < n; i++) {
        final f = (i + 0.5) / n;
        final rr = r0 + (r1 - r0) * f;
        final ang = (i.isEven ? 0.7 : -0.7) + (i % 3) * 0.6;
        final out = up * math.cos(ang) + side * math.sin(ang);
        spikeAt(
          m,
          a + (b - a) * f + out * (rr * 0.8),
          out,
          d,
          len,
          rr * 0.35,
          SpiderTex.spike,
        );
      }
    }

    // Thigh (with its hip knuckle).
    final tm = Mesher(p[0]);
    knuckleAt(
      tm,
      p[0],
      p[1] - p[0],
      r * 1.15,
      SpiderTex.thigh,
      sort: outward * (r * 1.2),
    );
    final bulge = s.legType == 'furry' ? 1.12 : 0.95;
    tubeAlong(
      tm,
      [p[0], (p[0] + p[1]) / 2, p[1]],
      [r, r * bulge, r * 0.85],
      up,
      k,
      SpiderTex.thigh,
      pointed: false,
    );
    hair(
      tm,
      p[0],
      p[1],
      r,
      r * 0.85,
      hairCount + spiny,
      (hairLen + 0.02 * spiny) * u * math.max(0.6, r / (0.04 * u)),
    );
    piece('thigh${l.suffix}', 'thigh${l.suffix}', tm, clear: s.clearLegs);

    // Shin.
    final sm = Mesher(p[1]);
    knuckleAt(sm, p[1], p[2] - p[1], r * 0.85 * knob, SpiderTex.thigh);
    tubeAlong(
      sm,
      [p[1], (p[1] + p[2]) / 2, p[2]],
      [r * 0.82, r * 0.74, r * 0.65],
      up,
      k,
      SpiderTex.shin,
      pointed: false,
    );
    hair(
      sm,
      p[1],
      p[2],
      r * 0.82,
      r * 0.65,
      hairCount + spiny,
      (hairLen + 0.02 * spiny) * u * math.max(0.6, r / (0.04 * u)),
    );
    piece('shin${l.suffix}', 'shin${l.suffix}', sm, clear: s.clearLegs);

    // Foot.
    final fm = Mesher(p[2]);
    knuckleAt(
      fm,
      p[2],
      p[3] - p[2],
      r * 0.66 * (knob > 1.5 ? 2.0 : 1.1),
      SpiderTex.shin,
    );
    final along = p[3] - p[2];
    switch (s.legType) {
      case 'hooked':
        final l2 = along.length;
        tubeAlong(
          fm,
          [
            p[2],
            p[2] + along * 0.5 + up * (l2 * 0.2),
            p[2] + along * 0.85 + up * (l2 * 0.16),
            p[3],
          ],
          [r * 0.6, r * 0.45, r * 0.3, r * 0.06],
          up,
          k,
          SpiderTex.foot,
        );
      case 'paddle':
        final hd = Vector3(along.x, 0, along.z)..normalize();
        tubeAlong(
          fm,
          [p[2], p[2] + along * 0.45, p[3] + hd * (r * 0.5)],
          [r * 0.6, r * 1.0, r * 0.55],
          up,
          k,
          SpiderTex.foot,
          pointed: false,
          flatUp: 0.35,
          flatSide: 2.2,
        );
      case 'furry' || 'stout':
        tubeAlong(
          fm,
          [p[2], p[2] + along * 0.5, p[3]],
          [r * 0.62, r * 0.55, r * 0.38],
          up,
          k,
          SpiderTex.foot,
          pointed: false,
        );
      default:
        tubeAlong(
          fm,
          [p[2], p[2] + along * 0.55, p[3]],
          [r * 0.6, r * 0.42, r * 0.06],
          up,
          k,
          SpiderTex.foot,
        );
    }
    if (s.hair == 'shaggy') {
      hair(
        fm,
        p[2],
        p[2] + along * 0.7,
        r * 0.6,
        r * 0.4,
        2,
        hairLen * u * 0.8,
      );
    }
    piece('foot${l.suffix}', 'foot${l.suffix}', fm, clear: s.clearLegs);
  }

  // Moves, baked.
  final low = _lowPoints(pieces);
  final clips = <MonsterClip>[
    for (final mv in spiderMoves) _bake(rig, mv, low),
  ];

  // Attach points.
  final mouthAt = Vector3(
    0,
    s.jawLeft.y - s.jawLength * 0.5,
    s.jawLeft.z + 0.05 * u,
  );
  final attach = [
    MonsterAttach('mouth', 'body', mouthAt),
    MonsterAttach('core', 'body', Vector3(0, 0, -0.1 * u)),
    MonsterAttach(
      'head_top',
      'body',
      s.carapace.point(0.2, 0) + Vector3(0, 0.25 * u, 0),
    ),
    MonsterAttach('spinnerets', 'abdomen', s.abdomen.point(-1, 0)),
    // The front legs' tips (its first pair that is not feelers): where a
    // leg strike lands.
    for (final l in s.legs)
      if (l.pair == (s.legs.first.feeler ? 1 : 0))
        MonsterAttach(
          'leg_${l.side > 0 ? 'L' : 'R'}',
          'foot${l.suffix}',
          rig.restFoot[l.suffix]! - rig.bind['foot${l.suffix}']!,
        ),
  ];

  final scale = look.textureScale;
  final page = paintSpiderPage(s, scale);
  final model = MonsterModel(
    design: s.design,
    look: look,
    joints: [
      for (final j in rig.joints) MonsterJoint(j, rig.parent[j], rig.bind[j]!),
    ],
    pieces: pieces,
    page: page,
    pageSize: (spiderPageTexels * scale).round(),
    clips: clips,
    attach: attach,
    facts: {},
  );
  final (lo, hi) = model.bounds;
  final span = math.max(hi.x - lo.x, hi.z - lo.z);
  model.facts.addAll({
    'rig': 'spider',
    'legs': s.legs.length,
    'height': hi.y,
    'legSpan': span,
    'bodyLength': s.carapace.length + s.waistLength + s.abdomen.length,
    'sizeClass': span < 0.4
        ? 'tiny'
        : span < 1.0
        ? 'small'
        : span < 2.2
        ? 'medium'
        : span < 4.5
        ? 'large'
        : 'huge',
    'clearLegs': s.clearLegs,
  });
  return model;
}

/// Each joint's points that can touch the ground: its pieces' corners
/// (joint space).
Map<String, List<Vector3>> _lowPoints(List<MonsterPiece> pieces) {
  final out = <String, List<Vector3>>{};
  for (final p in pieces) {
    final pos = p.mesh.positions;
    final list = out.putIfAbsent(p.joint, () => []);
    final seen = <(int, int, int)>{};
    for (var i = 0; i + 2 < pos.length; i += 3) {
      final key = (
        (pos[i] * 1e4).round(),
        (pos[i + 1] * 1e4).round(),
        (pos[i + 2] * 1e4).round(),
      );
      if (seen.add(key)) list.add(Vector3(pos[i], pos[i + 1], pos[i + 2]));
    }
  }
  return out;
}

/// [p] lifted so nothing of the spider goes through the ground (a move's
/// lunge, a low stance's rear-up): the body rises, planted feet stay put.
SpiderPose _aboveGround(
  SpiderRig rig,
  SpiderPose p,
  Map<String, List<Vector3>> low,
) {
  for (var k = 0; k < 3; k++) {
    final world = rig.world(p);
    var lo = double.infinity;
    low.forEach((j, points) {
      final w = world[j]!;
      for (final v in points) {
        lo = math.min(lo, w.transformed3(v).y);
      }
    });
    if (lo >= -0.002 * rig.spec.u) break;
    p.offset.y -= lo;
  }
  return p;
}

MonsterClip _bake(
  SpiderRig rig,
  SpiderMove mv,
  Map<String, List<Vector3>> low,
) {
  final n = (mv.duration * monsterClipFps).ceil();
  final times = Float32List(n + 1);
  final rot = <String, Float32List>{
    for (final j in rig.joints) j: Float32List((n + 1) * 4),
  };
  final place = Float32List((n + 1) * 3);
  final prev = <String, Quaternion>{};
  for (var i = 0; i <= n; i++) {
    final t = math.min(mv.duration, i / monsterClipFps);
    times[i] = t;
    // (A loop's last key is its first.)
    final told = mv.pose(rig, mv.loop && i == n ? 0 : t);
    if (mv.id == 'ko') {
      // (Over on its back, it comes down onto the ground itself.)
      final world = rig.world(told);
      var gap = double.infinity;
      low.forEach((j, points) {
        for (final v in points) {
          gap = math.min(gap, world[j]!.transformed3(v).y);
        }
      });
      final k = (t / mv.duration * 2 - 0.5).clamp(0.0, 1.0);
      if (gap > 0) told.offset.y -= gap * k * k * (3 - 2 * k);
    }
    final pose = _aboveGround(rig, told, low);
    final (at, turns) = rig.local(pose);
    place[i * 3] = at.x;
    place[i * 3 + 1] = at.y;
    place[i * 3 + 2] = at.z;
    for (final j in rig.joints) {
      final q = turns[j] ?? Quaternion.identity();
      final p = prev[j];
      if (p != null && p.x * q.x + p.y * q.y + p.z * q.z + p.w * q.w < 0) {
        q.setValues(-q.x, -q.y, -q.z, -q.w);
      }
      prev[j] = q;
      final o = rot[j]!;
      o[i * 4] = q.x;
      o[i * 4 + 1] = q.y;
      o[i * 4 + 2] = q.z;
      o[i * 4 + 3] = q.w;
    }
  }
  final (speed, offset) = spiderRoot(rig.spec, mv.id);
  return MonsterClip(
    id: mv.id,
    label: mv.label,
    duration: mv.duration,
    loop: mv.loop,
    group: mv.group,
    times: times,
    rotations: rot,
    rootPlace: place,
    events: mv.events,
    rootSpeed: speed,
    rootOffset: offset,
  );
}
