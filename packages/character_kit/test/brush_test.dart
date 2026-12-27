// The paintbrushes (lib/src/facet/weapons_brush.dart) and the paint
// marks they leave (lib/src/facet/paint_marks.dart): every ready-made
// brush and every part draws in the right order (the limits of
// weapon_fit_test.dart), every handle is held by the fist, and what a
// game needs is in the exported files, read back here: the brush's .glb
// (its design, grip, paint tip, second hand's place, paint and marks)
// and the marks pack (masks, maps, ramps, the manifest).
//
//   flutter test test/brush_test.dart
import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:character_kit/facet.dart';
import 'package:character_kit/weapon_check.dart';
import 'package:engine3d/engine3d.dart';
import 'package:engine3d/flush_check.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;

Map<String, Object?> _json(Uint8List glb) {
  final bd = ByteData.sublistView(glb);
  expect(bd.getUint32(0, Endian.little), 0x46546C67, reason: 'glTF magic');
  final len = bd.getUint32(12, Endian.little);
  return jsonDecode(utf8.decode(glb.sublist(20, 20 + len)))
      as Map<String, Object?>;
}

/// [d] with every option of every part at [t] of its range (0 to 1).
WeaponDesign _allAt(WeaponDesign d, double t) {
  var out = d;
  for (final slot in weaponSlotsOf(WeaponKind.brush)) {
    for (final o in out.partAt(slot)!.options) {
      // (A material is left as it is: a clear one is its own case.)
      if (o.id == 'material') continue;
      final v = o.isChoice
          ? (t * (o.labels.length - 1)).roundToDouble()
          : o.min + (o.max - o.min) * t;
      out = out.withOption(slot, o, v);
    }
  }
  return out;
}

