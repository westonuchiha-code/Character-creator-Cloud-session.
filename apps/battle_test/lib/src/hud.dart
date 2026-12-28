/// The battle screen's panels: the party (portraits, names, HP and MP),
/// the command menu, the target's name and HP, the turn order, the round,
/// the action's name, and what is drawn over the 3D view (effects, the
/// numbers, the target marker).
library;

import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:engine3d/engine3d.dart';
import 'package:material_ui/material_ui.dart';

import 'battle.dart';
import 'effects.dart';
import 'look.dart';
import 'show.dart';

/// Where [world] lands on a [size] view through [cam]: the point and its
/// depth (metres ahead), or null behind the camera.
(Offset, double)? project(Camera cam, Size size, Vector3 world) {
  final v = cam.view.transformed3(world);
  final depth = -v.z;
  if (depth < 0.05) return null;
  final f = 1 / math.tan(cam.fov * math.pi / 360);
  final half = size.height / 2;
  return (
    Offset(
      size.width / 2 + v.x / depth * f * half,
      size.height / 2 - v.y / depth * f * half,
    ),
    depth,
  );
}

/// Pixels a metre covers at [depth] through [cam] on a [size] view.
double pixelsPerMetre(Camera cam, Size size, double depth) =>
    (1 / math.tan(cam.fov * math.pi / 360)) * size.height / 2 / depth;

/// One friend's row: portrait, name, HP and MP.
class PartyRow extends StatelessWidget {
  const PartyRow({
    super.key,
    required this.f,
    required this.hp,
    required this.trail,
    required this.portrait,
    required this.u,
    required this.active,
    required this.pulse,
  });
  final Fighter f;

  /// HP shown now (it runs down to the real number) and where it was.
  final double hp, trail;
  final ui.Image? portrait;
  final double u;
  final bool active;
  final double pulse;

