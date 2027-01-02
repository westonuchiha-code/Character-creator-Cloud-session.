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
  test('every effect in every colour, all together in the library', () {
    expect(bloodEffects, hasLength(bloodEffectNames.length * 4));
    // (Together and in order; other groups may come after them.)
    final at = vfxLibrary.indexOf(bloodEffects.first);
    expect(at, isNonNegative);
    expect(vfxLibrary.sublist(at, at + bloodEffects.length), bloodEffects);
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
    // (Their frames, hashed, from the last version that had no blood in it.
    // An effect changed on purpose, or a new one: put its new number here.)
    const before = <String, int>{
      'heal_sparkles': 810821776,
      'hit_spark': 557410652,
      'smoke_puff': 965249220,
      'magic_ring': 423850168,
      'smoke_cloud_big': 122437984,
      'smoke_jet': 1928941772,
      'smoke_rings': 2012409964,
      'smoke_wisps': 1605281300,
      'smoke_haze': 1961164092,
      'smoke_burst_hand': 563947472,
      'smoke_trick': 1490821928,
      'summon_gather': 149109316,
      'summon_swirl': 1028072552,
      'summon_materialise': 1398291508,
      'summon_fog': 464510848,
      'summon_rise': 314462400,
      'summon_ring': 710253700,
      'summon_portal': 2125148368,
      'vape_lightning_cast': 1408436120,
      'vape_lightning': 830664592,
      'vape_water_cast': 387044632,
      'vape_water': 1930942056,
      'vape_fire_cast': 476350448,
      'vape_fire': 1808883156,
      'vape_earth_cast': 1543215480,
      'vape_earth': 1841346920,
      'vape_ice_cast': 1765368668,
      'vape_ice': 344390724,
      'vape_wind': 1487989712,
      'vape_holy': 1124747100,
      'vape_dark': 172699848,
      'vape_poison': 436704740,
      'vape_heal': 1599248256,
      'vape_barrier': 1977739144,
      'vape_revive': 1803847872,
      'buff_up': 458297104,
      'debuff_down': 1439838552,
      'level_up': 2006300496,
      'item_pickup': 1630682304,
      'coin_burst': 807293800,
      'critical_flash': 182576812,
      'vape_wind_cast': 90873428,
      'vape_holy_cast': 1012608160,
      'vape_dark_cast': 1649828736,
      'vape_poison_cast': 982178928,
      'vape_heal_cast': 476646008,
      'vape_barrier_cast': 575173928,
      'vape_revive_cast': 1975722752,
      'vape_fire_big': 451378120,
      'vape_ice_big': 248409216,
      'vape_lightning_big': 538710684,
      'vape_water_big': 761901524,
      'vape_earth_big': 1713601952,
      'poison_bubbles': 2091196816,
      'sleep_zzz': 1215212792,
      'stun_stars': 1733812500,
      'confuse_swirl': 985494656,
      'burn_embers': 460264668,
      'freeze_frost': 1598418068,
      'sword_slash': 348833312,
      'heavy_slash': 199934852,
      'pierce': 869958644,
      'blunt_hit': 1405667448,
      'shield_block': 1271989912,
      'parry_clang': 373433988,
      'punch_impact': 1356730328,
      'kick_impact': 1829409916,
      'footstep_dust': 1048070816,
      'landing_dust': 545524964,
      'splash_small': 1351428176,
      'save_point_glow': 2039192340,
      'teleport_in': 1774762128,
      'teleport_out': 915795204,
      'chest_open_sparkle': 393503484,
      'door_dust': 299638976,
      'vape_wind_big': 1504304256,
      'vape_holy_big': 435334328,
      'vape_dark_big': 1214591004,
      'vape_poison_big': 1365316968,
      'poison_hit': 487188568,
      'sleep_hit': 619012376,
      'stun_hit': 1990680548,
      'confuse_hit': 1621142776,
      'burn_hit': 528008052,
      'freeze_hit': 2063478532,
      'potion_drink_glow': 1130586740,
      'ether_glow': 476381896,
      'elixir_burst': 1714784952,
      'phoenix_down_rise': 1209322720,
      'bomb_throw_explosion': 948856920,
      'miss_whiff': 762319616,
      'guard_up': 1422130136,
      'counter_flash': 1573947052,
      'vape_steam_cast': 1434596764,
      'vape_steam': 2108110352,
      'vape_thunderstorm_cast': 1200145492,
      'vape_thunderstorm': 2019223664,
      'vape_magma_cast': 272696572,
      'vape_magma': 346356752,
      'vape_blizzard_cast': 1375170320,
      'vape_blizzard': 1432119764,
      'vape_toxic_fog_cast': 882231048,
      'vape_toxic_fog': 647578156,
      'vape_radiant_cast': 1370098096,
      'vape_radiant': 1094360948,
      'vape_ring_shot_cast': 922914200,
      'vape_ring_barrage_cast': 21123460,
      'vape_jellyfish_cast': 342801292,
      'vape_french_inhale': 407992148,
      'block_spark_big': 838076136,
      'crit_star_burst': 413168356,
      'ko_spiral': 661080744,
      'revive_beam': 1707318944,
      'level_up_column': 1715988356,
      'quest_marker_bounce': 1965842904,
      'interact_sparkle': 1029321056,
      'save_crystal_glow': 453783824,
      'lightning_strike': 10020812,
      'lightning_dome': 1407987540,
      'fire_stream': 1100257360,
      'frost_bolt': 1910865808,
      'cast_circle': 613318412,
      'fire_ring': 906926536,
      'ice_slash': 388028056,
      'energy_slash': 2092335648,
      'energy_pillar': 753904048,
      'spike_burst': 1123125968,
      'spiral_beam': 607336368,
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
      'backfire_pop_small': 632714267,
      'backfire_pop_large': 810879354,
      'backfire_pop_end': 102024316,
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
      'water_wake': 1529394256,
      'trail_smoke': 857723030,
      'trail_dust': 1177131864,
      'trail_mist': 1864668884,
      'trail_powder': 951440449,
      'debris_glass': 1641365767,
      'debris_plastic': 2111084344,
      'debris_metal': 970478374,
      'debris_wood': 1178762264,
      'debris_sparks': 1785644543,
      'wreck_flash': 958096452,
      'wreck_fireball': 846609144,
      'wreck_shockwave': 826490611,
      'wreck_dust': 115016697,
      'wreck_debris': 1899850499,
      'wreck_smoke_column': 1469389948,
      'muzzle_flash_small': 1193322728,
      'muzzle_flash_rapid': 2034523440,
      'muzzle_flash_shotgun': 926819504,
      'muzzle_flash_cannon': 1929833256,
      'muzzle_flash_energy': 1080622948,
      'tracer_shot': 402834180,
      'tracer_burst': 1843786912,
      'cannon_shell': 816567792,
      'rocket_shot': 490952552,
      'energy_bolt_shot': 1017197348,
      'tracer_fly': 1140482832,
      'cannon_shell_fly': 1723281692,
      'rocket_fly': 91808912,
      'blast_small': 1895929872,
      'blast_medium': 601585468,
      'blast_large': 1257359768,
      'bullet_hit_metal': 1827928356,
      'bullet_hit_earth': 1489592756,
      'bullet_hit_flesh': 321937900,
      'bullet_hit_shield': 1003769232,
      'bullet_miss': 290140772,
      'gun_charge': 40515612,
      'reload_glint': 1923742968,
      'strafe_burst': 587615492,
      'sandstorm': 1700579852,
      'dust_blowing': 1766013364,
      'dust_devil': 975265560,
      'heat_shimmer': 116176851,
      'machine_sparks': 980442792,
      'machine_shock': 889922680,
      'machine_die': 417998844,
      'oil_spray': 1508131692,
      'acid_splash': 1842772356,
      'acid_corrode': 1705508700,
      'missile_shot': 232323332,
      'rocket_salvo': 1735213480,
      'casings_burst': 1063454056,
      'casings_stream': 1244784812,
      'sky_strike': 106952868,
      'wall_sparks': 531361644,
      'speed_lines': 1636584748,
      'speed_lines_side': 1308530628,
      'skid_mark': 1245141056,
      'skid_mark_strip': 422794436,
      'car_bonk': 293076176,
      'confetti_burst': 992822616,
      'confetti_fall': 1519987920,
      'step_sand': 1288204332,
      'step_snow': 2099172768,
      'step_puddle': 2063832348,
      'step_grass': 23869412,
      'door_light': 1466576776,
      'food_steam': 1396055654,
      'chimney_smoke': 1539659496,
      'bin_flies': 304720063,
      'fireflies': 473950808,
      'leaves_fall': 1305204720,
      'campfire_sparks': 1178501040,
      'status_silence': 2049138192,
      'status_blind': 181678812,
      'status_slow': 602730468,
      'status_haste': 1057025880,
      'shield_break': 60510244,
      'enemy_fade': 1147936920,
      'boss_end': 1446105128,
      'stab_heavy': 69202056,
      'blunt_heavy': 864442672,
      'claw_light': 1869850100,
      'claw_heavy': 143216276,
      'bite_light': 574822140,
      'bite_heavy': 1881508328,
      'whip_light': 60613500,
      'whip_heavy': 1727757640,
      'fire_breath': 1694249120,
      'ice_breath': 1768034608,
      'poison_breath': 1669139776,
      'spit_blob': 1160766804,
      'spit_splat': 92207588,
      'web_shot': 181144136,
      'web_left': 1390609272,
      'spore_cloud': 537826628,
      'roar_ring': 220801660,
      'stomp_stones': 1280943012,
      'drain_life': 1133903572,
      'dive_dust': 1294000576,
      'junk_sparks': 932838592,
      'junk_sparks_heavy': 1721017732,
      'exhaust_puff': 871830740,
      'exhaust_belch': 2129482872,
      'exhaust_chug': 1045774336,
      'steam_burst': 686973408,
      'steam_leak': 807279928,
      'steam_blowout': 112274700,
      'oil_spurt': 15424804,
      'oil_gush': 2119470740,
      'oil_splat_round': 131559156,
      'oil_splat_streak': 443102216,
      'oil_splat_drips': 1439945984,
      'bolts_burst': 1245468908,
      'bolts_shower': 1225226268,
      'bolts_drop': 1595269668,
      'rust_puff': 957397828,
      'rust_cloud': 619913920,
      'rust_fall': 1805132184,
      'shadow_mist': 532413316,
      'vape_fire_small': 1337445884,
      'vape_ice_small': 1165708084,
      'vape_lightning_small': 1344611020,
      'vape_wind_small': 513883124,
      'vape_earth_small': 472456960,
      'vape_water_small': 173292312,
      'vape_holy_small': 1824664300,
      'vape_dark_small': 1518178920,
      'rain_heavy': 427299052,
      'blizzard': 1807687356,
      'ash_fall': 1116321536,
      'fog_drift': 1497460404,
      'gun_flash_ball': 285627975,
      'gun_flash_tongue': 228839671,
      'gun_flash_jets': 1758029860,
      'gun_flash_split': 1034150814,
      'gun_flash_hook': 1831231782,
      'gun_flash_star': 358692496,
      'gun_flash_wide': 96524178,
      'gun_flash_behind': 961289502,
      'gun_smoke_puff': 933889288,
      'gun_smoke_thread': 1272182283,
      'gun_smoke_ring': 787218977,
      'gun_mist': 1391785436,
      'gun_ground_light': 822031712,
      'gun_electric_flash': 1184977721,
      'gun_electric_shot': 1157965310,
      'gun_electric_fly': 683797977,
      'gun_electric_hit': 887074992,
      'gun_fire_flash': 1155698400,
      'gun_fire_shot': 1792178565,
      'gun_fire_fly': 8695248,
      'gun_fire_hit': 889219488,
      'gun_poison_flash': 176714042,
      'gun_poison_shot': 474289412,
      'gun_poison_fly': 267166921,
      'gun_poison_hit': 14387962,
      'coat_embers': 904002617,
      'coat_drips': 729491149,
      'mouth_froth': 2016748635,
      'coat_spores': 374928228,
      'coat_sparks': 912847658,
      'coat_motes': 1546004239,
      'mouth_drool': 160535690,
      'washer_jet': 1003059258,
      'washer_splash': 639581731,
      'cast_circle_flat': 142648516,
      'cast_circle_rise': 1887204396,
      'tears_light': 926835949,
      'tears_heavy': 30921729,
      'tears_fountain': 1587008187,
      'boost_arrow': 5964388,
      'washer_drops': 1441158123,
      'blast_row_centre': 343288345,
      'blast_row_arm': 1446249405,
      'blast_row_end': 1503930571,
      // (The further catching effects.)
      'catch_pixels': 278863744,
      'catch_pixel_stream': 918859332,
      'catch_in_blink': 34524404,
      'catch_scribble': 1640695968,
      'catch_scrawl_line': 313920000,
      'catch_pool': 117102336,
      'catch_hands': 1358317888,
      'catch_in_gulp': 919239208,
      'catch_moths': 2091776284,
      'catch_moth_flight': 1621715456,
      'catch_in_sip': 1444815696,
      'catch_drips': 160172740,
      'catch_wick': 977772816,
      'catch_in_snuff': 496945356,
      'catch_embers': 312743316,
      'catch_scrap': 238547436,
      'catch_cards': 1812247104,
      'catch_card_stream': 1104081080,
      'catch_in_cards': 1722242572,
      'catch_grooves': 442013692,
      'catch_threads': 1443833412,
      'catch_thread_run': 1547661420,
      'catch_cracks': 590985104,
      'catch_sliver': 931909884,
      'catch_eyes': 1964680036,
      'catch_eye': 867153880,
      'catch_static': 2124127116,
      'catch_static_run': 864442088,
      'catch_in_line': 1005262212,
      'catch_spray': 4664000,
      'catch_bubble': 29165644,
      'catch_in_pop': 1921018608,
      'catch_webs': 2079933120,
      'catch_in_web': 1509493584,
      'catch_spiral': 1653604784,
      'catch_spiral_small': 497242820,
      'catch_sandfall': 262822756,
      'catch_grains': 1113105168,
      'catch_smoke_hoop': 1345568636,
      'catch_coal': 1420337872,
      'catch_seeds': 660414052,
      'catch_seed_float': 1335670508,
      'catch_flurry': 1297498552,
      'catch_shock': 48241884,
      'catch_fumes': 1372041448,
      'catch_glob': 635334096,
      'catch_gust': 1829215236,
      'catch_feather_fall': 1357210336,
      'catch_crystals': 145796,
      'catch_in_gem': 1753890156,
      'catch_wisps': 1724759764,
      'catch_wisp_flame': 573458136,
      'catch_scales': 1170163140,
      'catch_scale_run': 492689356,
      'catch_cogs': 1003348452,
      'catch_cog_roll': 1154394160,
      'catch_confetti': 1234325828,
      'catch_fireflies': 576901672,
      'catch_firefly_run': 162114968,
      'catch_glitch': 911657532,
      'catch_sign_run': 1039078492,
      'catch_strings': 582249328,
      'catch_in_flake': 277435096,
      'catch_in_thud': 334213428,
      'catch_whirlpool': 205050520,
      // (The first ones.)
      'catch_mote': 2077058340,
      'catch_wisp': 157253284,
      'catch_twinkle': 980863374,
      'catch_flash': 1000439473,
      'catch_specks': 2005449219,
      'catch_puff': 702857748,
      'catch_rings': 1255792546,
      'catch_shards': 37473131,
      'catch_rocks': 1220477939,
      'catch_flames': 184448389,
      'catch_splash': 751962886,
      'catch_bolts': 1728586501,
      'catch_leaves': 200649148,
      'catch_whirl': 693940123,
      'catch_dust': 2000149520,
      'catch_bubbles': 782693529,
      'catch_swarm': 828613994,
      'catch_pillar': 1634310383,
      'catch_gather': 130882191,
      'catch_smoke_ring': 381710885,
      'catch_flare': 1857685904,
      'catch_glow': 709245579,
      'catch_fire_pop': 745629290,
      'catch_impact': 948474279,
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