// weapon_fit_test.dart's limits for one weapon.
const _maxWrongPerFrame = 410.0, _maxVanish = 140;
const _maxFlicker = 760, _maxHoles = 250;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final types = weaponTypesOf(WeaponKind.brush);
  final slots = weaponSlotsOf(WeaponKind.brush);

  test('the brushes: parts, colourways, sizes', () {
    expect(types.length, greaterThanOrEqualTo(4));
    expect(slots.map((s) => s.name), [
      'bristles',
      'paint',
      'ferrule',
      'handle',
      'handleEnd',
      'brushFace',
      'charm',
    ]);
    final sizes = <BrushSize>{};
    for (final t in types) {
      expect(t.colourways.length, greaterThanOrEqualTo(4), reason: t.id);
      final d = WeaponDesign(t.id);
      final info = brushInfo(d)!;
      sizes.add(info.size);
      expect(buildWeaponModel(d)!.triangleCount, lessThanOrEqualTo(800));
      // Its length is the mesh's own (the hanging charm aside).
      final b = buildWeaponModel(
        d.withPart(weaponPart(WeaponSlot.charm, 'none')!),
      )!.mesh.bounds;
      expect(b[5] - b[2], closeTo(info.length, 0.006), reason: t.id);
      expect(b[5], closeTo(info.tip.z, 0.004), reason: t.id);
    }
    // A hand brush, a sword-length one and a staff among the ready-made.
    expect(sizes, BrushSize.values.toSet());
    expect(brushInfo(const WeaponDesign('shortSword')), isNull);
    // Every head leaves marks that exist.
    for (final p in weaponPartsOf(WeaponSlot.bristles)) {
      final d = WeaponDesign(types.first.id).withPart(p);
      final info = brushInfo(d)!;
      final marks = brushStrokes[info.stroke];
      expect(marks, isNotNull, reason: p.id);
      for (final kind in PaintMarkKind.values) {
        expect(marks![kind.name], isNotEmpty, reason: '${p.id} ${kind.name}');
        for (final id in marks[kind.name]!) {
          expect(paintMark(id)?.kind, kind, reason: '${p.id} $id');
        }
      }
    }
  });

  test('no brush is longer than the longest, whatever its options', () {
    final r = math.Random(3);
    T pick<T>(List<T> l) => l[r.nextInt(l.length)];
    for (var i = 0; i < 300; i++) {
      var d = WeaponDesign(pick(types).id);
      for (final slot in slots) {
        d = d.withPart(pick(weaponPartsOf(slot)));
      }
      d = _allAt(d, i < 60 ? 1 : r.nextDouble());
      final info = brushInfo(d)!;
      expect(info.length, lessThanOrEqualTo(brushLongest + 1e-6));
      final m = buildWeaponModel(d)!;
      expect(m.triangleCount, lessThanOrEqualTo(2000), reason: '${d.toJson()}');
    }
  });

  test('a size option makes its part bigger', () {
    double area(WeaponModel m, WeaponSlot slot) {
      final pos = m.mesh.positions, idx = m.mesh.indices;
      var sum = 0.0;
      for (var t = 0; t < m.triangleCount; t++) {
        if (m.pieces[m.trianglePieces[t]].slot != slot) continue;
        Vector3 v(int k) {
          final i = idx[t * 3 + k] * 3;
          return Vector3(pos[i], pos[i + 1], pos[i + 2]);
        }

        sum += (v(1) - v(0)).cross(v(2) - v(0)).length / 2;
      }
      return sum;
    }

    for (final slot in slots) {
      for (final part in weaponPartsOf(slot)) {
        for (final o in part.options) {
          if (o.material || o.isChoice || o.unit == WeaponUnit.count) continue;
          // (How far up the handle it is held, how much of the head is
          // in paint: no size.)
          if (o.id == 'hold' || o.id == 'amount') continue;
          final d = WeaponDesign(types.first.id).withPart(part);
          final lo = buildWeaponModel(d.withOption(slot, o, o.min))!;
          final hi = buildWeaponModel(d.withOption(slot, o, o.max))!;
          expect(
            area(hi, slot),
            greaterThan(area(lo, slot) * 1.001),
            reason: '${slot.name} ${part.id}: ${o.label}',
          );
        }
      }
    }
  });

  test('the fist holds every handle', () {
    // The fist is a closed mitt about 5 cm thick either way round the
    // grip and 5.5 cm long either way along it: the handle inside it
    // must be thinner than the mitt (or it shows through), and nothing
    // but the handle may be in there.
    const fist = 0.055, mitt = 0.05;
    for (final h in weaponPartsOf(WeaponSlot.handle)) {
      for (final e in weaponPartsOf(WeaponSlot.handleEnd)) {
        for (final head in weaponPartsOf(WeaponSlot.bristles)) {
          for (final t in const [0.0, 0.5, 1.0]) {
            final d = _allAt(
              WeaponDesign(types.first.id)
                  .withPart(h)
                  .withPart(e)
                  .withPart(head),
              t,
            );
            final why = '${h.id} ${e.id} ${head.id} at $t';
            final info = brushInfo(d)!;
            expect(
              info.gripRadius,
              lessThanOrEqualTo(brushGripMost),
              reason: why,
            );
            final m = buildWeaponModel(d)!;
            final pos = m.mesh.positions, idx = m.mesh.indices;
            var thickest = 0.0;
            for (var tri = 0; tri < m.triangleCount; tri++) {
              final slot = m.pieces[m.trianglePieces[tri]].slot;
              // (A face of the handle that passes through the fist: its
              // widest corner, wherever along it.)
              final zs = [
                for (var k = 0; k < 3; k++) pos[idx[tri * 3 + k] * 3 + 2],
              ];
              final inFist =
                  zs.reduce(math.min) <= fist && zs.reduce(math.max) >= -fist;
              for (var k = 0; k < 3; k++) {
                final v = idx[tri * 3 + k] * 3;
                final x = pos[v], y = pos[v + 1], z = pos[v + 2];
                if (slot == WeaponSlot.handle) {
                  if (inFist) {
                    thickest = math.max(thickest, math.sqrt(x * x + y * y));
                  }
                } else if (slot == WeaponSlot.handleEnd) {
                  expect(z, lessThan(-fist), reason: '$why: end in the fist');
                } else if (slot != WeaponSlot.charm) {
                  expect(z, greaterThan(fist), reason: '$why: ${slot?.name}');
                }
              }
            }
            expect(thickest, greaterThan(0.007), reason: why);
            expect(thickest, lessThan(mitt * 0.6), reason: why);
          }
        }
      }
    }
  });

  test('every brush and every part draws in the right order', () {
    final checker = WeaponChecker();
    final cases = [
      for (final t in types) FitCase(t.id, WeaponDesign(t.id)),
      for (final t in types)
        for (final slot in slots)
          for (final p in weaponPartsOf(slot))
            // (Every part on the hand brush; on the others, its heads,
            // ferrules and ends: what meets their own handles.)
            if (t == types.first ||
                slot == WeaponSlot.bristles ||
                slot == WeaponSlot.ferrule ||
                slot == WeaponSlot.handleEnd)
              FitCase(
                '${t.id} + ${slot.name} ${p.id}',
                WeaponDesign(t.id).withPart(p),
              ),
      for (final t in const [0.0, 1.0])
        for (final h in weaponPartsOf(WeaponSlot.handle))
          FitCase(
            'handle ${h.id}, options at $t',
            _allAt(WeaponDesign(types.first.id).withPart(h), t),
          ),
    ];
    final problems = <String>[];
    var worst = 0.0;
    for (final c in cases) {
      final r = checker.check(c);
      final perFrame = r.wrongTotal / math.max(1, r.frames);
      worst = math.max(worst, perFrame);
      final v = r.vanish.values.fold(0, (a, b) => a + b);
      if (perFrame > _maxWrongPerFrame) {
        problems.add('${c.label}: ${perFrame.toStringAsFixed(1)} wrong px');
      }
      if (v > _maxVanish) problems.add('${c.label}: vanishing ${r.vanish}');
      if (r.flickerTotal > _maxFlicker) {
        problems.add('${c.label}: flicker ${r.flickerTotal}');
      }
      // Gaps between parts: a see-through part (a glass handle, a clear
      // ferrule) shows what is behind it, which is no gap, so a brush
      // with one is measured with those parts in a solid material (the
      // same skins, nothing left out).
      var holes = r.holes;
      if (buildWeaponModel(c.design)!.clear.isNotEmpty) {
        var solid = c.design;
        for (final slot in slots) {
          final part = solid.partAt(slot)!;
          final o = part.option('material');
          if (o != null) solid = solid.withOption(slot, o, 1);
        }
        expect(buildWeaponModel(solid)!.clear, isEmpty, reason: c.label);
        holes = checker.check(FitCase(c.label, solid)).holes;
      }
      if (holes > _maxHoles) problems.add('${c.label}: $holes px gaps');
      for (final m in r.mesh) {
        problems.add('${c.label}: $m');
      }
    }
    // ignore: avoid_print
    print(
      'brush fit: ${cases.length} cases, worst '
      '${worst.toStringAsFixed(1)} wrong px a frame',
    );
    expect(problems, isEmpty, reason: problems.take(40).join('\n'));
  }, timeout: const Timeout(Duration(minutes: 30)));

  test('a face\'s layers never lie in one plane, whatever its options', () {
    // (Each piece a node of its own, so the pairs say what they are.)
    Map<String, double> flat(WeaponModel m) {
      final of = <int, List<int>>{};
      for (var t = 0; t < m.triangleCount; t++) {
        (of[m.trianglePieces[t]] ??= []).addAll(
          m.mesh.indices.sublist(t * 3, t * 3 + 3),
        );
      }
      final root = Node();
      for (final e in of.entries) {
        root.add(
          Node(
            name: '${m.pieces[e.key]}',
            mesh: Mesh(
              positions: m.mesh.positions,
              normals: m.mesh.normals,
              uvs: m.mesh.uvs,
              indices: Uint32List.fromList(e.value),
            ),
          ),
        );
      }
      return coplanarLayers(root);
    }

    const slot = WeaponSlot.brushFace;
    final bad = <String>[];
    var cases = 0;
    for (final type in const ['flatBrush', 'houseBrush', 'mopStaff']) {
      for (final face in weaponPartsOf(slot)) {
        if (face.id == 'none') continue;
        for (final ferrule in weaponPartsOf(WeaponSlot.ferrule)) {
          for (final head in weaponPartsOf(WeaponSlot.bristles)) {
            for (final size in const [0.6, 1.0, 1.6]) {
              // (null: as that brush's own head is.)
              for (final grown in const [null, 0.5, 2.0, 4.0]) {
                var d = WeaponDesign(type)
                    .withPart(face)
                    .withPart(ferrule)
                    .withPart(head)
                    .withOption(slot, face.option('size')!, size);
                if (grown != null) {
                  d = d.withOption(
                    WeaponSlot.bristles,
                    head.option('size')!,
                    grown,
                  );
                }
                cases++;
                for (final e in flat(buildWeaponModel(d)!).entries) {
                  if (!e.key.contains(slot.name)) continue;
                  final cm2 = e.value * 1e4;
                  if (cm2 > 0.05) {
                    bad.add(
                      '$type ${face.id} $size on ${ferrule.id}, ${head.id} '
                      '$grown: ${e.key} ${cm2.toStringAsFixed(2)} cm2',
                    );
                  }
                }
              }
            }
          }
        }
      }
    }
    expect(cases, greaterThan(4000));
    expect(bad, isEmpty, reason: '${bad.length}: ${bad.take(20).join('\n')}');
  }, timeout: const Timeout(Duration(minutes: 20)));

  test('an eye\'s layers draw in order, on every brush and ferrule', () {
    // (A pupil set to one side of its white, sorted at its own middle,
    // went behind the white from the other side.)
    final checker = WeaponChecker();
    final bad = <String>[];
    var cases = 0;
    for (final d in _everyFace()) {
      final wrong = checker.check(FitCase('', d)).wrong;
      var px = 0;
      for (final e in wrong.entries) {
        if ('brushFace'.allMatches(e.key).length == 2) px += e.value;
      }
      cases++;
      if (px > _maxWrongInFace) bad.add('${_faceLabel(d)}: $px px');
    }
    expect(cases, 120);
    expect(bad, isEmpty);
  }, timeout: const Timeout(Duration(minutes: 20)));

  test('no face puts two faces in one plane on any ferrule, read back from '
      'its .glb', () async {
    Future<double> cm2(WeaponDesign d) async {
      final model = await loadGltfModel(exportGearGlb(d)!, name: d.type);
      return coplanarLayers(model.node).values.fold(0.0, (a, b) => a + b) * 1e4;
    }

    final bad = <String>[];
    for (final d in _everyFace()) {
      final bare = await cm2(
        d.withPart(weaponPart(WeaponSlot.brushFace, 'none')!),
      );
      final more = await cm2(d) - bare;
      if (more > 0.05) bad.add('${_faceLabel(d)}: ${more.toStringAsFixed(2)}');
    }
    expect(bad, isEmpty);
  }, timeout: const Timeout(Duration(minutes: 20)));

  test('button eyes on the clear ferrule draw no worse than before they '
      'stood off it, on any brush', () {
    // (Each brush framed the same whatever is on it, from five places a
    // part of a pixel apart, and those added up: one framing alone says as
    // much about the rounding to pixels as about the brush.)
    final checker = _Framed();
    final bad = <String>[];
    for (final e in _clearButtonBefore.entries) {
      final d = WeaponDesign(e.key)
          .withPart(weaponPart(WeaponSlot.brushFace, 'button')!)
          .withPart(weaponPart(WeaponSlot.ferrule, 'clear')!);
      checker.bounds = buildWeaponModel(
        d.withPart(weaponPart(WeaponSlot.brushFace, 'none')!),
      )!.mesh.bounds;
      // (Gaps are looked for on it all solid: through a see-through part
      // there is always something to see.)
      var solid = d;
      for (final slot in slots) {
        final o = d.partAt(slot)!.option('material');
        if (o != null) solid = solid.withOption(slot, o, 1);
      }
      final now = [0, 0, 0, 0];
      for (final by in _framings) {
        checker.by = by;
        final r = checker.check(FitCase('', d));
        now[0] += r.wrong.values.fold(0, (a, b) => a + b);
        now[1] += r.vanish.values.fold(0, (a, b) => a + b);
        now[2] += r.flicker.values.fold(0, (a, b) => a + b);
        now[3] += checker.check(FitCase('', solid)).holes;
      }
      for (var i = 0; i < 4; i++) {
        if (now[i] > e.value[i]) bad.add('${e.key}: $now, was ${e.value}');
      }
    }
    expect(bad, isEmpty);
  }, timeout: const Timeout(Duration(minutes: 15)));

  test(
    'no part of a face is folded over itself, read back from its .glb',
    () async {
      // (An eye's walls follow the bumps of the ferrule under it: cut wrongly
      // into triangles, some would lie back over the others.)
      final bad = <String>[];
      var seen = 0;
      for (final e in _everyFace()) {
        final face = e.partAt(WeaponSlot.brushFace)!;
        for (final size in const [0.6, 1.0, 1.6]) {
          final d = e.withOption(
            WeaponSlot.brushFace,
            face.option('size')!,
            size,
          );
          final model = buildWeaponModel(d)!;
          final mine = {
            for (var t = 0; t < model.triangleCount; t++)
              if (model.pieces[model.trianglePieces[t]].slot ==
                  WeaponSlot.brushFace)
                _triangleKey(model.mesh.positions, model.mesh.indices, t),
          };
          final found = <String>{};
          void read(Node node) {
            node.children.forEach(read);
            final m = node.mesh;
            if (m == null) return;
            final p = m.positions, n = m.normals, i = m.indices;
            for (var t = 0; t < m.triangleCount; t++) {
              final key = _triangleKey(p, i, t);
              if (!mine.contains(key)) continue;
              found.add(key);
              seen++;
              Vector3 at(Float32List l, int k) => Vector3(
                l[i[t * 3 + k] * 3],
                l[i[t * 3 + k] * 3 + 1],
                l[i[t * 3 + k] * 3 + 2],
              );
              final a = at(p, 0);
              final turn = (at(p, 1) - a).cross(at(p, 2) - a);
              // (Over a hundredth of a square centimetre.)
              if (turn.dot(at(n, 0)) < -2e-6) bad.add('${_faceLabel(d)} $size');
            }
          }

          read((await loadGltfModel(exportGearGlb(d)!, name: d.type)).node);
          expect(found.length, mine.length, reason: '${_faceLabel(d)} $size');
        }
      }
      expect(seen, greaterThan(20000));
      expect(bad, isEmpty);
    },
    timeout: const Timeout(Duration(minutes: 10)),
  );

  test(
    'an eye is a whole disc, no notch in its side, read back from its .glb',
    () async {
      // (Its sides end on the ferrule's skin, or where that falls away at
      // one depth: a side that stepped from one to the other, or up over a
      // clear ferrule's wire, was seen as a bite out of the eye.)
      final bad = <String>[];
      var eyes = 0;
      for (final e in _everyFace()) {
        // (Button eyes on every ferrule, googly ones too on a clear one: on
        // a solid one what is inside the ferrule could have a hole and no
        // one would see it.)
        final face = e.partAt(WeaponSlot.brushFace)!.id;
        final clear = e.partAt(WeaponSlot.ferrule)!.id == 'clear';
        if (face != 'button' && !(face == 'googly' && clear)) continue;
        final head = e.partAt(WeaponSlot.bristles)!.option('size')!;
        for (final size in [head.min, 0.6, 1.0, 2.0, head.max]) {
          final d = e.withOption(WeaponSlot.bristles, head, size);
          final model = buildWeaponModel(d)!;
          final mine = {
            for (var t = 0; t < model.triangleCount; t++)
              if (model.pieces[model.trianglePieces[t]].slot ==
                  WeaponSlot.brushFace)
                _triangleKey(model.mesh.positions, model.mesh.indices, t),
          };
          final found = <List<Vector3>>[];
          void read(Node node) {
            node.children.forEach(read);
            final m = node.mesh;
            if (m == null) return;
            for (var t = 0; t < m.triangleCount; t++) {
              if (!mine.contains(_triangleKey(m.positions, m.indices, t))) {
                continue;
              }
              found.add([
                for (var k = 0; k < 3; k++)
                  Vector3.array(m.positions, m.indices[t * 3 + k] * 3),
              ]);
            }
          }

          read((await loadGltfModel(exportGearGlb(d)!, name: d.type)).node);
          for (final side in const [-1, 1]) {
            final step = _worstStep([
              for (final t in found)
                if ((t[0].y + t[1].y + t[2].y) * side > 0) t,
            ]);
            eyes++;
            if (step == null || step > _maxStep) {
              bad.add('${_faceLabel(d)} head $size: $step');
            }
          }
        }
      }
      expect(eyes, greaterThanOrEqualTo(500));
      expect(bad, isEmpty);
    },
    timeout: const Timeout(Duration(minutes: 10)),
  );

  test(
    'nothing of the ferrule stands in front of an eye, read back from its .glb',
    () async {
      // (A small head's ferrule is fattest at the handle: seated by what is
      // under its middle alone, an eye went into it there, and the ferrule
      // was seen as a bite out of the eye.)
      final bad = <String>[];
      var eyes = 0;
      for (final e in _everyFace()) {
        final face = e.partAt(WeaponSlot.brushFace)!.option('size')!;
        final head = e.partAt(WeaponSlot.bristles)!.option('size')!;
        for (final eye in [face.min, 1.0, face.max]) {
          for (final size in [head.min, 0.6, 0.8, 1.0, 2.0, head.max]) {
            final d = e
                .withOption(WeaponSlot.brushFace, face, eye)
                .withOption(WeaponSlot.bristles, head, size);
            final model = buildWeaponModel(d)!;
            final of = <String, WeaponSlot?>{
              for (var t = 0; t < model.triangleCount; t++)
                _triangleKey(model.mesh.positions, model.mesh.indices, t):
                    model.pieces[model.trianglePieces[t]].slot,
            };
            final mine = <List<Vector3>>[], others = <List<Vector3>>[];
            void read(Node node) {
              node.children.forEach(read);
              final m = node.mesh;
              if (m == null) return;
              for (var t = 0; t < m.triangleCount; t++) {
                final to = switch (of[_triangleKey(
                  m.positions,
                  m.indices,
                  t,
                )]) {
                  WeaponSlot.brushFace => mine,
                  WeaponSlot.ferrule || WeaponSlot.handle => others,
                  _ => null,
                };
                to?.add([
                  for (var k = 0; k < 3; k++)
                    Vector3.array(m.positions, m.indices[t * 3 + k] * 3),
                ]);
              }
            }

            read((await loadGltfModel(exportGearGlb(d)!, name: d.type)).node);
            for (final side in const [-1, 1]) {
              final hidden = _hiddenOfEye([
                for (final t in mine)
                  if ((t[0].y + t[1].y + t[2].y) * side > 0) t,
              ], others);
              eyes++;
              if (hidden == null || hidden > 0) {
                bad.add('${_faceLabel(d)} eyes $eye head $size: $hidden');
              }
            }
          }
        }
      }
      expect(eyes, 120 * 3 * 6 * 2);
      expect(bad, isEmpty, reason: '${bad.length}: ${bad.take(40).join('\n')}');
    },
    timeout: const Timeout(Duration(minutes: 20)),
  );

  test('a brush .glb, read back, has no two faces in one plane', () async {
    final bad = <String>[];
    for (final t in types) {
      for (final c in t.colourways) {
        final d = WeaponDesign(t.id, c.id);
        final model = await loadGltfModel(exportGearGlb(d)!, name: t.id);
        final cm2 =
            coplanarLayers(model.node).values.fold(0.0, (a, b) => a + b) * 1e4;
        // (weapon_flush_test.dart's limit for a new design.)
        if (cm2 > 0.5) bad.add('${t.id} ${c.id}: ${cm2.toStringAsFixed(2)}');
      }
    }
    expect(bad, isEmpty);
  });

  test('a brush .glb carries its design, grip, tip, paint and marks', () async {
    for (final t in types) {
      for (final c in t.colourways) {
        final d = WeaponDesign(t.id, c.id);
        final glb = exportGearGlbInfo(d)!;
        final json = _json(glb.bytes);
        final why = '${t.id} ${c.id}';
        final extras = json['extras'] as Map;
        expect(extras['kind'], 'weapon', reason: why);
        expect(extras['weaponKind'], 'brush', reason: why);
        expect(extras['holdNode'], 'grip', reason: why);
        // The design reads back, parts and colourway and all.
        expect(
          WeaponDesign.fromJson((extras['design'] as Map).cast()),
          d.normalized,
          reason: why,
        );
        final info = brushInfo(d)!;
        final brush = extras['brush'] as Map;
        expect(brush, jsonDecode(jsonEncode(info.toJson())), reason: why);
        expect(brush['sizeClass'], info.size.name);
        final paint = brush['paint'] as Map;
        expect(paint['load'], d.partAt(WeaponSlot.paint)!.id);
        if (paint['load'] != 'none') {
          expect(paint['colours'], isNotEmpty, reason: why);
        }
        final marks = brush['marks'] as Map;
        for (final kind in PaintMarkKind.values) {
          for (final id in marks[kind.name] as List) {
            expect(paintMark(id as String), isNotNull, reason: '$why $id');
          }
        }
        // Its nodes: the mesh, the grip at the origin, where it paints.
        final nodes = (json['nodes'] as List).cast<Map>();
        Map? named(String n) => nodes.where((x) => x['name'] == n).firstOrNull;
        expect(named('grip'), isNotNull, reason: why);
        final tip = named('paint_tip')!;
        final at = (tip['translation'] as List).cast<num>();
        expect(at[2], closeTo(info.tip.z, 1e-6), reason: why);
        expect((tip['extras'] as Map)['width'], info.headWidth);
        final second = named('grip_second');
        expect(second != null, info.size == BrushSize.staff, reason: why);
        if (second != null) {
          expect((second['extras'] as Map)['attach'], 'grip_L');
          final z = (second['translation'] as List)[2] as num;
          expect(z, greaterThan(0.15), reason: why);
          expect(z, lessThan(info.root.z), reason: why);
        }
        // Clear glass or plastic: its own material, see-through.
        final mats = (json['materials'] as List).cast<Map>();
        final clear = buildWeaponModel(d)!.clear.isNotEmpty;
        expect(mats.any((m) => m['alphaMode'] == 'BLEND'), clear, reason: why);
      }
    }
    // The glass quill is clear; and the file loads in the engine, with
    // the tip's node where the bristles end.
    final quill = const WeaponDesign('glassQuill');
    expect(buildWeaponModel(quill)!.clear, isNotEmpty);
    final loaded = await loadGltfModel(exportGearGlb(quill)!, name: 'quill');
    final tip = loaded.node.find('paint_tip');
    expect(tip, isNotNull);
    expect(tip!.position.z, closeTo(brushInfo(quill)!.tip.z, 1e-5));
    expect(loaded.node.find('grip'), isNotNull);
    // The paint is in the file as the brush wears it: another colourway,
    // another paint.
    final a = brushInfo(const WeaponDesign('flatBrush', 'studio'))!;
    final b = brushInfo(const WeaponDesign('flatBrush', 'lagoon'))!;
    expect(a.colours, isNot(b.colours));
    // A character carries one in its right hand, saved in its design.
    final carried = WeaponDesign.fromJson(
      (jsonDecode(jsonEncode(quill.toJson())) as Map).cast(),
    );
    expect(carried, quill);
    expect(weaponType('glassQuill')!.carry, WeaponCarry.rightHand);
  });

  test('the paint marks pack reads back', () {
    final files = exportPaintMarks();
    final manifest = jsonDecode(utf8.decode(files['paint_marks.json']!)) as Map;
    expect(manifest['kind'], 'paint_marks');
    expect(manifest['version'], paintMarksVersion);
    final marks = (manifest['marks'] as List).cast<Map>();
    expect(marks.length, paintMarks.length);
    final kinds = <String, int>{};
    for (final m in marks) {
      final id = m['id'] as String;
      kinds[m['kind'] as String] = (kinds[m['kind']] ?? 0) + 1;
      final size = (m['size'] as List).cast<int>();
      // The mask: paint where its alpha is on, shaded; the map beside it.
      final mask = img.decodePng(files[m['mask']]!)!;
      final map = img.decodePng(files[m['map']]!)!;
      expect([mask.width, mask.height], size, reason: id);
      expect([map.width, map.height], size, reason: id);
      var on = 0, off = 0, shades = <int>{};
      for (final p in mask) {
        if (p.a > 127) {
          on++;
          shades.add(p.r.toInt());
        } else {
          off++;
        }
      }
      expect(on, greaterThan(20), reason: '$id has paint');
      expect(off, greaterThan(20), reason: '$id has edges');
      expect(shades.length, greaterThan(1), reason: '$id is shaded');
      // Where it starts and ends, inside the picture; how it scales.
      for (final key in const ['start', 'end']) {
        for (final v in (m[key] as List).cast<num>()) {
          expect(v, inInclusiveRange(0, 1), reason: '$id $key');
        }
      }
      expect(m['breadth'] as num, inExclusiveRange(0, 1.0001), reason: id);
      expect(m['advance'] as num, greaterThan(0), reason: id);
      // Ready-coloured, for a game that does not tint.
      for (final t in (manifest['baked'] as List).cast<String>()) {
        final baked = img.decodePng(files['${id}_$t.png']!)!;
        expect([baked.width, baked.height], size, reason: '$id $t');
      }
      if (m['kind'] == 'splatter') {
        expect((m['spread'] as Map)['coneDegrees'], greaterThan(0), reason: id);
      }
      if (m['kind'] == 'drip') {
        // A drip runs down a wall: which way is down in the picture,
        // where it hangs from, and each run a game may let run on.
        final g = m['gravity'] as Map;
        expect(g['down'], [0, 1], reason: id);
        final runs = (g['runs'] as List).cast<Map>();
        expect(runs, isNotEmpty, reason: id);
        for (final r in runs) {
          expect(r['v1'] as num, greaterThan(r['v0'] as num), reason: id);
          expect(r['width'] as num, greaterThan(0), reason: id);
        }
        final stretch = (g['stretch'] as List).cast<num>();
        expect(stretch[1], greaterThan(stretch[0]), reason: id);
      }
    }
    // Strokes, dabs, splatters and drips; the kinds the owner asked for.
    expect(kinds.keys.toSet(), {'stroke', 'dab', 'splatter', 'drip'});
    for (final id in const [
      'line', 'band', 'bandDry', 'bandTorn', 'wave', 'cross', 'circle', //
      'dab', 'fan', 'splat', 'dripBand', 'dripSplat',
    ]) {
      expect(marks.any((m) => m['id'] == id), isTrue, reason: id);
    }
    // The ramps (rainbow, gold) and which marks each head leaves.
    final ramps = manifest['ramps'] as Map;
    for (final id in const ['rainbow', 'gold']) {
      final ramp = img.decodePng(files[(ramps[id] as Map)['file']]!)!;
      expect(ramp.width, 64, reason: id);
      expect((ramps[id] as Map)['stops'], isNotEmpty, reason: id);
    }
    final heads = manifest['heads'] as Map;
    for (final p in weaponPartsOf(WeaponSlot.bristles)) {
      final stroke = brushInfo(WeaponDesign(types.first.id).withPart(p))!
          .stroke;
      expect(heads[stroke], isNotNull, reason: p.id);
    }
    // A tint colours the paint and leaves the rest clear; a ramp gives
    // more than one colour across a stroke.
    final band = paintMark('band')!;
    final red = tintPaintMark(band, PaintTint.solid(0xFFE8334A));
    expect(red.where((c) => c >>> 24 == 0).length, greaterThan(20));
    expect(red.where((c) => c >>> 24 == 255).length, greaterThan(20));
    final rainbow = tintPaintMark(band, PaintTint.rainbow);
    int hue(int c) => (c >> 16 & 255) > (c & 255) ? 0 : 1;
    expect(rainbow.where((c) => c >>> 24 == 255).map(hue).toSet().length, 2);
    // The same marks every time.
    expect(exportPaintMarks()['band.png'], files['band.png']);
  });
}

