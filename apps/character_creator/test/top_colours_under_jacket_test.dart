// A top keeps its own colours under any jacket worn open: what the
// jacket is coloured never reaches the cloth between its fronts. Read
// from what the top's own triangles sample, on every base, in the model
// and again in the exported .glb; and every top under every jacket that
// can be worn open, on every frame.
import 'dart:typed_data';

import 'package:character_kit/facet.dart';
import 'package:character_kit/src/facet/paint.dart' show paintBody;
import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';

import 'equip_fit_common.dart' show equipBases;

const _lime = 0xFFC8F03A, _violet = 0xFF6A2AD8;
const _red = 0xFFC8203A, _black = 0xFF1C1C22;

/// A figure of [base] in [top] (lime), with [jacket] (red) open over it.
CharacterDesign _dressed(CharacterDesign base, String top, String jacket) =>
    base.copyWith(
      top: top,
      outer: jacket,
      outerOpen: true,
      colors: {
        for (final e in base.colors.entries)
          if (!e.key.endsWith('Shade')) e.key: e.value,
        ColorChannel.top: _lime,
        ColorChannel.accent: _violet,
        ColorChannel.outer: _red,
        ColorChannel.trim: _black,
        // (A jacket worn as the top: both paint in the jacket's channels,
        // so each has its own, as the Top and Jacket pages give them;
        // its zip and buttons lime too.)
        if (FacetParts.top(top)!.isOuter) ...{
          ColorScope.key(ColorScope.top, ColorChannel.outer): _lime,
          ColorScope.key(ColorScope.top, ColorChannel.trim): _lime,
          ColorScope.key(ColorScope.outer, ColorChannel.outer): _red,
          ColorScope.key(ColorScope.outer, ColorChannel.trim): _black,
        },
      },
    );

/// The colours (RGB) the top's cloth on [s] samples: of every triangle
/// of [mesh] that is textured from the torso's picture and lies between
/// the top's hem and its neck, a point at its middle and three round it.
/// [texel] reads the page at ([u], [v]) (0..1).
List<int> _cloth(FacetSpec s, Mesh mesh, int Function(double, double) texel) {
  final out = <int>[];
  final hem = s.topHemY ?? s.hipsY, neck = s.torso.last.y;
  final margin = (neck - hem) * 0.02;
  const page = Tex.page, r = Tex.torso;
  for (var t = 0; t < mesh.indices.length; t += 3) {
    final i = [for (var k = 0; k < 3; k++) mesh.indices[t + k]];
    bool onTorso(int v) {
      final x = mesh.uvs[v * 2] * page, y = mesh.uvs[v * 2 + 1] * page;
      return x >= r.x - 0.01 &&
          x <= r.x + r.w + 0.01 &&
          y >= r.y - 0.01 &&
          y <= r.y + r.h + 0.01;
    }

    if (!i.every(onTorso)) continue;
    for (final w in const [
      [1 / 3, 1 / 3, 1 / 3],
      [0.6, 0.2, 0.2],
      [0.2, 0.6, 0.2],
      [0.2, 0.2, 0.6],
    ]) {
      double at(List<double> of, int size, int c) =>
          of[i[0] * size + c] * w[0] +
          of[i[1] * size + c] * w[1] +
          of[i[2] * size + c] * w[2];
      final y = at(mesh.positions, 3, 1);
      if (y < hem + margin || y > neck - margin) continue;
      out.add(texel(at(mesh.uvs, 2, 0), at(mesh.uvs, 2, 1)) & 0xFFFFFF);
    }
  }
  return out;
}

int Function(double, double) _reader(int size, int Function(int) pixel) =>
    (u, v) => pixel(
      (v * size).floor().clamp(0, size - 1) * size +
          (u * size).floor().clamp(0, size - 1),
    );

