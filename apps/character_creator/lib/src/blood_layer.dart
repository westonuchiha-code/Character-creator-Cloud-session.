// Blood on characters and the prints their shoes leave: vfx_kit's
// pictures put together with character_kit's layout and soles, into a
// character's .glb (both creators') and files of their own. Pure.
import 'dart:typed_data';

import 'package:character_kit/facet.dart';
import 'package:vfx_kit/vfx_kit.dart'
    show
        BloodTones,
        BodyBlood,
        PrintLevel,
        ShoePrints,
        Spatter,
        SpatterTone,
        bloodColours,
        bodyBloods,
        encodePng,
        renderSpatter,
        spatterTint;

final _drawn = <String, Spatter>{};

/// The body blood [b] laid out for characters.
Spatter bodyBloodPicture(BodyBlood b) =>
    _drawn[b.id] ??= b.picture(bodyBloodCells, bodyBloodSize);

List<BloodPicture>? _pictures;

/// Every body blood as a .glb carries it: grey, to tint.
List<BloodPicture> get bodyBloodPictures => _pictures ??= [
  for (final b in bodyBloods)
    (
      id: b.id,
      label: b.label,
      note: b.note,
      png: encodePng(spatterTint(bodyBloodPicture(b))),
    ),
];

// The colour that makes the grey pictures' plain tone [rgb].
int _tintTo(int rgb) {
  final g = SpatterTone.grey[SpatterTone.body];
  int ch(int s) => (((rgb >> s) & 255) * 255 / g).round().clamp(0, 255);
  return ch(16) << 16 | ch(8) << 8 | ch(0);
}

/// The colours those are multiplied by.
final List<BloodColour> bodyBloodTints = [
  for (final c in bloodColours)
    (id: c.name, wet: _tintTo(c.body), dried: _tintTo(c.driedBody)),
];

/// The prints of [sole], every level, left and right.
ShoePrints printsOf(FootSole sole) => ShoePrints(
  id: sole.shoe,
  tread: sole.tread,
  length: sole.length,
  breadth: sole.breadth,
);

/// What a character's file says about its prints; [step] is how long its
/// steps are, heel to heel (metres).
Map<String, Object?> footprintJson(
  FootSole sole,
  ShoePrints prints,
  double step,
) {
  double r(double v) => double.parse(v.toStringAsFixed(4));
  return {
    'shoe': sole.shoe,
    'label': sole.label,
    'tread': sole.tread,
    'length': r(sole.length),
    'width': r(sole.breadth),
    'out': r(sole.x),
    'ahead': r(sole.z),
    'step': r(step),
    ...prints.layoutJson(),
  };
}

/// [glb] with the blood layer; [sole]: its prints' picture and numbers
/// too.
Uint8List bloodyGlb(
  Uint8List glb, {
  BloodWear? worn,
  BodyPoint? headTop,
  FootSole? sole,
  double step = 0.7,
}) {
  final prints = sole == null ? null : printsOf(sole);
  return withBodyBlood(
    glb,
    pictures: bodyBloodPictures,
    colours: bodyBloodTints,
    worn: worn,
    headTop: headTop,
    footprints: prints == null
        ? null
        : (
            png: encodePng(spatterTint(prints.picture)),
            data: footprintJson(sole!, prints, step),
          ),
  );
}

/// How long a character's steps are, by its legs (a walk's).
double stepOf(FacetSpec s) => s.legTopY * 0.82;

/// Every colour of a picture, by the end of its file name.
Map<String, Uint8List> bloodColourFiles(String stem, Spatter s) => {
  '${stem}_tint.png': encodePng(spatterTint(s)),
  for (final BloodTones c in bloodColours) ...{
    '${stem}_${c.name}.png': encodePng(renderSpatter(s, c)),
    '${stem}_${c.name}_dried.png': encodePng(renderSpatter(s, c, dried: true)),
  },
};

/// The names of the print levels, wettest first.
List<String> get printLevelNames => [for (final l in PrintLevel.values) l.name];
