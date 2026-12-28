// What the hands are on while playing: the keys, the pitch bender, the
// modulation wheel, octave up and down, and Hold.
import 'dart:ui' as ui;

import 'package:audio_kit/audio_kit.dart' show PianoKeyboard;
import 'package:material_ui/material_ui.dart';
import 'package:synth_engine/synth_engine.dart' show noteName;

import '../controller.dart';
import 'look.dart';
import 'touch_pad.dart';
import 'watch.dart';

/// The lowest key shown for an octave setting, with [octaves] on screen.
int baseNoteFor(int octave, [int octaves = 1]) =>
    (12 * (octave + 1)).clamp(12, 120 - 12 * octaves);

/// How hard a key was struck, from how far down it was touched: the
/// front edge is the loudest.
double velocityAt(double down) => 0.3 + 0.7 * down.clamp(0.0, 1.0);

class PlayStrip extends StatefulWidget {
  const PlayStrip({super.key, required this.c, required this.short});

  final SynthController c;

  /// Little height to spare: the buttons go beside the keys, not above.
  final bool short;

  @override
  State<PlayStrip> createState() => _PlayStripState();
}

class _PlayStripState extends State<PlayStrip> {
  // Changes only when a key goes down or up, so turning a knob doesn't
  // redraw the keys.
  final _keys = ValueNotifier<int>(0);

  SynthController get _c => widget.c;

  /// Whether the touch pad is shown.
  bool _pad = false;

  @override
  void initState() {
    super.initState();
    _c.addListener(_look);
  }

  @override
  void didUpdateWidget(PlayStrip old) {
    super.didUpdateWidget(old);
    if (old.c != _c) {
      old.c.removeListener(_look);
      _c.addListener(_look);
    }
  }

  @override
  void dispose() {
    _c.removeListener(_look);
    _keys.dispose();
    super.dispose();
  }

  void _look() {
    var sum = 0;
    for (var k = 0; k < 128; k++) {
      if (_c.isDown(k)) sum = (sum * 31 + k + 1) & 0x3fffffff;
    }
    _keys.value = sum;
  }

