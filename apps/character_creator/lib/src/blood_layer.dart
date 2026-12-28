// Blood on characters and the prints their shoes leave: vfx_kit's
// pictures put together with character_kit's layout and soles, into a
// character's .glb (both creators') and files of their own.
import 'dart:convert';
import 'dart:typed_data';

import 'package:character_kit/facet.dart';
import 'package:engine3d/engine3d.dart' show imageFromArgb;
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
  FootSole? sole,
  double step = 0.7,
}) {
  final prints = sole == null ? null : printsOf(sole);
  return withBodyBlood(
    glb,
    pictures: bodyBloodPictures,
    colours: bodyBloodTints,
    worn: worn,
    footprints: prints == null
        ? null
        : (
            png: encodePng(spatterTint(prints.picture)),
            data: footprintJson(sole!, prints, step),
          ),
  );
}

/// A base-set character's finished [glb] with the blood layer, the blood
/// its [design] wears, and its shoes' prints.
Uint8List characterBloodGlb(Uint8List glb, CharacterDesign design) {
  final spec = design.toSpec();
  return bloodyGlb(
    glb,
    worn: design.blood,
    sole: facetSole(spec),
    step: stepOf(spec),
  );
}

/// A piece worn on a character ([frame]: whose): its places in the blood
/// pictures, and the blood [worn], if any (that picture alone goes in).
Uint8List garmentBloodGlb(Uint8List glb, BloodFrame? frame, BloodWear? worn) =>
    withBodyBlood(
      glb,
      pictures: [
        for (final p in bodyBloodPictures)
          if (p.id == worn?.look) p,
      ],
      colours: bodyBloodTints,
      worn: worn,
      frame: frame,
    );

/// An equip set's files with the blood layer in the body and every
/// piece, and its list's sizes put right.
Map<String, Uint8List> equipSetWithBlood(
  Map<String, Uint8List> files,
  CharacterDesign player,
) {
  final index =
      jsonDecode(utf8.decode(files[equipSetFile]!)) as Map<String, Object?>;
  final bodyFile = (index['body']! as Map)['file']! as String;
  final frame = BloodFrame.of(files[bodyFile]!);
  final out = {
    for (final e in files.entries)
      e.key: e.key == bodyFile
          ? characterBloodGlb(e.value, player)
          : e.key.endsWith('.glb')
          ? garmentBloodGlb(e.value, frame, player.blood)
          : e.value,
  };
  void sizes(Object? j) {
    if (j is Map) {
      final n = out[j['file']]?.length;
      if (n != null && j['bytes'] is int) j['bytes'] = n;
      j.values.forEach(sizes);
    } else if (j is List) {
      j.forEach(sizes);
    }
  }

  sizes(index);
  out[equipSetFile] = utf8.encode(
    const JsonEncoder.withIndent('  ').convert(index),
  );
  return out;
}

/// Puts the blood [worn] (null: none) on a character in a scene.
Future<void> putBloodOn(FacetCharacter c, BloodWear? worn) async {
  final look = bodyBloods.where((b) => b.id == worn?.look).firstOrNull;
  if (look == null) return c.wearBlood(null);
  final t = bodyBloodTints.where((t) => t.id == worn!.colour).firstOrNull;
  final tint = t ?? bodyBloodTints.first;
  final pic = spatterTint(bodyBloodPicture(look));
  final argb = Uint32List(pic.width * pic.height);
  for (var i = 0; i < argb.length; i++) {
    final p = pic.rgba, a = p[i * 4 + 3];
    if (a == 0) continue;
    // (Premultiplied, as pictures are drawn.)
    int ch(int k) => (p[i * 4 + k] * a / 255).round();
    argb[i] = a << 24 | ch(0) << 16 | ch(1) << 8 | ch(2);
  }
  final image = await imageFromArgb(argb, pic.width, pic.height);
  c.wearBlood(
    image,
    color: 0xFF000000 | (worn!.dried ? tint.dried : tint.wet),
    opacity: worn.opacity,
  );
}

/// The choices of a Blood row: none, then every body blood.
BloodWear? stepBlood(BloodWear? now, int by) {
  final ids = [null, for (final b in bodyBloods) b.id];
  final id = ids[(ids.indexOf(now?.look) + by + ids.length) % ids.length];
  return id == null ? null : now?.copyWith(look: id) ?? BloodWear(id);
}

/// The colours of a Blood colour row: each wet, then dried.
BloodWear? stepBloodColour(BloodWear? now, int by) {
  if (now == null) return null;
  final n = bodyBloodTints.length * 2;
  final c = bodyBloodTints.indexWhere((t) => t.id == now.colour);
  final at = ((c < 0 ? 0 : c) * 2 + (now.dried ? 1 : 0) + by + n) % n;
  return now.copyWith(colour: bodyBloodTints[at ~/ 2].id, dried: at.isOdd);
}

/// The steps of a Blood fade row, all of it first.
BloodWear? stepBloodFade(BloodWear? now, int by) {
  if (now == null) return null;
  const s = bloodFadeSteps;
  final at = s.indexWhere((o) => now.opacity >= o);
  final from = at < 0 ? s.length - 1 : at;
  return now.copyWith(opacity: s[(from + by + s.length) % s.length]);
}

String bloodFadeLabel(BloodWear? b) =>
    b == null ? 'None' : '${(b.opacity * 100).round()}% left';

String bloodLabel(BloodWear? b) =>
    bodyBloods.where((l) => l.id == b?.look).firstOrNull?.label ?? 'None';

String bloodColourLabel(BloodWear? b) {
  if (b == null) return 'None';
  final name = '${b.colour[0].toUpperCase()}${b.colour.substring(1)}';
  return b.dried ? '$name, dried' : name;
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
