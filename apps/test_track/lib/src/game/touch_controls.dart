/// The controls on a touch screen, for a phone held sideways: a steering
/// pad under the left thumb (slide it: the further from the middle, the
/// more it steers) and the pedals and the handbrake under the right. A
/// thumb slides from one pedal to the next without lifting.
library;

import 'package:material_ui/material_ui.dart';

import 'input.dart';

/// Every size is for a phone 390 high; smaller screens shrink it.
double _scaleFor(Size s) =>
    (s.shortestSide / 390).clamp(0.7, 1.25) *
    (s.width < 560 ? s.width / 560 : 1);

class TouchControls extends StatefulWidget {
  const TouchControls({super.key, required this.input});
  final TouchInput input;

  @override
  State<TouchControls> createState() => _TouchControlsState();
}

enum _Pedal { gas, brake, handbrake }

class _TouchControlsState extends State<TouchControls> {
  TouchInput get _in => widget.input;

  int? _steerPointer;
  final _pedals = <int, _Pedal?>{};

  @override
  void dispose() {
    _in
      ..steer = 0
      ..gas = _in.brake = _in.handbrake = false;
    super.dispose();
  }

  void _steer(Offset at, double width) {
    final x = (at.dx - width / 2) / (width / 2);
    // (A little of the middle asks for nothing; full lock comes before
    // the pad's very edge.)
    final s = x.sign * ((x.abs() - 0.06) / 0.66).clamp(0.0, 1.0);
    setState(() => _in.steer = s);
  }

  void _press() => setState(() {
    final held = _pedals.values.toSet();
    _in
      ..gas = held.contains(_Pedal.gas)
      ..brake = held.contains(_Pedal.brake)
      ..handbrake = held.contains(_Pedal.handbrake);
  });

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final k = _scaleFor(box.biggest);
      final inset = MediaQuery.paddingOf(context);
      final padW = 236 * k, padH = 104 * k;
      return Stack(
        children: [
          Positioned(
            left: inset.left,
            bottom: inset.bottom,
            // (It answers a little outside its picture too.)
            child: Listener(
              key: const Key('steer'),
              behavior: HitTestBehavior.opaque,
              onPointerDown: (e) {
                if (_steerPointer != null) return;
                _steerPointer = e.pointer;
                _steer(e.localPosition - Offset(20 * k, 0), padW);
              },
              onPointerMove: (e) {
                if (e.pointer == _steerPointer) {
                  _steer(e.localPosition - Offset(20 * k, 0), padW);
                }
              },
              onPointerUp: _steerUp,
              onPointerCancel: _steerUp,
              child: Padding(
                padding: EdgeInsets.fromLTRB(20 * k, 50 * k, 24 * k, 18 * k),
                child: CustomPaint(
                  size: Size(padW, padH),
                  painter: _SteerPainter(_in.steer, _steerPointer != null),
                ),
              ),
            ),
          ),
          Positioned(
            right: inset.right,
            bottom: inset.bottom,
            child: _right(k),
          ),
        ],
      );
    },
  );

  void _steerUp(PointerEvent e) {
    if (e.pointer != _steerPointer) return;
    _steerPointer = null;
    setState(() => _in.steer = 0);
  }

  Widget _right(double k) {
    // The three round buttons: centre and radius, in a 270 x 218 corner.
    final size = Size(270 * k, 218 * k);
    final at = {
      _Pedal.gas: (Offset(202 * k, 146 * k), 56 * k),
      _Pedal.brake: (Offset(82 * k, 162 * k), 44 * k),
      _Pedal.handbrake: (Offset(124 * k, 62 * k), 38 * k),
    };
    _Pedal? under(Offset p) {
      _Pedal? best;
      var bestD = 26 * k; // (this far outside a button still counts)
      for (final e in at.entries) {
        final (centre, radius) = e.value;
        final d = (p - centre).distance - radius;
        if (d < bestD) {
          bestD = d;
          best = e.key;
        }
      }
      return best;
    }

    void set(PointerEvent e) {
      final p = under(e.localPosition);
      if (_pedals.containsKey(e.pointer) && _pedals[e.pointer] == p) return;
      _pedals[e.pointer] = p;
      _press();
    }

    void up(PointerEvent e) {
      _pedals.remove(e.pointer);
      _press();
    }

    Widget button(_Pedal p, IconData icon, bool on, String tip) {
      final (centre, r) = at[p]!;
      return Positioned(
        left: centre.dx - r,
        top: centre.dy - r,
        child: Semantics(
          label: tip,
          button: true,
          child: Container(
            key: Key(p.name),
            width: r * 2,
            height: r * 2,
            decoration: _glass(on),
            child: Icon(icon, color: Colors.white, size: r * 1.05),
          ),
        ),
      );
    }

    return Listener(
      behavior: HitTestBehavior.opaque,
      onPointerDown: set,
      onPointerMove: set,
      onPointerUp: up,
      onPointerCancel: up,
      child: SizedBox.fromSize(
        size: size,
        child: Stack(
          children: [
            button(_Pedal.gas, Icons.keyboard_double_arrow_up, _in.gas, 'Gas'),
            button(
              _Pedal.brake,
              Icons.keyboard_double_arrow_down,
              _in.brake,
              'Brake and reverse',
            ),
            button(
              _Pedal.handbrake,
              Icons.local_parking,
              _in.handbrake,
              'Handbrake',
            ),
          ],
        ),
      ),
    );
  }
}

BoxDecoration _glass(bool on) => BoxDecoration(
  shape: BoxShape.circle,
  color: on ? const Color(0x99FFFFFF) : const Color(0x50101820),
  border: Border.all(color: const Color(0xB0FFFFFF), width: 2),
);

/// The steering pad: an arrow at each end and where the thumb is.
class _SteerPainter extends CustomPainter {
  _SteerPainter(this.steer, this.held);
  final double steer;
  final bool held;

  @override
  void paint(Canvas canvas, Size size) {
    final r = RRect.fromRectAndRadius(
      Offset.zero & size,
      Radius.circular(size.height / 2),
    );
    final line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..color = const Color(0xB0FFFFFF);
    canvas
      ..drawRRect(r, Paint()..color = const Color(0x50101820))
      ..drawRRect(r, line);
    final cy = size.height / 2, a = size.height * 0.17;
    for (final s in [-1.0, 1.0]) {
      final x = size.width / 2 + s * size.width * 0.36;
      final on = steer.sign == s && steer != 0;
      canvas.drawPath(
        Path()
          ..moveTo(x + s * a, cy)
          ..lineTo(x - s * a * 0.6, cy - a * 1.2)
          ..lineTo(x - s * a * 0.6, cy + a * 1.2)
          ..close(),
        Paint()..color = on ? Colors.white : const Color(0xC0FFFFFF),
      );
    }
    final knob = Offset(size.width * (0.5 + steer * 0.36), cy);
    canvas.drawCircle(
      knob,
      size.height * 0.27,
      Paint()..color = held ? const Color(0xAAFFFFFF) : const Color(0x40FFFFFF),
    );
  }

  @override
  bool shouldRepaint(_SteerPainter old) =>
      old.steer != steer || old.held != held;
}
