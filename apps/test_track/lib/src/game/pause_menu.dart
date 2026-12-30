/// The pause menu over a standing drive: go on, back on the road, or
/// change car. Drawn with the kit's window, buttons and icons.
library;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../ui/kit_widgets.dart';
import '../ui/ui_kit.dart';
import 'pad_menu.dart';

class PauseMenu extends StatefulWidget {
  const PauseMenu({
    super.key,
    required this.kit,
    required this.onResume,
    required this.onRoad,
    required this.onChange,
  });
  final UiKit kit;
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
      onSelect: widget.onRoad,
      child: KitScope.fit(
        kit: widget.kit,
        child: Builder(builder: _menu),
      ),
    ),
  );

  Widget _menu(BuildContext context) {
    final dot = KitScope.of(context).dot;
    final plate = widget.kit.piece('title_plate').middles[0];
    return ColoredBox(
      color: Color(widget.kit.panel).withAlpha(0x90),
      child: Center(
        child: SingleChildScrollView(
          child: SizedBox(
            width: 240 * dot,
            child: KitSlice(
              'window',
              pad: const EdgeInsets.fromLTRB(16, 14, 16, 14),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  KitSlice(
                    'title_plate',
                    pad: const EdgeInsets.fromLTRB(8, 6, 8, 6),
                    child: KitText(
                      'Paused',
                      title: true,
                      size: 2,
                      align: TextAlign.center,
                      ground: plate,
                    ),
                  ),
                  SizedBox(height: 10 * dot),
                  _item(
                    const KitPicture('pause_badge', frameName: 'playing'),
                    'Resume',
                    widget.onResume,
                    dot,
                    focus: _first,
                  ),
                  _item(
                    KitTouchPicture('touch_reset', size: 22 * dot),
                    'Back on the road',
                    widget.onRoad,
                    dot,
                    prompt: const KitPrompt(PromptFor.road),
                  ),
                  _item(
                    KitTouchPicture('touch_change_car', size: 22 * dot),
                    'Change car',
                    widget.onChange,
                    dot,
                  ),
                  SizedBox(height: 6 * dot),
                  Wrap(
                    alignment: WrapAlignment.center,
                    spacing: 14 * dot,
                    children: const [
                      KitPrompt(PromptFor.pick, label: 'Pick'),
                      KitPrompt(PromptFor.back, label: 'Resume'),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  static Widget _item(
    Widget icon,
    String text,
    VoidCallback tap,
    double dot, {
    FocusNode? focus,
    Widget? prompt,
  }) => Padding(
    padding: EdgeInsets.symmetric(vertical: 2 * dot),
    child: SizedBox(
      height: 44 * dot,
      child: KitButton(
        text: text,
        icon: icon,
        onTap: tap,
        focusNode: focus,
        prompt: prompt,
      ),
    ),
  );
}
