/// What a vehicle is made of: its slots and their options, colour
/// channels, colourways and ready-made vehicles, for the creator to list;
/// and what makes a design buildable ([VehicleKit.validate], [repair],
/// [shuffle]).
library;

import 'dart:math' as math;

import 'body.dart' show Cabin, bodySpecs;
import 'design.dart';

/// One choice in a slot.
class VehicleOption {
  const VehicleOption(this.id, this.label, {this.note = ''});
  final String id, label;
  final String note;
}

/// One thing to choose.
class VehicleSlot {
  const VehicleSlot(
    this.id,
    this.label,
    this.options, {
    required this.area,
    this.when,
  });
  final String id, label;
  final List<VehicleOption> options;

  /// The category of the creator it is shown under.
  final String area;

  /// Whether it matters for a design (null: always).
  final bool Function(VehicleDesign d)? when;

  String get start => options.first.id;
  bool has(String id) => options.any((o) => o.id == id);

  VehicleOption? option(String id) {
    for (final o in options) {
      if (o.id == id) return o;
    }
    return null;
  }

  /// The choice [d] makes here (the [start] if none, or one that does not
  /// exist).
  String valueIn(VehicleDesign d) {
    final v = d.parts[id];
    return v != null && has(v) ? v : start;
  }

  VehicleDesign setIn(VehicleDesign d, String option) => d.withPart(id, option);
}

/// A colour the owner picks (opaque ARGB).
class VehicleChannel {
  const VehicleChannel(
    this.id,
    this.label,
    this.start, {
    required this.area,
    this.swatches = worldPalette,
    this.when,
  });
  final String id, label;
  final int start;
  final String area;
  final List<int> swatches;

  /// Whether it shows on a vehicle (null: always).
  final bool Function(VehicleDesign d)? when;

  int valueIn(VehicleDesign d) => 0xFF000000 | (d.colors[id] ?? start);
}

/// A named set of colours by channel id.
class VehicleColorway {
  const VehicleColorway(this.label, this.colors);
  final String label;
  final Map<String, int> colors;

  VehicleDesign applyTo(VehicleDesign d) =>
      d.copyWith(colors: {...d.colors, ...colors});

  bool isOn(VehicleDesign d) =>
      colors.entries.every((e) => d.colors[e.key] == e.value);
}

// ------------------------------------------------------------ palette

/// The world's colours (apps/character_creator/ROOM_STYLE.md, "World
/// colour philosophy"): Y2K brights, '90s holdovers, hardware beiges,
/// '80s leftovers, and the darks of tyres and trim.
const worldPalette = <int>[
  // Y2K brights.
  0xFFFF3EA5, 0xFFA8E61D, 0xFF19D3F0, 0xFFFF8A1F, 0xFF8A4BFF, 0xFFC8CDD6,
  // '90s holdovers.
  0xFF2AA39A, 0xFFF58BB4, 0xFFA9E6C9, 0xFFC7B3F0, 0xFFF2E26B, 0xFF3D7BD9,
  // Hardware beiges and off-whites.
  0xFFEFE6CF, 0xFFD8CDB4, 0xFFB9B2A6, 0xFFE9E6DD, 0xFFE6D9A8,
  // '80s leftovers.
  0xFF7A4E2D, 0xFFD4A21F, 0xFFB8532A, 0xFF7A1F33, 0xFF2E3A6E,
  // Darks.
  0xFF26262B, 0xFF1E1E24, 0xFF4A4D57, 0xFFD23A2E,
];

// ------------------------------------------------------------ slots

const chassisIds = ['kart', 'car', 'monster', 'boat'];
const bodyIds = [
  'kart',
  'sports',
  'pickup',
  'van',
  'bug',
  'speedboat',
  'cabin',
  'monster',
  'hover',
  'pod',
];

const _o = VehicleOption.new;
const _none = VehicleOption('none', 'None');

bool _wheeled(VehicleDesign d) => d.chassis != 'boat';

/// Whether the body has no glass of its own (a windscreen can be added).
bool openTop(VehicleDesign d) =>
    const {'kart', 'sports', 'speedboat', 'hover'}.contains(d.body);

