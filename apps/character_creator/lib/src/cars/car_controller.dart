import 'dart:convert';
import 'dart:math' as math;

import 'package:car_kit/car_kit.dart';
import 'package:flutter/foundation.dart';

import '../saved_library.dart';
import 'car_wishes.dart';

/// A step of undo or redo.
typedef _Step = (CarDesign, SaveSlot, CarWishes);

/// The car being made, with undo and redo. Every change is repaired
/// ([CarKit.repair]) and checked ([CarKit.validate]); one that still
/// cannot be built is refused (the reason goes to [problem]).
class CarController extends ChangeNotifier with SaveSlots {
  CarController([CarDesign? start])
    : _design = CarKit.repair(start ?? CarKit.start);

  CarDesign _design;

  /// Choices others pushed out, waiting to come back (car_wishes.dart).
  CarWishes get wishes => _wishes;
  CarWishes _wishes = noCarWishes;
  final _undo = <_Step>[];
  final _redo = <_Step>[];
  String? _group;
  DateTime _groupAt = DateTime(0);

  static const history = 100;

  String? problem;

  CarDesign get design => _design;

  /// An option being looked at, shown on the big model before it is
  /// chosen.
  CarDesign? preview;
  CarDesign get shown => preview ?? _design;

  void startPreview(CarDesign d) {
    if (identical(d, preview)) return;
    final (r, _) = carWithWishes(_design, d, _wishes);
    if (preview != null && preview == r) return;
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

  /// Changes the design to [next] (changes with the same [group] close
  /// together are one undo step). Returns whether it was taken.
  bool set(CarDesign next, {String? group}) {
    final (d, wishes) = carWithWishes(_design, next, _wishes);
    final errors = CarKit.validate(d);
    if (errors.isNotEmpty) {
      problem = errors.first;
      notifyListeners();
      return false;
    }
    problem = null;
    if (d == _design) {
      _wishes = wishes;
      preview = null;
      notifyListeners();
      return true;
    }
    final now = DateTime.now();
    final merge =
        group != null &&
        group == _group &&
        now.difference(_groupAt) < const Duration(milliseconds: 900);
    if (!merge) {
      _undo.add((_design, slot, _wishes));
      if (_undo.length > history) _undo.removeAt(0);
    }
    _group = group;
    _groupAt = now;
    _redo.clear();
    _design = d;
    _wishes = wishes;
    preview = null;
    notifyListeners();
    return true;
  }

  /// Starts again from [d] (a loaded car): history is cleared.
  void load(CarDesign d) {
    _undo.clear();
    _redo.clear();
    _group = null;
    _design = CarKit.repair(d);
    _wishes = noCarWishes;
    preview = null;
    problem = null;
    notifyListeners();
  }

  void _step(List<_Step> from, List<_Step> to) {
    if (from.isEmpty) return;
    to.add((_design, slot, _wishes));
    final (d, s, w) = from.removeLast();
    _design = d;
    _wishes = w;
    slot = s;
    _group = null;
    preview = null;
    notifyListeners();
  }

  void undo() => _step(_undo, _redo);
  void redo() => _step(_redo, _undo);

  void rename(String name) {
    final n = name.trim();
    if (n.isEmpty || n == _design.name) return;
    set(_design.copyWith(name: n), group: 'name');
  }

  int _seed = DateTime.now().microsecondsSinceEpoch & 0xFFFFF;

  /// Randomises the areas [areas] (car_kit's area ids, or
  /// [carDamageArea]: each part's damage; null: everything but the body,
  /// the drive side and the damage).
  ///
  /// (A page with few choices often lands on the ones it has: tried again,
  /// so a shuffle is always seen.)
  void randomise(List<String>? areas) {
    var d = _design;
    for (var tries = 0; tries < 8 && sameCar(d, _design); tries++) {
      if (areas == null) {
        d = CarKit.shuffle(d, null, ++_seed);
      } else {
        for (final a in areas) {
          if (a == carDamageArea) {
            final r = math.Random(++_seed);
            for (final p in damagePartsFor(d)) {
              d = damagePart(d, p.id, DamageStage.values[r.nextInt(4)]);
            }
          } else {
            d = CarKit.shuffle(d, a, ++_seed);
          }
        }
      }
    }
    // (A whole new car: nothing of the old one comes back.)
    if (areas == null) _wishes = noCarWishes;
    set(d);
  }
}

/// The Damage category's area for [CarController.randomise]: each part at
/// a stage of its own.
const carDamageArea = 'damage';

/// Why [o] cannot be chosen in [slot] on [d] as it is (null: it can): it
/// does not fit the body, does not go with the other choices, or (a
/// wheel) does not fit the arches with the rest of the wheels.
String? carOptionProblem(CarDesign d, CarSlot slot, CarOption o) {
  if (slot.valueIn(d) == o.id) return null;
  final body = CarKit.bodyOf(d);
  final fit = CarKit.fitProblem(o, body);
  if (fit != null) return fit;
  final combo = CarKit.comboProblem(d, o);
  if (combo != null) return combo;
  if (CarKit.wheelSlots.any((s) => s.id == slot.id)) {
    return CarKit.wheelProblem(d, slot.id, o.id);
  }
  return null;
}

/// The cars saved on this device (the Asset Locker has them too): newest
/// first, each under its own id.
class CarLibrary extends SavedLibrary<CarDesign> {
  CarLibrary(super.storage);

  @override
  String get file => 'cars.json';
  @override
  String get listKey => 'cars';
  @override
  String get thumbKind => 'k';

  @override
  CarDesign? decode(Object? json) {
    try {
      return CarKit.repair(CarDesign.fromJson(json));
    } on FormatException {
      return null;
    }
  }

  @override
  Map<String, Object?> encode(CarDesign d) => d.toJson();
  @override
  String nameOf(CarDesign d) => d.name;
}

/// The design without its name (two cars alike but for the name are the
/// same car).
bool sameCar(CarDesign a, CarDesign b) =>
    identical(a, b) || a.copyWith(name: '') == b.copyWith(name: '');

List<int> carBytes(CarDesign d) =>
    utf8.encode(const JsonEncoder.withIndent(' ').convert(d.toJson()));

CarDesign carFromBytes(List<int> bytes) =>
    CarKit.repair(CarDesign.fromJson(jsonDecode(utf8.decode(bytes))));

bool isCarBytes(List<int> bytes) {
  try {
    final j = jsonDecode(utf8.decode(bytes));
    return j is Map && j['kind'] == CarDesign.kind;
  } on FormatException {
    return false;
  }
}
