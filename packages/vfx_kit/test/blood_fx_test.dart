// The bloody battle effects (blood_fx.dart; EXPORTS.md, Effects: Blood):
// every effect in every colour is in the library and in its exported
// files, in its own colour, naming spatters that exist; and the effects
// that were there before are unchanged.
import 'dart:convert';
import 'dart:io';

import 'package:pixel_kit/pixel_kit.dart' show decodePicture;
import 'package:test/test.dart';
import 'package:vfx_kit/vfx_kit.dart';

void main() {
  test('every effect in every colour, in the library after the rest', () {
    expect(bloodEffects, hasLength(bloodEffectNames.length * 4));
    expect(
      vfxLibrary.sublist(vfxLibrary.length - bloodEffects.length),
      bloodEffects,
    );
    expect({
      for (final fx in vfxLibrary) fx.name,
    }, hasLength(vfxLibrary.length));
    for (final n in bloodEffectNames) {
      expect(bloodEffectLabels[n], isNotNull, reason: n);
      expect(bloodLeaves[n], isNotEmpty, reason: n);
      for (final id in bloodLeaves[n]!) {
        // (A cartoon effect leaves cartoon spatters, a gory one gory.)
        expect(spatterNamed(id).toon, n.contains('_toon_'), reason: '$n $id');
      }
      for (final c in bloodColours) {
        final fx = bloodEffect(n, c);
        expect(fx.name, '${n}_${c.name}');
        expect(bloodEffectBase(fx.name), n);
        expect(fx.blend, BlendMode.alpha, reason: fx.name);
        expect(vfxLibrary.any((e) => e.name == fx.name), isTrue);
      }
    }
    expect(bloodEffectBase('hit_spark'), isNull);
    // The loops play round without a seam.
    for (final n in ['blood_drip', 'blood_toon_fountain']) {
      final fx = bloodEffect(n, bloodRed);
      expect(fx.loop, isTrue);
      expect(fx.seamless, isTrue, reason: n);
    }
  });

  test('each colour is its own, in every frame', () {
    for (final n in bloodEffectNames) {
      for (final c in bloodColours) {
        var r = 0, g = 0, b = 0;
        for (final f in renderFrames(bloodEffect(n, c))) {
          for (var i = 0; i < f.rgba.length; i += 4) {
            final a = f.rgba[i + 3];
            r += f.rgba[i] * a;
            g += f.rgba[i + 1] * a;
            b += f.rgba[i + 2] * a;
          }
        }
        final why = '$n ${c.name}: $r $g $b';
        switch (c.name) {
          case 'red':
            expect(r, greaterThan(g * 3), reason: why);
            expect(r, greaterThan(b * 3), reason: why);
          case 'green':
            expect(g, greaterThan(r * 1.4), reason: why);
            expect(g, greaterThan(b * 1.8), reason: why);
          case 'blue':
            expect(b, greaterThan(r * 1.8), reason: why);
            expect(b, greaterThan(g * 1.3), reason: why);
          case 'yellow':
            expect(r, greaterThan(b * 2.5), reason: why);
            expect(g, greaterThan(b * 2.5), reason: why);
        }
      }
    }
    // (Any colour of a game's own.)
    final purple = bloodEffect(
      'blood_crit',
      BloodTones.from(0x7A1EA8, name: 'purple'),
    );
    expect(purple.name, 'blood_crit_purple');
    expect(renderFrame(purple, 0.2).litPixels, greaterThan(50));
  });

  test('the exported files: sheet and sidecar read back, with the colour '
      'and the spatters it leaves, every one of them in the spatter files', () {
    final dir = Directory.systemTemp.createTempSync('blood');
    addTearDown(() => dir.deleteSync(recursive: true));
    final data = jsonDecode(
      exportSpatters('${dir.path}/blood_spatter').readAsStringSync(),
    ) as Map;
    final ids = {for (final s in data['spatters'] as List) (s as Map)['id']};
    for (final fx in bloodEffects) {
      exportEffect(fx, dir.path);
      final side = jsonDecode(
        File('${dir.path}/${fx.name}.vfx.json').readAsStringSync(),
      ) as Map<String, Object?>;
      final base = bloodEffectBase(fx.name)!;
      expect(side['format'], 'vfx-flipbook/1');
      expect(side['blend'], 'alpha');
      expect(side['colour'], fx.name.substring(base.length + 1));
      expect(side['leaves'], bloodLeaves[base]);
      expect(ids, containsAll(side['leaves']! as List), reason: fx.name);
      expect(side['anchor'], bloodAnchors[base] ?? 'chest');
      final pic = decodePicture(
        File('${dir.path}/${fx.name}.png').readAsBytesSync(),
      )!;
      final size = exportFrameSize(fx);
      expect(size, 64 + fx.frameRoom.across, reason: fx.name);
      expect(pic.width, size * fx.frames, reason: fx.name);
      expect(pic.height, size);
      // Every frame of the sheet has blood in it (but an ending's last,
      // which may be empty).
      for (var f = 0; f < fx.frames - (fx.ending > 0 ? 1 : 0); f++) {
        var lit = 0;
        for (var y = 0; y < size; y++) {
          for (var x = 0; x < size; x++) {
            if (pic.pixels[y * pic.width + f * size + x] >>> 24 != 0) lit++;
          }
        }
        expect(lit, greaterThan(0), reason: '${fx.name} frame $f');
      }
      // (Rebuilt from its file, it draws the same.)
      final again = VfxEffect.fromJson(
        (side['effect']! as Map).cast<String, Object?>(),
      );
      expect(renderFrame(again, 0.2).rgba, renderFrame(fx, 0.2).rgba);
    }
  });

  test('the effects that were there before are as they were', () {
    // (Their frames, hashed, as they were before the blood was added.)
    const before = <String, int>{
      'heal_sparkles': 810821776,
      'hit_spark': 437872988,
      'smoke_puff': 1051419328,
      'magic_ring': 423850168,
      'smoke_cloud_big': 735945936,
      'smoke_jet': 94703412,
      'smoke_rings': 827519084,
      'smoke_wisps': 1605281300,
      'smoke_haze': 1961164092,
      'smoke_burst_hand': 1209870288,
      'smoke_trick': 584071308,
      'summon_gather': 149109316,
      'summon_swirl': 1028072552,
      'summon_materialise': 1398291508,
      'summon_fog': 1259015284,
      'summon_rise': 395814412,
      'summon_ring': 1349885060,
      'summon_portal': 2125148368,
      'vape_lightning_cast': 1494541400,
      'vape_lightning': 2145753076,
      'vape_water_cast': 402726012,
      'vape_water': 732613960,
      'vape_fire_cast': 155069848,
      'vape_fire': 1911868884,
      'vape_earth_cast': 1948421560,
      'vape_earth': 1423900260,
      'vape_ice_cast': 1024692824,
      'vape_ice': 1481289820,
      'vape_wind': 383142344,
      'vape_holy': 946267564,
      'vape_dark': 252875988,
      'vape_poison': 781248648,
      'vape_heal': 1174527164,
      'vape_barrier': 1977739144,
      'vape_revive': 128221376,
      'buff_up': 2030579920,
      'debuff_down': 366474164,
      'level_up': 2006300496,
      'item_pickup': 1630682304,
      'coin_burst': 1226271052,
      'critical_flash': 182576812,
      'vape_wind_cast': 455388296,
      'vape_holy_cast': 701019020,
      'vape_dark_cast': 1419186464,
      'vape_poison_cast': 467346820,
      'vape_heal_cast': 404211812,
      'vape_barrier_cast': 814378124,
      'vape_revive_cast': 1725231912,
      'vape_fire_big': 1137197268,
      'vape_ice_big': 1596577272,
      'vape_lightning_big': 1035534852,
      'vape_water_big': 324274472,
      'vape_earth_big': 848595496,
      'poison_bubbles': 2091196816,
      'sleep_zzz': 1215212792,
      'stun_stars': 1733812500,
      'confuse_swirl': 985494656,
      'burn_embers': 460264668,
      'freeze_frost': 1598418068,
      'sword_slash': 348833312,
      'heavy_slash': 199934852,
      'pierce': 869958644,
      'blunt_hit': 573592176,
      'shield_block': 1271989912,
      'parry_clang': 373433988,
      'punch_impact': 1356730328,
      'kick_impact': 213521984,
      'footstep_dust': 1048070816,
      'landing_dust': 2040794340,
      'splash_small': 1351428176,
      'save_point_glow': 2039192340,
      'teleport_in': 1833024168,
      'teleport_out': 1186328260,
      'chest_open_sparkle': 393503484,
      'door_dust': 299638976,
      'vape_wind_big': 1312490772,
      'vape_holy_big': 1798432572,
      'vape_dark_big': 688568340,
      'vape_poison_big': 947945676,
      'poison_hit': 487188568,
      'sleep_hit': 619012376,
      'stun_hit': 1990680548,
      'confuse_hit': 1621142776,
      'burn_hit': 528008052,
      'freeze_hit': 2063478532,
      'potion_drink_glow': 2103030288,
      'ether_glow': 1681860920,
      'elixir_burst': 1714784952,
      'phoenix_down_rise': 2053942448,
      'bomb_throw_explosion': 948856920,
      'miss_whiff': 762319616,
      'guard_up': 1422130136,
      'counter_flash': 1573947052,
      'vape_steam_cast': 447379064,
      'vape_steam': 712943964,
      'vape_thunderstorm_cast': 1796041616,
      'vape_thunderstorm': 2103996376,
      'vape_magma_cast': 645049696,
      'vape_magma': 923435736,
      'vape_blizzard_cast': 1390825316,
      'vape_blizzard': 729300092,
      'vape_toxic_fog_cast': 209171288,
      'vape_toxic_fog': 478375320,
      'vape_radiant_cast': 1484380424,
      'vape_radiant': 422309244,
      'vape_ring_shot_cast': 922914200,
      'vape_ring_barrage_cast': 801409488,
      'vape_jellyfish_cast': 4915072,
      'vape_french_inhale': 737487024,
      'block_spark_big': 838076136,
      'crit_star_burst': 413168356,
      'ko_spiral': 150254156,
      'revive_beam': 737508460,
      'level_up_column': 1562546316,
      'quest_marker_bounce': 1965842904,
      'interact_sparkle': 1029321056,
      'save_crystal_glow': 453783824,
      'lightning_strike': 10020812,
      'lightning_dome': 1407987540,
      'fire_stream': 1100257360,
      'frost_bolt': 1740943804,
      'cast_circle': 613318412,
      'fire_ring': 906926536,
      'ice_slash': 388028056,
      'energy_slash': 2092335648,
      'energy_pillar': 1365777996,
      'spike_burst': 1123125968,
      'spiral_beam': 458865072,
      'rain': 921693104,
      'rain_splashes': 1977887042,
      'snow': 448624928,
      'treasure_sparkle': 745522572,
      'exit_arrows': 1068202704,
      'exit_column': 1375437076,
      'exit_edge': 1927052276,
      'fire_wood_smoulder': 1026828560,
      'fire_wood_small': 2016389324,
      'fire_wood_medium': 671117407,
      'fire_wood_ablaze': 1038478959,
      'fire_electrical_smoulder': 368022239,
      'fire_electrical_small': 83460342,
      'fire_electrical_medium': 1772061016,
      'fire_electrical_ablaze': 1693878042,
      'fire_gas_smoulder': 2103536837,
      'fire_gas_small': 2091059606,
      'fire_gas_medium': 50643755,
      'fire_gas_ablaze': 1185599035,
      'fire_engine_smoulder': 629117047,
      'fire_engine_small': 2052025552,
      'fire_engine_medium': 2023984836,
      'fire_engine_ablaze': 1251672845,
      'fire_part_flames_wood': 1678031877,
      'fire_part_flames_oil': 1957898902,
      'fire_part_flames_wire': 544391804,
      'fire_part_seam_wood': 1899905569,
      'fire_part_seam_oil': 1785352776,
      'fire_part_seam_wire': 16586312,
      'fire_part_smoke_grey': 794957098,
      'fire_part_smoke_black': 273864997,
      'fire_part_smoke_acrid': 1513869319,
      'fire_part_arcs': 1181630454,
      'fire_part_ball_blue': 1051377698,
      'fire_part_ball_orange': 986981586,
      'fire_part_glow': 312340914,
      'rim_sparks_light': 2031973127,
      'rim_sparks': 1000300056,
      'rim_sparks_shower': 1847042399,
      'rim_sparks_light_end': 638881756,
      'rim_sparks_end': 1440888955,
      'rim_sparks_shower_end': 1132297415,
      'car_steam_light': 1568003747,
      'car_steam_medium': 635974302,
      'car_steam_heavy': 883025528,
      'car_oil_smoke_light': 442349055,
      'car_oil_smoke_medium': 581278265,
      'car_oil_smoke_heavy': 782285426,
      'car_black_smoke_light': 1824952353,
      'car_black_smoke_medium': 296268767,
      'car_black_smoke_heavy': 2134947471,
      'car_steam_stream': 664661147,
      'car_oil_smoke_stream': 241813078,
      'car_black_smoke_stream': 1883880173,
      'car_steam_puff': 708457398,
      'car_oil_smoke_puff': 1324087206,
      'car_black_smoke_puff': 1197482068,
      'tyre_smoke_light': 574736619,
      'tyre_smoke_medium': 26790682,
      'tyre_smoke_heavy': 110344017,
      'tyre_smoke_puff': 1339307521,
      'scrape_sparks_light': 1660897532,
      'scrape_sparks_medium': 1326058,
      'scrape_sparks_heavy': 1034647722,
      'scrape_sparks_light_end': 997671311,
      'scrape_sparks_medium_end': 980634645,
      'scrape_sparks_heavy_end': 1866212580,
      'boost_flame_light': 66203020,
      'boost_flame_medium': 633542908,
      'boost_flame_heavy': 253640035,
      'nitro_flame_light': 1006896722,
      'nitro_flame_medium': 1675577210,
      'nitro_flame_heavy': 1443290063,
      'boost_end': 2108141107,
      'nitro_end': 402398323,
      'backfire_pop_small': 1816334940,
      'backfire_pop_large': 247225136,
      'backfire_pop_end': 491922572,
      'spray_dirt': 87227086,
      'spray_gravel': 2143850102,
      'spray_grass': 1275971849,
      'spray_water': 1285016095,
      'spray_snow': 1119186557,
      'spray_dirt_end': 933055645,
      'spray_gravel_end': 76048891,
      'spray_grass_end': 2003288763,
      'spray_water_end': 1189321579,
      'spray_snow_end': 1742102895,
      'splash_shallows': 432914710,
      'splash_shallows_end': 2070433803,
      'water_wake': 346761684,
      'trail_smoke': 1379477656,
      'trail_dust': 1917593290,
      'trail_mist': 1175643420,
      'trail_powder': 1530778689,
      'debris_glass': 401589959,
      'debris_plastic': 799194129,
      'debris_metal': 605302397,
      'debris_sparks': 1785644543,
      'wreck_flash': 1932873806,
      'wreck_fireball': 1188029641,
      'wreck_shockwave': 1888188863,
      'wreck_dust': 2113785050,
      'wreck_debris': 1927384629,
      'wreck_smoke_column': 1469389948,
    };
    final seen = <String, int>{};
    for (final fx in vfxLibrary) {
      if (bloodEffectBase(fx.name) != null) continue;
      var h = 0;
      for (final f in renderFrames(fx)) {
        for (final b in f.rgba) {
          h = (h * 31 + b) & 0x7fffffff;
        }
      }
      seen[fx.name] = h;
    }
    expect(seen, before);
  });
}
