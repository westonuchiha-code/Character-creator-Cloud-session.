// The mouth (EXPORTS.md, "In the mouth"): a slice of toast put on the
// `mouth` node of a character's exported file, on every head: it is held
// by its edge between the lips, clear of the nose and chin, the size it
// is in the hand, and goes with the head.
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:character_creator/src/realistic/realistic_jobs.dart';
import 'package:character_creator/src/render.dart';
import 'package:character_kit/facet.dart';
import 'package:character_kit/realistic.dart';
import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';

import 'equip_fit_common.dart' show equipBases, expectNoneOnRegular;
import 'mouth_common.dart';

/// The corners and triangles of [glb]'s primitives that wear [material]
/// (null: all), as written (a character's stand as at rest).
List<Vector3> _corners(Uint8List glb, [String? material]) {
  final j = glbJson(glb)!;
  final d = ByteData.sublistView(glb);
  final bin = 28 + d.getUint32(12, Endian.little);
  final materials = (j['materials'] as List).cast<Map>();
  final accessors = (j['accessors'] as List).cast<Map>();
  final views = (j['bufferViews'] as List).cast<Map>();
  final out = <Vector3>[];
  for (final m in (j['meshes'] as List).cast<Map>()) {
    for (final p in (m['primitives'] as List).cast<Map>()) {
      if (material != null &&
          materials[p['material'] as int]['name'] != material) {
        continue;
      }
      (int, int) at(int a) {
        final v = views[accessors[a]['bufferView'] as int];
        return (
          bin +
              ((v['byteOffset'] as int?) ?? 0) +
              ((accessors[a]['byteOffset'] as int?) ?? 0),
          (v['byteStride'] as int?) ?? 0,
        );
      }

      final pos = (p['attributes'] as Map)['POSITION'] as int;
      expect(accessors[pos]['componentType'], 5126);
      final (from, stride) = at(pos);
      Vector3 corner(int i) {
        final o = from + i * (stride == 0 ? 12 : stride);
        return Vector3(
          d.getFloat32(o, Endian.little),
          d.getFloat32(o + 4, Endian.little),
          d.getFloat32(o + 8, Endian.little),
        );
      }

      final idx = p['indices'] as int?;
      if (idx == null) {
        for (var i = 0; i < (accessors[pos]['count'] as int); i++) {
          out.add(corner(i));
        }
        continue;
      }
      final (io, _) = at(idx);
      final wide = accessors[idx]['componentType'] == 5125;
      for (var i = 0; i < (accessors[idx]['count'] as int); i++) {
        out.add(
          corner(
            wide
                ? d.getUint32(io + i * 4, Endian.little)
                : d.getUint16(io + i * 2, Endian.little),
          ),
        );
      }
    }
  }
  return out;
}

/// How far forward the skin [tris] stands at ([x], [y]) (null: none there).
double? _front(List<Vector3> tris, double x, double y) {
  double? best;
  for (var i = 0; i + 2 < tris.length; i += 3) {
    final a = tris[i], b = tris[i + 1], c = tris[i + 2];
    if (math.min(a.y, math.min(b.y, c.y)) > y ||
        math.max(a.y, math.max(b.y, c.y)) < y) {
      continue;
    }
    final det = (b.y - c.y) * (a.x - c.x) + (c.x - b.x) * (a.y - c.y);
    if (det.abs() < 1e-12) continue;
    final u = ((b.y - c.y) * (x - c.x) + (c.x - b.x) * (y - c.y)) / det;
    final v = ((c.y - a.y) * (x - c.x) + (a.x - c.x) * (y - c.y)) / det;
    if (u < -1e-6 || v < -1e-6 || u + v > 1 + 1e-6) continue;
    final z = u * a.z + v * b.z + (1 - u - v) * c.z;
    if (best == null || z > best) best = z;
  }
  return best;
}