/// A roof a rack can stand on (not a dome).
bool _hasFlatRoof(VehicleDesign d) => bodySpecs[d.body]?.cabin == Cabin.roof;

/// An antenna with the flag's colour on it (the flag itself is a black and
/// white check).
bool _colouredAntenna(VehicleDesign d) =>
    const {'pennant', 'ball'}.contains(d.part('antenna'));

final List<VehicleSlot> vehicleSlots = [
  VehicleSlot('chassis', 'Chassis', const [
    VehicleOption('kart', 'Kart frame', note: 'low, light, no suspension'),
    VehicleOption('car', 'Car', note: 'four wheels on springs'),
    VehicleOption('monster', 'Monster truck', note: 'lifted, huge tyres'),
    VehicleOption('boat', 'Boat hull', note: 'floats; prop at the back'),
  ], area: 'chassis'),
  VehicleSlot('body', 'Body', const [
    VehicleOption('kart', 'Kart shell'),
    VehicleOption('sports', 'Sports car'),
    VehicleOption('pickup', 'Pickup'),
    VehicleOption('van', 'Van'),
    VehicleOption('bug', 'Bug'),
    VehicleOption('speedboat', 'Speedboat'),
    VehicleOption('cabin', 'Cabin boat'),
    VehicleOption('monster', 'Monster shell'),
    VehicleOption('hover', 'Hover-kart', note: 'round, with a bumper ring'),
    VehicleOption('pod', 'Arcade pod', note: 'tall, enclosed'),
  ], area: 'body'),
  VehicleSlot(
    'rims',
    'Rims',
    const [
      VehicleOption('star', 'Star'),
      VehicleOption('dish', 'Dish'),
      VehicleOption('spoke5', 'Five spoke'),
      VehicleOption('wire', 'Wire'),
      VehicleOption('steelie', 'Steelie'),
      VehicleOption('turbine', 'Turbine'),
    ],
    area: 'chassis',
    when: _wheeled,
  ),
  VehicleSlot(
    'tread',
    'Tread',
    const [
      VehicleOption('street', 'Street'),
      VehicleOption('slick', 'Slick'),
      VehicleOption('block', 'Off-road blocks'),
      VehicleOption('paddle', 'Paddles'),
      // (The newer treads, the Car Creator's too: skid_kit's maps.)
      VehicleOption('keiVan', 'Kei van rib'),
      VehicleOption('touring', 'Touring'),
      VehicleOption('asymmetric', 'Asymmetric'),
      VehicleOption('directional', 'Directional'),
      VehicleOption('allTerrain', 'All-terrain'),
      VehicleOption('mudLug', 'Mud lug'),
    ],
    area: 'chassis',
    when: _wheeled,
  ),
  VehicleSlot('motor', 'Motor', const [
    _none,
    VehicleOption('outboard', 'Outboard'),
    VehicleOption('twin', 'Twin outboards'),
    VehicleOption('blower', 'Blower'),
    VehicleOption('rocket', 'Rocket'),
  ], area: 'chassis'),
  VehicleSlot('seats', 'Seats', const [
    VehicleOption('1', 'One'),
    VehicleOption('2', 'Two side by side'),
  ], area: 'cockpit'),
  VehicleSlot('seat', 'Seat style', const [
    VehicleOption('bucket', 'Bucket'),
    VehicleOption('bench', 'Bench'),
    VehicleOption('racing', 'Racing'),
  ], area: 'cockpit'),
  VehicleSlot('steer', 'Steering wheel', const [
    VehicleOption('round', 'Round'),
    VehicleOption('racing', 'Racing'),
    VehicleOption('helm', 'Ship\'s helm'),
  ], area: 'cockpit'),
  VehicleSlot(
    'screen',
    'Windscreen',
    const [_none, VehicleOption('low', 'Low'), VehicleOption('tall', 'Tall')],
    area: 'cockpit',
    when: openTop,
  ),
  VehicleSlot('bumperF', 'Front bumper', const [
    _none,
    VehicleOption('bar', 'Bar'),
    VehicleOption('bull', 'Bull bar'),
  ], area: 'front'),
  VehicleSlot('headlights', 'Headlights', const [
    VehicleOption('round', 'Round'),
    VehicleOption('square', 'Square'),
    VehicleOption('bar', 'Light bar'),
    _none,
  ], area: 'front'),
  VehicleSlot('spoiler', 'Spoiler', const [
    _none,
    VehicleOption('wing', 'Wing'),
    VehicleOption('ducktail', 'Ducktail'),
    VehicleOption('twin', 'Twin wing'),
  ], area: 'back'),
  VehicleSlot('exhaust', 'Exhaust', const [
    _none,
    VehicleOption('twin', 'Twin pipes'),
    VehicleOption('quad', 'Quad pipes'),
    VehicleOption('stacks', 'Stacks'),
  ], area: 'back'),
  VehicleSlot('bumperR', 'Rear bumper', const [
    _none,
    VehicleOption('bar', 'Bar'),
    VehicleOption('tow', 'Tow hitch'),
  ], area: 'back'),
  VehicleSlot('taillights', 'Taillights', const [
    VehicleOption('round', 'Round'),
    VehicleOption('strip', 'Strip'),
    _none,
  ], area: 'back'),
  VehicleSlot(
    'rack',
    'Roof rack',
    const [
      _none,
      VehicleOption('rails', 'Rails'),
      VehicleOption('basket', 'Basket'),
    ],
    area: 'top',
    when: _hasFlatRoof,
  ),
  VehicleSlot('antenna', 'Antenna', const [
    _none,
    VehicleOption('flag', 'Flag'),
    VehicleOption('pennant', 'Pennant'),
    VehicleOption('ball', 'Whip and ball'),
  ], area: 'top'),
  VehicleSlot('stripes', 'Stripes', const [
    _none,
    VehicleOption('racing', 'Racing stripes'),
    VehicleOption('side', 'Side band'),
    VehicleOption('flames', 'Flames'),
    VehicleOption('checker', 'Checker band'),
    VehicleOption('retro', 'Retro triple'),
    VehicleOption('twoTone', 'Two-tone'),
    VehicleOption('wood', 'Wood panel'),
  ], area: 'paint'),
  VehicleSlot('decal', 'Decal', const [
    _none,
    VehicleOption('number', 'Race number'),
    VehicleOption('star', 'Star'),
    VehicleOption('bolt', 'Lightning'),
    VehicleOption('heart', 'Heart'),
    VehicleOption('smile', 'Smiley'),
    VehicleOption('wing', 'Wings'),
  ], area: 'paint'),
  VehicleSlot(
    'number',
    'Number',
    [for (final n in raceNumbers) _o(n, n)],
    area: 'paint',
    when: (d) => d.part('decal') == 'number',
  ),
];

