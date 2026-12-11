import 'dart:math' as math;

import 'package:engine3d/engine3d.dart';

import 'body.dart';
import 'character.dart';
import 'mesh.dart' show FacetBuilder, TexRect;
import 'necklace.dart';
import 'spec.dart';
import 'wardrobe/necklaces.dart' show buildNecklaces, collarTopY, isHighCollar;

/// Fit checks where clothes meet the body at the two ends people look
/// at: the neck (how much of it shows over the collar, and whether a
/// choker goes round it) and the ankles (whether trousers come down onto
/// the shoes or stop short of them, an air gap).

/// What the neck of [s] looks like over its collar.
class NeckFit {
  NeckFit._(this.shown, this.collarRise, this.flare, this.high);

  /// How much of the neck shows at the front, from the top of the
  /// collar up to the chin, in units of hips to neck (negative: the chin
  /// is below the collar).
  final double shown;

  /// How far the collar's top stands above the neck's joint (same units).
  final double collarRise;

  /// How wide the collar's opening is, in neck radii.
  final double flare;

  /// Whether it is a collar meant to stand up round the neck (a zipped
  /// jacket's): the neck may be under it.
  final bool high;
}

/// Measures the collar of [s] (what it wears on top).
NeckFit neckFit(FacetSpec s) {
  final u = s.neckY - s.hipsY;
  final top = s.torso.last;
  final high = isHighCollar(s);
  return NeckFit._(
    (s.chinY - top.y) / u,
    (top.y - s.neckY) / u,
    top.w / s.neckR,
    high,
  );
}

/// How a choker of [thickness] sits on [s]: (its height above the
/// collar's top, or the foot of an open collar's notch, in neck radii, how wide it is round in neck radii, how
/// far its middle is under the chin in neck radii).
({bool hidden, double over, double wide, double underChin}) chokerFit(
  FacetSpec s, {
  double thickness = 0.5,
  NecklaceChain chain = NecklaceChain.spiked,
}) {
  final b = FacetBuilder(Tex.gearPage.toDouble());
  buildNecklaces(b, s, [
    Necklace(chain: chain, thickness: thickness, length: NecklaceLength.choker),
  ]);
  final m = b.build().mesh;
  final p = m.positions;
  var y = 0.0, w = 0.0;
  var n = 0;
  // (The ribbon's own corners: the first sixteen points; spikes after.)
  for (var i = 0; i < 16 && i * 3 < p.length; i++) {
    y += p[i * 3 + 1];
    w = math.max(w, p[i * 3].abs());
    n++;
  }
  if (n == 0) return (hidden: true, over: 0, wide: 0, underChin: 0);
  y /= n;
  return (
    hidden: false,
    over: (y - collarTopY(s)) / s.neckR,
    wide: w / s.neckR,
    underChin: (s.chinY - y) / s.neckR,
  );
}

