part of 'weapons.dart';

// Guns, plain-built ones for the world the characters live in: a gun is
// its body (with its trigger and what slides or turns on it), its barrel,
// its grip, its magazine, its stock, its sights and an extra. Low-poly
// shapes with the detail painted on: every piece has its own part of the
// gun's picture (the page's right half), painted here in the colourway's
// colours over the owner's metal, wood and leather tiles.
//
// Shaped in the gun's own space (metres, for a hand 10.5 cm wide): u to
// the muzzle, v up, x to the shooter's left, the middle of the fist at 0.
// In the file it is held as every weapon is, its grip along +z through the
// fist (the origin): the grip is raked back [swordSlant] from square to the
// barrel, so with the grip seated in the fist the barrel runs on straight
// from the fore arm (-y).
//
// The colourway: main the body, second its other colour, metal the
// fittings, wrap the grip and stock, gem the bright accent.

// ---- colourways (ids are saved in files: never change one)

const _gnTeaHouse = WeaponColors(
  'teaHouse',
  'Tea house',
  main: 0xFF5A3A2C,
  second: 0xFFC8923C,
  metal: 0xFFD9A544,
  wrap: 0xFF8A3E26,
  gem: 0xFF2FB8A6,
);
const _gnNightBus = WeaponColors(
  'nightBus',
  'Night bus',
  main: 0xFF2E3560,
  second: 0xFFE4572E,
  metal: 0xFFB9C2CC,
  wrap: 0xFF23202A,
  gem: 0xFFFFC93C,
);
const _gnMelon = WeaponColors(
  'melon',
  'Melon',
  main: 0xFF3F7A4C,
  second: 0xFFF08A6C,
  metal: 0xFFE8DCC0,
  wrap: 0xFF5A2A3A,
  gem: 0xFFF6E05A,
);
const _gnGrape = WeaponColors(
  'grape',
  'Grape chrome',
  main: 0xFFC3C8D6,
  second: 0xFF6A35A8,
  metal: 0xFF8E94A6,
  wrap: 0xFF3A1D5C,
  gem: 0xFFB6F04A,
);

const _gnPine = WeaponColors(
  'pine',
  'Pine',
  main: 0xFF2F6B52,
  second: 0xFFE8B23C,
  metal: 0xFF7E8C8A,
  wrap: 0xFF9A5A2C,
  gem: 0xFFF0E2C0,
);
const _gnConcrete = WeaponColors(
  'concrete',
  'Concrete',
  main: 0xFF8B9096,
  second: 0xFFE0492F,
  metal: 0xFF4A5058,
  wrap: 0xFF26262C,
  gem: 0xFFF2C230,
);
const _gnSoda = WeaponColors(
  'soda',
  'Soda stand',
  main: 0xFFE2542C,
  second: 0xFFF1E3C2,
  metal: 0xFF39404A,
  wrap: 0xFF23323C,
  gem: 0xFF35B8C4,
);
const _gnHarbour = WeaponColors(
  'harbour',
  'Harbour lights',
  main: 0xFF2B5C9E,
  second: 0xFFF08128,
  metal: 0xFF3B4250,
  wrap: 0xFF20222C,
  gem: 0xFF7CF6E6,
);

const _gunDesigns = <WeaponType>[
  WeaponType('pistol', 'Pistol', WeaponCarry.rightHand, [
    _gnTeaHouse,
    _gnNightBus,
    _gnMelon,
    _gnGrape,
  ], gun: true),
  WeaponType('revolver', 'Revolver', WeaponCarry.rightHand, [
    _gnPine,
    _gnTeaHouse,
    _gnGrape,
    _gnSoda,
  ], gun: true),
  WeaponType('smallMachineGun', 'Small machine gun', WeaponCarry.rightHand, [
    _gnConcrete,
    _gnMelon,
    _gnNightBus,
    _gnGrape,
  ], gun: true),
  WeaponType('pumpShotgun', 'Pump shotgun', WeaponCarry.rightHand, [
    _gnSoda,
    _gnPine,
    _gnNightBus,
    _gnTeaHouse,
  ], gun: true),
  WeaponType('sciFiRifle', 'Sci-fi rifle', WeaponCarry.rightHand, [
    _gnHarbour,
    _gnGrape,
    _gnConcrete,
    _gnMelon,
  ], gun: true),
];

// ---- parts

const _gnMaterial = WeaponOption.material('material', 'Material');
const _gnWear = WeaponOption.choice('wear', 'Wear', [
  'New',
  'Used',
  'Worn',
  'Battered',
], value: 1);
const _gnDamage = WeaponOption.choice('damage', 'Damage', [
  'None',
  'Scratched',
  'Dented',
  'Shot up',
]);
const _gnPaint = WeaponOption.choice('paintJob', 'Paint job', [
  'Plain',
  'Two-tone',
  'Stripes',
  'Flames',
]);
const _gnLength = WeaponOption(
  'length',
  'Length',
  min: 0.7,
  max: 1.5,
  value: 1,
);

/// The grip's girth: all of them go into the same fist.
const _gnGripSize = WeaponOption.choice('girth', 'Girth', [
  'Slim',
  'Medium',
  'Fat',
], value: 1);

const _gunBodies = <WeaponPart>[
  WeaponPart(
    'slide',
    'Slide',
    WeaponSlot.gunBody,
    'slide',
    options: [_gnPaint, _gnWear, _gnDamage, _gnMaterial],
  ),
  WeaponPart(
    'revolver',
    'Revolver',
    WeaponSlot.gunBody,
    'revolver',
    options: [_gnPaint, _gnWear, _gnDamage, _gnMaterial],
  ),
  WeaponPart(
    'box',
    'Box',
    WeaponSlot.gunBody,
    'box',
    options: [_gnPaint, _gnWear, _gnDamage, _gnMaterial],
  ),
  WeaponPart(
    'receiver',
    'Long gun',
    WeaponSlot.gunBody,
    'receiver',
    options: [_gnPaint, _gnWear, _gnDamage, _gnMaterial],
  ),
  WeaponPart(
    'hull',
    'Sci-fi hull',
    WeaponSlot.gunBody,
    'hull',
    options: [_gnPaint, _gnWear, _gnDamage, _gnMaterial],
  ),
];
const _gunBarrels = <WeaponPart>[
  WeaponPart(
    'short',
    'Short',
    WeaponSlot.barrel,
    'short',
    options: [_gnLength, _gnMaterial],
  ),
  WeaponPart(
    'long',
    'Long, ribbed',
    WeaponSlot.barrel,
    'long',
    options: [_gnLength, _gnMaterial],
  ),
  WeaponPart(
    'brake',
    'Long and thin, muzzle brake',
    WeaponSlot.barrel,
    'brake',
    options: [_gnLength, _gnMaterial],
  ),
  WeaponPart(
    'ribbed',
    'Heavy, cooling ribs',
    WeaponSlot.barrel,
    'ribbed',
    options: [_gnLength, _gnMaterial],
  ),
  WeaponPart(
    'vented',
    'Vented',
    WeaponSlot.barrel,
    'vented',
    options: [_gnLength, _gnMaterial],
  ),
  WeaponPart(
    'pump',
    'With a pump',
    WeaponSlot.barrel,
    'pump',
    options: [_gnLength, _gnMaterial],
  ),
  WeaponPart(
    'spinning',
    'Spinning',
    WeaponSlot.barrel,
    'spinning',
    options: [_gnLength, _gnMaterial],
  ),
  WeaponPart(
    'silencer',
    'Silencer',
    WeaponSlot.barrel,
    'silencer',
    options: [_gnLength, _gnMaterial],
  ),
  WeaponPart(
    'flared',
    'Flared',
    WeaponSlot.barrel,
    'flared',
    options: [_gnLength, _gnMaterial],
  ),
  WeaponPart(
    'fan',
    'Fan of four',
    WeaponSlot.barrel,
    'fan',
    options: [_gnLength, _gnMaterial],
  ),
  WeaponPart(
    'popgun',
    'Popgun',
    WeaponSlot.barrel,
    'popgun',
    options: [_gnLength, _gnMaterial],
  ),
  WeaponPart(
    'lit',
    'Heavy, lit windows',
    WeaponSlot.barrel,
    'lit',
    options: [_gnLength, _gnMaterial],
  ),
  WeaponPart(
    'prongs',
    'Glowing prongs',
    WeaponSlot.barrel,
    'prongs',
    options: [_gnLength, _gnMaterial],
  ),
  WeaponPart(
    'coils',
    'Coils',
    WeaponSlot.barrel,
    'coils',
    options: [_gnLength, _gnMaterial],
  ),
  WeaponPart(
    'beast',
    'Beast\'s head',
    WeaponSlot.barrel,
    'beast',
    options: [_gnLength, _gnMaterial],
  ),
  WeaponPart(
    'four',
    'Four together',
    WeaponSlot.barrel,
    'four',
    options: [_gnLength, _gnMaterial],
  ),
  WeaponPart(
    'twin',
    'Two side by side',
    WeaponSlot.barrel,
    'twin',
    options: [_gnLength, _gnMaterial],
  ),
  WeaponPart(
    'rocket',
    'Rocket tube',
    WeaponSlot.barrel,
    'rocket',
    options: [_gnLength, _gnMaterial],
  ),
  WeaponPart(
    'rockets',
    'Four rockets in a box',
    WeaponSlot.barrel,
    'rockets',
    options: [_gnLength, _gnMaterial],
  ),
  WeaponPart(
    'holed',
    'Holed shroud',
    WeaponSlot.barrel,
    'holed',
    options: [_gnLength, _gnMaterial],
  ),
];
const _gunGrips = <WeaponPart>[
  WeaponPart(
    'wood',
    'Wood panels',
    WeaponSlot.gunGrip,
    'wood',
    options: [_gnGripSize, _gnMaterial],
  ),
  WeaponPart(
    'rubber',
    'Rubber',
    WeaponSlot.gunGrip,
    'rubber',
    options: [_gnGripSize, _gnMaterial],
  ),
  WeaponPart(
    'stubby',
    'Stubby',
    WeaponSlot.gunGrip,
    'stubby',
    options: [_gnGripSize, _gnMaterial],
  ),
  WeaponPart(
    'moulded',
    'Moulded',
    WeaponSlot.gunGrip,
    'moulded',
    options: [_gnGripSize, _gnMaterial],
  ),
  WeaponPart(
    'curled',
    'Curled, inlaid',
    WeaponSlot.gunGrip,
    'curled',
    options: [_gnGripSize, _gnMaterial],
  ),
  WeaponPart(
    'rings',
    'Knuckle rings',
    WeaponSlot.gunGrip,
    'rings',
    options: [_gnGripSize, _gnMaterial],
  ),
];

/// The vapes' cartridges ([_vapeCarts]) as an energy gun's source: every
/// shape of them, in every glass, filled with anything they are.
final _gnCartShapes = [for (final c in _vapeCarts) c.id];
const _gnCartOpts = [
  WeaponOption.choice('shape', 'Shape', [
    'Straight tube',
    'Fat bubble',
    'Tank',
    'Capsule',
    'Sleeve on a core',
    'Round jar',
    'Mushroom',
    'Vase bottle',
    'Bottle neck',
    'Lab flask',
    'Globe',
    'Classic bulb',
    'Skull bottle',
    'Heart bottle',
    'Clearomiser',
    'Bubble-glass sub-ohm',
    'Rebuildable (coil deck)',
    'Rubber cage',
  ]),
  _vGlass,
  _vFill,
  WeaponOption.choice('inside', 'Inside', [
    'Liquid',
    'Glowing filament',
    'Glass beads',
    'Little flower',
    'Nothing',
    'Bubbly liquid',
  ]),
  WeaponOption.choice('surface', 'Surface', ['Smooth', 'Faceted', 'Ribbed']),
  _gnMaterial,
];

/// How wide a cartridge's widest place is beside its own width.
double _cartBulge(String id) => switch (id) {
  'mushroom' => 1.8,
  'flask' => 1.75,
  'globe' => 1.65,
  'bubble' || 'aBulb' => 1.6,
  'jar' || 'vase' || 'skull' => 1.5,
  'heart' => 1.45,
  'bulb' || 'tank' => 1.4,
  'caged' || 'rebuild' => 1.35,
  _ => 1.25,
};

const _gunMagazines = <WeaponPart>[
  WeaponPart(
    'inGrip',
    'In the grip',
    WeaponSlot.magazine,
    'inGrip',
    options: [_gnMaterial],
  ),
  WeaponPart(
    'curved',
    'Curved',
    WeaponSlot.magazine,
    'curved',
    options: [_gnLength, _gnMaterial],
  ),
  WeaponPart(
    'drum',
    'Drum',
    WeaponSlot.magazine,
    'drum',
    options: [_gnMaterial],
  ),
  WeaponPart(
    'pan',
    'Side drum',
    WeaponSlot.magazine,
    'pan',
    options: [_gnMaterial],
  ),
  WeaponPart(
    'cell',
    'Glowing cell',
    WeaponSlot.magazine,
    'cell',
    options: [_gnMaterial],
  ),
  WeaponPart(
    'cartridge',
    'Vape cartridge',
    WeaponSlot.magazine,
    'cartridge',
    options: _gnCartOpts,
  ),
  WeaponPart(
    'bar',
    'Sliding bar',
    WeaponSlot.magazine,
    'bar',
    options: [_gnMaterial],
  ),
  WeaponPart(
    'belt',
    'Belt from a box',
    WeaponSlot.magazine,
    'belt',
    options: [_gnMaterial],
  ),
  WeaponPart(
    'hopper',
    'Jar of energy balls',
    WeaponSlot.magazine,
    'hopper',
    options: [_vGlass, _vFill, _gnMaterial],
  ),
  WeaponPart('none', 'None', WeaponSlot.magazine, 'none'),
];
const _gunStocks = <WeaponPart>[
  WeaponPart('none', 'None', WeaponSlot.stock, 'none'),
  WeaponPart('wire', 'Wire', WeaponSlot.stock, 'wire', options: [_gnMaterial]),
  WeaponPart(
    'solid',
    'Solid',
    WeaponSlot.stock,
    'solid',
    options: [_gnMaterial],
  ),
  WeaponPart(
    'block',
    'Block',
    WeaponSlot.stock,
    'block',
    options: [_gnMaterial],
  ),
  WeaponPart(
    'hooked',
    'Hooked butt',
    WeaponSlot.stock,
    'hooked',
    options: [_gnMaterial],
  ),
  WeaponPart(
    'cutOut',
    'Cut-out frame',
    WeaponSlot.stock,
    'cutOut',
    options: [_gnMaterial],
  ),
  WeaponPart(
    'shoulder',
    'Tube over the shoulder',
    WeaponSlot.stock,
    'shoulder',
    options: [_gnMaterial],
  ),
  WeaponPart(
    'thumbhole',
    'Thumbhole',
    WeaponSlot.stock,
    'thumbhole',
    options: [_gnMaterial],
  ),
  WeaponPart(
    'wound',
    'Wound coil and pipes',
    WeaponSlot.stock,
    'wound',
    options: [_gnMaterial],
  ),
];
const _gunSights = <WeaponPart>[
  WeaponPart('post', 'Post', WeaponSlot.sights, 'post', options: [_gnMaterial]),
  WeaponPart(
    'dot',
    'Round sight',
    WeaponSlot.sights,
    'dot',
    options: [_gnMaterial],
  ),
  WeaponPart(
    'scope',
    'Scope',
    WeaponSlot.sights,
    'scope',
    options: [_gnMaterial],
  ),
  WeaponPart(
    'longScope',
    'Long scope',
    WeaponSlot.sights,
    'longScope',
    options: [_gnMaterial],
  ),
  WeaponPart('none', 'None', WeaponSlot.sights, 'none'),
];
const _gunExtras = <WeaponPart>[
  WeaponPart('none', 'None', WeaponSlot.gunExtra, 'none'),
  WeaponPart(
    'torch',
    'Torch',
    WeaponSlot.gunExtra,
    'torch',
    options: [_gnMaterial],
  ),
  WeaponPart(
    'frontGrip',
    'Front handle',
    WeaponSlot.gunExtra,
    'frontGrip',
    options: [_gnMaterial],
  ),
  WeaponPart(
    'dice',
    'Dice',
    WeaponSlot.gunExtra,
    'dice',
    options: [_gnMaterial],
  ),
  WeaponPart(
    'blade',
    'Blade under the barrel',
    WeaponSlot.gunExtra,
    'blade',
    options: [_gnMaterial],
  ),
  WeaponPart(
    'legs',
    'Two legs',
    WeaponSlot.gunExtra,
    'legs',
    options: [_gnMaterial],
  ),
];

const _gunPresets = <String, _Preset>{
  'pistol': _Preset({
    'gunBody': 'slide',
    'barrel': 'short',
    'gunGrip': 'wood',
    'magazine': 'inGrip',
    'stock': 'none',
    'sights': 'post',
    'gunExtra': 'none',
  }),
  'revolver': _Preset({
    'gunBody': 'revolver',
    'barrel': 'long',
    'gunGrip': 'wood',
    'magazine': 'none',
    'stock': 'none',
    'sights': 'post',
    'gunExtra': 'none',
  }),
  'smallMachineGun': _Preset({
    'gunBody': 'box',
    'barrel': 'vented',
    'gunGrip': 'rubber',
    'magazine': 'curved',
    'stock': 'wire',
    'sights': 'post',
    'gunExtra': 'none',
  }),
  'pumpShotgun': _Preset(
    {
      'gunBody': 'receiver',
      'barrel': 'pump',
      'gunGrip': 'stubby',
      'magazine': 'none',
      'stock': 'none',
      'sights': 'post',
      'gunExtra': 'none',
    },
    {'gunBody.paintJob': 1},
  ),
  'sciFiRifle': _Preset({
    'gunBody': 'hull',
    'barrel': 'flared',
    'gunGrip': 'moulded',
    'magazine': 'cell',
    'stock': 'block',
    'sights': 'scope',
    'gunExtra': 'none',
  }),
};

/// The colour a part is made in.
int? _gunOwn(WeaponPart p) => switch (p.slot) {
  WeaponSlot.gunBody => _main,
  WeaponSlot.stock when p.id == 'cutOut' => _metal,
  WeaponSlot.stock
      when p.id == 'wire' || p.id == 'shoulder' || p.id == 'wound' =>
    _metal,
  WeaponSlot.gunGrip || WeaponSlot.stock => _wrap,
  WeaponSlot.gunExtra when p.id == 'blade' || p.id == 'legs' => _metal,
  WeaponSlot.gunExtra => _second,
  _ => _metal,
};

// ---- the gun's space

final _gunCos = math.cos(swordSlant), _gunSin = math.sin(swordSlant);

/// A point [u] to the muzzle, [v] up, [x] to the left, as it is held.
Vector3 _g(double u, double v, [double x = 0]) =>
    Vector3(x, -u * _gunCos + v * _gunSin, u * _gunSin + v * _gunCos);

/// A point on the grip: [t] up it from the middle of the fist, [s] ahead.
(double, double) _onGrip(double t, double s) =>
    (t * _gunSin + s * _gunCos, t * _gunCos - s * _gunSin);

// ---- the picture

/// Texels a metre.
const _gunTexels = 520.0;

/// Where the pieces' pictures go: the page's right half under the painted
/// face's square.
const _gunX = _faceX, _gunY = _face, _gunW = 256, _gunH = 448;

/// The pieces' places in the picture, shelf by shelf.
class _GunSheet {
  final panels = <(_GunPanel, void Function(_GunPanel g))>[];
  var _x = 0, _y = 0, _shelf = 0;

  /// This is a gun's: set as one is built.
  var on = false;

  /// The swatches of the design's own colours past the page's first few,
  /// whose room there is under these pictures.
  final _swatches = <(_Finish, int), (int, int)>{};
  (int, int) swatch(_Finish f, int slot) =>
      _swatches[(f, slot)] ??= place(_swW, _swH);

  /// More pieces than it has room for: some would be drawn over others.
  var full = false;