/// Every brush with every face on every ferrule.
Iterable<WeaponDesign> _everyFace() sync* {
  for (final t in weaponTypesOf(WeaponKind.brush)) {
    for (final face in weaponPartsOf(WeaponSlot.brushFace)) {
      if (face.id == 'none') continue;
      for (final ferrule in weaponPartsOf(WeaponSlot.ferrule)) {
        yield WeaponDesign(t.id).withPart(face).withPart(ferrule);
      }
    }
  }
}

String _faceLabel(WeaponDesign d) =>
    '${d.type}, ${d.partAt(WeaponSlot.brushFace)!.id} on '
    '${d.partAt(WeaponSlot.ferrule)!.id}';

/// The most of an eye's own layers drawn behind the one they stand on, in
/// pixels over all of the checker's frames.
const _maxWrongInFace = 75;

/// The clear ferrule with button eyes, on each brush, as it was with the
/// eyes' layers in one plane with it: wrong pixels, vanished pieces,
/// flicker and gaps, added up over [_framings].
const _clearButtonBefore = {
  'flatBrush': [305, 0, 62, 6],
  'inkBrush': [61, 0, 0, 160],
  'giantBrush': [211, 1, 10, 10],
  'glassQuill': [182, 1, 18, 3],
  'fanBrush': [4145, 0, 86, 107],
  'houseBrush': [4024, 0, 348, 337],
  'striperBrush': [135, 0, 8, 7],
  'combBrush': [202, 4, 38, 403],
  'decoBrush': [15446, 68, 309, 50],
  'mopStaff': [293, 0, 20, 7],
};

