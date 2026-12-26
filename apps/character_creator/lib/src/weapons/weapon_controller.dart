import 'dart:convert';
import 'dart:math' as math;

import 'package:character_kit/facet.dart';
import 'package:flutter/foundation.dart';

import '../saved_library.dart';

/// The weapon a new one starts as (named for its type).
const startWeapon = WeaponDesign('shortSword', 'steel', 'Short sword');

/// Whether [name] is no real name for a [t]: empty, or the old default
/// "Blade" on something that is not a blade.
bool _isDefaultName(String name, WeaponType t) {
  final n = name.trim();
  return n.isEmpty || (n == 'Blade' && t.kind != WeaponKind.sword);
}

/// [d] made whole: a type the kit knows, one of its colourways, a name,
/// and only parts and options that fit it.
WeaponDesign repairWeapon(WeaponDesign d) {
  final t = weaponType(d.type);
  if (t == null) {
    return repairWeapon(WeaponDesign(weaponTypes.first.id, '', d.name));
  }
  return d
      .copyWith(
        colourway: t.colourway(d.colourway).id,
        name: _isDefaultName(d.name, t) ? t.label : d.name.trim(),
      )
      .normalized;
}

/// The weapon being made, with undo and redo.
class WeaponController extends ChangeNotifier with SaveSlots {
  WeaponController([WeaponDesign? start])
    : _design = repairWeapon(start ?? startWeapon);

  WeaponDesign _design;
  final _undo = <(WeaponDesign, SaveSlot)>[];
  final _redo = <(WeaponDesign, SaveSlot)>[];

  /// How many steps are kept.
  static const history = 100;

  WeaponDesign get design => _design;
  WeaponType get type => weaponType(_design.type)!;

  /// An option being looked at, shown on the big model until chosen.
  WeaponDesign? preview;

  /// What the preview shows: the [preview], or the design.
  WeaponDesign get shown => preview ?? _design;

  void startPreview(WeaponDesign d) {
    final r = repairWeapon(d);
    if (r == preview) return;
    preview = r;
    notifyListeners();
  }

  void endPreview() {
    if (preview == null) return;
    preview = null;
    notifyListeners();
  }

  bool get canUndo => _undo.isNotEmpty;
  bool get canRedo => _redo.isNotEmpty;

  /// Changes the design to [next] (made whole first).
  void set(WeaponDesign next) {
    // (Another type with the old type's own name: named for the new one.)
    final was = weaponType(_design.type);
    if (was != null && next.type != _design.type && next.name == was.label) {
      next = next.copyWith(name: '');
    }
    final d = repairWeapon(next);
    preview = null;
    if (d == _design) {
      notifyListeners();
      return;
    }
    _undo.add((_design, slot));
    if (_undo.length > history) _undo.removeAt(0);
    _redo.clear();
    _design = d;
    notifyListeners();
  }

  /// Starts again from [d] (a loaded weapon): history is cleared.
  void load(WeaponDesign d) {
    _undo.clear();
    _redo.clear();
    _design = repairWeapon(d);
    preview = null;
    notifyListeners();
  }

  void _step(
    List<(WeaponDesign, SaveSlot)> from,
    List<(WeaponDesign, SaveSlot)> to,
  ) {
    if (from.isEmpty) return;
    to.add((_design, slot));
    final (d, s) = from.removeLast();
    _design = d;
    slot = s;
    preview = null;
    notifyListeners();
  }

  void undo() => _step(_undo, _redo);
  void redo() => _step(_redo, _undo);

  void rename(String name) {
    final n = name.trim();
    if (n.isEmpty || n == _design.name) return;
    set(_design.copyWith(name: n));
  }

  final _random = math.Random();

  /// Picks a colourway at random ([all]: the type too).
  void randomise({bool all = false}) {
    final t = all ? weaponTypes[_random.nextInt(weaponTypes.length)] : type;
    final others = [
      for (final c in t.colourways)
        if (t.id != _design.type || c.id != _design.colourway) c,
    ];
    final c = others[_random.nextInt(others.length)];
    set(
      all
          ? _design.copyWith(
              type: t.id,
              colourway: c.id,
              parts: const {},
              options: const {},
            )
          : _design.copyWith(colourway: c.id),
    );
  }

