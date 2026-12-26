import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:monster_kit/monster_kit.dart';

import '../saved_library.dart';

/// The monster being made, with undo and redo. Every change is repaired
/// ([MonsterKit.repair]) and checked ([MonsterKit.validate]); one that
/// still cannot be built is refused (the reason goes to [problem]).
class MonsterController extends ChangeNotifier with SaveSlots {
  MonsterController([MonsterDesign? start])
    : _design = MonsterKit.repair(start ?? spiderType.start);

  MonsterDesign _design;
  final _undo = <(MonsterDesign, SaveSlot)>[];
  final _redo = <(MonsterDesign, SaveSlot)>[];
  String? _group;
  DateTime _groupAt = DateTime(0);

  static const history = 100;

  String? problem;

  MonsterDesign get design => _design;
  MonsterType get type => MonsterKit.of(_design.type) ?? spiderType;

  /// An option being looked at, shown on the big model before it is
  /// chosen.
  MonsterDesign? preview;
  MonsterDesign get shown => preview ?? _design;

  void startPreview(MonsterDesign d) {
    if (identical(d, preview)) return;
    final r = MonsterKit.repair(d);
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
  bool set(MonsterDesign next, {String? group}) {
    final d = MonsterKit.repair(next);
    final errors = MonsterKit.validate(d);
    if (errors.isNotEmpty) {
      problem = errors.first;
      notifyListeners();
      return false;
    }
    problem = null;
    if (d == _design) {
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

  /// Starts again from [d] (a loaded monster): history is cleared.
  void load(MonsterDesign d) {
    _undo.clear();
    _redo.clear();
    _group = null;
    _design = MonsterKit.repair(d);
    preview = null;
    problem = null;
    notifyListeners();
  }

  void _step(
    List<(MonsterDesign, SaveSlot)> from,
    List<(MonsterDesign, SaveSlot)> to,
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

  /// Randomises the areas [areas] (monster_kit's area ids; null:
  /// everything).
  ///
  /// (A page with few choices often lands on the ones it has: tried again,
  /// so a shuffle is always seen.)
  void randomise(List<String>? areas) {
    var d = _design;
    for (var tries = 0; tries < 8 && sameMonster(d, _design); tries++) {
      if (areas == null) {
        d = MonsterKit.shuffle(d, null, ++_seed);
      } else {
        for (final a in areas) {
          d = MonsterKit.shuffle(d, a, ++_seed);
        }
      }
    }
    set(d);
  }
}

/// The monsters saved on this device (the Asset Locker has them too):
/// newest first, each under its own id.
class MonsterLibrary extends SavedLibrary<MonsterDesign> {
  MonsterLibrary(super.storage);

  @override
  String get file => 'monsters.json';
  @override
  String get listKey => 'monsters';
  @override
  String get thumbKind => 'n';

  @override
  MonsterDesign? decode(Object? json) {
    final d = MonsterDesign.fromJson(json);
    return d == null ? null : MonsterKit.repair(d);
  }

  @override
  Map<String, Object?> encode(MonsterDesign d) => d.toJson();
  @override
  String nameOf(MonsterDesign d) => d.name;
}

/// The design without its name (two monsters alike but for the name are
/// the same monster).
bool sameMonster(MonsterDesign a, MonsterDesign b) =>
    identical(a, b) ||
    MonsterKit.repair(a.copyWith(name: '')) ==
        MonsterKit.repair(b.copyWith(name: ''));

List<int> monsterBytes(MonsterDesign d) =>
    utf8.encode(const JsonEncoder.withIndent(' ').convert(d.toJson()));

/// The monster in a saved file (null: not a monster).
MonsterDesign? monsterFromBytes(List<int> bytes) {
  try {
    final d = MonsterDesign.fromJson(jsonDecode(utf8.decode(bytes)));
    return d == null ? null : MonsterKit.repair(d);
  } on FormatException {
    return null;
  }
}
