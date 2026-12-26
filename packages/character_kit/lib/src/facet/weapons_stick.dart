part of 'weapons.dart';

// Walking sticks: something to lean on. A stick is its handle (a crook, a
// derby, a T bar, a duck's head, a soft bent one), its shaft (plain wood,
// bamboo, a twist of two colours, candy bands, a folding one, clear
// plastic round a coloured core), its foot (rubber, a spike, a metal cap,
// four little feet, a tennis ball) and a charm.
//
// Held in the right fist by the handle, which runs along +z through the
// fist (the origin) as a sword's grip does; the shaft hangs down -y from
// the handle's front end to the foot. The moves that lean on it
// (moves_stick.dart) put the foot on the floor ([stickInfo]).
//
// The colourway: main the shaft, second its other colour and the charm,
// metal the fittings, wrap the handle, gem the foot's or the eyes'.

// ---- colourways (ids are saved in files: never change one)

const _stJuniper = WeaponColors(
  'juniper',
  'Juniper',
  main: 0xFF8A4B2A,
  second: 0xFF2FB59A,
  metal: 0xFFE2B84A,
  wrap: 0xFF5A2C48,
  gem: 0xFFFF7A3C,
);
const _stArcade = WeaponColors(
  'arcade',
  'Arcade',
  main: 0xFF3A2BD0,
  second: 0xFFFF4FC4,
  metal: 0xFFB9F2FF,
  wrap: 0xFF1B1740,
  gem: 0xFFC8FF3A,
);
const _stSherbet = WeaponColors(
  'sherbet',
  'Sherbet',
  main: 0xFFFF8A5C,
  second: 0xFFFFF0C9,
  metal: 0xFF7A5CF0,
  wrap: 0xFF37C2B4,
  gem: 0xFFFFD83A,
);
const _stKiwi = WeaponColors(
  'kiwi',
  'Kiwi soda',
  main: 0xFF9ADB4A,
  second: 0xFF7A3FD0,
  metal: 0xFFE9EDF2,
  wrap: 0xFF2A5A3C,
  gem: 0xFFFF5A7A,
);
const _stLacquer = WeaponColors(
  'lacquer',
  'Red lacquer',
  main: 0xFFC2262E,
  second: 0xFF18B8C8,
  metal: 0xFFF0C64A,
  wrap: 0xFF231A20,
  gem: 0xFFF7F1DE,
);
const _stWalnut = WeaponColors(
  'walnut',
  'Walnut',
  main: 0xFF6B4226,
  second: 0xFFC9A06A,
  metal: 0xFFC2C8CE,
  wrap: 0xFF4A2B18,
  gem: 0xFF2C2A2C,
);

const _stickDesigns = <WeaponType>[
  WeaponType('crookStick', 'Crook stick', WeaponCarry.rightHand, [
    _stJuniper,
    _stLacquer,
    _stKiwi,
    _stWalnut,
  ], stick: true),
  WeaponType('bambooStick', 'Bamboo stick', WeaponCarry.rightHand, [
    _stKiwi,
    _stSherbet,
    _stArcade,
    _stWalnut,
  ], stick: true),
  WeaponType('duckStick', 'Duck stick', WeaponCarry.rightHand, [
    _stLacquer,
    _stSherbet,
    _stJuniper,
    _stArcade,
  ], stick: true),
  WeaponType('candyStick', 'Candy stick', WeaponCarry.rightHand, [
    _stSherbet,
    _stLacquer,
    _stArcade,
    _stKiwi,
  ], stick: true),
  WeaponType('clearStick', 'Clear stick', WeaponCarry.rightHand, [
    _stArcade,
    _stKiwi,
    _stSherbet,
    _stLacquer,
  ], stick: true),
  WeaponType('quadStick', 'Four-foot stick', WeaponCarry.rightHand, [
    _stSherbet,
    _stArcade,
    _stWalnut,
    _stKiwi,
  ], stick: true),
];

// ---- parts

