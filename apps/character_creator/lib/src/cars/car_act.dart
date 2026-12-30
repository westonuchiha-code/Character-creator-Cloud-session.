// A car acting on the preview: one of car_kit's feelings or status
// effects, played over and over on the car on show, with its effects.
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:app_shell/app_shell.dart' show runInBackground;
import 'package:car_kit/acts.dart' hide key;
import 'package:car_kit/car_kit.dart' show Car;
import 'package:engine3d/engine3d.dart';
import 'package:vfx_kit/vfx_kit.dart' as vfx;

/// The frames of [fx], 96 pixels square and more, premultiplied, each
/// with the part of it that glows if only part of it does (null: not).
List<(Uint32List, Uint32List?, int)> actFramesJob(vfx.VfxEffect fx) => [
  for (final f in vfx.renderFrames(fx, size: 96, room: true))
    (
      _premultiplied(f, 0, 0, f.width, f.height),
      f.glow == null
          ? null
          : _premultiplied(glowPart(f), 0, 0, f.width, f.height),
      f.width,
    ),
];

Uint32List _premultiplied(vfx.FxImage f, int x0, int y0, int w, int h) {
  final px = Uint32List(w * h);
  for (var y = 0; y < h; y++) {
    for (var x = 0; x < w; x++) {
      final i = ((y0 + y) * f.width + x0 + x) * 4, a = f.rgba[i + 3];
      int pm(int c) => (c * a + 127) ~/ 255;
      px[y * w + x] =
          a << 24 |
          pm(f.rgba[i]) << 16 |
          pm(f.rgba[i + 1]) << 8 |
          pm(f.rgba[i + 2]);
    }
  }
  return px;
}

/// Plays acts on one [car], which stands in [parent].
class CarActor {
  CarActor(this.car, this.parent);
  final Car car;
  final Node parent;
  ActRig? _rig;

  Act? _act;

  /// The act asked for (its pictures may still be on their way).
  Act? get act => _act;

  /// Its effects' pictures, by the effect.
  Map<String, List<ui.Image>>? _cards;

  /// Of the effects that partly glow, that part of each picture.
  Map<String, List<ui.Image>> _glows = const {};

  /// The light the scene puts on things (0xFFRRGGBB): the smoke and water
  /// of its effects take it, their fire and sparks do not.
  int light = 0xFFFFFFFF;
  List<ui.Image> _emote = const [];
  final _starts = <Fx, Vector3>{};
  double _t = 0;
  Pose _pose = Pose();
  bool _gone = false;

  /// Its pictures are made and it is acting.
  bool get playing => _act != null && _cards != null;

  /// The whole car as it acts, in the scene.
  Node get stage => _rig!.stage;

  /// Where on the ground the car is now (a stunt drives round).
  Vector3 get where => _rig!.where;

  /// Seconds into the act.
  double get time => _t;

  /// Plays the act [name] from its start (null: stops, the car stood as
  /// it was; what is open and lit is the caller's to set again).
  Future<void> play(String? name) async {
    final next = carActs.where((a) => a.name == name).firstOrNull;
    if (identical(next, _act)) return;
    _stop();
    if (next == null) return;
    _act = next;
    final cards = <String, List<ui.Image>>{};
    final glows = <String, List<ui.Image>>{};
    void drop() {
      _release(cards);
      _release(glows);
    }

    var emote = const <ui.Image>[];
    try {
      // (What the act draws, off the UI thread, one effect after another.)
      final emoteId = _emoteOf(next);
      for (final fx in {
        for (final f in next.fx) f.fx,
        if (_washes(next)) vfx.washerDrops,
      }) {
        final frames = await runInBackground(actFramesJob, fx);
        if (_gone || !identical(_act, next)) return drop();
        cards[fx.name] = [
          for (final (px, _, n) in frames) await imageFromArgb(px, n, n),
        ];
        if (vfx.pictureLight(fx) == vfx.PictureLight.mixed) {
          glows[fx.name] = [
            for (final (_, px, n) in frames) await imageFromArgb(px!, n, n),
          ];
        }
      }
      if (emoteId != null) {
        const n = vfx.emoteSize;
        final sheet = vfx.emoteSheet(vfx.emoteSprite(emoteId));
        emote = [
          for (var i = 0; i < 4; i++)
            await imageFromArgb(_premultiplied(sheet, i * n, 0, n, n), n, n),
        ];
      }
    } catch (_) {
      if (identical(_act, next)) _act = null;
      drop();
      rethrow;
    }
    if (_gone || !identical(_act, next)) {
      emote.forEach(releaseImage);
      return drop();
    }
    final rig = _rig ??= ActRig(car);
    parent.children.remove(car.root);
    parent.add(rig.stage);
    // Where each effect starts: the car's point as it is then.
    for (final f in next.fx) {
      rig.apply(_poseAt(next, f.at));
      _starts[f] = rig.at(f.on, f.off);
    }
    _cards = cards;
    _glows = glows;
    _emote = emote;
    _t = 0;
    step(0);
  }

