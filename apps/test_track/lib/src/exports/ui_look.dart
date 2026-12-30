/// THE LOOK OF EVERY SCREEN: which of the creators' racing HUD styles,
/// Game UI theme and fonts the game wears. This is the one place that
/// says so. After changing [uiLook] write the files again
/// (`flutter test tool/export_ui_test.dart`): the build carries only the
/// look it uses.
library;

class UiLook {
  const UiLook({
    required this.hud,
    required this.theme,
    this.hudTheme = 'street',
    this.text = 'dialog',
    this.title = 'arcade',
  });

  /// The racing HUD's style: `sim`, `dash`, `neon`, `glass`, `minimal`,
  /// `arcade`, `retro`, `tv`, `sport`, `lcd` (EXPORTS.md, Racing HUD).
  final String hud;

  /// The colours of the one style that comes in several (`retro`).
  final String hudTheme;

  /// The Game UI theme of the windows and buttons: `ps1`, `clean`,
  /// `parchment`, `neon`, `candy`, `iron`.
  final String theme;

  /// The fonts (EXPORTS.md, Fonts) of names and lines, and of titles.
  final String text, title;

  Map<String, Object?> toJson() => {
    'hud': hud,
    'hudTheme': hudTheme,
    'theme': theme,
    'text': text,
    'title': title,
  };
}

const uiLook = UiLook(hud: 'arcade', theme: 'neon');
