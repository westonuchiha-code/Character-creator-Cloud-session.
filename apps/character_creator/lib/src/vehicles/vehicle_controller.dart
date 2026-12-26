import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:vehicle_kit/vehicle_kit.dart';

import '../saved_library.dart';

/// The vehicle being made, with undo and redo. Every change is checked
/// ([VehicleKit.validate]) and repaired; one that still cannot be built is
/// refused (the reason goes to [problem]).
class VehicleController extends ChangeNotifier with SaveSlots {
  VehicleController([VehicleDesign? start])
    : _design = VehicleKit.repair(start ?? VehicleKit.start);

  VehicleDesign _design;
  final _undo = <(VehicleDesign, SaveSlot)>[];
  final _redo = <(VehicleDesign, SaveSlot)>[];
  String? _group;
  DateTime _groupAt = DateTime(0);

  static const history = 100;

  String? problem;

  VehicleDesign get design => _design;

  /// An option being looked at, shown on the big model before it is
  /// chosen.
  VehicleDesign? preview;
  VehicleDesign get shown => preview ?? _design;

  void startPreview(VehicleDesign d) {
    if (identical(d, preview)) return;
    final r = VehicleKit.repair(d);
    if (preview != null && sameVehicle(preview!, r)) return;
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
  bool set(VehicleDesign next, {String? group}) {
    final d = VehicleKit.repair(next);
    final errors = VehicleKit.validate(d);
    if (errors.isNotEmpty) {
      problem = errors.first;
      notifyListeners();
      return false;
    }
    problem = null;
    if (sameVehicle(d, _design)) {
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
      _undo.add((_design, slot));
      if (_undo.length > history) _undo.removeAt(0);
    }
    _group = group;
    _groupAt = now;
    _redo.clear();
    _design = d;
    preview = null;
    notifyListeners();
    return true;
  }

  /// Starts again from [d] (a loaded vehicle): history is cleared.
  void load(VehicleDesign d) {
    _undo.clear();
    _redo.clear();
    _group = null;
    _design = VehicleKit.repair(d);
    preview = null;
    problem = null;
    notifyListeners();
  }

  void _step(
    List<(VehicleDesign, SaveSlot)> from,
    List<(VehicleDesign, SaveSlot)> to,
  ) {
    if (from.isEmpty) return;
    to.add((_design, slot));
    final (d, s) = from.removeLast();
    _design = d;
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

  /// Randomises [area] (a slot area, or null: everything).
  ///
  /// (A page with few choices often lands on the ones it has: tried again,
  /// so a shuffle is always seen.)
  void randomise(String? area) {
    var d = _design;
    for (var tries = 0; tries < 8 && sameVehicle(d, _design); tries++) {
      d = VehicleKit.shuffle(_design, area, ++_seed);
    }
    set(d);
  }
}

bool sameVehicle(VehicleDesign a, VehicleDesign b) =>
    identical(a, b) || jsonEncode(a.toJson()) == jsonEncode(b.toJson());

/// The vehicles saved on this device (the Asset Locker has them too):
/// newest first, each under its own id.
class VehicleLibrary extends SavedLibrary<VehicleDesign> {
  VehicleLibrary(super.storage);

  @override
  String get file => 'vehicles.json';
  @override
  String get listKey => 'vehicles';
  @override
  String get thumbKind => 'v';

  @override
  VehicleDesign? decode(Object? json) {
    try {
      return VehicleKit.repair(VehicleDesign.fromJson(json));
    } on FormatException {
      return null;
    }
  }

  @override
  Map<String, Object?> encode(VehicleDesign d) => d.toJson();
  @override
  String nameOf(VehicleDesign d) => d.name;
}

List<int> vehicleBytes(VehicleDesign d) =>
    utf8.encode(const JsonEncoder.withIndent(' ').convert(d.toJson()));

VehicleDesign vehicleFromBytes(List<int> bytes) =>
    VehicleKit.repair(VehicleDesign.fromJson(jsonDecode(utf8.decode(bytes))));

bool isVehicleBytes(List<int> bytes) {
  try {
    final j = jsonDecode(utf8.decode(bytes));
    return j is Map && j['kind'] == VehicleDesign.kind;
  } on FormatException {
    return false;
  }
}
