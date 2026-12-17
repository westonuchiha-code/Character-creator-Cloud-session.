// Review sheet of the garment pieces (equip plan, build step 2): outfits
// of the cast on every body at small, its own and big size and on a
// character with every slider at its end, each drawn twice on the
// graphics card: as the creator makes it (one body) and put together
// from pieces (the bare body's zones that are not hidden, and each
// piece with its own picture), front and back. The two must match.
//
//   flutter test --enable-impeller --enable-flutter-gpu \
//     tool/equip_pieces_sheet_test.dart --dart-define=OUT=../../review/equip
//   --dart-define=SET=4: the tricky ones (build step 4: see-through
//   jackets open and zipped, low shorts, a hat over its hair, trousers
//   into boots and over bare feet), as equip_pieces_tricky.png.
//   --dart-define=SET=hood: the four tops with a hood under jackets,
//   open and zipped, the hood over the jacket's collar (owner,
//   2026-12-17), on the 11 bases, as equip_hood_over.png.
//   --dart-define=SET=armour: the armour tops, over a top and as the top,
//   on the 11 bases (equip_armour_tops.png); SET=armour2: armour head to
//   foot, tassets, greaves, vambraces and the sallet
//   (equip_armour_suits.png); SET=glass: the glass armour, tassets and
//   sallet over a top (equip_armour_glass.png).
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:character_creator/src/render.dart' show relaxArms;
import 'package:character_kit/facet.dart';
import 'package:engine3d/engine3d.dart';
import 'package:engine3d/gpu.dart';
import 'package:flutter/painting.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

const _out = String.fromEnvironment('OUT', defaultValue: '.');
const _set = String.fromEnvironment('SET');

/// Sets drawn on all 11 bases, with the covers of higher layers applied.
const _all11 =
    _set == 'hood' || _set == 'armour' || _set == 'armour2' || _set == 'glass';

const _bg = 0xFF3A3F47;
const _gap = 8, _head = 70, _rowLabel = 150;
const _pw = 150, _ph = 290;

Camera _cam(double y, double span, double yaw) {
  const fov = 26.0;
  final dist = span / 2 / math.tan(fov / 2 * math.pi / 180);
  final cam = Camera(yaw: yaw, pitch: -0.05, fov: fov);
  cam.position = Vector3(0, y, 0) - cam.forward * dist;
  return cam;
}

void _label(
  ui.Canvas c,
  String text,
  double x,
  double y,
  double w, {
  double size = 20,
  bool centre = true,
  int colour = 0xFFFFFFFF,
}) {
  final tp = TextPainter(
    text: TextSpan(
      text: text,
      style: TextStyle(
        fontFamily: 'Inter',
        fontSize: size,
        fontWeight: FontWeight.bold,
        color: Color(colour),
      ),
    ),
    textDirection: TextDirection.ltr,
  )..layout(maxWidth: w);
  tp.paint(c, ui.Offset(centre ? x + (w - tp.width) / 2 : x, y));
}

/// Every body at three sizes, and one with every slider at its end.
final _bases = <(String, String, Proportions, BodyTweaks)>[
  for (final (body, name) in const [
    ('slim', 'Small frame'),
    ('lean', 'Large frame'),
    ('kid', 'Mini frame'),
  ])
    for (final (size, p) in const [
      ('small', Proportions(height: 0.88, build: 0.88)),
      ('', Proportions()),
      ('big', Proportions(height: 1.1, build: 1.15)),
    ])
      (size.isEmpty ? name : '$name, $size', body, p, const BodyTweaks()),
  (
    _all11 ? 'Extreme sliders, large' : 'Extreme sliders',
    'lean',
    const Proportions(
      height: Proportions.max,
      head: Proportions.min,
      legs: Proportions.max,
      shoulders: Proportions.max,
      build: Proportions.min,
    ),
    const BodyTweaks(
      torsoWidth: 1,
      torsoLength: 1,
      hips: -1,
      armWidth: -1,
      armLength: 1,
      hands: 1,
      legWidth: -1,
      feet: 1,
      neckLength: 1,
      neckWidth: -1,
    ),
  ),
  // (The hood sheet: all 11 bases, as the equip set's tests have them.)
  if (_all11)
    (
      'Extreme sliders, mini',
      'kid',
      const Proportions(
        height: Proportions.min,
        head: Proportions.max,
        legs: Proportions.min,
        shoulders: Proportions.min,
        build: Proportions.max,
      ),
      const BodyTweaks(
        torsoWidth: -1,
        torsoLength: -1,
        hips: 1,
        armWidth: 1,
        armLength: -1,
        hands: -1,
        legWidth: 1,
        feet: -1,
        neckLength: -1,
        neckWidth: 1,
      ),
    ),
];

