/// The Character Creator (non-anime)'s Face page: the whole face it
/// starts from, its skin tone, and any eyes, eyebrows, nose and lips in
/// the face's own place, each shown as a picture and tried on the
/// character before it is chosen. (What a face is: character_kit's
/// `face_look.dart`; its pictures: `face_art.dart`.)
library;

import 'dart:math' as math;
import 'dart:typed_data';

import 'package:character_kit/realistic.dart';
import 'package:material_ui/material_ui.dart';

import '../rows.dart';

/// The parts a face can have in place of its own.
enum RFacePart {
  eyes('Eye shape', RFaceSheet.eyes, 73, 92),
  brows('Eyebrows', RFaceSheet.brows, 62, 92),
  nose('Nose', RFaceSheet.noses, 90, 54),
  lips('Lips', RFaceSheet.lips, 121, 62);

  const RFacePart(this.label, this.sheet, this.middle, this.span);
  final String label;
  final RFaceSheet sheet;

  /// Where on its tile it is: its middle's height, and how much of the
  /// tile shows it well.
  final int middle, span;

  int? of(RFaceLook f) => switch (this) {
    eyes => f.eyes,
    brows => f.brows,
    nose => f.nose,
    lips => f.lips,
  };

  /// [f] with number [to] of them (null: the face's own).
  RFaceLook on(RFaceLook f, int? to) => switch (this) {
    eyes => f.copyWith(eyes: () => to),
    brows => f.copyWith(brows: () => to),
    nose => f.copyWith(nose: () => to),
    lips => f.copyWith(lips: () => to),
  };
}

/// What a whole face is called: "Woman 3", "Man 12".
String faceName(int head) => head < RFaceArt.women
    ? 'Woman ${head + 1}'
    : 'Man ${head - RFaceArt.women + 1}';

/// The choice that leaves a part as the face has it.
const facesOwn = "Face's own";

/// The page's rows for picking the face and what is in it.
List<PageRow> realisticFaceRows({
  required RealisticDesign design,
  required ValueChanged<RealisticDesign> onSet,
  required ValueChanged<RealisticDesign?> onPreview,
}) {
  final f = design.face;
  Choice choice(
    String label, {
    required bool on,
    required RFaceLook to,
    Widget Function()? picture,
  }) => Choice(
    label,
    selected: on,
    pick: () => onSet(design.copyWith(face: to)),
    preview: () => onPreview(design.copyWith(face: to)),
    picture: picture,
  );
  void end() => onPreview(null);

  // (Its own sex's faces first; the other's fit as well.)
  const women = RFaceArt.women, heads = RFaceArt.heads;
  final order = [
    for (var i = 0; i < heads; i++)
      design.sex == RealisticSex.female ? i : (i + women) % heads,
  ];
  final skin = f.skin != null
      ? RFaceArt.swatch(f.skin!)
      : RFacePainter.of(f, design.sex).skin;
  return [
    ChoiceRow(
      'Face',
      [
        for (final h in order)
          choice(
            faceName(h),
            on: f.head == h,
            to: f.copyWith(head: () => h),
            picture: () => FaceTile.head(h),
          ),
      ],
      none: 'Plain',
      endPreview: end,
    ),
    ChoiceRow(
      'Skin tone',
      [
        // (A plain face is always in one of the tones.)
        if (f.head != null)
          choice(
            facesOwn,
            on: f.tone == null,
            to: f.copyWith(tone: () => null),
          ),
        for (var i = 0; i < RFaceArt.tones; i++)
          choice(
            '${i + 1}',
            on: f.skin == i,
            to: f.copyWith(tone: () => i),
            picture: () => FaceTile.tone(i),
          ),
      ],
      endPreview: end,
      tile: 0.7,
    ),
    for (final p in RFacePart.values)
      ChoiceRow(
        p.label,
        [
          choice(facesOwn, on: p.of(f) == null, to: p.on(f, null)),
          for (var i = 0; i < RFaceArt.parts; i++)
            choice(
              '${i + 1}',
              on: p.of(f) == i,
              to: p.on(f, i),
              picture: () => FaceTile.part(p, i, skin),
            ),
        ],
        endPreview: end,
        tile: 0.85,
      ),
  ];
}

