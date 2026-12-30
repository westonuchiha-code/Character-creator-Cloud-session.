// The game's screens, written with the creators' own exporters: one
// racing HUD style with racing_hud.json, one Game UI theme's windows,
// buttons, cursors, icons and controller prompts with ui.json (EXPORTS.md,
// Game UI), and two fonts with fonts.json (Fonts), into `ui/` of the
// exports. Which ones: `lib/src/exports/ui_look.dart`.
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:font_kit/font_kit.dart';
import 'package:game_ui_kit/game_ui_kit.dart';
import 'package:test_track/src/exports/ui_export.dart';
import 'package:test_track/src/exports/ui_look.dart';

/// The groups of the kit a racing game's screens use (the battle, map
/// and shop pieces stay behind).
const _groups = {
  'Arrows',
  'Cursors',
  'Buttons',
  'Prompts',
  'Icons',
  'Windows',
  'Animations',
  'Screens',
  racingGroup,
};

/// The files of [look] by name, as the Game pack writes them less what
/// only an editor reads.
Map<String, Uint8List> uiFiles(UiLook look) {
  final all = uiKitFiles(themes: [look.theme], styles: [look.hud]);
  final list = jsonDecode(utf8.decode(all[uiKitListFile]!)) as Map;
  final pieces = [
    for (final p in (list['pieces'] as List).cast<Map<String, Object?>>())
      if (_groups.contains(p['group']) &&
          !(p['id']! as String).startsWith('transition_') &&
          (p['theme'] == null ||
              p['theme'] ==
                  (p['group'] == racingGroup ? look.hudTheme : look.theme)))
        p..remove('editable'),
  ];
  final out = <String, Uint8List>{
    for (final p in pieces)
      for (final f in [p['image']! as String, p['sidecar']! as String])
        f: all[f]!,
    for (final t in {look.theme, for (final p in pieces) ?p['theme']})
      if (all['ui_$t.palette.json'] case final Uint8List b)
        'ui_$t.palette.json': b,
    uiHudFile: all[racingHudIndexFile]!,
    uiListFile: _json({...list, 'pieces': pieces}),
  };
  final fonts = <Map<String, Object?>>[];
  for (final id in {look.text, look.title}) {
    final sheet = exportBmFont(buildFontById(id)!, pageFile: '$id.png');
    final metrics = utf8.encode(bmFontJsonText(sheet));
    final bm = jsonDecode(utf8.decode(metrics)) as Map;
    final common = bm['common'] as Map;
    out['$id.png'] = sheet.png;
    out['$id.bmfont.json'] = metrics;
    fonts.add({
      'id': id,
      'name': fontInfoById(id)!.name,
      'cellHeight': (bm['info'] as Map)['size'],
      'lineHeight': common['lineHeight'],
      'base': common['base'],
      'sheet': {'file': '$id.png', 'bytes': sheet.png.length},
      'bmfontJson': {'file': '$id.bmfont.json', 'bytes': metrics.length},
    });
  }
  out[uiFontsFile] = _json({
    'kind': 'fonts',
    'version': 1,
    'filter': 'nearest',
    'fonts': fonts,
  });
  // (Last: a folder with it is a whole set, and says which.)
  out[uiLookFile] = _json(look.toJson());
  return out;
}

Uint8List _json(Object? v) =>
    utf8.encode(const JsonEncoder.withIndent(' ').convert(v));

/// Whether [folder] (the exports) holds the interface files of [look].
bool uiExported(String folder, {UiLook look = uiLook}) {
  final f = File('$folder/$uiFolder/$uiLookFile');
  return f.existsSync() &&
      f.readAsStringSync() == utf8.decode(_json(look.toJson()));
}

/// Writes [look]'s files into `ui/` of [folder]; how many bytes. Files of
/// another look written there before are taken away.
int exportUi(
  String folder, {
  UiLook look = uiLook,
  void Function(String)? log,
}) {
  final dir = Directory('$folder/$uiFolder')..createSync(recursive: true);
  final files = uiFiles(look);
  for (final old in dir.listSync().whereType<File>()) {
    final name = old.uri.pathSegments.last;
    if (name != 'README.md' && !files.containsKey(name)) old.deleteSync();
  }
  var bytes = 0;
  for (final e in files.entries) {
    File('${dir.path}/${e.key}').writeAsBytesSync(e.value);
    bytes += e.value.length;
  }
  log?.call('$uiFolder/: ${files.length} files, ${bytes ~/ 1024} KB');
  return bytes;
}
