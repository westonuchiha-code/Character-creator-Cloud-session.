// The whole kit: every piece, grouped, and exporting all of it.
import 'dart:convert';
import 'dart:typed_data';

import 'arrows.dart';
import 'battle_pieces.dart';
import 'buttons.dart';
import 'explore_pieces.dart';
import 'icons.dart';
import 'numbers.dart';
import 'piece.dart';
import 'prompts.dart';
import 'racing_hud.dart';
import 'racing_styles.dart';
import 'party_pieces.dart';
import 'screens.dart';
import 'talk_pieces.dart';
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
  'Battle',
  'Targets',
  'Maps',
  'Talk',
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
  ...battlePieces(),
  ...explorePieces(),
  ...talkPieces(),
  ...partyPieces(),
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

/// Whether [p] is one of the touch controls (touch_controls.dart).
bool isTouchPiece(UiPiece p) => p is HudPiece && p.hud['touch'] != null;

/// The kit's list file, written with a chosen part of the kit
/// ([uiKitFiles]).
const uiKitListFile = 'ui.json';

/// The pieces of a chosen part of the kit: the menu and battle pieces in
/// each of [themes] (ids of [uiThemes]; with any, the pieces that have
/// their own colours once), and the racing HUD in each of [styles] (ids
/// of [racingStyles]; the Retro Pixel style in every racing theme).
/// Every theme and every style together: [allUiPieces], each once.
/// [touch]: the styles whose touch controls are wanted, without the rest
/// of the style (a style's own pieces have them already).
List<UiPiece> uiKitPieces({
  List<String> themes = const [],
  List<String> styles = const [],
  List<String> touch = const [],
}) {
  final seen = <String>{};
  return [
    for (final t in uiThemes)
      if (themes.contains(t.id))
        for (final p in themedPieces(t))
          if (p.group != racingGroup && seen.add(p.name)) p,
    if (uiThemes.any((t) => themes.contains(t.id)))
      for (final p in plainPieces())
        if (p.group != racingGroup && seen.add(p.name)) p,
    for (final s in racingStyles)
      if (styles.contains(s.id) || touch.contains(s.id))
        for (final p
            in s is RetroStyle
                ? [
                    for (final t in racingThemes) ...[
                      ...racingThemedPieces(t),
                      ...racingMoreThemedPieces(t),
                    ],
                    ...plainPieces(),
                  ]
                : s.pieces())
          if (p.group == racingGroup &&
              (styles.contains(s.id) || isTouchPiece(p)) &&
              seen.add(p.name))
            p,
  ];
}

/// Every file of a chosen part of the kit ([uiKitPieces]) by name: each
/// piece's files as [exportPiece] writes them, the palette of each theme
/// a piece is drawn in, `racing_hud.json` with any racing HUD piece, and
/// the list file `ui.json` (which themes and racing styles are there,
/// and every piece: its name, id, group, theme, kind and files).
Map<String, Uint8List> uiKitFiles({
  List<String> themes = const [],
  List<String> styles = const [],
  List<String> touch = const [],
}) {
  final out = <String, Uint8List>{};
  final listed = <Map<String, Object?>>[];
  var racing = false;
  for (final p in uiKitPieces(themes: themes, styles: styles, touch: touch)) {
    out.addAll(pieceFiles(p));
    racing = racing || p.group == racingGroup;
    if (p.theme case final t?) {
      out[paletteFileOf(t)] ??= paletteBytesOf(t);
    }
    listed.add({
      'name': p.name,
      'id': p.id,
      'group': p.group,
      'theme': p.theme?.id,
      'kind': p.sidecar['kind'],
      'image': '${p.name}.png',
      'sidecar': '${p.name}.ui.json',
      if (p.pixelArt) 'editable': '${p.name}.pixelforge.json',
    });
  }
  if (racing) out[racingHudIndexFile] = racingHudIndexBytes();
  out[uiKitListFile] = utf8.encode(
    const JsonEncoder.withIndent(' ').convert({
      'kind': 'game_ui',
      'version': 1,
      'themes': [
        for (final t in uiThemes)
          if (themes.contains(t.id)) t.id,
      ],
      'racingStyles': [
        for (final s in racingStyles)
          if (styles.contains(s.id)) s.id,
      ],
      // (Every style whose touch controls are there.)
      'touchStyles': [
        for (final s in racingStyles)
          if (styles.contains(s.id) || touch.contains(s.id)) s.id,
      ],
      if (racing) 'racingHud': racingHudIndexFile,
      'pieces': listed,
    }),
  );
  return out;
}