  Widget _keyboard() => LayoutBuilder(
    builder: (context, box) {
      final octaves = ((box.maxWidth / 38 - 1) / 7).floor().clamp(1, 4);
      return Watch<int>(
        on: _c,
        pick: () => _c.octave,
        builder: (context, octave) => RepaintBoundary(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: PianoKeyboard(
              key: const ValueKey('keys'),
              baseNote: baseNoteFor(octave, octaves),
              octaves: octaves,
              isDown: _c.isDown,
              onNoteOn: _c.press,
              onNoteOnAt: (note, down) => _c.press(note, velocityAt(down)),
              onNoteOff: _c.release,
              onSlide: _c.slide,
              repaint: _keys,
            ),
          ),
        ),
      );
    },
  );

  Widget _wheels() => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Watch<double>(
        on: _c,
        pick: () => _c.bend,
        builder: (context, v) => Wheel(
          key: const ValueKey('bend'),
          label: 'Bend',
          value: v,
          min: -1,
          springs: true,
          color: Look.gold,
          onChanged: _c.setBend,
        ),
      ),
      const SizedBox(width: 6),
      Watch<double>(
        on: _c,
        pick: () => _c.wheel,
        builder: (context, v) => Wheel(
          key: const ValueKey('wheel'),
          label: 'Mod',
          value: v,
          min: 0,
          springs: false,
          color: Look.violet,
          onChanged: _c.setWheel,
        ),
      ),
    ],
  );

  Widget _octave(bool up) => _Button(
    key: ValueKey(up ? 'oct-up' : 'oct-down'),
    tip: up ? 'Octave up' : 'Octave down',
    onTap: () => _c.setOctave(_c.octave + (up ? 1 : -1)),
    child: Icon(up ? Icons.add : Icons.remove, size: 18, color: Look.text),
  );

  Widget _octaveName() => Watch<int>(
    on: _c,
    pick: () => _c.octave,
    builder: (context, o) => FittedBox(
      fit: BoxFit.scaleDown,
      child: Text(
        noteName(baseNoteFor(o)),
        key: const ValueKey('octave'),
        style: Look.value.copyWith(color: Look.text, fontSize: 13),
      ),
    ),
  );

  Widget _padButton() => _Button(
    key: const ValueKey('show-pad'),
    tip: 'Touch pad: one finger moves two things',
    lit: _pad,
    onTap: () => setState(() => _pad = !_pad),
    child: FittedBox(
      fit: BoxFit.scaleDown,
      child: Text(
        'PAD',
        style: Look.heading.copyWith(color: _pad ? Look.gold : Look.dim),
      ),
    ),
  );

  /// The keys, and the pad beside them, above them or, where there is room
  /// for only one, in their place.
  Widget _surface() => LayoutBuilder(
    builder: (context, box) {
      if (!_pad) return _keyboard();
      final pad = TouchPad(c: _c);
      if (box.maxWidth >= 520) {
        return Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(width: (box.maxWidth * 0.32).clamp(180, 300), child: pad),
            const SizedBox(width: 8),
            Expanded(child: _keyboard()),
          ],
        );
      }
      if (widget.short) return pad;
      return Column(
        children: [
          Expanded(child: pad),
          const SizedBox(height: 8),
          SizedBox(height: 118, child: _keyboard()),
        ],
      );
    },
  );

  Widget _hold() => Watch<bool>(
    on: _c,
    pick: () => _c.hold,
    builder: (context, on) => _Button(
      key: const ValueKey('hold'),
      tip: 'Hold: keys keep sounding after you let go',
      lit: on,
      onTap: () => _c.setHold(!on),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(
          'HOLD',
          style: Look.heading.copyWith(color: on ? Look.gold : Look.dim),
        ),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final short = widget.short;
    final height = short
        ? 112.0
        : size.height >= 700 && size.width >= 900
        ? 190.0
        : _pad && size.height >= 700 && size.width < 640
        ? 268.0
        : 168.0;
    return Container(
      decoration: const BoxDecoration(
        color: Look.bar,
        border: Border(top: BorderSide(color: Look.line)),
      ),
      padding: EdgeInsets.fromLTRB(8, short ? 6 : 8, 8, 8),
      child: short
          ? SizedBox(
              height: height,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _wheels(),
                  const SizedBox(width: 6),
                  SizedBox(
                    width: 62,
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        SizedBox(
                          height: 30,
                          child: Row(
                            children: [
                              Expanded(child: _octave(false)),
                              const SizedBox(width: 4),
                              Expanded(child: _octave(true)),
                            ],
                          ),
                        ),
                        SizedBox(height: 18, child: _octaveName()),
                        SizedBox(
                          height: 32,
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Expanded(child: _hold()),
                              const SizedBox(width: 4),
                              Expanded(child: _padButton()),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 6),
                  Expanded(child: _surface()),
                ],
              ),
            )
          : Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                SizedBox(
                  height: 34,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Center(
                        child: Text(
                          'OCTAVE',
                          style: Look.heading.copyWith(
                            color: Look.dim,
                            fontSize: 10,
                          ),
                          textScaler: TextScaler.noScaling,
                        ),
                      ),
                      const SizedBox(width: 8),
                      SizedBox(width: 40, child: _octave(false)),
                      SizedBox(width: 40, child: _octaveName()),
                      SizedBox(width: 40, child: _octave(true)),
                      const Spacer(),
                      SizedBox(width: 64, child: _padButton()),
                      const SizedBox(width: 8),
                      SizedBox(width: 84, child: _hold()),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                SizedBox(
                  height: height,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _wheels(),
                      const SizedBox(width: 8),
                      Expanded(child: _surface()),
                    ],
                  ),
                ),
              ],
            ),
    );
  }
}

class _Button extends StatelessWidget {
  const _Button({
    super.key,
    required this.child,
    required this.onTap,
    required this.tip,
    this.lit = false,
  });

  final Widget child;
  final VoidCallback onTap;
  final String tip;
  final bool lit;

  @override
  Widget build(BuildContext context) => Semantics(
    label: tip,
    button: true,
    child: Material(
      color: lit ? Look.gold.withValues(alpha: 0.18) : Look.well,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(8),
        side: BorderSide(color: lit ? Look.gold : Look.line),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: Center(child: child),
        ),
      ),
    ),
  );
}