/// The worst air gap between the trouser hems of [c] and its shoes as it
/// is posed (metres): in front of each ankle, where a trouser leg comes
/// down onto the instep, the hem's lowest point against the top of the
/// shoe under it. A leg whose cloth stops above the shoe's collar by
/// more than this shows the background (or a bare ankle) between.
/// Legs that end above the knee (shorts, skirts), bare legs and socks
/// going into the shoe are not trousers: they give 0.
double ankleGap(FacetCharacter c, {void Function(String)? log}) {
  updateSkins(c.root);
  final s = c.model.spec;
  final legs = <Vector3>[];
  final shoes = <List<Vector3>>[];
  bool within(TexRect r, double u, double v) =>
      u >= r.x && u <= r.x + r.w && v >= r.y && v <= r.y + r.h;
  for (final node in c.root.children) {
    if (node.name != 'skin:body' && node.name != 'skin:hem') continue;
    final mesh = node.mesh!;
    final p = mesh.positions, uv = mesh.uvs, idx = mesh.indices;
    for (var t = 0; t + 2 < idx.length; t += 3) {
      var u = 0.0, v = 0.0;
      final q = <Vector3>[];
      for (var k = 0; k < 3; k++) {
        final i = idx[t + k];
        u += uv[i * 2] * Tex.page / 3;
        v += uv[i * 2 + 1] * Tex.page / 3;
        q.add(Vector3(p[i * 3], p[i * 3 + 1], p[i * 3 + 2]));
      }
      if (within(Tex.shoe, u, v)) {
        shoes.add(q);
      } else if (within(Tex.leg, u, v)) {
        legs.addAll(q);
      }
    }
  }
  if (shoes.isEmpty || legs.isEmpty) return 0;
  final feet = _jointWorlds(c, const ['footL', 'footR']);
  var worst = 0.0;
  for (final (i, side) in const [1.0, -1.0].indexed) {
    final ankle = feet[i];
    // The leg's points round this ankle, up to its knee.
    final mine = [
      for (final q in legs)
        if ((q.x - ankle.x).abs() < s.footW &&
            (q.z - ankle.z).abs() < s.footLen * 0.6 &&
            q.y < ankle.y + (s.kneeY - s.ankleY) * 0.6)
          q,
    ];
    if (mine.isEmpty) continue;
    // Trousers: the cloth there stands well off the ankle (a bare
    // ankle or a sock is about as wide as the leg's bone).
    var wide = 0.0;
    for (final q in mine) {
      final r = math.sqrt(
        (q.x - ankle.x) * (q.x - ankle.x) + (q.z - ankle.z) * (q.z - ankle.z),
      );
      wide = math.max(wide, r);
    }
    if (wide < s.footW * 0.42) continue;
    // The hem in front: the lowest points within 40 degrees of straight
    // ahead (the way the foot points, as it stands).
    Vector3? low;
    for (final q in mine) {
      final dx = q.x - ankle.x, dz = q.z - ankle.z;
      if (dz <= 0 || dx.abs() > dz * math.tan(40 * math.pi / 180)) continue;
      if (low == null || q.y < low.y) low = q;
    }
    if (low == null) continue;
    // (A leg going down into the shoe: its end is inside it, the shoe
    // over it. No gap.)
    if (_shoeOver(shoes, low)) continue;
    // (Hanging down beside a taller part of the shoe, a high top's side:
    // the shoe shows behind it, not the background.)
    if (_shoeBeside(shoes, low)) continue;
    final under = _shoeTopUnder(shoes, low);
    log?.call(
      'side $side hem (${low.x.toStringAsFixed(3)}, ${low.y.toStringAsFixed(3)}, '
      '${low.z.toStringAsFixed(3)}) shoe under: $under',
    );
    // (Beside the shoe altogether, over the ground: the leg's side.)
    if (under == null || under < s.soleH * 0.3) continue;
    worst = math.max(worst, low.y - under);
  }
  return worst;
}

/// Where the joints [names] of [c] are as it is posed.
List<Vector3> _jointWorlds(FacetCharacter c, List<String> names) {
  final want = [for (final n in names) c.joints[n]];
  final out = List.filled(names.length, Vector3.zero());
  c.root.visit(Matrix4.identity(), (n, world) {
    final i = want.indexWhere((w) => identical(w, n));
    if (i >= 0) out[i] = world.getTranslation();
  });
  return out;
}

/// Whether some of [shoes] is straight over [p] (it is inside the shoe).
bool _shoeOver(List<List<Vector3>> shoes, Vector3 p) {
  for (final t in shoes) {
    final y = _heightAt(t, p.x, p.z);
    if (y != null && y > p.y + 0.002) return true;
  }
  return false;
}

/// Whether a part of [shoes] close round [p] (2.5 cm) is higher than
/// it.
bool _shoeBeside(List<List<Vector3>> shoes, Vector3 p) {
  for (final t in shoes) {
    for (final (dx, dz) in const [
      (0.025, 0.0),
      (-0.025, 0.0),
      (0.0, 0.025),
      (0.0, -0.025),
    ]) {
      final y = _heightAt(t, p.x + dx, p.z + dz);
      if (y != null && y > p.y) return true;
    }
  }
  return false;
}

/// The highest point of [shoes] straight under [p] (within a centimetre
/// round it), or null if no shoe is there.
double? _shoeTopUnder(List<List<Vector3>> shoes, Vector3 p) {
  double? best;
  for (final t in shoes) {
    for (final o in const [
      (0.0, 0.0),
      (0.015, 0.0),
      (-0.015, 0.0),
      (0.0, 0.015),
      (0.0, -0.015),
    ]) {
      final x = p.x + o.$1, z = p.z + o.$2;
      final y = _heightAt(t, x, z);
      if (y != null && y <= p.y + 0.005 && (best == null || y > best)) {
        best = y;
      }
    }
  }
  return best;
}

/// The height of triangle [t] over ([x], [z]), if it is over it.
double? _heightAt(List<Vector3> t, double x, double z) {
  final a = t[0], b = t[1], c = t[2];
  final d = (b.z - c.z) * (a.x - c.x) + (c.x - b.x) * (a.z - c.z);
  if (d.abs() < 1e-12) return null;
  final l1 = ((b.z - c.z) * (x - c.x) + (c.x - b.x) * (z - c.z)) / d;
  final l2 = ((c.z - a.z) * (x - c.x) + (a.x - c.x) * (z - c.z)) / d;
  final l3 = 1 - l1 - l2;
  if (l1 < -1e-6 || l2 < -1e-6 || l3 < -1e-6) return null;
  return l1 * a.y + l2 * b.y + l3 * c.y;
}