  /// A random part in each slot (as each is made), and a few extras on a
  /// shield; the design and its colourway stay.
  void randomiseParts() {
    final was = _design;
    for (var tries = 0; tries < 8 && _design == was; tries++) {
      var d = _design.copyWith(parts: const {}, options: const {});
      for (final slot in weaponSlotsOf(type.kind)) {
        final parts = weaponPartsOf(slot);
        if (slot == WeaponSlot.extras) {
          for (final e in d.extras) {
            d = d.withPart(e);
          }
          for (final e in parts) {
            if (_random.nextDouble() < 0.3) d = d.withPart(e);
          }
        } else {
          d = d.withPart(parts[_random.nextInt(parts.length)]);
        }
      }
      set(d);
    }
  }

  /// Another part in [slot] (extras on a shield: some on, some off); the
  /// rest of the weapon stays.
  void randomiseSlot(WeaponSlot slot) {
    final parts = weaponPartsOf(slot);
    final was = _design;
    for (var tries = 0; tries < 8 && _design == was; tries++) {
      var d = _design;
      if (slot == WeaponSlot.extras) {
        for (final e in parts) {
          if (_random.nextDouble() < 0.4) d = d.withPart(e);
        }
      } else {
        d = d.withPart(parts[_random.nextInt(parts.length)]);
      }
      set(d);
    }
  }

  /// New values for the options of the part (or extras) in [slot] that
  /// [which] picks (its sizes, or its colours); the others stay.
  void randomiseOptions(WeaponSlot slot, bool Function(WeaponOption) which) {
    final was = _design;
    for (var tries = 0; tries < 8 && _design == was; tries++) {
      var d = _design;
      final parts = slot == WeaponSlot.extras ? d.extras : [?d.partAt(slot)];
      for (final p in parts) {
        for (final o in p.options) {
          if (!which(o)) continue;
          final double v;
          if (o.isChoice) {
            v = _random.nextInt(o.labels.length).toDouble();
          } else {
            final steps = o.steps < 1 ? 1 : o.steps;
            v = o.min + (o.max - o.min) * _random.nextInt(steps + 1) / steps;
          }
          d = d.withOption(slot, o, v);
        }
      }
      set(d);
    }
  }
}

/// The weapons saved on this device (the Asset Locker has them too, for
/// other apps): newest first, each under its own id (names can repeat).
class WeaponLibrary extends SavedLibrary<WeaponDesign> {
  WeaponLibrary(super.storage);

  @override
  String get file => 'weapons.json';
  @override
  String get listKey => 'weapons';
  @override
  String get thumbKind => 'w';

  @override
  WeaponDesign? decode(Object? json) {
    final d = WeaponDesign.fromJson(json);
    return d == null ? null : repairWeapon(d);
  }

  @override
  Map<String, Object?> encode(WeaponDesign d) => d.toJson();
  @override
  String nameOf(WeaponDesign d) => d.name;
}

/// A weapon as the Asset Locker keeps it: the design's JSON.
List<int> weaponBytes(WeaponDesign d) =>
    utf8.encode(const JsonEncoder.withIndent(' ').convert(d.toJson()));

/// Reads a weapon back from the Asset Locker's bytes (a
/// [FormatException] if it is something else).
WeaponDesign weaponFromBytes(List<int> bytes) {
  final d = WeaponDesign.fromJson(jsonDecode(utf8.decode(bytes)));
  if (d == null) throw const FormatException('Not a weapon');
  return repairWeapon(d);
}

/// Whether the Asset Locker's [bytes] are a weapon.
bool isWeaponBytes(List<int> bytes) {
  try {
    final j = jsonDecode(utf8.decode(bytes));
    return j is Map && j['kind'] == WeaponDesign.kind;
  } on FormatException {
    return false;
  }
}
