/// Widgets made of the kit's pieces: windows, plates, buttons, words,
/// icons and button prompts. Sizes are in the pieces' own dots; one dot
/// is a whole number of the screen's pixels, so pixel art and pixel
/// letters stay crisp.
library;

import 'dart:math' as math;

import 'package:flutter/rendering.dart' show RenderBox, SemanticsConfiguration;
import 'package:material_ui/material_ui.dart';

import '../exports/ui_export.dart' show UiFontFile;
import 'last_device.dart';
import 'ui_kit.dart';

/// The kit and the size of a dot, for everything under it.
class KitScope extends InheritedWidget {
  const KitScope({
    super.key,
    required this.kit,
    required this.dot,
    required super.child,
  });

  /// A scope whose dot fits the screen: the shortest side is about 390
  /// dots.
  static Widget fit({Key? key, required UiKit kit, required Widget child}) =>
      Builder(
        key: key,
        builder: (context) => KitScope(
          kit: kit,
          dot: dotFor(
            MediaQuery.sizeOf(context),
            MediaQuery.devicePixelRatioOf(context),
          ),
          child: child,
        ),
      );

  static double dotFor(Size screen, double ratio) =>
      math.max(1, (screen.shortestSide / 390 * ratio + 0.1).round()) / ratio;

  final UiKit kit;

  /// A dot, in logical pixels.
  final double dot;

  static KitScope of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<KitScope>()!;

  @override
  bool updateShouldNotify(KitScope old) => kit != old.kit || dot != old.dot;
}

/// Pixel art is read a hair inside each dot: where a screen pixel falls
/// just between two dots it is always the same one that shows.
Rect _hair(KitPiece p, Rect source) =>
    p.file.nearest ? source.shift(const Offset(0.02, 0.02)) : source;

/// Frame [i] of [p] with its corner at [at], [dot] logical pixels a dot.
void paintFrame(
  Canvas canvas,
  KitPiece p,
  int i,
  Rect to, {
  double opacity = 1,
  Color? tint,
}) {
  final paint = Paint()
    ..isAntiAlias = false
    ..filterQuality = p.file.nearest ? FilterQuality.none : FilterQuality.low
    ..color = Color.fromRGBO(0, 0, 0, opacity);
  if (tint != null) {
    paint.colorFilter = ColorFilter.mode(tint, BlendMode.modulate);
  }
  canvas.drawImageRect(p.image, _hair(p, p.source(i)), to, paint);
}

/// Frame [i] of the 9-slice [p] stretched over [to], its corners [dot] a
/// dot.
void paintSlice(Canvas canvas, KitPiece p, int i, Rect to, double dot) {
  final (l, t, r, b) = p.file.slice!;
  final s = p.source(i);
  final paint = Paint()
    ..isAntiAlias = false
    ..filterQuality = p.file.nearest ? FilterQuality.none : FilterQuality.low;
  final sx = [s.left, s.left + l, s.right - r, s.right];
  final sy = [s.top, s.top + t, s.bottom - b, s.bottom];
  final k = math.min(dot, math.min(to.width / (l + r), to.height / (t + b)));
  final dx = [to.left, to.left + l * k, to.right - r * k, to.right];
  final dy = [to.top, to.top + t * k, to.bottom - b * k, to.bottom];
  for (var y = 0; y < 3; y++) {
    for (var x = 0; x < 3; x++) {
      final src = Rect.fromLTRB(sx[x], sy[y], sx[x + 1], sy[y + 1]);
      final dst = Rect.fromLTRB(dx[x], dy[y], dx[x + 1], dy[y + 1]);
      if (src.isEmpty || dst.isEmpty) continue;
      canvas.drawImageRect(p.image, _hair(p, src), dst, paint);
    }
  }
}

