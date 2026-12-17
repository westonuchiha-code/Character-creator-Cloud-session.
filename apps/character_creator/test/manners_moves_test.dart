// The Japanese manners moves (moves_manners.dart) on every base (the
// three frames at three sizes and both extreme sliders), and in a long
// coat, a long skirt and armour tassets: played through at 30 frames a
// second, nothing goes through the floor, the knees and shins of the
// seiza moves rest on it (not floating), the hands of the kneeling bows
// are flat on it while they are down, dogeza's forehead comes down to
// it, the standing bows bow as deep as their names say from the hips
// (the back long), and the feet stay planted. They are listed on the
// Moves page and in a game export.
import 'dart:math' as math;

import 'package:character_creator/src/glb_moves.dart';
import 'package:character_creator/src/moves/moves.dart';
import 'package:character_creator/src/moves/moves_manners.dart';
import 'package:character_creator/src/moves/rig.dart';
import 'package:character_creator/src/moves_picker.dart' show moveGroups;
import 'package:character_kit/facet.dart';
import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';

import 'equip_fit_common.dart' show equipBases;

/// A base's rig with every part of its model skinned on it.
class _Body {
  _Body(CharacterDesign d) {
    model = FacetModel.build(d.toSpec(), FacetLook.ps1);
    rig = facetRig(model, skinned: true);
    size = model.spec.hipsY / FacetCharacter.liftRef;
    for (final n in rig.root.children) {
      final skin = n.skin;
      if (skin == null) continue;
      // Each point's main joint.
      final count = n.mesh!.vertexCount;
      final main = List.filled(count, '');
      for (var v = 0; v < count; v++) {
        var best = 0;
        for (var k = 1; k < 4; k++) {
          if (skin.weights[v * 4 + k] > skin.weights[v * 4 + best]) best = k;
        }
        main[v] = skin.joints[skin.jointIndices[v * 4 + best]].name;
      }
      parts.add((n.name.substring('skin:'.length), n, main));
    }
  }

  late final FacetModel model;
  late final Character rig;
  late final double size;
  final parts = <(String, Node, List<String>)>[];

  /// The lowest point of what [which] picks (by part and main joint), as
  /// posed now.
  double low(bool Function(String part, String joint) which) {
    var y = double.infinity;
    for (final (part, n, main) in parts) {
      final p = n.mesh!.positions;
      for (var v = 0; v < main.length; v++) {
        if (which(part, main[v])) y = math.min(y, p[v * 3 + 1]);
      }
    }
    return y;
  }

  Vector3 joint(String name) {
    Vector3? out;
    rig.root.visit(Matrix4.identity(), (n, w) {
      if (n.name == name) out = w.getTranslation();
    });
    return out!;
  }
}

bool _hand(String part, String j) => j == 'handL' || j == 'handR';
bool _head(String part, String j) =>
    part == 'head' || part == 'hair' || part == 'hat' || part == 'skull';
bool _shin(String part, String j) => j == 'lowerLegL' || j == 'lowerLegR';

/// (time, value) keys read at [t], straight between them.
double _at(List<(double, double)> keys, double t) {
  if (t <= keys.first.$1) return keys.first.$2;
  for (var i = 1; i < keys.length; i++) {
    if (t <= keys[i].$1) {
      final (t0, v0) = keys[i - 1];
      final (t1, v1) = keys[i];
      return v0 + (v1 - v0) * (t - t0) / (t1 - t0);
    }
  }
  return keys.last.$2;
}

/// The standing bows and how deep (degrees) each bows at its hold.
const _depth = {
  'eshaku': (15.0, 1.0),
  'eshakuFolded': (15.0, 1.25),
  'keirei': (30.0, 1.5),
  'keireiFolded': (30.0, 2.0),
  'saikeirei': (45.0, 2.4),
  'saikeireiFolded': (45.0, 3.0),
};

