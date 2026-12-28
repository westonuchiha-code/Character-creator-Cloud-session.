// The blood spatter textures (spatter.dart; EXPORTS.md, Effects: Blood
// spatter): about a hundred, every one different, in every group, in
// every colour wet and dried, and all of it in the exported files.
import 'dart:convert';
import 'dart:io';

import 'package:pixel_kit/pixel_kit.dart' as pk;
import 'package:test/test.dart';
import 'package:vfx_kit/vfx_kit.dart';

void main() {
  test('over a hundred gory ones and a cartoon set, every group filled; the '
      'numbers already given out stay as they are', () {
    expect(spatterNamed('mist_fine').number, 1);
    expect(spatterNamed('edge_corner_pool').number, 100);
    expect(spatterNamed('toon_splat').number, 101);
    expect(spatterNamed('toon_bubbles').number, 116);
    expect(spatterNamed('drop_angle_steep').number, 117);
    final gory = spatterLibrary.where((s) => !s.toon).length;
    final toon = spatterLibrary.where((s) => s.toon).length;
    expect(gory, greaterThanOrEqualTo(100));
    expect(toon, greaterThanOrEqualTo(12));
    expect({for (final s in spatterLibrary) s.id}, hasLength(gory + toon));
    for (final g in SpatterGroup.values) {
      expect(
        spatterLibrary.where((s) => s.group == g).length,
        greaterThanOrEqualTo(5),
        reason: g.name,
      );
    }
    // (Every surface is served.)
    for (final on in ['floor', 'wall', 'object', 'vehicle', 'character']) {
      expect(
        spatterLibrary.where((s) => s.surfaces.contains(on)).length,
        greaterThan(25),
        reason: on,
      );
    }
    for (final s in spatterLibrary) {
      expect([64, 128, 256], contains(s.width), reason: s.id);
      expect([64, 128, 256], contains(s.height), reason: s.id);
      expect(s.number, greaterThan(0));
    }
  });

  test('every one has something in it, and no two are alike', () {
    for (final s in spatterLibrary) {
      expect(s.tones, hasLength(s.width * s.height), reason: s.id);
      expect(s.cover, inInclusiveRange(0.008, 0.8), reason: s.id);
      // (The same every time.)
      final again = renderSpatter(s, bloodRed).rgba;
      expect(renderSpatter(s, bloodRed).rgba, again, reason: s.id);
    }
    // No two are the same picture: of the texels either covers, under
    // three quarters hold the same tone in both, for any two of a size.
    for (var i = 0; i < spatterLibrary.length; i++) {
      final a = spatterLibrary[i];
      for (var j = i + 1; j < spatterLibrary.length; j++) {
        final b = spatterLibrary[j];
        if (a.width != b.width || a.height != b.height) continue;
        var same = 0, either = 0;
        for (var k = 0; k < a.tones.length; k++) {
          final x = a.tones[k], y = b.tones[k];
          if (x == 0 && y == 0) continue;
          either++;
          if (x == y) same++;
        }
        expect(
          same / either,
          lessThan(0.6),
          reason: '${a.id} and ${b.id} are nearly the same picture',
        );
      }
    }
  });

  test('hard ones are solid or clear, soft ones have a haze; the cartoon '
      'ones an outline all round', () {
    for (final s in spatterLibrary) {
      final t = s.tones;
      final haze = t.where((v) => v == SpatterTone.haze).length;
      if (s.soft) {
        expect(haze, greaterThan(0), reason: s.id);
      } else {
        expect(haze, 0, reason: s.id);
      }
      final img = renderSpatter(s, bloodRed);
      for (var i = 3; i < img.rgba.length; i += 4) {
        final a = img.rgba[i];
        expect(
          a == 0 || a == 255 || (s.soft && a == 110),
          isTrue,
          reason: '${s.id} alpha $a',
        );
      }
      if (!s.toon) {
        expect(t.contains(SpatterTone.outline), isFalse, reason: s.id);
        continue;
      }
      // Cartoon: no body texel touches a clear one.
      for (var y = 0; y < s.height; y++) {
        for (var x = 0; x < s.width; x++) {
          final v = t[y * s.width + x];
          if (v == 0 || v == SpatterTone.outline) continue;
          for (final (ox, oy) in [(1, 0), (-1, 0), (0, 1), (0, -1)]) {
            final xx = x + ox, yy = y + oy;
            if (xx < 0 || yy < 0 || xx >= s.width || yy >= s.height) continue;
            expect(t[yy * s.width + xx], isNot(0), reason: '${s.id} $x,$y');
          }
        }
      }
    }
  });

  test('each colour is its own: green blood is green in its darks and '
      'its lights, dried is duller', () {
    final s = spatterNamed('splat_lobed');
    for (final c in bloodColours) {
      final img = renderSpatter(s, c), dry = renderSpatter(s, c, dried: true);
      var r = 0, g = 0, b = 0, n = 0, sat = 0.0, drySat = 0.0;
      for (var i = 0; i < img.rgba.length; i += 4) {
        if (img.rgba[i + 3] == 0) continue;
        n++;
        r += img.rgba[i];
        g += img.rgba[i + 1];
        b += img.rgba[i + 2];
        double chroma(List<int> p) {
          final hi = [p[i], p[i + 1], p[i + 2]].reduce((a, b) => a > b ? a : b);
          final lo = [p[i], p[i + 1], p[i + 2]].reduce((a, b) => a < b ? a : b);
          return (hi - lo).toDouble();
        }

        sat += chroma(img.rgba);
        drySat += chroma(dry.rgba);
        // (Wet and dried cover the same texels.)
        expect(dry.rgba[i + 3], 255);
      }
      expect(n, greaterThan(200));
      switch (c.name) {
        case 'red':
          expect(r, greaterThan(g * 3));
          expect(r, greaterThan(b * 3));
        case 'green':
          expect(g, greaterThan(r * 1.5));
          expect(g, greaterThan(b * 2));
        case 'blue':
          expect(b, greaterThan(r * 2));
          expect(b, greaterThan(g * 1.5));
        case 'yellow':
          expect(r, greaterThan(b * 3));
          expect(g, greaterThan(b * 3));
      }
      expect(drySat, lessThan(sat * 0.85), reason: c.name);
    }
    // Any colour of a game's own.
    final purple = BloodTones.from(0x7A1EA8, name: 'purple');
    final img = renderSpatter(s, purple);
    var seen = <int>{};
    for (var i = 0; i < img.rgba.length; i += 4) {
      if (img.rgba[i + 3] == 0) continue;
      expect(img.rgba[i + 2], greaterThan(img.rgba[i + 1]));
      seen.add(img.rgba[i] << 16 | img.rgba[i + 1] << 8 | img.rgba[i + 2]);
    }
    expect(seen.length, greaterThanOrEqualTo(3));
  });

  test('the exported files: every picture and the data file, read back', () {
    final dir = Directory.systemTemp.createTempSync('spatter');
    addTearDown(() => dir.deleteSync(recursive: true));
    final data = exportSpatters(dir.path);
    final json = jsonDecode(data.readAsStringSync()) as Map<String, Object?>;
    expect(json['format'], 'blood-spatter/1');
    expect(json['count'], spatterLibrary.length);
    final colours = (json['colours'] as Map).cast<String, Map>();
    expect(colours.keys, ['red', 'green', 'blue', 'yellow']);
    for (final c in colours.values) {
      expect(c['tint'], matches(r'^#[0-9A-F]{6}$'));
      expect((c['fresh'] as Map).keys, containsAll(['thin', 'body', 'deep']));
      expect((c['dried'] as Map).keys, containsAll(['thin', 'body', 'deep']));
    }
    final groups = (json['groups'] as Map).cast<String, Map>();
    expect(groups.keys, [for (final g in SpatterGroup.values) g.name]);
    final list = (json['spatters'] as List).cast<Map>();
    expect(list, hasLength(spatterLibrary.length));
    var files = 0;
    for (final (i, e) in list.indexed) {
      final s = spatterLibrary[i];
      expect(e['id'], s.id);
      expect(e['number'], i + 1);
      expect(e['group'], s.group.name);
      expect((groups[s.group.name]!['spatters'] as List), contains(s.id));
      expect(e['surfaces'], s.surfaces);
      expect(e['size'], [s.width, s.height]);
      expect(e['edge'], s.soft ? 'soft' : 'hard');
      expect(e['style'], s.toon ? 'cartoon' : 'gory');
      final f = (e['files'] as Map).cast<String, Object?>();
      List<int> read(String name) {
        files++;
        final file = File('${dir.path}/$name');
        expect(file.existsSync(), isTrue, reason: name);
        final img = pk.decodePicture(file.readAsBytesSync())!;
        expect((img.width, img.height), (s.width, s.height), reason: name);
        return img.pixels;
      }

      // The picture to tint: the greys the data file lists, the same
      // texels as the coloured ones.
      final tint = read(f['tint']! as String);
      final greys = ((json['tint'] as Map)['greys'] as Map).values.toSet();
      final px = tint;
      var covered = 0;
      for (final v in px) {
        if (v >>> 24 == 0) continue;
        covered++;
        expect(greys, contains(v & 0xFF), reason: s.id);
      }
      expect(covered, (s.cover * s.width * s.height).round(), reason: s.id);
      for (final c in bloodColours) {
        final names = (f[c.name]! as Map).cast<String, String>();
        final fresh = read(names['fresh']!);
        expect(
          fresh.where((v) => v >>> 24 != 0).length,
          covered,
          reason: '${s.id} ${c.name}',
        );
        if (s.toon) {
          expect(names.containsKey('dried'), isFalse);
        } else {
          final dried = read(names['dried']!);
          expect(dried.where((v) => v >>> 24 != 0).length, greaterThan(0));
        }
      }
    }
    // (Nothing else in the folder but the data file.)
    expect(dir.listSync(), hasLength(files + 1));
    // Small: the whole set under 2 MB.
    final bytes = dir.listSync().fold(
      0,
      (n, f) => n + (f as File).lengthSync(),
    );
    expect(bytes, lessThan(2 * 1024 * 1024));
  });
}
