/// Door crests for taxis and patrol cars: made-up marks (no force's, no
/// company's), each a small picture with its die-cut edge, stuck on the
/// middle of each front door (the door stickers' slot; a race number
/// takes their place).
library;

import 'dart:math' as math;

import 'stickers.dart';

const _k = 0xFF141418, _w = 0xFFF4F4F0, _y = 0xFFF2D23C;
const _g = 0xFF2E9A54, _n = 0xFF1D2B5C, _c = 0xFF38C0D8, _r = 0xFFD8302C;

bool _disc(double x, double y, double cx, double cy, double r) =>
    (x - cx) * (x - cx) + (y - cy) * (y - cy) < r * r;

/// Whether ([x], [y]) is in a shield 11 wide, 13 tall: straight to its
/// shoulders, rounded to a point at its foot.
bool _shield(double x, double y) {
  if (y < 0 || y > 13) return false;
  final t = y < 6 ? 0.0 : (y - 6) / 7;
  return (x - 5.5).abs() < 5.5 * math.sqrt(1 - t * t * 0.96);
}

/// The door crests.
final List<Sticker> serviceCrests = [
  Sticker(
    'crestLantern',
    'Cab lantern crest',
    StickerKind.scene,
    'A roof lantern on a yellow disc',
    () => Decal.shape(13, 13, (x, y) {
      if (!_disc(x, y, 6.5, 6.5, 6.4)) return 0;
      // The lantern: its tray, its tapered lens, a dark band on it.
      if (y > 8.4 && y < 10 && (x - 6.5).abs() < 4.8) return _k;
      if (y > 3.6 && y <= 8.4 && (x - 6.5).abs() < 2.7 + (y - 3.6) * 0.32) {
        return y > 5.4 && y < 6.6 && (x - 6.5).abs() < 2.2 ? _k : _w;
      }
      return _y;
    }).edged(_k),
  ),
  Sticker(
    'crestChecker',
    'Checker shield',
    StickerKind.scene,
    'A shield of cab checkers under a dark band',
    () => Decal.shape(11, 13, (x, y) {
      if (!_shield(x, y)) return 0;
      if (y < 3) return _k;
      if (y < 4) return _w;
      final i = ((x + 0.5) / 3).floor(), j = ((y - 4) / 3).floor();
      return (i + j).isEven ? _y : _k;
    }).edged(_w),
  ),
  Sticker(
    'crestPatrol',
    'Patrol shield',
    StickerKind.scene,
    'A navy shield, a gold band and a white chevron',
    () => Decal.shape(11, 13, (x, y) {
      if (!_shield(x, y)) return 0;
      if (y < 2.6) return _y;
      // A chevron, its point up.
      final v = y - 5 - (x - 5.5).abs() * 0.85;
      return v > 0 && v < 2.4 ? _w : _n;
    }).edged(_w),
  ),
  Sticker(
    'crestTower',
    'Watchtower roundel',
    StickerKind.scene,
    'A white watchtower, its lamp lit, in a gold ring',
    () => Decal.shape(13, 13, (x, y) {
      if (!_disc(x, y, 6.5, 6.5, 6.4)) return 0;
      if (!_disc(x, y, 6.5, 6.5, 5.3)) return _y;
      final dx = (x - 6.5).abs();
      // The ground, the tower, its lamp room, its roof.
      if (y > 10) return _c;
      if (y > 5 && dx < 1.1 + (y - 5) * 0.2) {
        return y > 7 && y < 8.2 ? _r : _w;
      }
      if (y > 3.6 && y <= 5 && dx < 1.9) return _y;
      if (y > 2.2 && y <= 3.6 && dx < (y - 2.2) * 1.5) return _w;
      return _n;
    }).edged(_k),
  ),
  Sticker(
    'crestLeaf',
    'Ranger leaf',
    StickerKind.scene,
    'A pale leaf on a green disc',
    () => Decal.shape(13, 13, (x, y) {
      if (!_disc(x, y, 6.5, 6.5, 6.4)) return 0;
      if (!_disc(x, y, 6.5, 6.5, 5.4)) return _w;
      // A leaf leaning to the right, its vein and its stem.
      final u = ((x - 6.7) + (6.2 - y)) * 0.7071;
      final v = ((x - 6.7) - (6.2 - y)) * 0.7071;
      if (u < -3 && u > -5 && v.abs() < 0.6) return _w;
      final half = 2.3 * math.sqrt(math.max(0, 1 - (u / 3.6) * (u / 3.6)));
      if (u.abs() < 3.6 && v.abs() < half) return v.abs() < 0.5 ? _g : _w;
      return _g;
    }).edged(_k),
  ),
];