/// A row that only steps through its values (the beard's, the
/// moustache's...), among the rows with pictures.
class StepRow extends ChoiceRow {
  StepRow(String label, {required this.shown, required this.onStep})
    : super(label, const []);
  final String Function() shown;
  final void Function(int direction) onStep;

  @override
  String get value => shown();

  @override
  bool get opensGrid => false;

  @override
  bool get steps => true;

  @override
  bool step(int dir) {
    onStep(dir);
    return true;
  }
}

/// A face's, a tone's or a part's own picture.
class FaceTile extends StatelessWidget {
  const FaceTile.head(this.index, {super.key}) : part = null, skin = null;
  const FaceTile.tone(this.index, {super.key}) : part = null, skin = (0, 0, 0);
  const FaceTile.part(
    RFacePart this.part,
    this.index,
    (double, double, double) this.skin, {
    super.key,
  });

  final RFacePart? part;
  final int index;
  final (double, double, double)? skin;

  static final _made = <String, Uint8List>{};

  static double _smooth(double a, double b, double x) {
    final t = ((x - a) / (b - a)).clamp(0.0, 1.0);
    return t * t * (3 - 2 * t);
  }

  Uint8List get _png {
    if (_made.length > 300) _made.clear();
    return _made.putIfAbsent('${part?.name} $index $skin', () {
      final p = part;
      // (Straight from the art: a tile's square about what it shows, on
      // the character's own skin, or a whole head on a plain ground.)
      const ground = (0.36, 0.38, 0.44);
      final n = p?.span ?? 150;
      final x0 = 80 - n ~/ 2, y0 = p == null ? 6 : p.middle - n ~/ 2;
      final t = RFaceArt.of(p?.sheet ?? RFaceSheet.headFront, index);
      final under = skin ?? ground;
      final from = p == null ? ground : RFaceArt.partSkin(index);
      final bright = math.max(0.01, (from.$1 + from.$2 + from.$3) / 3);
      final px = Uint8List(n * n * 4);
      for (var i = 0; i < n * n; i++) {
        final o = ((y0 + i ~/ n) * RFaceArt.tile + x0 + i % n) * 4;
        var r = t.px[o], g = t.px[o + 1], b = t.px[o + 2];
        final a = t.px[o + 3];
        if (p != null && p != RFacePart.brows) {
          // (Its skin to the character's; not an eye's white or iris.)
          final w =
              _smooth(0.12, 0.3, (r - b) / math.max(r, 0.01)) *
              _smooth(0.3, 0.6, (r + g + b) / 3 / bright) *
              (p == RFacePart.lips ? 0.6 : 1);
          r *= 1 + (under.$1 / from.$1 - 1) * w;
          g *= 1 + (under.$2 / from.$2 - 1) * w;
          b *= 1 + (under.$3 / from.$3 - 1) * w;
        }
        int ch(double v, double u) =>
            ((u + (v - u) * a) * 255).round().clamp(0, 255);
        px[i * 4] = ch(r, under.$1);
        px[i * 4 + 1] = ch(g, under.$2);
        px[i * 4 + 2] = ch(b, under.$3);
        px[i * 4 + 3] = 255;
      }
      return rPng(px, n, n);
    });
  }

  @override
  Widget build(BuildContext context) {
    if (part == null && skin != null) {
      final (r, g, b) = RFaceArt.swatch(index);
      return ColoredBox(
        color: Color.from(alpha: 1, red: r, green: g, blue: b),
        child: const SizedBox.expand(),
      );
    }
    return Image.memory(_png, fit: BoxFit.cover, gaplessPlayback: true);
  }
}
