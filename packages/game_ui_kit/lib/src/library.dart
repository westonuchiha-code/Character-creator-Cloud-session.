// The whole kit: every piece, grouped, and exporting all of it.
import 'arrows.dart';
import 'buttons.dart';
import 'icons.dart';
import 'numbers.dart';
import 'piece.dart';
import 'prompts.dart';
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
];

/// The pieces drawn in theme [t]'s colours.
List<UiPiece> themedPieces(UiTheme t) => [
  ...arrowPieces(t),
  ...cursorPieces(t),
  ...buttonPieces(t),
  ...windowPieces(t),
  ...barPieces(t),
  ...animationPieces(t),
];

/// Everything as it looks in theme [t], in group order.
List<UiPiece> uiPieces(UiTheme t) {
  final all = [...themedPieces(t), ...plainPieces()];
  return [for (final g in uiGroups) ...all.where((p) => p.group == g)];
}

/// Every file the kit makes: each themed piece in every theme, the
/// others once.
List<UiPiece> allUiPieces() => [
  for (final t in uiThemes) ...themedPieces(t),
  ...plainPieces(),
];

/// Writes every piece of [pieces] (default: the whole kit) into [dir];
/// how many.
int exportUiKit(String dir, {List<UiPiece>? pieces}) {
  final list = pieces ?? allUiPieces();
  for (final p in list) {
    exportPiece(p, dir);
  }
  return list.length;
}