  (int, int) place(int w, int h) {
    if (_x + w > _gunW) {
      _x = 0;
      _y += _shelf + 1;
      _shelf = 0;
    }
    assert(w <= _gunW && _y + h <= _gunH, 'the gun\'s picture is full');
    if (_y + h > _gunH) full = true;
    final at = (_gunX + _x, _gunY + (_y + h > _gunH ? _gunH - h : _y));
    _x += w + 1;
    if (h > _shelf) _shelf = h;
    return at;
  }

  void paint(Uint32List page, WeaponColors c) {
    for (final MapEntry(key: (f, slot), value: at) in _swatches.entries) {
      _paintSwatch(page, WeaponModel.pageW, c, at, f, slot);
    }
    for (final (g, art) in panels) {
      g
        ..page = page
        ..colors = c;
      art(g);
    }
  }
}

/// One piece's picture, painted in the gun's own measures.
class _GunPanel {
  _GunPanel(this.x0, this.y0, this.w, this.h, this.u0, this.v1, this.slots);
  final int x0, y0, w, h;

  /// Its left edge and its top, in the gun's space.
  final double u0, v1;

  /// The page slot each of the colourway's colours is drawn in here.
  final List<int> slots;
  late Uint32List page;
  late WeaponColors colors;

  (double, double) texel(double u, double v) =>
      (x0 + 0.5 + (u - u0) * _gunTexels, y0 + 0.5 + (v1 - v) * _gunTexels);

  int color(int own) => _slotColor(colors, own < 5 ? slots[own] : own);

  /// Goes over every texel: its place in the gun's space and its colour.
  void each(int Function(double u, double v, int c) f) {
    for (var y = 0; y < h; y++) {
      for (var x = 0; x < w; x++) {
        final i = (y0 + y) * WeaponModel.pageW + x0 + x;
        page[i] =
            0xFF000000 | f(u0 + x / _gunTexels, v1 - y / _gunTexels, page[i]);
      }
    }
  }

  /// A noise that stays put: 0 to 1, [size] texels across.
  double noise(double u, double v, double size, [int seed = 0]) {
    final a = u * _gunTexels / size + 100, b = v * _gunTexels / size + 100;
    final i = a.floor(), j = b.floor();
    double at(int i, int j) {
      var n = (i * 374761393 + j * 668265263 + seed * 69069) & 0x7fffffff;
      n = ((n ^ (n >> 13)) * 1274126177) & 0x7fffffff;
      return ((n ^ (n >> 16)) & 1023) / 1023;
    }

    final x = a - i, y = b - j;
    final sx = x * x * (3 - 2 * x), sy = y * y * (3 - 2 * y);
    return (at(i, j) * (1 - sx) + at(i + 1, j) * sx) * (1 - sy) +
        (at(i, j + 1) * (1 - sx) + at(i + 1, j + 1) * sx) * sy;
  }

  /// The whole of it (or where [where] says) in [own], over the tile of
  /// [finish] ([gain]: how much of it shows; [grain]: which way wood's
  /// runs, radians up from the barrel).
  void fill(
    int own,
    _Finish finish, {
    double gain = 1,
    bool Function(double u, double v)? where,
    double grain = 0,
  }) {
    final slot = own < 5 ? slots[own] : own;
    // (A part made of wood, bone or jade is, whatever it was made in.)
    var f = finish;
    if (slot == 13) f = _Finish.wood;
    f = _ownFinish[slot] ?? f;
    final name = switch (f) {
      _Finish.plate || _Finish.core => 'plateFace',
      _Finish.hide => 'hideFace',
      _ => _looks[f]!.tile,
    };
    final (tw, th, tile) = _tile(name);
    // (A dark metal shows its scratches far more than a light one.)
    final (_, _, bright) = _hsv(color(own));
    if (f == _Finish.metal) gain *= (0.3 + 0.9 * bright).clamp(0.3, 1.0);
    final ramp = _ramp(
      f == _Finish.wood
          ? const _Look('wood', 1, 1, 2.2)
          : _Look(name, 1, 1, _looks[f]!.gain, metal: _looks[f]!.metal),
      color(own),
      gain: gain,
    );
    each((u, v, c) {
      if (where != null && !where(u, v)) return c;
      final x = ((u - u0) * _gunTexels).round() + 7,
          y = ((v1 - v) * _gunTexels).round() + 3;
      if (f == _Finish.wood) {
        // (Its grain: long streaks, wandering a little.)
        final along = (u * math.cos(grain) + v * math.sin(grain)) * _gunTexels;
        final over = (v * math.cos(grain) - u * math.sin(grain)) * _gunTexels;
        final a = (along * 0.45 + 400).round() % th;
        final b = (over + 3 * noise(u, v, 26, 9) + 400).round() % tw;
        return ramp[tile[a * tw + b]];
      }
      final l = tile[(y % th) * tw + x % tw];
      return ramp[l];
    });
  }

  static int times(int c, double k) => k <= 1
      ? mixColor(c, 0xFF0C0A10, 1 - k)
      : mixColor(c, 0xFFFFFFFF, math.min(1, k - 1));

  static double _toSeg(
    double u,
    double v,
    (double, double) a,
    (double, double) b,
  ) {
    final dx = b.$1 - a.$1, dy = b.$2 - a.$2;
    final l2 = dx * dx + dy * dy;
    final t = l2 == 0
        ? 0.0
        : (((u - a.$1) * dx + (v - a.$2) * dy) / l2).clamp(0.0, 1.0);
    final x = u - a.$1 - dx * t, y = v - a.$2 - dy * t;
    return math.sqrt(x * x + y * y);
  }

  /// Light from above to below: [top] and [bottom] times its colour.
  void light(double top, double bottom, [double? from, double? to]) {
    final hi = from ?? v1, lo = to ?? v1 - h / _gunTexels;
    each(
      (u, v, c) => times(
        c,
        top + (bottom - top) * ((hi - v) / (hi - lo)).clamp(0.0, 1.0),
      ),
    );
  }

  /// A seam: a dark line, and the light on its lower edge.
  void seam(List<(double, double)> path, {double dark = 0.35, int width = 1}) {
    const t = 1 / _gunTexels;
    each((u, v, c) {
      var d = double.infinity, below = double.infinity;
      for (var i = 0; i + 1 < path.length; i++) {
        d = math.min(d, _toSeg(u, v, path[i], path[i + 1]));
        below = math.min(
          below,
          _toSeg(u - t * width, v + t * width, path[i], path[i + 1]),
        );
      }
      final k = ((0.5 * width + 0.6) - d / t).clamp(0.0, 1.0);
      final l = (1.1 - below / t).clamp(0.0, 1.0) * (1 - k);
      return times(times(c, 1 + 0.3 * l), 1 - (1 - dark) * k);
    });
  }

  /// A sunk box: a dark floor under its top edge, light on its lower one.
  void pit(
    double ua,
    double va,
    double ub,
    double vb, {
    double floor = 0.2,
    int? own,
  }) {
    const t = 1 / _gunTexels;
    each((u, v, c) {
      if (u < ua - t || u > ub + t || v < va - t || v > vb + t) return c;
      if (u < ua || u > ub || v < va || v > vb) {
        return v < va || u > ub ? times(c, 1.35) : times(c, 0.55);
      }
      final k = own == null ? c : color(own);
      return times(k, v > vb - 1.6 * t ? floor * 0.4 : floor);
    });
  }

  /// A row of holes through it: dark, lit on their lower edges.
  void holes(double ua, double v0, double step, int n, double r) {
    const t = 1 / _gunTexels;
    each((u, v, c) {
      final k = ((u - ua) / step).round().clamp(0, n - 1);
      final x = u - ua - k * step, y = v - v0;
      final d = math.sqrt(x * x + y * y);
      if (d < r) return y > r * 0.35 ? 0xFF08070A : 0xFF17151B;
      return d < r + 1.2 * t ? times(c, y < 0 ? 1.35 : 0.6) : c;
    });
  }

  /// A line of metal let into it along [path], [wide] each way.
  void inlay(List<(double, double)> path, double wide, {int own = _metal}) {
    final lit = color(own);
    each((u, v, c) {
      var d = double.infinity;
      for (var i = 0; i + 1 < path.length; i++) {
        d = math.min(d, _toSeg(u, v, path[i], path[i + 1]));
      }
      if (d < wide) return times(lit, 1.12);
      return d < wide * 1.7 ? times(c, 0.7) : c;
    });
  }

  /// A lit strip along [path], glowing on what is round it.
  void glow(List<(double, double)> path, double wide) {
    final lit = color(_gem);
    each((u, v, c) {
      var d = double.infinity;
      for (var i = 0; i + 1 < path.length; i++) {
        d = math.min(d, _toSeg(u, v, path[i], path[i + 1]));
      }
      if (d < wide * 0.45) return mixColor(lit, 0xFFFFFFFF, 0.65);
      if (d < wide) return mixColor(lit, 0xFFFFFFFF, 0.1);
      if (d < wide * 1.5) return times(c, 0.45);
      final k = 1 - (d - wide * 1.5) / (wide * 3);
      return k > 0 ? mixColor(c, lit, 0.35 * k) : c;
    });
  }

  /// A big slotted screw.
  void screw(double cu, double cv, double r, {int own = _metal, double a = 0}) {
    const t = 1 / _gunTexels;
    final ca = math.cos(a), sa = math.sin(a);
    each((u, v, c) {
      final x = u - cu, y = v - cv, d = math.sqrt(x * x + y * y);
      if (d > r + t) return c;
      if (d > r) return times(c, 0.35);
      if ((x * sa - y * ca).abs() < 0.8 * t) return times(color(own), 0.22);
      return times(color(own), 1 + 0.35 * (y - x) / r);
    });
  }

  /// Worn bright along the edges of [outline] and here and there on it,
  /// dirt in its hollows ([much]: 0 new to 3).
  void wear(List<(double, double)> outline, int much, {double wide = 0.004}) {
    // (Its edges always catch the light.)
    const t = 1 / _gunTexels;
    final bare = mixColor(color(_metal), 0xFFE8E6E0, 0.55);
    each((u, v, c) {
      var d = double.infinity;
      for (var i = 0; i < outline.length; i++) {
        d = math.min(
          d,
          _toSeg(u, v, outline[i], outline[(i + 1) % outline.length]),
        );
      }
      final n = 0.6 * noise(u, v, 9, 1) + 0.4 * noise(u, v, 3, 2);
      var out = d < 1.4 * t ? times(c, 1.18) : c;
      final reach = wide * much * 0.75 * (n * 1.7 - 0.55);
      if (much > 0 && d < reach) out = mixColor(out, bare, 0.75);
      if (much > 1 && noise(u, v, 7, 5) > 0.93 - 0.05 * much) {
        out = mixColor(out, bare, 0.5);
      }
      final dirt = noise(u, v, 14, 3) * 0.6 + noise(u, v, 5, 4) * 0.4;
      return times(out, 1 - 0.14 * much * math.max(0, dirt * 1.6 - 0.6));
    });
  }

  /// Scratches, then dents, then holes ([much]: 0 none to 3).
  void damage(int much, int seed) {
    if (much == 0) return;
    const t = 1 / _gunTexels;
    final r = math.Random(seed);
    final wide = w / _gunTexels, high = h / _gunTexels;
    final bare = mixColor(color(_metal), 0xFFF0EEE8, 0.6);
    for (var i = 0; i < 3 + 3 * much; i++) {
      final a = (u0 + r.nextDouble() * wide, v1 - r.nextDouble() * high);
      final to = (
        a.$1 + (r.nextDouble() - 0.3) * 0.035,
        a.$2 - (r.nextDouble() - 0.4) * 0.02,
      );
      each(
        (u, v, c) => _toSeg(u, v, a, to) < 0.55 * t
            ? mixColor(c, bare, 0.75)
            : _toSeg(u, v + t, a, to) < 0.55 * t
            ? times(c, 0.6)
            : c,
      );
    }
    if (much < 2) return;
    for (var i = 0; i < 2 * much - 1; i++) {
      final cu = u0 + (0.1 + 0.8 * r.nextDouble()) * wide;
      final cv = v1 - (0.2 + 0.6 * r.nextDouble()) * high;
      final hole = much == 3 && i.isEven;
      final size = hole ? 0.0042 : 0.005 + 0.004 * r.nextDouble();
      each((u, v, c) {
        final x = u - cu, y = v - cv, d = math.sqrt(x * x + y * y) / size;
        if (d > 1.5) return c;
        if (hole && d < 0.75) return 0xFF0E0C10;
        if (hole && d < 1.15) return mixColor(c, bare, 0.8);
        return times(c, 1 - 0.45 * (1.5 - d) * (y + x * 0.4) / size / 1.2);
      });
    }
  }
}

// ---- shapes

/// [poly] (counter-clockwise) moved in by [d] on every side.
List<(double, double)> _inset(List<(double, double)> poly, double d) {
  final n = poly.length;
  return [
    for (var i = 0; i < n; i++)
      () {
        final a = poly[(i + n - 1) % n], p = poly[i], b = poly[(i + 1) % n];
        (double, double) way((double, double) a, (double, double) b) {
          final x = b.$1 - a.$1, y = b.$2 - a.$2;
          final l = math.sqrt(x * x + y * y);
          return (x / l, y / l);
        }

        final e = way(a, p), f = way(p, b);
        // (The inward normals, and the corner where both sides meet.)
        final nx = -e.$2 - f.$2, ny = e.$1 + f.$1;
        final k = 1 + e.$1 * f.$1 + e.$2 * f.$2;
        final s = d / math.max(k, 0.35);
        return (p.$1 + nx * s, p.$2 + ny * s);
      }(),
  ];
}

extension _GunBuild on _Builder {
  /// A place in the gun's picture for [u0]..[u1] by [v0]..[v1], painted by
  /// [art].
  _GunPanel panel(
    double u0,
    double v0,
    double u1,
    double v1,
    void Function(_GunPanel g) art, {
    List<int> uses = const [],
  }) {
    final w = ((u1 - u0) * _gunTexels).ceil() + 1,
        h = ((v1 - v0) * _gunTexels).ceil() + 1;
    final (x, y) = gun.place(w, h);
    final key = _partKey(slot!, role);
    for (final own in uses) {
      used?.putIfAbsent(key, () => {}).add(own);
    }
    final g = _GunPanel(x, y, w, h, u0, v1, [
      for (var own = 0; own < 5; own++) zones[key]?[own] ?? remap[own] ?? own,
    ]);
    gun.panels.add((g, art));
    return g;
  }

  /// A side view [outline] (counter-clockwise, seen from the gun's left)
  /// [half] thick each way from [x], its edges taken off by [bevel]; both
  /// sides show the same picture ([right]: the right one its own).
  void slab(
    List<(double, double)> outline,
    double half,
    int own,
    void Function(_GunPanel g) art, {
    double bevel = 0,
    double x = 0,
    void Function(_GunPanel g)? right,
    List<int> uses = const [],
    Set<int> open = const {},
  }) {
    var u0 = double.infinity, v0 = double.infinity;
    var u1 = -double.infinity, v1 = -double.infinity;
    var cu = 0.0, cv = 0.0;
    for (final (u, v) in outline) {
      u0 = math.min(u0, u);
      u1 = math.max(u1, u);
      v0 = math.min(v0, v);
      v1 = math.max(v1, v);
      cu += u / outline.length;
      cv += v / outline.length;
    }
    final left = panel(u0, v0, u1, v1, art, uses: uses);
    final other = right == null
        ? left
        : panel(u0, v0, u1, v1, right, uses: uses);
    final top = bevel == 0 ? outline : _inset(outline, bevel);
    final edge = half - bevel * 0.8;
    final n = outline.length;
    const t = 1.5 / _gunTexels;
    // (The sides that run round it show its picture just inside its edge.)
    final rim = _inset(outline, math.max(t, bevel * 0.5));
    final inside = _g(cu, cv, x);
    void quad(List<Vector3> pts, List<(double, double)> at, Vector3 from) =>
        face(pts, own, inside: from, texels: at);
    for (final (side, g) in [(1.0, left), (-1.0, other)]) {
      (double, double) tx((double, double) p) => g.texel(p.$1, p.$2);
      face(
        [for (final (u, v) in top) _g(u, v, x + side * half)],
        own,
        inside: inside,
        texels: [for (final p in top) tx(p)],
        dented: true,
      );
      for (var i = 0; i < n && bevel > 0; i++) {
        final j = (i + 1) % n;
        final a = outline[i], b = outline[j];
        final c = top[j], d = top[i];
        final (mu, mv) = ((c.$1 + d.$1) / 2, (c.$2 + d.$2) / 2);
        final (iu, iv) = (-(b.$2 - a.$2), b.$1 - a.$1);
        quad(
          [
            _g(a.$1, a.$2, x + side * edge),
            _g(b.$1, b.$2, x + side * edge),
            _g(c.$1, c.$2, x + side * half),
            _g(d.$1, d.$2, x + side * half),
          ],
          [tx(a), tx(b), tx(c), tx(d)],
          _g(mu + iu, mv + iv, x),
        );
      }
    }
    for (var i = 0; i < n; i++) {
      if (open.contains(i)) continue;
      final j = (i + 1) % n;
      final (a, b) = (outline[i], outline[j]);
      final (iu, iv) = (-(b.$2 - a.$2), b.$1 - a.$1);
      final (ra, rb) = (rim[i], rim[j]);
      quad(
        [
          _g(a.$1, a.$2, x + edge),
          _g(b.$1, b.$2, x + edge),
          _g(b.$1, b.$2, x - edge),
          _g(a.$1, a.$2, x - edge),
        ],
        [
          left.texel(ra.$1, ra.$2),
          left.texel(rb.$1, rb.$2),
          left.texel(rb.$1, rb.$2),
          left.texel(ra.$1, ra.$2),
        ],
        _g((a.$1 + b.$1) / 2 + iu, (a.$2 + b.$2) / 2 + iv, x),
      );
    }
  }

  /// A strap of metal along [path], [thick] deep and [half] wide each way.
  void strap(List<(double, double)> path, double thick, double half, int own) {
    final n = path.length;
    var along = 0.0;
    final far = [0.0];
    for (var i = 1; i < n; i++) {
      final dx = path[i].$1 - path[i - 1].$1, dy = path[i].$2 - path[i - 1].$2;
      along += math.sqrt(dx * dx + dy * dy);
      far.add(along);
    }
    final g = panel(0, 0, along, 2 * half, (g) {
      g
        ..fill(own, _Finish.metal)
        ..wear([(0, 0), (along, 0), (along, 2 * half), (0, 2 * half)], 1);
    });
    // (Its other side at each place: the mitre of the two sides there.)
    final inner = <(double, double)>[];
    for (var i = 0; i < n; i++) {
      final a = path[math.max(0, i - 1)], b = path[math.min(n - 1, i + 1)];
      final dx = b.$1 - a.$1, dy = b.$2 - a.$2;
      final l = math.sqrt(dx * dx + dy * dy);
      inner.add((path[i].$1 - dy / l * thick, path[i].$2 + dx / l * thick));
    }
    for (var i = 0; i + 1 < n; i++) {
      final a = path[i], b = path[i + 1], c = inner[i + 1], d = inner[i];
      final mid = _g(
        (a.$1 + b.$1 + c.$1 + d.$1) / 4,
        (a.$2 + b.$2 + c.$2 + d.$2) / 4,
      );
      for (final (p, q) in [(a, b), (d, c)]) {
        face(
          [
            _g(p.$1, p.$2, half),
            _g(q.$1, q.$2, half),
            _g(q.$1, q.$2, -half),
            _g(p.$1, p.$2, -half),
          ],
          own,
          inside: mid,
          texels: [
            g.texel(far[i], 2 * half),
            g.texel(far[i + 1], 2 * half),
            g.texel(far[i + 1], 0),
            g.texel(far[i], 0),
          ],
        );
      }
      for (final s in [1.0, -1.0]) {
        face(
          [
            _g(a.$1, a.$2, s * half),
            _g(b.$1, b.$2, s * half),
            _g(c.$1, c.$2, s * half),
            _g(d.$1, d.$2, s * half),
          ],
          own,
          inside: mid,
          texels: [
            g.texel(far[i], 0),
            g.texel(far[i + 1], 0),
            g.texel(far[i + 1], thick.abs()),
            g.texel(far[i], thick.abs()),
          ],
        );
      }
    }
  }