/// [text] with its first line's top left at [at].
void paintText(
  Canvas canvas,
  KitFont font,
  String text,
  Offset at,
  double dot,
  Color colour,
) {
  final paint = Paint()
    ..isAntiAlias = false
    ..filterQuality = FilterQuality.none
    ..colorFilter = ColorFilter.mode(colour, BlendMode.modulate);
  var pen = at.dx;
  int? was;
  for (final r in text.runes) {
    if (was != null) pen += font.file.kerning(was, r) * dot;
    was = r;
    final g = font.file.glyph(r);
    if (g == null) continue;
    if (g.width > 0) {
      canvas.drawImageRect(
        font.image,
        Rect.fromLTWH(g.x + 0.02, g.y + 0.02, g.width, g.height),
        Rect.fromLTWH(
          pen + g.xOffset * dot,
          at.dy + g.yOffset * dot,
          g.width * dot,
          g.height * dot,
        ),
        paint,
      );
    }
    pen += g.advance * dot;
  }
}

/// Words in one of the look's two fonts.
class KitText extends LeafRenderObjectWidget {
  const KitText(
    this.text, {
    super.key,
    this.title = false,
    this.size = 1,
    this.lines = 1,
    this.align = TextAlign.left,
    this.colour,
    this.ground,
  });

  final String text;

  /// The title font.
  final bool title;

  /// Whole times its own size.
  final int size;

  /// At most this many lines (then cut short).
  final int lines;
  final TextAlign align;

  /// Its colour; or what it stands on ([ground], ARGB; default a
  /// window), and the theme's colour that reads best there is taken.
  final Color? colour;
  final int? ground;

  @override
  RenderKitText createRenderObject(BuildContext context) =>
      RenderKitText(_say(context));

  @override
  void updateRenderObject(BuildContext context, RenderKitText renderObject) =>
      renderObject.say = _say(context);

  KitSay _say(BuildContext context) {
    final scope = KitScope.of(context);
    return (
      text: text,
      font: title ? scope.kit.title : scope.kit.text,
      dot: scope.dot * size,
      lines: lines,
      align: align,
      colour: colour ?? Color(scope.kit.inkOn(ground ?? scope.kit.panel)),
    );
  }
}

typedef KitSay = ({
  String text,
  KitFont font,
  double dot,
  int lines,
  TextAlign align,
  Color colour,
});

class RenderKitText extends RenderBox {
  RenderKitText(this._say);

  KitSay _say;
  set say(KitSay v) {
    if (v == _say) return;
    _say = v;
    markNeedsLayout();
    markNeedsPaint();
    markNeedsSemanticsUpdate();
  }

  UiFontFile get _font => _say.font.file;
  List<String> _fitted = const [];

  List<String> _fit(double width) => width.isFinite
      ? _font.fit(_say.text, width / _say.dot + 0.01, lines: _say.lines)
      : [_say.text];

  Size _sizeOf(List<String> lines) =>
      Size(
        lines.map(_font.width).reduce(math.max),
        _font.lineHeight * lines.length,
      ) *
      _say.dot;

  @override
  double computeMinIntrinsicWidth(double height) =>
      _say.text.split(' ').map(_font.width).reduce(math.max) * _say.dot;
  @override
  double computeMaxIntrinsicWidth(double height) =>
      _font.width(_say.text) * _say.dot;
  @override
  double computeMinIntrinsicHeight(double width) => _sizeOf(_fit(width)).height;
  @override
  double computeMaxIntrinsicHeight(double width) => _sizeOf(_fit(width)).height;

  @override
  Size computeDryLayout(BoxConstraints constraints) =>
      constraints.constrain(_sizeOf(_fit(constraints.maxWidth)));

  @override
  bool hitTestSelf(Offset position) => true;

  @override
  void performLayout() {
    _fitted = _fit(constraints.maxWidth);
    size = constraints.constrain(_sizeOf(_fitted));
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    final dot = _say.dot;
    for (final (i, l) in _fitted.indexed) {
      final room = size.width - _font.width(l) * dot;
      paintText(
        context.canvas,
        _say.font,
        l,
        offset +
            Offset(switch (_say.align) {
              TextAlign.center => (room / 2 / dot).floor() * dot,
              TextAlign.right => room,
              _ => 0,
            }, i * _font.lineHeight * dot),
        dot,
        _say.colour,
      );
    }
  }

