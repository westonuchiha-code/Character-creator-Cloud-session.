part of 'weapons.dart';

// A weapon's colour zones: each part is drawn in some of its colourway's
// five colours (a blade's edge and core, a guard's metal and jewel...),
// and each of those, part by part, can be given a material and a colour
// of its own. They are kept in [WeaponDesign.options] beside the parts'
// own options ([WeaponZone.materialKey], [WeaponZone.colourKey]); a
// design without them looks as it always did.

/// The colourway's colours a part can be drawn in (its page slot is the
/// index).
enum WeaponChannel { main, second, metal, wrap, gem }

/// The page slots a weapon's own colours are drawn in, and how many
/// different ones the page has room for: more than any weapon has zones
/// drawn (weapon_zones_test.dart), so none is ever lost.
const _customBase = 32, _customCount = 22;

/// How many a design can have at all: a gun has more zones than the page
/// has room for, so its pieces' pictures carry them ([_GunSheet.swatch]).
const _customMost = 48;

/// The key of a part in the builder's zones: a slot's name, an extra's
/// "extras:id".
String _partKey(WeaponSlot slot, String? extra) =>
    slot == WeaponSlot.extras ? 'extras:${extra ?? ''}' : slot.name;

/// One zone: the part at [slot] ([extra]: which extra, on a shield) where
/// it is drawn in [channel].
class WeaponZone {
  const WeaponZone(this.slot, this.channel, {this.extra});
  final WeaponSlot slot;
  final WeaponChannel channel;
  final String? extra;

  String get _prefix =>
      slot == WeaponSlot.extras ? 'extras.$extra:' : '${slot.name}.';

  /// Where its material ([weaponZoneMaterial]'s index) is kept in
  /// [WeaponDesign.options].
  String get materialKey => '${_prefix}zone.${channel.name}';

  /// Where its own colour (ARGB) is kept in [WeaponDesign.options].
  String get colourKey => '${_prefix}colour.${channel.name}';

  @override
  bool operator ==(Object other) =>
      other is WeaponZone &&
      other.slot == slot &&
      other.channel == channel &&
      other.extra == extra;

  @override
  int get hashCode => Object.hash(slot, channel, extra);

  @override
  String toString() => '$_prefix${channel.name}';
}

/// A zone's material choices (as made, a colour of the colourway, a
/// material, a see-through one): its [WeaponOption.labels] and
/// [WeaponOption.swatch].
const weaponZoneMaterial = WeaponOption.material('zone', 'Material');

final _zoneKey = RegExp(
  r'^(\w+)\.(?:(\w+):)?(zone|colour)\.(main|second|metal|wrap|gem)$',
);

/// [key]'s zone and whether it is the colour (null: not a zone's key).
(WeaponZone, bool)? _zoneOf(String key) {
  final m = _zoneKey.firstMatch(key);
  if (m == null) return null;
  final slot = WeaponSlot.values.where((s) => s.name == m[1]).firstOrNull;
  if (slot == null || (slot == WeaponSlot.extras) != (m[2] != null)) {
    return null;
  }
  return (
    WeaponZone(slot, WeaponChannel.values.byName(m[4]!), extra: m[2]),
    m[3] == 'colour',
  );
}

/// A zone's value as [WeaponDesign.normalized] keeps it (null: dropped:
/// not a zone of [d], or as made).
double? _zoneValue(WeaponDesign d, WeaponKind kind, String key, double v) {
  final z = _zoneOf(key);
  if (z == null || !v.isFinite) return null;
  final (zone, colour) = z;
  if (zone.slot.kind != kind) return null;
  if (zone.slot == WeaponSlot.extras &&
      !d.extras.any((e) => e.id == zone.extra)) {
    return null;
  }
  if (colour) {
    final c = v.round();
    if (c == 0) return null;
    return (0xFF000000 | (c & 0xFFFFFF)).toDouble();
  }
  final i = weaponZoneMaterial.clamp(v);
  return i == 0 ? null : i;
}

/// The zones' materials and colours of a design, as its builder uses
/// them.
extension WeaponZones on WeaponDesign {
  /// [z]'s material ([weaponZoneMaterial]'s index; 0: as made).
  int zoneMaterial(WeaponZone z) => (options[z.materialKey] ?? 0).round();

  /// [z]'s own colour (null: its material's).
  int? zoneColour(WeaponZone z) {
    final v = options[z.colourKey];
    return v == null ? null : 0xFF000000 | (v.round() & 0xFFFFFF);
  }