const _stMaterial = WeaponOption.material('material', 'Material');
const _stThick = WeaponOption(
  'thick',
  'Thickness',
  min: 0.8,
  max: 1.5,
  value: 1,
);
const _stSize = WeaponOption('size', 'Size', min: 0.7, max: 1.5, value: 1);
const _stLength = WeaponOption(
  'length',
  'Length',
  min: 0.7,
  max: 0.95,
  value: 0.82,
  unit: WeaponUnit.cm,
  steps: 25,
);

const _stickHandles = <WeaponPart>[
  WeaponPart(
    'crook',
    'Crook',
    WeaponSlot.stickHandle,
    'crook',
    options: [_stMaterial],
  ),
  WeaponPart(
    'derby',
    'Derby',
    WeaponSlot.stickHandle,
    'derby',
    options: [_stMaterial],
  ),
  WeaponPart(
    'tee',
    'T bar',
    WeaponSlot.stickHandle,
    'tee',
    options: [_stMaterial],
  ),
  WeaponPart(
    'duck',
    'Duck',
    WeaponSlot.stickHandle,
    'duck',
    options: [_stMaterial],
  ),
  WeaponPart(
    'soft',
    'Soft grip',
    WeaponSlot.stickHandle,
    'soft',
    options: [_stMaterial],
  ),
];
const _stickShafts = <WeaponPart>[
  WeaponPart(
    'plain',
    'Plain',
    WeaponSlot.shaft,
    'plain',
    options: [_stLength, _stThick, _stMaterial],
  ),
  WeaponPart(
    'bamboo',
    'Bamboo',
    WeaponSlot.shaft,
    'bamboo',
    options: [_stLength, _stThick, _stMaterial],
  ),
  WeaponPart(
    'twist',
    'Twist',
    WeaponSlot.shaft,
    'twist',
    options: [_stLength, _stThick, _stMaterial],
  ),
  WeaponPart(
    'candy',
    'Candy bands',
    WeaponSlot.shaft,
    'candy',
    options: [_stLength, _stThick, _stMaterial],
  ),
  WeaponPart(
    'folding',
    'Folding',
    WeaponSlot.shaft,
    'folding',
    options: [_stLength, _stThick, _stMaterial],
  ),
];
const _stickTips = <WeaponPart>[
  WeaponPart(
    'rubber',
    'Rubber foot',
    WeaponSlot.stickTip,
    'rubber',
    options: [_stSize, _stMaterial],
  ),
  WeaponPart(
    'cap',
    'Metal cap',
    WeaponSlot.stickTip,
    'cap',
    options: [_stSize, _stMaterial],
  ),
  WeaponPart(
    'spike',
    'Spike',
    WeaponSlot.stickTip,
    'spike',
    options: [_stSize, _stMaterial],
  ),
  WeaponPart(
    'quad',
    'Four feet',
    WeaponSlot.stickTip,
    'quad',
    options: [_stSize, _stMaterial],
  ),
  WeaponPart(
    'ball',
    'Tennis ball',
    WeaponSlot.stickTip,
    'ball',
    options: [_stSize, _stMaterial],
  ),
];
const _stickCharms = <WeaponPart>[
  WeaponPart('none', 'None', WeaponSlot.stickCharm, 'none'),
  WeaponPart(
    'strap',
    'Wrist strap',
    WeaponSlot.stickCharm,
    'strap',
    options: [_stSize, _stMaterial],
  ),
  WeaponPart(
    'bell',
    'Bell',
    WeaponSlot.stickCharm,
    'bell',
    options: [_stSize, _stMaterial],
  ),
  WeaponPart(
    'tassel',
    'Tassel',
    WeaponSlot.stickCharm,
    'tassel',
    options: [_stSize, _stMaterial],
  ),
];