/// How far the picture is moved, in pixels, for each framing.
const _framings = [
  (0.0, 0.0),
  (0.25, 0.1),
  (-0.3, 0.35),
  (0.4, -0.2),
  (-0.15, -0.4),
];

/// A checker whose camera frames [bounds], not the design it looks at, moved
/// [by] parts of a pixel.
class _Framed extends WeaponChecker {
  late List<double> bounds;
  (double, double) by = (0, 0);

  @override
  (Scene, Camera, Node) sceneFor(
    WeaponModel model,
    FitView v, {
    Node? node,
    int sky = 0xFF000000,
  }) {
    final (scene, camera, n) = super.sceneFor(model, v, node: node, sky: sky);
    final b = bounds;
    final mid = Vector3(b[0] + b[3], b[1] + b[4], b[2] + b[5]) * 0.5;
    n.position = -n.rotation.rotated(mid);
    final span = [b[3] - b[0], b[4] - b[1], b[5] - b[2]].reduce(math.max);
    camera.position = -camera.forward * (span * 1.08 / 2 / 0.2679491924311227);
    final px = span * 1.08 / 240;
    final right = camera.forward.cross(Vector3(0, 1, 0))..normalize();
    final up = right.cross(camera.forward);
    n.position = n.position + right * (by.$1 * px) + up * (by.$2 * px);
    return (scene, camera, n);
  }
}

