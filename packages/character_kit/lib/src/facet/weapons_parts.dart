part of 'weapons.dart';

// The parts weapons are made of, their options, and what each design of
// the registry is made of.

/// Where a part goes: a sword's blade, guard, grip and pommel; a
/// shield's shape, face, rim, boss and extras (any number of those).
enum WeaponSlot {
  blade('Blade', WeaponKind.sword),
  guard('Guard', WeaponKind.sword),
  grip('Grip', WeaponKind.sword),
  pommel('Pommel', WeaponKind.sword),
  shape('Shape', WeaponKind.shield),
  face('Face', WeaponKind.shield),
  rim('Rim', WeaponKind.shield),
  boss('Boss', WeaponKind.shield),
  extras('Extras', WeaponKind.shield),
  body('Body', WeaponKind.vape),
  cart('Cartridge', WeaponKind.vape),
  tip('Mouthpiece', WeaponKind.vape),
  buttons('Buttons', WeaponKind.vape),
  port('Port', WeaponKind.vape),
  screen('Screen', WeaponKind.vape),
  trim('Details', WeaponKind.vape),
  bristles('Bristles', WeaponKind.brush),
  paint('Paint', WeaponKind.brush),
  ferrule('Ferrule', WeaponKind.brush),
  handle('Handle', WeaponKind.brush),
  handleEnd('End', WeaponKind.brush),
  brushFace('Face', WeaponKind.brush),
  charm('Charm', WeaponKind.brush),
  stickHandle('Handle', WeaponKind.stick),
  shaft('Shaft', WeaponKind.stick),
  stickTip('Foot', WeaponKind.stick),
  stickCharm('Charm', WeaponKind.stick),
  gunBody('Body', WeaponKind.gun),
  barrel('Barrel', WeaponKind.gun),
  gunGrip('Grip', WeaponKind.gun),
  magazine('Magazine', WeaponKind.gun),
  stock('Stock', WeaponKind.gun),
  sights('Sights', WeaponKind.gun),
  gunExtra('Extra', WeaponKind.gun);

  const WeaponSlot(this.label, this.kind);
  final String label;
  final WeaponKind kind;
}

/// The slots of a [kind] of weapon, in order.
List<WeaponSlot> weaponSlotsOf(WeaponKind kind) => [
  for (final s in WeaponSlot.values)
    if (s.kind == kind) s,
];

/// What a part can be made of: as it was made (its colourway's colour
/// for that part), another colour of the colourway, or a material of its
/// own.
class WeaponMaterial {
  const WeaponMaterial(this.id, this.label, this.slot);
  final String id, label;

  /// The page slot it is drawn in (null: the part's own).
  final int? slot;
}

const weaponMaterials = <WeaponMaterial>[
  WeaponMaterial('own', 'As made', null),
  WeaponMaterial('main', 'Main colour', _main),
  WeaponMaterial('second', 'Second colour', _second),
  WeaponMaterial('metal', 'Metal colour', _metal),
  WeaponMaterial('wrap', 'Wrap colour', _wrap),
  WeaponMaterial('gem', 'Jewel colour', _gem),
  WeaponMaterial('steel', 'Steel', 8),
  WeaponMaterial('gold', 'Gold', 9),
  WeaponMaterial('bronze', 'Bronze', 10),
  WeaponMaterial('bone', 'Bone', 11),
  WeaponMaterial('obsidian', 'Obsidian', 12),
  WeaponMaterial('wood', 'Wood', 13),
  WeaponMaterial('glass', 'Glass', 14),
  WeaponMaterial('jade', 'Jade', 15),
];

/// The colour of material [index] in colourway [c] (null: as made, or an
/// extra choice past the materials).
int? weaponMaterialColor(WeaponColors c, int index) {
  if (index <= 0 || index >= weaponMaterials.length) return null;
  return _slotColor(c, weaponMaterials[index].slot!);
}

/// How an option's value is shown.
enum WeaponUnit { scale, cm, count, choice }

/// One option of a part: a number between [min] and [max] (a [scale]
/// shown as a percentage, centimetres or a count), or one of [choices]
/// (its index). A material option chooses from [weaponMaterials] and then
/// [extra].
class WeaponOption {
  const WeaponOption(
    this.id,
    this.label, {
    required this.min,
    required this.max,
    required this.value,
    this.unit = WeaponUnit.scale,
    this.steps = 20,
  }) : choices = const [],
       material = false,
       extra = const [];

  const WeaponOption.choice(this.id, this.label, this.choices, {this.value = 0})
    : min = 0,
      max = 0,
      unit = WeaponUnit.choice,
      steps = 0,
      material = false,
      extra = const [];

  const WeaponOption.material(
    this.id,
    this.label, {
    this.value = 0,
    this.extra = const [],
  }) : min = 0,
       max = 0,
       unit = WeaponUnit.choice,
       steps = 0,
       choices = const [],
       material = true;

  final String id, label;
  final double min, max, value;
  final WeaponUnit unit;

  /// Steps from one end to the other (a number).
  final int steps;
  final List<String> choices;
  final bool material;

  /// A material option's choices past the materials.
  final List<String> extra;

