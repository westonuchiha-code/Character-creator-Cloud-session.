/// Each damage stage's page: the car's page with every damaged part's
/// paint scraped round its blows (beat up), worn through to bare metal and
/// primer at them (damaged), and rusting there (wrecked). Painted only
/// where the body's paint is laid over the car in world space (its sides,
/// top, front and back), so a mark sits where the blow did, on that part
/// alone; a part at another stage shows another page. Pure.
library;

import 'dart:math' as math;
import 'dart:typed_data';

import 'package:engine3d/engine3d.dart' show Vector3;

import '../model.dart';
import '../paint/page.dart' show Atlas, pageTexels;
import '../paint/tiles.dart' show Grain, grain, mix, shade, to15;
import 'damage.dart';
import 'damage_shape.dart' show damageNoise, damageHash;

/// Where the body's paint is laid over the car (and nothing else is).
const _paintRegions = [
  Atlas.sideR,
  Atlas.sideL,
  Atlas.top,
  Atlas.front,
  Atlas.back,
];

bool _inPaint(int x, int y) {
  for (final t in _paintRegions) {
    if (x >= t.x && x < t.x + t.w && y >= t.y && y < t.y + t.h) return true;
  }
  return false;
}

const _steel = 0xFF8F9399, _primer = 0xFFB8B2A4, _rust = 0xFF7A4326;
const _scuff = 0xFFD9D9D3;

/// [page] (the car's, as built) with [stage]'s marks on every part of
/// [source] that takes paint damage.
Uint32List damagePage(Uint32List page, DamageSource source, int stage) {
  final out = Uint32List.fromList(page);
  final metal = grain('chrome');
  for (final e in source.groups.entries) {
    final kind = DamagePart.of(e.key)!.kind;
    if (kind == DamageKind.glass ||
        kind == DamageKind.headlight ||
        kind == DamageKind.taillight) {
      continue;
    }
    final plan = source.plan(e.key, stage);
    if (plan.hits.isEmpty) continue;
    final seed = damageHash('${source.body}/${e.key}/paint');
    final done = <int>{};
    for (final p in e.value) {
      if (p.glass || p.plastic || p.cabin || p.engine || p.picture) continue;
      // (What is drawn from a picture of its own is not on this page.)
      if (p.room != null) continue;
      _paintPiece(out, p, (x, y, q, n) {
        final i = y * pageTexels + x;
        // (A texel two faces share is painted once.)
        if (!done.add(i)) return;
        final c = _mark(plan, stage, out[i], q, n, x, y, seed, metal);
        if (c != null) out[i] = to15(c);
      });
    }
  }
  return out;
}

/// Calls [f] for each texel of the body's paint [p]'s faces cover, with
/// the point of the face there (car space) and the face's way.
void _paintPiece(
  Uint32List page,
  CarPiece p,
  void Function(int x, int y, Vector3 q, Vector3 n) f,
) {
  final m = p.mesh;
  for (var t = 0; t + 2 < m.indices.length; t += 3) {
    final ia = m.indices[t], ib = m.indices[t + 1], ic = m.indices[t + 2];
    double u(int i) => m.uvs[i * 2] * pageTexels;
    double v(int i) => m.uvs[i * 2 + 1] * pageTexels;
    Vector3 pos(int i) => Vector3(
      m.positions[i * 3],
      m.positions[i * 3 + 1],
      m.positions[i * 3 + 2],
    )..add(p.position);
    final ua = u(ia), ub = u(ib), uc = u(ic);
    final va = v(ia), vb = v(ib), vc = v(ic);
    final d = (vb - vc) * (ua - uc) + (uc - ub) * (va - vc);
    if (d.abs() < 1e-9) continue;
    final pa = pos(ia), pb = pos(ib), pc = pos(ic);
    final n = Vector3(
      m.normals[ia * 3],
      m.normals[ia * 3 + 1],
      m.normals[ia * 3 + 2],
    );
    final x0 = math.max(0, math.min(ua, math.min(ub, uc)).floor());
    final x1 = math.min(pageTexels - 1, math.max(ua, math.max(ub, uc)).ceil());
    final y0 = math.max(0, math.min(va, math.min(vb, vc)).floor());
    final y1 = math.min(pageTexels - 1, math.max(va, math.max(vb, vc)).ceil());
    for (var y = y0; y <= y1; y++) {
      for (var x = x0; x <= x1; x++) {
        if (!_inPaint(x, y)) continue;
        final px = x + 0.5, py = y + 0.5;
        final a = ((vb - vc) * (px - uc) + (uc - ub) * (py - vc)) / d;
        final b = ((vc - va) * (px - uc) + (ua - uc) * (py - vc)) / d;
        final c = 1 - a - b;
        // (A texel the face's edge runs through counts.)
        const e = -0.08;
        if (a < e || b < e || c < e) continue;
        f(x, y, pa * a + pb * b + pc * c, n);
      }
    }
  }
}

/// The texel [base] at [q] (car space, on a face facing [n]) marked by
/// [plan]'s blows at [stage] (null: left as it is).
int? _mark(
  DamagePlan plan,
  int stage,
  int base,
  Vector3 q,
  Vector3 n,
  int x,
  int y,
  int seed,
  Grain metal,
) {
  int? out;
  for (final (k, h) in plan.hits.indexed) {
    final s = seed + k * 101;
    final r = h.radius;
    final d = (q - h.centre).length / r;
    if (d > 2.6) continue;
    // Scrapes: streaks along the way the car was going (along its length,
    // across a front or back face), in a band round the blow.
    final endOn = n.x.abs() > 0.6;
    final along = endOn ? q.z - h.centre.z : q.x - h.centre.x;
    final across = (n.y.abs() > 0.6 ? q.z - h.centre.z : q.y - h.centre.y);
    final reach = r * (1.1 + 0.35 * stage);
    final band = r * (0.22 + 0.06 * stage);
    if (along.abs() < reach && across.abs() < band) {
      final fade = 1 - (along.abs() / reach);
      final streak = damageNoise(across * 70, 0.5, 0.5, s);
      final grit = damageNoise(along * 25, across * 25, 0.5, s + 1);
      if (streak > 0.2 - 0.5 * fade && grit > -0.4) {
        final deep = stage >= 2 && streak > 0.62 - 0.3 * fade;
        out = deep
            ? metal.tint(_steel, x, y, 0.18)
            : mix(out ?? base, _scuff, 0.42 + 0.1 * stage);
      }
    }
    if (stage >= 2) {
      // Bare metal at the blow, a ring of primer round it, jagged.
      final jag = d + 0.32 * damageNoise(q.x * 14, q.y * 14, q.z * 14, s + 2);
      final bare = 0.2 * (stage - 1) * (h.depth > 0.03 ? 1.2 : 1.0);
      if (jag < bare) {
        var c = metal.tint(_steel, x, y, 0.2);
        if (stage >= 3 &&
            damageNoise(q.x * 26, q.y * 26, q.z * 26, s + 3) > 0.25) {
          c = mix(c, _rust, 0.75);
        }
        out = c;
      } else if (jag < bare + 0.08) {
        out = mix(base, _primer, 0.85);
      }
    }
  }
  if (stage >= 3 && plan.crumple > 0) {
    // Creases crushed dark where it crumpled.
    for (final c in plan.crumpleAt) {
      final t = 1 - (q - c).length / plan.crumpleReach;
      if (t <= 0) continue;
      final crease = damageNoise(q.x * 9, q.y * 9, q.z * 9, seed + 77);
      if (crease.abs() < 0.05 * t) out = shade(out ?? base, 0.55);
    }
  }
  return out;
}