  /// With [z] made of material [index] (its own colour dropped).
  WeaponDesign withZoneMaterial(WeaponZone z, int index) => copyWith(
    options: {
      for (final e in options.entries)
        if (e.key != z.colourKey) e.key: e.value,
      z.materialKey: index.toDouble(),
    },
  ).normalized;

  /// With [z] in colour [argb] (null: its material's again).
  WeaponDesign withZoneColour(WeaponZone z, int? argb) => copyWith(
    options: {
      for (final e in options.entries)
        if (e.key != z.colourKey && (argb == null || e.key != z.materialKey))
          e.key: e.value,
      if (argb != null) z.colourKey: (0xFF000000 | argb).toDouble(),
    },
  ).normalized;
}

/// The material options of [p] and the colour of the colourway each
/// changes: its own ("material", an extra's) and any other (a boss's
/// tip, a blade's teeth).
List<(WeaponChannel, WeaponOption)> weaponMaterialOptions(WeaponPart p) {
  WeaponChannel? ch(int slot) => slot >= 0 && slot < WeaponChannel.values.length
      ? WeaponChannel.values[slot]
      : null;
  final make = p._make;
  final int? own = switch (p.slot) {
    WeaponSlot.blade || WeaponSlot.shape => _main,
    WeaponSlot.grip => _wrap,
    WeaponSlot.pommel => _metal,
    WeaponSlot.guard => make is _GuardDef ? make.slot : _metal,
    WeaponSlot.rim => make is _RimDef ? make.slot : _metal,
    WeaponSlot.boss => make is _BossDef ? make.slot : _metal,
    WeaponSlot.extras => make is _ExtraDef ? make.slot : _metal,
    WeaponSlot.face => null,
    WeaponSlot.body ||
    WeaponSlot.cart ||
    WeaponSlot.tip ||
    WeaponSlot.buttons ||
    WeaponSlot.port ||
    WeaponSlot.screen ||
    WeaponSlot.trim => _vapeOwn(p),
    WeaponSlot.bristles ||
    WeaponSlot.paint ||
    WeaponSlot.ferrule ||
    WeaponSlot.handle ||
    WeaponSlot.handleEnd ||
    WeaponSlot.brushFace ||
    WeaponSlot.charm => _brushOwn(p),
    WeaponSlot.stickHandle ||
    WeaponSlot.shaft ||
    WeaponSlot.stickTip ||
    WeaponSlot.stickCharm => _stickOwn(p),
    WeaponSlot.gunBody ||
    WeaponSlot.barrel ||
    WeaponSlot.gunGrip ||
    WeaponSlot.magazine ||
    WeaponSlot.stock ||
    WeaponSlot.sights ||
    WeaponSlot.gunExtra => _gunOwn(p),
  };
  final ownId = make is _ExtraDef ? make.material : 'material';
  final out = <(WeaponChannel, WeaponOption)>[];
  for (final o in p.options) {
    if (!o.material) continue;
    final c = o.id == ownId
        ? (own == null ? null : ch(own))
        : (o.id == 'tip' || o.id == 'toothMaterial')
        ? WeaponChannel.gem
        : null;
    if (c != null) out.add((c, o));
  }
  return out;
}

/// What a design's zones do to its build: the slots each part's channels
/// are drawn in instead, the weapon's own colours (from
/// [_customBase]) and each part's colours (for its painted face).
class _ZoneBuild {
  final remap = <String, Map<int, int>>{};
  final custom = <int>[];
  final colours = <String, Map<int, int>>{};
}

_ZoneBuild _zoneBuild(WeaponDesign d, WeaponColors c) {
  final out = _ZoneBuild();
  final room = weaponType(d.type)?.kind == WeaponKind.gun
      ? _customMost
      : _customCount;
  final colours = <(WeaponZone, int)>[];
  final materials = <(WeaponZone, int)>[];
  for (final e in d.options.entries) {
    final z = _zoneOf(e.key);
    if (z == null) continue;
    final (zone, colour) = z;
    if (colour) {
      colours.add((zone, 0xFF000000 | (e.value.round() & 0xFFFFFF)));
    } else {
      materials.add((zone, e.value.round()));
    }
  }
  void put(WeaponZone z, int slot, int colour) {
    final k = _partKey(z.slot, z.extra);
    out.remap.putIfAbsent(k, () => {})[z.channel.index] = slot;
    out.colours.putIfAbsent(k, () => {})[z.channel.index] = colour;
  }

  for (final (z, i) in materials) {
    if (d.options.containsKey(z.colourKey)) continue;
    final slot = weaponZoneMaterial.slotOf(i);
    if (slot != null) put(z, slot, _slotColor(c, slot));
  }
  // (In a steady order: the same colours, the same slots.)
  colours.sort((a, b) => a.$1.toString().compareTo(b.$1.toString()));
  // (Colours kept for zones the parts worn now are not drawn in take no
  // room from those that show.)
  if ({for (final (_, colour) in colours) colour}.length > room) {
    final drawn = weaponZones(d).toSet();
    colours.removeWhere((z) => !drawn.contains(z.$1));
  }
  for (final (z, colour) in colours) {
    var at = out.custom.indexOf(colour);
    if (at < 0) {
      if (out.custom.length >= room) continue;
      out.custom.add(colour);
      at = out.custom.length - 1;
    }
    put(z, _customBase + at, colour);
  }
  return out;
}

