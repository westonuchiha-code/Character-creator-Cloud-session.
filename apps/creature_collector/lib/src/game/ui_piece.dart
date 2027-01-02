/// One of the Game UI's pieces: its picture and what its file says of it.
library;

import 'dart:convert';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:engine3d/engine3d.dart' show imageFromBytes;
import 'package:material_ui/material_ui.dart';

import '../exports/glb.dart' show Json;

typedef ReadFile = Future<Uint8List> Function(String path);

class UiPiece {
  UiPiece(this.image, this.about);

  static Future<UiPiece> load(ReadFile file, String name) async => UiPiece(
    await imageFromBytes(Uint8List.fromList(await file('$name.png'))),
    jsonDecode(utf8.decode(await file('$name.ui.json'))) as Json,
  );

  final ui.Image image;
  final Json about;
  late final double wide = (about['frameWidth']! as num).toDouble();
  late final double high = (about['frameHeight']! as num).toDouble();
  late final List<num>? _pivot = (about['pivotPx'] as List?)?.cast<num>();

  static final _paint = Paint()..filterQuality = FilterQuality.none;

  void draw(Canvas c, Offset at, double dot, [int frame = 0]) =>
      c.drawImageRect(
        image,
        Rect.fromLTWH(frame * wide, 0, wide, high),
        at & Size(wide * dot, high * dot),
        _paint,
      );

  /// With the spot it marks at [at].
  void drawAt(Canvas c, Offset at, double dot, [int frame = 0]) =>
      draw(c, at - Offset(_pivot![0] * dot, _pivot[1] * dot), dot, frame);

  /// Stretched over [r], its edges as drawn.
  void drawOver(Canvas c, Rect r, double dot, [int frame = 0]) {
    final s = about['slice']! as Json;
    double of(String k) => (s[k]! as num).toDouble();
    final xs = [0.0, of('left'), wide - of('right'), wide];
    final ys = [0.0, of('top'), high - of('bottom'), high];
    final xd = [
      r.left,
      r.left + xs[1] * dot,
      r.right - of('right') * dot,
      r.right,
    ];
    final yd = [
      r.top,
      r.top + ys[1] * dot,
      r.bottom - of('bottom') * dot,
      r.bottom,
    ];
    for (var i = 0; i < 3; i++) {
      for (var j = 0; j < 3; j++) {
        c.drawImageRect(
          image,
          Rect.fromLTRB(
            xs[i],
            ys[j],
            xs[i + 1],
            ys[j + 1],
          ).shift(Offset(frame * wide, 0)),
          Rect.fromLTRB(xd[i], yd[j], xd[i + 1], yd[j + 1]),
          _paint,
        );
      }
    }
  }
}

/// Many small pictures in one file, each by its name.
class Pictures {
  Pictures._(this.image, this._side, this._across, this._at);

  static Future<Pictures> load(ReadFile file, String name) async {
    final about = jsonDecode(utf8.decode(await file('$name.json'))) as Json;
    return Pictures._(
      await imageFromBytes(Uint8List.fromList(await file('$name.png'))),
      (about['size']! as num).toDouble(),
      about['across']! as int,
      {
        for (final (i, n) in (about['names']! as List).cast<String>().indexed)
          n: i,
      },
    );
  }

  final ui.Image image;
  final double _side;
  final int _across;
  final Map<String, int> _at;

  /// Where [name]'s picture is in it (null: it has none).
  Rect? of(String name) => switch (_at[name]) {
    null => null,
    final i => Rect.fromLTWH(
      (i % _across) * _side,
      (i ~/ _across) * _side,
      _side,
      _side,
    ),
  };
}
