/// Battle damage: the car's outer parts (bumpers, bonnet, boot, doors,
/// wings, windows, lamps) each in four stages, good, beat up, damaged and
/// wrecked, set one by one (`CarDesign.damage`). Every stage of every part
/// is made from the undamaged car's own pieces, on every body and with
/// whatever kit it wears: the pieces cut finer where they bend, dented,
/// creased, crumpled, a bumper hanging off, a bonnet buckled up; glass
/// cracked or gone but for teeth in its frame; lamps cracked, then dark.
/// Scrapes and bare metal are painted on each stage's own page
/// (damage_paint.dart). The .glb carries every stage of every part, each
/// switched on its own (EXPORTS.md, Cars: Damage). Pure: no Flutter.
library;

import 'dart:math' as math;

import 'package:engine3d/engine3d.dart' show Mesh, Vector3;

import '../bodies/bodies.dart';
import '../design.dart';
import '../model.dart';
import '../paint/page.dart' show Atlas, pageTexels;
import '../parts/kit.dart' show KitSpec;
import 'damage_shape.dart';

/// How damaged a part is.
enum DamageStage {
  good('Good'),
  beatUp('Beat up'),
  damaged('Damaged'),
  wrecked('Wrecked');

  const DamageStage(this.label);
  final String label;

  /// The stage called [name] (good if none is).
  static DamageStage of(String? name) =>
      values.firstWhere((s) => s.name == name, orElse: () => good);
}

/// What a part is, for how it takes damage.
enum DamageKind {
  bumperFront,
  bumperRear,
  bonnet,
  boot,
  door,
  wingFront,
  wingRear,
  glass,
  headlight,
  taillight,
}

/// A part that takes damage: its id (the .glb's and the design's), its
/// name, what it is and the creator's camera view for it.
class DamagePart {
  const DamagePart(this.id, this.label, this.kind, this.view);
  final String id, label;
  final DamageKind kind;
  final String view;

  /// The part with the id [id] (null: no such part on any body).
  static DamagePart? of(String id) {
    final p = id.split('.');
    String side(String s) => s == 'right' ? 'right' : 'left';
    String sideView(String s) => s == 'right' ? 'side' : 'sideLeft';
    switch (p.first) {
      case 'bumper' when p.length == 2:
        return p[1] == 'front'
            ? DamagePart(id, 'Front bumper', DamageKind.bumperFront, 'front')
            : DamagePart(id, 'Rear bumper', DamageKind.bumperRear, 'back');
      case 'bonnet' when p.length == 1:
        return DamagePart(
          id,
          'Bonnet or front panel',
          DamageKind.bonnet,
          'full',
        );
      case 'boot' when p.length == 1:
        return DamagePart(
          id,
          'Boot, hatch or tailgate',
          DamageKind.boot,
          'back',
        );
      case 'door':
        final s = p.last;
        final where = p.length == 3 ? '${_cap(p[1])} ${side(s)}' : _cap(s);
        return DamagePart(id, '$where door', DamageKind.door, sideView(s));
      case 'wing' when p.length == 3:
        final front = p[1] == 'front';
        return DamagePart(
          id,
          '${_cap(p[1])} ${side(p[2])} wing',
          front ? DamageKind.wingFront : DamageKind.wingRear,
          sideView(p[2]),
        );
      case 'windscreen':
        return DamagePart(id, 'Windscreen', DamageKind.glass, 'front');
      case 'window':
        if (p.length == 2 && p[1] == 'rear') {
          return DamagePart(id, 'Rear window', DamageKind.glass, 'back');
        }
        if (p.length >= 3 && p[1] == 'door') {
          final s = p.last;
          final where = p.length == 4 ? '${_cap(p[2])} ${side(s)}' : _cap(s);
          return DamagePart(
            id,
            '$where door window',
            DamageKind.glass,
            sideView(s),
          );
        }
        if (p.length == 3 && p[1] == 'quarter') {
          return DamagePart(
            id,
            '${_cap(p[2])} side window',
            DamageKind.glass,
            sideView(p[2]),
          );
        }
      case 'headlight' when p.length == 2:
        return DamagePart(
          id,
          '${_cap(p[1])} headlight',
          DamageKind.headlight,
          'front',
        );
      case 'taillight' when p.length == 2:
        return DamagePart(
          id,
          '${_cap(p[1])} tail light',
          DamageKind.taillight,
          'back',
        );
    }
    return null;
  }
}

String _cap(String s) => s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);

/// The order the parts are listed in (the creator's rows, the file's
/// list).
int _rank(String id) {
  const order = [
    'bumper.front',
    'bonnet',
    'wing.front',
    'door',
    'wing.rear',
    'boot',
    'bumper.rear',
    'windscreen',
    'window.door',
    'window.quarter',
    'window.rear',
    'headlight',
    'taillight',
  ];
  for (final (i, o) in order.indexed) {
    if (id == o || id.startsWith('$o.')) return i;
  }
  return order.length;
}

