/// The owner's photo textures in rooms: the character_kit tiles made from
/// their photos (cloth from the Fabric Lab, metals from the Metal Lab,
/// plastic, rubber, acrylic, enamel, paper, leather and board) as object
/// textures (grey grain, tinted by the part's colour: a colourway's
/// material, [photoTexId]) and as room finishes ([photoFinishes]).
///
/// One tile texel is one PS1 texel: props at 40 texels a metre, walls
/// and floors at 32 (ROOM_STYLE.md). The grain is cut to five flat steps
/// and every colour reduced to 15 bits, so the photo reads as banded
/// pixel art. Each texture is made once and kept (roomTextureImage's
/// cache): nothing is uploaded per frame.
library;

import 'dart:math' as math;
import 'dart:typed_data';

import 'package:character_kit/facet.dart';

import 'finishes.dart';
import 'nature_photos.dart' show natureGroundFinishes;
import 'pack_art.dart' show to15;
import 'skater_art.dart' show RoomTexture;

/// What a photo tile is: cloth, a metal, or one of the other materials.
enum PhotoKind { cloth, metal, material }

/// One of the owner's photo tiles: its [id] (character_kit's), its name,
/// kind, size in texels (square, repeating) and its grain.
class RoomPhoto {
  RoomPhoto._(this.id, this.label, this.kind, this.size, this._raw);
  final String id, label;
  final PhotoKind kind;
  final int size;
  final double Function(int x, int y) _raw;

  /// The grain, -1 (darkest) .. 1 (lightest), cut to five flat steps
  /// (banded, never a smooth blur): the photo's spread, measured, is
  /// "all the way".
  late final Float32List grain = () {
    final n = size * size;
    final raw = Float64List(n);
    var sum = 0.0;
    for (var y = 0; y < size; y++) {
      for (var x = 0; x < size; x++) {
        sum += raw[y * size + x] = _raw(x, y);
      }
    }
    final mean = sum / n;
    var dev = 0.0;
    for (final v in raw) {
      dev += (v - mean) * (v - mean);
    }
    final spread = math.max(1e-6, 2 * math.sqrt(dev / n));
    return Float32List.fromList([
      for (final v in raw)
        (((v - mean) / spread).clamp(-1.0, 1.0) * 2).round() / 2,
    ]);
  }();

  double at(int x, int y) => grain[(y % size) * size + x % size];

  /// The object texture's id ([roomTextures]).
  String get texId => photoTexId(id);
}

/// The object texture of photo tile [id]: `ph_<id>`.
String photoTexId(String id) => 'ph_$id';

/// Texels a metre on props (ROOM_STYLE.md): a photo texture's repeat is
/// its size over this.
const propTexels = 40.0;

double _lum(int c) =>
    0.299 * (c >> 16 & 255) + 0.587 * (c >> 8 & 255) + 0.114 * (c & 255);

/// A cloth tile's size: the smallest repeat of 16, 32 or 64 texels.
int _clothSize(String id) {
  for (final n in const [16, 32, 64]) {
    var same = true;
    for (var y = 0; y < 8 && same; y++) {
      for (var x = 0; x < n && same; x++) {
        same = clothAt(id, x, y) == clothAt(id, x + n, y);
      }
    }
    if (same) return n;
  }
  return 64;
}

const _clothNames = {
  'denim_blue': 'Denim',
  'denim_black': 'Black denim',
  'denim_seam': 'Denim seam',
  'taffeta_smooth': 'Taffeta',
  'nylon_crinkle': 'Crinkled nylon',
  'jersey_dark_b': 'Jersey',
  'rib_navy': 'Rib knit',
  'jersey_brushed_brown': 'Brushed jersey',
  'foam_teal': 'Foam',
  'mesh_white': 'Mesh',
};

const _materialNames = {
  'plastic': 'Plastic',
  'rubber': 'Rubber',
  'acrylic': 'Acrylic',
  'enamel': 'Enamel',
  'paper': 'Paper',
  'leather': 'Leather',
  'board': 'Board',
};

/// Each metal tile by a colour near its own (metalLike picks the
/// nearest): chrome, brass, gold, gunmetal.
const _metals = {
  'silver_chrome': ('Chrome', 0xFFAEA89E),
  'brass': ('Brass', 0xFFB99368),
  'gold': ('Gold', 0xFFD3B74E),
  'gunmetal': ('Gunmetal', 0xFF5F5A59),
};