/// How see-through triangles of the piece [name] in [tint] are drawn,
/// as the creator draws them: glass (a glass hat with less glint), or
/// the clear jacket's plastic.
Clear _lookOf(String name, int tint) {
  final glass = clearTints.any(
    (t) => t.color == tint && t.kind == ClearKind.glass,
  );
  if (!glass) return clearLayerLook;
  return name == 'piece:${PartSlot.head.name}' ? glassHatLook : Clear.glass;
}

/// Skinned nodes for [meshes] (each with its picture) on [c]'s joints.
Future<List<Node>> _skinned(
  FacetCharacter c,
  FacetModel model,
  List<(String, FacetMesh, Uint32List, int, int, bool, double, int, int)>
  meshes,
) async {
  final at = model.bindJoints;
  final ordered = [for (final n in facetJoints) c.joints[n]!];
  final inverse = [for (final n in facetJoints) Matrix4.translation(-at[n]!)];
  final out = <Node>[];
  final k = model.spec.head.height / 0.265;
  for (final (name, fm, px, w, h, both, bias, clear, tint) in meshes) {
    final texture = await imageFromArgb(px, w, h);
    // (A see-through piece: its plastic, then its solid trim.)
    for (final (from, to, seeThrough) in [
      if (clear > 0) (0, clear, true),
      (clear, fm.mesh.triangleCount, false),
    ]) {
      if (to <= from) continue;
      final mesh = Mesh(
        positions: Float32List.fromList(fm.mesh.positions),
        normals: Float32List.fromList(fm.mesh.normals),
        uvs: fm.mesh.uvs,
        indices: Uint32List.sublistView(fm.mesh.indices, from * 3, to * 3),
        colors: fm.mesh.colors,
      );
      out.add(
        Node(
            name: name,
            mesh: mesh,
            sortGroup: facetSortGroup,
            depthBias: bias * k,
            material: seeThrough
                ? Surface(
                    // (Glass plates of a bottom are plain glass, as the
                    // creator draws them.)
                    texture: name == 'piece:$pieceBottoms' ? null : texture,
                    color: tint,
                    lit: false,
                    doubleSided: true,
                    clear: _lookOf(name, tint),
                  )
                : Surface(texture: texture, lit: false, doubleSided: both),
          )
          ..skin = Skin(
            joints: ordered,
            inverseBind: inverse,
            jointIndices: fm.joints,
            weights: fm.weights,
            mesh: mesh,
          ),
      );
    }
  }
  return out;
}