  @override
  void describeSemanticsConfiguration(SemanticsConfiguration config) {
    super.describeSemanticsConfiguration(config);
    config
      ..label = _say.text
      ..textDirection = TextDirection.ltr;
  }
}

/// One frame of a piece at its own size.
class KitPicture extends StatelessWidget {
  const KitPicture(this.id, {super.key, this.frame = 0, this.frameName});
  final String id;
  final int frame;
  final String? frameName;

  @override
  Widget build(BuildContext context) {
    final scope = KitScope.of(context);
    final p = scope.kit.piece(id);
    return CustomPaint(
      size: p.size * scope.dot,
      painter: FramePainter(
        p,
        frameName == null ? frame : p.file.frame(frameName!)!,
      ),
    );
  }
}

class FramePainter extends CustomPainter {
  FramePainter(this.p, this.i);
  final KitPiece p;
  final int i;
  @override
  void paint(Canvas canvas, Size size) =>
      paintFrame(canvas, p, i, Offset.zero & size);
  @override
  bool shouldRepaint(FramePainter o) => o.p != p || o.i != i;
}

/// An animation of the kit, played in its own times.
class KitAnimation extends StatefulWidget {
  const KitAnimation(this.id, {super.key});
  final String id;
  @override
  State<KitAnimation> createState() => _KitAnimationState();
}

class _KitAnimationState extends State<KitAnimation>
    with SingleTickerProviderStateMixin {
  late final _clock = AnimationController.unbounded(vsync: this)
    ..repeat(min: 0, max: 1, period: const Duration(seconds: 1));

  @override
  void dispose() {
    _clock.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _clock,
    builder: (context, _) {
      final d = KitScope.of(context).kit.piece(widget.id).file.durations;
      var at =
          (_clock.lastElapsedDuration?.inMilliseconds ?? 0) %
          d.fold(1, (a, b) => a + b);
      var i = 0;
      while (i < d.length - 1 && at >= d[i]) {
        at -= d[i++];
      }
      return KitPicture(widget.id, frame: i);
    },
  );
}

/// A 9-slice of the kit behind [child].
class KitSlice extends StatelessWidget {
  const KitSlice(
    this.id, {
    super.key,
    this.frameName,
    this.pad = EdgeInsets.zero,
    this.front = false,
    this.child,
  });
  final String id;
  final String? frameName;

  /// Room round [child], in dots.
  final EdgeInsets pad;

  /// Over the child (a clear frame).
  final bool front;
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    final scope = KitScope.of(context);
    final p = scope.kit.piece(id);
    final painter = _SlicePainter(
      p,
      frameName == null ? 0 : p.file.frame(frameName!)!,
      scope.dot,
    );
    return CustomPaint(
      painter: front ? null : painter,
      foregroundPainter: front ? painter : null,
      child: Padding(padding: pad * scope.dot, child: child),
    );
  }
}

class _SlicePainter extends CustomPainter {
  _SlicePainter(this.p, this.i, this.dot);
  final KitPiece p;
  final int i;
  final double dot;
  @override
  void paint(Canvas canvas, Size size) =>
      paintSlice(canvas, p, i, Offset.zero & size, dot);
  @override
  bool shouldRepaint(_SlicePainter o) => o.p != p || o.i != i || o.dot != dot;
}

/// A button of the kit: normal, hover while a controller, the keys or a
/// mouse is on it (with the kit's brackets at its corners), pressed. A
/// choice that is made ([chosen]) has its radio lamp lit and the kit's
/// selection frame round it.
class KitButton extends StatefulWidget {
  const KitButton({
    super.key,
    required this.text,
    required this.onTap,
    this.icon,
    this.chosen,
    this.focusNode,
    this.autofocus = false,
    this.title = false,
    this.main = false,
    this.prompt,
  });