/// Every photo tile there is, by id.
final Map<String, RoomPhoto> roomPhotos = {
  for (final id in photoTileIds)
    if (photoTile(id) case final t?)
      id: RoomPhoto._(
        id,
        _materialNames[id] ?? id,
        PhotoKind.material,
        t.size,
        (x, y) => t.at(x, y),
      ),
  for (final id in fabricMaterials)
    if (clothAt(id, 0, 0) != null)
      id: RoomPhoto._(
        id,
        _clothNames[id] ?? id,
        PhotoKind.cloth,
        _clothSize(id),
        (x, y) => clothAt(id, x, y)!,
      ),
  for (final e in _metals.entries)
    e.key: RoomPhoto._(
      e.key,
      e.value.$1,
      PhotoKind.metal,
      16,
      (x, y) => _lum(metalLike(e.value.$2).photo(x, y)),
    ),
};

/// How far a photo's grain swings an object's tint (a texel's grey,
/// either way from [_mid]): cloth and leather show their weave, metals
/// their brushing, the smooth ones a little.
int _swing(RoomPhoto p) => switch (p.kind) {
  PhotoKind.cloth => 0x22,
  PhotoKind.metal => 0x26,
  PhotoKind.material => p.id == 'leather' ? 0x20 : 0x14,
};

const _mid = 0xE4;

int _grey(int v) {
  final c = v.clamp(0, 255);
  return to15(0xFF000000 | c << 16 | c << 8 | c);
}

/// The photo tiles as object textures (grey: the part's colour tints
/// them), spread into [roomTextures].
final Map<String, RoomTexture> photoTextures = {
  for (final p in roomPhotos.values)
    p.texId: RoomTexture.made(p.texId, p.size, p.size, () {
      final px = Uint32List(p.size * p.size);
      final s = _swing(p);
      for (var y = 0; y < p.size; y++) {
        for (var x = 0; x < p.size; x++) {
          px[y * p.size + x] = _grey(_mid + (p.at(x, y) * s).round());
        }
      }
      return px;
    }),
};

/// How a photo finish is laid out on its 64-texel page (2 m at 32
/// texels a metre): plain, in panels (a seam every metre, lit and
/// shaded either side), in tiles ([tile] texels, a grout line, a bevel
/// and a glint) or in planks (boards [tile] texels wide, ends
/// staggered) or as ground (the grain stronger, over broad soft
/// patches a step either way, so a field never reads as one flat
/// colour).
enum _Layout { plain, panels, tiles, planks, ground }

/// Finishes cut from the owner's photo tiles: walls, floors and ceilings
/// in mid values a little muted (ROOM_STYLE.md: walls and floors stay
/// calm; the pops are for stickers and screens), each laid out with a
/// reason (panels, tiles, planks) so it reads as a made surface.
final photoFinishes = <RoomFinish>[
  _photoFinish('phBoardPanels', 'Pressboard panels', 'board', 0xFF8CBCA8, {
    FinishUse.walls,
  }, _Layout.panels),
  _photoFinish('phPaperLilac', 'Lilac paper', 'paper', 0xFFB4A0D0, {
    FinishUse.walls,
  }, _Layout.plain),
  _photoFinish(
    'phEnamelTiles',
    'Enamel tiles',
    'enamel',
    0xFF4F9A94,
    {FinishUse.walls, FinishUse.floor},
    _Layout.tiles,
    tile: 8,
  ),
  _photoFinish(
    'phLeatherWall',
    'Padded leather',
    'leather',
    0xFF8A3A48,
    {FinishUse.walls},
    _Layout.tiles,
    tile: 16,
  ),
  _photoFinish('phRubberFloor', 'Rubber floor', 'rubber', 0xFF3E5E64, {
    FinishUse.floor,
  }, _Layout.plain),
  _photoFinish(
    'phCarpetTiles',
    'Carpet tiles',
    'jersey_brushed_brown',
    0xFF6B4FA8,
    {FinishUse.floor},
    _Layout.tiles,
    tile: 16,
  ),
  _photoFinish(
    'phFoamMats',
    'Foam mats',
    'foam_teal',
    0xFFD8A830,
    {FinishUse.floor},
    _Layout.tiles,
    tile: 32,
  ),
  _photoFinish(
    'phBoardFloor',
    'Board planks',
    'board',
    0xFFB08050,
    {FinishUse.floor},
    _Layout.planks,
    tile: 8,
  ),
  _photoFinish(
    'phBoardCeiling',
    'Board ceiling tiles',
    'board',
    0xFFE4DCC8,
    {FinishUse.ceiling},
    _Layout.tiles,
    tile: 16,
  ),
  _photoFinish('phPaperCeiling', 'Paper plaster', 'paper', 0xFFF0E4D0, {
    FinishUse.ceiling,
    FinishUse.walls,
  }, _Layout.plain),
  // Outdoor ground (ground.dart: patches and paths), each from the photo
  // grain that reads most like it: crinkled nylon as long grass, the
  // leather's clumps as earth, the plastic's fine speckle as sand, the
  // paper's blotches as gravel.
  _photoFinish(
    'phMeadow',
    'Meadow grass',
    'nylon_crinkle',
    0xFF6A9A48,
    {FinishUse.floor},
    _Layout.ground,
    swing: 0.24,
    bends: true,
  ),
  _photoFinish(
    'phDirt',
    'Dirt',
    'leather',
    0xFF8C6A48,
    {FinishUse.floor},
    _Layout.ground,
    swing: 0.26,
    bends: true,
  ),
  _photoFinish(
    'phSand',
    'Sand',
    'plastic',
    0xFFD6C08A,
    {FinishUse.floor},
    _Layout.ground,
    swing: 0.14,
    bends: true,
  ),
  // A beach's (the owner's beach photos, 2026-12-21): pale white sand and
  // a coral-pink sand, the same fine speckle (wet sand and rippled sand
  // are nature_photos.dart's).
  _photoFinish(
    'phSandWhite',
    'White sand',
    'plastic',
    0xFFF2E8CE,
    {FinishUse.floor},
    _Layout.ground,
    swing: 0.12,
    bends: true,
  ),
  _photoFinish(
    'phSandCoral',
    'Coral sand',
    'plastic',
    0xFFF2B8A2,
    {FinishUse.floor},
    _Layout.ground,
    swing: 0.12,
    bends: true,
  ),
  _photoFinish(
    'phGravel',
    'Gravel',
    'paper',
    0xFF9C968C,
    {FinishUse.floor},
    _Layout.ground,
    swing: 0.34,
    bends: true,
  ),
  // The ground from the owner's outdoor photos (nature_photos.dart).
  ...natureGroundFinishes,
];

