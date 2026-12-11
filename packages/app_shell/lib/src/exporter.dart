import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:file_selector/file_selector.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

/// Gets a file or text out of the app: the share sheet on Android, a
/// "Save as" dialog on Windows and Linux.
class Exporter {
  const Exporter();

  /// Returns a message for the user, or null if cancelled.
  /// [companions]: files that go with it, by the suffix that replaces its
  /// extension (`{'.clips.json': ...}`: `<name>.clips.json` beside the
  /// chosen `<name>.glb`; shared along with it).
  Future<String?> exportFile(
    String fileName,
    Uint8List bytes, {
    String? mimeType,
    Map<String, Uint8List> companions = const {},
  }) async {
    if (Platform.isWindows || Platform.isLinux || Platform.isMacOS) {
      final ext = p.extension(fileName).replaceFirst('.', '');
      final location = await getSaveLocation(
        suggestedName: fileName,
        acceptedTypeGroups: [
          if (ext.isNotEmpty)
            XTypeGroup(label: ext.toUpperCase(), extensions: [ext]),
        ],
      );
      if (location == null) return null;
      await File(location.path).writeAsBytes(bytes, flush: true);
      for (final e in companions.entries) {
        await File(p.withoutExtension(location.path) + e.key)
            .writeAsBytes(e.value, flush: true);
      }
      return 'Saved ${p.basename(location.path)}';
    }
    final dir = await getTemporaryDirectory();
    final file = File(p.join(dir.path, fileName));
    await file.writeAsBytes(bytes, flush: true);
    final extra = <XFile>[];
    for (final e in companions.entries) {
      final f = File(p.withoutExtension(file.path) + e.key);
      await f.writeAsBytes(e.value, flush: true);
      extra.add(XFile(f.path));
    }
    final r = await SharePlus.instance.share(
      ShareParams(
        files: [
          XFile(file.path, mimeType: mimeType),
          ...extra,
        ],
        title: fileName,
      ),
    );
    return r.status == ShareResultStatus.dismissed ? null : 'Exported';
  }

  /// Asks for a file to open (one of [extensions]): its name and bytes, or
  /// null if cancelled.
  Future<(String, Uint8List)?> importFile(
    List<String> extensions, {
    String label = 'Files',
  }) async {
    final f = await openFile(
      acceptedTypeGroups: [XTypeGroup(label: label, extensions: extensions)],
    );
    if (f == null) return null;
    return (f.name, await f.readAsBytes());
  }

  /// Shares text (Android/Windows) or saves it as a .txt file (Linux).
  Future<String?> exportText(String fileName, String text) async {
    if (Platform.isLinux) {
      return exportFile(fileName, Uint8List.fromList(utf8.encode(text)));
    }
    await SharePlus.instance.share(ShareParams(text: text, subject: fileName));
    return null;
  }
}
