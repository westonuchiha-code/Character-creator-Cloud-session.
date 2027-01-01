import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'package:character_creator/src/cars/car_controller.dart';
import 'package:character_creator/src/cars/car_render.dart';
import 'package:character_creator/src/catalog.dart' show Shuffle;
import 'package:character_creator/src/controller.dart';
import 'package:character_creator/src/items/item_controller.dart';
import 'package:character_creator/src/items/item_render.dart';
import 'package:character_creator/src/monsters/monster_controller.dart';
import 'package:character_creator/src/monsters/monster_render.dart';
import 'package:character_creator/src/render.dart';
import 'package:character_creator/src/rides/ride_controller.dart';
import 'package:character_creator/src/rides/ride_render.dart';
import 'package:character_creator/src/vehicles/vehicle_controller.dart';
import 'package:character_creator/src/vehicles/vehicle_render.dart';
import 'package:character_creator/src/weapons/weapon_controller.dart';
import 'package:character_kit/facet.dart';
import 'package:car_kit/car_kit.dart';
import 'package:item_kit/item_kit.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as im;
import 'package:monster_kit/monster_kit.dart';
import 'package:ride_kit/ride_kit.dart';
import 'package:vehicle_kit/vehicle_kit.dart';

const which = String.fromEnvironment('WHICH');
const secs = int.fromEnvironment('SECS', defaultValue: 40);
const seed0 = int.fromEnvironment('SEED', defaultValue: 1);

/// Problems of a .glb.
Set<String> check(Uint8List b, {double maxSize = 12}) {
  final out = <String>{};
  final v = ByteData.sublistView(b);
  final jl = v.getUint32(12, Endian.little);
  final j = jsonDecode(utf8.decode(b.sublist(20, 20 + jl))) as Map;
  final at = 20 + jl + 8;
  final views = (j['bufferViews'] ?? []) as List, acc = (j['accessors'] ?? []) as List;
  List<double> read(int i) {
    final a = acc[i] as Map;
    final n = {'SCALAR': 1, 'VEC2': 2, 'VEC3': 3, 'VEC4': 4, 'MAT4': 16}[a['type']]!;
    final ct = a['componentType'] as int, sz = {5120: 1, 5121: 1, 5122: 2, 5123: 2, 5125: 4, 5126: 4}[ct]!;
    if (a['bufferView'] == null) return List.filled(n * (a['count'] as int), 0);
    final bv = views[a['bufferView'] as int] as Map;
    final o = at + ((bv['byteOffset'] ?? 0) as int) + ((a['byteOffset'] ?? 0) as int);
    final st = (bv['byteStride'] ?? n * sz) as int;
    final c = a['count'] as int;
    if ((a['byteOffset'] ?? 0) + st * (c - 1) + n * sz > (bv['byteLength'] as int)) out.add('accessor past its view');
    return [
      for (var k = 0; k < c; k++)
        for (var m = 0; m < n; m++)
          switch (ct) {
            5126 => v.getFloat32(o + k * st + m * 4, Endian.little),
            5125 => v.getUint32(o + k * st + m * 4, Endian.little).toDouble(),
            5123 => v.getUint16(o + k * st + m * 2, Endian.little).toDouble(),
            5121 => v.getUint8(o + k * st + m).toDouble(),
            _ => 0,
          },
    ];
  }
  final nodes = (j['nodes'] ?? []) as List;
  for (final n in nodes) {
    for (final k in ['translation', 'rotation', 'scale', 'matrix']) {
      for (final x in (n[k] ?? []) as List) if (!(x as num).isFinite) out.add('node $k not finite');
    }
    if (n['rotation'] case final List q) {
      final l = q.fold<double>(0, (s, x) => s + x * x);
      if ((l - 1).abs() > .01) out.add('rotation not unit $l');
    }
  }
  final imgs = (j['images'] ?? []) as List;
  for (final i in imgs) {
    if (i['bufferView'] == null) { out.add('image without bytes'); continue; }
    final bv = views[i['bufferView'] as int] as Map;
    final o = at + ((bv['byteOffset'] ?? 0) as int);
    final p = im.decodePng(b.sublist(o, o + (bv['byteLength'] as int)));
    if (p == null || p.width < 1) out.add('image does not decode');
    else if (p.width & (p.width - 1) != 0 || p.height & (p.height - 1) != 0) out.add('image ${p.width}x${p.height}');
  }
  final tex = (j['textures'] ?? []) as List;
  for (final t in tex) if (t['source'] is! int || t['source'] >= imgs.length) out.add('texture without image');
  final mats = (j['materials'] ?? []) as List;
  for (final m in mats) {
    final t = m['pbrMetallicRoughness']?['baseColorTexture']?['index'];
    if (t != null && t >= tex.length) out.add('material without texture');
  }
  var tris = 0;
  for (final m in (j['meshes'] ?? []) as List) {
    for (final p in m['primitives'] as List) {
      final at = p['attributes'] as Map;
      final pos = read(at['POSITION'] as int);
      final n = pos.length ~/ 3;
      if (n == 0) out.add('empty mesh ${m['name']}');
      for (final x in pos) {
        if (!x.isFinite) { out.add('POSITION not finite ${m['name']}'); break; }
        if (x.abs() > maxSize) { out.add('POSITION $x ${m['name']}'); break; }
      }
      for (final e in at.entries) {
        final d = read(e.value as int);
        final c = (acc[e.value as int] as Map)['count'];
        if (c != n) out.add('${e.key} count');
        if (d.any((x) => !x.isFinite)) out.add('${e.key} not finite ${m['name']}');
        if (e.key == 'NORMAL') {
          for (var k = 0; k < d.length; k += 3) {
            final l = math.sqrt(d[k] * d[k] + d[k + 1] * d[k + 1] + d[k + 2] * d[k + 2]);
            if ((l - 1).abs() > .02) { out.add('normal length ${l.toStringAsFixed(1)} ${m['name']}'); break; }
          }
        }
        if (e.key == 'WEIGHTS_0') {
          for (var k = 0; k < d.length; k += 4) {
            final l = d[k] + d[k + 1] + d[k + 2] + d[k + 3];
            final f = (acc[e.value as int]['componentType'] == 5121) ? 255 : (acc[e.value as int]['componentType'] == 5123 ? 65535 : 1);
            if ((l / f - 1).abs() > .02) { out.add('weights $l ${m['name']}'); break; }
          }
        }
      }
      if (p['indices'] != null) {
        final ix = read(p['indices'] as int);
        tris += ix.length ~/ 3;
        if (ix.any((x) => x >= n)) out.add('index past vertices');
        if (ix.length % 3 != 0) out.add('indices not triangles');
      } else tris += n ~/ 3;
      if (p['material'] != null && p['material'] >= mats.length) out.add('no such material');
    }
  }
  if (tris == 0) out.add('no triangles');
  final names = <String>{};
  for (final a in (j['animations'] ?? []) as List) {
    if (!names.add('${a['name']}')) out.add('two clips ${a['name']}');
    for (final s in a['samplers'] as List) {
      final t = read(s['input'] as int), o = read(s['output'] as int);
      if (t.any((x) => !x.isFinite) || o.any((x) => !x.isFinite)) out.add('clip ${a['name']} not finite');
      for (var k = 1; k < t.length; k++) if (t[k] <= t[k - 1]) { out.add('clip ${a['name']} times'); break; }
    }
  }
  if (b.length > 40 << 20) out.add('size ${b.length >> 20} MB');
  return out;
}