const raceNumbers = [
  '1', '2', '3', '5', '7', '8', '9', '11', '13', '21', '33', '42', '64',
  '77', '88', '99', //
];

final List<VehicleChannel> vehicleChannels = [
  const VehicleChannel('body', 'Body', 0xFFEFE6CF, area: 'paint'),
  const VehicleChannel('accent', 'Accent', 0xFFFF8A1F, area: 'paint'),
  const VehicleChannel('accent2', 'Second accent', 0xFF19D3F0, area: 'paint'),
  const VehicleChannel('trim', 'Trim', 0xFF4A4D57, area: 'paint'),
  const VehicleChannel('frame', 'Chassis', 0xFF26262B, area: 'chassis'),
  const VehicleChannel('rim', 'Rims', 0xFFC8CDD6, area: 'chassis'),
  const VehicleChannel('tyre', 'Tyres', 0xFF26262B, area: 'chassis'),
  const VehicleChannel('seat', 'Seats', 0xFFE6D9A8, area: 'cockpit'),
  const VehicleChannel(
    'flag',
    'Flag',
    0xFFFF3EA5,
    area: 'top',
    when: _colouredAntenna,
  ),
];

/// Ready-made colours from the world palette.
const vehicleColorways = <VehicleColorway>[
  VehicleColorway('Console Putty', {
    'body': 0xFFE9E6DD, 'accent': 0xFFFF8A1F, 'accent2': 0xFF3D7BD9, //
    'trim': 0xFFB9B2A6, 'seat': 0xFF4A4D57,
  }),
  VehicleColorway('Mall Teal', {
    'body': 0xFF2AA39A, 'accent': 0xFFF58BB4, 'accent2': 0xFFEFE6CF, //
    'trim': 0xFFEFE6CF, 'seat': 0xFFF58BB4,
  }),
  VehicleColorway('Lime Rush', {
    'body': 0xFFA8E61D, 'accent': 0xFF1E1E24, 'accent2': 0xFFFF3EA5, //
    'trim': 0xFF1E1E24, 'seat': 0xFF1E1E24,
  }),
  VehicleColorway('Hot Pink', {
    'body': 0xFFFF3EA5, 'accent': 0xFFF2E26B, 'accent2': 0xFF8A4BFF, //
    'trim': 0xFFC8CDD6, 'seat': 0xFFEFE6CF,
  }),
  VehicleColorway('Cyan Chrome', {
    'body': 0xFF19D3F0, 'accent': 0xFFC8CDD6, 'accent2': 0xFF2E3A6E, //
    'trim': 0xFFC8CDD6, 'seat': 0xFF2E3A6E,
  }),
  VehicleColorway('Station Wagon', {
    'body': 0xFFE6D9A8, 'accent': 0xFF7A4E2D, 'accent2': 0xFFB8532A, //
    'trim': 0xFFC8CDD6, 'seat': 0xFF7A1F33,
  }),
  VehicleColorway('Burgundy Rust', {
    'body': 0xFF7A1F33, 'accent': 0xFFD4A21F, 'accent2': 0xFFB8532A, //
    'trim': 0xFFD8CDB4, 'seat': 0xFFD8CDB4,
  }),
  VehicleColorway('Violet Night', {
    'body': 0xFF8A4BFF, 'accent': 0xFF19D3F0, 'accent2': 0xFFA8E61D, //
    'trim': 0xFF1E1E24, 'seat': 0xFF1E1E24,
  }),
  VehicleColorway('Pond Racer', {
    'body': 0xFFD23A2E, 'accent': 0xFFEFE6CF, 'accent2': 0xFF26262B, //
    'trim': 0xFFEFE6CF, 'seat': 0xFFEFE6CF,
  }),
  VehicleColorway('Navy Cream', {
    'body': 0xFF2E3A6E, 'accent': 0xFFEFE6CF, 'accent2': 0xFF3D7BD9, //
    'trim': 0xFFEFE6CF, 'seat': 0xFFEFE6CF,
  }),
];

