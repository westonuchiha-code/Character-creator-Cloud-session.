/// Skid marks on a room's grounds (skid_kit, master list step 10f): which
/// set of marks ([skidSets]) goes on each ground finish, and what a
/// room's .glb says about it (its extras' `skidMarks`, EXPORTS.md "Skid
/// marks"). The marks' pictures go beside the .glb (`<name>.skid_<set>.png`,
/// [skidAtlasPng]); a game draws them where its wheels go.
library;

import 'dart:convert';
import 'dart:typed_data';

import 'package:character_kit/facet.dart' show argbToPng;
import 'package:skid_kit/skid_kit.dart';

import 'design.dart';
import 'snow_ground.dart' show snowGroundIds;

/// The set of marks on each floor finish (null: none: soft floors a tyre
/// leaves nothing on). Every finish a floor or ground can have
/// is here (a test checks).
const groundSkidSets = <String, String?>{
  // Indoor floors: rubber on hard ones, nothing on soft ones.
  'oak': 'rubber',
  'walnut': 'rubber',
  'blueCarpet': null,
  'greyCarpet': null,
  'checker': 'rubber',
  'terracotta': 'rubber',
  'concrete': 'rubber',
  'marble': 'rubber',
  'palaceChecker': 'rubber',
  'skaterOak': 'rubber',
  'pkBathroom': 'rubber',
  'pkCarpet': null,
  'pkConcrete': 'rubber',
  'pkKitchen': 'rubber',
  'pkLinoleum': 'rubber',
  'pkRubber': 'rubber',
  'phEnamelTiles': 'rubber',
  'phRubberFloor': 'rubber',
  'phCarpetTiles': null,
  'phFoamMats': null,
  'phBoardFloor': 'rubber',
  // Outdoor ground.
  'grass': 'turf',
  'phMeadow': 'turf',
  'phGrass': 'turf',
  'paving': 'rubber',
  'asphalt': 'rubber',
  'phAsphalt': 'rubber',
  'phAsphaltGrey': 'rubber',
  'phPavement': 'rubber',
  'phConcrete': 'rubber',
  'phKerb': 'rubber',
  'phSlabs': 'rubber',
  'phPoolAqua': 'rubber',
  'phPoolCream': 'rubber',
  'phPoolCoral': 'rubber',
  'phDirt': 'mud',
  'phEarth': 'mud',
  'phMud': 'mud',
  'phLitter': 'mud',
  'phSand': 'sand',
  'phSandWhite': 'sand',
  'phSandCoral': 'sand',
  'phSandRipple': 'sand',
  'phSandWet': 'wetSand',
  'phGravel': 'gravel',
  'phStones': 'gravel',
  'phPebbles': 'gravel',
  // Dungeons.
  'dgCaveDirt': 'mud',
  'dgCaveScree': 'gravel',
  'dgRuinFlags': 'rubber',
  'dgRuinMoss': 'rubber',
  'dgSewerGrime': 'rubber',
  'dgFactoryConcrete': 'rubber',
  'dgFactoryCracked': 'rubber',
  'dgTreadPlate': 'rubber',
  // Winter.
  'snowFresh': 'snow',
  'snowPacked': 'snowPacked',
  'snowSlush': 'slush',
  'snowIce': 'ice',
  'snowIcyBrick': 'snowBrick',
  'snowCobbles': 'snowConcrete',
  // Dry country.
  'wlHardpan': 'mud',
  'wlPebbleSand': 'sand',
  'wlCracked': 'mud',
  'wlDryRock': 'gravel',
  'wlCobbles': 'rubber',
};

/// Roads: under snow they go to slush (snow_ground.dart), the rest to
/// snow.
const _roads = {'asphalt', 'phAsphalt', 'phAsphaltGrey'};

/// Red ground and wood, whose colour shows through thin snow.
const _reds = {'terracotta'};
const _woods = {'oak', 'walnut', 'skaterOak', 'phBoardFloor'};

/// How deep ([RoomDesign.snow]) snow lies before a tyre no longer reaches
/// the ground under it.
const deepSnow = 0.6;

/// The set of marks on ground [finish] in [d] (null: none): under snow
/// ([RoomDesign.snowy]) a road takes slush, as snow_ground.dart lays it;
/// other ground takes snow over what it is (skid_kit's snow.dart) or,
/// under deep snow, snow alone. The winter grounds keep their own.
String? roomGroundSkidSet(RoomDesign d, String finish) {
  final set = groundSkidSets[finish];
  if (set == null || !d.snowy || snowGroundIds.contains(finish)) return set;
  if (_roads.contains(finish)) return 'slush';
  if (d.snow >= deepSnow) return 'snow';
  return switch (set) {
    'turf' => 'snowGrass',
    'mud' => 'snowDirt',
    'sand' || 'wetSand' => 'snowSand',
    'gravel' => 'snowGravel',
    _ when _reds.contains(finish) => 'snowBrick',
    _ when _woods.contains(finish) => 'snowWood',
    _ => 'snowConcrete',
  };
}

