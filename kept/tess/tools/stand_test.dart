import 'dart:io';
import 'dart:ui' as ui;
import 'package:character_kit/facet.dart';
import 'package:engine3d/engine3d.dart';
import 'package:flutter/widgets.dart' hide Viewport;
import 'package:flutter_test/flutter_test.dart';
void main() {
  test('x', () {
    print(Directory('test').listSync().where((f)=>f.path.contains('sheet')).toList());
  });
}
