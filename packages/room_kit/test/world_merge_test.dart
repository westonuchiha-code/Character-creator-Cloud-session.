// A tile's plain meshes that share a material, as one mesh each
// (WORLD_FORMAT.md, "One mesh for a material"; worldTileMerged). Read
// back against the same world with every mesh on its own node: a merged
// mesh is its nodes' meshes one after the other, corner for corner (the
// same places in the tile, normals, picture places and the very same
// colours, by day and at night); every other mesh is as it was; what a
// game finds, switches or draws in order is never merged.
import 'dart:typed_data';

import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';

import 'world_files.dart';

Uint8List _list(Map<String, Object?> json, Uint8List bin, int accessor) {
  final a = (json['accessors']! as List)[accessor] as Map;
  final v = (json['bufferViews']! as List)[a['bufferView'] as int] as Map;
  final from = (v['byteOffset'] as int? ?? 0) + (a['byteOffset'] as int? ?? 0);
  final size =
      const {5123: 2, 5125: 4, 5126: 4}[a['componentType']]! *
      const {'SCALAR': 1, 'VEC2': 2, 'VEC3': 3, 'VEC4': 4}[a['type']]! *
      (a['count'] as int);
  return Uint8List.fromList(Uint8List.sublistView(bin, from, from + size));
}

/// A file's nodes with a mesh, by their index: the node, its place in
/// the tile, whether it is hidden, and its mesh's lists.
class _File {
  _File(Uint8List glb) {
    final (j, bin) = worldGlbParts(glb);
    json = j;
    nodes = (j['nodes']! as List).cast<Map>();
    final meshes = (j['meshes']! as List).cast<Map>();
    materials = (j['materials']! as List).cast<Map>();
    root =
        (((j['scenes']! as List)[j['scene']! as int] as Map)['nodes']! as List)
                .first
            as int;
    void walk(int i, Matrix4 parent, bool hidden) {
      final n = nodes[i];
      var m = parent;
      if (i != root) {
        final t = (n['translation'] as List?)?.cast<num>();
        final r = (n['rotation'] as List?)?.cast<num>();
        m =
            parent *
            Matrix4.compose(
              t == null
                  ? Vector3.zero()
                  : Vector3(t[0].toDouble(), t[1].toDouble(), t[2].toDouble()),
              r == null
                  ? Quaternion.identity()
                  : Quaternion(
                      r[0].toDouble(),
                      r[1].toDouble(),
                      r[2].toDouble(),
                      r[3].toDouble(),
                    ),
              Vector3.all(1),
            );
      }
      final off = hidden || (n['extras'] as Map?)?['visible'] == false;
      at[i] = m;
      this.hidden[i] = off;
      if (n['mesh'] case final int k) {
        final p = (meshes[k]['primitives']! as List).single as Map;
        final a = p['attributes']! as Map;
        final ia = p['indices']! as int;
        final ib = _list(j, bin, ia);
        lists[i] = (
          Float32List.sublistView(_list(j, bin, a['POSITION'] as int)),
          Float32List.sublistView(_list(j, bin, a['NORMAL'] as int)),
          _list(j, bin, a['TEXCOORD_0'] as int),
          _list(j, bin, a['COLOR_0'] as int),
          ((j['accessors']! as List)[ia] as Map)['componentType'] == 5125
              ? Uint32List.sublistView(ib)
              : Uint16List.sublistView(ib),
          p['material']! as int,
        );
      }
      for (final c in ((n['children'] as List?) ?? const []).cast<int>()) {
        walk(c, m, off);
      }
    }

    walk(root, Matrix4.identity(), false);
  }
  late final Map<String, Object?> json;
  late final List<Map> nodes, materials;
  late final int root;
  final at = <int, Matrix4>{};
  final hidden = <int, bool>{};
  final lists =
      <int, (Float32List, Float32List, Uint8List, Uint8List, List<int>, int)>{};

  int get draws => lists.keys.where((i) => !hidden[i]!).length;
}