int _byRank(String a, String b) {
  final r = _rank(a).compareTo(_rank(b));
  if (r != 0) return r;
  // (Front before rear, right before left.)
  int k(String s) =>
      (s.contains('.rear.') ? 2 : 0) + (s.endsWith('.left') ? 1 : 0);
  final s = k(a).compareTo(k(b));
  return s != 0 ? s : a.compareTo(b);
}

/// The bodies whose cab sits over the front wheels (no bonnet).
const _cabOvers = {'keiTruck', 'keiVan'};

/// The damage part [p] belongs to on the body [body] (null: none: the
/// roof, the sills, the floor, the wheels, the cabin...).
String? damagePartOf(CarPiece p, String body) {
  if (p.wheel || p.cabin || p.engine || p.bay || p.ground || p.picture) {
    return null;
  }
  // (A part drawn from a picture of its own, a painted art panel on a
  // door: it stays as it is on the damaged panel under it; the damage
  // pages hold only the body's own paint.)
  if (p.room != null) return null;
  final n = p.name;
  for (final s in const ['right', 'left']) {
    if (n == 'light.head.$s' ||
        n.startsWith('light.head.$s.') ||
        n == 'lens.head.$s' ||
        n == 'lamp.head.$s' ||
        n == 'cover.head.$s' ||
        n == 'brow.$s' ||
        n == 'pod.$s' ||
        n == 'lid.head.$s' ||
        n == 'lid.head.$s.under' ||
        n == 'grille.vent.$s' ||
        n == 'eyelid.$s') {
      return 'headlight.$s';
    }
    if (n == 'light.tail.$s' ||
        n.startsWith('light.tail.$s.') ||
        n == 'lens.tail.$s' ||
        n == 'lamp.tail.$s') {
      return 'taillight.$s';
    }
  }
  if (n == 'glass.windscreen' || n == 'sticker.banner') return 'windscreen';
  if (n == 'glass.hatch' || n == 'glass.back' || n == 'sticker.rear') {
    return 'window.rear';
  }
  if (n.startsWith('glass.door.')) {
    return 'window.door.${n.substring('glass.door.'.length)}';
  }
  if (n.startsWith('glass.quarter.')) {
    final s = n.split('.')[2];
    return 'window.quarter.$s';
  }
  if (n.startsWith('sticker.window.')) {
    final mover = p.mover;
    return mover != null && mover.startsWith('door.')
        ? 'window.$mover'
        : 'window.quarter.${n.split('.').last}';
  }
  final mover = p.mover;
  if (mover != null && mover.startsWith('door.')) return mover;
  if (mover == 'bonnet') return 'bonnet';
  // (A cab-over has no bonnet: its nose panel, with the grille on it, is
  // the panel a front hit dents.)
  if ((n == 'panel.front' || n == 'grille' || n.startsWith('grille.')) &&
      _cabOvers.contains(body)) {
    return 'bonnet';
  }
  if (mover == 'hatch' || (mover == 'engineCover' && body != 'keiTruck')) {
    return 'boot';
  }
  if (n == 'hatch' || n == 'tailgate' || n == 'bootLid' || n == 'deck') {
    return 'boot';
  }
  // (Louvres over a cab's back window, not on a lid: no panel's.)
  if (n == 'louvres' && mover == null) return null;
  if (n.startsWith('rearWing') || n == 'louvres') {
    return mover == null && body == 'keiTruck' ? null : 'boot';
  }
  // (Vents in a cab-over's nose panel: with it.)
  if (n == 'bonnet.addon' && _cabOvers.contains(body)) return 'bonnet';
  const front = {
    'bullbar',
    'pushbar',
    'splitter',
    'splitter.rods',
    'lip.front',
    'winch',
    'hook',
    'pods',
    'light.pods',
    'fog.right',
    'fog.left',
    'light.fog.right',
    'light.fog.left',
    'plate.front',
    'lamp.corner.right',
    'lamp.corner.left',
    'light.corner.right',
    'light.corner.left',
  };
  if (n == 'bumper.front' ||
      n.startsWith('bumper.front.') ||
      front.contains(n)) {
    return 'bumper.front';
  }
  if (n == 'bumper.rear' ||
      n.startsWith('bumper.rear.') ||
      n == 'diffuser' ||
      n == 'hitch' ||
      n == 'plate.rear') {
    return 'bumper.rear';
  }
  for (final s in const ['right', 'left']) {
    if (n == 'wing.$s' ||
        n == 'flare.front.$s' ||
        n == 'blank.front.$s' ||
        n == 'apron.$s') {
      return 'wing.front.$s';
    }
    if (n == 'quarter.$s' || n == 'flare.rear.$s' || n == 'bed.$s') {
      return 'wing.rear.$s';
    }
  }
  return null;
}

