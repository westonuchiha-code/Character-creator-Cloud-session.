part of 'weapons.dart';

// How each surface of a weapon is finished: a blade's polished edge and
// brushed middle, cast fittings, a grip's leather or cord wrap, a
// shield's planks, hide or plate, a jewel's facets, and the materials'
// own (wood's grain, bone, obsidian, glass, jade). Each is a little grey
// tile from the owner's photo textures (weapon_tiles.g.dart, made by
// tool/weapon_tiles.dart) coloured on the page in the colourway's or
// the material's colour: the texture is structure and shine, the colour
// stays the colourway's. Faces show their tile mapped in the weapon's
// own space (it never swims as the weapon moves), its grain along the
// part (a sword's length, a shield's height).

enum _Finish {
  edge,
  core,
  metal,
  leather,
  cord,
  planks,
  hide,
  plate,
  gem,
  wood,
  bone,
  stone,
  glass,
  jade,
}

/// How a finish looks: its tile, how many texels a metre it shows
/// across ([du]) and along ([dv]) a part, how much of the tile's light
/// and dark it keeps ([gain]), whether it shines like metal (its light
/// side goes white, not just lighter), where its glints begin on the
/// tile's levels ([glintAt], 0 to 1 of the way to its brightest; above
/// 1: none) and how white they go ([glint]), and how much lighter it is
/// overall ([lift]; below 0 darker).
class _Look {
  const _Look(
    this.tile,
    this.du,
    this.dv,
    this.gain, {
    this.metal = false,
    this.glintAt = 2,
    this.glint = 0,
    this.lift = 0,
  });
  final String tile;
  final double du, dv, gain, glintAt, glint, lift;
  final bool metal;
}

const _looks = <_Finish, _Look>{
  // Polished: bright, smooth, glinting.
  _Finish.edge: _Look(
    'edge',
    260,
    90,
    1.0,
    metal: true,
    glintAt: 0.3,
    glint: 0.8,
    lift: 0.2,
  ),
  // Brushed or forged: streaks along the blade, a little darker.
  _Finish.core: _Look(
    'core',
    260,
    90,
    1.4,
    metal: true,
    glintAt: 0.45,
    glint: 0.5,
    lift: -0.04,
  ),
  _Finish.metal: _Look(
    'metal',
    280,
    280,
    0.9,
    metal: true,
    glintAt: 0.65,
    glint: 0.55,
    lift: 0.05,
  ),
  _Finish.leather: _Look('leather', 380, 300, 1.8),
  _Finish.cord: _Look('cord', 380, 300, 1.8),
  _Finish.planks: _Look('planks', 80, 150, 1.3),
  _Finish.hide: _Look('hide', 160, 160, 1.1),
  _Finish.plate: _Look(
    'plate',
    160,
    160,
    1.1,
    metal: true,
    glintAt: 0.4,
    glint: 0.6,
  ),
  _Finish.gem: _Look(
    'gem',
    600,
    600,
    1.6,
    metal: true,
    glintAt: 0.3,
    glint: 0.9,
    lift: 0.05,
  ),
  _Finish.wood: _Look('wood', 300, 120, 2),
  _Finish.bone: _Look('bone', 300, 200, 1.3, lift: 0.05),
  _Finish.stone: _Look(
    'stone',
    300,
    200,
    1.4,
    metal: true,
    glintAt: 0.7,
    glint: 0.5,
  ),
  _Finish.glass: _Look(
    'glass',
    300,
    200,
    1.8,
    metal: true,
    glintAt: 0.3,
    glint: 0.8,
  ),
  _Finish.jade: _Look('jade', 250, 150, 1.6, glintAt: 0.5, glint: 0.35),
};

/// The finishes with a material of their own (only in its slot).
const _ownFinish = <int, _Finish>{
  11: _Finish.bone,
  12: _Finish.stone,
  14: _Finish.glass,
  15: _Finish.jade,
};

/// A shield back's straps and battens: hide and wood in their own tones
/// (see [_backStrap]), each one swatch after the own materials'.
const _backFinish = <int, _Finish>{
  _backStrap: _Finish.hide,
  _backBatten: _Finish.wood,
};

/// The slots a finish can be coloured in: the colourway's five, the
/// metals (steel, gold, bronze) and wood.
const _tintSlots = [_main, _second, _metal, _wrap, _gem, 8, 9, 10, 13];