  /// A barrel from [ua] to [ub] at height [v], [sides] round; [mouth]: its
  /// end is an open muzzle; [tail]: its back end is one.
  void tube(
    double ua,
    double ub,
    double v,
    double r,
    int own,
    void Function(_GunPanel g) art, {
    int sides = 8,
    double? r2,
    bool mouth = false,
    bool glass = false,
    bool eyepiece = false,
    bool joined = false,
    bool tail = false,
    List<int> uses = const [],
  }) {
    final rb = r2 ?? r;
    // (Half way round in its picture: the other half the same, mirrored.)
    final round = math.pi * r;
    final g = panel(ua, 0, ub, round, art, uses: uses);
    (double, double) at(int k, double rr) {
      final a = (k + 0.5) * 2 * math.pi / sides;
      return (rr * math.sin(a), v + rr * math.cos(a));
    }

    double down(int k) {
      final a = (k + 0.5) / sides;
      return round * (1 - 2 * (a > 0.5 ? 1 - a : a).clamp(0.0, 0.5));
    }

    final mid = _g((ua + ub) / 2, v);
    for (var k = 0; k < sides; k++) {
      final (x0, v0) = at(k, r);
      final (x1, v1) = at(k + 1, r);
      final (x2, v2) = at(k + 1, rb);
      final (x3, v3) = at(k, rb);
      face(
        [_g(ua, v0, x0), _g(ua, v1, x1), _g(ub, v2, x2), _g(ub, v3, x3)],
        own,
        inside: mid,
        texels: [
          g.texel(ua, down(k)),
          g.texel(ua, down((k + 1) % sides)),
          g.texel(ub, down((k + 1) % sides)),
          g.texel(ub, down(k)),
        ],
      );
    }
    // (Its ends: the front one unless another tube goes on from there, the
    // back one where an eye looks in.
    // Glass is the end itself, not a thing laid on it.)
    for (final (end, u, rr) in [
      if (!joined) (true, ub, rb),
      if (eyepiece || tail) (false, ua, r),
    ]) {
      final clear = glass || (!end && !tail);
      final cap = panel(-rr, -rr, rr, rr, uses: [if (clear) _gem], (g) {
        g.fill(own, _Finish.metal);
        if (clear) return _glassArt(g, rr * 0.86);
        g.each((u, v, c) {
          final d = math.sqrt(u * u + v * v) / rr;
          if (end ? !mouth : !tail) return _GunPanel.times(c, 0.9);
          if (d < 0.62) return _GunPanel.times(0xFF17141A, 0.5 + 0.5 * d);
          return _GunPanel.times(c, d < 0.74 ? 0.5 : 1.15);
        });
      });
      face(
        [for (var k = 0; k < sides; k++) _g(u, at(k, rr).$2, at(k, rr).$1)],
        own,
        inside: mid,
        texels: [
          for (var k = 0; k < sides; k++)
            cap.texel(at(k, rr).$1, at(k, rr).$2 - v),
        ],
      );
    }
  }
}

// ---- the guns

/// Two over two: up or down and left or right of the middle.
const _fourAt = [(1, 1), (1, -1), (-1, 1), (-1, -1)];

/// Where the other parts go on a body, in the gun's space.
class _GunSeat {
  const _GunSeat({
    required this.line,
    required this.front,
    required this.top,
    required this.rear,
    required this.fore,
    required this.back,
    required this.port,
    this.well,
    this.slides = false,
  });

  /// The barrel's height, and where it leaves the body.
  final double line, front;

  /// The body's top, and where on it the sights stand.
  final double top, rear, fore;

  /// Where a stock goes on (its middle), and the shells' port.
  final (double, double) back, port;

  /// Where a magazine goes in ahead of the grip (null: into the grip).
  final (double, double)? well;

  /// Its sights ride on its slide.
  final bool slides;
}

const _gunSeats = <String, _GunSeat>{
  'slide': _GunSeat(
    line: 0.095,
    front: 0.165,
    top: 0.112,
    rear: -0.035,
    fore: 0.147,
    // (Under its slide, which goes back over it.)
    back: (-0.05, 0.0545),
    port: (0.051, 0.1),
    slides: true,
  ),
  'revolver': _GunSeat(
    line: 0.102,
    front: 0.1,
    top: 0.122,
    rear: -0.012,
    fore: 0.07,
    // (Clear of the hammer.)
    back: (-0.046, 0.064),
    port: (0.045, 0.1),
  ),
  'box': _GunSeat(
    line: 0.09,
    front: 0.156,
    top: 0.118,
    rear: -0.04,
    fore: 0.14,
    back: (-0.064, 0.09),
    port: (0.075, 0.1),
    well: (0.122, 0.049),
  ),
  'receiver': _GunSeat(
    line: 0.1,
    front: 0.142,
    top: 0.116,
    rear: -0.03,
    fore: 0.12,
    back: (-0.062, 0.08),
    port: (0.075, 0.098),
    well: (0.118, 0.049),
  ),
  'hull': _GunSeat(
    line: 0.098,
    front: 0.25,
    top: 0.138,
    rear: 0.02,
    fore: 0.2,
    back: (-0.09, 0.09),
    port: (0.1, 0.11),
    well: (0.135, 0.0475),
  ),
};

/// A slide body's seat where its barrel stands on the frame.
_GunSeat _cutSeat(bool sideFed) => _GunSeat(
  line: 0.095,
  front: 0.1,
  top: 0.112,
  rear: -0.035,
  fore: 0.086,
  back: _gunSeats['slide']!.back,
  port: sideFed ? const (0.02, 0.1) : const (0.051, 0.1),
  slides: true,
);

/// [n] corners round ([cu], [cv]), [r] out.
List<(double, double)> _round(double cu, double cv, double r, int n) => [
  for (var k = 0; k < n; k++)
    (
      cu + r * math.cos((k + 0.5) * 2 * math.pi / n),
      cv + r * math.sin((k + 0.5) * 2 * math.pi / n),
    ),
];

