import 'dart:math';

import 'package:app_shell/app_shell.dart';
import 'package:flutter/foundation.dart';

import 'saves.dart' show savedThumbFile;

/// A new save id: letters and digits, one of a kind.
String newSaveId() =>
    DateTime.now().microsecondsSinceEpoch.toRadixString(36) +
    _rng.nextInt(1 << 30).toRadixString(36).padLeft(6, '0');

final _rng = Random();
final _idShape = RegExp(r'^[a-z0-9]{1,40}$');

/// Things of one kind saved on this device, newest first, with a picture
/// each. Every save has its own id (kept in the file beside the design):
/// saving with the id of one replaces just that one; anything else is
/// kept as a new save, whatever its name.
abstract class SavedLibrary<T extends Object> extends ChangeNotifier {
  SavedLibrary(this.storage);
  final AppStorage storage;

  /// The file the list is kept in, and the list's key in it.
  String get file;
  String get listKey;

  /// The pictures' kind letter (see [savedThumbFile]).
  String get thumbKind;

  /// A design back from its JSON (null: not one of ours).
  T? decode(Object? json);
  Map<String, Object?> encode(T d);
  String nameOf(T d);

  final List<T> items = [];
  bool loaded = false;
  final _ids = Expando<String>('save id');

  /// The id [d] (one of [items]) is saved under.
  String idOf(T d) => _ids[d] ??= newSaveId();

  /// [d]'s id if it is one of [items] (picked from the saves), else null.
  String? savedIdOf(T d) => items.any((x) => identical(x, d)) ? idOf(d) : null;

  int _indexOf(String id) => items.indexWhere((x) => idOf(x) == id);

  String _thumbFile(String id) => 'thumb_${thumbKind}_id_$id.png';

  Future<void> load() async {
    final j = await storage.readJson(file);
    items.clear();
    final fresh = <T>[];
    if (j is Map && j[listKey] is List) {
      for (final e in j[listKey] as List) {
        final d = decode(e);
        if (d == null) continue;
        final id = e is Map ? e['id'] : null;
        if (id is String && _idShape.hasMatch(id) && _indexOf(id) < 0) {
          _ids[d] = id;
        } else {
          fresh.add(d);
        }
        items.add(d);
      }
    }
    // (Saves from before ids: given theirs, kept, and the picture that
    // went by the name moved over to it.)
    for (final d in fresh) {
      final old = savedThumbFile(thumbKind, nameOf(d));
      final bytes = await storage.readBytes(old);
      if (bytes == null) continue;
      await storage.writeBytes(_thumbFile(idOf(d)), bytes);
      await storage.delete(old);
    }
    if (fresh.isNotEmpty) await _write();
    loaded = true;
    notifyListeners();
  }

  Future<void> _write() => storage.writeJson(file, {
    'version': 1,
    listKey: [
      for (final d in items) {...encode(d), 'id': idOf(d)},
    ],
  });

  /// Keeps [d] with its picture ([thumb]: a PNG) for the saves screen,
  /// under [id]: the save with that id (the one it was loaded from) is
  /// replaced; with no id, or one not saved yet, it is a new save.
  /// Returns the id it is saved under.
  Future<String> save(T d, {String? id, List<int>? thumb}) async {
    // (A copy of its own, so no two saves are ever one object.)
    final kept = decode(encode(d)) ?? d;
    final key = id != null && _idShape.hasMatch(id) ? id : newSaveId();
    final at = _indexOf(key);
    if (at >= 0) items.removeAt(at);
    _ids[kept] = key;
    items.insert(0, kept);
    notifyListeners();
    await _write();
    if (thumb != null) await storage.writeBytes(_thumbFile(key), thumb);
    return key;
  }

  /// The picture [d] (one of [items]) was saved with, if it has one.
  Future<Uint8List?> thumb(T d) => storage.readBytes(_thumbFile(idOf(d)));

  /// Whether a save other than [exceptId]'s is called [name] (any case).
  bool nameTaken(String name, {String? exceptId}) {
    final n = name.trim().toLowerCase();
    return items.any(
      (x) => idOf(x) != exceptId && nameOf(x).trim().toLowerCase() == n,
    );
  }

  bool has(String name) => items.any((x) => nameOf(x) == name);

  /// Deletes [d] (one of [items]) and its picture.
  Future<void> delete(T d) async {
    final id = idOf(d);
    items.removeWhere((x) => idOf(x) == id);
    notifyListeners();
    await _write();
    await storage.delete(_thumbFile(id));
  }
}