bool _metalSlot(int slot) => slot == _metal || (slot >= 8 && slot <= 10);

/// The finishes coloured in any of [_tintSlots], in their page order.
final _tinted = [
  for (final f in _Finish.values)
    if (!_ownFinish.containsValue(f)) f,
];

/// Swatches on the page: the tinted finishes in each tint slot, then the
/// own materials'.
final _swatchCount =
    _tinted.length * _tintSlots.length + _ownFinish.length + _backFinish.length;

/// What [wanted] becomes drawn in page slot [slot], and its swatch on the
/// page (null: a plain colour, as a see-through tint or black is).
(_Finish, int)? _swatch(_Finish wanted, int slot) {
  final own = _ownFinish[slot];
  if (own != null) {
    return (
      own,
      _tinted.length * _tintSlots.length +
          _ownFinish.keys.toList().indexOf(slot),
    );
  }
  final back = _backFinish[slot];
  if (back != null) {
    return (
      back,
      _tinted.length * _tintSlots.length +
          _ownFinish.length +
          _backFinish.keys.toList().indexOf(slot),
    );
  }
  final k = _tintSlots.indexOf(slot);
  final custom = slot >= _customBase && slot < _customBase + _customMost;
  if (k < 0 && !custom) return null;
  var f = wanted;
  if (_ownFinish.containsValue(f)) f = _Finish.metal;
  if (slot == 13 && f != _Finish.planks) {
    f = _Finish.wood;
  } else if (slot >= 8 && slot <= 10) {
    // (A metal never shows as leather, hide or wood: a steel grip is
    // wire, a gold body plate.)
    f = switch (f) {
      _Finish.leather => _Finish.cord,
      _Finish.planks || _Finish.hide => _Finish.plate,
      _Finish.wood => _Finish.metal,
      _ => f,
    };
  }
  if (custom) return (f, _customSwatch(f, slot - _customBase));
  return (f, _tinted.indexOf(f) * _tintSlots.length + k);
}

/// The swatch of finish [f] in a design's own colour [k]: the first
/// [_customNear] colours' finish by finish, then colour by colour.
int _customSwatch(_Finish f, int k) => k < _customNear
    ? _swatchCount + _tinted.indexOf(f) * _customNear + k
    : _swatchCount + k * _tinted.length + _tinted.indexOf(f);

/// Where swatch [index] is on the page (texels: across, down): the
/// colourway's and the materials' on the upper half, a design's own
/// colours' ([_customSwatch]) on the lower, then under the painted face.
(int, int) _swatchAt(int index) {
  if (index < _swatchCount) {
    return (_swX + index % _swPerRow * _swW, index ~/ _swPerRow * _swH);
  }
  final k = index - _swatchCount;
  if (k >= _customNear * _tinted.length) {
    return (
      _customFarSwX + k % _tinted.length * _swW,
      _customFarY(k ~/ _tinted.length),
    );
  }
  return (
    _customSwX + k % _customSwPerRow * _swW,
    WeaponModel.pageH ~/ 2 + k ~/ _customSwPerRow * _swH,
  );
}