  @override
  Widget build(BuildContext context) {
    final share = hp / f.maxHp;
    final glow = active ? 0.65 + 0.35 * pulse : 0.0;
    final out = !f.alive;
    return Transform.translate(
      offset: Offset(active ? -10 * u : 0, 0),
      child: Band(
        slant: 12 * u,
        glow: glow,
        accent: active ? Hue.active : null,
        padding: EdgeInsets.fromLTRB(10 * u, 3 * u, 18 * u, 3 * u),
        child: Row(
          children: [
            _Portrait(image: portrait, u: u, size: 28, dim: out),
            SizedBox(width: 7 * u),
            SizedBox(
              width: 50 * u,
              child: Text(
                f.name,
                style: dialog(u, color: out ? Hue.off : Hue.ink),
              ),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text('HP', style: dialog(u, color: Hue.dim)),
                      const Spacer(),
                      Text(
                        '${hp.round()}',
                        style: arcade(
                          u,
                          color: out
                              ? Hue.hpDanger
                              : share <= 0.25
                              ? Hue.hpLow
                              : Hue.ink,
                        ),
                      ),
                      Text(
                        '/${f.maxHp}',
                        style: arcade(u, cells: 1, color: Hue.dim),
                      ),
                    ],
                  ),
                  SizedBox(height: 2 * u),
                  Gauge(
                    value: share,
                    trail: trail / f.maxHp,
                    color: hpColor(share),
                    height: 4 * u,
                  ),
                  SizedBox(height: 2 * u),
                  Row(
                    children: [
                      Text('MP', style: arcade(u, cells: 1, color: Hue.dim)),
                      SizedBox(width: 4 * u),
                      Expanded(
                        child: Gauge(
                          value: f.mp / math.max(1, f.maxMp),
                          color: Hue.mp,
                          height: 3 * u,
                        ),
                      ),
                      SizedBox(width: 4 * u),
                      SizedBox(
                        width: 18 * u,
                        child: Text(
                          '${f.mp}',
                          textAlign: TextAlign.right,
                          style: arcade(u, cells: 1, color: Hue.mp),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Portrait extends StatelessWidget {
  const _Portrait({
    required this.image,
    required this.u,
    this.size = 28,
    this.frame = Hue.edge,
    this.dim = false,
  });
  final ui.Image? image;
  final double u, size;
  final Color frame;
  final bool dim;

  @override
  Widget build(BuildContext context) => Container(
    width: size * u,
    height: size * u,
    decoration: BoxDecoration(
      color: const Color(0xFF1A2436),
      border: Border.all(color: frame, width: u),
    ),
    child: image == null
        ? null
        : ColorFiltered(
            colorFilter: ColorFilter.mode(
              dim ? const Color(0xA0000000) : const Color(0x00000000),
              BlendMode.srcATop,
            ),
            child: RawImage(image: image, fit: BoxFit.cover),
          ),
  );
}

/// The commands, with the cursor; Skill shows its name and MP cost, Item
/// the potions left. [onPick] for taps.
class CommandMenu extends StatelessWidget {
  const CommandMenu({
    super.key,
    required this.actor,
    required this.cursor,
    required this.allowed,
    required this.potions,
    required this.u,
    required this.pulse,
    required this.onPick,
    required this.targeting,
    this.width,
  });
  final Fighter actor;
  final int cursor;
  final bool Function(Command) allowed;
  final int potions;
  final double u, pulse;
  final void Function(int) onPick;
  final bool targeting;

  /// Its width (narrower on a small screen).
  final double? width;

  @override
  Widget build(BuildContext context) {
    String note(Command c) => switch (c) {
      Command.skill => '${actor.skill.name}  ${actor.skill.cost} MP',
      Command.item => 'Potion x$potions',
      _ => '',
    };
    return SizedBox(
      width: width ?? 196 * u,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Band(
            slant: 8 * u,
            accent: Hue.active,
            padding: EdgeInsets.fromLTRB(12 * u, 4 * u, 22 * u, 4 * u),
            child: Text(
              targeting ? 'Choose a target' : actor.name,
              style: dialog(u, color: Hue.active),
            ),
          ),
          SizedBox(height: 3 * u),
          for (final (i, c) in Command.values.indexed)
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => onPick(i),
              child: Padding(
                padding: EdgeInsets.only(bottom: 2 * u),
                child: Band(
                  slant: 8 * u,
                  glow: i == cursor
                      ? (targeting ? 0.35 : 0.6 + 0.3 * pulse)
                      : 0,
                  padding: EdgeInsets.fromLTRB(8 * u, 5 * u, 14 * u, 5 * u),
                  child: Row(
                    children: [
                      SizedBox(
                        width: 14 * u,
                        child: i == cursor
                            ? Transform.translate(
                                offset: Offset(
                                  targeting ? 0 : -2 * u + 3 * u * pulse,
                                  0,
                                ),
                                child: CustomPaint(
                                  size: Size(9 * u, 11 * u),
                                  painter: _Arrow(
                                    targeting ? Hue.dim : Hue.gold,
                                  ),
                                ),
                              )
                            : null,
                      ),
                      Text(
                        switch (c) {
                          Command.attack => 'Attack',
                          Command.skill => 'Skill',
                          Command.defend => 'Defend',
                          Command.item => 'Item',
                        },
                        style: dialog(u, color: allowed(c) ? Hue.ink : Hue.off),
                      ),
                      const Spacer(),
                      Text(
                        note(c),
                        style: dialog(u, color: allowed(c) ? Hue.dim : Hue.off),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// A cursor: a gold arrow pointing right.
class _Arrow extends CustomPainter {
  _Arrow(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size s) {
    final p = Path()
      ..moveTo(0, 0)
      ..lineTo(s.width, s.height / 2)
      ..lineTo(0, s.height)
      ..lineTo(s.width * 0.3, s.height / 2)
      ..close();
    canvas.drawPath(p.shift(const Offset(1, 1)), Paint()..color = Hue.shadow);
    canvas.drawPath(p, Paint()..color = color);
  }

  @override
  bool shouldRepaint(_Arrow old) => old.color != color;
}

/// The target's name and HP (top right, like the refs' enemy panel).
class TargetPanel extends StatelessWidget {
  const TargetPanel({
    super.key,
    required this.f,
    required this.hp,
    required this.u,
  });
  final Fighter f;
  final double hp;
  final double u;

  @override
  Widget build(BuildContext context) {
    final enemy = f.side == Side.enemy;
    final share = hp / f.maxHp;
    return SizedBox(
      width: 170 * u,
      child: Band(
        slant: 10 * u,
        fadeRight: false,
        accent: enemy ? Hue.enemy : Hue.active,
        padding: EdgeInsets.fromLTRB(14 * u, 4 * u, 10 * u, 5 * u),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Text(
                  enemy ? 'Enemy' : 'Ally',
                  style: dialog(u, color: enemy ? Hue.enemy : Hue.active),
                ),
                const Spacer(),
                Text(f.name, style: dialog(u)),
              ],
            ),
            SizedBox(height: 3 * u),
            Row(
              children: [
                Text('${(share * 100).round()}%', style: arcade(u)),
                SizedBox(width: 6 * u),
                Expanded(
                  child: Gauge(
                    value: share,
                    color: enemy ? const Color(0xFFF08A3A) : hpColor(share),
                    height: 4 * u,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// The order turns come in: a column of portraits, the one acting now
/// first and biggest; the enemies' framed red, the party's blue.
class TurnOrder extends StatelessWidget {
  const TurnOrder({
    super.key,
    required this.order,
    required this.portraits,
    required this.u,
    required this.pulse,
  });
  final List<Fighter> order;
  final Map<String, ui.Image> portraits;
  final double u, pulse;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.end,
    mainAxisSize: MainAxisSize.min,
    children: [
      Text('Turn', style: dialog(u, color: Hue.dim)),
      SizedBox(height: 3 * u),
      for (final (i, f) in order.indexed)
        Padding(
          padding: EdgeInsets.only(bottom: 3 * u),
          child: Opacity(
            opacity: i == 0 ? 1 : math.max(0.55, 1 - i * 0.08),
            child: _Portrait(
              image: portraits[f.id],
              u: u,
              size: i == 0 ? 34 : 24,
              frame: i == 0
                  ? Color.lerp(
                      f.side == Side.enemy ? Hue.enemy : Hue.active,
                      Colors.white,
                      0.3 * pulse,
                    )!
                  : (f.side == Side.enemy
                        ? Hue.enemy.withValues(alpha: 0.8)
                        : Hue.edge),
            ),
          ),
        ),
    ],
  );
}

/// What is drawn over the 3D view: the effects, the target marker and
/// its little HP bar, the numbers and the white flash.
class WorldPainter extends CustomPainter {
  WorldPainter({
    required this.show,
    required this.camera,
    required this.u,
    required this.target,
    required this.targetHp,
    required this.clock,
    required Listenable repaint,
  }) : super(repaint: repaint);

  final Show show;
  final Camera camera;
  final double u;

  /// The fighter being aimed at (marker over it).
  final Fighter? Function() target;
  final double Function(Fighter) targetHp;
  final double Function() clock;

  @override
  void paint(Canvas canvas, Size size) {
    final field = show.field;
    // Effects, far first.
    final fx = <(double, EffectPlay, Offset)>[];
    for (final e in show.effects) {
      final p = project(camera, size, e.at());
      if (p != null) fx.add((p.$2, e, p.$1));
    }
    fx.sort((a, b) => b.$1.compareTo(a.$1));
    for (final (depth, e, at) in fx) {
      final img = e.frame;
      if (img == null) continue;
      final fxd = e.book.fx;
      final px =
          fxd.frameMetres * e.scale * pixelsPerMetre(camera, size, depth);
      final rect = Rect.fromLTWH(
        at.dx - px * fxd.framePivotX,
        at.dy - px * fxd.framePivotY,
        px,
        px,
      );
      canvas.drawImageRect(
        img,
        Rect.fromLTWH(0, 0, img.width.toDouble(), img.height.toDouble()),
        rect,
        Paint()
          ..filterQuality = FilterQuality.none
          ..blendMode = fxd.blend.name == 'additive'
              ? BlendMode.plus
              : BlendMode.srcOver,
      );
    }

    // The target marker: a bouncing arrow over it, and its HP bar.
    final t = target();
    if (t != null && t.alive) {
      final a = field[t.id];
      final top = project(camera, size, a.pos + Vector3(0, a.height + 0.25, 0));
      if (top != null) {
        final bob = math.sin(clock() * 6) * 3 * u;
        final c = top.$1 + Offset(0, -6 * u + bob);
        final col = t.side == Side.enemy ? Hue.gold : Hue.active;
        final arrow = Path()
          ..moveTo(c.dx - 8 * u, c.dy - 12 * u)
          ..lineTo(c.dx + 8 * u, c.dy - 12 * u)
          ..lineTo(c.dx, c.dy)
          ..close();
        canvas.drawPath(arrow.shift(Offset(u, u)), Paint()..color = Hue.shadow);
        canvas.drawPath(arrow, Paint()..color = col);
        canvas.drawPath(
          arrow,
          Paint()
            ..color = Colors.white
            ..style = PaintingStyle.stroke
            ..strokeWidth = u,
        );
        final bar = Rect.fromCenter(
          center: c + Offset(0, -20 * u),
          width: 56 * u,
          height: 4 * u,
        );
        paintGauge(
          canvas,
          bar,
          targetHp(t) / t.maxHp,
          t.side == Side.enemy ? const Color(0xFFF08A3A) : Hue.hpHigh,
        );
        _text(
          canvas,
          'Target',
          dialog(u, color: col),
          bar.topLeft + Offset(0, -15 * u),
          outline: u,
        );
      }
    }

    // The numbers: each digit bounces in after the one before.
    for (final p in show.popups) {
      if (p.delay > 0) continue;
      final at = project(camera, size, p.at());
      if (at == null) continue;
      final rise = -math.min(p.t, 0.6) * 14 * u;
      final fade = p.t > Popup.life - 0.3
          ? ((Popup.life - p.t) / 0.3).clamp(0.0, 1.0)
          : 1.0;
      final style = switch (p.kind) {
        PopupKind.damage => arcade(u, cells: 3),
        PopupKind.critical => arcade(u, cells: 4, color: Hue.gold),
        PopupKind.heal => arcade(u, cells: 3, color: Hue.heal),
        PopupKind.word => dialog(u, color: Hue.gold),
      };
      if (p.kind == PopupKind.word) {
        _text(
          canvas,
          p.text,
          style.copyWith(color: style.color!.withValues(alpha: fade)),
          at.$1 + Offset(0, rise - 8 * u),
          centre: true,
          outline: u,
        );
        continue;
      }
      final widths = [
        for (final ch in p.text.characters) _measure(ch, style).width,
      ];
      final total = widths.fold(0.0, (a, b) => a + b);
      var x = at.$1.dx - total / 2;
      for (final (i, ch) in p.text.characters.indexed) {
        final tt = p.t - i * 0.05;
        // A drop in and two bounces.
        final h = tt < 0
            ? -1.0
            : tt < 0.18
            ? -(1 - tt / 0.18)
            : tt < 0.36
            ? -0.35 * math.sin((tt - 0.18) / 0.18 * math.pi)
            : tt < 0.48
            ? -0.1 * math.sin((tt - 0.36) / 0.12 * math.pi)
            : 0.0;
        if (tt >= 0) {
          _text(
            canvas,
            ch,
            style.copyWith(color: style.color!.withValues(alpha: fade)),
            Offset(x, at.$1.dy + rise + h * 26 * u - style.fontSize!),
            outline: 1.5 * u,
          );
        }
        x += widths[i];
      }
    }

    if (show.whiteout > 0) {
      canvas.drawRect(
        Offset.zero & size,
        Paint()
          ..color = Colors.white.withValues(
            alpha: (show.whiteout * 0.8).clamp(0, 1),
          ),
      );
    }
  }

  Size _measure(String s, TextStyle st) => (TextPainter(
    text: TextSpan(text: s, style: st),
    textDirection: TextDirection.ltr,
  )..layout()).size;

  void _text(
    Canvas canvas,
    String s,
    TextStyle style,
    Offset at, {
    bool centre = false,
    double outline = 0,
  }) {
    var o = at;
    if (centre) o -= Offset(_measure(s, style).width / 2, 0);
    if (outline > 0) {
      final dark = style.copyWith(
        color: Hue.shadow.withValues(alpha: style.color!.a),
        shadows: const [],
      );
      final tpo = TextPainter(
        text: TextSpan(text: s, style: dark),
        textDirection: TextDirection.ltr,
      )..layout();
      for (final d in const [
        Offset(-1, 0),
        Offset(1, 0),
        Offset(0, -1),
        Offset(0, 1),
        Offset(1, 1),
        Offset(2, 2),
      ]) {
        tpo.paint(canvas, o + d * outline);
      }
    }
    TextPainter(
        text: TextSpan(
          text: s,
          style: style.copyWith(shadows: const []),
        ),
        textDirection: TextDirection.ltr,
      )
      ..layout()
      ..paint(canvas, o);
  }

  @override
  bool shouldRepaint(WorldPainter old) => true;
}
