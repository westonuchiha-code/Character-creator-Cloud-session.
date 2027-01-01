// Flush-surface check for every weapon, shield and vape design
// (package:engine3d/flush_check.dart): each drawn alone from 16 turns at
// 3 heights, the engine's order against a depth-buffered drawing of the
// same triangles. Wrong pixels per 10000 of the model's must stay under
// its limit below (a new design gets [_newLimit]), and no two of its
// triangles may lie flat on each other (docs/MODEL_RULES.md).
// FLUSH_OUT=<file> writes the numbers (name, per 10000, worst view,
// coplanar cm²) there too.
import 'dart:io';

import 'package:character_kit/facet.dart';
import 'package:engine3d/engine3d.dart';
import 'package:engine3d/flush_check.dart';
import 'package:flutter_test/flutter_test.dart';

/// Design: wrong pixels per 10000, at most (measured 2026-12-09 after
/// the sort group, the flush fixes and the per-design fixes for parts
/// cutting through each other, with a fifth to spare).
const _limits = <String, int>{
  'shortSword': 3,
  'longSword': 1,
  'twinFang': 1,
  'knuckleCleaver': 1,
  'katana': 1,
  'kopis': 4,
  'kampilan': 3,
  'basketBlade': 2,
  'hookBlade': 1,
  'crescentSabre': 2,
  'glassPaddle': 1,
  'sevenBranch': 2,
  'giantFork': 1,
  'giantSpoon': 1,
  'roundShield': 1,
  'kiteShield': 3,
  'mosaicRound': 1,
  'bossedRound': 4,
  'gunShield': 3,
  'crossHeater': 1,
  'spokeBuckler': 3,
  'towerShield': 7,
  'chevronDome': 1,
  'hideOval': 1,
  'coilDome': 1,
  'wingTarge': 1,
  'tourneyShield': 1,
  'pavise': 1,
  'beastFace': 1,
  'steelPen': 1,
  'clearBox': 1,
  'twinSlot': 3,
  'pebble': 1,
  'carbonStick': 1,
  'bobaCup': 4,
  'axeWand': 1,
  'skullBox': 4,
  'pistol': 1,
  'revolver': 4,
  'smallMachineGun': 2,
  'pumpShotgun': 1,
  'sciFiRifle': 3,
};

/// A design not in [_limits].
const _newLimit = 15;

/// Coplanar overlapping area a design may have (cm²).
const _coplanarLimits = <String, double>{
  'kampilan': 5.3,
  'bossedRound': 7.8,
  'gunShield': 5.0,
  'spokeBuckler': 7.7,
  'clearBox': 0.4,
  'twinSlot': 1.2,
  'pebble': 1.5,
  'carbonStick': 1.0,
  'bobaCup': 2.8,
  'axeWand': 2.0,
  'skullBox': 3.0,
};

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('every weapon draws its layers in order', () async {
    final out = StringBuffer();
    final bad = <String>[];
    for (final t in weaponTypes) {
      final m = buildWeaponModel(WeaponDesign(t.id))!;
      final w = await instantiateWeapon(m);
      final scene = Scene(sky: 0xFF000000)..root.add(w.node);
      final r = flushCheck(t.id, scene, subject: w.node);
      r.coplanar = coplanarLayers(w.node).values.fold(0.0, (a, b) => a + b);
      out.writeln(
        '${t.id}\t${r.per10k.toStringAsFixed(1)}\t'
        '${r.worst.toStringAsFixed(0)}\t${(r.coplanar * 1e4).toStringAsFixed(1)}',
      );
      if (r.per10k > (_limits[t.id] ?? _newLimit) ||
          r.coplanar * 1e4 > (_coplanarLimits[t.id] ?? 0.5)) {
        bad.add('$r');
      }
      w.dispose();
    }
    final path = Platform.environment['FLUSH_OUT'];
    if (path != null) File(path).writeAsStringSync(out.toString());
    expect(bad, isEmpty);
  }, timeout: const Timeout(Duration(minutes: 10)));
}