/// The finish a face of [part] ([role]: which of it; [kind]: a jewel, a
/// stud) wants, made in page slot [own] as its part was designed.
_Finish _wanted(
  WeaponDesign d,
  WeaponSlot? part,
  String role,
  String kind,
  int own,
  _Finish body,
) {
  if (own == _gem) return _Finish.gem;
  final id = part == null ? '' : d.partAt(part)?.id ?? '';
  switch (part) {
    case WeaponSlot.blade:
      if (own == _main) return _Finish.edge;
      if (own == _second || own == _metal) return _Finish.core;
      if (own == _wrap) return _Finish.leather;
      return _Finish.metal;
    case WeaponSlot.grip:
      if (role == 'band' || own != _wrap) return _Finish.metal;
      return switch (id) {
        'wrapped' || 'dark' || 'wire' || 'twisted' => _Finish.cord,
        _ => _Finish.leather,
      };
    case WeaponSlot.shape:
      if (own == _main || own == _second) return body;
      if (own == _wrap) return _Finish.leather;
      return _Finish.metal;
    case WeaponSlot.rim:
      if (kind == 'stud' || role == 'studs' || role == 'clamps') {
        return _Finish.metal;
      }
      return switch (id) {
        'wood' => _Finish.wood,
        'cane' => _Finish.cord,
        'hide' => _Finish.hide,
        'strapped' => _Finish.leather,
        _ => _Finish.metal,
      };
    case WeaponSlot.body:
      // (A vape wand's body: brushed or polished as its finish says; its
      // painted patterns have no finish of their own.)
      if (own == _main) {
        final p = d.partAt(WeaponSlot.body);
        final f = p == null ? 0 : _Opts(d, WeaponSlot.body, p).i('finish');
        return f == 1 ? _Finish.edge : _Finish.core;
      }
      if (own == _metal) return _Finish.edge;
      if (own == _second) return _Finish.plate;
      return _Finish.metal;
    case WeaponSlot.cart || WeaponSlot.port || WeaponSlot.trim:
      return own == _metal ? _Finish.edge : _Finish.metal;
    case WeaponSlot.tip || WeaponSlot.buttons || WeaponSlot.screen:
      return _Finish.core;
    case WeaponSlot.ferrule:
      // (A brush's ferrule: wound twine, or drawn metal.)
      if (id == 'twine' && own == _metal) return _Finish.cord;
      return own == _metal ? _Finish.edge : _Finish.metal;
    case WeaponSlot.handle:
      // (Its tape and its fittings; the handle itself wood, or lacquer.)
      if (own == _second) return _Finish.leather;
      if (own != _wrap) return _Finish.metal;
      return id == 'lacquer' ? _Finish.core : _Finish.wood;
    case WeaponSlot.handleEnd:
      if (own == _second) return _Finish.cord;
      if (own != _wrap) return _Finish.metal;
      return d.partAt(WeaponSlot.handle)?.id == 'lacquer'
          ? _Finish.core
          : _Finish.wood;
    case WeaponSlot.paint:
      // (Wet paint: it shines.)
      return _Finish.gem;
    case WeaponSlot.charm:
      return own == _second ? _Finish.cord : _Finish.metal;
    case WeaponSlot.stickHandle:
    case WeaponSlot.shaft:
    case WeaponSlot.stickTip:
    case WeaponSlot.stickCharm:
      if (own == _metal) return _Finish.metal;
      if (part == WeaponSlot.stickCharm) return _Finish.cord;
      return own == _gem
          ? _Finish.leather
          : const {'candy', 'twist', 'folding'}.contains(id)
          ? _Finish.core
          : id == 'soft'
          ? _Finish.leather
          : _Finish.wood;
    case null:
      // (The back: plain leather straps, wooden battens, metal fittings.)
      return own == _wrap ? _Finish.hide : _Finish.metal;
    default:
      return own == _wrap ? _Finish.leather : _Finish.metal;
  }
}

/// A shield's body: planks, hide or plate (or its material's own).
_Finish _shieldBody(WeaponDesign d) {
  final shape = d.partAt(WeaponSlot.shape);
  if (shape == null) return _Finish.planks;
  final m = _Opts(d, WeaponSlot.shape, shape).material();
  if (m != null && _ownFinish[m] != null) return _ownFinish[m]!;
  if (m != null && _metalSlot(m) && m != _metal) return _Finish.plate;
  if (m == 13) return _Finish.planks;
  final face = d.partAt(WeaponSlot.face)?.id;
  if (face == 'hide' || shape.id == 'hideOval') return _Finish.hide;
  if (face == 'mosaic' ||
      face == 'mosaicFine' ||
      face == 'radial' ||
      face == 'patchwork') {
    return _Finish.plate;
  }
  return switch (shape.id) {
    'deepDome' ||
    'cone' ||
    'disc' ||
    'wing' ||
    'tourney' ||
    'gothic' ||
    'leaf' => _Finish.plate,
    _ => _Finish.planks,
  };
}

// ---- the page's swatches

/// A swatch's size on the page (across, along) and where they start.
const _swW = 16, _swH = 32, _swX = 64, _swPerRow = 12;

/// [f]'s grey tile (width, height, levels; 128 the middle).
final _tiles = <String, (int, int, Uint8List)>{};
(int, int, Uint8List) _tile(String name) => _tiles.putIfAbsent(name, () {
  final (w, h, data) = weaponTileData[name]!;
  return (w, h, base64Decode(data));
});