void main() {
  final town = withTimeOfDay(
    roomSamples.firstWhere((s) => s.name == 'Town streets'),
    DayTime.day,
  );
  late WorldFiles plain, merged;
  setUpAll(() {
    plain = WorldFiles(town, tileSize: 32, times: ['night']);
    merged = WorldFiles(town, tileSize: 32, times: ['night'], merge: true);
  });

  test('a merged mesh is its nodes\' meshes, the rest are as they were', () {
    var before = 0, after = 0, turned = 0, into = 0, members = 0;
    for (final t in plain.tiles) {
      final id = t['id']! as String;
      for (final time in const [null, 'night']) {
        _File at(WorldFiles w) => _File(
          time == null
              ? w.glb(id)
              : worldTileAt(w.glb(id), w.files['tiles/$id.$time.glb']!),
        );
        final a = at(plain), b = at(merged);
        final why = '$id $time';
        // (Every node there was is there still, under its name.)
        expect(b.nodes.length, greaterThanOrEqualTo(a.nodes.length));
        final byMerged = <String, List<int>>{};
        for (var i = 0; i < a.nodes.length; i++) {
          final n = a.nodes[i], m = b.nodes[i];
          expect(m['name'], n['name'], reason: why);
          expect(m['translation'], n['translation'], reason: why);
          expect(m['rotation'], n['rotation'], reason: why);
          if (i == a.root) {
            // (The merged nodes are the root's last children.)
            expect(
              (m['children'] as List).take((n['children'] as List).length),
              n['children'],
              reason: why,
            );
          } else {
            expect(m['children'], n['children'], reason: why);
          }
          final to = (m['extras'] as Map?)?['mergedInto'];
          if (!a.lists.containsKey(i)) {
            expect(b.lists.containsKey(i), isFalse, reason: why);
            if (n['extras'] is! Map ||
                !(n['extras'] as Map).containsKey('tile')) {
              expect(m['extras'], n['extras'], reason: why);
            }
            continue;
          }
          if (to == null) {
            // (As it was: its data and its very lists.)
            expect(m['extras'], n['extras'], reason: '$why ${n['name']}');
            final (p, nn, uv, c, ix, mat) = a.lists[i]!;
            final (p2, n2, uv2, c2, ix2, mat2) = b.lists[i]!;
            expect(p2, p, reason: why);
            expect(n2, nn, reason: why);
            expect(uv2, uv, reason: why);
            expect(c2, c, reason: why);
            expect(ix2, ix, reason: why);
            expect(b.materials[mat2]['name'], a.materials[mat]['name']);
            continue;
          }
          // (Merged: it had no data of its own, was shown, and its
          // material is not see-through.)
          expect(b.lists.containsKey(i), isFalse, reason: why);
          expect(n['extras'], isNull, reason: '$why ${n['name']}');
          expect(n['extensions'], isNull, reason: why);
          expect(a.hidden[i], isFalse, reason: why);
          final material = a.materials[a.lists[i]!.$6];
          expect(material['alphaMode'], isNull, reason: why);
          (byMerged[to as String] ??= []).add(i);
        }
        final names = (b.json['extras']! as Map)['merged'] as List? ?? const [];
        expect(byMerged.keys.toSet(), names.toSet(), reason: why);
        for (var i = a.nodes.length; i < b.nodes.length; i++) {
          final m = b.nodes[i];
          final from = byMerged[m['name']]!;
          expect(from.length, greaterThan(1), reason: why);
          expect((m['extras']! as Map)['nodes'], from.length);
          final (p, nn, uv, c, ix, mat) = b.lists[i]!;
          expect(
            (m['extras']! as Map)['material'],
            b.materials[mat]['name'],
            reason: why,
          );
          var v = 0, k = 0;
          final uvs = BytesBuilder(), cols = BytesBuilder();
          for (final j in from) {
            final (p0, n0, uv0, c0, ix0, mat0) = a.lists[j]!;
            expect(a.materials[mat0]['name'], b.materials[mat]['name']);
            final m4 = a.at[j]!;
            final turn = m4.getRotation();
            final still = m4.isIdentity();
            if (!still) turned++;
            for (var q = 0; q + 2 < p0.length; q += 3) {
              final w = m4.transformed3(Vector3(p0[q], p0[q + 1], p0[q + 2]));
              final d = turn.transformed(Vector3(n0[q], n0[q + 1], n0[q + 2]));
              final o = v * 3 + q;
              for (final (x, want, wantN) in [
                (0, w.x, d.x),
                (1, w.y, d.y),
                (2, w.z, d.z),
              ]) {
                if (still) {
                  if (p[o + x] != p0[q + x] || nn[o + x] != n0[q + x]) {
                    fail('$why: a corner of ${a.nodes[j]['name']} moved');
                  }
                } else if ((p[o + x] - want).abs() > 1e-4 ||
                    (nn[o + x] - wantN).abs() > 1e-5) {
                  fail('$why: a corner of ${a.nodes[j]['name']} is elsewhere');
                }
              }
            }
            for (final x in ix0) {
              if (ix[k++] != v + x) fail('$why: a triangle\'s corners');
            }
            v += p0.length ~/ 3;
            uvs.add(uv0);
            cols.add(c0);
            members++;
          }
          expect(ix.length, k, reason: why);
          expect(p.length, v * 3, reason: why);
          // (The very same picture places and colours.)
          expect(uv, uvs.toBytes(), reason: why);
          expect(c, cols.toBytes(), reason: why);
          into++;
        }
        expect(
          (b.json['extras']! as Map)['triangles'],
          (a.json['extras']! as Map)['triangles'],
        );
        if (time == null) {
          before += a.draws;
          after += b.draws;
          // (No more meshes shown than before, no fewer than materials.)
          expect(b.draws, lessThanOrEqualTo(a.draws));
          expect(
            b.draws,
            greaterThanOrEqualTo(
              {
                for (final e in b.lists.entries)
                  if (!b.hidden[e.key]!) e.value.$6,
              }.length,
            ),
          );
        }
      }
    }
    // ignore: avoid_print
    print(
      'meshes shown in all tiles: $before, merged: $after '
      '($members meshes into $into, $turned of them placed or turned)',
    );
    expect(after, lessThan(before));
    expect(into, greaterThan(10));
  });
}
