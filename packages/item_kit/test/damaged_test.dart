// Damaged files: any value may be of the wrong kind or past counting. The
// file still reads (that value its usual one, or left out) and is made
// whole; a file of another kind is refused as such.
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:item_kit/item_kit.dart';

void main() {
  final whole = ItemKit.repair(
    const GameItemDesign(
      name: 'I',
      family: 'potion',
      sliders: {'size': 0.5},
      colors: {'liquid': 0xFF204080},
      text: 'Hi',
      pages: ['a'],
    ),
  );

  test('any wrong value in the file is read past', () {
    final j = jsonDecode(jsonEncode(whole.toJson())) as Map<String, Object?>;
    var n = 0;
    void read(String why) {
      n++;
      try {
        final d = ItemKit.repair(GameItemDesign.fromJson(j));
        expect(jsonEncode(ItemKit.repair(d).toJson()), jsonEncode(d.toJson()));
      } catch (e) {
        fail('$why: $e');
      }
    }

    void walk(Map<String, Object?> m, String path) {
      for (final k in m.keys.toList()) {
        if (path.isEmpty && k == 'kind') continue;
        final was = m[k];
        for (final v in <Object?>[
          'x',
          true,
          [1],
          {'a': 1},
          double.infinity,
          double.nan,
          -1e300,
          -7,
          null,
        ]) {
          // (A higher version is refused as a newer file.)
          if (k == 'version' && v == double.infinity) continue;
          m[k] = v;
          read('$path.$k as $v');
        }
        m[k] = was;
        if (was is Map<String, Object?>) walk(was, '$path.$k');
      }
    }

    walk(j, '');
    expect(n, greaterThan(50));
    expect(
      jsonEncode(GameItemDesign.fromJson(j).toJson()),
      jsonEncode(whole.toJson()),
    );
  });

  test('another kind of file is refused as such', () {
    for (final j in <Object?>[
      null,
      3,
      'x',
      const [],
      const {},
      const {'kind': 5},
    ]) {
      expect(() => GameItemDesign.fromJson(j), throwsFormatException);
    }
  });
}
