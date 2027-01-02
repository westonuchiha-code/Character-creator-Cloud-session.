/// The monster journal: which kinds you have seen and which you have had.
/// Pure Dart.
library;

import 'monsters.dart';
import 'wild.dart';

class Journal {
  final seen = <String>{}, caught = <String>{};

  void saw(String kind) => seen.add(kind);
  void got(String kind) {
    seen.add(kind);
    caught.add(kind);
  }

  /// Every kind there is, in the journal's order: each with what it becomes
  /// right after it.
  static final all = _all();
  static List<String> _all() {
    final later = {for (final k in kinds.values) ...k.into};
    return {
      for (final k in kinds.keys)
        if (!later.contains(k)) ..._line(k),
    }.toList();
  }

  static List<String> _line(String k) => [
    k,
    for (final to in kinds[k]!.into) ..._line(to),
  ];

  static int numberOf(String kind) => all.indexOf(kind) + 1;

  /// As far as the last one seen.
  List<String> get pages =>
      all.sublist(0, all.lastIndexWhere(seen.contains) + 1);

  /// Where wild ones are met (none: not known).
  static List<String> homesOf(String kind) => [
    for (final a in areas.values)
      if ([...a.lives, ...a.atNight].any((l) => l.$1 == kind)) a.name,
  ];
}