const _stickPresets = <String, _Preset>{
  'crookStick': _Preset({
    'stickHandle': 'crook',
    'shaft': 'plain',
    'stickTip': 'rubber',
    'stickCharm': 'none',
  }),
  'bambooStick': _Preset({
    'stickHandle': 'derby',
    'shaft': 'bamboo',
    'stickTip': 'cap',
    'stickCharm': 'tassel',
  }),
  'duckStick': _Preset({
    'stickHandle': 'duck',
    'shaft': 'plain',
    'stickTip': 'cap',
    'stickCharm': 'none',
  }),
  'candyStick': _Preset({
    'stickHandle': 'crook',
    'shaft': 'candy',
    'stickTip': 'ball',
    'stickCharm': 'none',
  }),
  // (material 14: the first clear plastic)
  'clearStick': _Preset(
    {
      'stickHandle': 'tee',
      'shaft': 'twist',
      'stickTip': 'rubber',
      'stickCharm': 'bell',
    },
    {'stickHandle.material': 14},
  ),
  'quadStick': _Preset({
    'stickHandle': 'soft',
    'shaft': 'folding',
    'stickTip': 'quad',
    'stickCharm': 'strap',
  }),
};

/// The colour a part is made in.
int? _stickOwn(WeaponPart p) => switch (p.slot) {
  WeaponSlot.stickHandle => _wrap,
  WeaponSlot.shaft => _main,
  WeaponSlot.stickTip => switch (p.id) {
    'cap' || 'spike' || 'quad' => _metal,
    _ => _gem,
  },
  WeaponSlot.stickCharm => p.id == 'bell' ? _gem : _second,
  _ => null,
};

/// How far ahead of the middle of the fist the shaft stands.
const _stShaftZ = 0.068;

