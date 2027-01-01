import 'package:flutter_test/flutter_test.dart';
import '../../test/character_rows.dart';
void main() => test('x', () { for (final (n, d) in walkedCharacters) { print('$n top=${d.top} bottom=${d.bottom} shoes=${d.shoes} socks=${d.socks} hair=${d.hair} hat=${d.accessories}'); } });