  static Iterable<double> _times(Act a) sync* {
    for (var i = 0; i < a.seconds * actRate; i++) {
      yield i / actRate;
    }
  }

  Pose _poseAt(Act a, double t) {
    final p = Pose();
    a.pose(p, t, (_rig ??= ActRig(car)).stance);
    return p;
  }

  String? _emoteOf(Act a) =>
      [for (final t in _times(a)) ?_poseAt(a, t).emote].firstOrNull;
  bool _washes(Act a) => _times(a).any((t) => _poseAt(a, t).wash != null);

  void _stop() {
    if (playing) {
      final rig = _rig!..rest();
      parent.children.remove(rig.stage);
      // (Its root is under the rig from now on: the rig stands still.)
      parent.add(rig.stage);
      _release(_cards!);
      _release(_glows);
      _emote.forEach(releaseImage);
    }
    _act = null;
    _cards = null;
    _glows = const {};
    _emote = const [];
    _starts.clear();
  }

  static void _release(Map<String, List<ui.Image>> cards) {
    for (final c in cards.values) {
      c.forEach(releaseImage);
    }
  }

  void dispose() {
    _stop();
    _gone = true;
    if (_rig case final r?) parent.children.remove(r.stage);
  }

  /// On by [dt] seconds.
  void step(double dt) {
    final a = _act!;
    _t = (_t + dt) % a.seconds;
    _rig!.apply(_pose = _poseAt(a, _t));
  }

  /// The car's colour as the act has it: drained, then laid over (null:
  /// its own).
  ui.ColorFilter? get tone {
    final g = _pose.grey, k = _pose.tintK;
    if (g <= 0.004 && k <= 0.004) return null;
    const luma = [0.3, 0.59, 0.11];
    return ui.ColorFilter.matrix([
      for (final (row, shift) in const [(0, 16), (1, 8), (2, 0)]) ...[
        for (var c = 0; c < 3; c++)
          (1 - k) * ((c == row ? 1 - g : 0) + g * luma[c]) +
              k * ((_pose.tint >> shift) & 0xFF) / 340 * luma[c],
        0,
        k * ((_pose.tint >> shift) & 0xFF) * 0.45,
      ],
      0,
      0,
      0,
      1,
      0,
    ]);
  }

  /// The effects showing now, far ones first.
  List<(Fx, ui.Image, Vector3, ui.Image?)> _showing(ActView view) {
    final a = _act!, rig = _rig!;
    final out = <(Fx, ui.Image, Vector3, ui.Image?)>[];
    for (final f in a.fx) {
      var age = _t - f.at;
      // (One with an end has gone out by the time the act comes round.)
      if (a.dissolve == 0 && age < 0 && f.until.isInfinite) age += a.seconds;
      if (age < 0 || _t > f.until) continue;
      final n = (age * f.fx.fps * f.rate).floor();
      if (!f.fx.loop && n >= f.fx.frames) continue;
      out.add((
        f,
        _cards![f.fx.name]![n % f.fx.frames],
        f.stay
            ? rig.at(f.on, f.off)
            : _starts[f]! + (f.drift ?? Vector3.zero()) * age,
        _glows[f.fx.name]?[n % f.fx.frames],
      ));
    }
    double far(Vector3 v) => view.project(v).$3;
    return out..sort((x, y) => far(y.$3).compareTo(far(x.$3)));
  }