  bool get isChoice => unit == WeaponUnit.choice;

  /// The choices' names (a choice or material option). A material
  /// option's are [weaponMaterials], its [extra] choices, then the
  /// see-through ones ([clearTints]), so saved choices keep their place.
  List<String> get labels => material
      ? [
          for (final m in weaponMaterials) m.label,
          ...extra,
          for (final t in clearTints) t.label,
        ]
      : choices;

  /// The page slot choice [index] of a material option is drawn in (null:
  /// as made, or one of its [extra] choices).
  int? slotOf(int index) {
    if (!material) return null;
    if (index > 0 && index < weaponMaterials.length) {
      return weaponMaterials[index].slot;
    }
    final k = index - weaponMaterials.length - extra.length;
    return k >= 0 && k < clearTints.length ? _clearBase + k : null;
  }

  /// The choice of a material option that is see-through [tint].
  int clearIndex(ClearTint tint) =>
      weaponMaterials.length + extra.length + clearTints.indexOf(tint);

  /// The colour to show for choice [index] of a material option in
  /// colourway [c] (null: as made, or an extra choice).
  int? swatch(WeaponColors c, int index) {
    final slot = slotOf(index);
    return slot == null ? null : _slotColor(c, slot);
  }

  /// [v] within range (a choice: a whole index).
  double clamp(double v) {
    if (!v.isFinite) return value;
    if (isChoice) return v.round().clamp(0, labels.length - 1).toDouble();
    if (unit == WeaponUnit.count) return v.round().clamp(min, max).toDouble();
    return v.clamp(min, max).toDouble();
  }

  /// [v] in words: "110%", "8.5 cm", "5", "Glass".
  String format(double v) {
    final c = clamp(v);
    return switch (unit) {
      WeaponUnit.scale => '${(c * 100).round()}%',
      WeaponUnit.cm => '${(c * 100).toStringAsFixed(1)} cm',
      WeaponUnit.count => '${c.round()}',
      WeaponUnit.choice => labels[c.round()],
    };
  }
}

/// One part: its id (saved in files: never change one), name, slot and
/// options.
class WeaponPart {
  const WeaponPart(
    this.id,
    this.label,
    this.slot,
    this._make, {
    this.options = const [],
  });
  final String id, label;
  final WeaponSlot slot;
  final List<WeaponOption> options;
  final Object _make;

  WeaponOption? option(String id) {
    for (final o in options) {
      if (o.id == id) return o;
    }
    return null;
  }
}

final Map<WeaponSlot, List<WeaponPart>> _partLists = {
  WeaponSlot.blade: _blades,
  WeaponSlot.guard: _guards,
  WeaponSlot.grip: _grips,
  WeaponSlot.pommel: _pommels,
  WeaponSlot.shape: _shapes,
  WeaponSlot.face: _faces,
  WeaponSlot.rim: _rims,
  WeaponSlot.boss: _bosses,
  WeaponSlot.extras: _extras,
  WeaponSlot.body: _vapeBodies,
  WeaponSlot.cart: _vapeCarts,
  WeaponSlot.tip: _vapeTips,
  WeaponSlot.buttons: _vapeButtons,
  WeaponSlot.port: _vapePorts,
  WeaponSlot.screen: _vapeScreens,
  WeaponSlot.trim: _vapeTrims,
  WeaponSlot.bristles: _brushHeads,
  WeaponSlot.paint: _brushPaints,
  WeaponSlot.ferrule: _brushFerrules,
  WeaponSlot.handle: _brushHandles,
  WeaponSlot.handleEnd: _brushEnds,
  WeaponSlot.brushFace: _brushFaces,
  WeaponSlot.charm: _brushCharms,
  WeaponSlot.stickHandle: _stickHandles,
  WeaponSlot.shaft: _stickShafts,
  WeaponSlot.stickTip: _stickTips,
  WeaponSlot.stickCharm: _stickCharms,
  WeaponSlot.gunBody: _gunBodies,
  WeaponSlot.barrel: _gunBarrels,
  WeaponSlot.gunGrip: _gunGrips,
  WeaponSlot.magazine: _gunMagazines,
  WeaponSlot.stock: _gunStocks,
  WeaponSlot.sights: _gunSights,
  WeaponSlot.gunExtra: _gunExtras,
};

/// Every part for [slot], in order.
List<WeaponPart> weaponPartsOf(WeaponSlot slot) => _partLists[slot]!;

/// The part [id] for [slot] (null: none such).
WeaponPart? weaponPart(WeaponSlot slot, String? id) {
  if (id == null) return null;
  for (final p in weaponPartsOf(slot)) {
    if (p.id == id) return p;
  }
  return null;
}

// ---- what each design is made of

class _Preset {
  const _Preset(this.parts, [this.options = const {}]);
  final Map<String, String> parts;
  final Map<String, double> options;
}

_Preset? _preset(String type) => _presets[type];

