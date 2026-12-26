// The Fonts page (Start menu, "Fonts"): our own eight pixel fonts, each
// shown in a sample line; pick one to export it, or export them all.
// Each font goes out as a real .ttf and a glyph sheet with BMFont
// metrics (font_export.dart). Windows and Linux: Documents/Character
// Creator/Fonts; Android: the Asset Locker's folder, Fonts (the folder
// the app was given; its own Documents can't be reached by a game). A
// controller: the d-pad picks, A exports, B closes.
import 'dart:io';
import 'dart:typed_data';

import 'package:app_shell/app_shell.dart';
import 'package:font_kit/font_kit.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pad_input/pad_input.dart' show PadKind;

import '../exports.dart';
import '../game_pack/game_pack_page.dart' show PackPlace;
import '../pad_core.dart' show PadScope;
import '../theme.dart';
import 'font_export.dart';

/// The folder the fonts go in.
const fontsFolder = 'Fonts';

/// Opens the Fonts page.
Future<void> openFonts(BuildContext context, {PadKind? pad}) {
  final locker = Shell.of(context).locker;
  return Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (context) => Theme(
        data: Cc.theme(),
        child: PadScope(
          focusFirst: pad != null,
          child: FontsPage(locker: locker),
        ),
      ),
    ),
  );
}

/// Windows/Linux: Documents/Character Creator; Android: the Locker's
/// folder (connected first if need be; null: it was not).
Future<PackPlace?> defaultFontsPlace(AssetLocker locker) async {
  if (Platform.isAndroid) {
    if (!locker.ready && !await locker.connect()) return null;
    return (fs: locker.fs, parent: '', shown: AssetLocker.folderName);
  }
  return (
    fs: IoLockerFs(await Exports.folder()),
    parent: '',
    shown: 'Documents/${Exports.folderName}',
  );
}

class FontsPage extends StatefulWidget {
  const FontsPage({super.key, required this.locker, this.place, this.build});

  final AssetLocker locker;

  /// Where the fonts go (null: [defaultFontsPlace]).
  final Future<PackPlace?> Function()? place;

  /// Makes the files (null: [fontSetInBackground]; tests: on this thread).
  final Future<Map<String, Uint8List>> Function(List<String>? ids)? build;

  @override
  State<FontsPage> createState() => FontsPageState();
}

class FontsPageState extends State<FontsPage> {
  bool busy = false;
  String message = '';
  final _samples = <String, Future<Uint8List>>{};

  Future<Uint8List> _sample(FontInfo f) => _samples[f.id] ??= runInBackground(
    fontSampleJob,
    (f.id, fontSample(f), 2, 0xFFFFFFFF),
  );

  /// Exports the fonts [ids] (null: all) into the Fonts folder, with the
  /// list file of what was exported.
  Future<void> export(List<String>? ids) async {
    if (busy) return;
    final what = ids == null
        ? 'all ${allFonts.length} fonts'
        : [for (final id in ids) fontInfoById(id)!.name].join(', ');
    setState(() {
      busy = true;
      message = 'Exporting $what…';
    });
    String msg;
    try {
      final place =
          await (widget.place ?? () => defaultFontsPlace(widget.locker))();
      if (place == null) {
        msg = 'Fonts need the Asset Locker';
      } else {
        final files = await (widget.build ?? fontSetInBackground)(ids);
        final dir = place.parent.isEmpty
            ? fontsFolder
            : '${place.parent}/$fontsFolder';
        // (One font exported: the list file keeps the others already
        // there. All: it lists all.)
        for (final e in files.entries) {
          if (e.key == fontsListFile && ids != null) continue;
          await place.fs.write('$dir/${e.key}', e.value);
        }
        if (ids != null) await _relist(place.fs, dir);
        msg =
            'Saved $what (${files.length - 1} files) in '
            '${place.shown}/$fontsFolder';
      }
    } catch (e) {
      msg = 'Could not export: $e';
    }
    if (!mounted) return;
    setState(() {
      busy = false;
      message = msg;
    });
  }

  /// Writes the list file of [dir] from the fonts whose files are there.
  Future<void> _relist(LockerFs fs, String dir) async {
    final entries = <Map<String, Object?>>[];
    for (final f in allFonts) {
      final files = <String, Uint8List>{};
      for (final ext in ['ttf', 'png', 'fnt', 'bmfont.json']) {
        final b = await fs.read('$dir/${f.id}.$ext');
        if (b != null) files['${f.id}.$ext'] = b;
      }
      if (files.length == 4) entries.add(fontListEntry(f.id, files));
    }
    await fs.write('$dir/$fontsListFile', fontsListBytes(entries));
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: Cc.night,
    appBar: AppBar(
      title: const Text('Fonts'),
      toolbarHeight: MediaQuery.sizeOf(context).height < 520 ? 40 : null,
    ),
    body: ListView(
      padding: const EdgeInsets.only(bottom: 12),
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(8, 8, 8, 0),
          child: FilledButton.icon(
            key: const ValueKey('fonts all'),
            onPressed: busy ? null : () => export(null),
            icon: const Icon(Icons.download_outlined),
            label: Text('Export all ${allFonts.length} fonts'),
          ),
        ),
        Padding(
          padding: const EdgeInsets.all(12),
          child: Text(
            message.isEmpty
                ? 'Each font: a .ttf any engine loads, and a glyph sheet '
                      '(.png) with its metrics (.fnt, .bmfont.json). Pick '
                      'one to export just that one.'
                : message,
            style: Cc.label(13, color: message.isEmpty ? Cc.dim : Cc.cyan),
          ),
        ),
        for (final f in allFonts)
          ListTile(
            key: ValueKey('font ${f.id}'),
            enabled: !busy,
            onTap: () => export([f.id]),
            title: Text(
              f.hasKana ? '${f.name} (with kana)' : f.name,
              style: Cc.head(15),
            ),
            subtitle: Padding(
              padding: const EdgeInsets.only(top: 6),
              child: SizedBox(
                height: 36,
                child: FutureBuilder<Uint8List>(
                  future: _sample(f),
                  builder: (context, s) => s.data == null
                      ? const SizedBox.shrink()
                      : Align(
                          alignment: Alignment.centerLeft,
                          child: Image.memory(
                            s.data!,
                            fit: BoxFit.contain,
                            filterQuality: FilterQuality.none,
                          ),
                        ),
                ),
              ),
            ),
            trailing: const Icon(Icons.download_outlined),
          ),
      ],
    ),
  );
}