/// [pieces] by the damage part each belongs to, the parts in order.
Map<String, List<CarPiece>> damageGroups(List<CarPiece> pieces, String body) {
  final out = <String, List<CarPiece>>{};
  for (final p in pieces) {
    if (damagePartOf(p, body) case final id?) (out[id] ??= []).add(p);
  }
  final ids = out.keys.toList()..sort(_byRank);
  return {for (final id in ids) id: out[id]!};
}

final _partsOf = <String, List<DamagePart>>{};

/// The parts of the body [body] that take damage, in order (the same
/// whatever kit it wears: kit parts join the part they stand on).
List<DamagePart> damagePartsOf(String body) => _partsOf[body] ??= () {
  final modelled = modelledBodies[body];
  if (modelled == null) return const <DamagePart>[];
  final (pieces, _) = modelled.build(Drive.rhd, KitSpec.of(const CarDesign()));
  final ids = {
    ...damageGroups(pieces, body).keys,
    // (The lamps are the kit's: every body has them.)
    'headlight.right',
    'headlight.left',
    'taillight.right',
    'taillight.left',
  }.toList()..sort(_byRank);
  return [for (final id in ids) DamagePart.of(id)!];
}();

/// [d]'s damage made right for its body: parts it has, stages that exist,
/// a part in good condition left out.
Map<String, String> repairDamage(CarDesign d, String body) {
  final ids = {for (final p in damagePartsOf(body)) p.id};
  return {
    for (final e in d.damage.entries)
      if (ids.contains(e.key) &&
          DamageStage.of(e.value) != DamageStage.good &&
          DamageStage.of(e.value).name == e.value)
        e.key: e.value,
  };
}

/// What is wrong with [d]'s damage in words (empty: nothing).
List<String> damageProblems(CarDesign d, String body) {
  final ids = {for (final p in damagePartsOf(body)) p.id};
  return [
    for (final e in d.damage.entries)
      if (!ids.contains(e.key))
        'The ${carBody(body)?.label ?? body} has no part "${e.key}" to damage'
      else if (DamageStage.values.every((s) => s.name != e.value))
        'No damage stage "${e.value}"',
  ];
}

/// [d] with every part of its body at [stage].
CarDesign damageAll(CarDesign d, DamageStage stage) => d.copyWith(
  damage: stage == DamageStage.good
      ? const {}
      : {for (final p in damagePartsOf(d.body)) p.id: stage.name},
);

/// [d] with its part [part] at [stage].
CarDesign damagePart(CarDesign d, String part, DamageStage stage) => d.copyWith(
  damage: {
    for (final e in d.damage.entries)
      if (e.key != part) e.key: e.value,
    if (stage != DamageStage.good) part: stage.name,
  },
);

/// The stage [d] gives [part].
DamageStage damageOf(CarDesign d, String part) =>
    DamageStage.of(d.damage[part]);

/// What every part's damage is made from: the car's undamaged pieces and
/// its body.
class DamageSource {
  DamageSource(this.pieces, this.body, {List<CarPiece>? wheels})
    : wheels =
          wheels ??
          [
            for (final p in pieces)
              if (p.wheel) p,
          ];
  final List<CarPiece> pieces;
  final String body;

  /// The wheels the damage keeps clear of: the car's with good tyres
  /// (whatever its tyres' states: every stage of every part is the same
  /// on a flat or a bare rim, and still clears a good tyre).
  final List<CarPiece> wheels;

  late final groups = damageGroups(pieces, body);

  /// What a part's moves keep clear of: glass and lamps not of it, and
  /// the wheels.
  List<Keep> keepsFor(String part) => [
    for (final p in wheels)
      if (p.mesh.vertexCount > 0) _box(p, 0.07),
    for (final p in pieces)
      if (p.mesh.vertexCount > 0 &&
          !p.wheel &&
          (p.glass || p.lamp != null || p.name.startsWith('lens.')) &&
          damagePartOf(p, body) != part &&
          !p.cabin)
        _box(p, 0.05),
  ];

  final _plans = <(String, int), DamagePlan>{};

  /// [part]'s plan at [stage] (1..3).
  DamagePlan plan(String part, int stage) =>
      _plans[(part, stage)] ??= DamagePlan._(this, part, stage);

  /// [part]'s pieces at [stage] (0: its own pieces).
  List<CarPiece> stagePieces(String part, int stage) {
    final group = groups[part] ?? const <CarPiece>[];
    if (stage == 0) return group;
    return plan(part, stage).pieces(group);
  }
}