RoomFinish _photoFinish(
  String id,
  String label,
  String photo,
  int colour,
  Set<FinishUse> uses,
  _Layout layout, {
  int tile = 16,
  double? swing,
  bool bends = false,
}) => RoomFinish(
  id,
  label,
  uses,
  colour,
  (_) {},
  bends: bends,
  metres: 2,
  size: 64,
  source: () =>
      _finishPixels(roomPhotos[photo]!, colour, layout, tile, swing: swing),
);

/// [c] toward black (k < 0) or white (k > 0).
int _tone(int c, double k) =>
    k < 0 ? mixColor(c, 0xFF1E1A2A, -k) : mixColor(c, 0xFFF4EEDC, k);

Uint32List _finishPixels(
  RoomPhoto p,
  int colour,
  _Layout layout,
  int tile, {
  double? swing,
}) {
  const n = 64;
  final px = Uint32List(n * n);
  swing ??= p.kind == PhotoKind.cloth ? 0.16 : 0.1;
  // (A cell's tone, a step either way, the same each time.)
  double cellTone(int i, int j) => (((i * 7 + j * 13) % 5) - 2) * 0.025;
  for (var y = 0; y < n; y++) {
    for (var x = 0; x < n; x++) {
      var k = p.at(x, y) * swing;
      switch (layout) {
        case _Layout.plain:
          break;
        case _Layout.panels:
          final u = x % 32;
          if (u == 0) k = -0.38;
          if (u == 1) k += 0.12;
          if (u == 31) k -= 0.12;
        case _Layout.tiles:
          final u = x % tile, v = y % tile;
          k += cellTone(x ~/ tile, y ~/ tile);
          if (u == 0 || v == 0) {
            k = -0.42;
          } else if (v == 1 || u == 1) {
            k += 0.1;
          } else if (v == tile - 1 || u == tile - 1) {
            k -= 0.1;
          }
          if (u == 2 && v == 2 && tile >= 8) k += 0.22;
        case _Layout.planks:
          final b = x ~/ tile, u = x % tile;
          final end = (b * 23 + 9) % n;
          k += cellTone(b, 0);
          if (u == 0 || y == end) k = -0.36;
          if (u == 1) k += 0.08;
        case _Layout.ground:
          // (Broad patches: two slow waves that repeat with the page,
          // cut to three flat steps.)
          const tau = 2 * math.pi / n;
          final w =
              math.sin(x * tau + 1.3) * math.cos(y * tau * 2 + 0.4) +
              0.6 * math.sin((x + y) * tau * 2 + 2.1);
          k += (w * 1.2).round().clamp(-1, 1) * 0.05;
      }
      px[y * n + x] = to15(_tone(colour, k.clamp(-1.0, 1.0)));
    }
  }
  return px;
}