/// What is wrong with the toast in [glb]'s mouth, as rows starting [name].
Future<List<String>> _wrong(String name, Uint8List glb) async {
  final out = <String>[];
  final node = nodeIn(glb, 'mouth'), extras = node['extras'] as Map;
  final hand = nodeIn(glb, 'grip_R')['extras'] as Map;
  if (extras['gearScale'] != hand['gearScale']) {
    out.add('$name: ${extras['gearScale']} in the mouth, not the hand\'s size');
  }
  final g = (extras['gearScale'] as num).toDouble();
  final json = glbJson(glb)!;
  final nodes = (json['nodes'] as List).cast<Map>();
  final me = nodes.indexWhere((n) => n['name'] == 'mouth');
  final parent = nodes.firstWhere(
    (n) => (n['children'] as List?)?.contains(me) ?? false,
  );
  expect(parent['name'], 'head', reason: name);
  expect((json['extras'] as Map)['attachPoints'], contains('mouth'));
  for (final a in (json['animations'] as List? ?? const []).cast<Map>()) {
    for (final c in (a['channels'] as List).cast<Map>()) {
      expect((c['target'] as Map)['node'], isNot(me), reason: name);
    }
  }
  final model = await loadGltfModel(glb);
  final skin = _corners(glb, 'face');
  expect(skin, isNotEmpty, reason: name);
  for (final kind in ['toast', 'toastBitten']) {
    final toast = plainGlb(kind, 'jam');
    final item = Node(name: 'toast');
    putInMouth(model.node, glb, item, toast);
    late Matrix4 at, mouth;
    model.node.visit(Matrix4.identity(), (n, m) {
      if (identical(n, item)) at = m.clone();
      if (n.name == 'mouth') mouth = m.clone();
    });
    final lips = mouth.getTranslation();
    final off = ((_front(skin, 0, lips.y) ?? -1) - lips.z).abs();
    if (off > 0.005) out.add('$name: mouth ${_mm(off)} off the face');
    // Its corners: how deep in the face, and how far along the slice from
    // the edge that is bitten.
    final bite = ((glbJson(toast)!['extras'] as Map)['bite'] as List)
        .cast<num>();
    var deep = 0.0, held = 0.0;
    for (final p in _corners(toast)) {
      final w = at.transformed3(p);
      final z = _front(skin, w.x, w.y);
      if (z == null || w.z > z || w.z < z - 0.1) continue;
      final d = z - w.z, along = (p.z - bite[2]).abs() * g;
      deep = math.max(deep, d);
      if (d > 0.002 && along > 0.03 * g) {
        out.add('$name: $kind ${_mm(d)} into the face ${_mm(along)} along');
      }
      if (p.x.abs() < 0.025) held = math.max(held, d);
    }
    if (deep > 0.018 * g) out.add('$name: $kind ${_mm(deep)} into the face');
    if (held < 0.002) out.add('$name: $kind only ${_mm(held)} in the mouth');
    model.node.visit(Matrix4.identity(), (n, _) {});
    _take(model.node, item);
  }
  return out;
}

String _mm(double m) => '${(m * 1000).toStringAsFixed(1)} mm';

