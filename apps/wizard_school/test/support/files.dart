import 'dart:io';
import 'dart:typed_data';

import 'package:wizard_school/src/game/play_page.dart';
import 'package:wizard_school/src/game/play_session.dart';

/// The exports, when tool/export has written them.
File exportFile(String id) => File('assets/exports/$id.glb');
bool get haveExports =>
    ['yard', 'girl', 'wand'].every((i) => exportFile(i).existsSync());
const noExports = 'no exports: run tool/export first (README)';

Future<PlaySession> loadFromDisk() => loadPlay(
  (id) async => Uint8List.fromList(await exportFile(id).readAsBytes()),
);