(_Paint?, bool, WeaponColors) _buildGun(
  _Builder b,
  WeaponDesign d,
  WeaponColors colors,
) {
  b.gun.on = true;
  WeaponPart part(WeaponSlot s) => d.partAt(s)!;
  _Opts opts(WeaponSlot s) => _Opts(d, s, part(s));
  final body = opts(WeaponSlot.gunBody), barrel = opts(WeaponSlot.barrel);
  final wear = body.i('wear'), hurt = body.i('damage');
  final job = body.i('paintJob');
  final kind = part(WeaponSlot.gunBody).id;
  final barrelId = part(WeaponSlot.barrel).id;
  final mag = part(WeaponSlot.magazine).id;
  final sight = part(WeaponSlot.sights).id;
  // What does what. A pistol's barrel runs inside its slide, and shows as
  // the slide goes back: only a short one or a silencer comes out of its
  // front. Any other barrel stands on the frame itself, and the slide is a
  // short one working behind it. Rounds that come in from the side go into
  // a chamber of its own between the two, which stays still.
  final sideFed =
      const {'pan', 'bar', 'belt', 'hopper'}.contains(mag) ||
      (kind == 'slide' && mag == 'cartridge');
  // (Out to the left, not down.)
  final sideways = sideFed || (kind == 'revolver' && mag == 'cartridge');
  final cut =
      kind == 'slide' &&
      (sideFed || !const {'short', 'silencer'}.contains(barrelId));
  final slideEnd = !cut
      ? 0.165
      : sideFed
      ? 0.044
      : 0.098;
  // A revolver's cylinder is its magazine: another one takes its place in
  // the frame (but a belt, which feeds it).
  final cylinder = kind == 'revolver' && const {'none', 'belt'}.contains(mag);
  final seat = cut ? _cutSeat(sideFed) : _gunSeats[kind]!;
  final pivots = <String, Vector3>{};

  void made(WeaponSlot s, void Function() f, {String? role}) => b.with_(
    () => b.tagged(s, f, role: role),
    remap: _as(_gunOwn(part(s))!, opts(s).material()),
  );

  // The body's paint job, over its first colour.
  void paintJob(_GunPanel g, double u0, double u1, double v0, double v1) {
    if (job == 0) return;
    g.fill(
      _second,
      _Finish.core,
      gain: 0.7,
      where: (u, v) {
        final a = (u - u0) / (u1 - u0), h = (v - v0) / (v1 - v0);
        return switch (job) {
          1 => a + h * 0.12 > 0.56,
          2 => ((a * 7 + h * 0.8) % 1) < 0.32 && a > 0.4,
          _ =>
            a >
                0.62 -
                    0.3 *
                        math.pow(math.sin(h * math.pi * 2.5 + 0.6).abs(), 1.5),
        };
      },
    );
  }

  final jobUses = job == 0 ? const <int>[] : const [_second];
  const bodySlot = WeaponSlot.gunBody;

  // ---- what every body has: its guard and its trigger
  final fat = const [0.86, 1.0, 1.13][opts(WeaponSlot.gunGrip).i('girth')];
  void guard({double wide = 0.0065}) => b.strap(
    [
      const (0.094, 0.0505),
      const (0.09, 0.016),
      const (0.076, 0.002),
      const (0.044, -0.004),
      // (On the grip's front.)
      (0.0045 + 0.0205 * fat, 0.003),
    ],
    -0.0055,
    wide,
    _metal,
  );
  made(bodySlot, role: 'trigger', () {
    const shape = [
      (0.046, 0.0485),
      (0.052, 0.034),
      (0.062, 0.016),
      (0.067, 0.02),
      (0.06, 0.038),
      (0.06, 0.0485),
    ];
    pivots['trigger'] = _g(0.053, 0.0485);
    b.slab(shape, 0.0045, _gem, (g) {
      g
        ..fill(_gem, _Finish.metal, gain: 0.7)
        ..light(1.1, 0.75)
        ..wear(shape, math.min(wear, 1));
    });
  });
  void roundHammer(double cu, double cv, double r) =>
      made(bodySlot, role: 'hammer', () {
        pivots['hammer'] = _g(cu + r * 0.9, cv - r * 1.2);
        final ring = _round(cu, cv, r, 8);
        b.slab(ring, 0.0055, _metal, (g) {
          g
            ..fill(_metal, _Finish.metal)
            ..light(1.1, 0.8)
            ..each((u, v, c) {
              final x = u - cu, y = v - cv, d = math.sqrt(x * x + y * y) / r;
              if (d < 0.36) return 0xFF120F14;
              return d < 0.5 ? _GunPanel.times(c, y < 0 ? 1.4 : 0.5) : c;
            })
            ..wear(ring, math.min(wear, 2), wide: 0.003);
        });
      });

  // A knob on its left side that goes back with the bolt: every gun that
  // throws its cases out has something that opens it.
  void sideBolt(double u, double v, double half) =>
      made(bodySlot, role: 'bolt', () {
        pivots['bolt'] = _g(u, v, half + 0.006);
        b.with_(warp: (p) => p + Vector3(half + 0.007, 0, 0), () {
          final knob = [
            (u - 0.0065, v - 0.0065),
            (u + 0.0065, v - 0.0065),
            (u + 0.0085, v + 0.0065),
            (u - 0.0045, v + 0.0065),
          ];
          b.slab(knob, 0.007, _metal, bevel: 0.002, (g) {
            g
              ..fill(_metal, _Finish.metal)
              ..light(1.3, 0.7);
          });
        });
      });
  final cell = _gunAmmo(kind, barrelId, mag) == 'cell';

  // ---- the body
  switch (kind) {
    case 'slide':
      final frame = [
        (-0.058, 0.071),
        (-0.03, 0.049),
        (0.03, 0.047),
        (0.088, 0.051),
        if (cut) (0.1, 0.053) else (0.152, 0.055),
        if (cut) (0.1, 0.078) else (0.158, 0.078),
        (-0.05, 0.079),
      ];
      made(bodySlot, () {
        b.slab(frame, 0.0135, _metal, bevel: 0.0035, open: {5}, (g) {
          g
            ..fill(_metal, _Finish.plate, gain: 0.8)
            ..light(1.05, 0.72)
            ..seam([(0.094, 0.05), (0.094, 0.08)])
            ..pit(0.104, 0.0605, 0.142, 0.0655, floor: 0.35)
            ..wear(frame, wear)
            ..damage(hurt, 5)
            ..screw(0.076, 0.0655, 0.0052, a: 0.6)
            ..screw(-0.032, 0.066, 0.0042, a: -0.5);
        });
        guard();
        if (!sideFed) return;
        // (Under a cartridge only a tray: it lies open to be seen.)
        final roof = mag == 'cartridge' ? 0.0825 : 0.112;
        final chamber = [
          (0.046, 0.079),
          (0.1, 0.079),
          (0.1, roof),
          (0.046, roof),
        ];
        b.slab(
          chamber,
          0.0165,
          _metal,
          bevel: mag == 'cartridge' ? 0 : 0.004,
          open: {0},
          (g) {
            g
              ..fill(_metal, _Finish.metal)
              ..light(1.15, 0.7)
              ..seam([(0.053, 0.08), (0.053, 0.112)], dark: 0.4)
              ..wear(chamber, wear);
          },
        );
      });
      final slide = [
        (-0.052, 0.079),
        (slideEnd, 0.079),
        (slideEnd, 0.104),
        (slideEnd - 0.008, 0.112),
        (-0.046, 0.112),
        (-0.054, 0.1),
      ];
      void art(_GunPanel g, {bool port = false}) {
        g.fill(_main, _Finish.core, gain: 0.9);
        paintJob(g, -0.054, slideEnd, 0.079, 0.112);
        g.light(1.16, 0.74);
        // (Ribs to pull it back by.)
        for (var i = 0; i < 5; i++) {
          final u = -0.041 + i * 0.0085;
          g.seam([(u, 0.084), (u + 0.004, 0.106)], dark: 0.3);
        }
        // (A line of its other colour let into it, a step to the muzzle.)
        g
          ..fill(
            _second,
            _Finish.metal,
            where: (u, v) =>
                u > 0.004 && u < slideEnd - 0.043 && v > 0.0845 && v < 0.0885,
          )
          ..seam([(0.004, 0.0888), (slideEnd - 0.043, 0.0888)], dark: 0.4);
        if (!cut) {
          g
            ..seam([(0.129, 0.08), (0.136, 0.112)], dark: 0.25)
            ..seam([(0.142, 0.08), (0.149, 0.112)], dark: 0.45);
        }
        if (port) {
          final u = seat.port.$1 - (sideFed ? 0.018 : 0.021);
          g.pit(u, 0.094, u + 0.04, 0.1065, floor: 0.75, own: _metal);
        }
        g
          ..wear(slide, wear)
          ..damage(hurt, port ? 11 : 12);
      }

      made(bodySlot, role: 'slide', () {
        pivots['slide'] = _g(-0.05, 0.079);
        b.slab(
          slide,
          0.0165,
          _main,
          art,
          right: (g) => art(g, port: true),
          bevel: 0.0055,
          uses: const [_second],
        );
      });
      roundHammer(-0.0715, 0.098, 0.0165);
    case 'revolver':
      const frame = [
        (-0.056, 0.074),
        (-0.03, 0.049),
        (0.03, 0.047),
        (0.092, 0.051),
        (0.103, 0.064),
        (0.103, 0.12),
        (-0.004, 0.123),
        (-0.034, 0.108),
      ];
      // (A real window for the cylinder, which turns in it: the frame is
      // two halves round it, meeting over and under its middle.)
      const halves = [
        [
          (0.045, 0.0475),
          (0.045, 0.0575),
          (0.008, 0.0575),
          (0.008, 0.1165),
          (0.045, 0.1165),
          (0.045, 0.1218),
          (-0.004, 0.123),
          (-0.034, 0.108),
          (-0.056, 0.074),
          (-0.03, 0.049),
        ],
        [
          (0.045, 0.0575),
          (0.045, 0.0475),
          (0.092, 0.051),
          (0.103, 0.064),
          (0.103, 0.12),
          (0.045, 0.1218),
          (0.045, 0.1165),
          (0.083, 0.1165),
          (0.083, 0.0575),
        ],
      ];
      made(bodySlot, () {
        for (final (k, half) in halves.indexed) {
          b.slab(
            half,
            0.0145,
            _main,
            uses: jobUses,
            open: k == 0 ? const {0, 4} : const {0, 5},
            (g) {
              g.fill(_main, _Finish.core, gain: 0.9);
              paintJob(g, -0.056, 0.103, 0.047, 0.123);
              g
                ..light(1.14, 0.7, 0.123, 0.047)
                ..wear(frame, wear)
                ..damage(hurt, 6 + k)
                ..screw(0.0925, 0.0575, 0.0048, a: 0.7)
                ..screw(-0.022, 0.0905, 0.0052, a: -0.5)
                ..screw(-0.026, 0.0555, 0.0042, a: 0.2);
            },
          );
        }
        guard();
      });
      if (cylinder) {
        made(bodySlot, role: 'cylinder', () {
          pivots['cylinder'] = _g(0.045, 0.0875);
          b.tube(0.012, 0.079, 0.0875, 0.0285, _metal, sides: 8, (g) {
            const r = math.pi * 0.0285;
            g
              ..fill(_metal, _Finish.metal)
              ..each((u, v, c) {
                // (Six flutes, from the front half way back.)
                final a = (v / r * 3 + 0.5) % 1;
                final in_ =
                    (a - 0.5).abs() < 0.26 &&
                    u > 0.034 + 0.03 * (a - 0.5).abs();
                if (in_) return _GunPanel.times(c, a < 0.5 ? 0.42 : 0.7);
                return u < 0.02 ? _GunPanel.times(c, 0.8) : c;
              })
              ..seam([(0.021, 0), (0.021, r)], dark: 0.35)
              ..wear(const [
                (0.012, -1),
                (0.079, -1),
                (0.079, 1),
                (0.012, 1),
              ], wear);
          });
        });
      } else if (mag != 'cartridge') {
        // (The chamber that stands there for what comes in another way.)
        made(bodySlot, () {
          const block = [
            (0.012, 0.0595),
            (0.079, 0.0595),
            (0.079, 0.1155),
            (0.012, 0.1155),
          ];
          b.slab(block, 0.0125, _metal, (g) {
            g
              ..fill(_metal, _Finish.metal)
              ..light(1.1, 0.65)
              ..pit(0.03, 0.096, 0.066, 0.1095, floor: 0.35)
              ..wear(block, wear);
          });
        });
      }
      // (A big spur to pull back with the thumb.)
      made(bodySlot, role: 'hammer', () {
        pivots['hammer'] = _g(-0.03, 0.085);
        const spur = [
          (-0.047, 0.0885),
          (-0.0345, 0.1078),
          (-0.026, 0.1125),
          (-0.03, 0.128),
          (-0.056, 0.139),
          (-0.063, 0.131),
          (-0.047, 0.118),
          (-0.053, 0.1),
        ];
        b.slab(spur, 0.0055, _metal, (g) {
          g
            ..fill(_metal, _Finish.metal)
            ..light(1.2, 0.75);
          for (var i = 0; i < 3; i++) {
            final u = -0.058 + i * 0.006;
            g.seam([(u, 0.13), (u + 0.003, 0.14)], dark: 0.4);
          }
          g.wear(spur, wear, wide: 0.003);
        });
      });
    case 'box':
      const shell = [
        (-0.064, 0.062),
        (-0.03, 0.049),
        (0.156, 0.049),
        (0.156, 0.11),
        (0.148, 0.118),
        (-0.056, 0.118),
        (-0.064, 0.11),
      ];
      void art(_GunPanel g, {bool port = false}) {
        g.fill(_main, _Finish.plate, gain: 1.1);
        paintJob(g, -0.064, 0.156, 0.049, 0.118);
        g
          ..light(1.12, 0.7)
          // (Pressed sheet: a long rib, a seam, the well's collar.)
          ..seam([(-0.05, 0.079), (0.094, 0.079)], dark: 0.35)
          ..seam([(0.096, 0.05), (0.096, 0.118)], dark: 0.35)
          ..pit(0.106, 0.058, 0.146, 0.071, floor: 0.5)
          ..fill(
            _second,
            _Finish.core,
            where: (u, v) => u > -0.046 && u < -0.03 && v > 0.085 && v < 0.112,
          );
        for (var i = 0; i < 3; i++) {
          g.pit(-0.02 + i * 0.012, 0.09, -0.014 + i * 0.012, 0.108, floor: 0.3);
        }
        if (port) {
          g.pit(0.05, 0.088, 0.092, 0.107, floor: 0.8, own: _metal);
        } else {
          g.seam([(0.03, 0.098), (0.09, 0.098)], dark: 0.2, width: 2);
        }
        g
          ..wear(shell, wear)
          ..damage(hurt, port ? 31 : 32)
          ..screw(0.126, 0.099, 0.0055, a: 0.5)
          ..screw(0.012, 0.064, 0.005, a: -0.6)
          ..screw(-0.044, 0.069, 0.0045, a: 1);
      }

      made(bodySlot, () {
        b.slab(
          shell,
          0.0195,
          _main,
          art,
          right: (g) => art(g, port: true),
          bevel: 0.0045,
          uses: const [_second, _metal],
        );
        // (A wire guard.)
        guard(wide: 0.0035);
      });
      // (Under a glass sight its knob is on the side.)
      if (const {'dot', 'scope', 'longScope'}.contains(sight)) {
        sideBolt(0.036, 0.1, 0.0195);
        break;
      }
      made(bodySlot, role: 'bolt', () {
        pivots['bolt'] = _g(0.03, 0.118);
        const knob = [
          (0.02, 0.118),
          (0.04, 0.118),
          (0.043, 0.131),
          (0.017, 0.131),
        ];
        b.slab(knob, 0.0075, _metal, open: {0}, (g) {
          g
            ..fill(_metal, _Finish.metal)
            ..light(1.25, 0.6);
        });
      });
    case 'receiver':
      const shell = [
        (-0.066, 0.07),
        (-0.036, 0.049),
        (0.142, 0.049),
        (0.142, 0.111),
        (0.134, 0.116),
        (-0.02, 0.116),
        (-0.058, 0.096),
      ];
      void art(_GunPanel g, {bool port = false}) {
        g.fill(_main, _Finish.core, gain: 0.9);
        paintJob(g, -0.066, 0.142, 0.049, 0.116);
        g
          ..light(1.14, 0.7)
          ..seam([(-0.05, 0.066), (0.142, 0.066)], dark: 0.4)
          ..seam([(-0.02, 0.066), (-0.034, 0.108)], dark: 0.4);
        if (port) {
          g.pit(0.048, 0.086, 0.104, 0.106, floor: 0.75, own: _metal);
        }
        // (The loading port under it.)
        g
          ..pit(0.094, 0.05, 0.136, 0.0585, floor: 0.2)
          ..wear(shell, wear)
          ..damage(hurt, port ? 41 : 42)
          ..screw(0.018, 0.0575, 0.0052, a: 0.4)
          ..screw(-0.04, 0.0805, 0.0055, a: -0.7)
          ..screw(0.124, 0.0755, 0.0045, a: 0.9);
      }

      made(bodySlot, () {
        b.slab(
          shell,
          0.0185,
          _main,
          art,
          right: (g) => art(g, port: true),
          bevel: 0.006,
          uses: [_metal, ...jobUses],
        );
        guard();
      });
      if (barrelId != 'pump') sideBolt(0.036, 0.098, 0.0185);
    case 'hull':
      const shell = [
        (-0.09, 0.066),
        (-0.036, 0.049),
        (0.17, 0.047),
        (0.25, 0.068),
        (0.25, 0.124),
        (0.17, 0.138),
        (-0.036, 0.138),
        (-0.09, 0.118),
      ];
      const seamA = [
        (-0.07, 0.092),
        (-0.01, 0.092),
        (0.012, 0.074),
        (0.112, 0.074),
        (0.138, 0.1),
        (0.226, 0.1),
      ];
      made(bodySlot, () {
        b.slab(
          shell,
          0.028,
          _main,
          bevel: 0.011,
          uses: const [_second, _gem, _metal],
          (g) {
            g.fill(_main, _Finish.core, gain: 0.8);
            paintJob(g, -0.09, 0.25, 0.047, 0.138);
            g
              // (Its nose and its shoulder in the other colour.)
              ..fill(
                _second,
                _Finish.core,
                gain: 0.8,
                where: (u, v) =>
                    u - (v - 0.09) * 0.7 > 0.186 ||
                    (v > 0.108 && u > -0.03 && u + v < 0.21),
              )
              ..light(1.16, 0.68)
              ..seam([(0.154, 0.04), (0.221, 0.14)], dark: 0.25)
              ..seam([(-0.03, 0.108), (0.102, 0.108), (0.075, 0.138)])
              ..seam([(-0.03, 0.108), (-0.03, 0.138)])
              ..seam([(-0.052, 0.05), (-0.052, 0.13)], dark: 0.4)
              ..pit(0.14, 0.108, 0.164, 0.114, floor: 0.2)
              ..pit(0.14, 0.119, 0.164, 0.125, floor: 0.2)
              ..glow(seamA, 0.003)
              ..wear(shell, wear)
              ..damage(hurt, 51)
              ..screw(-0.073, 0.0775, 0.0055, a: 0.5)
              ..screw(0.052, 0.0595, 0.0055, a: -0.4)
              ..screw(0.205, 0.0775, 0.0055, a: 1.1)
              ..screw(0.012, 0.1225, 0.0048, a: 0.2);
          },
        );
        guard(wide: 0.008);
      });
      if (!cell && barrelId != 'pump') sideBolt(0.036, 0.1, 0.028);
  }

  // ---- the barrel
  final long = barrel['length'];
  final from = seat.front, line = seat.line;
  double muzzle;
  // How far above the barrel's line its shots leave it.
  var rise = 0.0;
  Vector3? second;
  void steel(_GunPanel g) => g
    ..fill(_metal, _Finish.metal)
    ..light(1.15, 0.6);
  // (Where a barrel that runs inside a slide is first seen.)
  final inner = kind == 'slide' && !cut ? from - 0.042 : from;
  switch (barrelId) {
    case 'long':
      muzzle = from + 0.165 * long;
      made(WeaponSlot.barrel, () {
        // (A flat-sided barrel with a rib on it, in the body's colour.)
        final lug = [
          (from, line - 0.03),
          (muzzle - 0.05, line - 0.03),
          (muzzle - 0.028, line - 0.014),
          (muzzle - 0.006, line - 0.013),
          (muzzle - 0.006, line + 0.013),
          (muzzle - 0.012, line + 0.019),
          (from, line + 0.019),
        ];
        b.slab(lug, 0.0125, _main, bevel: 0.005, (g) {
          g
            ..fill(_main, _Finish.core, gain: 0.9)
            ..light(1.16, 0.66)
            ..seam([(from, line + 0.0125), (muzzle, line + 0.0125)], dark: 0.4)
            ..seam([(from, line - 0.0135), (muzzle - 0.03, line - 0.0135)]);
          for (var u = from + 0.02; u < muzzle - 0.04; u += 0.026) {
            g.pit(u, line - 0.025, u + 0.014, line - 0.019, floor: 0.25);
          }
          g
            ..wear(lug, wear)
            ..damage(hurt, 61);
        });
        b.tube(
          muzzle - 0.006,
          muzzle,
          line,
          0.0105,
          _metal,
          steel,
          mouth: true,
        );
      });
    case 'vented':
      muzzle = from + 0.15 * long;
      made(WeaponSlot.barrel, () {
        final end = muzzle - 0.022;
        b.tube(from, end, line, 0.0195, _metal, (g) {
          const r = math.pi * 0.0195;
          steel(g);
          final n = ((end - from) / 0.021).floor();
          for (final (row, k) in const [(0.25, 0.0), (0.5, 0.5), (0.75, 0.0)]) {
            g.holes(from + 0.012 + k * 0.021, r * row, 0.021, n, 0.0056);
          }
          g.wear([(from, -1), (end, -1), (end, 1), (from, 1)], wear);
        });
        b.tube(end, muzzle, line, 0.0115, _metal, steel, mouth: true);
      });
    case 'pump':
      muzzle = from + 0.3 * long;
      final tubeEnd = muzzle - 0.05, low = line - 0.031;
      final held = tubeEnd - 0.03, free = tubeEnd - 0.014;
      made(WeaponSlot.barrel, () {
        // (Each stops at the band and goes on after it: nothing runs
        // through anything.)
        for (final (u0, u1) in [(from, held), (free, muzzle)]) {
          b.tube(u0, u1, line, 0.0135, _metal, mouth: u1 == muzzle, (g) {
            steel(g);
            g
              ..seam([(muzzle - 0.012, 0), (muzzle - 0.012, 1)], dark: 0.4)
              ..wear([(u0, -1), (u1, -1), (u1, 1), (u0, 1)], wear);
          });
        }
        b.tube(from, held, low, 0.012, _metal, sides: 6, steel);
        b.tube(free, tubeEnd, low, 0.012, _metal, sides: 6, steel);
        // (The band that holds the two together.)
        final band = [
          (tubeEnd - 0.03, low - 0.016),
          (tubeEnd - 0.014, low - 0.016),
          (tubeEnd - 0.014, line + 0.017),
          (tubeEnd - 0.03, line + 0.017),
        ];
        b.slab(band, 0.0165, _metal, bevel: 0.006, steel);
      });
      final pa = from + 0.05, pb = math.min(from + 0.175, tubeEnd - 0.045);
      b.tagged(WeaponSlot.barrel, role: 'pump', () {
        pivots['pump'] = _g((pa + pb) / 2, low);
        second = _g((pa + pb) / 2, low - 0.004);
        b.tube(pa, pb, low - 0.003, 0.0215, _second, sides: 8, (g) {
          const r = math.pi * 0.0215;
          g.fill(_second, _Finish.core, gain: 0.8);
          for (var u = pa + 0.012; u < pb - 0.006; u += 0.0135) {
            g
              ..seam([(u, 0), (u, r)], dark: 0.3, width: 2)
              ..seam([(u + 0.005, 0), (u + 0.005, r)], dark: 0.75);
          }
          g
            ..light(1.12, 0.7)
            ..wear([(pa, -1), (pb, -1), (pb, 1), (pa, 1)], wear);
        });
      });
    case 'spinning':
      // (Six barrels round a rod, held by two plates; the top one fires,
      // and they turn on by one each shot.)
      muzzle = from + 0.17 * long;
      const out = 0.0215;
      rise = out;
      final (p0, p1) = (from + 0.004, muzzle - 0.034);
      b.tagged(WeaponSlot.barrel, role: 'barrels', () {
        pivots['barrels'] = _g(from, line);
        b.with_(remap: _as(_metal, opts(WeaponSlot.barrel).material()), () {
          for (final (u0, u1, mouth) in [
            (from, p0, false),
            (p0 + 0.012, p1, false),
            (p1 + 0.012, muzzle, true),
          ]) {
            for (var k = 0; k < 6; k++) {
              final a = k * math.pi / 3;
              final off = _g(0, out * math.cos(a), out * math.sin(a));
              b.with_(warp: (p) => p + off, () {
                b.tube(u0, u1, line, 0.0078, _metal, sides: 5, mouth: mouth, (
                  g,
                ) {
                  steel(g);
                  if (!mouth) return;
                  g.fill(
                    _gem,
                    _Finish.metal,
                    gain: 0.8,
                    where: (u, v) => u > muzzle - 0.009,
                  );
                }, uses: [if (mouth) _gem]);
              });
            }
          }
          b.tube(p0 + 0.012, p1, line, 0.0095, _metal, sides: 6, steel);
          for (final u in [p0, p1]) {
            b.tube(u, u + 0.012, line, 0.0325, _second, sides: 12, (g) {
              g
                ..fill(_second, _Finish.core, gain: 0.8)
                ..light(1.15, 0.7)
                ..seam([(u + 0.006, 0), (u + 0.006, 1)], dark: 0.5);
            });
          }
        });
      });
    case 'silencer':
      muzzle = from + 0.155 * long;
      made(WeaponSlot.barrel, () {
        b.tube(from, from + 0.014, line, 0.0115, _metal, steel);
        b.tube(from + 0.014, muzzle, line, 0.0185, _metal, mouth: true, (g) {
          const r = math.pi * 0.0185;
          steel(g);
          g.fill(
            _second,
            _Finish.core,
            gain: 0.8,
            where: (u, v) => u > from + 0.03 && u < from + 0.04,
          );
          for (final u in [from + 0.024, from + 0.046, muzzle - 0.012]) {
            g.seam([(u, 0), (u, r)], dark: 0.35);
          }
          g.wear([(from, -1), (muzzle, -1), (muzzle, 1), (from, 1)], wear);
        }, uses: const [_second]);
      });
    case 'flared':
      muzzle = from + 0.13 * long;
      final neck = muzzle - 0.052;
      // (Under the long nose of its own body; under the barrel on another.)
      second = part(WeaponSlot.gunBody).id == 'hull'
          ? _g(0.205, 0.058)
          : _g((from + neck) / 2, line - 0.019);
      made(WeaponSlot.barrel, () {
        b.tube(from, neck, line, 0.019, _metal, sides: 6, joined: true, (g) {
          steel(g);
          for (var u = from + 0.012; u < neck; u += 0.018) {
            g.glow([(u, 0), (u, 1)], 0.0022);
          }
        }, uses: const [_gem]);
        b.tube(neck, muzzle, line, 0.0205, _second, r2: 0.034, mouth: true, (
          g,
        ) {
          g
            ..fill(_second, _Finish.core, gain: 0.8)
            ..light(1.15, 0.7)
            ..seam([(neck + 0.012, 0), (neck + 0.012, 1)], dark: 0.3)
            ..glow([(muzzle - 0.012, 0), (muzzle - 0.012, 1)], 0.0026)
            ..wear([(neck, -1), (muzzle, -1), (muzzle, 1), (neck, 1)], wear);
        }, uses: const [_gem]);
      });
    case 'fan':
      // (Four short barrels spread like a hand's fingers, all fired at
      // once, out of one block.)
      muzzle = from + 0.02 + 0.095 * long;
      made(WeaponSlot.barrel, () {
        final block = [
          (from, line - 0.017),
          (from + 0.026, line - 0.014),
          (from + 0.026, line + 0.014),
          (from, line + 0.017),
        ];
        b.slab(block, 0.026, _second, bevel: 0.004, open: {3}, (g) {
          g
            ..fill(_second, _Finish.core, gain: 0.8)
            ..light(1.15, 0.7)
            ..wear(block, wear);
        });
        final up = _g(0, 1);
        for (var k = 0; k < 4; k++) {
          final turn = (k - 1.5) * 13 * math.pi / 180;
          // (All end on one line across.)
          final l =
              (muzzle - from - 0.02 - 0.0118 * math.sin(turn).abs()) /
              math.cos(turn);
          final q = Quaternion.axisAngle(up, turn);
          final at = _g(from + 0.02, line, (k - 1.5) * 0.0125);
          final zero = _g(0, line);
          b.with_(warp: (p) => at + q.rotated(p - zero), () {
            b.tube(0, l - 0.012, line, 0.0078, _metal, sides: 6, joined: true, (
              g,
            ) {
              steel(g);
              g.fill(
                _second,
                _Finish.metal,
                where: (u, v) => u > l * 0.5 && u < l * 0.5 + 0.005,
              );
            }, uses: const [_second]);
            b.tube(
              l - 0.012,
              l,
              line,
              0.0078,
              _metal,
              sides: 6,
              r2: 0.0118,
              mouth: true,
              steel,
            );
          });
        }
      });
    case 'four':
      // (Two over two, all fired at once.)
      muzzle = from + 0.012 + 0.09 * long;
      made(WeaponSlot.barrel, () {
        final block = [
          (from, line - 0.0265),
          (from + 0.016, line - 0.0265),
          (from + 0.016, line + 0.0265),
          (from, line + 0.0265),
        ];
        b.slab(block, 0.026, _main, bevel: 0.004, open: {3}, (g) {
          g
            ..fill(_main, _Finish.core, gain: 0.9)
            ..light(1.15, 0.7)
            ..wear(block, wear);
        });
        for (final (dv, dx) in const [
          (0.0125, 0.0125),
          (0.0125, -0.0125),
          (-0.0125, 0.0125),
          (-0.0125, -0.0125),
        ]) {
          final off = _g(0, dv, dx);
          b.with_(warp: (p) => p + off, () {
            b.tube(from + 0.016, muzzle, line, 0.0122, _metal, mouth: true, (
              g,
            ) {
              steel(g);
              g
                ..fill(
                  _second,
                  _Finish.metal,
                  where: (u, v) =>
                      (u > from + 0.022 && u < from + 0.03) ||
                      (u > muzzle - 0.012 && u < muzzle - 0.004),
                )
                ..seam([(from + 0.031, 0), (from + 0.031, 1)], dark: 0.4)
                ..seam([(muzzle - 0.013, 0), (muzzle - 0.013, 1)], dark: 0.4);
            }, uses: const [_second]);
          });
        }
      });
    case 'holed':
      // (A flat shroud right through with round holes, the barrel's end
      // showing out of it.)
      muzzle = from + 0.17 * long;
      made(WeaponSlot.barrel, () {
        final end = muzzle - 0.012;
        final shroud = [
          (from, line - 0.021),
          (end - 0.014, line - 0.021),
          (end, line - 0.012),
          (end, line + 0.02),
          (from, line + 0.02),
        ];
        b.slab(shroud, 0.014, _main, bevel: 0.0045, open: {4}, (g) {
          g
            ..fill(_main, _Finish.core, gain: 0.9)
            ..light(1.16, 0.7);
          final n = ((end - from - 0.02) / 0.0235).floor();
          g
            ..holes(from + 0.016, line + 0.002, 0.0235, n, 0.0082)
            ..fill(
              _second,
              _Finish.core,
              gain: 0.8,
              where: (u, v) => v < line - 0.0145,
            )
            ..seam([(from, line - 0.0142), (end, line - 0.0142)], dark: 0.4)
            ..wear(shroud, wear)
            ..damage(hurt, 62);
        }, uses: const [_second]);
        b.tube(end, muzzle, line, 0.0105, _metal, steel, mouth: true);
      });
    case 'lit':
      // (A deep heavy housing, a lit line and a row of lit windows.)
      muzzle = from + 0.165 * long;
      made(WeaponSlot.barrel, () {
        final end = muzzle - 0.008;
        final house = [
          (from, line - 0.025),
          (end - 0.012, line - 0.025),
          (end, line - 0.015),
          (end, line + 0.022),
          (from, line + 0.022),
        ];
        b.slab(house, 0.0165, _main, bevel: 0.005, open: {4}, (g) {
          g
            ..fill(_main, _Finish.core, gain: 0.9)
            ..light(1.16, 0.7)
            ..seam([(from, line - 0.0195), (end, line - 0.0195)], dark: 0.4)
            ..glow([(from + 0.012, line + 0.007), (end, line + 0.007)], 0.0022);
          final lit = g.color(_gem);
          const step = 0.0155, wide = 0.0078;
          final n = ((end - from - 0.03) / step).floor();
          g
            ..each((u, v, c) {
              final k = ((u - from - 0.016) / step).floor();
              if (k < 0 || k >= n) return c;
              final x = u - from - 0.016 - k * step, y = v - line + 0.014;
              if (x > wide + 0.002 || y < -0.002 || y > 0.0135) return c;
              if (x < 0.002 || x > wide || y < 0 || y > 0.0115) {
                return _GunPanel.times(c, 0.35);
              }
              final heart =
                  (x - 0.002) > 0.0016 &&
                  x < wide - 0.0016 &&
                  y > 0.002 &&
                  y < 0.0095;
              return mixColor(lit, 0xFFFFFFFF, heart ? 0.6 : 0.08);
            })
            ..wear(house, wear)
            ..damage(hurt, 63)
            ..screw(from + 0.008, line + 0.0155, 0.0042, a: 0.7)
            ..screw(end - 0.012, line + 0.0155, 0.0042, a: -0.4);
        }, uses: const [_gem]);
        b.tube(end, muzzle, line, 0.0125, _metal, steel, mouth: true);
      });
    case 'prongs':
      // (Two lit blades out of one block: the shot jumps between them.)
      muzzle = from + 0.026 + 0.14 * long;
      made(WeaponSlot.barrel, () {
        final block = [
          (from, line - 0.027),
          (from + 0.012, line - 0.034),
          (from + 0.04, line - 0.031),
          (from + 0.026, line - 0.006),
          (from + 0.026, line + 0.006),
          (from + 0.04, line + 0.031),
          (from + 0.012, line + 0.034),
          (from, line + 0.027),
        ];
        b.slab(block, 0.0155, _main, bevel: 0.005, open: {7}, (g) {
          g
            ..fill(_main, _Finish.core, gain: 0.9)
            ..light(1.15, 0.7)
            ..glow([
              (from + 0.006, line - 0.022),
              (from + 0.013, line),
              (from + 0.006, line + 0.022),
            ], 0.0024)
            ..wear(block, wear);
        }, uses: const [_gem]);
        for (final s in [1.0, -1.0]) {
          final c = line + s * 0.0185, u0 = from + 0.034;
          final blade = [
            (u0, c - 0.006),
            (muzzle - 0.045, c - 0.006),
            (muzzle - 0.034, c - 0.0105),
            (muzzle, c),
            (muzzle - 0.034, c + 0.0105),
            (muzzle - 0.045, c + 0.006),
            (u0, c + 0.006),
          ];
          b.slab(blade, 0.0055, _gem, bevel: 0.0028, open: {6}, (g) {
            final lit = g.color(_gem);
            g.each((u, v, _) {
              final d = _GunPanel._toSeg(u, v, (u0, c), (muzzle - 0.012, c));
              return mixColor(
                0xFFFFFFFF,
                lit,
                (d / 0.0055 - 0.15).clamp(0.12, 1.0),
              );
            });
          });
        }
      });
    case 'coils':
      // (A lit rod through rings that get smaller to its end.)
      muzzle = from + 0.03 + 0.12 * long;
      made(WeaponSlot.barrel, () {
        const thin = 0.0085, n = 5;
        void lit(_GunPanel g) => g
          ..fill(_gem, _Finish.metal, gain: 0.3)
          ..each((u, v, c) => mixColor(c, 0xFFFFFFFF, 0.45));
        final step = (muzzle - from - 0.034) / n;
        var at = from;
        for (var k = 0; k < n; k++) {
          final u = from + 0.026 + k * step, wide = 0.0225 - k * 0.0019;
          b
            ..tube(at, u, line, thin, _gem, sides: 6, joined: true, lit)
            ..tube(
              u,
              u + 0.0045,
              line,
              thin,
              _second,
              r2: wide,
              joined: true,
              (g) => g
                ..fill(_second, _Finish.metal)
                ..light(0.9, 0.5),
            )
            ..tube(
              u + 0.0045,
              u + 0.01,
              line,
              wide,
              _second,
              r2: thin,
              joined: true,
              (g) => g
                ..fill(_second, _Finish.metal)
                ..light(1.25, 0.75),
            );
          at = u + 0.01;
        }
        b.tube(at, muzzle, line, 0.0115, _metal, steel, mouth: true);
      });
    case 'brake':
      // (Thick at the body, thin and grooved along, a slotted brake on its
      // end and a wooden fore end under it for the hand.)
      muzzle = from + 0.13 + 0.09 * long;
      second = kind == 'hull'
          ? _g(0.205, 0.058)
          : _g(from + 0.055, line - 0.0225);
      made(WeaponSlot.barrel, () {
        final neck = from + 0.034, end = muzzle - 0.038;
        b
          ..tube(from, neck, line, 0.0145, _metal, r2: 0.0098, joined: true, (
            g,
          ) {
            steel(g);
            g.seam([(from + 0.004, 0), (from + 0.004, 1)], dark: 0.35);
          })
          ..tube(neck, end, line, 0.0098, _metal, joined: true, (g) {
            steel(g);
            const half = math.pi * 0.0098;
            for (final row in const [0.3, 0.7]) {
              g.pit(
                neck + 0.012,
                half * row - 0.002,
                end - 0.01,
                half * row + 0.002,
                floor: 0.35,
              );
            }
          });
        final brake = [
          (end, line - 0.0125),
          (muzzle, line - 0.0125),
          (muzzle, line + 0.0125),
          (end, line + 0.0125),
        ];
        b.slab(brake, 0.0155, _second, bevel: 0.004, (g) {
          g
            ..fill(_second, _Finish.metal)
            ..light(1.15, 0.7);
          for (final u in [end + 0.007, end + 0.0175]) {
            g.pit(u, line - 0.0065, u + 0.006, line + 0.0065, floor: 0.12);
          }
          g.wear(brake, wear);
        });
        b.tube(
          muzzle,
          muzzle + 0.003,
          line,
          0.0085,
          _metal,
          steel,
          mouth: true,
        );
        muzzle += 0.003;
        final wood = [
          (from, line - 0.024),
          (from + 0.105, line - 0.0215),
          (from + 0.115, line - 0.0125),
          (from + 0.115, line - 0.007),
          (from, line - 0.007),
        ];
        b.slab(wood, 0.0165, _wrap, bevel: 0.005, open: {4}, (g) {
          g
            ..fill(_wrap, _Finish.wood, grain: 0)
            ..light(1.12, 0.65)
            ..wear(wood, wear);
        });
      });
    case 'ribbed':
      // (Thick, ringed all along to keep it cool, a cone on its end and a
      // carrying handle leant over to the side, out of the sights' way.)
      muzzle = from + 0.12 + 0.08 * long;
      second = kind == 'hull'
          ? _g(0.205, 0.058)
          : _g(from + 0.05, line - 0.0215);
      made(WeaponSlot.barrel, () {
        final end = muzzle - 0.03, last = end - 0.012;
        b
          ..tube(from, end, line, 0.0135, _metal, joined: true, steel)
          ..tube(end, muzzle, line, 0.0115, _second, r2: 0.0185, mouth: true, (
            g,
          ) {
            g
              ..fill(_second, _Finish.metal)
              ..light(1.15, 0.65)
              ..seam([(end + 0.006, 0), (end + 0.006, 1)], dark: 0.4);
          });
        final n = ((last - from - 0.012) / 0.0165).floor();
        for (var i = 0; i <= n; i++) {
          final u = from + 0.012 + (last - from - 0.012) / n * i;
          b.tube(u - 0.0035, u + 0.0035, line, 0.0205, _metal, tail: true, (g) {
            steel(g);
            g.wear([(u, -1), (u, 1)], math.min(wear, 2));
          });
        }
        // (Its handle: two posts and a grip.)
        final a = from + 0.028, z = a + 0.075;
        final mid = _g(0, line);
        final turn = Quaternion.axisAngle(_g(1, 0), -0.75);
        b.with_(warp: (p) => turn.rotated(p - mid) + mid, () {
          for (final u in [a, z - 0.008]) {
            final post = [
              (u, line + 0.0125),
              (u + 0.008, line + 0.0125),
              (u + 0.008, line + 0.046),
              (u, line + 0.046),
            ];
            b.slab(post, 0.0035, _metal, bevel: 0.001, open: {0}, steel);
          }
          final bar = [
            (a - 0.004, line + 0.046),
            (z + 0.004, line + 0.046),
            (z + 0.004, line + 0.0575),
            (a - 0.004, line + 0.0575),
          ];
          b.slab(bar, 0.0065, _wrap, bevel: 0.0025, (g) {
            g
              ..fill(_wrap, _Finish.leather, gain: 0.7)
              ..light(1.15, 0.7)
              ..wear(bar, math.min(wear, 2));
          });
        });
      });
    case 'rockets':
      // (A square box of four tubes on a collar, a small rocket in each:
      // all four, clipped together, are one piece of its own. They leave
      // together and are put in together.)
      final back = from + 0.02;
      muzzle = back + 0.105 + 0.03 * long;
      second = kind == 'hull'
          ? _g(0.205, 0.058)
          : _g(from + 0.055, line - 0.0345);
      made(WeaponSlot.barrel, () {
        b.tube(from, back + 0.002, line, 0.0145, _metal, joined: true, (g) {
          steel(g);
          g.seam([(from + 0.006, 0), (from + 0.006, 1)], dark: 0.4);
        });
        const wide = 0.0335;
        final box = [
          (back, line - wide),
          (muzzle, line - wide),
          (muzzle, line + wide),
          (back, line + wide),
        ];
        b.slab(box, wide, _main, bevel: 0.0045, uses: const [_second], (g) {
          g
            ..fill(_main, _Finish.core, gain: 0.9)
            ..light(1.15, 0.68)
            ..fill(
              _second,
              _Finish.core,
              gain: 0.8,
              where: (u, v) => u > muzzle - 0.026 && u < muzzle - 0.014,
            )
            ..seam([(back + 0.012, -1), (back + 0.012, 1)], dark: 0.4)
            ..seam([(back + 0.02, line), (muzzle - 0.03, line)], dark: 0.4);
          for (final u in [back + 0.006, muzzle - 0.006]) {
            for (final v in [line - 0.022, line + 0.022]) {
              g.screw(u, v, 0.0028);
            }
          }
          g
            ..wear(box, wear)
            ..damage(hurt, 67);
        });
        for (final (dv, dx) in _fourAt) {
          final off = _g(0, dv * 0.0158, dx * 0.0158);
          b.with_(warp: (p) => p + off, () {
            b.tube(
              muzzle - 0.002,
              muzzle + 0.005,
              line,
              0.0145,
              _metal,
              steel,
              mouth: true,
            );
          });
        }
      });
      muzzle += 0.005;
      b.tagged(WeaponSlot.barrel, role: 'rocket', () {
        pivots['rocket'] = _g(muzzle, line);
        void shell(_GunPanel g) => g
          ..fill(_second, _Finish.core, gain: 0.75)
          ..light(1.18, 0.62);
        for (final (dv, dx) in _fourAt) {
          final off = _g(0, dv * 0.0158, dx * 0.0158);
          b.with_(warp: (p) => p + off, () {
            b
              ..tube(
                muzzle - 0.05,
                muzzle + 0.022,
                line,
                0.0098,
                _metal,
                joined: true,
                tail: true,
                uses: const [_gem],
                (g) {
                  steel(g);
                  g.fill(
                    _gem,
                    _Finish.core,
                    gain: 0.7,
                    where: (u, v) => u > muzzle + 0.012,
                  );
                },
              )
              ..tube(
                muzzle + 0.022,
                muzzle + 0.036,
                line,
                0.0118,
                _second,
                joined: true,
                tail: true,
                shell,
              )
              ..tube(
                muzzle + 0.036,
                muzzle + 0.056,
                line,
                0.0118,
                _second,
                r2: 0.003,
                shell,
              );
          });
        }
        // (The clip that holds them.)
        final clip = [
          (muzzle + 0.003, line - 0.008),
          (muzzle + 0.01, line - 0.008),
          (muzzle + 0.01, line + 0.008),
          (muzzle + 0.003, line + 0.008),
        ];
        b.slab(clip, 0.008, _metal, bevel: 0.001, steel);
      });
    case 'twin':
      // (Two shotgun barrels side by side with a rib between them and a
      // wooden piece under for the hand: all of it tips down at the
      // body's front, and is loaded from behind.)
      muzzle = from + 0.13 + 0.075 * long;
      second = kind == 'hull'
          ? _g(0.205, 0.058)
          : _g(from + 0.05, line - 0.022);
      // (What shuts them behind stays on the body.)
      final plate = [
        (from - 0.003, line - 0.0135),
        (from + 0.004, line - 0.0135),
        (from + 0.004, line + 0.0135),
        (from - 0.003, line + 0.0135),
      ];
      made(WeaponSlot.barrel, () {
        b.slab(plate, 0.0255, _main, bevel: 0.0015, (g) {
          g
            ..fill(_main, _Finish.core, gain: 0.85)
            ..light(1.12, 0.72);
        });
      });
      b.tagged(WeaponSlot.barrel, role: 'tipping', () {
        pivots['tipping'] = _g(from + 0.02, line - 0.02);
        b.with_(remap: _as(_metal, opts(WeaponSlot.barrel).material()), () {
          for (final dx in const [gunTwinApart, -gunTwinApart]) {
            final off = _g(0, 0, dx);
            b.with_(warp: (p) => p + off, () {
              b.tube(
                from + 0.0045,
                muzzle,
                line,
                0.0122,
                _metal,
                mouth: true,
                tail: true,
                (g) {
                  steel(g);
                  g
                    ..fill(
                      _second,
                      _Finish.metal,
                      where: (u, v) =>
                          u < from + 0.017 ||
                          (u > muzzle - 0.012 && u < muzzle - 0.005),
                    )
                    ..seam([(from + 0.018, 0), (from + 0.018, 1)], dark: 0.4)
                    ..seam([
                      (muzzle - 0.013, 0),
                      (muzzle - 0.013, 1),
                    ], dark: 0.4);
                },
                uses: const [_second],
              );
            });
          }
          final rib = [
            (from + 0.0055, line + 0.004),
            (muzzle - 0.004, line + 0.004),
            (muzzle - 0.004, line + 0.0135),
            (from + 0.0055, line + 0.0135),
          ];
          b.slab(rib, 0.004, _metal, bevel: 0.001, steel);
          final wood = [
            (from + 0.012, line - 0.0225),
            (from + 0.1, line - 0.0205),
            (from + 0.11, line - 0.008),
            (from + 0.012, line - 0.008),
          ];
          b.slab(wood, 0.0195, _wrap, bevel: 0.006, (g) {
            g
              ..fill(_wrap, _Finish.wood, grain: 0)
              ..light(1.12, 0.65)
              ..wear(wood, wear);
          });
        });
      });
    case 'rocket':
      // (A launching tube, its rocket in the mouth of it: a piece of its
      // own, that leaves with the shot and is put in again from ahead.)
      muzzle = from + 0.17 + 0.03 * long;
      made(WeaponSlot.barrel, () {
        const wide = 0.0245;
        b.tube(from, muzzle - 0.016, line, wide, _metal, (g) {
          const half = math.pi * wide;
          g
            ..fill(_metal, _Finish.metal)
            ..fill(
              _wrap,
              _Finish.wood,
              grain: 0,
              where: (u, v) => u > from + 0.035 && u < from + 0.115,
            )
            ..light(1.15, 0.62);
          for (final u in [from + 0.012, from + 0.035, from + 0.115]) {
            g.seam([(u, 0), (u, half)], dark: 0.35);
          }
          g.wear(const [(0, -1), (1, -1), (1, 1), (0, 1)], wear);
        }, uses: const [_wrap]);
        b.tube(muzzle - 0.016, muzzle, line, 0.0285, _metal, mouth: true, (g) {
          steel(g);
          g.seam([(muzzle - 0.005, 0), (muzzle - 0.005, 1)], dark: 0.4);
        });
      });
      // (Under the long nose of the hull, or under the tube.)
      second = kind == 'hull'
          ? _g(0.205, 0.058)
          : _g(from + 0.05, line - 0.0225);
      b.tagged(WeaponSlot.barrel, role: 'rocket', () {
        pivots['rocket'] = _g(muzzle, line);
        void shell(_GunPanel g) => g
          ..fill(_second, _Finish.core, gain: 0.7)
          ..light(1.18, 0.62);
        // (Its motor, in the tube, then its head: a neck, a round belly
        // with a band on it and a fuse.)
        b
          ..tube(
            muzzle - 0.1,
            muzzle + 0.002,
            line,
            0.0165,
            _metal,
            joined: true,
            tail: true,
            steel,
          )
          ..tube(
            muzzle + 0.002,
            muzzle + 0.038,
            line,
            0.0165,
            _second,
            r2: 0.036,
            joined: true,
            shell,
          )
          ..tube(
            muzzle + 0.038,
            muzzle + 0.072,
            line,
            0.036,
            _second,
            r2: 0.0375,
            joined: true,
            uses: const [_gem],
            (g) {
              shell(g);
              g.fill(
                _gem,
                _Finish.core,
                gain: 0.7,
                where: (u, v) => u > muzzle + 0.047 && u < muzzle + 0.06,
              );
            },
          )
          ..tube(
            muzzle + 0.072,
            muzzle + 0.118,
            line,
            0.0375,
            _second,
            r2: 0.028,
            joined: true,
            shell,
          )
          ..tube(
            muzzle + 0.118,
            muzzle + 0.152,
            line,
            0.028,
            _second,
            r2: 0.0125,
            joined: true,
            shell,
          )
          ..tube(
            muzzle + 0.152,
            muzzle + 0.168,
            line,
            0.0125,
            _metal,
            r2: 0.007,
            steel,
          );
      });
    case 'popgun':
      // (A toy's: two turned lengths of painted wood, a cork in its end.)
      muzzle = from + 0.17 * long;
      made(WeaponSlot.barrel, () {
        final step = from + 0.075 * long, end = muzzle - 0.011;
        void rings(_GunPanel g, double u0, double u1, double r) {
          g.fill(_second, _Finish.wood, grain: 0);
          for (final (at, own) in [
            (u0 + 0.009, _gem),
            (u0 + 0.018, _main),
            (u1 - 0.013, _main),
          ]) {
            g
              ..fill(own, _Finish.core, where: (u, v) => (u - at).abs() < 0.003)
              ..seam([(at + 0.0035, 0), (at + 0.0035, 1)], dark: 0.6);
          }
          g
            ..light(1.15, 0.7)
            ..wear([(u0, -1), (u1, -1), (u1, 1), (u0, 1)], wear);
        }

        b.tube(from, step, line, 0.0205, _second, uses: const [_gem, _main], (
          g,
        ) {
          rings(g, from, step, 0.0205);
        });
        b.tube(step, end, line, 0.0165, _second, uses: const [_gem, _main], (
          g,
        ) {
          rings(g, step, end, 0.0165);
        });
        b.tube(end, muzzle, line, 0.0115, _wrap, r2: 0.0135, (g) {
          g
            ..fill(_wrap, _Finish.hide)
            ..light(1.3, 0.9);
        });
      });
    case 'beast':
      // (An animal's head, the barrel out between its jaws.)
      final l = 0.115 * long;
      muzzle = from + l + 0.012;
      made(WeaponSlot.barrel, () {
        final jaw = from + l * 0.34;
        void hide(_GunPanel g) => g
          ..fill(_main, _Finish.core, gain: 0.8)
          ..light(1.15, 0.68, line + 0.038, line - 0.034);
        void teeth(_GunPanel g, double v, double way) => g.each((u, pv, c) {
          final x = (u - jaw - 0.004) / 0.0105;
          if (x < 0 || u > from + l - 0.004) return c;
          final h = (pv - v) * way, k = (x % 1 - 0.5).abs() * 2;
          if (h > 0.0125 || h < 0) return c;
          return h < 0.0105 * (1 - k)
              ? 0xFFF1EBDC
              : h < 0.0125 * (1.15 - k)
              ? _GunPanel.times(c, 0.35)
              : c;
        });
        final head = [
          (from, line - 0.03),
          (jaw, line - 0.034),
          (jaw, line + 0.036),
          (from + 0.012, line + 0.038),
          (from, line + 0.03),
        ];
        b.slab(head, 0.025, _main, bevel: 0.007, open: {4}, (g) {
          hide(g);
          final (eu, ev) = (jaw - 0.011, line + 0.017);
          g
            ..each((u, v, c) {
              final x = (u - eu) / 0.0098, y = (v - ev) / 0.0072;
              final d = math.sqrt(x * x + y * y);
              // (A heavy brow, down to the front.)
              if (v > ev + 0.004 - (u - eu) * 0.35) {
                return d < 1.5 ? _GunPanel.times(c, 0.5) : c;
              }
              if (d > 1.25) return c;
              if (d > 1) return 0xFF121014;
              if (x.abs() < 0.24) return 0xFF121014;
              return _GunPanel.times(g.color(_gem), 1.25 - 0.4 * d);
            })
            ..seam(
              [
                (jaw - 0.002, line - 0.004),
                (jaw - 0.014, line - 0.009),
                (jaw - 0.02, line - 0.018),
              ],
              dark: 0.3,
              width: 2,
            )
            ..wear(head, math.min(wear, 1));
        }, uses: const [_gem]);
        final upper = [
          (jaw, line + 0.0112),
          (from + l, line + 0.0112),
          (from + l + 0.004, line + 0.021),
          (from + l - 0.006, line + 0.03),
          (jaw, line + 0.036),
        ];
        b.slab(upper, 0.021, _main, bevel: 0.006, open: {4}, (g) {
          hide(g);
          teeth(g, line + 0.0112, 1);
          g
            ..pit(
              from + l - 0.0085,
              line + 0.0215,
              from + l - 0.0035,
              line + 0.0245,
              floor: 0.1,
            )
            ..seam([
              (jaw + 0.006, line + 0.027),
              (from + l - 0.016, line + 0.0245),
            ], dark: 0.5);
        });
        final lower = [
          (jaw, line - 0.034),
          (from + l - 0.016, line - 0.0275),
          (from + l - 0.006, line - 0.0185),
          (from + l - 0.006, line - 0.0112),
          (jaw, line - 0.0112),
        ];
        b.slab(lower, 0.018, _main, bevel: 0.005, open: {4}, (g) {
          hide(g);
          teeth(g, line - 0.0112, -1);
        });
        b.tube(jaw, muzzle, line, 0.0108, _metal, steel, mouth: true);
        // (Its ears.)
        for (final x in [0.0145, -0.0145]) {
          final ear = [
            (from + 0.004, line + 0.0365),
            (from + 0.021, line + 0.0365),
            (from + 0.006, line + 0.057),
            (from - 0.004, line + 0.061),
          ];
          b.slab(ear, 0.0045, _second, x: x, open: {0}, (g) {
            g
              ..fill(_second, _Finish.core, gain: 0.8)
              ..light(1.2, 0.7);
          });
        }
      });
    default:
      muzzle = from + 0.014 * long;
      made(WeaponSlot.barrel, () {
        b.tube(from, muzzle, line, 0.0115, _metal, steel, mouth: true);
      });
  }

  // (In the slide the barrel is plain metal, whatever it is made of
  // outside: only seen as the slide goes back.)
  if (inner < from) {
    b.tagged(WeaponSlot.barrel, () {
      b.tube(inner, from, line, 0.0113, _metal, sides: 6, joined: true, steel);
    });
  }

  // ---- the grip
  final grip = part(WeaponSlot.gunGrip).id;
  final low = grip == 'stubby' ? -0.056 : -0.07;
  // (Curled: its butt swept back into a round, metal-capped.)
  final curled = grip == 'curled';
  final gripAt = [
    if (curled) ...[
      _onGrip(-0.05, -0.0425 * fat),
      _onGrip(-0.066, -0.0435 * fat),
      _onGrip(-0.0765, -0.026 * fat),
      _onGrip(-0.0765, -0.004 * fat),
      _onGrip(-0.062, 0.0155 * fat),
    ] else ...[
      _onGrip(low + 0.004, -0.03 * fat),
      _onGrip(low, 0.022 * fat),
    ],
    if (grip == 'moulded') ...[
      _onGrip(-0.036, 0.0165 * fat),
      _onGrip(-0.012, 0.023 * fat),
    ] else ...[
      _onGrip(-0.03, 0.0195 * fat),
      _onGrip(0.01, 0.022 * fat),
    ],
    _onGrip(0.0598, 0.0235),
    _onGrip(0.0438, -0.022),
    _onGrip(0.012, -0.0285 * fat),
    _onGrip(-0.03, (grip == 'stubby' || curled ? -0.029 : -0.0245) * fat),
  ];
  made(WeaponSlot.gunGrip, () {
    b.slab(
      gripAt,
      0.0185 * fat,
      _wrap,
      bevel: 0.0065,
      uses: [_metal, if (grip == 'moulded') _gem],
      (g) {
        final panel = _inset(gripAt, 0.0075);
        g.fill(
          _wrap,
          grip == 'wood' || curled ? _Finish.wood : _Finish.leather,
          gain: grip == 'wood' || curled ? 1 : 0.55,
          grain: math.pi / 2 - swordSlant,
        );
        final pu = _gunCos, pv = -_gunSin;
        if (const {'rubber', 'stubby', 'rings'}.contains(grip)) {
          // (Cut into little squares, or ribbed across.)
          g.each((u, v, c) {
            final t = u * _gunSin + v * _gunCos, s = u * pu + v * pv;
            if (s.abs() > 0.0155 || t > 0.034 || t < low + 0.012) return c;
            if (grip == 'stubby') {
              final k = ((t + 1) / 0.0098) % 1;
              return _GunPanel.times(c, k < 0.3 ? 0.35 : (k < 0.5 ? 1.3 : 1));
            }
            final a = ((t + s + 1) / 0.0082) % 1,
                e = ((t - s + 1) / 0.0082) % 1;
            return _GunPanel.times(
              c,
              a < 0.28 || e < 0.28 ? 0.45 : (a < 0.55 ? 1.25 : 1.05),
            );
          });
        }
        g.light(1.1, 0.72);
        if (grip != 'stubby' && !curled) {
          g.seam([...panel, panel.first], dark: 0.4);
        }
        g
          ..wear(gripAt, grip == 'wood' ? wear : math.min(wear, 1))
          ..damage(math.min(hurt, 2), 21);
        if (curled) {
          // (Its cap, and a flower on a winding stem let into the wood.)
          g
            ..fill(
              _metal,
              _Finish.metal,
              where: (u, v) => u * _gunSin + v * _gunCos < -0.0655,
            )
            ..inlay([
              for (var k = 0; k <= 12; k++)
                _onGrip(-0.05 + k * 0.0072, 0.009 * math.sin(k * 0.95) - 0.004),
            ], 0.0013);
          for (final (t, s) in const [(-0.028, -0.012), (0.004, 0.0085)]) {
            final (fu, fv) = _onGrip(t, s);
            g.each((u, v, c) {
              final x = u - fu, y = v - fv, d = math.sqrt(x * x + y * y);
              final petal = 0.0052 + 0.0016 * math.cos(math.atan2(y, x) * 5);
              if (d > petal) return c;
              return _GunPanel.times(g.color(_metal), d < 0.0018 ? 0.5 : 1.15);
            });
          }
        } else if (grip == 'moulded') {
          g.glow([_onGrip(-0.055, -0.004), _onGrip(0.03, -0.002)], 0.0024);
        } else {
          final (a, c) = _onGrip(low + 0.022, -0.004);
          final (e, f) = _onGrip(0.026, -0.002);
          g
            ..screw(a, c, 0.0055, a: 0.9)
            ..screw(e, f, 0.0055, a: -0.4);
        }
      },
    );
  });

  if (grip == 'rings') {
    // (Four rings for the fingers down its front, as one bar of metal: a
    // bump before each finger.)
    made(WeaponSlot.gunGrip, () {
      b.strap(
        [
          (0.046, -0.0038),
          for (final (t, s) in const [
            (-0.012, 0.0505),
            (-0.0215, 0.0455),
            (-0.031, 0.0505),
            (-0.043, 0.0505),
            (-0.0515, 0.0445),
            (-0.06, 0.0475),
            (-0.071, 0.0435),
          ])
            _onGrip(t, s),
          _onGrip(-0.0675, 0.021 * fat),
        ],
        -0.0062,
        0.0085,
        _metal,
      );
    });
  }

  // ---- the magazine: in its well ahead of the guard, or in the grip
  // (Where rounds from the side go in.)
  final feed = cut
      ? 0.074
      : kind == 'revolver'
      ? 0.045
      : seat.port.$1 + 0.032;
  if (mag == 'pan') {
    // A round drum on the left side, its rounds lying round it like a
    // clock's hours (shells come out on the right).
    final x =
        const {'slide': 0.0185, 'revolver': 0.0165, 'hull': 0.0285}[kind] ??
        0.0225;
    final (cu, cv) = (feed, math.min(seat.port.$2, 0.094));
    made(WeaponSlot.magazine, role: 'magazine', () {
      pivots['magazine'] = _g(cu, cv, x);
      final ring = _round(cu, cv, 0.053, 12);
      b.slab(
        ring,
        0.0115,
        x: x + 0.0115,
        _metal,
        bevel: 0.004,
        uses: const [_second, _wrap],
        (g) {
          g
            ..fill(_metal, _Finish.plate)
            ..light(1.12, 0.72);
          g.each((u, v, c) {
            final du = u - cu, dv = v - cv;
            final d = math.sqrt(du * du + dv * dv);
            if (d < 0.0185 || d > 0.0465) return c;
            // (Fourteen rounds, their noses in.)
            const n = 14;
            final a = (math.atan2(dv, du) / (2 * math.pi) * n + n) % 1 - 0.5;
            final off = a * 2 * math.pi / n * d;
            final wide = d < 0.0275 ? 0.0034 * (d - 0.0165) / 0.011 : 0.0036;
            if (off.abs() > wide) return _GunPanel.times(c, 0.35);
            final own = g.color(d < 0.0275 ? _wrap : _second);
            return _GunPanel.times(own, off > 0 ? 1.2 : 0.85);
          });
          g
            ..seam(_closed(_round(cu, cv, 0.0475, 16)), dark: 0.3)
            ..wear(ring, wear)
            ..screw(cu, cv, 0.0095, own: _second, a: 0.6);
        },
      );
    });
  } else if (mag == 'hopper') {
    // A glass jar stood on a pipe at its left side, lit balls loose in it:
    // they roll down the pipe into the chamber by their own weight.
    final x =
        const {'slide': 0.0185, 'revolver': 0.0165, 'hull': 0.0285}[kind] ??
        0.0225;
    final (cu, cv) = (feed, math.min(seat.port.$2, 0.094));
    final o = opts(WeaponSlot.magazine);
    final tint = clearTint(_glassIds[o.i('glass').clamp(0, 11)])!;
    // (How far out the pipe stands: the jar clear of the sights.)
    final out = x + 0.042;
    made(WeaponSlot.magazine, role: 'magazine', () {
      pivots['magazine'] = _g(cu, cv - 0.012, x);
      final ez = _g(0, 1), ex = Vector3(1, 0, 0);
      final f = _VFrame(_g(cu, cv, out), ex, ez.cross(ex), ez);
      // The arm into the chamber.
      final arm = [
        (cu - 0.013, cv - 0.013),
        (cu + 0.013, cv - 0.013),
        (cu + 0.013, cv + 0.011),
        (cu - 0.013, cv + 0.011),
      ];
      b.slab(arm, (out - 0.009 - x) / 2, x: (x + out - 0.009) / 2, _metal, (g) {
        g
          ..fill(_metal, _Finish.plate)
          ..light(1.12, 0.75)
          ..wear(arm, wear);
      });
      // The pipe, its cap below, a collar, the funnel the jar sits in.
      _vLathe(
        b,
        f,
        const [
          (-0.036, 0.0095),
          (-0.033, 0.0135),
          (0.014, 0.0135),
          (0.03, 0.029),
          (0.036, 0.0315),
          (0.041, 0.0315),
        ],
        8,
        _metal,
      );
      _vLathe(b, f, const [(-0.021, 0.0155), (-0.017, 0.0155)], 8, _second);
      const lo = 0.0415, hi = 0.106;
      // The balls: ring on ring, each lying in the gaps of the one below.
      final rings = (1 + o['fill'] * 2.6).floor().clamp(1, 3);
      for (var k = 0; k < rings; k++) {
        for (var i = 0; i < 5; i++) {
          final a = (i + k * 0.5) * 2 * math.pi / 5;
          const r = 0.0112;
          final z = lo + 0.0116 + k * 0.0178;
          _vLathe(
            b,
            _VFrame(
              f.at(0.0188 * math.cos(a), 0.0188 * math.sin(a), 0),
              f.ex,
              f.ey,
              f.ez,
            ),
            [
              (z - r, r * 0.35),
              (z - r * 0.5, r * 0.88),
              (z + r * 0.5, r * 0.88),
              (z + r, r * 0.35),
            ],
            6,
            (i + k) % 3 == 1 ? _second : _gem,
          );
        }
      }
      _vLathe(
        b,
        f,
        const [
          (lo, 0.0295),
          (lo + 0.008, 0.0345),
          (hi - 0.012, 0.0345),
          (hi, 0.0245),
        ],
        8,
        _clearBase + clearTints.indexOf(tint),
        capLo: false,
        capHi: false,
      );
      // Its lid, a knob to lift it by.
      _vLathe(
        b,
        f,
        const [
          (hi - 0.001, 0.0265),
          (hi + 0.006, 0.0265),
          (hi + 0.0085, 0.0215),
          (hi + 0.0085, 0.0065),
          (hi + 0.0145, 0.0075),
        ],
        8,
        _metal,
      );
    });
  } else if (mag == 'cartridge') {
    // One of the vapes' cartridges, lit: lying in the chamber ahead of a
    // slide or where a cylinder would be, standing under a long gun.
    final o = opts(WeaponSlot.magazine);
    final id = _gnCartShapes[o.i('shape').clamp(0, _gnCartShapes.length - 1)];
    final well = seat.well;
    // (Where its foot is, how long the room for it is and how wide.)
    final (cu, cv, room, wide) = switch (kind) {
      'slide' => (0.0465, line + 0.0025, 0.053, 0.0145),
      'revolver' => (0.0125, 0.087, 0.066, 0.0225),
      _ => (well!.$1, well.$2 + 0.0005, 0.076, 0.0195),
    };
    final lying = kind == 'slide' || kind == 'revolver';
    final ez = lying ? _g(1, 0) : _g(0, -1), ex = Vector3(1, 0, 0);
    final foot = _g(cu, cv);
    final tint = clearTint(_glassIds[o.i('glass').clamp(0, 11)])!;
    made(WeaponSlot.magazine, role: 'magazine', () {
      pivots['magazine'] = lying ? _g(cu + room / 2, cv) : foot;
      _vapeCart(
        b,
        _VFrame(foot, ex, ez.cross(ex), ez),
        id,
        math.min(wide / _cartBulge(id), 0.0165),
        room -
            (id == 'tank'
                ? 0.018
                : id == 'heart'
                ? 0.0195
                : 0.0145),
        o['fill'],
        _clearBase + clearTints.indexOf(tint),
        false,
        closed: true,
        surface: o.i('surface'),
        inside: o.i('inside'),
      );
    });
  } else if (mag == 'belt') {
    // A box hung on the left side, a belt of rounds up out of it and in.
    final x =
        const {'slide': 0.0165, 'revolver': 0.0285, 'hull': 0.028}[kind] ??
        0.0195;
    final cu = feed + (kind == 'revolver' ? 0.022 : 0.008);
    final cv = math.min(seat.port.$2, 0.094);
    made(WeaponSlot.magazine, role: 'magazine', () {
      pivots['magazine'] = _g(cu, cv - 0.045, x);
      final box = [
        (cu - 0.034, cv - 0.078),
        (cu + 0.038, cv - 0.078),
        (cu + 0.038, cv - 0.026),
        (cu - 0.034, cv - 0.026),
      ];
      b.slab(
        box,
        0.021,
        x: x + 0.021,
        _metal,
        bevel: 0.004,
        uses: const [_second],
        (g) {
          g
            ..fill(_metal, _Finish.plate)
            ..fill(
              _second,
              _Finish.core,
              gain: 0.8,
              where: (u, v) => v > cv - 0.062 && v < cv - 0.054,
            )
            ..light(1.12, 0.72)
            ..seam([(cu - 0.034, cv - 0.035), (cu + 0.038, cv - 0.035)])
            ..pit(cu - 0.004, cv - 0.041, cu + 0.008, cv - 0.032, floor: 0.4)
            ..wear(box, wear)
            ..damage(math.min(hurt, 2), 91);
        },
      );
      for (final (dv, dx) in const [
        (-0.021, 0.024),
        (-0.0105, 0.0225),
        (-0.0005, 0.0175),
        (0.0065, 0.0095),
      ]) {
        b.with_(warp: (p) => p + Vector3(x + dx, 0, 0), () {
          b.tube(
            cu - 0.022,
            cu + 0.006,
            cv + dv,
            0.0052,
            _second,
            sides: 5,
            joined: true,
            (g) => g
              ..fill(_second, _Finish.metal)
              ..fill(
                _metal,
                _Finish.metal,
                where: (u, v) => u > cu - 0.012 && u < cu - 0.005,
              )
              ..light(1.25, 0.55),
            uses: const [_metal],
          );
          b.tube(
            cu + 0.006,
            cu + 0.022,
            cv + dv,
            0.0044,
            _wrap,
            sides: 5,
            r2: 0.0012,
            (g) => g
              ..fill(_wrap, _Finish.metal)
              ..light(1.3, 0.6),
          );
        });
      }
    });
  } else if (mag == 'bar') {
    // A bar of rounds lying across it, half out of each side: it goes in
    // and comes out to the left.
    final x =
        const {'slide': 0.0165, 'revolver': 0.0125, 'hull': 0.028}[kind] ??
        0.0185;
    final (cu, cv) = (
      feed,
      kind == 'revolver' ? 0.0875 : math.min(seat.port.$2, 0.094),
    );
    made(WeaponSlot.magazine, role: 'magazine', () {
      pivots['magazine'] = _g(cu, cv, x);
      const wide = 0.05, tall = 0.0185, deep = 0.0125;
      for (final s in [1.0, -1.0]) {
        // (Built across the gun: its own length turned to the side.)
        final near = s > 0 ? x : -x - wide;
        final block = [
          (near, -tall),
          (near + wide, -tall),
          (near + wide, tall),
          (near, tall),
        ];
        void art(_GunPanel g, {required bool back}) {
          g
            ..fill(_metal, _Finish.plate)
            ..light(1.15, 0.72);
          for (var k = 0; k < 3; k++) {
            final u = s * (x + 0.0095 + k * 0.0155);
            g.each((pu, pv, c) {
              final a = pu - u, d = math.sqrt(a * a + pv * pv);
              if (d > 0.0072) return c;
              if (d > 0.0056) return _GunPanel.times(c, pv < 0 ? 1.3 : 0.5);
              if (!back) {
                return d < 0.0034
                    ? _GunPanel.times(g.color(_wrap), 1.1 - d * 60)
                    : 0xFF141218;
              }
              if (d < 0.0016) return _GunPanel.times(g.color(_second), 0.45);
              return _GunPanel.times(g.color(_second), pv > 0 ? 1.2 : 0.95);
            });
          }
          for (final k in [0, 1]) {
            final u = s * (x + 0.01725 + k * 0.0155);
            g.seam([(u, -tall), (u, tall)], dark: 0.4);
          }
          g.wear(block, wear);
        }

        Vector3 across(Vector3 p) {
          final u = -p.y * _gunCos + p.z * _gunSin;
          final v = p.y * _gunSin + p.z * _gunCos;
          return _g(cu - p.x, cv + v, u);
        }

        b.with_(warp: across, () {
          b.slab(
            block,
            deep,
            _metal,
            bevel: 0.0035,
            uses: const [_second, _wrap],
            (g) => art(g, back: true),
            right: (g) => art(g, back: false),
          );
        });
      }
    });
  } else if (mag != 'none') {
    final well = seat.well;
    // (A place [t] down from the well's mouth and [s] ahead.)
    final (ou, ov) = well ?? _onGrip(low, -0.004);
    (double, double) at(double t, double s) => well == null
        ? (ou - t * _gunSin + s * _gunCos, ov - t * _gunCos - s * _gunSin)
        : (ou + s, ov - t);
    made(WeaponSlot.magazine, role: 'magazine', () {
      pivots['magazine'] = _g(ou, ov);
      switch (mag) {
        case 'curved':
          final n = 0.105 * opts(WeaponSlot.magazine)['length'];
          // (Curving on to the front as it goes down.)
          (double, double) bent(double t, double s) =>
              at(t * n - s * 0.32 * t, s + 0.34 * n * t * t);
          final shape = [
            bent(1, -0.017),
            bent(1.03, 0.019),
            bent(0.55, 0.018),
            at(0, 0.018),
            at(0, -0.017),
            bent(0.55, -0.0175),
          ];
          b.slab(shape, 0.0125, _metal, bevel: 0.0035, open: {3}, (g) {
            g
              ..fill(_metal, _Finish.metal)
              ..light(1.1, 0.75);
            for (final s in [-0.006, 0.007]) {
              g.seam([
                for (var k = 0; k <= 4; k++) bent(0.08 + k * 0.2, s),
              ], dark: 0.4);
            }
            g
              ..seam([bent(0.9, -0.02), bent(0.92, 0.022)], dark: 0.3)
              ..wear(shape, wear)
              ..damage(math.min(hurt, 2), 71);
          });
        case 'drum':
          final (cu, cv) = at(0.044, 0.004);
          final ring = _round(cu, cv, 0.046, 10);
          b.slab(ring, 0.021, _metal, bevel: 0.007, (g) {
            g
              ..fill(_metal, _Finish.plate)
              ..light(1.12, 0.72)
              ..seam(_closed(_round(cu, cv, 0.031, 12)), dark: 0.35);
            for (var k = 0; k < 6; k++) {
              final a = k * math.pi / 3;
              g.seam([
                (cu + 0.012 * math.cos(a), cv + 0.012 * math.sin(a)),
                (cu + 0.029 * math.cos(a), cv + 0.029 * math.sin(a)),
              ], dark: 0.5);
            }
            g
              ..wear(ring, wear)
              ..screw(cu, cv, 0.008, own: _second, a: 0.6);
          }, uses: const [_second]);
        case 'cell':
          final shape = [
            at(0.062, -0.02),
            at(0.062, 0.022),
            at(0, 0.026),
            at(0, -0.024),
          ];
          b.slab(
            shape,
            0.018,
            _metal,
            bevel: 0.005,
            open: {2},
            uses: const [_gem],
            (g) {
              g
                ..fill(_metal, _Finish.metal)
                ..light(1.1, 0.75);
              for (final t in [0.016, 0.03, 0.044]) {
                g.glow([at(t, -0.012), at(t, 0.014)], 0.0034);
              }
              g.wear(shape, wear);
            },
          );
        default:
          final foot = well == null && curled
              ? [
                  // (The plate under its round butt.)
                  at(0.0125, -0.026),
                  at(0.0125, 0.003),
                  at(0.0045, 0.011),
                  at(0.0045, -0.034),
                ]
              : well == null
              ? [
                  at(0.011, -0.028),
                  at(0.015, 0.032),
                  at(0.0015, 0.031),
                  at(-0.0025, -0.027),
                ]
              : [
                  at(0.024, -0.02),
                  at(0.028, 0.022),
                  at(0, 0.022),
                  at(0, -0.02),
                ];
          b.slab(foot, 0.0165, _metal, (g) {
            g
              ..fill(_metal, _Finish.metal)
              ..light(1.1, 0.7)
              ..wear(foot, wear);
          });
      }
    });
  }

  // ---- the stock
  final (bu, bv) = seat.back;
  switch (part(WeaponSlot.stock).id) {
    case 'wire':
      made(WeaponSlot.stock, () {
        b.strap(
          [
            (bu, bv + 0.016),
            (bu - 0.15, bv + 0.014),
            (bu - 0.162, bv + 0.006),
            (bu - 0.168, bv - 0.062),
            (bu - 0.156, bv - 0.068),
            (bu - 0.138, bv - 0.012),
            (bu, bv - 0.006),
          ],
          0.006,
          0.0055,
          _metal,
        );
      });
    case 'solid':
      made(WeaponSlot.stock, () {
        final shape = [
          (bu, bv - 0.02),
          (bu, bv + 0.02),
          (bu - 0.05, bv + 0.012),
          (bu - 0.2, bv + 0.018),
          (bu - 0.206, bv - 0.07),
          (bu - 0.19, bv - 0.074),
          (bu - 0.06, bv - 0.026),
        ];
        b.slab(shape, 0.0175, _wrap, bevel: 0.0065, open: {0}, (g) {
          g
            ..fill(_wrap, _Finish.wood, grain: 0.15)
            ..light(1.12, 0.7)
            ..fill(_metal, _Finish.metal, where: (u, v) => u < bu - 0.193)
            ..seam([(bu - 0.193, 0), (bu - 0.193, 0.2)], dark: 0.3)
            ..wear(shape, wear)
            ..damage(math.min(hurt, 2), 81)
            ..screw(bu - 0.022, bv - 0.002, 0.0055, a: 0.4);
        }, uses: const [_metal]);
      });
    case 'block':
      made(WeaponSlot.stock, () {
        final shape = [
          (bu, bv - 0.018),
          (bu, bv + 0.024),
          (bu - 0.158, bv + 0.034),
          (bu - 0.182, bv + 0.024),
          (bu - 0.188, bv - 0.058),
          (bu - 0.156, bv - 0.064),
          (bu - 0.092, bv - 0.022),
        ];
        b.slab(shape, 0.02, _wrap, bevel: 0.007, open: {0}, (g) {
          g
            ..fill(_wrap, _Finish.leather, gain: 0.5)
            ..fill(
              _second,
              _Finish.core,
              gain: 0.8,
              where: (u, v) => u < bu - 0.16 || v > bv + 0.02,
            )
            ..light(1.14, 0.7)
            ..seam([(bu - 0.16, 0), (bu - 0.16, 0.2)], dark: 0.3)
            ..seam([(bu, bv + 0.02), (bu - 0.16, bv + 0.02)], dark: 0.35)
            ..glow([(bu - 0.022, bv + 0.004), (bu - 0.136, bv + 0.004)], 0.0028)
            ..wear(shape, wear)
            ..damage(math.min(hurt, 2), 82);
        }, uses: const [_second, _gem]);
      });
    case 'thumbhole':
      // (A butt joined to the grip's foot as well, a hole between for the
      // hand.)
      made(WeaponSlot.stock, () {
        final (gu, gv) = _onGrip(low + 0.012, -0.03 * fat);
        for (final piece in [
          [
            (bu - 0.085, bv - 0.008),
            (bu, bv - 0.012),
            (bu, bv + 0.021),
            (bu - 0.085, bv + 0.021),
          ],
          [
            (bu - 0.188, bv - 0.07),
            (bu - 0.115, bv - 0.062),
            (bu - 0.085, bv - 0.008),
            (bu - 0.085, bv + 0.021),
            (bu - 0.18, bv + 0.021),
          ],
          [
            (gu, gv - 0.004),
            (gu + 0.003, gv + 0.014),
            (bu - 0.103, bv - 0.04),
            (bu - 0.115, bv - 0.062),
          ],
        ]) {
          b.slab(piece, 0.0165, _wrap, bevel: 0.005, (g) {
            g
              ..fill(_wrap, _Finish.leather, gain: 0.5)
              ..fill(
                _second,
                _Finish.core,
                gain: 0.8,
                where: (u, v) => u < bu - 0.165,
              )
              ..light(1.14, 0.75)
              ..seam([(bu - 0.165, -0.1), (bu - 0.165, 0.2)], dark: 0.3)
              ..glow([
                (bu - 0.115, bv + 0.002),
                (bu - 0.148, bv - 0.006),
                (bu - 0.148, bv - 0.04),
              ], 0.0024)
              ..wear(piece, math.min(wear, 2));
          }, uses: const [_second, _gem]);
        }
      });
    case 'shoulder':
      // (A tube back over the shoulder, open behind in a cone, with a pad
      // under it to rest there.)
      made(WeaponSlot.stock, () {
        final v = kind == 'slide' || kind == 'revolver' ? bv - 0.004 : bv;
        const wide = 0.0215;
        b.tube(bu - 0.205, bu, v, wide, _metal, joined: true, (g) {
          steel(g);
          for (final u in [bu - 0.012, bu - 0.19]) {
            g.seam([(u, 0), (u, 1)], dark: 0.35);
          }
          g.wear(const [(-1, -1), (1, -1), (1, 1), (-1, 1)], wear);
        });
        b.tube(
          bu - 0.245,
          bu - 0.205,
          v,
          0.032,
          _second,
          r2: wide,
          joined: true,
          tail: true,
          (g) {
            g
              ..fill(_second, _Finish.core, gain: 0.8)
              ..light(1.15, 0.65);
          },
        );
        final pad = [
          (bu - 0.16, v - 0.043),
          (bu - 0.085, v - 0.043),
          (bu - 0.07, v - wide + 0.002),
          (bu - 0.175, v - wide + 0.002),
        ];
        b.slab(pad, 0.0145, _wrap, bevel: 0.005, open: {2}, (g) {
          g
            ..fill(_wrap, _Finish.leather, gain: 0.55)
            ..light(1.12, 0.7)
            ..wear(pad, math.min(wear, 2));
        });
      });
    case 'wound':
      // (A thick wire wound round a rod between two collars, a lit pipe
      // along each side of it from one collar to the other, a pad behind.)
      made(WeaponSlot.stock, () {
        final v = kind == 'slide' || kind == 'revolver' ? bv - 0.004 : bv;
        final ez = _g(-1, 0), ex = Vector3(1, 0, 0);
        final f = _VFrame(_g(bu, v), ex, ez.cross(ex), ez);
        const near = 0.018, far = 0.134, turns = 9;
        const each = (far - near) / turns;
        _vLathe(
          b,
          f,
          const [(-0.004, 0.0195), (near - 0.004, 0.0215), (near, 0.0195)],
          8,
          _metal,
        );
        _vLathe(
          b,
          f,
          [
            for (var k = 0; k < turns; k++) ...[
              (near + each * k, 0.0125),
              (near + each * (k + 0.3), 0.0185),
              (near + each * (k + 0.7), 0.0185),
            ],
            (far, 0.0125),
          ],
          8,
          _second,
          capLo: false,
          capHi: false,
        );
        _vLathe(
          b,
          f,
          const [(far, 0.0195), (far + 0.004, 0.0215), (far + 0.016, 0.0195)],
          8,
          _metal,
        );
        for (final s in [1.0, -1.0]) {
          final x = s * 0.0262;
          b.rod(
            f.at(x, 0, near - 0.002),
            f.at(x, 0, far + 0.006),
            0.0042,
            _gem,
            sides: 6,
            tone: 0.15,
          );
          for (final z in [near - 0.008, far + 0.002]) {
            b.rod(
              f.at(x, 0, z),
              f.at(x, 0, z + 0.012),
              0.0062,
              _metal,
              sides: 6,
            );
          }
        }
        final pad = [
          (bu - 0.186, v - 0.066),
          (bu - 0.165, v - 0.068),
          (bu - 0.147, v - 0.022),
          (bu - 0.147, v + 0.022),
          (bu - 0.18, v + 0.026),
        ];
        b.slab(pad, 0.0175, _wrap, bevel: 0.006, (g) {
          g
            ..fill(_wrap, _Finish.leather, gain: 0.55)
            ..light(1.12, 0.7)
            ..wear(pad, math.min(wear, 2));
        });
      });
    case 'cutOut':
      // (A frame with nothing in it: a top bar, a strut, a butt.)
      made(WeaponSlot.stock, () {
        // (Its strut up to the top bar where the body ends in a narrow tang.)
        final tang = kind == 'slide';
        (double, double) at(double u, double v) => (bu + u, bv + v);
        for (final (k, bar) in [
          [
            at(-0.165, 0.008),
            at(0, 0.006),
            at(0, 0.022),
            at(-0.165, 0.022), //
          ],
          [
            at(-0.165, -0.055),
            at(0, tang ? -0.009 : -0.02),
            at(0, tang ? 0.006 : -0.005),
            at(-0.165, -0.038),
          ],
          [
            at(-0.09, tang ? -0.0178 : -0.0232),
            at(-0.077, tang ? -0.0143 : -0.0207),
            at(-0.077, 0.0072),
            at(-0.09, 0.0073),
          ],
          [
            at(-0.189, -0.064),
            at(-0.165, -0.066),
            at(-0.165, 0.023),
            at(-0.182, 0.023),
          ],
        ].indexed) {
          final own = k == 3 ? _wrap : _metal;
          b.slab(bar, k == 3 ? 0.0165 : 0.0105, own, bevel: 0.0025, (g) {
            g
              ..fill(own, k == 3 ? _Finish.leather : _Finish.metal, gain: 0.7)
              ..light(1.15, 0.7)
              ..wear(bar, math.min(wear, 2), wide: 0.003);
            if (k != 3) return;
            for (var v = -0.055; v < 0.018; v += 0.0085) {
              g.seam([at(-0.19, v), at(-0.172, v)], dark: 0.4);
            }
          });
        }
      });
    case 'hooked':
      // (A slim old butt, its metal end hollowed to the shoulder between
      // two horns.)
      made(WeaponSlot.stock, () {
        final wood = [
          (bu, bv - 0.02),
          (bu, bv + 0.02),
          (bu - 0.045, bv + 0.009),
          (bu - 0.186, bv + 0.014),
          (bu - 0.183, bv - 0.024),
          (bu - 0.186, bv - 0.068),
          (bu - 0.06, bv - 0.024),
        ];
        b.slab(wood, 0.0165, _wrap, bevel: 0.006, open: {0, 3, 4}, (g) {
          g
            ..fill(_wrap, _Finish.wood, grain: 0.17)
            ..light(1.14, 0.7)
            ..wear(wood, wear)
            ..damage(math.min(hurt, 2), 83);
          // (A plate let into its side.)
          final (pu, pv) = (bu - 0.125, bv - 0.016);
          g.each((u, v, c) {
            final d = (u - pu).abs() / 0.016 + (v - pv).abs() / 0.009;
            if (d > 1.15) return c;
            return _GunPanel.times(
              d > 1 ? c : g.color(_metal),
              d > 1 ? 0.5 : 1.1 - 0.3 * d,
            );
          });
        }, uses: const [_metal]);
        for (final horn in [
          [
            (bu - 0.186, bv + 0.014),
            (bu - 0.212, bv + 0.021),
            (bu - 0.197, bv - 0.004),
            (bu - 0.194, bv - 0.024),
            (bu - 0.183, bv - 0.024),
          ],
          [
            (bu - 0.183, bv - 0.024),
            (bu - 0.194, bv - 0.024),
            (bu - 0.198, bv - 0.05),
            (bu - 0.214, bv - 0.081),
            (bu - 0.186, bv - 0.068),
          ],
        ]) {
          b.slab(horn, 0.0165, _metal, (g) {
            g
              ..fill(_metal, _Finish.metal)
              ..light(1.2, 0.75)
              ..wear(horn, math.min(wear, 1));
          });
        }
      });
  }

  // ---- the sights
  final top = seat.top;
  // (On the slide they go back with it, but for a front one on the barrel
  // or the chamber.)
  final foreFixed =
      barrelId == 'twin' ||
      cut &&
          (sideFed ||
              const {
                'long',
                'pump',
                'holed',
                'lit',
                'rocket',
                'twin',
                'rockets',
                'brake',
                'ribbed',
              }.contains(barrelId));
  if (sight != 'none') {
    void stand({required bool fore}) => made(
      WeaponSlot.sights,
      role: fore && barrelId == 'twin'
          ? 'tipping'
          : seat.slides && !(fore && foreFixed)
          ? 'slide'
          : null,
      () {
        void plain(_GunPanel g) => g
          ..fill(_metal, _Finish.metal)
          ..light(1.2, 0.7);
        switch (sight) {
          case 'dot':
            final c = seat.rear + 0.02;
            b.slab(
              [
                (c - 0.018, top),
                (c + 0.018, top),
                (c + 0.014, top + 0.0098),
                (c - 0.014, top + 0.0098),
              ],
              0.0065,
              _metal,
              plain,
              open: {0, 2},
            );
            b.tube(
              c - 0.011,
              c + 0.011,
              top + 0.026,
              0.0175,
              _metal,
              plain,
              glass: true,
              eyepiece: true,
            );
          case 'longScope':
            // (Wide at both ends, knobs to set it by in the middle.)
            final a = seat.rear - 0.03, e = a + 0.185, v = top + 0.0305;
            const thin = 0.0125;
            for (final u in [a + 0.045, a + 0.108]) {
              b.slab(
                [
                  (u, top),
                  (u + 0.014, top),
                  (u + 0.014, v - thin + 0.0022),
                  (u, v - thin + 0.0022),
                ],
                0.008,
                _metal,
                plain,
                open: {0, 2},
              );
            }
            b
              ..tube(
                a,
                a + 0.034,
                v,
                0.0175,
                _metal,
                joined: true,
                sides: 6,
                (g) {
                  plain(g);
                  g.fill(
                    _second,
                    _Finish.core,
                    where: (u, v) => u > a + 0.006 && u < a + 0.013,
                  );
                },
                eyepiece: true,
                uses: const [_second],
              )
              ..tube(
                a + 0.034,
                a + 0.042,
                v,
                0.0175,
                _metal,
                r2: thin,
                joined: true,
                sides: 6,
                plain,
              )
              ..tube(
                a + 0.042,
                e - 0.056,
                v,
                thin,
                _metal,
                joined: true,
                sides: 6,
                plain,
              )
              ..tube(
                e - 0.056,
                e - 0.036,
                v,
                thin,
                _metal,
                r2: 0.0215,
                joined: true,
                sides: 6,
                plain,
              )
              ..tube(
                e - 0.036,
                e,
                v,
                0.0215,
                _metal,
                sides: 6,
                plain,
                glass: true,
              );
            for (final (up, side) in const [(true, 0.0), (false, -1.0)]) {
              final m = a + 0.083;
              final knob = [
                (m - 0.0075, up ? v + thin - 0.0025 : v - 0.0075),
                (m + 0.0075, up ? v + thin - 0.0025 : v - 0.0075),
                (m + 0.0075, up ? v + thin + 0.009 : v + 0.0075),
                (m - 0.0075, up ? v + thin + 0.009 : v + 0.0075),
              ];
              final off = _g(0, 0, side * (thin + 0.0035));
              b.with_(warp: (p) => p + off, () {
                b.slab(knob, up ? 0.0075 : 0.0055, _second, bevel: 0.002, (g) {
                  g
                    ..fill(_second, _Finish.metal)
                    ..light(1.2, 0.7);
                });
              });
            }
          case 'scope':
            final a = seat.rear - 0.012, e = a + 0.115;
            for (final u in [a + 0.026, e - 0.04]) {
              b.slab(
                [
                  (u, top),
                  (u + 0.014, top),
                  (u + 0.014, top + 0.0134),
                  (u, top + 0.0134),
                ],
                0.008,
                _metal,
                plain,
                open: {0, 2},
              );
            }
            final v = top + 0.026;
            b.tube(
              a,
              e - 0.03,
              v,
              0.0145,
              _metal,
              sides: 6,
              eyepiece: true,
              joined: true,
              uses: const [_second],
              (g) {
                plain(g);
                g.fill(
                  _second,
                  _Finish.core,
                  where: (u, v) => u > a + 0.012 && u < a + 0.02,
                );
              },
            );
            b.tube(
              e - 0.03,
              e,
              v,
              0.0145,
              _metal,
              sides: 6,
              plain,
              r2: 0.02,
              glass: true,
            );
          default:
            final front =
                const {
                  'long',
                  'pump',
                  'holed',
                  'lit',
                  'twin',
                  'rockets',
                  'brake',
                  'ribbed',
                  'rocket',
                }.contains(barrelId)
                ? (
                    muzzle - 0.026,
                    line +
                        (const {
                              'long': 0.019,
                              'holed': 0.02,
                              'lit': 0.022,
                              'rocket': 0.024,
                              'twin': 0.013,
                              'rockets': 0.0335,
                              'brake': 0.0125,
                              'ribbed': 0.0145,
                            }[part(WeaponSlot.barrel).id] ??
                            0.012),
                  )
                : (cut && !sideFed ? slideEnd - 0.014 : seat.fore, top);
            final r = seat.rear;
            for (final (shape, half) in [
              if (!fore)
                (
                  [
                    (r - 0.009, top),
                    (r + 0.009, top),
                    (r + 0.005, top + 0.008),
                    (r - 0.007, top + 0.008),
                  ],
                  0.009,
                ),
              if (fore == foreFixed)
                (
                  [
                    (front.$1 - 0.009, front.$2 - 0.0005),
                    (front.$1 + 0.009, front.$2 - 0.0005),
                    (front.$1 + 0.005, front.$2 + 0.01),
                    (front.$1, front.$2 + 0.01),
                  ],
                  0.0035,
                ),
            ]) {
              b.slab(shape, half, _metal, plain, open: {0});
            }
        }
      },
    );
    stand(fore: false);
    if (foreFixed && sight == 'post') stand(fore: true);
  }

  // ---- the extra
  // (Where something fixed under the barrel goes on, and how far up it
  // must reach to touch it.)
  final (hung, under, up) = switch (barrelId) {
    'pump' => (muzzle - 0.079, line - 0.0465, 0.001),
    'long' => (from, line - 0.0305, 0.001),
    'spinning' => (from + 0.005, line - 0.033, 0.003),
    'four' => (from, line - 0.027, 0.001),
    'holed' => (from, line - 0.0215, 0.001),
    'vented' => (from, line - 0.02, 0.002),
    'silencer' => (from + 0.016, line - 0.019, 0.002),
    'flared' => (from + 0.004, line - 0.035, 0.0175),
    'fan' => (from + 0.008, line - 0.0165, 0.002),
    'lit' => (from, line - 0.0255, 0.001),
    'twin' => (from + 0.012, line - 0.0235, 0.001),
    'rockets' => (from + 0.03, line - 0.0345, 0.001),
    'brake' => (from, line - 0.0245, 0.001),
    'ribbed' => (from + 0.012, line - 0.0215, 0.001),
    'rocket' => (from + 0.012, line - 0.0265, 0.001),
    'prongs' => (from + 0.013, line - 0.034, 0.003),
    'coils' => (from, line - 0.0225, 0.0145),
    'popgun' => (from + 0.024, line - 0.0205, 0.002),
    'beast' => (from + 0.008, line - 0.0345, 0.003),
    _ => (from, line - 0.0115, 0.002),
  };
  switch (part(WeaponSlot.gunExtra).id) {
    case 'torch':
      // (Under the front of the body, or beside a pump's tubes.)
      made(WeaponSlot.gunExtra, () {
        // (Where there is no room for it before the guard, under the
        // barrel.)
        final ahead = cut || kind == 'revolver';
        final u = ahead ? hung + 0.056 : from - 0.012;
        final v = ahead
            ? under - 0.0125
            : seat.well == null
            ? 0.036
            : line - 0.004;
        final x = seat.well == null ? 0.0 : 0.034;
        b.with_(() {
          b.tube(u - 0.05, u - 0.004, v, 0.0115, _second, (g) {
            g
              ..fill(_second, _Finish.metal)
              ..light(1.15, 0.6)
              ..seam([(u - 0.03, 0), (u - 0.03, 1)], dark: 0.4)
              ..seam([(u - 0.036, 0), (u - 0.036, 1)], dark: 0.4);
          });
          b.tube(
            u - 0.004,
            u + 0.012,
            v,
            0.0115,
            _second,
            r2: 0.0165,
            glass: true,
            (g) => g
              ..fill(_second, _Finish.metal)
              ..light(1.15, 0.6),
          );
        }, warp: (p) => p + Vector3(x, 0, 0));
      });
    case 'frontGrip':
      // (A handle for the other hand: under the barrel, on the pump where
      // there is one, or out on a bar from the body where the barrel is
      // too short or turns.)
      final onHull = kind == 'hull' && barrelId != 'pump';
      final bar =
          !onHull &&
          (kind != 'slide' || cut) &&
          const {'short', 'spinning', 'fan', 'coils'}.contains(barrelId);
      final (hu, hv) = switch (barrelId) {
        _ when onHull => (0.208, 0.06),
        // (Under the nose of a pistol's frame.)
        'short' ||
        'spinning' ||
        'fan' ||
        'silencer' when kind == 'slide' && !cut => (0.142, 0.068),
        'pump' => (from + 0.105, line - 0.055),
        'long' => (from + 0.045, line - 0.03),
        'vented' => (from + 0.05, line - 0.0185),
        'silencer' => (from + 0.05, line - 0.0175),
        'flared' => (from + 0.02, line - 0.018),
        'popgun' => (from + 0.04, line - 0.0195),
        'lit' => (from + 0.05, line - 0.0245),
        'rocket' => (from + 0.075, line - 0.0225),
        'twin' => (from + 0.06, line - 0.0215),
        'rockets' => (from + 0.06, line - 0.0335),
        'brake' => (from + 0.06, line - 0.0225),
        'ribbed' => (from + 0.055, line - 0.0205),
        'prongs' => (from + 0.02, line - 0.031),
        'beast' => (from + 0.022, line - 0.031),
        'four' => (from + 0.05, line - 0.0245),
        'holed' => (from + 0.05, line - 0.0205),
        _ => (from + 0.034, 0.053),
      };
      if (barrelId == 'pump') pivots['pump'] ??= _g(hu, hv);
      made(WeaponSlot.gunExtra, role: barrelId == 'pump' ? 'pump' : null, () {
        if (bar) {
          b.slab(
            [
              (from, 0.053),
              (hu + 0.018, 0.053),
              (hu + 0.018, 0.0615),
              (from, 0.0615),
            ],
            0.0085,
            _metal,
            (g) => g
              ..fill(_metal, _Finish.metal)
              ..light(1.15, 0.7),
            open: {3},
          );
        }
        final shape = [
          (hu - 0.017, hv),
          (hu - 0.013, hv - 0.026),
          (hu - 0.018, hv - 0.074),
          (hu - 0.012, hv - 0.081),
          (hu + 0.012, hv - 0.079),
          (hu + 0.017, hv - 0.072),
          (hu + 0.013, hv - 0.026),
          (hu + 0.018, hv),
        ];
        b.slab(shape, 0.0145, _wrap, bevel: 0.005, uses: const [_second], (g) {
          g
            ..fill(_wrap, _Finish.leather, gain: 0.55)
            ..fill(
              _second,
              _Finish.core,
              gain: 0.8,
              where: (u, v) => v > hv - 0.015 || v < hv - 0.071,
            )
            ..light(1.12, 0.7);
          for (var v = hv - 0.024; v > hv - 0.068; v -= 0.0095) {
            g.seam([(hu - 0.012, v), (hu + 0.012, v)], dark: 0.35, width: 2);
          }
          g.wear(shape, wear);
        });
      });
      second = _g(hu, hv - 0.042);
    case 'legs':
      // (To rest it on: two legs with feet, spread, a little ahead.)
      made(WeaponSlot.gunExtra, () {
        final u = hung + 0.012;
        final hub = [
          (u - 0.011, under - 0.013),
          (u + 0.011, under - 0.013),
          (u + 0.011, under + up),
          (u - 0.011, under + up),
        ];
        b.slab(hub, 0.0125, _second, bevel: 0.003, (g) {
          g
            ..fill(_second, _Finish.core, gain: 0.8)
            ..light(1.15, 0.7)
            ..screw(u, under - 0.0045, 0.0045, a: 0.5);
        }, uses: const [_metal]);
        for (final s in [1.0, -1.0]) {
          // (Each a bar turned out from the hub about the barrel's line.)
          final q = Quaternion.axisAngle(_g(1, 0), -s * 0.42);
          final top = _g(u, under - 0.009, s * 0.008);
          final zero = _g(u, under - 0.009);
          b.with_(warp: (p) => top + q.rotated(p - zero), () {
            final v = under - 0.009;
            for (final (leg, half, own) in [
              (
                [
                  (u + 0.012, v - 0.085),
                  (u + 0.022, v - 0.085),
                  (u + 0.006, v),
                  (u - 0.006, v),
                ],
                0.0045,
                _metal,
              ),
              (
                [
                  (u + 0.0215, v - 0.142),
                  (u + 0.0295, v - 0.142),
                  (u + 0.0205, v - 0.085),
                  (u + 0.0135, v - 0.085),
                ],
                0.0032,
                _metal,
              ),
              (
                [
                  (u + 0.013, v - 0.15),
                  (u + 0.038, v - 0.15),
                  (u + 0.031, v - 0.142),
                  (u + 0.02, v - 0.142),
                ],
                0.0085,
                _wrap,
              ),
            ]) {
              b.slab(leg, half, own, (g) {
                g
                  ..fill(own, _Finish.metal)
                  ..light(1.15, 0.7)
                  ..wear(leg, math.min(wear, 2), wide: 0.002);
              });
            }
          });
        }
      });
    case 'blade':
      // (A broad knife along under the barrel, its point out past the
      // muzzle; from the band of a pump's tubes, clear of the hand.)
      final start = hung;
      final tip = math.max(muzzle + 0.055, start + 0.13);
      made(WeaponSlot.gunExtra, () {
        final knife = [
          (start + 0.012, under - 0.024),
          (tip - 0.055, under - 0.03),
          (tip - 0.022, under - 0.022),
          (tip, under - 0.002),
          (tip - 0.04, under - 0.0045),
          (start + 0.012, under - 0.0015),
        ];
        b.slab(knife, 0.0034, _metal, bevel: 0.0026, open: {5}, (g) {
          g
            ..fill(_metal, _Finish.metal, gain: 0.8)
            ..light(0.95, 0.85)
            // (The ground edge, bright.)
            ..each((u, v, c) {
              var d = double.infinity;
              for (var i = 0; i < 3; i++) {
                d = math.min(d, _GunPanel._toSeg(u, v, knife[i], knife[i + 1]));
              }
              return d < 0.0085 ? mixColor(c, 0xFFF4F4F0, 0.6) : c;
            })
            ..seam([
              (start + 0.022, under - 0.0085),
              (tip - 0.05, under - 0.01),
            ], dark: 0.45)
            ..wear(knife, math.min(wear, 1), wide: 0.002);
        });
        final shoe = [
          (start - 0.002, under - 0.028),
          (start + 0.012, under - 0.028),
          (start + 0.012, under + up),
          (start - 0.002, under + up),
        ];
        b.slab(shoe, 0.0085, _second, (g) {
          g
            ..fill(_second, _Finish.core, gain: 0.8)
            ..light(1.15, 0.7)
            ..screw(start + 0.005, under - 0.0135, 0.0042, a: 0.6);
        }, uses: const [_metal]);
      });
    case 'dice':
      // (A pair on a cord from the back of the body.)
      made(WeaponSlot.gunExtra, () {
        final (hu, hv) = (bu + 0.006, bv - 0.008);
        for (final (k, (du, dv)) in const [
          (-0.03, -0.05),
          (-0.012, -0.066),
        ].indexed) {
          final u = hu + du, v = hv + dv;
          b.rod(_g(hu, hv), _g(u, v + 0.011), 0.0014, _dark, caps: false);
          final cube = [
            (u - 0.011, v - 0.009),
            (u + 0.008, v - 0.012),
            (u + 0.011, v + 0.008),
            (u - 0.008, v + 0.011),
          ];
          b.slab(cube, 0.0105, _second, (g) {
            g
              ..fill(_second, _Finish.core, gain: 0.4)
              ..light(1.1, 0.85);
            for (final (x, y) in [
              (0.0, 0.0),
              if (k == 0) ...[(0.0055, 0.0045), (-0.0055, -0.0045)],
              if (k == 1) ...[(0.005, -0.005), (-0.005, 0.005)],
            ]) {
              g.each((pu, pv, c) {
                final a = pu - u - x, e = pv - v - y;
                return a * a + e * e < 0.0021 * 0.0021 ? 0xFF15131A : c;
              });
            }
          });
        }
      });
  }

  // A long gun with nothing made for the other hand has it under its nose
  // (the hull's), or under a barrel that is long enough and stays still.
  if (kind == 'hull') {
    second ??= _g(0.205, 0.058);
  } else if (kind == 'receiver' &&
      const {'none', 'dice'}.contains(part(WeaponSlot.gunExtra).id) &&
      const {
        'long', 'vented', 'silencer', 'four', 'holed', 'lit', 'popgun', //
      }.contains(barrelId)) {
    second ??= _g(math.min(from + 0.06, muzzle - 0.03), under + 0.004);
  }

  // (Where the older, sorting renderer puts its faces: worked out from the
  // shape, as so much stands on so much else here.)
  b.settle({
    for (final s in weaponSlotsOf(WeaponKind.gun)) s,
  }, WeaponSlot.sights);

  final ammo = _gunAmmo(kind, barrelId, mag);
  final shot = _gunShot(ammo, barrelId, mag, {...pivots.keys});
  final moves = {
    for (final e in {
      'trigger': GunMove.turn(Vector3(1, 0, 0), 18),
      'hammer': GunMove.turn(Vector3(-1, 0, 0), 35),
      'slide': GunMove.slide(_g(-1, 0), 0.034),
      'bolt': GunMove.slide(_g(-1, 0), 0.034),
      'pump': GunMove.slide(_g(-1, 0), 0.045),
      'cylinder': GunMove.turn(_g(1, 0), 60, round: true),
      'rocket': GunMove.slide(_g(1, 0), 0.2),
      'tipping': GunMove.turn(Vector3(1, 0, 0), gunTipDegrees),
      'barrels': GunMove.turn(_g(1, 0), 60, round: true),
      'magazine': GunMove.slide(
        sideways
            ? Vector3(1, 0, 0)
            : seat.well == null
            ? Vector3(0, 0, -1)
            : _g(0, -1),
        0.14,
      ),
    }.entries)
      if (pivots.containsKey(e.key)) e.key: e.value,
  };
  b.gunPoints = GunInfo(
    shot: shot,
    reload: _gunReload(mag, shot, pivots, moves, sideways: sideways),
    muzzle: _g(muzzle, line + rise),
    eject: _g(seat.port.$1, seat.port.$2, -0.0195),
    aim: _g(1, 0),
    second: second,
    secondUpright: part(WeaponSlot.gunExtra).id == 'frontGrip',
    pivots: pivots,
    moves: moves,
    effects: switch (ammo == 'cell' ? 'flared' : barrelId) {
      'vented' => const {
        'muzzle': ['muzzle_flash_rapid', 'muzzle_flash_small'],
        'tracer': ['tracer_burst', 'tracer_shot'],
        'shells': ['casings_stream', 'casings_burst'],
      },
      'spinning' || 'ribbed' => const {
        'muzzle': ['muzzle_flash_rapid', 'muzzle_flash_small'],
        'tracer': ['tracer_burst', 'tracer_shot'],
        'shells': ['casings_stream', 'casings_burst'],
      },
      'twin' => const {
        'muzzle': ['gun_flash_wide'],
        'tracer': ['tracer_shot'],
      },
      'brake' => const {
        'muzzle': ['gun_flash_split', 'gun_flash_jets'],
        'tracer': ['tracer_shot'],
      },
      'rocket' || 'rockets' => const {
        'muzzle': ['gun_flash_wide'],
        'tracer': ['rocket_fly', 'rocket_shot'],
      },
      'silencer' || 'popgun' => const {
        'muzzle': ['gun_mist'],
        'tracer': ['tracer_shot'],
        'shells': ['casings_burst'],
      },
      'pump' || 'fan' || 'four' => const {
        'muzzle': ['muzzle_flash_shotgun'],
        'tracer': ['tracer_shot'],
        'shells': ['casings_burst'],
      },
      'flared' => const {
        'muzzle': ['muzzle_flash_energy'],
        'tracer': ['energy_bolt_shot', 'tracer_shot'],
      },
      _ => const {
        'muzzle': ['muzzle_flash_small'],
        'tracer': ['tracer_shot'],
        'shells': ['casings_burst'],
      },
    },
  );
  return (null, false, colors);
}