Keep _box(CarPiece p, double reach) {
  final b = p.mesh.bounds;
  return Keep(
    Vector3(b[0], b[1], b[2]) + p.position,
    Vector3(b[3], b[4], b[5]) + p.position,
    reach,
  );
}

/// One blow a part took: a dent at [centre] (car space), its [radius],
/// [depth] and the way it pushes ([dir]); paint scraped and, from
/// damaged on, bare metal round it.
class DamageHit {
  DamageHit(this.centre, this.radius, this.depth, this.dir, {Vector3? stretch})
    : dent = Dent(centre, radius, depth, dir, stretch: stretch);
  final Vector3 centre, dir;
  final double radius, depth;
  final Dent dent;
}

/// How a part is damaged at a stage: its blows, where it is crumpled,
/// and a move of the whole (a bumper hanging off, a bonnet buckled).
class DamagePlan {
  DamagePlan._(this.source, this.part, this.stage)
    : kind = DamagePart.of(part)!.kind,
      _r = DamageRng(damageHash('${source.body}/$part') ^ 0x5bd1e995) {
    _make();
  }

  final DamageSource source;
  final String part;
  final int stage;
  final DamageKind kind;
  final DamageRng _r;

  /// The blows (also where the paint is scraped).
  final hits = <DamageHit>[];

  /// Crumpled round these points (car space), [crumple] metres at most
  /// within [crumpleReach].
  final crumpleAt = <Vector3>[];
  double crumple = 0, crumpleReach = 0.4;

  /// Moves that bend the part as a whole before the dents (a buckle, a
  /// corner pushed in): smooth, kept clear of the [keeps] as the dents
  /// are.
  final _shapes = <Vector3 Function(Vector3)>[];

  /// The whole part moved after (a bumper hanging off): rigid, not kept
  /// clear of anything.
  Vector3 Function(Vector3)? _whole;

  late final List<Keep> _keeps = source.keepsFor(part);

  // ---- the part's shape as built.
  late final List<CarPiece> _group = source.groups[part] ?? const [];
  late final _verts = <(Vector3, Vector3)>[
    for (final p in _group)
      if (!p.glass)
        for (var i = 0; i < p.mesh.vertexCount; i++)
          (
            Vector3(
              p.mesh.positions[i * 3],
              p.mesh.positions[i * 3 + 1],
              p.mesh.positions[i * 3 + 2],
            )..add(p.position),
            Vector3(
              p.mesh.normals[i * 3],
              p.mesh.normals[i * 3 + 1],
              p.mesh.normals[i * 3 + 2],
            ),
          ),
  ];
  late final Vector3 lo = () {
    final v = Vector3.all(double.infinity);
    for (final (p, _) in _verts) {
      v.setValues(math.min(v.x, p.x), math.min(v.y, p.y), math.min(v.z, p.z));
    }
    return _verts.isEmpty ? Vector3.zero() : v;
  }();
  late final Vector3 hi = () {
    final v = Vector3.all(-double.infinity);
    for (final (p, _) in _verts) {
      v.setValues(math.max(v.x, p.x), math.max(v.y, p.y), math.max(v.z, p.z));
    }
    return _verts.isEmpty ? Vector3.zero() : v;
  }();

  /// The point of the part's outside nearest [target].
  Vector3 _on(Vector3 target, Vector3 facing) {
    Vector3? best;
    var bd = double.infinity;
    for (final (p, n) in _verts) {
      if (n.dot(facing) < 0.3) continue;
      final d = (p - target).length2;
      if (d < bd) {
        bd = d;
        best = p;
      }
    }
    return (best ?? target).clone();
  }

  double _side() {
    if (part.endsWith('.right')) return 1;
    if (part.endsWith('.left')) return -1;
    return _r.sign();
  }

  /// How much each stage asks: beat up, damaged, wrecked.
  double get _k => const [0.0, 1.0, 2.0, 3.0][stage];

  void _make() {
    if (_verts.isEmpty) return;
    final s = _side();
    final size = hi - lo;
    final mid = (lo + hi) * 0.5;
    // (A face standing across the car: taller than long. Not by the way
    // its faces look: a panel's skin and its underside cancel out.)
    final standing = size.y > size.x;
    switch (kind) {
      case DamageKind.bumperFront || DamageKind.bumperRear:
        _bumper(s, size, mid, kind == DamageKind.bumperFront ? 1 : -1);
      case DamageKind.bonnet:
        if (standing) {
          // (A cab-over's nose: a standing face, as a hatch.)
          _hatch(s, size, mid, f: 1);
        } else {
          _lid(s, size, mid, bonnet: true);
        }
      case DamageKind.boot:
        if (standing) {
          _hatch(s, size, mid, f: -1);
        } else {
          _lid(s, size, mid, bonnet: false);
        }
      case DamageKind.door:
        _door(size, mid);
      case DamageKind.wingFront || DamageKind.wingRear:
        _wing(s, size, mid, kind == DamageKind.wingFront ? 1 : -1);
      case DamageKind.glass || DamageKind.headlight || DamageKind.taillight:
        break;
    }
  }