/// [c] with [over]'s colours (by channel) and [custom] ones.
WeaponColors _withColours(
  WeaponColors c,
  Map<int, int>? over,
  List<int> custom,
) => WeaponColors(
  c.id,
  c.label,
  main: over?[_main] ?? c.main,
  second: over?[_second] ?? c.second,
  metal: over?[_metal] ?? c.metal,
  wrap: over?[_wrap] ?? c.wrap,
  gem: over?[_gem] ?? c.gem,
  custom: custom,
);

/// The channels [paint] uses.
Set<int> _paintChannels(_Paint paint) {
  const probe = WeaponColors(
    'probe',
    '',
    main: 0xFF100000,
    second: 0xFF200000,
    metal: 0xFF300000,
    wrap: 0xFF400000,
    gem: 0xFF500000,
  );
  const all = [0xFF100000, 0xFF200000, 0xFF300000, 0xFF400000, 0xFF500000];
  final out = <int>{};
  for (var y = 0; y < 32; y++) {
    for (var x = 0; x < 32; x++) {
      final v =
          0xFF000000 | paint((x + 0.5) / 16 - 1, 1 - (y + 0.5) / 16, probe);
      final i = all.indexOf(v);
      if (i >= 0) out.add(i);
    }
  }
  return out;
}

final _zonesCache = <String, List<WeaponZone>>{};

/// Every zone of [d]'s parts, part by part in their order: each colour of
/// the colourway the part is drawn in (on its painted face too).
List<WeaponZone> weaponZones(WeaponDesign d) {
  final t = weaponType(d.type);
  if (t == null) return const [];
  final n = d.normalized;
  final key = [
    n.type,
    for (final e
        in (n.parts.entries.toList()..sort((a, b) => a.key.compareTo(b.key))))
      '${e.key}=${e.value}',
    for (final e
        in (n.options.entries.toList()..sort((a, b) => a.key.compareTo(b.key))))
      if (_zoneOf(e.key) == null) '${e.key}=${e.value}',
  ].join('|');
  final hit = _zonesCache[key];
  if (hit != null) return hit;
  // (Built without its zones' own colours: they change no zone.)
  final bare = WeaponDesign(n.type, n.colourway, n.name, n.parts, {
    for (final e in n.options.entries)
      if (_zoneOf(e.key) == null) e.key: e.value,
  });
  final b = _Builder()
    ..design = bare
    ..used = {};
  final colors = t.colourway(n.colourway);
  final (paint, _, _) = _buildKind(t.kind, b, bare, colors);
  final used = b.used!;
  if (paint != null) {
    used.putIfAbsent(_paintKey(t.kind), () => {}).addAll(_paintChannels(paint));
  }
  final out = <WeaponZone>[];
  for (final slot in weaponSlotsOf(t.kind)) {
    for (final extra
        in slot == WeaponSlot.extras
            ? [for (final e in n.extras) e.id]
            : const <String?>[null]) {
      final part = extra == null
          ? n.partAt(slot)
          : n.extras.firstWhere((e) => e.id == extra);
      final chans = {
        ...?used[_partKey(slot, extra)],
        // (What its materials change is a zone of it, drawn or not.)
        if (part != null)
          for (final (c, _) in weaponMaterialOptions(part)) c.index,
      }.toList()..sort();
      for (final c in chans) {
        out.add(WeaponZone(slot, WeaponChannel.values[c], extra: extra));
      }
    }
  }
  if (_zonesCache.length > 200) _zonesCache.clear();
  return _zonesCache[key] = List.unmodifiable(out);
}