/// The three corners of triangle [t], in any order, as a key.
String _triangleKey(Float32List p, Uint32List i, int t) => ([
  for (var k = 0; k < 3; k++)
    [for (var c = 0; c < 3; c++) (p[i[t * 3 + k] * 3 + c] * 1e5).round()]
        .join(','),
]..sort()).join(' ');

/// The most an eye's side may step up or down from one place to the next
/// (a 128th of the way round it), of the eye's radius.
const _maxStep = 0.2;

/// The biggest step along the lower edge of any side of the eye made of
/// [triangles], of its radius; null if its top is not a whole octagon, or
/// a side has a hole in it.
double? _worstStep(List<List<Vector3>> triangles) {
  Vector3 turn(List<Vector3> t) => (t[1] - t[0]).cross(t[2] - t[0]);
  // Its top: the widest of its planes.
  // (By how near they are, not by rounded numbers: one top came out as two
  // where its triangles rounded either way.)
  final planes = <(Vector3, double, List<List<Vector3>>)>[];
  for (final t in triangles) {
    final c = turn(t);
    if (c.length < 1e-9) continue;
    final n = c.normalized(), d = n.dot(t[0]);
    final same = planes.where(
      (p) => (p.$1 - n).length < 0.01 && (p.$2 - d).abs() < 0.0001,
    );
    if (same.isEmpty) {
      planes.add((n, d, [t]));
    } else {
      same.first.$3.add(t);
    }
  }
  // (Its two corners furthest apart.)
  (Vector3, Vector3) across(List<List<Vector3>> l) {
    final points = [for (final t in l) ...t];
    var best = (points[0], points[1]);
    for (final p in points) {
      for (final q in points) {
        if ((p - q).length > (best.$1 - best.$2).length) best = (p, q);
      }
    }
    return best;
  }

  List<List<Vector3>>? top;
  var wide = 0.0;
  for (final (_, _, l) in planes) {
    final (a, b) = across(l);
    // (Looking out from the brush: not its underside.)
    if (turn(l.first).dot(Vector3(a.x, a.y, 0)) <= 0) continue;
    if ((a - b).length > wide) {
      wide = (a - b).length;
      top = l;
    }
  }
  if (top == null) return null;
  final n = turn(top.first).normalized();
  final points = [for (final t in top) ...t];
  final (one, other) = across(top);
  final c = (one + other) / 2, r = wide / 2;
  final right = (one - c).normalized();
  final up = n.cross(right);
  // The eight corners of it, all there.
  final corners = [
    for (var k = 0; k < 8; k++)
      c +
          right * (r * math.cos(k * math.pi / 4)) +
          up * (r * math.sin(k * math.pi / 4)),
  ];
  for (final q in corners) {
    if (!points.any((p) => (p - q).length < r * 0.02)) return null;
  }
  // How far down each side goes, at 16 places along it.
  final depths = <double>[];
  for (var k = 0; k < 8; k++) {
    final a = corners[k], b = corners[(k + 1) % 8];
    final along = (b - a).normalized(), long = (b - a).length;
    final out = along.cross(n);
    final wall = [
      for (final t in triangles)
        if (t.every((p) => (p - a).dot(out).abs() < r * 0.02))
          [for (final p in t) ((p - a).dot(along), -(p - a).dot(n))],
    ];
    for (var q = 0; q < 16; q++) {
      final x = long * (q + 0.5) / 16;
      final spans = <(double, double)>[];
      for (final t in wall) {
        final ys = <double>[];
        for (var i = 0; i < 3; i++) {
          final (x0, y0) = t[i];
          final (x1, y1) = t[(i + 1) % 3];
          if ((x0 - x) * (x1 - x) < 0) {
            ys.add(y0 + (y1 - y0) * (x - x0) / (x1 - x0));
          }
        }
        if (ys.length == 2) {
          spans.add((ys.reduce(math.min), ys.reduce(math.max)));
        }
      }
      spans.sort((a, b) => a.$1.compareTo(b.$1));
      var down = 0.0;
      for (final (y0, y1) in spans) {
        if (y0 > down + r * 0.02) return null;
        down = math.max(down, y1);
      }
      depths.add(down);
    }
  }
  var worst = 0.0;
  for (var i = 0; i < depths.length; i++) {
    // (Not from one side to the next: on a solid ferrule each has its own
    // root, as deep as it needs, inside the ferrule.)
    if (i % 16 == 15) continue;
    worst = math.max(worst, (depths[i + 1] - depths[i]).abs() / r);
  }
  return worst;
}