  void _bumper(double s, Vector3 size, Vector3 mid, double f) {
    final face = Vector3(f, 0, 0);
    final endX = f > 0 ? hi.x : lo.x;
    final c1 = _on(Vector3(endX, mid.y, s * size.z * 0.33), face);
    final c2 = _on(Vector3(endX, mid.y, -s * size.z * 0.12), face);
    final inward = Vector3(-f, 0, 0);
    hits.add(
      DamageHit(
        c1,
        0.2 + 0.05 * _k,
        <double>[0, 0.03, 0.07, 0.12][stage],
        inward,
      ),
    );
    if (stage >= 2) {
      hits.add(DamageHit(c2, 0.18, <double>[0, 0, 0.04, 0.075][stage], inward));
    }
    if (stage >= 3) {
      crumpleAt.add(c1);
      crumple = 0.04;
      crumpleReach = 0.45;
      // The struck corner shoved back.
      _shapes.add((p) {
        final t = ((p.z * s) / (size.z / 2)).clamp(0.0, 1.0);
        return Vector3(-f * 0.06 * t * t, 0, 0);
      });
    }
    if (stage >= 2) {
      // Hanging off: the struck end dropped, turned about the other end's
      // top, kept clear of the ground.
      final pivot = Vector3(mid.x, hi.y, -s * size.z / 2);
      var angle = stage == 2 ? 0.085 : 0.2;
      for (var i = 0; i < 12; i++) {
        final low = _lowest(_hang(pivot, s * angle), 0);
        if (low >= 0.02) break;
        angle *= 0.8;
      }
      final turn = _hang(pivot, s * angle);
      // (Wrecked: swung out at the loose end too.)
      final swing = stage >= 3 ? 0.06 : 0.0;
      _whole = (p) {
        final q = turn(p);
        final t = ((p.z * s) / (size.z / 2) + 1) / 2;
        return q + Vector3(f * swing * t.clamp(0.0, 1.0), 0, 0);
      };
    }
  }

  /// Turned by [a] about the car's length through [pivot].
  Vector3 Function(Vector3) _hang(Vector3 pivot, double a) {
    final c = math.cos(a), sn = math.sin(a);
    return (p) {
      final y = p.y - pivot.y, z = p.z - pivot.z;
      return Vector3(p.x, pivot.y + y * c - z * sn, pivot.z + y * sn + z * c);
    };
  }

  /// The lowest the part's points go under [move] (with dents of [extra]
  /// more below).
  double _lowest(Vector3 Function(Vector3) move, double extra) {
    var low = double.infinity;
    for (final (p, _) in _verts) {
      low = math.min(low, move(p).y - extra);
    }
    return low;
  }

  void _lid(double s, Vector3 size, Vector3 mid, {required bool bonnet}) {
    final up = Vector3(0, 1, 0);
    // (A bonnet's hinge is at its back, a boot lid's struck end at the
    // back of the car.)
    final front = bonnet ? hi.x : lo.x;
    final f = bonnet ? 1.0 : -1.0;
    final c1 = _on(
      Vector3(mid.x + f * size.x * 0.22, hi.y, s * size.z * 0.18),
      up,
    );
    hits.add(
      DamageHit(
        c1,
        0.17 + 0.04 * _k,
        <double>[0, 0.025, 0.055, 0.08][stage],
        -up,
      ),
    );
    if (stage >= 2) {
      final c2 = _on(Vector3(front - f * 0.06, hi.y, -s * size.z * 0.3), up);
      hits.add(DamageHit(c2, 0.15, <double>[0, 0, 0.02, 0.035][stage], -up));
      // Buckled: a ridge across it, its struck edge pushed in.
      final amp = stage == 2 ? 0.06 : 0.17;
      final push = stage == 2 ? 0.05 : 0.12;
      final twist = stage == 2 ? 0.15 : 0.45;
      _shapes.add((p) {
        // u: 0 at the hinge (or the lid's far end), 1 at the struck edge.
        final u = ((p.x - (front - f * size.x)) * f / size.x).clamp(0.0, 1.0);
        final ridge = math.max(0.0, 1 - (u - 0.55).abs() / 0.42);
        final across = (p.z / (size.z / 2)).clamp(-1.0, 1.0);
        final lift =
            amp *
            ridge *
            (1 - 0.3 * across * across) *
            (1 + twist * s * across);
        return Vector3(-f * push * u, lift, 0);
      });
    }
    if (stage >= 3) {
      crumpleAt.add(_on(Vector3(front, hi.y, s * size.z * 0.25), up));
      crumple = 0.04;
      crumpleReach = 0.4;
    }
  }