/// The designs as they were made (before parts): each looks as it did.
const _presets = <String, _Preset>{
  'shortSword': _Preset(
    {'blade': 'leaf', 'guard': 'wings', 'grip': 'plain', 'pommel': 'stone'},
    {'grip.length': 0.07},
  ),
  'longSword': _Preset(
    {'blade': 'long', 'guard': 'wings', 'grip': 'plain', 'pommel': 'stone'},
    {'guard.width': 1.6, 'grip.length': 0.18},
  ),
  'twinFang': _Preset({
    'blade': 'twinFang',
    'guard': 'cross',
    'grip': 'banded',
    'pommel': 'hook',
  }),
  'knuckleCleaver': _Preset(
    {
      'blade': 'cleaver',
      'guard': 'knuckleBow',
      'grip': 'plain',
      'pommel': 'ball',
    },
    {'grip.thick': 0.018},
  ),
  'katana': _Preset(
    {'blade': 'katana', 'guard': 'tsuba', 'grip': 'wrapped', 'pommel': 'cap'},
    {'grip.length': 0.2, 'grip.thick': 0.017, 'grip.bands': 6},
  ),
  'kopis': _Preset(
    {'blade': 'kopis', 'guard': 'stub', 'grip': 'plain', 'pommel': 'hook'},
    {'grip.length': 0.075, 'grip.thick': 0.017, 'pommel.drop': 0.05},
  ),
  'kampilan': _Preset(
    {'blade': 'kampilan', 'guard': 'flared', 'grip': 'banded', 'pommel': 'jaw'},
    {'grip.length': 0.08},
  ),
  'basketBlade': _Preset(
    {
      'blade': 'backsword',
      'guard': 'basket',
      'grip': 'wrapped',
      'pommel': 'spike',
    },
    {'grip.thick': 0.018, 'grip.bands': 2},
  ),
  'hookBlade': _Preset(
    {'blade': 'hook', 'guard': 'collar', 'grip': 'banded', 'pommel': 'beads'},
    {'grip.length': 0.07, 'grip.thick': 0.017, 'grip.bands': 1},
  ),
  'crescentSabre': _Preset(
    {
      'blade': 'crescent',
      'guard': 'flaredGem',
      'grip': 'plain',
      'pommel': 'hook',
    },
    {'grip.length': 0.08, 'grip.thick': 0.017, 'pommel.drop': 0.045},
  ),
  'glassPaddle': _Preset(
    {
      'blade': 'paddle',
      'guard': 'paddleCollar',
      'grip': 'dark',
      'pommel': 'disc',
    },
    {'grip.length': 0.075, 'grip.thick': 0.019},
  ),
  'sevenBranch': _Preset(
    {
      'blade': 'sevenBranch',
      'guard': 'ringCollar',
      'grip': 'dark',
      'pommel': 'ring',
    },
    {'grip.thick': 0.016},
  ),
  'giantFork': _Preset(
    {'blade': 'fork', 'guard': 'flaredGem', 'grip': 'banded', 'pommel': 'ball'},
    {'grip.length': 0.1, 'grip.thick': 0.018},
  ),
  'giantSpoon': _Preset(
    {'blade': 'spoon', 'guard': 'tsuba', 'grip': 'wrapped', 'pommel': 'disc'},
    {'grip.length': 0.1, 'grip.thick': 0.018, 'grip.bands': 4},
  ),
  'raceFlag': _Preset(
    {'blade': 'flag', 'guard': 'collar', 'grip': 'dark', 'pommel': 'cap'},
    {'grip.length': 0.11, 'grip.thick': 0.015, 'guard.width': 0.6},
  ),
  'roundShield': _Preset(
    {'shape': 'round', 'face': 'pinwheel', 'rim': 'metal', 'boss': 'stepped'},
    {'rim.band': 0.148837},
  ),
  'kiteShield': _Preset(
    {'shape': 'kite', 'face': 'quarters', 'rim': 'metal', 'boss': 'jewel'},
    {'rim.band': 0.16},
  ),
  'mosaicRound': _Preset(
    {'shape': 'disc', 'face': 'mosaic', 'rim': 'wood', 'boss': 'none'},
    {'shape.curve': 0.6667, 'shape.thick': 0.024},
  ),
  'bossedRound': _Preset(
    {
      'shape': 'disc',
      'face': 'rings',
      'rim': 'studded',
      'boss': 'dome',
      'extras': 'bars',
    },
    {'shape.size': 1.0227},
  ),
  'gunShield': _Preset(
    {
      'shape': 'disc',
      'face': 'flutes',
      'rim': 'studded',
      'boss': 'plate',
      'extras': 'barrel',
    },
    {
      'shape.size': 0.9773,
      'shape.curve': 2.5,
      'shape.thick': 0.018,
      'rim.studs': 12,
    },
  ),
  'crossHeater': _Preset({
    'shape': 'heater',
    'face': 'cross',
    'rim': 'metal',
    'boss': 'none',
  }),
  'spokeBuckler': _Preset(
    {
      'shape': 'disc',
      'face': 'sunburst',
      'rim': 'metal',
      'boss': 'dome',
      'extras': 'spokes',
    },
    {
      'shape.size': 0.6818,
      'shape.curve': 2.2222,
      'shape.thick': 0.016,
      'boss.size': 0.8333,
      'boss.height': 0.8333,
      'boss.tip': 3,
    },
  ),
  'towerShield': _Preset(
    {'shape': 'tower', 'face': 'framed', 'rim': 'studded', 'boss': 'dome'},
    {'rim.studs': 18, 'boss.size': 0.9167, 'boss.height': 0.75},
  ),
  'chevronDome': _Preset({
    'shape': 'deepDome',
    'face': 'chevron',
    'rim': 'broad',
    'boss': 'none',
  }),
  'hideOval': _Preset({
    'shape': 'hideOval',
    'face': 'hide',
    'rim': 'hide',
    'boss': 'none',
    'extras': 'stick',
  }),
  'coilDome': _Preset({
    'shape': 'cone',
    'face': 'coil',
    'rim': 'cane',
    'boss': 'cap',
  }),
  'wingTarge': _Preset(
    {'shape': 'wing', 'face': 'comet', 'rim': 'metal', 'boss': 'none'},
    {'rim.band': 0.08},
  ),
  'tourneyShield': _Preset(
    {'shape': 'tourney', 'face': 'lozenge', 'rim': 'metal', 'boss': 'none'},
    {'rim.band': 0.08},
  ),
  'pavise': _Preset(
    {'shape': 'pavise', 'face': 'badge', 'rim': 'studded', 'boss': 'none'},
    {'rim.band': 0.07, 'rim.studs': 12},
  ),
  'beastFace': _Preset(
    {
      'shape': 'arch',
      'face': 'beast',
      'rim': 'metal',
      'boss': 'none',
      'extras': 'eyes',
    },
    {'rim.band': 0.07},
  ),
  ..._vapePresets,
  ..._brushPresets,
  ..._stickPresets,
  ..._gunPresets,
};