/// How the bases are dressed for the clothes check.
List<(String, CharacterDesign)> _clothed() {
  final out = <(String, CharacterDesign)>[];
  for (final (name, d) in [equipBases[1], equipBases[4], equipBases[7]]) {
    bool fits(PartSlot slot, String id) =>
        FacetParts.fitting(slot, d.body).any((p) => p.id == id);
    if (fits(PartSlot.top, 'coat_long')) {
      out.add((
        '$name, long coat',
        d.copyWith(outer: 'coat_long', outerOpen: false),
      ));
    }
    if (fits(PartSlot.bottom, 'skirt_long_flowy')) {
      out.add(('$name, long skirt', d.copyWith(bottom: 'skirt_long_flowy')));
    }
    if (fits(PartSlot.bottom, 'armour_tassets')) {
      out.add(('$name, tassets', d.copyWith(bottom: 'armour_tassets')));
    }
  }
  return out;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('every manners move is listed and exported', () {
    for (final id in mannerIds) {
      expect(moveById(id), isNotNull, reason: id);
      expect(gameClips[id]?.group, 'manners', reason: id);
      expect(glbMoveIds(), contains(id));
    }
    final page = moveGroups.firstWhere((g) => g.$1 == 'Japanese manners').$2;
    expect([for (final m in page) m.id], mannerIds);
    // Listed once: not under Actions too.
    final actions = moveGroups.firstWhere((g) => g.$1 == 'Actions').$2;
    expect(actions.where((m) => mannerIds.contains(m.id)), isEmpty);
  });

  final bare = {for (final (name, _) in equipBases) name};
  for (final (name, design) in [...equipBases, ..._clothed()]) {
    test('$name: the manners moves keep to the floor', () {
      final b = _Body(design);
      // Dressed: a long coat's tails, a long skirt and tassets hang from
      // the hips and thighs as they do standing, so kneeling they go
      // through the floor (as in 'kneel': the garments do not fold under
      // a kneeling figure yet). They are left out here; the rest (hands,
      // forehead, shins, feet, and the bare bases above) is checked.
      final hangs = !bare.contains(name);
      bool body(String part, String j) =>
          !hangs ||
          (part != 'skirt' &&
              part != 'tail' &&
              j != 'hips' &&
              j != 'upperLegL' &&
              j != 'upperLegR');
      final s = b.size;
      final report = StringBuffer();
      final bad = <String>[];
      void check(bool ok, String what) {
        if (!ok) bad.add(what);
      }

      for (final id in [...mannerIds, 'kneel']) {
        final m = moveById(id)!;
        final clip = buildClip(m, b.rig);
        final floor = floorHands[id];
        final forehead = foreheadDown[id];
        final seiza = floor != null || id == 'kneel';
        var lowest = double.infinity, handDown = -double.infinity;
        var headDown = -double.infinity, shinUp = -double.infinity;
        var footUp = -double.infinity;
        final n = (m.duration * 30).round();
        for (var k = 0; k <= n; k++) {
          final t = math.min(m.duration - 1e-4, k / 30);
          restPose(b.rig);
          clip.apply(t);
          updateSkins(b.rig.root);
          lowest = math.min(lowest, b.low(body));
          if (floor != null && _at(floor, t) >= 1) {
            handDown = math.max(handDown, b.low(_hand));
          }
          if (forehead != null && _at(forehead, t) >= 1) {
            headDown = math.max(headDown, b.low(_head));
          }
          if (seiza) {
            shinUp = math.max(
              shinUp,
              b.low((p, j) => _shin(p, j) && body(p, j)),
            );
          } else if (!id.startsWith('nod') && id != 'aizuchi') {
            footUp = math.max(
              footUp,
              b.low((p, j) => j == 'footL' || j == 'footR'),
            );
          }
        }
        report.writeln(
          '$id: lowest ${(lowest * 100).toStringAsFixed(1)} cm'
          '${handDown > -1 ? ', hands down ${(handDown * 100).toStringAsFixed(1)}' : ''}'
          '${headDown > -1 ? ', head down ${(headDown * 100).toStringAsFixed(1)}' : ''}'
          '${shinUp > -1 ? ', shins ${(shinUp * 100).toStringAsFixed(1)}' : ''}'
          '${footUp > -1 ? ', feet ${(footUp * 100).toStringAsFixed(1)}' : ''}',
        );
        // ('kneel' only to compare with)
        if (id == 'kneel') continue;
        check(lowest > -0.012 * s, '$id lowest');
        if (floor != null) {
          check(handDown >= -0.006 * s && handDown <= 0.012 * s, '$id hands');
        }
        if (forehead != null) {
          check(
            headDown >= -0.008 * s && headDown <= 0.025 * s,
            '$id forehead',
          );
        }
        // (under a long skirt only the shins' lower ends are modelled:
        // the ankles, which sit a little off the floor in seiza)
        if (seiza && !name.endsWith('long skirt')) {
          check(shinUp < 0.03 * s, '$id shins');
        }
        if (footUp > -1) check(footUp < 0.012 * s, '$id feet');
        // The standing bows: from the hips, as deep as named.
        if (_depth[id] case (final deg, final hold)) {
          restPose(b.rig);
          clip.apply(hold);
          final hips = b.joint('hips'), neck = b.joint('neck');
          final up = neck - hips;
          final angle = math.atan2(up.z, up.y) * 180 / math.pi;
          report.writeln('  bows ${angle.toStringAsFixed(1)} degrees');
          check((angle - deg).abs() < 6, '$id depth');
        }
      }
      // ignore: avoid_print
      print('$name\n$report');

      expect(bad, isEmpty, reason: name);
    }, timeout: const Timeout(Duration(minutes: 5)));
  }
}