void main() {
  test('fuzz $which', () {
    final r = math.Random(seed0);
    final bad = <String, (int, String)>{};
    void note(String what, Object? d) {
      final was = bad[what];
      bad[what] = ((was?.$1 ?? 0) + 1, was?.$2 ?? jsonEncode(d));
    }
    final dynamic c = switch (which) {
      'items' => ItemController(), 'weapons' => WeaponController(), 'monsters' => MonsterController(),
      'vehicles' => VehicleController(), 'cars' => CarController(), 'rides' => RideController(), _ => CreatorController(),
    };
    final sw = Stopwatch()..start();
    var n = 0, bytes = 0, big = 0;
    while (sw.elapsed.inSeconds < secs) {
      n++;
      switch (which) {
        case 'items':
          if (n % 4 == 1) c.load(gameItemPresets[r.nextInt(gameItemPresets.length)]);
          c.randomise(null);
        case 'weapons':
          c.randomise(all: true); c.randomiseParts();
          for (final s in weaponSlotsOf(c.type.kind)) c.randomiseOptions(s, (_) => true);
        case 'monsters':
          final ts = [for (final t in MonsterKit.types.values) ...t.presets]; if (n % 3 == 1) c.load(ts[r.nextInt(ts.length)]);
          c.randomise(null);
        case 'cars':
          c.load(CarKit.presets[r.nextInt(CarKit.presets.length)]);
          c.randomise(null); if (n.isEven) c.randomise([carDamageArea]);
        case 'character': c.randomise(Shuffle.all);
        default: c.randomise(null);
      }
      final dynamic d = c.design;
      final Map<String, Object?> json = (d.toJson() as Map).cast();
      try {
        final text = jsonEncode(json);
        final dynamic back = switch (which) {
          'items' => ItemKit.repair(GameItemDesign.fromJson(jsonDecode(text))), 'weapons' => WeaponDesign.fromJson(jsonDecode(text)),
          'monsters' => MonsterKit.repair(MonsterDesign.fromJson(jsonDecode(text))!), 'vehicles' => VehicleKit.repair(VehicleDesign.fromJson(jsonDecode(text))),
          'cars' => CarKit.repair(CarDesign.fromJson(jsonDecode(text))), 'rides' => RideKit.repair(ItemDesign.fromJson(jsonDecode(text))),
          _ => CharacterDesign.fromJson(jsonDecode(text)),
        };
        if (jsonEncode(back.toJson()) != text) note('design changes on load', json);
        final look = r.nextInt(FacetLook.values.length);
        final Uint8List glb = switch (which) {
          'items' => itemGlbJob((json, look)), 'weapons' => gearGlbJob((json, look))!,
          'monsters' => monsterGlbJob((json, look)), 'vehicles' => vehicleGlbJob((json, look)),
          'cars' => carGlbDamageJob((json, look, n % 3 == 0)), 'rides' => rideGlbJob((json, look, null)),
          _ => facetGlbJob((json, look)),
        };
        if (which == 'items') jsonDecode(itemSidecarJob((json, look)));
        if (which == 'vehicles') jsonDecode(vehicleSidecarJob((json, look)));
        bytes += glb.length; if (glb.length > big) big = glb.length;
        for (final x in check(glb)) note(x, json);
      } catch (e, st) {
        note('THREW ${'$e'.split('\n').first} ${'$st'.split('\n').where((l) => l.contains('package:')).take(3).join(' < ')}', json);
      }
    }
    final s = StringBuffer('$which n=$n mean=${bytes ~/ n ~/ 1024}K max=${big ~/ 1024}K\n');
    for (final e in bad.entries) s.writeln('${e.value.$1}x ${e.key}\n    ${e.value.$2.substring(0, math.min(500, e.value.$2.length))}');
    File('/tmp/claude-0/s/106461917821/scratchpad/walk/fuzz_$which.txt').writeAsStringSync('$s');
  }, timeout: const Timeout(Duration(minutes: 10)));
}