// ---- reading a part's options while it is built

class _Opts {
  _Opts(this.d, this.slot, this.part);
  final WeaponDesign d;
  final WeaponSlot slot;
  final WeaponPart part;

  double operator [](String id) {
    final o = part.option(id);
    return o == null ? 0 : d.option(slot, o);
  }

  int i(String id) => this[id].round();

  /// The page slot of material option [id] (null: as made, or an extra
  /// choice: [i] tells which).
  int? material([String id = 'material']) => part.option(id)?.slotOf(i(id));
}

/// [own] drawn as [to] (none: as it is).
Map<int, int> _as(int own, int? to) => to == null ? const {} : {own: to};

WeaponColors _recolor(
  WeaponColors c, {
  int? main,
  int? second,
  bool swap = false,
}) {
  final m = main ?? c.main;
  final s = second ?? c.second;
  return WeaponColors(
    c.id,
    c.label,
    main: swap ? s : m,
    second: swap ? m : s,
    metal: c.metal,
    wrap: c.wrap,
    gem: c.gem,
    custom: c.custom,
  );
}

// ---- building a weapon from its parts

/// A sword: the grip and pommel, the guard at the grip's front, the
/// blade from the guard's top. Gives the blade's painter, whether it
/// settles (never) and the colours it is painted in.
(_Paint?, bool, WeaponColors) _buildSword(
  _Builder b,
  WeaponDesign d,
  WeaponColors colors,
) {
  final grip = d.partAt(WeaponSlot.grip)!;
  final pommel = d.partAt(WeaponSlot.pommel)!;
  final guard = d.partAt(WeaponSlot.guard)!;
  final blade = d.partAt(WeaponSlot.blade)!;

  final go = _Opts(d, WeaponSlot.grip, grip);
  final gd = grip._make as _GripDef;
  final back = go['length'], gr = go['thick'];

  final bo = _Opts(d, WeaponSlot.blade, blade);
  final bd = blade._make as _BladeDef;
  final len = bo['length'], wide = bo['width'], curve = bo['curve'];
  Vector3 Function(Vector3) bladeWarp(double z0) => (p) {
    final zl = p.z - z0;
    final m = bd.mid(zl);
    final z = zl * len;
    final t = math.max(0.0, z / (bd.length * len));
    final y = m + (p.y - m) * wide + curve * 0.16 * bd.length * len * t * t;
    return Vector3(p.x, y, z0 + z);
  };

  // The parts fit each other (there is no depth buffer: parts that run
  // into each other fight in the sort). Each is measured built on its
  // own first:
  final uo = _Opts(d, WeaponSlot.guard, guard);
  final ud = guard._make as _GuardDef;
  final base = _guardZ + ud.bladeAt;
  // * the guard is at least as wide as the blade's root, either side
  //   (and grows with a widened blade);
  final root = [
    for (final p in _dry((s) => bd.build(s, base, bo), bladeWarp(base)))
      if (p.z < base + 0.012) p,
  ];
  final guardOwn = _dry((s) => ud.build(s, back, uo), null, skip: 'langet');
  double most(Iterable<double> v, double or) =>
      v.isEmpty ? or : v.reduce(math.max);
  final bladeUp = most(root.map((p) => p.y), 0),
      bladeDown = most(root.map((p) => -p.y), 0);
  final guardUp = most(guardOwn.map((p) => p.y), 0),
      guardDown = most(guardOwn.map((p) => -p.y), 0);
  var gw = math.max(1.0, wide);
  if (guardUp > 0.004 && guardDown > 0.004) {
    gw = math.max(
      gw,
      math.max((bladeUp + 0.004) / guardUp, (bladeDown + 0.004) / guardDown),
    );
  }
  // * and at least as thick as the grip where they meet (thinner, the
  //   grip's sides show past its flats as if they ran through it);
  // (Its surfaces, that the grip and blade end on: its jewels and knobs
  // left out.)
  final surfOwn = _dry(
    (s) => ud.build(s, back, uo),
    null,
    skip: 'langet',
    jewels: false,
  );
  final flats = most([
    for (final p in surfOwn)
      if ((p.z - _guardZ).abs() < 0.02) p.x.abs(),
  ], 0);
  final gx = flats > 0.004 ? math.max(1.0, (gr + 0.0015) / flats) : 1.0;
  final same = gw == 1 && gx == 1;
  Vector3 guardWarp(Vector3 p) => Vector3(p.x * gx, p.y * gw, p.z);
  final guardPts = same ? guardOwn : [for (final p in guardOwn) guardWarp(p)];
  final guardSurf = [for (final p in surfOwn) same ? p : guardWarp(p)];
  // * the grip runs up to the guard's underside and ends on it, its end
  //   following that surface, not inside the guard: no depth buffer, so
  //   a grip's end inside the guard sorts through it from some side (its
  //   end showing through the guard's top or flats, its sides over the
  //   guard's) as the sword turns. Its end ring sits on the underside
  //   ([_seatOn]) and its end cap, hidden there, is left out;
  bool onGrip(Vector3 p, double r) => p.x.abs() <= r && p.y.abs() <= r * 1.15;
  double? under(double x, double y, double from) =>
      _meetZ(guardSurf, x, y, up: false, lo: from, hi: _guardZ + 0.03);
  final foot = [
    for (final (x, y) in [
      (0.0, 0.0),
      for (var k = 0; k < 24; k++)
        (
          gr * 1.12 * math.cos(k * math.pi / 12),
          gr * 1.3 * math.sin(k * math.pi / 12),
        ),
    ])
      ?under(x, y, _guardZ - 0.035),
  ];
  final front = foot.isEmpty
      ? _guardZ
      : foot.reduce(math.min).clamp(_guardZ - 0.03, _guardZ + 0.01);
  double? gripSeat(Vector3 p) =>
      p.z < front - 1e-7 ? null : under(p.x, p.y, front - 0.0005);

  // * the blade stands on the guard's top (its langets aside), not
  //   inside it;
  final top = [
    for (final p in guardPts)
      // (Near the middle and near where the blade was drawn to stand: a
      // knuckle bow's far end is no top.)
      if (p.y.abs() <= 0.012 && p.z > _guardZ - 0.03 && p.z < base + 0.03) p.z,
  ];
  final z0 = top.isEmpty ? base : top.reduce(math.max) - 0.002;
  //   Its base stands on the guard's top the same way: each corner of
  //   its base on that surface, the base's end face left out.
  final warpBlade = bladeWarp(z0);
  double? bladeSeat(Vector3 p) {
    if ((p.z - z0).abs() > 1e-7) return null;
    final q = warpBlade(p.clone());
    return _meetZ(
      guardSurf,
      q.x,
      q.y,
      up: true,
      near: z0,
      lo: z0 - 0.006,
      hi: z0 + 0.006,
    );
  }

  // * the pommel meets the grip's end, a little into it.
  final po = _Opts(d, WeaponSlot.pommel, pommel);
  final pd = pommel._make as _PommelDef;
  final ps = po['size'];
  Vector3 pommelSize(Vector3 p) =>
      Vector3(p.x * ps, p.y * ps, -back + (p.z + back) * ps);
  // (Up to it if it stops short; down if it runs into it.)
  final into = [
    for (final p in _dry((s) => pd.build(s, back, po), pommelSize))
      if (onGrip(p, gr * 2) && (p.z + back).abs() < 0.03) p.z,
  ];
  final drop = into.isEmpty ? 0.0 : into.reduce(math.max) - (-back + 0.003);

  _seatOn(
    b,
    gripSeat,
    () => b.with_(
      () => b.tagged(
        WeaponSlot.grip,
        () => gd.build != null
            ? gd.build!(b, back, gr, front, go)
            : _grip(
                b,
                back,
                r: gr,
                bands: gd.bandSlot == null ? 0 : go.i('bands'),
                bandSlot: gd.bandSlot ?? _metal,
                front: front,
              ),
      ),
      remap: _as(_wrap, go.material()),
    ),
  );

  //   What of it reaches past the grip's end stops on that end (its
  //   corners there set on it; its faces wholly on the grip's end left
  //   out): a pommel through the grip's end fights it in the sort.
  Vector3 pommelAt(Vector3 p) => pommelSize(p.clone())..z -= drop;
  double? pommelSeat(Vector3 p) {
    final q = pommelAt(p);
    return q.z > -back && onGrip(q, gr * 2.5) ? -back : null;
  }

  b.with_(
    () {
      final w = b.warp, h = b.hidden;
      b.warp = (p) {
        final z = pommelSeat(p);
        final q = w == null ? p : w(p);
        if (z != null) q.z = z;
        return q;
      };
      b.hidden = (pts) =>
          (h?.call(pts) ?? false) ||
          pts.every((p) => pommelSeat(p) != null && onGrip(pommelAt(p), gr));
      try {
        b.tagged(WeaponSlot.pommel, () => pd.build(b, back, po));
      } finally {
        b.warp = w;
        b.hidden = h;
      }
    },
    remap: _as(pd.slot, po.material()),
    warp: (p) => pommelSize(p)..z -= drop,
  );

  // * a guard's langets (plates up the blade's flats, drawn from 8 mm
  //   off its middle) lie on the blade's flats, not in them: moved out to
  //   them, their faces against the blade left out (where the blade is
  //   behind them all over: a parrying lug's reach past its edges).
  final rootThick = most([
    for (final p in _dry((s) => bd.build(s, z0, bo), warpBlade))
      if (p.z >= z0 && p.z < z0 + 0.05) p.x.abs(),
  ], 0.008);
  // (A hair into the blade: off it, the snapped corners open a crack.)
  final langetOut = rootThick - 0.0005 - 0.008;
  bool onBlade(Vector3 p) {
    final y = p.y * gw;
    return y <= bladeUp && y >= -bladeDown;
  }

  b.hidden = (pts) =>
      b.role == 'langet' &&
      pts.every((p) => (p.x.abs() - 0.008).abs() < 1e-7 && onBlade(p));
  // (Its plates in short lengths: see [_Builder.split].)
  b.split = Vector3(0, 0.025, 0);
  // * and what reaches past the blade's edges (a parrying lug, a
  //   knuckle bow's hook beside a wide blade) ends on them, or clears
  //   them: told where they are.
  final bladeTris = _dry((s) => bd.build(s, z0, bo), warpBlade, jewels: false);
  b.bladeEdge = (z, side) {
    final e = _edgeAt(bladeTris, z, side);
    return e == null ? null : e / gw;
  };
  try {
    b.with_(
      () => b.tagged(WeaponSlot.guard, () => ud.build(b, back, uo)),
      remap: _as(ud.slot, uo.material()),
      warp: (p) {
        final q = same ? p.clone() : guardWarp(p);
        // (Langets go by the blade's thickness, not the guard's.)
        if (b.role == 'langet') q.x = p.x + p.x.sign * langetOut;
        return q;
      },
    );
  } finally {
    b.hidden = null;
    b.split = null;
    b.bladeEdge = null;
  }

  final mat = bo.material();
  _Paint? paint;
  b.with_(
    () => _seatOn(
      b,
      bladeSeat,
      () => b.tagged(WeaponSlot.blade, () => paint = bd.build(b, z0, bo)),
    ),
    remap: _as(_main, mat),
    warp: warpBlade,
  );
  final pc = mat == null
      ? colors
      : _recolor(colors, main: _slotColor(colors, mat));
  return (paint, false, pc);
}