/// The grain of the weapons' photo tile [name] ('glass', 'metal'...) at
/// ([x], [y]), repeating: -1 (its darkest) .. 1. For what else is made of
/// the same (a monster's glass).
double weaponTileGrain(String name, int x, int y) {
  final (w, h, data) = _tile(name);
  return ((data[y % h * w + x % w] - 128) / 128).clamp(-1.0, 1.0);
}

(double, double, double) _hsv(int c) {
  final r = ((c >> 16) & 255) / 255,
      g = ((c >> 8) & 255) / 255,
      b = (c & 255) / 255;
  final mx = math.max(r, math.max(g, b)), mn = math.min(r, math.min(g, b));
  final d = mx - mn;
  var h = 0.0;
  if (d > 1e-9) {
    if (mx == r) {
      h = ((g - b) / d) % 6;
    } else if (mx == g) {
      h = (b - r) / d + 2;
    } else {
      h = (r - g) / d + 4;
    }
  }
  return (h / 6, mx < 1e-9 ? 0 : d / mx, mx);
}

int _fromHsv(double h, double s, double v) {
  s = s.clamp(0.0, 1.0);
  v = v.clamp(0.0, 1.0);
  final i = (h * 6).floor(), f = h * 6 - i;
  final p = v * (1 - s), q = v * (1 - s * f), t = v * (1 - s * (1 - f));
  final (r, g, b) = switch (i % 6) {
    0 => (v, t, p),
    1 => (q, v, p),
    2 => (p, v, t),
    3 => (p, q, v),
    4 => (t, p, v),
    _ => (v, p, q),
  };
  int ch(double x) => (x * 255).round().clamp(0, 255);
  return 0xFF000000 | ch(r) << 16 | ch(g) << 8 | ch(b);
}

/// [look]'s colours for each of a tile's levels, in colour [c]: deep
/// and richer in its hollows, lighter (white, on a metal) on its high
/// spots, glints whitest.
List<int> _ramp(_Look look, int c, {bool metal = false, double gain = 1}) {
  final (h, s0, v0) = _hsv(c);
  // (A little bolder than the colour picked: the shading under it is
  // grey.)
  final s = s0 < 0.08 ? s0 : math.min(1.0, s0 * 1.15 + 0.03);
  var base = _fromHsv(h, s, v0);
  if (look.lift > 0) base = mixColor(base, 0xFFFFFFFF, look.lift);
  if (look.lift < 0) base = mixColor(base, 0xFF101014, -look.lift);
  final deep = _fromHsv(h, math.min(1.0, s * 1.15 + 0.08), v0 * 0.3);
  final light = metal || look.metal
      ? 0xFFFFFFFF
      : _fromHsv(h, s * 0.85, math.min(1.0, v0 * 1.25 + 0.08));
  final top = (127 / 128 * look.gain * gain).clamp(0.0, 1.0);
  return [
    for (var l = 0; l < 256; l++)
      () {
        final k = ((l - 128) / 128 * look.gain * gain).clamp(-1.0, 1.0);
        var out = k < 0
            ? mixColor(base, deep, -k)
            : mixColor(base, light, k * (metal || look.metal ? 0.7 : 1));
        final at = top <= 0 ? 2.0 : k / top;
        if (at >= look.glintAt && look.glint > 0) {
          final over = look.glintAt >= 1
              ? 1.0
              : (at - look.glintAt) / (1 - look.glintAt);
          out = mixColor(out, 0xFFFFFFFF, look.glint * (0.5 + 0.5 * over));
        }
        return out;
      }(),
  ];
}

/// Writes finish [f]'s swatch in page slot [slot]'s colour of [c] at [at]
/// on [out] (the page, [w] wide).
void _paintSwatch(
  Uint32List out,
  int w,
  WeaponColors c,
  (int, int) at,
  _Finish f,
  int slot,
) {
  final look = _looks[f]!;
  final ramp = _ramp(
    look,
    _slotColor(c, slot),
    metal: f == _Finish.cord && _metalSlot(slot),
  );
  final (tw, th, tile) = _tile(look.tile);
  final (x0, y0) = at;
  for (var y = 0; y < _swH; y++) {
    for (var x = 0; x < _swW; x++) {
      out[(y0 + y) * w + x0 + x] = ramp[tile[(y % th) * tw + x % tw]];
    }
  }
}

