/// Menus with a controller: the d-pad or the left stick moves the
/// focus, the bottom face button presses what has it, the right one goes
/// back. A bright ring shows what has the focus while a controller or
/// the keyboard is used.
library;

import 'package:material_ui/material_ui.dart';
import 'package:pad_input/pad_input.dart';

class PadMenu extends StatefulWidget {
  const PadMenu({
    super.key,
    required this.child,
    this.onBack,
    this.onStart,
    this.enabled = true,
  });

  final Widget child;

  /// The right face button, and Start.
  final VoidCallback? onBack, onStart;

  /// False: the controller belongs to something else (a drive).
  final bool enabled;

  @override
  State<PadMenu> createState() => _PadMenuState();
}

class _PadMenuState extends State<PadMenu> {
  /// A button still held from before (Start, which opened a menu) is
  /// read as pressed at the first look: not a press here.
  final _open = Stopwatch()..start();
  static const _settle = Duration(milliseconds: 200);

  void _button(PadButton b) {
    if (_open.elapsed < _settle) return;
    FocusManager.instance.highlightStrategy =
        FocusHighlightStrategy.alwaysTraditional;
    final at = FocusManager.instance.primaryFocus;
    final way = switch (b) {
      PadButton.up => TraversalDirection.up,
      PadButton.down => TraversalDirection.down,
      PadButton.left => TraversalDirection.left,
      PadButton.right => TraversalDirection.right,
      _ => null,
    };
    if (way != null) {
      if (at == null || at is FocusScopeNode) {
        FocusScope.of(context).nextFocus();
      } else {
        at.focusInDirection(way);
      }
    } else if (b == PadButton.south) {
      final on = at?.context;
      if (on != null) Actions.maybeInvoke(on, const ActivateIntent());
    } else if (b == PadButton.east) {
      widget.onBack?.call();
    } else if (b == PadButton.start) {
      widget.onStart?.call();
    }
  }

  @override
  Widget build(BuildContext context) => widget.enabled
      ? PadListener(
          onButton: _button,
          // (A touch: the ring is for whoever does not point.)
          child: Listener(
            onPointerDown: (_) => FocusManager.instance.highlightStrategy =
                FocusHighlightStrategy.automatic,
            child: widget.child,
          ),
        )
      : widget.child;
}

/// A bright ring round [child] while it, or something in it, has the
/// focus and is moved to by buttons or keys.
class FocusRing extends StatefulWidget {
  const FocusRing({super.key, required this.child, this.radius = 12});
  final Widget child;
  final double radius;

  @override
  State<FocusRing> createState() => _FocusRingState();
}

class _FocusRingState extends State<FocusRing> {
  bool _on = false;

  @override
  void initState() {
    super.initState();
    FocusManager.instance.addHighlightModeListener(_mode);
  }

  @override
  void dispose() {
    FocusManager.instance.removeHighlightModeListener(_mode);
    super.dispose();
  }

  void _mode(FocusHighlightMode _) {
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) => Focus(
    canRequestFocus: false,
    skipTraversal: true,
    onFocusChange: (on) => setState(() => _on = on),
    child: DecoratedBox(
      position: DecorationPosition.foreground,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(widget.radius),
        border: Border.all(
          width: 3,
          color:
              _on &&
                  FocusManager.instance.highlightMode ==
                      FocusHighlightMode.traditional
              ? const Color(0xFFFFD23C)
              : const Color(0x00FFFFFF),
        ),
      ),
      child: widget.child,
    ),
  );
}