/// Builds [part] with the corners [seat] gives a height moved to it (a
/// part's end set on another part's surface; [seat] is given each point
/// as built, before the builder's warp, and its height is set after that
/// warp), and its faces whose corners all get one left out: they lie on
/// that surface, inside the other part.
void _seatOn(
  _Builder b,
  double? Function(Vector3 p) seat,
  void Function() part,
) {
  final w = b.warp, h = b.hidden;
  b.warp = (p) {
    final z = seat(p);
    final q = w == null ? p : w(p);
    if (z != null) q.z = z;
    return q;
  };
  b.hidden = (pts) =>
      (h?.call(pts) ?? false) || pts.every((p) => seat(p) != null);
  try {
    part();
  } finally {
    b.warp = w;
    b.hidden = h;
  }
}

/// Where a line along z through ([x], [y]) meets [tris] (corners in
/// threes, each turned to face out) between [lo] and [hi], on a face
/// that looks up (+z: [up]) or down: the lowest, or with [near] the
/// nearest to it (null: nowhere).
double? _meetZ(
  List<Vector3> tris,
  double x,
  double y, {
  required bool up,
  required double lo,
  required double hi,
  double? near,
}) {
  double? best;
  for (var i = 0; i + 2 < tris.length; i += 3) {
    final a = tris[i], b = tris[i + 1], c = tris[i + 2];
    final nz = (b.x - a.x) * (c.y - a.y) - (b.y - a.y) * (c.x - a.x);
    if (up ? nz <= 1e-12 : nz >= -1e-12) continue;
    final w0 = ((b.x - x) * (c.y - y) - (b.y - y) * (c.x - x)) / nz;
    final w1 = ((c.x - x) * (a.y - y) - (c.y - y) * (a.x - x)) / nz;
    final w2 = 1 - w0 - w1;
    if (w0 < -1e-6 || w1 < -1e-6 || w2 < -1e-6) continue;
    final z = a.z * w0 + b.z * w1 + c.z * w2;
    if (z < lo || z > hi) continue;
    if (best == null ||
        (near == null ? z < best : (z - near).abs() < (best - near).abs())) {
      best = z;
    }
  }
  return best;
}

