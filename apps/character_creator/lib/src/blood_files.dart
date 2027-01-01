// Blood for characters and the prints of their feet as files of their
// own (EXPORTS.md, Blood on characters; Shoe prints): `body_blood/`
// holds every body blood picture, `footprints/` every shoe's prints on
// every body of both creators, each foot by itself.
import 'dart:convert';
import 'dart:typed_data';

import 'package:character_kit/facet.dart';
import 'package:character_kit/realistic.dart';
import 'package:vfx_kit/vfx_kit.dart'
    show
        PrintLevel,
        bloodColours,
        bodyBloods,
        bodyCovers,
        bodyDamages,
        encodePng,
        spatterTint;

import 'blood_layer.dart';

/// The folders the two sets are written to, and their data files.
const bodyBloodFolder = 'body_blood', bodyBloodFile = 'body_blood.json';
const footprintsFolder = 'footprints', footprintsFile = 'footprints.json';

/// A character's sole: whose [body] it is, and how long its steps are.
typedef BodySole = ({String body, String creator, FootSole sole, double step});

/// Every shoe (and bare foot) on every body of both creators.
List<BodySole> everySole() => [
  for (final d in facetBaseDesigns)
    for (final p in FacetParts.fitting(PartSlot.shoes, d.body))
      () {
        final spec = d.copyWith(shoes: p.id).toSpec();
        return (
          body: d.body,
          creator: 'character',
          sole: facetSole(spec),
          step: stepOf(spec),
        );
      }(),
  for (final s in RealisticSex.values)
    for (final d in [
      RealisticDesign.dressed(sex: s),
      RealisticDesign(sex: s),
      for (final a in RAccessory.all)
        if (a.slot == 'shoes')
          RealisticDesign(sex: s, accessories: {'shoes': a.id}),
    ])
      (
        body: 'realistic_${s.name}',
        creator: 'realistic',
        sole: realisticSole(RealisticBody.build(d)),
        step: stepOf(d.spec),
      ),
];

Uint8List _json(Object? j) =>
    utf8.encode(const JsonEncoder.withIndent('  ').convert(j));

/// Every body blood file by name, for the background.
Map<String, Uint8List> bodyBloodFilesJob(Object? _) => {
  for (final b in bodyBloods) ...bloodColourFiles(b.id, bodyBloodPicture(b)),
  bodyBloodFile: _json({
    'format': 'body-blood/1',
    'size': [bodyBloodSize, bodyBloodSize],
    'texCoord': 1,
    'filter': 'nearest',
    'blend': 'alpha',
    'fade': 'opacity',
    'light': 'scene',
    'parts': {
      for (final e in bodyBloodCells.entries)
        e.key: {
          'rect': [e.value.x, e.value.y, e.value.w, e.value.h],
          'around': e.value.around,
        },
    },
    'colours': {
      for (final c in bodyBloodTints)
        c.id: {'wet': bloodFactor(c.wet), 'dried': bloodFactor(c.dried)},
    },
    'looks': {
      for (final b in bodyBloods)
        b.id: {
          'label': b.label,
          'note': b.note,
          'group': bodyDamages.contains(b)
              ? 'damage'
              : bodyCovers.contains(b)
              ? 'cover'
              : 'place',
          'files': {
            'tint': '${b.id}_tint.png',
            for (final c in bloodColours) ...{
              c.name: '${b.id}_${c.name}.png',
              '${c.name}_dried': '${b.id}_${c.name}_dried.png',
            },
          },
        },
    },
  }),
};

/// A print's file: `lean_skate_left_foot_heavy.png`.
String footprintFile(String body, String shoe, PrintLevel l, bool left) =>
    '${body}_${shoe}_${left ? 'left' : 'right'}_foot_${l.name}.png';

/// Every foot print file by name, for the background.
Map<String, Uint8List> footprintFilesJob(Object? _) {
  final files = <String, Uint8List>{};
  final list = <Object?>[];
  for (final (:body, :creator, :sole, :step) in everySole()) {
    final prints = printsOf(sole);
    final stem = '${body}_${sole.shoe}';
    final all = spatterTint(prints.picture);
    files['${stem}_all_tint.png'] = encodePng(all);
    for (final l in PrintLevel.values) {
      for (final left in [true, false]) {
        files[footprintFile(body, sole.shoe, l, left)] = encodePng(
          spatterTint(prints.single(l, left: left)),
        );
      }
    }
    list.add({
      'body': body,
      'creator': creator,
      ...footprintJson(sole, prints, step),
      'all': '${stem}_all_tint.png',
      'files': {
        for (final l in PrintLevel.values)
          l.name: {
            'left_foot': footprintFile(body, sole.shoe, l, true),
            'right_foot': footprintFile(body, sole.shoe, l, false),
          },
      },
    });
  }
  files[footprintsFile] = _json({
    'format': 'footprints/1',
    'filter': 'nearest',
    'blend': 'alpha',
    'fade': 'opacity',
    'light': 'scene',
    'levels': [
      for (final l in PrintLevel.values)
        {'id': l.name, 'label': l.label, 'note': l.note},
    ],
    'colours': {
      for (final c in bodyBloodTints)
        c.id: {'wet': bloodFactor(c.wet), 'dried': bloodFactor(c.dried)},
    },
    'soles': list,
  });
  return files;
}
