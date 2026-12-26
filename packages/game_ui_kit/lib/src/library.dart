// The whole kit: every piece, grouped, and exporting all of it.
import 'arrows.dart';
import 'buttons.dart';
import 'icons.dart';
import 'numbers.dart';
import 'piece.dart';
import 'prompts.dart';
import 'racing_hud.dart';
import 'racing_styles.dart';
import 'screens.dart';
import 'theme.dart';
import 'windows.dart';

/// The groups, in the order the page shows them.
const uiGroups = [
  'Arrows',
  'Cursors',
  'Buttons',
  'Prompts',
  'Numbers',
  'Icons',
  'Status',
  'Windows',
  'Bars',
  'Animations',
  racingGroup,
  itemKindGroup,
  screenGroup,
  markerGroup,
];

List<UiPiece>? _plain;

/// The pieces with their own colours (the same in every theme), built once.
List<UiPiece> plainPieces() => _plain ??= [
  ...handPieces(),
  ...promptPieces(),
  ...numberPieces(),
  ...iconPieces(),
  barFillPiece(),
  pressBlinkPiece(),
  ...racingPlainPieces(),
  ...screenPlainPieces(),
  ...screens2PlainPieces(),
];

/// The pieces drawn in theme [t]'s colours.
List<UiPiece> themedPieces(UiTheme t) => [
  ...arrowPieces(t),
  ...cursorPieces(t),
  ...buttonPieces(t),
  ...windowPieces(t),
  ...barPieces(t),
  ...animationPieces(t),
  ...racingThemedPieces(t),
  ...racingMoreThemedPieces(t),
  ...screenThemedPieces(t),
  ...screens2ThemedPieces(t),
];

/// Everything as it looks in theme [t], in group order.
List<UiPiece> uiPieces(UiTheme t) {
  final all = [...themedPieces(t), ...plainPieces()];
  return [for (final g in uiGroups) ...all.where((p) => p.group == g)];
}

/// Every file the kit makes: each themed piece in every theme (the
/// racing HUD in its own extra themes too), the others once, then the
/// racing HUD's smooth styles.
List<UiPiece> allUiPieces() => [
  for (final t in uiThemes) ...themedPieces(t),
  for (final t in racingThemes.skip(uiThemes.length)) ...[
    ...racingThemedPieces(t),
    ...racingMoreThemedPieces(t),
  ],
  ...plainPieces(),
  ...racingSmoothPieces(),
];

/// Writes every piece of [pieces] (default: the whole kit) into [dir];
/// how many. With any racing HUD piece comes `racing_hud.json`: the
/// racing HUD's styles, which piece is which kind in each, and each
/// style's layout.
int exportUiKit(String dir, {List<UiPiece>? pieces}) {
  final list = pieces ?? allUiPieces();
  for (final p in list) {
    exportPiece(p, dir);
  }
  return list.length;
}
