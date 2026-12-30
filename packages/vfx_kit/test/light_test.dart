// What of an effect takes the scene's light and what glows by itself
// (light.dart): every layer of every effect says so in its exported file,
// the picture's own light agrees with the layers', and the glow picture
// keeps fire bright at night while its smoke goes dark.
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:test/test.dart';
import 'package:vfx_kit/vfx_kit.dart';

VfxEffect _fx(String n) => vfxLibrary.firstWhere((f) => f.name == n);

/// Every effect the Creator writes, its colour versions too.
final _all = {
  for (final f in [
    ...vfxLibrary,
    ...shootingVariants(),
    ...wastelandVariants(),
    for (final (f, _) in moreVariants()) f,
    for (final list in gunRounds.values) ...list,
  ])
    f.name: f,
}.values.toList();

/// An effect's layers' lights, as its file has them.
List<String> _lights(String name) => [
  for (final e
      in ((jsonDecode(jsonEncode(sidecar(_fx(name)))) as Map)['effect']
              as Map)['emitters']
          as List)
    (e as Map)['light'] as String,
];

/// How bright [f] is, by its opacity.
double _bright(FxImage f, bool Function(int glow) where) {
  var sum = 0.0, n = 0.0;
  for (var i = 0; i < f.rgba.length ~/ 4; i++) {
    final a = f.rgba[i * 4 + 3];
    if (a == 0 || !where(f.glow?[i] ?? 0)) continue;
    sum += a * (f.rgba[i * 4] + f.rgba[i * 4 + 1] + f.rgba[i * 4 + 2]) / 765;
    n += a;
  }
  return n == 0 ? 0 : sum / n;
}

