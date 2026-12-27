import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:item_kit/item_kit.dart';

import '../saved_library.dart';

/// The item being made, with undo and redo. Every change is checked
/// ([ItemKit.validate]) and repaired; one that still cannot be built is
/// refused (the reason goes to [problem]).
class ItemController extends ChangeNotifier with SaveSlots {
  ItemController([GameItemDesign? start])
    : _design = ItemKit.repair(start ?? ItemKit.start);

  GameItemDesign _design;
  final _undo = <(GameItemDesign, SaveSlot)>[];
  final _redo = <(GameItemDesign, SaveSlot)>[];
  String? _group;
  DateTime _groupAt = DateTime(0);

  static const history = 100;

  String? problem;

  GameItemDesign get design => _design;

  /// An option being looked at, shown on the big model before it is
  /// chosen.
  GameItemDesign? preview;
  GameItemDesign get shown => preview ?? _design;

  void startPreview(GameItemDesign d) {
    if (identical(d, preview)) return;
    final r = ItemKit.repair(d);
    if (preview != null && sameItem(preview!, r)) return;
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
  bool set(GameItemDesign next, {String? group}) {
    final d = ItemKit.repair(next);
    final errors = ItemKit.validate(d);
    if (errors.isNotEmpty) {
      problem = errors.first;
      notifyListeners();
      return false;
    }
    problem = null;
    if (sameItem(d, _design)) {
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

  /// Starts again from [d] (a loaded item): history is cleared.
  void load(GameItemDesign d) {
    _undo.clear();
    _redo.clear();
    _group = null;
    _design = ItemKit.repair(d);
    preview = null;
    problem = null;
    notifyListeners();
  }

  void _step(
    List<(GameItemDesign, SaveSlot)> from,
    List<(GameItemDesign, SaveSlot)> to,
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
    for (var tries = 0; tries < 8 && sameItem(d, _design); tries++) {
      d = ItemKit.shuffle(_design, area, ++_seed);
    }
    set(d);
  }
}

bool sameItem(GameItemDesign a, GameItemDesign b) =>
    identical(a, b) || jsonEncode(a.toJson()) == jsonEncode(b.toJson());

/// The items saved on this device (the Asset Locker has them too):
/// newest first, each under its own id.
class ItemLibrary extends SavedLibrary<GameItemDesign> {
  ItemLibrary(super.storage);

  @override
  String get file => 'items.json';
  @override
  String get listKey => 'items';
  @override
  String get thumbKind => 'i';

  @override
  GameItemDesign? decode(Object? json) {
    try {
      return ItemKit.repair(GameItemDesign.fromJson(json));
    } on FormatException {
      return null;
    }
  }

  @override
  Map<String, Object?> encode(GameItemDesign d) => d.toJson();
  @override
  String nameOf(GameItemDesign d) => d.name;
}

List<int> itemBytes(GameItemDesign d) =>
    utf8.encode(const JsonEncoder.withIndent(' ').convert(d.toJson()));

GameItemDesign itemFromBytes(List<int> bytes) =>
    ItemKit.repair(GameItemDesign.fromJson(jsonDecode(utf8.decode(bytes))));

bool isItemBytes(List<int> bytes) {
  try {
    final j = jsonDecode(utf8.decode(bytes));
    return j is Map && j['kind'] == GameItemDesign.kind;
  } on FormatException {
    return false;
  }
}
