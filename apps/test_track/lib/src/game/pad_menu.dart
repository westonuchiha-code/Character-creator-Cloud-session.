/// Menus with a controller: the d-pad or the left stick moves the
/// focus, the bottom face button presses what has it, the right one goes
/// back. The kit's buttons show which has the focus while a controller or
/// the keyboard is used.
library;

import 'package:material_ui/material_ui.dart';
import 'package:pad_input/pad_input.dart';

import '../ui/last_device.dart';

class PadMenu extends StatefulWidget {
  const PadMenu({
    super.key,
    required this.child,
    this.onBack,
    this.onStart,
    this.onSelect,
    this.enabled = true,
  });

  final Widget child;

  /// The right face button, Start and Select.
  final VoidCallback? onBack, onStart, onSelect;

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

  @override
  void initState() {
    super.initState();
    LastDevice.instance.watch();
  }

  @override
  void dispose() {
    LastDevice.instance.unwatch();
    super.dispose();
  }

  void _button(PadButton b) {
    LastDevice.instance.used(InputKind.pad);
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
    } else if (b == PadButton.select) {
      widget.onSelect?.call();
    }
  }

  @override
  Widget build(BuildContext context) => widget.enabled
      ? PadListener(
          onButton: _button,
          // (A touch: the highlight is for whoever does not point.)
          child: Listener(
            onPointerDown: (_) => FocusManager.instance.highlightStrategy =
                FocusHighlightStrategy.automatic,
            child: widget.child,
          ),
        )
      : widget.child;
}