void _take(Node root, Node item) {
  final all = <Node>[];
  root.visit(Matrix4.identity(), (n, _) => all.add(n));
  for (final n in all) {
    n.children.remove(item);
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('every anime head holds a slice of toast in its mouth', () async {
    final rows = <String>[];
    for (final (name, d) in [
      ...equipBases,
      for (final d in castDesigns) (d.name, d),
    ]) {
      rows.addAll(
        await _wrong(
          name,
          exportFacetGlb(
            FacetModel.build(d.toSpec()),
            faceSets: FaceSets.small,
          ),
        ),
      );
    }
    expectNoneOnRegular(rows.toSet().toList());
  }, timeout: const Timeout(Duration(minutes: 20)));

  test('every non-anime head does', () async {
    final rows = <String>[];
    for (var i = 0; i < RFaceArt.heads; i++) {
      final d = RealisticDesign.dressed(
        sex: i < RFaceArt.women ? RealisticSex.female : RealisticSex.male,
      ).copyWith(face: RFaceLook(head: i));
      rows.addAll(
        await _wrong(
          'non-anime head $i',
          realisticGlbJob((d.toJson(), const [], false, 64)),
        ),
      );
    }
    expect(rows, isEmpty, reason: rows.toSet().join('\n'));
  }, timeout: const Timeout(Duration(minutes: 20)));

  test('the exported file has the face that holds it, in every mood, and '
      'the toast goes with the head', () async {
    for (final glb in [
      facetGlbJob((junoDesign.toJson(), FacetLook.ps1.index)),
      realisticGlbJob((
        RealisticDesign.dressed(sex: RealisticSex.female).toJson(),
        const ['run'],
        true,
        64,
      )),
    ]) {
      final faces = ((glbJson(glb)!['extras'] as Map)['faces'] as Map);
      final face = (nodeIn(glb, 'mouth')['extras'] as Map)['face'] as String;
      final names = (faces['textures'] as Map).keys;
      expect(names, contains(face));
      for (final m in Mood.values) {
        expect(names, contains('mood_${m.name}_mouthE'));
      }
      final model = await loadGltfModel(glb);
      final toast = plainGlb('toast', 'plain'), item = Node(name: 'toast');
      putInMouth(model.node, glb, item, toast);
      Matrix4 inHead() {
        late Matrix4 at, head;
        model.node.visit(Matrix4.identity(), (n, m) {
          if (identical(n, item)) at = m.clone();
          if (n.name == 'head') head = m.clone();
        });
        return Matrix4.inverted(head) * at;
      }

      final rest = inHead();
      final run = model.animations['run']!;
      for (final t in [0.1, 0.3, 0.5]) {
        run.apply(t);
        final now = inHead();
        for (var i = 0; i < 16; i++) {
          expect(now.storage[i], closeTo(rest.storage[i], 1e-5));
        }
      }
    }
  }, timeout: const Timeout(Duration(minutes: 10)));

  test('a slice of toast tells a game how a mouth holds it', () {
    for (final kind in ['toast', 'toastBitten']) {
      for (final way in ['plain', 'butter', 'jam']) {
        final glb = plainGlb(kind, way);
        final e = glbJson(glb)!['extras'] as Map;
        expect(e['family'], 'food');
        expect(e['colourway'], way);
        expect(e['bitten'], kind == 'toastBitten');
        final m = e['inMouth'] as Map;
        expect(m['attach'], 'mouth');
        // Its `bite` node, laid on the mouth's, is the same place.
        final bite = nodeIn(glb, 'bite');
        expect((bite['extras'] as Map)['attach'], 'mouth');
        final q = (m['rotation'] as List).cast<num>();
        final b = (bite['rotation'] as List).cast<num>();
        final turn = Matrix4.compose(
          Vector3.zero(),
          Quaternion(
            q[0].toDouble(),
            q[1].toDouble(),
            q[2].toDouble(),
            q[3].toDouble(),
          ),
          Vector3.all(1),
        );
        final t = (bite['translation'] as List).cast<num>();
        final p = turn.transformed3(
          Vector3(t[0].toDouble(), t[1].toDouble(), t[2].toDouble()),
        );
        final at = (m['position'] as List).cast<num>();
        for (final (i, v) in [p.x, p.y, p.z].indexed) {
          expect(v + at[i], closeTo(0, 2e-4));
        }
        for (var i = 0; i < 3; i++) {
          expect(b[i], closeTo(-q[i], 1e-3));
        }
        // It hangs down out of the mouth, its spread side up.
        expect(
          turn.transformed3(Vector3(0, 0, -t[2].sign * 1.0)).y,
          lessThan(-0.3),
        );
        expect(turn.transformed3(Vector3(0, 1, 0)).y, greaterThan(0.5));
      }
    }
  });
}
