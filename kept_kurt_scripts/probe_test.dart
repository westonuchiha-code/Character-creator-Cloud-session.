import 'dart:io';
import 'package:character_kit/facet.dart';
import 'package:engine3d/engine3d.dart';
import 'package:engine3d/flush_check.dart';
import 'package:flutter_test/flutter_test.dart';
import 'dart:typed_data';

int fnv(Iterable<int> b, [int h = 0x4bf29ce484222325]) {
  for (final x in b) { h = ((h ^ x) * 0x100000001b3); }
  return h;
}
String sum(WeaponModel m) {
  var h = fnv(Float32List.fromList(m.mesh.positions.toList()).buffer.asUint8List());
  h = fnv(m.mesh.indices, h);
  h = fnv(Float32List.fromList(m.mesh.uvs!.toList()).buffer.asUint8List(), h);
  h = fnv(Float32List.fromList(m.mesh.sortOffsets!.toList()).buffer.asUint8List(), h);
  h = fnv(m.page, h);
  return h.toRadixString(16);
}
Map<String, double> cop(WeaponModel m) {
  final root = Node();
  final by = <int, List<int>>{};
  for (var t = 0; t < m.triangleCount; t++) {
    (by[m.trianglePieces[t]] ??= []).addAll(m.mesh.indices.sublist(t*3, t*3+3));
  }
  by.forEach((p, idx) => root.add(Node(name: '${m.pieces[p]}', mesh: Mesh(positions: m.mesh.positions, normals: m.mesh.normals, uvs: m.mesh.uvs, indices: Uint32List.fromList(idx)), material: Surface(lit: false))));
  return {for (final e in coplanarLayers(root).entries) e.key: (e.value * 1e4)};
}
String f(Map<String, double> m) => m.entries.map((e) => '${e.key}=${e.value.toStringAsFixed(2)}').join('; ');
void main() {
  test('probe', () {
    final o = StringBuffer(), c = StringBuffer();
    for (final t in weaponTypes) {
      for (final w in t.colourways) {
        final m = buildWeaponModel(WeaponDesign(t.id, w.id))!;
        c.writeln('${t.id}\t${w.id}\t${m.triangleCount}\t${sum(m)}');
      }
      o.writeln('${t.id}: ${f(cop(buildWeaponModel(WeaponDesign(t.id))!))}');
    }
    // every brush part on every brush, faces apart
    for (final t in weaponTypesOf(WeaponKind.brush)) {
      for (final s in weaponSlotsOf(WeaponKind.brush)) {
        for (final p in weaponPartsOf(s)) {
          final m = buildWeaponModel(WeaponDesign(t.id).withPart(p))!;
          c.writeln('${t.id}/${s.name}=${p.id}\t\t${m.triangleCount}\t${sum(m)}');
        }
      }
    }
    // faces: every brush x size of face x head size
    final slot = WeaponSlot.brushFace;
    for (final p in weaponPartsOf(slot).skip(1)) {
      var hits = 0;
      final worst = <String, (double, String)>{};
      for (final t in weaponTypesOf(WeaponKind.brush).where((t) => ['flatBrush', 'mopStaff', 'houseBrush'].contains(t.id))) {
       for (final fe in weaponPartsOf(WeaponSlot.ferrule)) {
        for (final k in [0.6, 0.8, 1.0, 1.15, 1.3, 1.45, 1.6]) {
         for (final hs in [null, 0.5, 1.0, 2.0, 4.0]) {
          var d = WeaponDesign(t.id).withPart(p).withPart(fe);
          d = d.withOption(slot, p.options.first, k);
          final br = d.partAt(WeaponSlot.bristles)!;
         for (final bb in weaponPartsOf(WeaponSlot.bristles)) {
          d = d.withPart(bb);
          if (hs != null) d = d.withOption(WeaponSlot.bristles, br.options.first, hs);
          cop(buildWeaponModel(d)!).forEach((n, a) {
            if (n.contains('brushFace') && a > 0.05) hits++;
            if (a > (worst[n]?.$1 ?? 0)) worst[n] = (a, '${t.id} ${fe.id} ${bb.id} face $k head $hs');
          });
         }}
        }
       }
      }
      o.writeln('hits $hits');
      o.writeln('== face ${p.id}');
      worst.forEach((n, a) => o.writeln('   $n ${a.$1.toStringAsFixed(3)} cm2 at ${a.$2}'));
    }
    final tag = Platform.environment['TAG'];
    File('/tmp/claude-0/s/954265419635/scratchpad/cop_$tag.txt').writeAsStringSync('$o');
    File('/tmp/claude-0/s/954265419635/scratchpad/sums_$tag.txt').writeAsStringSync('$c');
  }, timeout: const Timeout(Duration(minutes: 20)));
}
