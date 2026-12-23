/// The pause menu over a standing drive: go on, back on the road, or
/// change car.
library;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'pad_menu.dart';

class PauseMenu extends StatefulWidget {
  const PauseMenu({
    super.key,
    required this.onResume,
    required this.onRoad,
    required this.onChange,
  });
  final VoidCallback onResume, onRoad, onChange;

  @override
  State<PauseMenu> createState() => _PauseMenuState();
}

class _PauseMenuState extends State<PauseMenu> {
  final _first = FocusNode(debugLabel: 'resume');

  @override
  void initState() {
    super.initState();
    // (The drive has the focus until now.)
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _first.requestFocus();
    });
  }

  @override
  void dispose() {
    _first.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => CallbackShortcuts(
    bindings: {
      const SingleActivator(LogicalKeyboardKey.escape): widget.onResume,
    },
    child: PadMenu(
      onBack: widget.onResume,
      onStart: widget.onResume,
      child: ColoredBox(
        color: const Color(0x90080C12),
        child: Center(
          child: SingleChildScrollView(
            child: SizedBox(
              width: 290,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Padding(
                    padding: EdgeInsets.only(left: 6, bottom: 10),
                    child: Text(
                      'Paused',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 28,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  _item(
                    Icons.play_arrow,
                    'Resume',
                    widget.onResume,
                    focus: _first,
                  ),
                  _item(Icons.replay, 'Back on the road', widget.onRoad),
                  _item(
                    Icons.directions_car_filled,
                    'Change car',
                    widget.onChange,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    ),
  );

  static Widget _item(
    IconData icon,
    String text,
    VoidCallback tap, {
    FocusNode? focus,
  }) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 4),
    child: FocusRing(
      radius: 10,
      child: Material(
        color: const Color(0xF0202A36),
        borderRadius: BorderRadius.circular(10),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          focusNode: focus,
          onTap: tap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            child: Row(
              children: [
                Icon(icon, color: Colors.white, size: 24),
                const SizedBox(width: 14),
                Expanded(
                  child: Text(
                    text,
                    style: const TextStyle(color: Colors.white, fontSize: 18),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}