  final String text;
  final VoidCallback onTap;

  /// Before the words.
  final Widget? icon;

  /// One of a list to choose from: whether it is the one (null: a plain
  /// button).
  final bool? chosen;
  final FocusNode? focusNode;
  final bool autofocus;

  /// In the title font.
  final bool title;

  /// The one this page is for: on the kit's bright plate, a hand
  /// pointing at the words while it has the focus.
  final bool main;

  /// After the words: which button does the same from anywhere.
  final Widget? prompt;

  @override
  State<KitButton> createState() => _KitButtonState();
}

class _KitButtonState extends State<KitButton> {
  bool _on = false, _hover = false, _down = false;

  @override
  Widget build(BuildContext context) {
    final scope = KitScope.of(context);
    final piece = scope.kit.piece('button').file;
    final frame = _down ? 'pressed' : (_on || _hover ? 'hover' : 'normal');
    final chosen = widget.chosen;
    final ground = widget.main
        ? scope.kit.piece('title_plate').middles[0]
        : scope.kit.piece('button').middles[piece.frame(frame)!];
    Widget body = Row(
      mainAxisAlignment: chosen == null
          ? MainAxisAlignment.center
          : MainAxisAlignment.start,
      children: [
        if (chosen != null) ...[
          KitPicture('radio', frameName: chosen ? 'on' : 'off'),
          SizedBox(width: 3 * scope.dot),
        ],
        if (widget.main && _on) ...[
          const KitAnimation('hand_theme'),
          SizedBox(width: 4 * scope.dot),
        ],
        if (widget.icon case final Widget i) ...[
          i,
          SizedBox(width: 5 * scope.dot),
        ],
        Flexible(
          child: KitText(
            widget.text,
            title: widget.title,
            ground: ground,
            lines: 2,
            align: chosen == null && widget.icon == null
                ? TextAlign.center
                : TextAlign.left,
          ),
        ),
        if (widget.prompt case final Widget p) ...[
          SizedBox(width: 5 * scope.dot),
          p,
        ],
      ],
    );
    body = KitSlice(
      widget.main ? 'title_plate' : 'button',
      frameName: widget.main ? null : frame,
      pad: EdgeInsets.fromLTRB(5, _down ? 4 : 3, 5, _down ? 2 : 3),
      child: body,
    );
    if (chosen ?? false) {
      body = KitSlice('select_frame', front: true, child: body);
    }
    if (_on) body = KitSlice('select_brackets', front: true, child: body);
    return MergeSemantics(
      child: Semantics(
        button: true,
        selected: chosen,
        child: FocusableActionDetector(
          focusNode: widget.focusNode,
          autofocus: widget.autofocus,
          mouseCursor: SystemMouseCursors.click,
          onShowFocusHighlight: (v) => setState(() => _on = v),
          onShowHoverHighlight: (v) => setState(() => _hover = v),
          actions: {
            ActivateIntent: CallbackAction<ActivateIntent>(
              onInvoke: (_) {
                widget.onTap();
                return null;
              },
            ),
          },
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTapDown: (_) => setState(() => _down = true),
            onTapUp: (_) => setState(() => _down = false),
            onTapCancel: () => setState(() => _down = false),
            onTap: widget.onTap,
            child: body,
          ),
        ),
      ),
    );
  }
}

/// A round button of the kit with an icon on it.
class KitRoundButton extends StatefulWidget {
  const KitRoundButton({
    super.key,
    required this.tip,
    required this.icon,
    required this.onTap,
    this.focusable = true,
    this.size = 2,
  });
  final String tip;

  /// An icon piece's id.
  final String icon;
  final VoidCallback onTap;

  /// Reached by a controller and the keys.
  final bool focusable;

