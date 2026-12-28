import 'dart:io';

import 'package:test/test.dart';

import '../tool/guide.dart';

void main() {
  test('the guide is up to date (dart run tool/guide.dart)', () {
    expect(File('GUIDE.md').readAsStringSync(), guide());
  });
}