  /// A standing face at the car's end [f] (1: the front, -1: the back)
  /// pushed in.
  void _hatch(double s, Vector3 size, Vector3 mid, {required double f}) {
    final back = Vector3(f, 0, 0);
    final endX = f > 0 ? hi.x : lo.x;
    final c1 = _on(Vector3(endX, lo.y + size.y * 0.3, s * size.z * 0.25), back);
    final inward = Vector3(-f, 0, 0);
    hits.add(
      DamageHit(
        c1,
        0.18 + 0.05 * _k,
        <double>[0, 0.03, 0.065, 0.1][stage],
        inward,
      ),
    );
    if (stage >= 2) {
      final c2 = _on(
        Vector3(endX, lo.y + size.y * 0.18, -s * size.z * 0.2),
        back,
      );
      hits.add(
        DamageHit(
          c2,
          0.22,
          <double>[0, 0, 0.035, 0.055][stage],
          inward,
          stretch: Vector3(1, 0.4, 2.2),
        ),
      );
    }
    if (stage >= 3) {
      // The lower half pushed in, more on the struck side (a thin board,
      // a tailgate hinged at its foot over the bed floor: its top).
      final board = size.x < 0.08;
      _shapes.add((p) {
        final h = board ? hi.y - p.y : p.y - lo.y;
        final u = (1 - h / (size.y * 0.5)).clamp(0.0, 1.0);
        final across = (p.z / (size.z / 2)).clamp(-1.0, 1.0);
        return Vector3(-f * 0.1 * u * u * (1 + 0.4 * s * across), 0, 0);
      });
      crumpleAt.add(c1);
      crumple = 0.035;
      crumpleReach = 0.4;
    }
  }

  void _door(Vector3 size, Vector3 mid) {
    // (Its side by its name: a door's inner faces can outweigh its skin.)
    final s = part.endsWith('.left') ? -1.0 : 1.0;
    final skin = s > 0 ? hi.z : lo.z;
    final face = Vector3(0, 0, s);
    final inward = Vector3(0, 0, -s);
    final c1 = _on(
      Vector3(mid.x + size.x * 0.08, lo.y + size.y * 0.33, skin),
      face,
    );
    hits.add(
      DamageHit(
        c1,
        0.2 + 0.07 * _k,
        <double>[0, 0.035, 0.075, 0.12][stage],
        inward,
      ),
    );
    if (stage >= 2) {
      // A crease along it.
      final c2 = _on(
        Vector3(mid.x - size.x * 0.1, lo.y + size.y * 0.5, skin),
        face,
      );
      hits.add(
        DamageHit(
          c2,
          0.2,
          <double>[0, 0, 0.022, 0.035][stage],
          inward,
          stretch: Vector3(2.6, 0.35, 1),
        ),
      );
    }
    if (stage >= 3) {
      final c3 = _on(Vector3(hi.x - 0.08, lo.y + size.y * 0.2, skin), face);
      hits.add(DamageHit(c3, 0.16, 0.045, inward));
      crumpleAt.add(c1);
      crumple = 0.03;
      crumpleReach = 0.4;
    }
  }

  void _wing(double s, Vector3 size, Vector3 mid, double f) {
    final face = Vector3(0, 0, s);
    final skin = s > 0 ? hi.z : lo.z;
    final endX = f > 0 ? hi.x : lo.x;
    final c1 = _on(Vector3(endX - f * 0.1, lo.y + size.y * 0.6, skin), face);
    final inward = Vector3(-f * 0.4, 0, -s)..normalize();
    hits.add(
      DamageHit(
        c1,
        0.17 + 0.05 * _k,
        <double>[0, 0.028, 0.06, 0.09][stage],
        inward,
      ),
    );
    if (stage >= 2) {
      // The corner pushed back and in.
      final back = stage == 2 ? 0.04 : 0.1;
      final into = stage == 2 ? 0.025 : 0.06;
      _shapes.add((p) {
        final u = ((p.x - (endX - f * size.x)) * f / size.x).clamp(0.0, 1.0);
        final w = _smooth((u - 0.45) / 0.55);
        return Vector3(-f * back * w, 0, -s * into * w);
      });
    }
    if (stage >= 3) {
      crumpleAt.add(_on(Vector3(endX, mid.y, skin), face));
      crumple = 0.04;
      crumpleReach = 0.45;
    }
  }

  static double _smooth(double t) {
    final c = t.clamp(0.0, 1.0);
    return c * c * (3 - 2 * c);
  }

  late final int _seed = damageHash('${source.body}/$part/$stage');