/// How far out on [side] (+1: +y, -1: -y) [tris] (corners in threes)
/// reach at height [z]: where the plane through z cuts them (null: it
/// misses them all).
double? _edgeAt(List<Vector3> tris, double z, double side) {
  double? best;
  for (var i = 0; i + 2 < tris.length; i += 3) {
    for (var k = 0; k < 3; k++) {
      final a = tris[i + k], c = tris[i + (k + 1) % 3];
      if ((a.z - z) * (c.z - z) > 0 || a.z == c.z) continue;
      final y = a.y + (c.y - a.y) * (z - a.z) / (c.z - a.z);
      if (best == null || y * side > best) best = y * side;
    }
  }
  return best;
}

/// The corners [part] makes, built on its own with [warp] (the faces of
/// pieces whose role is [skip] left out; without [jewels], jewels too).
List<Vector3> _dry(
  void Function(_Builder b) part,
  Vector3 Function(Vector3)? warp, {
  String? skip,
  bool jewels = true,
}) {
  final s = _Builder()..warp = warp;
  part(s);
  final out = <Vector3>[];
  final idx = s._i, tags = s._ip;
  for (var t = 0; t < tags.length; t++) {
    if (skip != null && s.pieces[tags[t]].role == skip) continue;
    if (!jewels && s.pieces[tags[t]].kind == 'jewel') continue;
    for (var k = 0; k < 3; k++) {
      final v = idx[t * 3 + k] * 3;
      out.add(Vector3(s._p[v], s._p[v + 1], s._p[v + 2]));
    }
  }
  return out;
}