/// Fails unless [cloth] is the top's: most of it near lime, none of it
/// red.
void _isLime(List<int> cloth, String why) {
  int ch(int c, int shift) => (c >> shift) & 255;
  expect(cloth.length, greaterThan(20), reason: '$why: cloth was found');
  final red = cloth.where((c) => ch(c, 16) > ch(c, 8) + 24);
  expect(red, isEmpty, reason: '$why: some of it is the jacket\'s colour');
  final lime = cloth.where(
    (c) => ch(c, 8) > 120 && ch(c, 8) > ch(c, 16) && ch(c, 16) > ch(c, 0),
  );
  expect(
    lime.length / cloth.length,
    greaterThan(0.7),
    reason: '$why: the top is in its own colour',
  );
}

/// The torso's picture on [s]'s page.
List<int> _torso(FacetSpec s) {
  final px = paintBody(s, 1);
  return [
    for (var y = 0; y < Tex.torso.h; y++)
      for (var x = 0; x < Tex.torso.w; x++) px[y * Tex.page + x],
  ];
}

/// The jackets that can be worn open over a top on [body].
List<String> _openJackets(String body) => [
  for (final p in FacetParts.fitting(PartSlot.top, body).cast<TopPart>())
    if (p.isOuter && !p.isClear && !p.overTop) p.id,
];

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  for (final (who, base) in equipBases) {
    test('$who: the top is in its own colour, model and .glb', () async {
      for (final (top, jacket) in const [
        ('top_crop_tee', 'jacket_crop_denim'),
        ('top_crop_tee', 'jacket_crop_bomber'),
        ('jacket_crop_denim', 'jacket_crop_denim'),
        ('jacket_crop_bomber', 'jacket_crop_bomber'),
      ]) {
        final d = _dressed(base, top, jacket), why = '$top under $jacket';
        expect(d.validate(), isEmpty, reason: why);
        final model = FacetModel.build(d.toSpec());
        final page = _reader(model.pageSize, (i) => model.bodyPage[i]);
        _isLime([
          for (final p in ['body', 'under'])
            if (model.parts[p] case final part?)
              ..._cloth(model.spec, part.mesh, page),
        ], '$why, model');

        // The file, read back: its meshes, with their materials' images.
        final glb = exportFacetGlb(model, faces: false);
        final read = await loadGltfModel(Uint8List.fromList(glb), name: 'x');
        final cloth = <int>[];
        final parts = <String>{};
        Future<void> walk(Node n) async {
          final part = n.name.replaceFirst('mesh_', '');
          final image = n.material?.texture;
          if (n.mesh != null && const {'body', 'under'}.contains(part)) {
            parts.add(part);
            final rgba = (await image!.toByteData())!;
            cloth.addAll(
              _cloth(
                model.spec,
                n.mesh!,
                _reader(image.width, (i) {
                  final v = rgba.getUint32(i * 4);
                  return v >> 8;
                }),
              ),
            );
          }
          for (final c in n.children) {
            await walk(c);
          }
        }

        await walk(read.node);
        expect(parts, {'body', 'under'}, reason: '$why: in the file');
        _isLime(cloth, '$why, .glb');
      }
    });
  }

  test('no jacket\'s colours reach any top under it', () {
    var checked = 0;
    for (final base in facetBaseDesigns) {
      for (final top in FacetParts.fitting(PartSlot.top, base.body)) {
        for (final jacket in _openJackets(base.body)) {
          final d = _dressed(base, top.id, jacket);
          if (d.validate().isNotEmpty) continue;
          final other = d.copyWith(
            colors: {
              ...d.colors,
              ColorScope.key(ColorScope.outer, ColorChannel.outer): 0xFF2050FF,
              ColorScope.key(ColorScope.outer, ColorChannel.trim): 0xFFFFFFFF,
            },
          );
          expect(
            _torso(other.toSpec()),
            _torso(d.toSpec()),
            reason: '${base.body}: ${top.id} under $jacket',
          );
          checked++;
        }
      }
    }
    expect(checked, greaterThan(900));
  });
}