List<(double, double)> _closed(List<(double, double)> p) => [...p, p.first];

/// Round glass [r] across from the middle, with a glint, over what is there.
void _glassArt(_GunPanel g, double r) {
  final c0 = g.color(_gem);
  g.each((x, y, c) {
    final d = math.sqrt(x * x + y * y) / r;
    if (d > 1.05) return c;
    final k = ((x - y * 0.6) / r + 1) / 2;
    final c1 = mixColor(0xFF10131C, c0, 0.25 + 0.5 * k);
    final glint = math.sqrt(
      math.pow(x / r + 0.35, 2) + math.pow(y / r - 0.4, 2),
    );
    if (glint < 0.28) return 0xFFF4FBFF;
    return d > 0.86 ? _GunPanel.times(c1, 0.5) : c1;
  });
}

/// What a gun is to shoot with, in its own axes from the middle of the
/// fist (metres): where its shots leave it ([muzzle]) and which way
/// ([aim], unit), and where its empty shells come out ([eject]).
class GunInfo {
  const GunInfo({
    required this.muzzle,
    required this.eject,
    required this.aim,
    required this.shot,
    required this.reload,
    this.second,
    this.secondUpright = false,
    this.pivots = const {},
    this.moves = const {},
    this.effects = const {},
  });
  final Vector3 muzzle, eject, aim;

