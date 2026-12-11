import 'dart:convert';

import 'package:character_kit/facet.dart';

import 'saved_library.dart';

/// The characters saved on this device (the Asset Locker has them too,
/// for other apps): newest first, each under its own id (names can repeat).
class CharacterLibrary extends SavedLibrary<CharacterDesign> {
  CharacterLibrary(super.storage);

  @override
  String get file => 'characters.json';
  @override
  String get listKey => 'characters';
  @override
  String get thumbKind => 'c';

  @override
  CharacterDesign? decode(Object? json) {
    try {
      return CharacterDesign.fromJson(json);
    } on FormatException {
      return null; // (Not one of ours: left out.)
    }
  }

  @override
  Map<String, Object?> encode(CharacterDesign d) => d.toJson();
  @override
  String nameOf(CharacterDesign d) => d.name;
}

/// A character as the Asset Locker keeps it: the design's JSON.
List<int> characterBytes(CharacterDesign d) =>
    utf8.encode(const JsonEncoder.withIndent(' ').convert(d.toJson()));

/// Reads a character back from the Asset Locker's bytes.
CharacterDesign characterFromBytes(List<int> bytes) =>
    CharacterDesign.fromJson(jsonDecode(utf8.decode(bytes)));
