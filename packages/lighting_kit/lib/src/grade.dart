/// A look's grade: what is done to the finished picture
/// ([LookGrade]). One colour matrix and a vignette, so a game does it in
/// a shader or with a colour filter, and the creators' pictures and
/// videos with [paintGraded].
library;

import 'dart:ui' as ui;

import 'package:engine3d/engine3d.dart' show ImageReleaser, releaseImage;
import 'package:flutter/widgets.dart';

import 'look.dart';

/// The grade's colour matrix: 4 rows of 5 (red, green, blue, alpha,
/// plus), colours 0 to 255, as Flutter's `ColorFilter.matrix` and most
/// engines take it. In order: saturation (toward the picture's grey),
/// the tint multiplied in, contrast about middle grey, brightness.
List<double> gradeMatrix(LookGrade g) {
  const lr = 0.2126, lg = 0.7152, lb = 0.0722;
  final s = g.saturation;
  // Saturation.
  var m = <List<double>>[
    [lr * (1 - s) + s, lg * (1 - s), lb * (1 - s), 0],
    [lr * (1 - s), lg * (1 - s) + s, lb * (1 - s), 0],
    [lr * (1 - s), lg * (1 - s), lb * (1 - s) + s, 0],
  ];
  // The tint, contrast and brightness: each row scaled, then moved.
  final tint = [
    (g.tint >> 16 & 255) / 255,
    (g.tint >> 8 & 255) / 255,
    (g.tint & 255) / 255,
  ];
  final out = <double>[];
  for (var r = 0; r < 3; r++) {
    final k = (1 + (tint[r] - 1) * g.tintAmount) * g.contrast * g.brightness;
    final plus = 127.5 * (1 - g.contrast) * g.brightness;
    out.addAll([m[r][0] * k, m[r][1] * k, m[r][2] * k, 0, plus]);
  }
  out.addAll([0, 0, 0, 1, 0]);
  return out;
}

/// Draws [image] into [rect] with [grade] (null: as it is): the colour
/// matrix, then the vignette (black at the corners, [LookGrade.vignette]
/// of the way, clear from 0.55 of the way out from the middle).
void paintGraded(
  ui.Canvas canvas,
  ui.Image image,
  ui.Rect rect,
  LookGrade? grade, {
  ui.FilterQuality quality = ui.FilterQuality.none,
}) {
  final paint = ui.Paint()..filterQuality = quality;
  if (grade != null) {
    paint.colorFilter = ui.ColorFilter.matrix(gradeMatrix(grade));
  }
  canvas.drawImageRect(
    image,
    ui.Rect.fromLTWH(0, 0, image.width.toDouble(), image.height.toDouble()),
    rect,
    paint,
  );
  final v = grade?.vignette ?? 0;
  if (v > 0) {
    canvas.save();
    canvas.clipRect(rect);
    canvas.drawRect(
      rect,
      ui.Paint()
        ..shader = ui.Gradient.radial(
          rect.center,
          rect.size.longestSide * 0.72,
          [
            const ui.Color(0x00000000),
            ui.Color.fromARGB((v.clamp(0.0, 1.0) * 255).round(), 0, 0, 0),
          ],
          [0.55, 1],
        ),
    );
    canvas.restore();
  }
}

/// [raw] with [grade] done to it, as a new picture ([raw] is let go
/// late, as a drawn picture must be); [raw] itself when there is none.
Future<ui.Image> gradedImage(ui.Image raw, LookGrade? grade) async {
  if (grade == null) return raw;
  final rec = ui.PictureRecorder();
  paintGraded(
    ui.Canvas(rec),
    raw,
    ui.Rect.fromLTWH(0, 0, raw.width.toDouble(), raw.height.toDouble()),
    grade,
  );
  final pic = rec.endRecording();
  try {
    return await pic.toImage(raw.width, raw.height);
  } finally {
    ImageReleaser.instance.releaseLater(pic.dispose);
    releaseImage(raw);
  }
}

/// [child] (a live preview) seen through [grade]: its colour matrix,
/// then the vignette over it. None: [child] as it is.
class Graded extends StatelessWidget {
  const Graded({super.key, required this.grade, required this.child});
  final LookGrade? grade;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final g = grade;
    if (g == null) return child;
    final v = g.vignette.clamp(0.0, 1.0);
    return Stack(
      fit: StackFit.passthrough,
      children: [
        ColorFiltered(
          colorFilter: ui.ColorFilter.matrix(gradeMatrix(g)),
          child: child,
        ),
        if (v > 0)
          Positioned.fill(
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: RadialGradient(
                    radius: 0.72 * 1.4142,
                    colors: [
                      const ui.Color(0x00000000),
                      ui.Color.fromARGB((v * 255).round(), 0, 0, 0),
                    ],
                    stops: const [0.55, 1],
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