  /// One shot of it.
  final GunShot shot;

  /// How it is loaded again.
  final GunReload reload;

  /// Where the other hand holds it (null: one hand's gun).
  final Vector3? second;

  /// Whether that hand holds an upright handle (not the barrel from under).
  final bool secondUpright;

  /// The point each part that moves goes about (its piece's role).
  final Map<String, Vector3> pivots;

  /// How each of them moves.
  final Map<String, GunMove> moves;

  /// The effects of the library that suit it, by what they are for
  /// (`muzzle`, `tracer`, `shells`): a game picks one, or another.
  final Map<String, List<String>> effects;
}

/// How a part of a gun moves: it [turns] about [axis] by [amount] degrees
/// (to the right about it, as glTF's rotations are), or slides along it
/// by [amount] metres; there and back, unless it goes [round] and round.
class GunMove {
  const GunMove.turn(this.axis, this.amount, {this.round = false})
    : turns = true;
  const GunMove.slide(this.axis, this.amount) : turns = false, round = false;
  final Vector3 axis;
  final double amount;
  final bool turns, round;

  Map<String, Object?> toJson() => {
    'move': turns ? 'turn' : 'slide',
    'axis': [
      for (final v in [axis.x, axis.y, axis.z]) (v * 1e5).round() / 1e5,
    ],
    if (turns) 'degrees': amount else 'metres': amount,
    if (round) 'round': true,
  };
}

final _gunMeshes = Expando<GunInfo>();

/// How the gun built as [mesh] (a [WeaponModel]'s own mesh) shoots, for
/// the moves that hold it (null: not a gun's).
GunInfo? gunOfMesh(Mesh mesh) => _gunMeshes[mesh];

/// [d]'s points (null: not a gun).
GunInfo? gunInfo(WeaponDesign d) {
  final t = weaponType(d.type);
  if (t?.kind != WeaponKind.gun) return null;
  final n = d.normalized;
  final b = _Builder()..design = n;
  _buildGun(b, n, t!.colourway(n.colourway));
  return b.gunPoints;
}

/// Whether every piece of [d]'s picture has its own place on its page (for
/// the tests).
bool gunPictureFits(WeaponDesign d) {
  final n = d.normalized;
  final colors = weaponType(n.type)!.colourway(n.colourway);
  final b = _Builder()
    ..design = n
    ..zones = _zoneBuild(n, colors).remap;
  _buildGun(b, n, colors);
  return !b.gun.full;
}