/// The ready-made vehicles.
final List<VehicleDesign> vehiclePresets = [
  _p('Putty Racer', 'kart', 'kart', 0, {
    'stripes': 'racing', 'decal': 'number', 'number': '7', //
    'spoiler': 'wing', 'exhaust': 'twin', 'antenna': 'flag',
  }),
  _p('Mall Cruiser', 'car', 'sports', 1, {
    'stripes': 'side', 'decal': 'heart', 'screen': 'low', 'rims': 'dish', //
    'bumperF': 'bar', 'bumperR': 'bar',
  }),
  _p('Lime Mudder', 'monster', 'monster', 2, {
    'stripes': 'flames', 'tread': 'block', 'rims': 'steelie', //
    'bumperF': 'bull', 'rack': 'rails', 'headlights': 'bar',
  }),
  _p('Pond Runner', 'boat', 'speedboat', 8, {
    'stripes': 'side', 'motor': 'outboard', 'screen': 'low', //
    'headlights': 'none', 'taillights': 'none',
  }),
  _p('Harbour Taxi', 'boat', 'cabin', 9, {
    'stripes': 'side', 'motor': 'outboard', 'seats': '2', //
    'antenna': 'pennant', 'headlights': 'none',
  }),
  _p('Wood Wagon', 'car', 'van', 5, {
    'stripes': 'wood', 'rack': 'basket', 'seats': '2', 'seat': 'bench', //
    'rims': 'steelie', 'bumperR': 'tow',
  }),
  _p('Pink Bug', 'car', 'bug', 3, {
    'stripes': 'twoTone', 'decal': 'smile', 'rims': 'star', //
    'antenna': 'ball',
  }),
  _p('Boat Monster', 'monster', 'speedboat', 4, {
    'stripes': 'checker', 'motor': 'twin', 'tread': 'paddle', //
    'screen': 'tall', 'exhaust': 'stacks',
  }),
  _p('Hover Hopper', 'kart', 'hover', 0, {
    'stripes': 'retro', 'seat': 'bench', 'motor': 'rocket', //
    'headlights': 'round',
  }),
  _p('Arcade Pod', 'car', 'pod', 7, {
    'stripes': 'retro', 'decal': 'star', 'spoiler': 'twin', //
    'rims': 'turbine', 'steer': 'racing',
  }),
  _p('Rust Hauler', 'car', 'pickup', 6, {
    'stripes': 'twoTone', 'rims': 'steelie', 'bumperF': 'bull', //
    'exhaust': 'stacks', 'antenna': 'flag',
  }),
];

