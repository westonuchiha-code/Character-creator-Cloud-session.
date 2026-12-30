import 'dart:io';
import 'dart:typed_data';

import 'package:wizard_school/src/game/hud.dart';
import 'package:wizard_school/src/game/play_page.dart';
import 'package:wizard_school/src/game/play_session.dart';

/// The exports, when tool/export has written them.
File exportFile(String path) => File('assets/exports/$path');
bool get haveExports => [
  'yard.glb',
  'yard_platforms.glb',
  'girl.glb',
  'wand.glb',
  'teacher.glb',
  'coin.glb', //
  'ui/window_candy.png', 'fonts/dialog.ttf', 'touch/layout.json',
].every((i) => exportFile(i).existsSync());
const noExports = 'no exports: run tool/export first (README)';

Future<(PlaySession, Hud)> loadFromDisk() => loadPlay(
  (path) async => Uint8List.fromList(await exportFile(path).readAsBytes()),
);