  /// How far [p]'s own bends move it, before the keeps and the whole
  /// part's move.
  Vector3 _bend(Vector3 p) {
    final d = Vector3.zero();
    for (final s in _shapes) {
      d.add(s(p));
    }
    for (final h in hits) {
      d.add(h.dent.move(p));
    }
    if (crumple > 0) {
      var w = 0.0;
      for (final c in crumpleAt) {
        final t = 1 - (p - c).length / crumpleReach;
        if (t > 0) w = math.max(w, t * t);
      }
      if (w > 0) {
        const fq = 9.0;
        d.add(
          Vector3(
                damageNoise(p.x * fq, p.y * fq, p.z * fq, _seed),
                // (Less up and down: thin rails and edges would spike.)
                0.4 * damageNoise(p.x * fq, p.y * fq, p.z * fq, _seed + 7),
                damageNoise(p.x * fq, p.y * fq, p.z * fq, _seed + 13),
              ) *
              (crumple * w),
        );
      }
    }
    return d;
  }

  /// Where [p] (car space) goes.
  Vector3 move(Vector3 p) {
    var keep = 1.0;
    final d = _bend(p);
    if (d.length2 > 0) {
      for (final k in _keeps) {
        keep = math.min(keep, k.factor(p));
        if (keep == 0) break;
      }
    }
    var q = p + d * keep;
    if (_whole case final w?) q = w(q);
    // (Never through the ground.)
    if (q.y < 0.015) q.y = math.min(p.y, 0.015);
    return q;
  }

  /// Whether [p] is bent (not only moved with the whole part).
  bool bends(Vector3 p) => _bend(p).length2 > 1e-6;

  /// How the faces are cut where they bend, by stage.
  double get _cutTo => const [0.0, 0.32, 0.24, 0.19][stage];

  /// [group] (the part's own pieces) at this stage.
  List<CarPiece> pieces(List<CarPiece> group) {
    final st = DamageStage.values[stage];
    String named(String n) => '$n.${st.name}';
    final out = <CarPiece>[];
    final r = DamageRng(_seed ^ 0x27d4eb2d);
    switch (kind) {
      case DamageKind.glass:
        _glass(group, out, r, named);
      case DamageKind.headlight || DamageKind.taillight:
        _lamp(group, out, r, named);
      default:
        for (final p in group) {
          final lamp = p.lamp != null || p.name.startsWith('lens.');
          final mesh = bentMesh(
            p.mesh,
            p.position,
            move,
            maxEdge: p.glass || lamp || p.plastic ? null : _cutTo,
            bends: bends,
            darken: stage >= 3 && p.lamp != null ? 0.35 : 1,
          );
          out.add(_variant(p, named(p.name), mesh, dark: stage >= 3));
        }
    }
    return out;
  }

  CarPiece _variant(
    CarPiece p,
    String name,
    Mesh mesh, {
    bool dark = false,
    bool? glass,
    int? tint,
    bool keepTint = true,
  }) => CarPiece(
    name,
    mesh,
    position: p.position.clone(),
    glass: glass ?? p.glass,
    mover: p.mover,
    extra: p.extra,
    tint: keepTint ? p.tint : tint,
    paint: p.paint,
    plastic: glass == false ? false : p.plastic,
    damagePart: part,
    stage: stage,
    base: p.base ?? p.name,
    // (Only a lamp goes dark.)
    dark: dark && p.lamp != null,
  );

  void _glass(
    List<CarPiece> group,
    List<CarPiece> out,
    DamageRng r,
    String Function(String) named,
  ) {
    final glass = [
      for (final p in group)
        if (p.glass) p,
    ];
    if (stage < 3) {
      for (final p in group) {
        out.add(_variant(p, named(p.name), p.mesh));
      }
    }
    // Cracks over each pane, or teeth left in its frame.
    for (final p in glass) {
      final flat = FlatGlass.of([(p.mesh, p.position)]);
      if (flat.isEmpty) continue;
      final (x0, y0, x1, y1) = flat.box;
      final w = x1 - x0, h = y1 - y0;
      final marks = GlassMarks(flat, _crackTexel, 0xFFE9EEF0);
      if (stage == 3) {
        glassTeeth(marks, r, deepest: math.min(0.1, 0.3 * math.min(w, h)));
      } else {
        final c = (
          r.range(x0 + w * 0.3, x1 - w * 0.3),
          r.range(y0 + h * 0.3, y1 - h * 0.25),
        );
        final small = math.min(w, h);
        if (stage == 1) {
          crackStar(
            marks,
            c,
            r,
            arms: 4,
            reach: math.min(0.09, small * 0.3),
            width: 0.01,
          );
        } else {
          crackStar(
            marks,
            c,
            r,
            arms: 7,
            reach: math.min(0.55, small * 0.75),
            rings: 1,
            width: 0.013,
          );
          if (w * h > 0.35) {
            final c2 = (
              r.range(x0 + w * 0.15, x1 - w * 0.15),
              r.range(y0 + h * 0.2, y1 - h * 0.2),
            );
            crackStar(marks, c2, r, arms: 4, reach: small * 0.3);
          }
        }
      }
      if (marks.isEmpty) continue;
      // (Teeth are glass; cracks are drawn over it, in the page's
      // silver.)
      final teeth = stage == 3;
      out.add(
        CarPiece(
          named('${p.name}.${teeth ? 'shards' : 'cracks'}'),
          marks.mesh(),
          mover: p.mover,
          glass: teeth,
          tint: teeth ? p.tint : null,
          damagePart: part,
          stage: stage,
          base: '${p.name}.${teeth ? 'shards' : 'cracks'}',
        ),
      );
    }
  }