/// A wheel beside the keys. The bender springs back to the middle when
/// it is let go; the modulation wheel stays where it is left.
class Wheel extends StatefulWidget {
  const Wheel({
    super.key,
    required this.label,
    required this.value,
    required this.min,
    required this.springs,
    required this.color,
    required this.onChanged,
  });

  final String label;
  final double value, min;
  final bool springs;
  final Color color;
  final ValueChanged<double> onChanged;

  @override
  State<Wheel> createState() => _WheelState();
}

class _WheelState extends State<Wheel> {
  static const _thumb = 26.0;
  int? _finger;

  void _set(Offset at, double height) {
    final u = (1 - (at.dy - _thumb / 2) / (height - _thumb)).clamp(0.0, 1.0);
    widget.onChanged(widget.min + (1 - widget.min) * u);
  }

  void _up(PointerEvent e) {
    if (e.pointer != _finger) return;
    _finger = null;
    if (widget.springs) widget.onChanged(0);
  }

  @override
  Widget build(BuildContext context) => SizedBox(
    width: 36,
    child: Column(
      children: [
        Expanded(
          child: LayoutBuilder(
            builder: (context, box) => Listener(
              behavior: HitTestBehavior.opaque,
              onPointerDown: (e) {
                _finger ??= e.pointer;
                if (e.pointer == _finger) _set(e.localPosition, box.maxHeight);
              },
              onPointerMove: (e) {
                if (e.pointer == _finger) _set(e.localPosition, box.maxHeight);
              },
              onPointerUp: _up,
              onPointerCancel: _up,
              child: RepaintBoundary(
                child: CustomPaint(
                  size: Size(box.maxWidth, box.maxHeight),
                  painter: _WheelPainter(
                    (widget.value - widget.min) / (1 - widget.min),
                    -widget.min / (1 - widget.min),
                    widget.color,
                    _thumb,
                  ),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 3),
        SizedBox(
          height: 12,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              widget.label.toUpperCase(),
              style: Look.heading.copyWith(color: Look.dim, fontSize: 9),
              textScaler: TextScaler.noScaling,
            ),
          ),
        ),
      ],
    ),
  );
}

class _WheelPainter extends CustomPainter {
  _WheelPainter(this.u, this.rest, this.color, this.thumb);

  /// Where it is and where it rests, 0 (bottom) to 1 (top).
  final double u, rest;
  final Color color;
  final double thumb;

  @override
  void paint(Canvas canvas, Size size) {
    final slot = RRect.fromRectAndRadius(
      Offset.zero & size,
      const Radius.circular(9),
    );
    canvas.drawRRect(slot, Paint()..color = Look.well);
    canvas.drawRRect(
      slot.deflate(0.5),
      Paint()
        ..style = PaintingStyle.stroke
        ..color = Look.line,
    );
    double yOf(double v) => thumb / 2 + (1 - v) * (size.height - thumb);
    final y = yOf(u), y0 = yOf(rest);
    // How far it is from rest, as a lit line down the middle.
    canvas.drawLine(
      Offset(size.width / 2, y0),
      Offset(size.width / 2, y),
      Paint()
        ..color = color
        ..strokeWidth = 3
        ..strokeCap = StrokeCap.round,
    );
    final grip = RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: Offset(size.width / 2, y),
        width: size.width - 6,
        height: thumb - 4,
      ),
      const Radius.circular(6),
    );
    canvas.drawRRect(
      grip,
      Paint()
        ..shader = ui.Gradient.linear(
          Offset(0, grip.top),
          Offset(0, grip.bottom),
          const [Color(0xFF474C58), Color(0xFF22262E)],
        ),
    );
    final ridge = Paint()
      ..color = const Color(0xFF0C0D11)
      ..strokeWidth = 1.2;
    for (final dy in const [-5.0, 5.0]) {
      canvas.drawLine(
        Offset(grip.left + 6, y + dy),
        Offset(grip.right - 6, y + dy),
        ridge,
      );
    }
    canvas.drawLine(
      Offset(grip.left + 5, y),
      Offset(grip.right - 5, y),
      Paint()
        ..color = color
        ..strokeWidth = 2
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(_WheelPainter old) => old.u != u || old.color != color;
}