/// What a shield's shape is told about the other parts.
class _ShieldCtx {
  _ShieldCtx({
    required this.face,
    required this.paint,
    required this.rimSlot,
    required this.studSlot,
    required this.rim,
    required this.studs,
    required this.boss,
    required this.bossOpts,
    this.studHeight = 0.9,
    this.rimDeco,
    this.rimOpts,
  });

  /// The face's id (the first two shapes draw theirs in facets).
  final String face;
  final _Paint? paint;
  final int rimSlot, studSlot;

  /// How far in the rim reaches (1: none), its studs and how pointed
  /// they are.
  final double rim;
  final int studs;
  final double studHeight;

  /// What the rim carries on its top, and the rim's options.
  final _RimDeco? rimDeco;
  final _Opts? rimOpts;

  /// The boss's id and options (the first round shield's is its own).
  final String boss;
  final _Opts bossOpts;

  /// Sets what the rim carries on its top ([edge]: the way round it).
  void decorate(_Builder b, int m, _RimEdge edge) {
    final d = rimDeco, o = rimOpts;
    if (d != null && o != null) d(b, m, edge, rimSlot, studSlot, o);
  }
}

/// Where things go on a shield's face.
class _ShieldOn {
  _ShieldOn(
    this.on, {
    required this.hw,
    required this.top,
    required this.bot,
    required this.cy,
    this.bossBuilt = false,
    this.field,
    Vector3 Function(double across, double up)? backAt,
  }) : backAt = backAt ?? ((a, u) => Vector3(_backX, u, -a));

  /// A point of the face (across, up).
  final Vector3 Function(double across, double up) on;

  /// A point of the back (across, up): under the face, following its
  /// dome or curve.
  final Vector3 Function(double across, double up) backAt;

  /// Half its width, its top and bottom, and its middle's height.
  final double hw, top, bot, cy;

  /// Whether the shape built the boss itself.
  final bool bossBuilt;

  /// The field's outline (the rim's inner edge; across, up), when the
  /// shape knows it.
  final List<(double, double)>? field;

  Vector3 get centre => on(0, cy);

  /// How far the field reaches left (negative) and right of the middle
  /// at height [up] (null: it is not that high or low).
  (double, double)? extent(double up) {
    final f = field;
    if (f == null) {
      return up > bot && up < top ? (-hw * 0.85, hw * 0.85) : null;
    }
    double? lo, hi;
    for (var k = 0; k < f.length; k++) {
      final (ax, ay) = f[k];
      final (bx, by) = f[(k + 1) % f.length];
      if ((ay > up) == (by > up)) continue;
      final x = ax + (bx - ax) * (up - ay) / (by - ay);
      lo = lo == null ? x : math.min(lo, x);
      hi = hi == null ? x : math.max(hi, x);
    }
    return lo == null ? null : (lo, hi!);
  }

  /// Which way the face looks at (across, up): out of it.
  Vector3 normal(double across, double up) {
    const e = 0.004;
    final da = on(across + e, up) - on(across - e, up);
    final du = on(across, up + e) - on(across, up - e);
    final n = da.cross(du);
    if (n.length2 < 1e-14) return Vector3(1, 0, 0);
    n.normalize();
    if (n.x < 0) n.negate();
    return n;
  }
}

