// The paint splatter textures (paint_splat.dart; EXPORTS.md, Effects:
// Paint splatter): every group filled, no two alike, any colour, wet and
// dried, how paint moves, and all of it in the exported files.
import 'dart:convert';
import 'dart:io';

import 'package:pixel_kit/pixel_kit.dart' as pk;
import 'package:test/test.dart';
import 'package:vfx_kit/vfx_kit.dart';

void main() {
  test('every group is filled and every surface served; the numbers given '
      'out stay as they are', () {
    expect(paintSplatNamed('paint_blob_fat').number, 1);
    expect(paintSplatNamed('paint_burst_barrel').number, 26);
    expect(paintSplatNamed('paint_toon_puddle').number, 61);
    expect({for (final s in paintLibrary) s.id}, hasLength(61));
    for (final g in PaintGroup.values) {
      expect(
        paintLibrary.where((s) => s.group == g).length,
        greaterThanOrEqualTo(4),
        reason: g.name,
      );
    }
    for (final on in ['floor', 'wall', 'object', 'vehicle', 'character']) {
      expect(
        paintLibrary.where((s) => s.surfaces.contains(on)).length,
        greaterThan(20),
        reason: on,
      );
    }
    for (final s in paintLibrary) {
      expect([64, 128, 256], contains(s.width), reason: s.id);
      expect([64, 128, 256], contains(s.height), reason: s.id);
      expect(s.across, inInclusiveRange(0.05, 5), reason: s.id);
      expect(['anywhere', 'upright', 'along x'], contains(s.lay));
    }
    expect(paintSplatNamed('paint_run_curtain').runsOff, contains('top'));
    expect(paintSplatNamed('paint_blob_fat').runsOff, isEmpty);
  });

  test('every one has something in it, and no two are alike', () {
    for (final s in paintLibrary) {
      expect(s.cover, inInclusiveRange(0.008, 0.8), reason: s.id);
      // (Each shows its shape: lit and shaded, and wet it shines.)
      if (!s.toon) {
        for (final t in [PaintTone.light, PaintTone.body, PaintTone.shade]) {
          expect(s.tones, contains(t), reason: '${s.id} ${PaintTone.names[t]}');
        }
      }
      expect(
        s.tones.contains(PaintTone.outline),
        s.toon,
        reason: '${s.id} outline',
      );
    }
    for (var i = 0; i < paintLibrary.length; i++) {
      final a = paintLibrary[i];
      for (var j = i + 1; j < paintLibrary.length; j++) {
        final b = paintLibrary[j];
        if (a.width != b.width || a.height != b.height) continue;
        var same = 0, either = 0;
        for (var k = 0; k < a.tones.length; k++) {
          final x = a.tones[k], y = b.tones[k];
          if (x == 0 && y == 0) continue;
          either++;
          if (x == y) same++;
        }
        expect(same / either, lessThan(0.6), reason: '${a.id} and ${b.id}');
      }
    }
  });

  test('any colour: its tones go from shade to shine, dried has no shine', () {
    final own = PaintTones.from(0x7A1EA8, name: 'purple');
    int lum(int c) =>
        ((c >> 16) & 0xFF) * 30 + ((c >> 8) & 0xFF) * 59 + (c & 0xFF) * 11;
    for (final c in [...paintColours, own]) {
      expect(lum(c.shade), lessThan(lum(c.body)), reason: c.name);
      expect(lum(c.light), greaterThan(lum(c.body)), reason: c.name);
      expect(lum(c.shine), greaterThan(lum(c.light)), reason: c.name);
      expect(lum(c.driedShade), lessThan(lum(c.driedBody)), reason: c.name);
      final s = paintSplatNamed('paint_burst_splat');
      Set<int> seen(FxImage img) => {
        for (var i = 0; i < img.rgba.length; i += 4)
          if (img.rgba[i + 3] != 0)
            img.rgba[i] << 16 | img.rgba[i + 1] << 8 | img.rgba[i + 2],
      };
      final wet = seen(renderPaint(s, c));
      final dry = seen(renderPaint(s, c, dried: true));
      expect(wet, containsAll([c.body, c.shine, c.shade]), reason: c.name);
      expect(dry, isNot(contains(c.shine)), reason: c.name);
      expect(dry, contains(c.driedBody), reason: c.name);
    }
  });

  test('how paint moves: thicker runs further, a thin coat stays, faster '
      'spreads wider and thinner, wind and tyres', () {
    // A coat of house paint stays on a wall up to about a fifth of a mm.
    expect(PaintFlow.stays(), closeTo(0.2, 0.05));
    expect(PaintFlow.stays(20), greaterThan(PaintFlow.stays()));
    expect(PaintFlow.runs(60, 0.15), 0);
    expect(PaintFlow.runs(60, 1), greaterThan(PaintFlow.runs(60, 0.5)));
    expect(PaintFlow.runs(60, 1), greaterThan(PaintFlow.runs(60, 1, 20)));
    expect(PaintFlow.spreads(20, 15), greaterThan(PaintFlow.spreads(20, 5)));
    expect(PaintFlow.liesThick(20, 15), lessThan(PaintFlow.liesThick(20, 5)));
    expect(PaintFlow.offTyre(30), lessThan(PaintFlow.offTyre(5)));
    expect(PaintFlow.blownBack(20, 10), 0);
    expect(
      PaintFlow.blownBack(20, 30),
      greaterThan(PaintFlow.blownBack(20, 20)),
    );
    var last = PaintFlow.layAt(0);
    for (var m = 0.25; m <= 9; m += 0.25) {
      final now = PaintFlow.layAt(m);
      expect(now.cover, lessThanOrEqualTo(last.cover));
      expect(now.thick, lessThanOrEqualTo(last.thick));
      last = now;
    }
    expect(last.cover, 0);
  });

  test('the exported files: every picture and the data file, read back', () {
    final dir = Directory.systemTemp.createTempSync('paint');
    addTearDown(() => dir.deleteSync(recursive: true));
    final data = exportPaint(dir.path);
    final json = jsonDecode(data.readAsStringSync()) as Map<String, Object?>;
    expect(json['format'], 'paint-splatter/1');
    expect(json['count'], paintLibrary.length);
    final colours = (json['colours'] as Map).cast<String, Map>();
    expect(colours.keys, [for (final c in paintColours) c.name]);
    final flow = json['flow'] as Map;
    expect(
      flow.keys,
      containsAll(['staysThick', 'marks', 'strings', 'offTyre', 'wind']),
    );
    expect(flow['fromBurst'], hasLength(PaintFlow.layBy.length));
    final groups = (json['groups'] as Map).cast<String, Map>();
    expect(groups.keys, [for (final g in PaintGroup.values) g.name]);
    final greys = ((json['tint'] as Map)['greys'] as Map).values.toSet();
    int hex(Object? v) => int.parse((v! as String).substring(1), radix: 16);
    final list = (json['splatters'] as List).cast<Map>();
    expect(list, hasLength(paintLibrary.length));
    var files = 0;
    for (final (i, e) in list.indexed) {
      final s = paintLibrary[i];
      expect(e['id'], s.id);
      expect(e['number'], i + 1);
      expect(e['size'], [s.width, s.height]);
      expect(e['metres'], s.metres);
      expect(e['surfaces'], s.surfaces);
      expect(e['lay'], s.lay);
      expect(e['runsOff'], s.runsOff);
      expect((groups[s.group.name]!['splatters'] as List), contains(s.id));
      List<int> read(String name) {
        files++;
        final img = pk.decodePicture(
          File('${dir.path}/$name').readAsBytesSync(),
        )!;
        expect((img.width, img.height), (s.width, s.height), reason: name);
        return img.pixels;
      }

      final f = (e['files'] as Map).cast<String, Object?>();
      final tint = read(f['tint']! as String);
      for (final v in tint) {
        if (v >>> 24 != 0) expect(greys, contains(v & 0xFF), reason: s.id);
      }
      for (final c in paintColours) {
        final names = (f[c.name]! as Map).cast<String, String>();
        expect(names.containsKey('dried'), !s.toon, reason: s.id);
        for (final n in names.entries) {
          final px = read(n.value);
          final tones = {
            for (final v in (colours[c.name]![n.key] as Map).values) hex(v),
          };
          // (The same texels as the one to tint, in the listed tones,
          // solid or clear.)
          for (var k = 0; k < px.length; k++) {
            if (px[k] >>> 24 != tint[k] >>> 24 ||
                (px[k] >>> 24 != 0 &&
                    (px[k] >>> 24 != 255 ||
                        !tones.contains(px[k] & 0xFFFFFF)))) {
              fail('${n.value} at $k');
            }
          }
        }
      }
    }
    expect(dir.listSync(), hasLength(files + 1));
    final bytes = dir.listSync().fold(
      0,
      (n, f) => n + (f as File).lengthSync(),
    );
    printOnFailure('$files pictures, $bytes bytes');
    expect(bytes, lessThan(3 * 1024 * 1024));
  });

  test('mud: every paint splatter again in mud, none like its paint or '
      'another, lit and shaded, cracked where it dried thick', () {
    expect(mudLibrary, hasLength(paintLibrary.length));
    for (final (i, m) in mudLibrary.indexed) {
      final a = paintLibrary[i];
      expect(m.id, a.id.replaceFirst('paint_', 'mud_'));
      expect((m.number, m.across, m.lay), (a.number, a.across, a.lay));
      expect(m.cover, inInclusiveRange(0.008, 0.8), reason: m.id);
      double alike(PaintSplat x, PaintSplat y) {
        var same = 0, either = 0;
        for (var k = 0; k < x.tones.length; k++) {
          if (x.tones[k] == 0 && y.tones[k] == 0) continue;
          either++;
          if (x.tones[k] == y.tones[k]) same++;
        }
        return same / either;
      }

      expect(alike(a, m), lessThan(0.85), reason: m.id);
      for (final o in mudLibrary.skip(i + 1)) {
        if (o.width != m.width || o.height != m.height) continue;
        expect(alike(m, o), lessThan(0.6), reason: '${m.id} and ${o.id}');
      }
      if (m.toon) continue;
      expect(
        m.tones,
        containsAll([PaintTone.light, PaintTone.body, PaintTone.shade]),
        reason: m.id,
      );
      expect(m.tones, isNot(contains(PaintTone.outline)), reason: m.id);
      for (var k = 0; k < m.tones.length; k++) {
        expect(m.driedTones[k] == 0, m.tones[k] == 0);
      }
    }
    for (final id in ['mud_pool_round', 'mud_burst_barrel', 'mud_blob_fat']) {
      expect(mudSplatNamed(id).driedTones, contains(PaintTone.outline));
    }
  });

  test('how mud moves: thicker coats stay than paint, its water runs, it '
      'thins up a side, and faster wheels throw smaller clods', () {
    expect(MudFlow.stays(), closeTo(3.6, 0.2));
    expect(MudFlow.stays(), greaterThan(PaintFlow.stays()));
    expect(MudFlow.stays(90, true), lessThan(MudFlow.stays()));
    expect(MudFlow.spreads(20), greaterThan(MudFlow.spreads(5)));
    expect(MudFlow.offTyre(30), lessThan(MudFlow.offTyre(5)));
    var last = MudFlow.layAt(0);
    for (var m = 0.1; m <= 2; m += 0.1) {
      final now = MudFlow.layAt(m);
      expect(now.cover, lessThanOrEqualTo(last.cover));
      expect(now.thick, lessThanOrEqualTo(last.thick));
      last = now;
    }
    expect(last.cover, 0);
  });

  test('the exported mud files: every picture and the data file, read '
      'back', () {
    final dir = Directory.systemTemp.createTempSync('mud');
    addTearDown(() => dir.deleteSync(recursive: true));
    final json = jsonDecode(exportMud(dir.path).readAsStringSync()) as Map;
    expect(json['format'], 'mud-splatter/1');
    expect(json['count'], mudLibrary.length);
    expect((json['groups'] as Map).keys, [
      for (final g in PaintGroup.values) g.name,
    ]);
    expect(
      (json['flow'] as Map).keys,
      containsAll(['staysThick', 'wateryStaysThick', 'offTyre', 'upASide']),
    );
    int hex(Object? v) => int.parse((v! as String).substring(1), radix: 16);
    var files = 0, bytes = 0;
    List<int> read(String name, PaintSplat s) {
      files++;
      final b = File('${dir.path}/$name').readAsBytesSync();
      bytes += b.length;
      final img = pk.decodePicture(b)!;
      expect((img.width, img.height), (s.width, s.height), reason: name);
      return img.pixels;
    }

    for (final (i, e) in (json['splatters'] as List).cast<Map>().indexed) {
      final s = mudLibrary[i];
      expect((e['id'], e['number'], e['label']), (s.id, i + 1, s.label));
      final f = (e['files'] as Map).cast<String, Object?>();
      expect(f.containsKey('tintDried'), !s.toon);
      final tint = read(f['tint']! as String, s);
      if (!s.toon) read(f['tintDried']! as String, s);
      for (final c in mudColours) {
        final names = (f[c.name]! as Map).cast<String, String>();
        expect(names.keys, ['fresh', if (!s.toon) 'dried']);
        for (final n in names.entries) {
          final px = read(n.value, s);
          final tones = {
            for (final v
                in (((json['colours'] as Map)[c.name] as Map)[n.key] as Map)
                    .values)
              hex(v),
          };
          for (var k = 0; k < px.length; k++) {
            final a = px[k] >>> 24;
            if (a != tint[k] >>> 24 ||
                (a != 0 && (a != 255 || !tones.contains(px[k] & 0xFFFFFF)))) {
              fail('${n.value} at $k');
            }
          }
        }
      }
    }
    expect(dir.listSync(), hasLength(files + 1));
    expect(bytes, lessThan(3 * 1024 * 1024));
  });
}