/// How many places on the faces of the eye made of [triangles] that look the
/// way it looks have some of [others] in front of them; null if it has no
/// such face.
int? _hiddenOfEye(List<List<Vector3>> triangles, List<List<Vector3>> others) {
  Vector3 turn(List<Vector3> t) => (t[1] - t[0]).cross(t[2] - t[0]);
  // Which way it looks: straight out from the brush, the most of it.
  final ways = <String, (Vector3, double)>{};
  for (final t in triangles) {
    final c = turn(t);
    if (c.length < 1e-9) continue;
    final n = c.normalized();
    if (n.z.abs() > 0.9 || n.x <= 0) continue;
    final key = [
      for (final v in [n.x, n.y, n.z]) (v * 50).round(),
    ].join(' ');
    ways[key] = (n, (ways[key]?.$2 ?? 0) + c.length);
  }
  if (ways.isEmpty) return null;
  final n = ways.values.reduce((a, b) => a.$2 >= b.$2 ? a : b).$1;
  // (Only what is as far up the eye's face as the eye is.)
  final up = Vector3(0, 0, 1) - n * n.z;
  double high(Vector3 p) => p.dot(up);
  final all = [for (final t in triangles) ...t.map(high)];
  final lo = all.reduce(math.min), hi = all.reduce(math.max);
  final near = [
    for (final t in others)
      if (t.any((p) => high(p) >= lo) && t.any((p) => high(p) <= hi)) t,
  ];
  bool behind(Vector3 q) {
    for (final t in near) {
      final e1 = t[1] - t[0], e2 = t[2] - t[0];
      final h = n.cross(e2), det = e1.dot(h);
      if (det.abs() < 1e-14) continue;
      final o = q - t[0];
      final v = o.dot(h) / det;
      if (v < 0 || v > 1) continue;
      final g = o.cross(e1), w = n.dot(g) / det;
      if (w < 0 || v + w > 1) continue;
      if (e2.dot(g) / det > 1e-5) return true;
    }
    return false;
  }

  const steps = 6;
  var hidden = 0, faces = 0;
  for (final t in triangles) {
    final c = turn(t);
    if (c.length < 1e-9 || c.normalized().dot(n) < 0.9995) continue;
    faces++;
    for (var i = 0; i < steps; i++) {
      for (var j = 0; i + j < steps; j++) {
        final a = (i + 0.02) / (steps - 0.94), b = (j + 0.02) / (steps - 0.94);
        if (behind(t[0] * (1 - a - b) + t[1] * a + t[2] * b)) hidden++;
      }
    }
  }
  return faces == 0 ? null : hidden;
}
