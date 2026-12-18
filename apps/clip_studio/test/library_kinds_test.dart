// The app's cast picker lists other creators' presets and exports by
// what they are (a car export, a monster preset), reads a .glb's kind
// from its own file, and leaves rooms out (they are sets, not cast).
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:car_kit/car_kit.dart';
import 'package:clip_studio/src/locker.dart';
import 'package:clip_studio/src/ui/library.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monster_kit/monster_kit.dart';
import 'package:path/path.dart' as p;

void main() {
  test('cast picker lists exports and presets by kind', () {
    final dir = Directory.systemTemp.createTempSync('lib_kinds');
    addTearDown(() => dir.deleteSync(recursive: true));
    final models = Directory(p.join(dir.path, 'Models'))..createSync();
    final presets = Directory(p.join(dir.path, 'Presets'))..createSync();
    void item(
      Directory d,
      String id,
      String ext,
      List<int> bytes, [
      Map<String, Object?>? extra,
    ]) {
      File(p.join(d.path, '$id.$ext')).writeAsBytesSync(bytes);
      File(p.join(d.path, '$id.info.json')).writeAsStringSync(
        jsonEncode({'id': id, 'name': id, 'extension': ext, 'extra': ?extra}),
      );
    }

    final car = plainCars.firstWhere((c) => c.body.id == 'hotHatch');
    final carGlb = exportCarGlb(car);
    item(models, 'hatch', 'glb', carGlb);
    // A room export: only its kind matters here.
    final room = utf8.encode(
      jsonEncode({
        'asset': {'version': '2.0'},
        'extras': {'kind': 'room'},
      }),
    );
    final pad = (4 - room.length % 4) % 4;
    final json = [...room, ...List.filled(pad, 0x20)];
    final b = BytesBuilder()
      ..add(ascii.encode('glTF'))
      ..add(_u32(2))
      ..add(_u32(20 + json.length))
      ..add(_u32(json.length))
      ..add(ascii.encode('JSON'))
      ..add(json);
    item(models, 'den', 'glb', b.toBytes());
    item(
      presets,
      'spider',
      'json',
      utf8.encode(jsonEncode(spiderType.start.toJson())),
      {'kind': 'monster'},
    );
    item(presets, 'flat', 'json', utf8.encode('{}'), {'kind': 'room'});

    expect(glbKindAt(p.join(models.path, 'hatch.glb')), 'car');
    expect(glbKindAt(p.join(models.path, 'den.glb')), 'room');

    final people = Library(locker: dir.path).people();
    final byName = {for (final c in people) c.name: c};
    expect(byName['hatch']?.what, 'Car (Model)');
    expect(byName['hatch']?.entry['glb'], 'hatch');
    expect(byName['spider']?.what, 'Monster (Preset)');
    expect(byName.containsKey('den'), isFalse);
    expect(byName.containsKey('flat'), isFalse);
    expect(moveName('own:drinkPotion'), 'drinkPotion');
  });
}

List<int> _u32(int v) => [v & 255, v >> 8 & 255, v >> 16 & 255, v >> 24];