(_Paint?, bool, WeaponColors) _buildShield(
  _Builder b,
  WeaponDesign d,
  WeaponColors colors,
) {
  final shape = d.partAt(WeaponSlot.shape)!;
  final face = d.partAt(WeaponSlot.face)!;
  final rim = d.partAt(WeaponSlot.rim)!;
  final boss = d.partAt(WeaponSlot.boss)!;

  final fo = _Opts(d, WeaponSlot.face, face);
  final fd = face._make as _FaceDef;
  final swap = fo.i('swap') == 1;
  final ro = _Opts(d, WeaponSlot.rim, rim);
  final rd = rim._make as _RimDef;
  final bo = _Opts(d, WeaponSlot.boss, boss);
  final bd = boss._make as _BossDef;
  final sd = shape._make as _ShapeDef;
  final ctx = _ShieldCtx(
    face: face.id,
    paint: fd.paint,
    rimSlot: ro.material() ?? rd.slot,
    studSlot: rd.studSlot ?? (rd.slot == _metal ? _gem : _metal),
    rim: 1 - ro['band'],
    studs: ro.i('studs'),
    studHeight: rd.studHeight,
    rimDeco: rd.deco,
    rimOpts: ro,
    boss: boss.id,
    bossOpts: bo,
  );
  final so = _Opts(d, WeaponSlot.shape, shape);
  // A body of one material: its main colour is that material's, the
  // painted face kept (painted in it) and the back left as it is. A
  // see-through body is all of it, face and back, its picture kept as
  // stained glass.
  final body = so.material();
  final clearBody = body != null && _clearOf(body) != null;
  late final _ShieldOn on;
  b.plain = clearBody ? body : null;
  if (clearBody) b.glass = _clearOf(body);
  try {
    b.with_(
      () => b.tagged(WeaponSlot.shape, () => on = sd.build(b, ctx, so)),
      remap: !clearBody ? null : {_main: body, _second: body, _dark: body},
    );
  } finally {
    b.plain = null;
  }
  var bossTop = 0.0;
  if (!on.bossBuilt) {
    // The boss grows and shrinks with the shield (against its size as
    // made, so a first design keeps its own boss).
    final made = _Opts(
      WeaponDesign(d.type, '', '', d.parts),
      WeaponSlot.shape,
      shape,
    );
    final k = made['size'] == 0 ? 1.0 : so['size'] / made['size'];
    final c = on.centre;
    // (It stands on the face: in the sort it is in front of it. A jewel
    // with nothing laid on the face round it, from any side the face is
    // seen from, however broad the faces under it: so far out, it would
    // cover bars and spokes that run up to it.)
    final lift = bd.slot != _gem || d.extras.isNotEmpty
        ? 0.06
        : math.max(0.06, b.liftOver(c, Vector3(1, 0, 0), 0.07 * k));
    b.with_(
      () => b.tagged(
        WeaponSlot.boss,
        lift: (Vector3(1, 0, 0), lift),
        seatedOn: Vector3(1, 0, 0),
        () => bossTop = bd.build(b, c, bo) * k,
      ),
      remap: _as(bd.slot, bo.material()),
      // Sized with the shield, and seated on the face: every point moved
      // out or in as the face is under it, so its foot lies on a domed,
      // curved or ridged face all round (no gap, nothing sunk).
      warp: (p) {
        final q = k == 1 ? p : c + (p - c) * k;
        var x = on.on(-q.z, q.y).x;
        // (A jewel on the faces as they are built, too: where they stand
        // out past the face's own shape, a sharp ridge drawn in a few
        // facets, it would sink into them.)
        if (bd.slot == _gem) x = math.max(x, b.frontAt(q.y, q.z) ?? x);
        return q + Vector3(x - c.x, 0, 0);
      },
    );
  }
  for (final e in d.extras) {
    final ed = e._make as _ExtraDef;
    final eo = _Opts(d, WeaponSlot.extras, e);
    b.with_(
      () => b.tagged(
        WeaponSlot.extras,
        role: e.id,
        lift: (Vector3(1, 0, 0), 0.025),
        // (A stick stands off the face past its ends: all of it shows.)
        seatedOn: e.id == 'stick' ? null : Vector3(1, 0, 0),
        () => ed.build(b, on, eo, bossTop),
      ),
      remap: _as(ed.slot, eo.material(ed.material)),
    );
  }
  // The back: what the shield is held by, lying on its back plane and
  // standing off it behind. Sorted far out behind: from the front it is
  // behind the shield (hidden anyway), from behind it is in front of the
  // back however steeply it is seen, where the back's own triangles
  // higher up would otherwise come nearer. Each piece is a closed box:
  // seen edge on nothing looks through it.
  b.tagged(
    null,
    lift: (Vector3(-1, 0, 0), _backPieceLift),
    () => _shieldBack(b, on, so.i('back')),
  );
  // (A body in its second colour keeps two colours: the main one takes
  // the second's place.)
  final bodyColor = body == null || clearBody ? null : _slotColor(colors, body);
  return (
    fd.paint,
    sd.settles,
    _recolor(
      colors,
      main: bodyColor,
      second: bodyColor == colors.second ? colors.main : null,
      swap: swap,
    ),
  );
}