/// Writes every swatch in colourway [c] onto [out] (the page, [w] wide).
void _paintSwatches(Uint32List out, int w, WeaponColors c) {
  assert(
    _swatchCount <= _swPerRow * (WeaponModel.pageH ~/ 2 ~/ _swH) &&
        _swX + _swPerRow * _swW <= _faceX &&
        _tinted.length * _customNear <=
            _customSwPerRow * (WeaponModel.pageH ~/ 2 ~/ _swH) &&
        _customFarSwX + _tinted.length * _swW <= WeaponModel.pageW &&
        _customFarY(_customCount) <= WeaponModel.pageH,
  );
  void put(int index, _Finish f, int slot) =>
      _paintSwatch(out, w, c, _swatchAt(index), f, slot);

  for (final (i, f) in _tinted.indexed) {
    for (final (k, slot) in _tintSlots.indexed) {
      put(i * _tintSlots.length + k, f, slot);
    }
  }
  for (final (k, e) in _ownFinish.entries.indexed) {
    put(_tinted.length * _tintSlots.length + k, e.value, e.key);
  }
  for (final (k, e) in _backFinish.entries.indexed) {
    put(
      _tinted.length * _tintSlots.length + _ownFinish.length + k,
      e.value,
      e.key,
    );
  }
  // (A design's own colours, only those it has.)
  for (final f in _tinted) {
    for (var k = 0; k < c.custom.length && k < _customCount; k++) {
      put(_customSwatch(f, k), f, _customBase + k);
    }
  }
}

/// The painted face's grain under its picture (a shield's planks, hide
/// or plate): [color] at the face's texel ([x], [y]) of [size].
int _faceGrain(_Finish body, int color, int x, int y, int size) {
  final look = _looks[body]!;
  final name = switch (body) {
    _Finish.planks => 'planksFace',
    _Finish.hide => 'hideFace',
    _Finish.plate => 'plateFace',
    _ => look.tile,
  };
  final (tw, th, tile) = _tile(name);
  final l = tw == size ? tile[y * tw + x] : tile[(y % th) * tw + x % tw];
  final k = ((l - 128) / 128 * look.gain * (look.metal ? 0.5 : 0.8)).clamp(
    -1.0,
    1.0,
  );
  return k < 0
      ? mixColor(color, mixColor(color, 0xFF101014, 0.7), -k)
      : mixColor(color, 0xFFFFFFFF, k * (look.metal ? 0.6 : 0.4));
}

/// Where each of [pts] (a face looking out along [n]) falls in a swatch
/// of [look] (texels; across, along): mapped in the weapon's own space
/// at [look]'s texels a metre, its grain along [along] ([aside] on a
/// face square to that). A face longer than the swatch is squeezed into
/// it; a smaller one is placed by where it is, so faces side by side
/// carry the grain on. [rings]: the tile repeats every [_ringPeriod]
/// along (a wrap's rings line up all round a grip).
List<(double, double)> _swatchUvs(
  List<Vector3> pts,
  Vector3 n,
  _Look look,
  Vector3 along,
  Vector3 aside, {
  bool rings = false,
}) {
  var a = along - n * along.dot(n);
  if (a.length2 < 0.09) a = aside - n * aside.dot(n);
  a.normalize();
  final b = n.cross(a)..normalize();
  final s = [for (final p in pts) p.dot(b) * look.du];
  final t = [for (final p in pts) p.dot(a) * look.dv];
  List<double> fit(List<double> c, int size, int period) {
    final lo = c.reduce(math.min), hi = c.reduce(math.max);
    final room = size - 1.0;
    final k = hi - lo > room ? room / (hi - lo) : 1.0;
    final slack = room - (hi - lo) * k;
    var at = 0.0;
    if (slack > 0) {
      at = lo % period;
      if (at > slack) {
        at = period < size
            ? math.max(0.0, at - period * ((at - slack) / period).ceil())
            : lo % slack;
      }
    }
    return [for (final v in c) 0.5 + at + (v - lo) * k];
  }

  final u = fit(s, _swW, _swW), v = fit(t, _swH, rings ? _ringPeriod : _swH);
  return [for (var i = 0; i < pts.length; i++) (u[i], v[i])];
}

/// A wrapped grip's rings repeat this often along it (texels; as
/// tool/weapon_tiles.dart draws them).
const _ringPeriod = 4;