  /// Whether the car hides [f] where it is in front of it: what lies on
  /// the ground, and what stands on the ground beyond it.
  bool _hidden(ActView view, Fx f, Vector3 at) {
    if (f.behind || f.fx.flat) return true;
    final off = f.off;
    return f.on == 'ground' &&
        f.stay &&
        off != null &&
        off.x * off.x + off.z * off.z > 1 &&
        view.project(at).$3 > view.project(_rig!.at('ground')).$3;
  }

  /// What is drawn before the car.
  void under(ui.Canvas canvas, ActView view) {
    for (final (f, card, at, glow) in _showing(view)) {
      if (!_hidden(view, f, at)) continue;
      canvas.save();
      if (f.behind && f.on == 'ground') {
        // (The ground hides what of it would be under it.)
        final y = view.at(Vector3(at.x, 0, at.z)).dy;
        canvas.clipRect(ui.Rect.fromLTRB(0, 0, view.width, math.max(0, y)));
      }
      drawActEffect(canvas, view, _rig!, f, card, at, light: light, glow: glow);
      canvas.restore();
    }
  }

  /// What is drawn over the car.
  void over(ui.Canvas canvas, ActView view) {
    final rig = _rig!, p = _pose, showing = _showing(view);
    // (A fire in the cabin: seen through its windows.)
    if (showing.any((s) => s.$1.inside)) {
      canvas
        ..save()
        ..clipPath(glassPath(view, rig));
      for (final (f, card, at, glow) in showing) {
        if (!f.inside) continue;
        drawActEffect(canvas, view, rig, f, card, at, light: light, glow: glow);
      }
      canvas.restore();
    }
    if (p.wash case final a?) {
      final n = ((a - washerWets) * vfx.washerDrops.fps).floor();
      final cards = _cards![vfx.washerDrops.name]!;
      if (n >= 0 && n < cards.length) {
        canvas
          ..save()
          ..clipPath(glassPath(view, rig, screenOnly: true));
        drawWater(canvas, view, rig, cards[n], a, light: light);
        canvas.restore();
      }
      drawJets(canvas, view, rig, a, light: light);
    }
    for (final (f, card, at, glow) in showing) {
      if (f.inside || _hidden(view, f, at)) continue;
      drawActEffect(canvas, view, rig, f, card, at, light: light, glow: glow);
    }
    drawLampGlow(canvas, view, rig, p);
    drawBubble(canvas, view, rig, p, _t);
    drawStrands(canvas, view, rig, p);
    if (p.emote != null && p.emoteK > 0.05 && _emote.isNotEmpty) {
      const n = vfx.emoteSize;
      final card = _emote[p.emoteK > 0.9 ? 3 : (p.emoteK > 0.55 ? 1 : 0)];
      final at = view.at(rig.at('roof', Vector3(0, 0.12, 0)));
      final side = 96 * view.unit;
      canvas.drawImageRect(
        card,
        ui.Rect.fromLTWH(0, 0, n.toDouble(), n.toDouble()),
        ui.Rect.fromLTWH(
          at.dx - vfx.emoteAnchorX * side / n,
          math.max(2, at.dy - vfx.emoteAnchorY * side / n),
          side,
          side,
        ),
        ui.Paint()..filterQuality = ui.FilterQuality.none,
      );
    }
    if (p.flash > 0) {
      canvas.drawRect(
        ui.Rect.fromLTWH(0, 0, view.width, view.height),
        ui.Paint()
          ..color = ui.Color.fromRGBO(255, 255, 255, p.flash.clamp(0.0, 1.0)),
      );
    }
  }
}