VehicleDesign _p(
  String name,
  String chassis,
  String body,
  int colorway,
  Map<String, String> parts,
) => vehicleColorways[colorway].applyTo(
  VehicleDesign(
    name: name,
    parts: {'chassis': chassis, 'body': body, ...parts},
  ),
);

/// The rules vehicle designs follow.
abstract final class VehicleKit {
  static List<VehicleSlot> get slots => vehicleSlots;
  static List<VehicleChannel> get channels => vehicleChannels;

  /// What a new one starts as.
  static VehicleDesign get start => repair(vehiclePresets.first);

  static VehicleSlot? slot(String id) {
    for (final s in vehicleSlots) {
      if (s.id == id) return s;
    }
    return null;
  }

  static VehicleChannel? channel(String id) {
    for (final c in vehicleChannels) {
      if (c.id == id) return c;
    }
    return null;
  }

  /// What is wrong with [d] in words (empty: it can be built).
  static List<String> validate(VehicleDesign d) {
    final out = <String>[];
    for (final e in d.parts.entries) {
      final s = slot(e.key);
      if (s == null) {
        out.add('A vehicle has no "${e.key}"');
      } else if (!s.has(e.value)) {
        out.add('Unknown ${s.label.toLowerCase()}: ${e.value}');
      }
    }
    for (final e in d.colors.entries) {
      if (channel(e.key) == null) {
        out.add('A vehicle has no colour "${e.key}"');
      } else if ((e.value >> 24) & 255 != 255) {
        out.add('The colour "${e.key}" must be solid');
      }
    }
    return out;
  }

  /// [d] made buildable and complete: every slot and colour filled in.
  static VehicleDesign repair(VehicleDesign d) => VehicleDesign(
    name: d.name.trim().isEmpty ? 'Vehicle' : d.name,
    parts: {for (final s in vehicleSlots) s.id: s.valueIn(d)},
    colors: {for (final c in vehicleChannels) c.id: c.valueIn(d)},
  );

  /// [d] with the choices and colours of [area] (null: everything) picked
  /// at random; the same for the same [seed].
  static VehicleDesign shuffle(VehicleDesign d, String? area, int seed) {
    final r = math.Random(seed);
    var out = repair(d);
    for (final s in vehicleSlots) {
      if (area != null && s.area != area) continue;
      out = s.setIn(out, s.options[r.nextInt(s.options.length)].id);
    }
    final colors = {...out.colors};
    if (area == null || area == 'paint') {
      colors.addAll(
        vehicleColorways[r.nextInt(vehicleColorways.length)].colors,
      );
    }
    for (final c in vehicleChannels) {
      if (area != null && c.area != area) continue;
      if (c.area == 'paint') continue;
      // (Tyres stay dark most of the time.)
      if (c.id == 'tyre' && r.nextInt(4) != 0) {
        colors[c.id] = 0xFF26262B;
        continue;
      }
      colors[c.id] = c.swatches[r.nextInt(c.swatches.length)];
    }
    return repair(out.copyWith(colors: colors));
  }
}
