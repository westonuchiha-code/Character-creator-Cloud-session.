// The fight openings: the exported file holds everything a game needs,
// every opening hides the swap, ends empty and is not another backwards.
// OUT=dir writes the files there to look at.
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:test/test.dart';
import 'package:vfx_kit/vfx_kit.dart';

int _alphaAt(Uint32List f, int i) => f[i] >>> 24;

void main() {
  test('at least twelve, for every kind of foe, time and place', () {
    expect(fightOpenings.length, greaterThanOrEqualTo(12));
    expect(
      {for (final o in fightOpenings) o.name}.length,
      fightOpenings.length,
    );
    for (final foe in ['wild', 'warden', 'rival', 'gym_leader', 'rare']) {
      expect(fightOpenings.where((o) => o.foes.contains(foe)), isNotEmpty);
    }
    for (final time in ['day', 'night']) {
      expect(
        fightOpenings.where(
          (o) => o.foes.contains('wild') && o.times.contains(time),
        ),
        isNotEmpty,
      );
    }
    for (final place in ['grass', 'cave', 'water', 'town']) {
      expect(fightOpenings.where((o) => o.places.contains(place)), isNotEmpty);
    }
    for (final name in fightOpeningDefaults.values) {
      expect(fightOpenings.where((o) => o.name == name), hasLength(1));
    }
  });

  test('about a second each', () {
    for (final o in fightOpenings) {
      expect(o.seconds, inInclusiveRange(0.9, 1.4), reason: o.name);
      expect(o.swapAt, inInclusiveRange(0.4, o.seconds - 0.4), reason: o.name);
    }
  });

  for (final o in fightOpenings) {
    test('${o.name}: starts clear, hides the swap, ends empty', () {
      final frames = [for (var k = 0; k < o.frames; k++) o.frame(k)];
      final size = frames.first.length;
      int covered(Uint32List f) =>
          [for (var i = 0; i < size; i++) _alphaAt(f, i)]
              .where((a) => a == 255)
              .length;
      expect(covered(frames.first), lessThan(size * 0.25));
      expect(covered(frames[o.swapFrame - 1]), size);
      expect(covered(frames[o.swapFrame]), size);
      expect(frames.last.every((c) => c == 0), isTrue);
      // It builds up and goes: some of the picture shows on both sides.
      expect(covered(frames[o.swapFrame ~/ 2]), inExclusiveRange(0, size));
      final late = (o.swapFrame + o.frames) ~/ 2;
      expect(covered(frames[late]), inExclusiveRange(0, size));
      // The way out is not the way in backwards: where it is covered
      // differs, frame for frame.
      var differs = 0;
      for (var j = 2; o.swapFrame - j >= 0 && o.swapFrame + j < o.frames; j++) {
        final a = frames[o.swapFrame - j], b = frames[o.swapFrame + j];
        for (var i = 0; i < size; i++) {
          if ((_alphaAt(a, i) == 0) != (_alphaAt(b, i) == 0)) differs++;
        }
      }
      expect(differs, greaterThan(size), reason: 'the way out is its own');
      // Tracks stay inside its seconds.
      for (final track in [o.shake, o.zoom, o.flash, o.tint]) {
        for (final (t, _) in track) {
          expect(t, inInclusiveRange(0, o.seconds + 0.5));
        }
      }
    });
  }

  test('the file holds everything', () {
    final files = fightOpeningFiles(only: {'blinds'});
    final json = jsonDecode(
      utf8.decode(files[fightOpeningsFile]!),
    ) as Map<String, dynamic>;
    expect(json['format'], 'fight-openings/1');
    expect(json['how'], isNotEmpty);
    expect(
      (json['defaults'] as Map).keys,
      containsAll(['wild_day', 'wild_night', 'warden', 'rival']),
    );
    final rows = (json['openings'] as List).cast<Map<String, dynamic>>();
    expect(rows.length, fightOpenings.length);
    for (final (i, row) in rows.indexed) {
      final o = fightOpenings[i];
      expect(row['name'], o.name);
      expect(row['says'], isNotEmpty);
      expect(row['seconds'], closeTo(o.seconds, 1e-3));
      expect(row['swapAt'], closeTo(o.swapAt, 1e-3));
      expect(row['suits']['foes'], o.foes);
      expect(row['suits']['times'], o.times);
      expect(row['suits']['places'], o.places);
      final sheet = row['sheet'] as Map<String, dynamic>;
      expect(sheet['image'], '${o.name}.png');
      expect(sheet['frameWidth'], fightOpeningWidth);
      expect(sheet['frameHeight'], fightOpeningHeight);
      expect(sheet['frameCount'], o.frames);
      expect(sheet['columns'] * sheet['rows'], greaterThanOrEqualTo(o.frames));
      expect(sheet['fps'], fightOpeningFps);
      expect(sheet['fit'], 'cover');
      expect(sheet['filter'], 'nearest');
      // The swap falls on a frame that covers the screen.
      expect((row['swapAt'] * sheet['fps']).round(), o.swapFrame);
      expect(row['colours'], hasLength(o.colours.length));
      final picture = row['picture'] as Map<String, dynamic>;
      for (final (name, track) in [
        ('shake', o.shake),
        ('zoom', o.zoom),
        ('flash', o.flash),
        ('tint', o.tint),
      ]) {
        expect(picture[name]?.length, track.isEmpty ? null : track.length);
      }
      if (o.flash.isNotEmpty) expect(picture['flashColour'], startsWith('#'));
      if (o.tint.isNotEmpty) expect(picture['tintColour'], startsWith('#'));
    }
    // A sheet and its own note beside it.
    final png = files['blinds.png']!;
    expect(png.sublist(1, 4), 'PNG'.codeUnits);
    final o = fightOpenings.firstWhere((o) => o.name == 'blinds');
    final sheet = fightOpeningSheet(o);
    expect(sheet.width, fightOpeningWidth * fightOpeningColumns);
    expect(
      sheet.height,
      fightOpeningHeight * (o.frames / fightOpeningColumns).ceil(),
    );
    final note = jsonDecode(utf8.decode(files['blinds.vfx.json']!)) as Map;
    expect(note['format'], 'vfx-screen-flipbook/1');
    expect(note['frameCount'], o.frames);
  });

  test('written out (OUT=dir)', () {
    final out = Platform.environment['OUT'];
    if (out == null) return;
    Directory(out).createSync(recursive: true);
    for (final MapEntry(:key, :value) in fightOpeningFiles().entries) {
      expect(value.length, lessThan(5 << 20));
      File('$out/$key').writeAsBytesSync(value);
    }
  });
}