(_Paint?, bool, WeaponColors) _buildStick(
  _Builder b,
  WeaponDesign d,
  WeaponColors colors,
) {
  WeaponPart part(WeaponSlot s) => d.partAt(s)!;
  final handle = part(WeaponSlot.stickHandle);
  final shaft = part(WeaponSlot.shaft);
  final tip = part(WeaponSlot.stickTip);
  final charm = part(WeaponSlot.stickCharm);
  final ho = _Opts(d, WeaponSlot.stickHandle, handle);
  final so = _Opts(d, WeaponSlot.shaft, shaft);
  final to = _Opts(d, WeaponSlot.stickTip, tip);
  final co = _Opts(d, WeaponSlot.stickCharm, charm);
  final len = so['length'], r = 0.0115 * so['thick'];
  const z = _stShaftZ;
  Vector3 at(double y, [double dz = 0, double x = 0]) => Vector3(x, y, z + dz);

  void path(List<(Vector3, double)> pts, int slot, {int sides = 8}) {
    for (var i = 1; i < pts.length; i++) {
      b.rod(
        pts[i - 1].$1,
        pts[i].$1,
        pts[i - 1].$2,
        slot,
        r2: pts[i].$2,
        sides: sides,
        caps: i == 1 || i == pts.length - 1,
      );
    }
  }

  // ---- the handle (through the fist: no thicker than it closes round)
  const neck = -0.05;
  b.with_(
    () => b.tagged(WeaponSlot.stickHandle, () {
      switch (handle.id) {
        case 'crook':
          path([
            (at(neck), 0.0125),
            (at(-0.024, -0.002), 0.0125),
            (at(-0.006, -0.014), 0.0125),
            (at(0, -0.034), 0.0125),
            (at(0, -0.1), 0.0125),
            (at(-0.008, -0.12), 0.0125),
            (at(-0.028, -0.134), 0.0125),
            (at(-0.056, -0.136), 0.0115),
          ], _wrap);
        case 'derby':
          path([(at(neck), 0.013), (at(-0.006), 0.0135)], _wrap);
          path([
            (at(-0.004, 0.022), 0.009),
            (at(0.001, 0.006), 0.0145),
            (at(0, -0.05), 0.013),
            (at(0.002, -0.1), 0.0145),
            (at(-0.006, -0.13), 0.0125),
            (at(-0.012, -0.144), 0.006),
          ], _wrap);
        case 'tee':
          path([(at(neck), 0.012), (at(-0.008), 0.012)], _metal);
          path([(at(0, 0.012), 0.013), (at(0, -0.128), 0.013)], _wrap);
          b.ball(at(0, 0.022), 0.0165, _metal);
          b.ball(at(0, -0.138), 0.0165, _metal);
        case 'duck':
          path([(at(neck), 0.013), (at(-0.004), 0.015)], _wrap);
          path([
            (at(0.002, 0.004), 0.015),
            (at(0, -0.04), 0.0125),
            (at(0.002, -0.1), 0.0135),
            (at(0.014, -0.128), 0.007),
          ], _wrap);
          b.jewel(
            at(0.022, 0.014),
            Vector3(0.0165, 0, 0),
            Vector3(0, 0.018, 0),
            Vector3(0, 0, 0.0195),
            _wrap,
          );
          path([(at(0.017, 0.03), 0.0095), (at(0.012, 0.056), 0.0065)], _metal);
          for (final s in [-1.0, 1.0]) {
            b.stud(
              at(0.0285, 0.02, s * 0.0145),
              Vector3(s, 0.2, 0.2).normalized(),
              0.0045,
              _gem,
            );
          }
        case 'soft':
          path([
            (at(neck), 0.012),
            (at(-0.02, -0.002), 0.012),
            (at(-0.004, -0.018), 0.0125),
          ], _metal);
          path([
            (at(0, -0.022), 0.0165),
            (at(0.002, -0.068), 0.0145),
            (at(0, -0.12), 0.0165),
            (at(-0.002, -0.134), 0.012),
          ], _wrap);
      }
    }),
    remap: _as(_wrap, ho.material()),
  );

  // ---- the shaft, from the neck's collar to its foot
  final foot = switch (tip.id) {
    'quad' => 0.052,
    'ball' => 0.045,
    'spike' => 0.05,
    _ => 0.03,
  };
  final top = neck, end = -len + foot;
  b.with_(
    () => b.tagged(WeaponSlot.shaft, () {
      b.rod(at(top + 0.006), at(top - 0.012), r * 1.4, _metal, sides: 8);
      // (Hidden joints have no end faces: a collar, a ring or the foot
      // covers them, and two flat on each other sort badly.)
      final from = top - 0.009;
      final span = from - end;
      switch (shaft.id) {
        case 'bamboo':
          const n = 5;
          for (var i = 0; i < n; i++) {
            final a = from - span * i / n, c = from - span * (i + 1) / n;
            b.rod(
              at(a),
              at(c + 0.008),
              r * 1.08,
              _main,
              r2: r,
              sides: 8,
              caps: false,
            );
            b.rod(at(c + 0.008), at(c), r * 1.3, _second, sides: 8);
          }
        case 'twist':
        case 'candy':
          final n = shaft.id == 'twist' ? 22 : 9;
          for (var i = 0; i < n; i++) {
            final a = from - span * i / n, c = from - span * (i + 1) / n;
            // (a twist: each short length a flat bar turned on from the
            // last; candy: broad round bands)
            if (shaft.id == 'candy') {
              b.rod(
                at(a),
                at(c),
                r,
                i.isEven ? _main : _second,
                sides: 8,
                caps: false,
              );
            } else {
              final t = i * math.pi / 7;
              final o = Vector3(math.cos(t), 0, math.sin(t)) * (r * 0.42);
              final t2 = (i + 1) * math.pi / 7;
              final o2 = Vector3(math.cos(t2), 0, math.sin(t2)) * (r * 0.42);
              b.rod(
                at(a) + o,
                at(c) + o2,
                r * 0.66,
                _main,
                sides: 6,
                caps: false,
              );
              b.rod(
                at(a) - o,
                at(c) - o2,
                r * 0.66,
                _second,
                sides: 6,
                caps: false,
              );
            }
          }
        case 'folding':
          const n = 4;
          for (var i = 0; i < n; i++) {
            final a = from - span * i / n, c = from - span * (i + 1) / n;
            final k = 1.12 - 0.08 * i;
            b.rod(
              at(a),
              at(c),
              r * k,
              i.isEven ? _main : _second,
              sides: 8,
              caps: false,
            );
            if (i > 0) {
              b.rod(at(a + 0.012), at(a - 0.012), r * 1.4, _metal, sides: 8);
            }
          }
        default:
          b.rod(
            at(from),
            at(end),
            r * 1.12,
            _main,
            r2: r * 0.92,
            sides: 8,
            caps: false,
          );
      }
    }),
    remap: _as(_main, so.material()),
  );

  // ---- the foot (its lowest point is exactly the stick's length down)
  final k = to['size'];
  final own = _stickOwn(tip)!;
  b.with_(
    () => b.tagged(WeaponSlot.stickTip, () {
      switch (tip.id) {
        case 'cap':
          b.rod(at(end + 0.02), at(-len), r * 1.25 * k, _metal, sides: 8);
        case 'spike':
          b.rod(at(end + 0.02), at(end - 0.003), r * 1.3 * k, _metal, sides: 8);
          b.rod(
            at(end - 0.003),
            at(-len),
            r * 0.9 * k,
            _metal,
            r2: r * 0.12,
            sides: 6,
          );
        case 'quad':
          b.rod(at(end + 0.03), at(end - 0.004), r * 1.5, _metal, sides: 8);
          for (final (x, dz) in [(1, 1), (1, -1), (-1, 1), (-1, -1)]) {
            final out = 0.042 * k;
            final f = at(-len + 0.014, dz * out, x * out);
            final hub = at(end + 0.004, dz * r * 1.15, x * r * 1.15);
            b.rod(hub, f, r * 0.55, _metal, sides: 6, caps: false);
            b.rod(
              f + Vector3(0, 0.002, 0),
              at(-len, dz * out, x * out),
              0.0095 * k,
              _gem,
              r2: 0.012 * k,
              sides: 8,
            );
          }
        case 'ball':
          final rr = 0.03 * k;
          b.ball(at(-len + rr), rr, _gem);
        default:
          b.rod(
            at(end + 0.022),
            at(-len),
            r * 1.25 * k,
            _gem,
            r2: r * 1.8 * k,
            sides: 8,
          );
      }
    }),
    remap: _as(own, to.material()),
  );

  // ---- the charm, off the collar
  if (charm.id != 'none') {
    final c = co['size'];
    final from = at(top - 0.004, r * 1.3);
    b.with_(
      () => b.tagged(WeaponSlot.stickCharm, lift: (null, 0.01), () {
        switch (charm.id) {
          case 'strap':
            path(
              [
                (from, 0.003),
                (from + Vector3(0.012, -0.05, 0.016) * c, 0.0035),
                (from + Vector3(0.004, -0.1, 0.02) * c, 0.0035),
                (from + Vector3(-0.012, -0.052, 0.014) * c, 0.0035),
                (from + Vector3(0, -0.002, 0.002), 0.003),
              ],
              _second,
              sides: 4,
            );
          case 'bell':
            path(
              [(from, 0.002), (from + Vector3(0, -0.028, 0.012), 0.002)],
              _second,
              sides: 4,
            );
            b.ball(from + Vector3(0, -0.042, 0.014), 0.0135 * c, _gem);
          default:
            path(
              [(from, 0.002), (from + Vector3(0, -0.024, 0.01), 0.002)],
              _second,
              sides: 4,
            );
            b.ball(from + Vector3(0, -0.028, 0.011), 0.008 * c, _metal);
            b.rod(
              from + Vector3(0, -0.032, 0.012),
              from + Vector3(0, -0.032 - 0.05 * c, 0.014),
              0.006 * c,
              _second,
              r2: 0.011 * c,
              sides: 6,
            );
        }
      }),
      remap: _as(_stickOwn(charm)!, co.material()),
    );
  }
  return (null, false, colors);
}

/// What a walking stick is to lean on: where its foot stands (`tip`) in
/// the stick's own axes from the middle of the fist, in metres.
class StickInfo {
  const StickInfo(this.tip);
  final Vector3 tip;
}

/// [d]'s foot (null: not a walking stick).
StickInfo? stickInfo(WeaponDesign d) {
  if (weaponType(d.type)?.kind != WeaponKind.stick) return null;
  final n = d.normalized;
  final len = _Opts(n, WeaponSlot.shaft, n.partAt(WeaponSlot.shaft)!)['length'];
  return StickInfo(Vector3(0, -len, _stShaftZ));
}

final _stickMeshes = Expando<StickInfo>();

/// The stick built as [mesh] (null: not a stick's).
StickInfo? stickOfMesh(Mesh mesh) => _stickMeshes[mesh];