  void _lamp(
    List<CarPiece> group,
    List<CarPiece> out,
    DamageRng r,
    String Function(String) named,
  ) {
    final f = kind == DamageKind.headlight ? 1.0 : -1.0;
    final push = [0.0, 0.0, 0.008, 0.02][stage];
    Vector3 shove(Vector3 p) => p + Vector3(-f * push, 0, 0);
    for (final p in group) {
      final clear = p.glass || p.plastic;
      if (clear && stage == 3) continue;
      final mesh = push == 0 && stage < 3
          ? p.mesh
          : bentMesh(
              p.mesh,
              p.position,
              stage < 3 || p.lamp != null || clear
                  ? shove
                  : (q) =>
                        shove(q) +
                        Vector3(
                              damageNoise(q.x * 30, q.y * 30, q.z * 30, _seed),
                              damageNoise(
                                q.x * 30,
                                q.y * 30,
                                q.z * 30,
                                _seed + 3,
                              ),
                              damageNoise(
                                q.x * 30,
                                q.y * 30,
                                q.z * 30,
                                _seed + 5,
                              ),
                            ) *
                            0.008,
              darken: stage >= 3 && p.lamp != null ? 0.3 : 1,
            );
      out.add(_variant(p, named(p.name), mesh, dark: stage >= 3));
    }
    // The lens (and a clear cover) cracked, or gone but for teeth.
    for (final p in group) {
      if (!(p.glass || p.plastic) || p.name.startsWith('cover.')) continue;
      final flat = FlatGlass.of([
        (p.mesh, p.position + Vector3(-f * push, 0, 0)),
      ]);
      if (flat.isEmpty) continue;
      final (x0, y0, x1, y1) = flat.box;
      final w = x1 - x0, h = y1 - y0;
      final marks = GlassMarks(flat, _crackTexel, 0xFFE9EEF0);
      if (stage == 3) {
        glassTeeth(marks, r, deepest: math.min(0.04, 0.35 * math.min(w, h)));
      } else {
        final c = (
          r.range(x0 + w * 0.25, x1 - w * 0.25),
          r.range(y0 + h * 0.25, y1 - h * 0.25),
        );
        crackStar(
          marks,
          c,
          r,
          arms: stage == 1 ? 3 : 6,
          reach: math.min(w, h) * (stage == 1 ? 0.35 : 0.9),
          rings: stage == 1 ? 0 : 1,
          width: 0.008,
        );
      }
      if (marks.isEmpty) continue;
      final teeth = stage == 3;
      out.add(
        CarPiece(
          named('${p.name}.${teeth ? 'shards' : 'cracks'}'),
          marks.mesh(),
          mover: p.mover,
          glass: teeth,
          plastic: teeth && p.plastic,
          tint: teeth ? p.tint : null,
          damagePart: part,
          stage: stage,
          base: '${p.name}.${teeth ? 'shards' : 'cracks'}',
        ),
      );
    }
  }
}

/// The texel cracks show: the middle of the chrome swatch (a pale
/// silver), 0..1.
final (double, double) _crackTexel = (
  Atlas.chrome.mid.$1 / pageTexels,
  Atlas.chrome.mid.$2 / pageTexels,
);

/// [pieces] (a car with nothing damaged, on [body]) with each part
/// [damage] names at its stage: the part's pieces swapped for that
/// stage's, in their place in the list.
List<CarPiece> damagedPieces(
  List<CarPiece> pieces,
  String body,
  Map<String, String> damage, {
  DamageSource? source,
}) {
  if (damage.isEmpty) return pieces;
  final src = source ?? DamageSource(pieces, body);
  final out = <CarPiece>[];
  final done = <String>{};
  for (final p in pieces) {
    final part = damagePartOf(p, body);
    final stage = part == null ? 0 : DamageStage.of(damage[part]).index;
    if (part == null || stage == 0) {
      out.add(p);
      continue;
    }
    if (done.add(part)) out.addAll(src.stagePieces(part, stage));
  }
  return out;
}
