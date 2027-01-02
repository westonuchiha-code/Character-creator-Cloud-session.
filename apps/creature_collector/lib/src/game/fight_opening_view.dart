/// How the screen goes from walking to fighting: an exported fight opening
/// (assets/exports/fightOpenings) played over the picture when a fight
/// starts. All it knows of an opening is the exported file.
library;

import 'dart:convert';
import 'dart:ui' as ui;

import 'package:engine3d/engine3d.dart'
    show FightOpeningNow, FightOpeningPlayer, FightOpenings, releaseImage;
import 'package:flutter/widgets.dart';

import '../scene/world_view.dart' show ReadFile;

/// The opening each kind of fight begins with here. Any other of the file
/// can be put in its place by name ([FightOpeningView.choose]):
/// torn_paper, crayon_scribble, blinds, tv_static, eyes_in_the_dark,
/// tape_tracking, ink_blot, rising_water, jaws, falling_tiles,
/// scratched_record, equalizer, spray_paint, shattering_glass,
/// stage_curtain, gold_diamonds, halftone_dots, slime_drip, cobweb,
/// glitch_blocks, stitched_shut, pocket_watch.
const fightOpeningPicks = {
  'wild_day': 'torn_paper',
  'wild_night': 'tv_static',
  'warden': 'scratched_record',
  'rival': 'spray_paint',
};

/// The kind of fight, as [fightOpeningPicks] names them.
String fightOpeningCase({
  required bool wild,
  required bool warden,
  required bool night,
}) =>
    wild ? (night ? 'wild_night' : 'wild_day') : (warden ? 'warden' : 'rival');

class FightOpeningView {
  FightOpeningView._(this._file, this.all);

  /// The openings as exported (null: they were not exported, and fights
  /// start as they did without them).
  static Future<FightOpeningView?> load(
    ReadFile file, {
    Map<String, String> picks = fightOpeningPicks,
  }) async {
    try {
      final json = jsonDecode(
        utf8.decode(await file('$_folder/fight_openings.json')),
      ) as Map<String, Object?>;
      final view = FightOpeningView._(file, FightOpenings(json));
      for (final MapEntry(:key, :value) in picks.entries) {
        await view.choose(key, value);
      }
      return view;
    } catch (_) {
      return null;
    }
  }

  static const _folder = 'fightOpenings';
  final ReadFile _file;
  final FightOpenings all;
  final _picked = <String, String>{};
  final _sheets = <String, ui.Image>{};

  /// From now on a [which] fight (`wild_day`, `warden`...) opens with the
  /// opening called [name].
  Future<void> choose(String which, String name) async {
    final o = all[name];
    if (o == null) throw ArgumentError('no fight opening called $name');
    if (!_sheets.containsKey(name)) {
      final codec = await ui.instantiateImageCodec(
        await _file('$_folder/${o.image}'),
      );
      _sheets[name] = (await codec.getNextFrame()).image;
    }
    _picked[which] = name;
  }

  FightOpeningPlayer? _playing;
  double _t = 0;
  bool _hurried = false;

  /// How many times as fast it goes once it is hurried.
  static const hurry = 3.0;

  /// Whether one is on the screen.
  bool get playing => _playing != null;

  /// A [which] fight is to begin: its opening starts, if it has not.
  /// True once the screen is covered and the fight can be shown under it
  /// (at once, for a kind with no opening).
  bool covered(String which) {
    if (_playing == null) {
      final o = all[_picked[which] ?? ''];
      if (o == null) return true;
      _playing = o;
      _t = 0;
      _hurried = false;
    }
    return _t >= _playing!.swapAt;
  }

  /// Time goes by; [hurried]: the button to get on with it was pressed.
  void advance(double dt, {bool hurried = false}) {
    final o = _playing;
    if (o == null) return;
    _hurried |= hurried;
    _t += dt * (_hurried ? hurry : 1);
    if (_t >= o.seconds) _playing = null;
  }

  FightOpeningNow? get now => _playing?.at(_t);

  /// What the picture underneath is multiplied by (red, green, blue).
  (double, double, double) get multiply => now?.multiply ?? (1, 1, 1);

  /// Where the picture underneath, [size] big, is drawn.
  Matrix4 moved(Size size) {
    final n = now;
    if (n == null || (n.zoom == 1 && n.shakeX == 0 && n.shakeY == 0)) {
      return Matrix4.identity();
    }
    final cx = size.width / 2, cy = size.height / 2;
    return Matrix4.identity()
      ..translateByDouble(
        cx + n.shakeX * size.height,
        cy + n.shakeY * size.height,
        0,
        1,
      )
      ..scaleByDouble(n.zoom, n.zoom, 1, 1)
      ..translateByDouble(-cx, -cy, 0, 1);
  }

  /// Draws it over a picture [size] big.
  void paint(Canvas canvas, Size size) {
    final o = _playing, n = now;
    if (o == null || n == null) return;
    final area = Offset.zero & size;
    if (n.flash > 0) {
      canvas.drawRect(
        area,
        Paint()
          ..color = Color(0xFF000000 | n.flashColour)
              .withValues(alpha: n.flash),
      );
    }
    final sheet = _sheets[o.name];
    if (sheet == null || n.frame < 0) return;
    final (l, t, w, h) = o.source(n.frame, size.width, size.height);
    canvas.drawImageRect(
      sheet,
      Rect.fromLTWH(l, t, w, h),
      area,
      Paint()
        ..filterQuality = o.nearest ? FilterQuality.none : FilterQuality.low,
    );
  }

  void dispose() {
    for (final s in _sheets.values) {
      releaseImage(s);
    }
    _sheets.clear();
  }
}

/// Paints the opening over the game's picture.
class FightOpeningPainter extends CustomPainter {
  FightOpeningPainter(this.view, Listenable tick) : super(repaint: tick);
  final FightOpeningView? Function() view;

  @override
  void paint(Canvas canvas, Size size) => view()?.paint(canvas, size);

  @override
  bool shouldRepaint(FightOpeningPainter old) => true;
}