/// The file beside a room's .glb holding set [id]'s marks: the .glb's
/// name with this in place of `.glb`.
String skidSuffix(String id) => '.skid_$id.png';

/// The file beside a room's .glb holding set [id]'s marks in blood
/// (skid_kit's blood.dart: every mark as a bloody tyre leaves it).
String skidBloodSuffix(String id) => '.skid_${id}_blood.png';

/// Room [d]'s `skidMarks` extras, for the materials it is drawn with
/// ([materials], the file's): the set on each of its grounds and ground
/// materials, its terrain's set at every point, each set's layout and
/// the marks' shared facts (skid_kit's [skidMarksInfo]).
Map<String, Object?> roomSkidMarks(RoomDesign d, Iterable<String> materials) {
  final grounds = <String, String?>{};
  final byMaterial = <String, String?>{};
  String? ground(String id) =>
      grounds.putIfAbsent(id, () => roomGroundSkidSet(d, id));
  for (final n in materials) {
    if (n == 'floor') {
      byMaterial[n] = ground(d.floor);
    } else if (n.startsWith('ground:') && !n.endsWith('~side')) {
      // (Wet, or in a lamp's pool, `<id>~wet`, `<id>~lit`: the same
      // ground, the same marks.)
      byMaterial[n] = ground(n.substring(7).split('~').first);
    } else if (n.startsWith('street:')) {
      // (Road paint and a slushy road: drawn over the road.)
      byMaterial[n] = d.snowy ? 'slush' : 'rubber';
    }
  }
  Map<String, Object?>? terrain;
  if (d.terrain case final t?) {
    final ids = [d.floor, ...t.grounds];
    // (At each point the ground painted heaviest: its index in `grounds`.)
    final rows = <String>[];
    for (var j = 0; j < t.nz; j++) {
      final row = StringBuffer();
      for (var i = 0; i < t.nx; i++) {
        var best = 0, most = -1;
        for (var g = -1; g < t.grounds.length; g++) {
          final w = t.weight(g, i, j);
          if (w > most) (best, most) = (g + 1, w);
        }
        row.write(best);
      }
      rows.add(row.toString());
    }
    terrain = {
      'grounds': [for (final id in ids) id],
      'sets': [for (final id in ids) ground(id)],
      'grid': rows,
    };
  }
  final used = {
    ...grounds.values.nonNulls,
    ...byMaterial.values.nonNulls,
  }.toList()..sort();
  return {
    ...skidMarksInfo(),
    'grounds': grounds,
    'materials': byMaterial,
    'terrain': ?terrain,
    'sets': {
      for (final id in used)
        id: {
          ...skidSetById(id)!.toJson(),
          'suffix': skidSuffix(id),
          // (The same marks in blood, a picture of their own.)
          'blood': {
            ...bloodJson(skidSetById(id)!),
            'suffix': skidBloodSuffix(id),
          },
        },
    },
  };
}

final _pngs = <String, Uint8List>{};

/// Set [id]'s marks as a PNG ([SkidSet.width] × [SkidSet.height],
/// straight alpha), made once and kept.
Uint8List skidAtlasPng(String id) => _pngs[id] ??= () {
  final set = skidSetById(id)!;
  return argbToPng(paintSkidAtlas(set), set.width, set.height);
}();

/// The files beside a room's [glb]: each set its `skidMarks` names, by
/// its suffix ([skidSuffix]).
Map<String, Uint8List> roomSkidCompanions(Uint8List glb) {
  final b = ByteData.sublistView(glb);
  final len = b.getUint32(12, Endian.little);
  final json = jsonDecode(utf8.decode(glb.sublist(20, 20 + len))) as Map;
  final skid = (json['extras'] as Map?)?['skidMarks'] as Map?;
  final sets = (skid?['sets'] as Map?)?.keys.cast<String>() ?? const [];
  return {
    for (final id in sets) ...{
      skidSuffix(id): skidAtlasPng(id),
      skidBloodSuffix(id): skidBloodAtlasPng(id),
    },
  };
}

final _bloodPngs = <String, Uint8List>{};

/// Set [id]'s marks in blood as a PNG ([bloodWidth] × [bloodHeight],
/// straight alpha), made once and kept.
Uint8List skidBloodAtlasPng(String id) => _bloodPngs[id] ??= () {
  final set = skidSetById(id)!;
  return argbToPng(paintSkidBloodAtlas(set), bloodWidth(set), bloodHeight(set));
}();