  /// Whole times the piece's own size (2 or more: the icon is one less).
  final int size;

  @override
  State<KitRoundButton> createState() => _KitRoundButtonState();
}

class _KitRoundButtonState extends State<KitRoundButton> {
  bool _on = false, _down = false;

  @override
  Widget build(BuildContext context) {
    final scope = KitScope.of(context);
    final p = scope.kit.piece('button_round');
    final icon = scope.kit.piece(widget.icon);
    final frame = _down ? 'pressed' : (_on ? 'hover' : 'normal');
    return Tooltip(
      message: widget.tip,
      child: Semantics(
        button: true,
        label: widget.tip,
        child: FocusableActionDetector(
          enabled: widget.focusable,
          onShowFocusHighlight: (v) => setState(() => _on = v),
          onShowHoverHighlight: (v) => setState(() => _on = v),
          actions: {
            ActivateIntent: CallbackAction<ActivateIntent>(
              onInvoke: (_) {
                widget.onTap();
                return null;
              },
            ),
          },
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTapDown: (_) => setState(() => _down = true),
            onTapUp: (_) => setState(() => _down = false),
            onTapCancel: () => setState(() => _down = false),
            onTap: widget.onTap,
            child: CustomPaint(
              size: p.size * scope.dot * widget.size.toDouble(),
              painter: _RoundPainter(
                p,
                p.file.frame(frame)!,
                icon,
                scope.dot * widget.size,
                scope.dot * (widget.size - 1),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _RoundPainter extends CustomPainter {
  _RoundPainter(this.p, this.i, this.icon, this.dot, this.iconDot);
  final KitPiece p, icon;
  final int i;
  final double dot, iconDot;

  @override
  void paint(Canvas canvas, Size size) {
    paintFrame(canvas, p, i, Offset.zero & size);
    final s = icon.size * iconDot;
    paintFrame(
      canvas,
      icon,
      0,
      Offset((size.width - s.width) / 2, (size.height - dot - s.height) / 2) &
          s,
    );
  }

  @override
  bool shouldRepaint(_RoundPainter o) => o.i != i || o.dot != dot || o.p != p;
}

/// The look's own picture of a control for a finger ([kind], `touch_reset`)
/// without the glow round it, [size] logical pixels wide; as a button when
/// it has [onTap].
class KitTouchPicture extends StatefulWidget {
  const KitTouchPicture(
    this.kind, {
    super.key,
    required this.size,
    this.tip,
    this.onTap,
    this.around = 0,
    this.pictureKey,
  });
  final String kind;
  final double size;

  /// How far outside its picture a touch still counts.
  final double around;

  /// The key of the picture alone, without what is [around] it.
  final Key? pictureKey;
  final String? tip;
  final VoidCallback? onTap;

  @override
  State<KitTouchPicture> createState() => _KitTouchPictureState();
}

class _KitTouchPictureState extends State<KitTouchPicture> {
  bool _on = false, _down = false;

  @override
  Widget build(BuildContext context) {
    final p = KitScope.of(context).kit.hud(widget.kind)!;
    final (_, _, w, h) = p.file.touch!.rect;
    final f = p.file;
    final frame =
        (_down ? f.frame('pressed') : null) ??
        (_on ? f.frame('hover') : null) ??
        0;
    final picture = CustomPaint(
      key: widget.pictureKey,
      size: Size(widget.size, widget.size * h / w),
      painter: TouchPainter(p, frame),
    );
    final tap = widget.onTap;
    if (tap == null) return picture;
    return Tooltip(
      message: widget.tip ?? '',
      child: Semantics(
        button: true,
        label: widget.tip,
        child: MouseRegion(
          onEnter: (_) => setState(() => _on = true),
          onExit: (_) => setState(() => _on = false),
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTapDown: (_) => setState(() => _down = true),
            onTapUp: (_) => setState(() => _down = false),
            onTapCancel: () => setState(() => _down = false),
            onTap: tap,
            child: widget.around == 0
                ? picture
                : Padding(
                    padding: EdgeInsets.all(widget.around),
                    child: picture,
                  ),
          ),
        ),
      ),
    );
  }
}

/// Frame [i] of a control for a finger, the control itself filling the
/// space (its glow goes past it).
class TouchPainter extends CustomPainter {
  TouchPainter(this.p, this.i);
  final KitPiece p;
  final int i;

  @override
  void paint(Canvas canvas, Size size) {
    final (x, y, w, _) = p.file.touch!.rect;
    final dot = size.width / w;
    paintFrame(canvas, p, i, Offset(-x * dot, -y * dot) & p.size * dot);
  }

  @override
  bool shouldRepaint(TouchPainter old) => old.p != p || old.i != i;
}

/// The same, drawn as wide as the space asks: the round piece's two halves
/// at the ends and its middle stretched between them.
class TouchPillPainter extends CustomPainter {
  TouchPillPainter(this.p, this.i);
  final KitPiece p;
  final int i;

  @override
  void paint(Canvas canvas, Size size) {
    final (x, y, w, h) = p.file.touch!.rect;
    final dot = size.height / h, middle = (x + w / 2).floorToDouble();
    final s = p.source(i), wide = p.size.width, high = p.size.height;
    final paint = Paint()
      ..isAntiAlias = false
      ..filterQuality = p.file.nearest ? FilterQuality.none : FilterQuality.low;
    final top = -y * dot, a = (middle - x) * dot;
    final b = size.width - (x + w - middle - 1) * dot;
    void part(double from, double width, double left, double right) =>
        canvas.drawImageRect(
          p.image,
          Rect.fromLTWH(s.left + from, s.top, width, high),
          Rect.fromLTRB(left, top, right, top + high * dot),
          paint,
        );
    part(0, middle, a - middle * dot, a);
    part(middle, 1, a, b);
    part(middle + 1, wide - middle - 1, b, b + (wide - middle - 1) * dot);
  }

  @override
  bool shouldRepaint(TouchPillPainter old) => old.p != p || old.i != i;
}

/// What a button prompt stands for: press what has the focus, go back,
/// start, back on the road.
enum PromptFor { pick, back, start, road }

/// The kit's picture of the button that does [what] on the device used
/// last, with [label]; nothing for a finger, or where the keyboard has
/// no such key. A controller's face button is shown by its place, which
/// is the same on every make.
class KitPrompt extends StatelessWidget {
  const KitPrompt(this.what, {super.key, this.label, this.ground});
  final PromptFor what;
  final String? label;

  /// What the label stands on (null: a window).
  final int? ground;

  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
    valueListenable: LastDevice.instance,
    builder: (context, kind, _) {
      final dot = KitScope.of(context).dot;
      final kit = KitScope.of(context).kit;
      Widget key(String name) => KitSlice(
        'key_wide',
        pad: const EdgeInsets.fromLTRB(4, 1, 4, 3),
        child: KitText(name, ground: kit.piece('key_wide').middles[0]),
      );
      final picture = switch ((kind, what)) {
        (InputKind.pad, PromptFor.pick) => const KitPicture(
          'face_layout',
          frameName: 'south',
        ),
        (InputKind.pad, PromptFor.back) => const KitPicture(
          'face_layout',
          frameName: 'east',
        ),
        (InputKind.pad, PromptFor.start) => const KitPicture('start_button'),
        (InputKind.pad, PromptFor.road) => const KitPicture('select_button'),
        (InputKind.keyboard, PromptFor.pick) => key('Enter'),
        (InputKind.keyboard, PromptFor.back) => key('Esc'),
        _ => null,
      };
      if (picture == null) return const SizedBox.shrink();
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          picture,
          if (label != null) ...[
            SizedBox(width: 3 * dot),
            Flexible(child: KitText(label!, ground: ground)),
          ],
        ],
      );
    },
  );
}