void main() {
  test('no layer of any effect is without its light, in the file', () {
    for (final fx in _all) {
      final j = jsonDecode(jsonEncode(fx.toJson())) as Map<String, Object?>;
      final kinds = <String>{};
      for (final (i, e) in (j['emitters']! as List).indexed) {
        final layer = '${fx.name} layer $i (${(e as Map)['sprite']})';
        expect(e['light'], isIn(['scene', 'glow', 'burning']), reason: layer);
        kinds.add(e['light'] as String);
        final over = e['glowOverLife'] as List?;
        expect(over != null, e['light'] == 'burning', reason: layer);
        if (over == null) continue;
        // It burns for part of its life only, along its colours' keys.
        final v = [for (final k in over) ((k as List)[1] as num).toDouble()];
        expect(v, everyElement(inInclusiveRange(0, 1)), reason: layer);
        expect(
          v.reduce((a, b) => a > b ? a : b),
          greaterThan(0.3),
          reason: layer,
        );
        expect(v.reduce((a, b) => a < b ? a : b), lessThan(1), reason: layer);
        expect(
          [for (final k in over) (k as List)[0]],
          [for (final k in e['colour'] as List) (k as List)[0]],
          reason: layer,
        );
      }
      // The picture's own light is its layers'.
      final all = kinds.length == 1 && !kinds.contains('burning');
      expect(
        pictureLight(fx).name,
        all ? kinds.single : 'mixed',
        reason: fx.name,
      );
      // Read back it says the same.
      expect(VfxEffect.fromJson(j).toJson(), fx.toJson(), reason: fx.name);
    }
  });

  test('matter takes the light, fire and flashes glow', () {
    const matter = [
      'tyre_smoke_light', 'tyre_smoke_heavy', 'tyre_smoke_puff', //
      'trail_smoke', 'trail_dust', 'car_steam_heavy', 'car_oil_smoke_heavy',
      'spray_dirt', 'spray_gravel', 'spray_water', 'spray_snow',
      'splash_shallows', 'washer_jet', 'washer_drops', 'debris_glass',
      'debris_plastic', 'footstep_dust', 'sandstorm', 'rain', 'snow',
      'smoke_cloud_big', 'summon_swirl', 'vape_water', 'gun_smoke_puff',
      'gun_smoke_thread', 'casings_burst', 'blood_slash_yellow',
      'chimney_smoke', 'fog_drift', 'leaves_fall',
    ];
    for (final n in matter) {
      expect(_lights(n).toSet(), {'scene'}, reason: n);
    }
    const light = [
      'rim_sparks', 'scrape_sparks_heavy', 'boost_flame_heavy', //
      'nitro_flame_heavy', 'fire_part_flames_wood', 'fire_part_glow',
      'gun_flash_ball', 'gun_ground_light', 'tracer_fly', 'lightning_strike',
      'hit_spark', 'heal_sparkles', 'status_haste', 'energy_bolt_shot',
    ];
    for (final n in light) {
      expect(_lights(n).toSet(), {'glow'}, reason: n);
    }
    // Both in one.
    for (final n in ['blast_large', 'wreck_fireball', 'gun_fire_hit']) {
      expect(_lights(n), containsAll(['burning', 'glow']), reason: n);
    }
    expect(_lights('blast_large'), contains('scene'));
    // No smoke-, dust- or water-like sprite of a matter colour glows: in
    // every library effect a grey cloud (no fire in its colours) that is
    // not magic or a flash takes the light.
    for (final fx in vfxLibrary) {
      if (fx.blend == BlendMode.additive) continue;
      for (final e in fx.emitters) {
        if (e.sprite != SpriteShape.billow) continue;
        final grey = e.colour.every((k) {
          final c = k.value;
          final ch = [c >> 16 & 255, c >> 8 & 255, c & 255]..sort();
          return ch.last - ch.first < 40;
        });
        final magic = RegExp('^(vape_(holy|radiant)|status_)');
        if (!grey || magic.hasMatch(fx.name)) continue;
        expect(layerLight(fx, e).light, EffectLight.scene, reason: fx.name);
      }
    }
  });

  test('a mixed effect is written with its glow picture, the others not', () {
    final dir = Directory.systemTemp.createTempSync('fx_light');
    addTearDown(() => dir.deleteSync(recursive: true));
    for (final n in ['blast_medium', 'tyre_smoke_heavy', 'rim_sparks']) {
      exportEffect(_fx(n), dir.path);
    }
    Map read(String n) =>
        jsonDecode(File('${dir.path}/$n.vfx.json').readAsStringSync()) as Map;
    expect(read('tyre_smoke_heavy')['light'], 'scene');
    expect(read('rim_sparks')['light'], 'glow');
    for (final n in ['tyre_smoke_heavy', 'rim_sparks']) {
      expect(read(n).containsKey('glowImage'), isFalse);
      expect(File('${dir.path}/$n.glow.png').existsSync(), isFalse);
    }
    final j = read('blast_medium');
    expect(j['light'], 'mixed');
    expect(j['glowImage'], 'blast_medium.glow.png');
    // As big as the sheet (a PNG's width and height).
    List<int> size(String f) {
      final b = ByteData.sublistView(
        File('${dir.path}/$f').readAsBytesSync(),
        16,
        24,
      );
      return [b.getUint32(0), b.getUint32(4)];
    }

    expect(size('blast_medium.glow.png'), size('blast_medium.png'));
    // It starts as fire and ends as smoke.
    final frames = [for (final v in j['glowFrames'] as List) (v as num) * 1.0];
    expect(frames, hasLength(j['frameCount'] as int));
    expect(frames.first, greaterThan(0.6));
    expect(frames.last, lessThan(0.2));
  });

  test('at night smoke goes dark and fire stays, in one picture', () {
    const night = 0xFF46527A;
    final fx = _fx('fire_engine_medium');
    final day = renderFrame(fx, 0.5, size: 128);
    final dark = litImage(fx, day, night);
    expect(_bright(dark, (g) => g == 255), _bright(day, (g) => g == 255));
    expect(
      _bright(dark, (g) => g < 5),
      lessThan(_bright(day, (g) => g < 5) * 0.55),
    );
    // By day nothing changes; smoke alone is wholly the scene's.
    expect(litImage(fx, day, 0xFFFFFFFF), same(day));
    final tyre = _fx('tyre_smoke_heavy');
    final puff = renderFrame(tyre, 0.5, size: 128);
    expect(
      _bright(litImage(tyre, puff, night), (_) => true),
      lessThan(_bright(puff, (_) => true) * 0.5),
    );
    // The picture itself is as it was: only read beside its glow.
    final sparks = _fx('rim_sparks');
    final s = renderFrame(sparks, 0.1);
    expect(litImage(sparks, s, night), same(s));
  });

  test('voxels: smoke and fire in materials of their own', () {
    Map gltf(Uint8List glb) {
      final n = ByteData.sublistView(glb, 12, 16).getUint32(0, Endian.little);
      return jsonDecode(utf8.decode(glb.sublist(20, 20 + n))) as Map;
    }

    (Map, List<VoxelFrame>, List<VoxelMesh>) made(String n) {
      final frames = voxelFrames(_fx(n));
      final meshes = [for (final f in frames) voxelMesh(f)];
      return (gltf(encodeVoxelGlb(_fx(n), meshes)), frames, meshes);
    }

    final (fire, frames, meshes) = made('vape_magma');
    expect(
      [for (final m in fire['materials'] as List) m['name']],
      ['voxel_glow', 'voxel_scene'],
    );
    expect(
      [for (final m in fire['materials'] as List) m['extras']['light']],
      ['glow', 'scene'],
    );
    final used = <int, int>{};
    final acc = fire['accessors'] as List;
    for (final m in fire['meshes'] as List) {
      for (final p in m['primitives'] as List) {
        used.update(
          p['material'] as int,
          (v) => v + (acc[p['indices'] as int]['count'] as int),
          ifAbsent: () => acc[p['indices'] as int]['count'] as int,
        );
      }
    }
    expect(used[0], greaterThan(0));
    expect(used[1], greaterThan(0));
    // Every face is in one or the other.
    expect(used[0]! + used[1]!, meshes.fold(0, (s, m) => s + m.indices.length));
    expect(voxelSidecar(_fx('vape_magma'), frames, meshes)['light'], 'mixed');
    final (water, _, _) = made('vape_water');
    expect((water['materials'] as List).single['extras'], {'light': 'scene'});
    final (bolt, _, _) = made('lightning_strike');
    expect((bolt['materials'] as List).single['extras'], {'light': 'glow'});
  });

  test('emotes, energy pieces and marks say theirs', () {
    for (final n in emoteGlyphs.keys) {
      expect(emoteSidecar(n, emoteSprite(n))['light'], 'glow', reason: n);
    }
    for (final p in energyPieces()) {
      final m = energySidecar(p)['materials']! as Map;
      expect({for (final v in m.values) (v as Map)['light']}, {'glow'});
    }
    expect(spatterJson()['light'], 'scene');
    expect(paintJson()['light'], 'scene');
    expect(mudJson()['light'], 'scene');
  });
}