/// [d] put together from pieces: its bare body (the zones its pieces do
/// not hide), and the pieces.
Future<(FacetCharacter, List<EquipPiece>)> _fromPieces(
  CharacterDesign d,
) async {
  final pieces = equipPieces(d);
  final bare = bareBodyDesign(d, Underclothes.boxerShorts);
  final spec = bare.toSpec();
  final model = FacetModel.build(spec, FacetLook.ps1);
  final c = await instantiateFacet(model);
  // (Under a hat that presses the hair, its hair in place of the bare
  // body's.)
  final hatHair = [for (final p in pieces) ?p.hair];
  c.root.children.removeWhere(
    (n) =>
        n.name == 'skin:body' ||
        n.name == 'skin:hem' ||
        (hatHair.isNotEmpty && n.name == 'skin:hair'),
  );
  // (Under a jacket a hood is the hood piece's, over its collar: the
  // top's own and the jacket's are left off.)
  final hoodOver = pieces.any((p) => p.slot == pieceHood);
  // (Zipped, a jacket is the top: the top is off under it.)
  final asTop = pieces.any((p) => p.replacesTop);
  // (What the pieces worn hide: a top taken off hides nothing.)
  final hidden = {
    for (final p in pieces)
      if (!(asTop && p.slot == pieceTop)) ...p.hides,
  };
  final page = model.bodyPage, size = model.pageSize;
  for (final n in await _skinned(c, model, [
    for (final e in bareBodyZones(spec).entries)
      if (!hidden.contains(e.key))
        ('zone:${e.key}', e.value, page, size, size, false, 0.0, 0, 0),
    for (final p in [...pieces, ...hatHair])
      if (!(asTop && p.slot == pieceTop))
        (
          'piece:${p.slot}',
          p.clearTriangles > 0
              ? p.mesh
              : p.without(
                  // (The hood sheet: as a game wears them, what a piece of a
                  // layer over it covers left off.)
                  {
                    if (_all11)
                      for (final q in pieces)
                        if (q.layer > p.layer && !(asTop && q.slot == pieceTop))
                          ...q.covers,
                  },
                  hood: hoodOver,
                ),
          p.texture,
          p.textureWidth,
          p.textureHeight,
          p.doubleSided,
          p.depthBias,
          p.clearTriangles,
          p.clearColor,
        ),
  ])) {
    c.root.add(n);
  }
  return (c, pieces);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Future<void> fonts() async {
    for (final w in ['Bold', 'Regular']) {
      final l = FontLoader('Inter');
      final f = File('/usr/share/fonts/opentype/inter/Inter-$w.otf');
      if (f.existsSync()) {
        l.addFont(Future.value(ByteData.sublistView(f.readAsBytesSync())));
      }
      await l.load();
    }
  }

  // Outfits that between them wear each kind of piece: jackets open and
  // zipped, long and short sleeves, crop tops, jeans, shorts, skirts,
  // socks of their own, shoes and boots, and accessories of every kind.
  CharacterDesign named(String n) => castDesigns.firstWhere((d) => d.name == n);
  // A top with a hood under a jacket, in its own colours and the
  // jacket in another colourway of its own.
  CharacterDesign hooded(String top, String outer, {required bool open}) {
    final t = FacetParts.top(top)!, o = FacetParts.top(outer)!;
    final oc = o.colorways[o.colorways.length > 1 ? 1 : 0];
    // (Trousers and shoes made for every body.)
    String every(PartSlot slot) => FacetParts.fitting(slot, 'slim')
        .map((p) => p.id)
        .where((id) => !id.startsWith('under_') && id != barefootId)
        .firstWhere(
          (id) => [
            'lean',
            'kid',
          ].every((b) => FacetParts.fitting(slot, b).any((p) => p.id == id)),
        );
    return keiDesign.copyWith(
      name: '${t.label} under ${o.label}${open ? '' : ', zipped'}',
      bottom: every(PartSlot.bottom),
      shoes: every(PartSlot.shoes),
      top: top,
      outer: outer,
      outerOpen: open,
      colors: {
        ...keiDesign.colors,
        for (final e in t.colorways.first.colors.entries)
          ColorScope.key(ColorScope.top, e.key): e.value,
        for (final e in oc.colors.entries)
          ColorScope.key(ColorScope.outer, e.key): e.value,
      },
    );
  }

  // Armour over a top (or worn as the top: [top] null), in its
  // colourway [way]; the top in its own first one.
  CharacterDesign armoured(String? top, String armour, int way) {
    final a = FacetParts.top(armour)!;
    final t = top == null ? null : FacetParts.top(top)!;
    final base = hooded('tee_long_pocket', 'jacket_track_stripe', open: true);
    return (top == null ? base.withoutOuter : base).copyWith(
      name: t == null ? a.label : '${a.label} over ${t.label}',
      top: top ?? armour,
      outer: top == null ? null : armour,
      outerOpen: false,
      colors: {
        // (Shades left to follow the colours, as the creator does.)
        for (final e in keiDesign.colors.entries)
          if (!e.key.endsWith('Shade')) e.key: e.value,
        if (t != null)
          for (final e in t.colorways.first.colors.entries)
            ColorScope.key(ColorScope.top, e.key): e.value,
        for (final e in a.colorways[way % a.colorways.length].colors.entries)
          ColorScope.key(t == null ? ColorScope.top : ColorScope.outer, e.key):
              e.value,
      },
    );
  }

  // Armour from head to foot: [armoured] with tassets [bottom], greaves,
  // vambraces [wrists] and (if [hat]) a sallet, each in colourway [way].
  CharacterDesign suited(
    String? top,
    String armour,
    String bottom,
    String wrists,
    int way, {
    bool hat = true,
  }) {
    final d = armoured(top, armour, way);
    final b = FacetParts.find(PartSlot.bottom, bottom)!;
    final g = FacetParts.find(PartSlot.socks, 'armour_greaves')!;
    final acc = {
      PartSlot.wrists: wrists,
      if (hat) PartSlot.head: 'armour_sallet',
    };
    Map<String, int> way0(FacetPart p) =>
        p.colorways[way % p.colorways.length].colors;
    return d.copyWith(
      name: '${d.name}, ${b.label}',
      bottom: bottom,
      socks: g.id,
      accessories: acc,
      colors: {
        ...d.colors,
        for (final e in way0(b).entries)
          ColorScope.key(ColorScope.bottom, e.key): e.value,
        for (final e in way0(g).entries)
          ColorScope.key(ColorScope.socks, e.key): e.value,
        for (final e in acc.entries) ...way0(FacetParts.find(e.key, e.value)!),
      },
    );
  }

  // [d] with its armour, tassets and sallet all in the glass [id].
  CharacterDesign inGlass(CharacterDesign d, String id) {
    final g = clearTint(id);
    return d
        .withClear(CharacterDesign.outerClear, g)
        .withClear(CharacterDesign.bottomClear, g)
        .withClear(PartSlot.head.name, g)
        .copyWith(name: '${d.name}, ${g!.label}');
  }

  final outfits = _set == 'glass'
      ? <CharacterDesign>[
          inGlass(
            suited(
              'tee_long_pocket',
              'armour_breastplate_glass',
              'armour_tassets',
              'armour_vambraces',
              0,
            ),
            'glass.clear',
          ),
          inGlass(
            suited(
              'hoodie_two_tone',
              'armour_breastplate_pauldrons_glass',
              'armour_tassets_mail',
              'armour_vambraces_short',
              3,
            ),
            'glass.cobalt',
          ),
          inGlass(
            suited(
              'shirt_chambray_button',
              'armour_half_plate_glass',
              'armour_tassets',
              'armour_vambraces',
              2,
            ),
            'glass.emerald',
          ),
        ]
      : _set == 'armour2'
      ? <CharacterDesign>[
          suited(
            'tee_long_pocket',
            'armour_breastplate',
            'armour_tassets',
            'armour_vambraces',
            0,
          ),
          suited(
            null,
            'armour_breastplate_pauldrons',
            'armour_tassets_mail',
            'armour_vambraces_short',
            4,
            hat: false,
          ),
          suited(
            'shirt_chambray_button',
            'armour_leather_cuirass',
            'armour_tassets_leather',
            'armour_vambraces',
            1,
          ),
        ]
      : _set == 'armour'
      ? <CharacterDesign>[
          armoured('tee_long_pocket', 'armour_breastplate', 0),
          armoured('hoodie_two_tone', 'armour_breastplate_pauldrons', 2),
          armoured('shirt_chambray_button', 'armour_leather_cuirass', 0),
          armoured(null, 'armour_half_plate', 4),
          armoured(null, 'armour_half_plate', 1),
          armoured(null, 'armour_breastplate_pauldrons', 6),
        ]
      : _set == 'hood'
      ? <CharacterDesign>[
          hooded('hoodie_two_tone', 'jacket_track_stripe', open: true),
          hooded('hoodie_two_tone', 'jacket_crop_puffer', open: false),
          hooded('hoodie_pullover_kangaroo', 'coat_long', open: true),
          hooded('top_crop_hoodie', 'jacket_crop_denim', open: true),
          hooded(
            'jacket_windbreaker_colourblock',
            'jacket_crop_bomber',
            open: false,
          ),
        ]
      : _set == '4'
      ? <CharacterDesign>[
          named('Lima'),
          named('Frost').copyWith(outerOpen: false),
          named('Clem'),
          named('Doc'),
          named('Root').copyWith(
            bottom: 'jeans_baggy_wide',
            shoes: 'shoe_work_boot_timber',
          ),
          named('Cola').copyWith(bottom: 'jeans_flared', shoes: barefootId),
        ]
      : <CharacterDesign>[
          named('Cola'),
          named('Root'),
          named('Clem'),
          named('Cherry'),
          named('Cream')
              .copyWith(outer: 'jacket_track_stripe', outerOpen: false),
        ];
  final file = switch (_set) {
    'hood' => 'equip_hood_over.png',
    'armour' => 'equip_armour_tops.png',
    'armour2' => 'equip_armour_suits.png',
    'glass' => 'equip_armour_glass.png',
    '4' => 'equip_pieces_tricky.png',
    _ => 'equip_pieces_vs_creator.png',
  };

  testWidgets('garment pieces next to the creator', (t) async {
    await t.runAsync(() async {
      await fonts();
      expect(
        await GpuRenderer.prepare(),
        isTrue,
        reason: '${GpuRenderer.unavailableReason}',
      );
      final r = GpuRenderer();
      const views = [('front', 0.0), ('back', math.pi)];
      // rows[outfit][view] = pictures, creator and pieces for each base.
      final rows = <(String, List<(String, List<ui.Image>)>)>[];
      for (final o in outfits) {
        final pics = <String, List<ui.Image>>{
          for (final (v, _) in views) v: [],
        };
        for (final (name, body, p, tw) in _bases) {
          final d = o.copyWith(body: body, proportions: p, tweaks: tw);
          final problems = d.validate();
          if (problems.isNotEmpty) {
            // ignore: avoid_print
            print('${o.name} on $name: ${problems.join('; ')}');
          }
          final creator = await instantiateFacet(
            FacetModel.build(d.toSpec(), FacetLook.ps1),
          );
          final (mixed, pieces) = await _fromPieces(d);
          // ignore: avoid_print
          print(
            '${o.name} on $name: '
            '${[for (final x in pieces) '${x.slot} ${x.part.id} '
                  '${x.mesh.mesh.triangleCount} hides ${x.hides.length}'].join(', ')}',
          );
          final h = d.toSpec().height;
          for (final c in [creator, mixed]) {
            c.restPose();
            relaxArms(c);
            for (final (v, yaw) in views) {
              final scene = Scene(sky: _bg, fogNear: 50, fogFar: 90)
                ..root.add(c.root);
              pics[v]!.add(
                await r.renderImage(
                  scene,
                  _cam(h * 0.53, h * 1.12, yaw),
                  FacetLook.ps1.render,
                  width: _pw,
                  height: _ph,
                ),
              );
              scene.root.children.remove(c.root);
            }
            c.dispose();
          }
        }
        rows.add((o.name, [for (final (v, _) in views) (v, pics[v]!)]));
      }

      final cols = _bases.length * 2;
      final w = _rowLabel + cols * (_pw + _gap) + _bases.length * _gap + _gap;
      final rowH = _ph + _gap;
      final hh = _head + rows.length * views.length * rowH + _gap;
      final rec = ui.PictureRecorder();
      final canvas = ui.Canvas(rec)
        ..drawRect(
          ui.Rect.fromLTWH(0, 0, w.toDouble(), hh.toDouble()),
          ui.Paint()..color = const ui.Color(0xFF1C1F24),
        );
      _label(
        canvas,
        'Garment pieces: each pair is the creator (left) and the same '
        'outfit put together from pieces (right)',
        12,
        6,
        w - 24.0,
        size: 24,
        centre: false,
      );
      for (final (k, (name, _, _, _)) in _bases.indexed) {
        final x = (_rowLabel + _gap + k * (2 * (_pw + _gap) + _gap)).toDouble();
        _label(canvas, name, x, 36, 2 * _pw + _gap.toDouble(), size: 16);
      }
      var y = (_head).toDouble();
      for (final (outfit, views) in rows) {
        for (final (v, imgs) in views) {
          _label(
            canvas,
            '$outfit, $v',
            8,
            y + 8,
            _rowLabel - 12.0,
            size: 18,
            centre: false,
          );
          for (final (i, img) in imgs.indexed) {
            final base = i ~/ 2, which = i % 2;
            final x =
                _rowLabel +
                _gap +
                base * (2 * (_pw + _gap) + _gap) +
                which * (_pw + _gap);
            canvas.drawImage(img, ui.Offset(x.toDouble(), y), ui.Paint());
            _label(
              canvas,
              which == 0 ? 'creator' : 'pieces',
              x.toDouble(),
              y + _ph - 18,
              _pw.toDouble(),
              size: 12,
              colour: which == 0 ? 0xFFB0B8C0 : 0xFFFFD040,
            );
            img.dispose();
          }
          y += rowH;
        }
      }
      final pic = rec.endRecording();
      final img = await pic.toImage(w, hh);
      final png = await img.toByteData(format: ui.ImageByteFormat.png);
      Directory(_out).createSync(recursive: true);
      File('$_out/$file').writeAsBytesSync(png!.buffer.asUint8List());
      // ignore: avoid_print
      print('wrote $_out/$file');
      r.dispose();
    });
  });
}
