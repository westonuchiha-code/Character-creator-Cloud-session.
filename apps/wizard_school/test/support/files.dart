import 'dart:io';
import 'dart:typed_data';

import 'package:wizard_school/src/game/hud.dart';
import 'package:wizard_school/src/game/play_page.dart';
import 'package:wizard_school/src/game/play_session.dart';
import 'package:wizard_school/src/game/street_session.dart';

/// The exports, when tool/export has written them.
File exportFile(String path) => File('assets/exports/$path');
bool get haveExports => [
  'yard.glb',
  'girl.glb',
  'wand.glb',
  'teacher.glb',
  'coin.glb', //
  'ui/window_candy.png', 'fonts/dialog.ttf', 'touch/layout.json',
].every((i) => exportFile(i).existsSync());
bool get haveStreet =>
    haveExports &&
    [
      'street.glb', 'things.glb', 'toast.glb', 'carrier.glb', 'cat.glb', //
      'dog1.glb',
      'dog3.glb',
      'car1.glb',
      'car5.glb',
      'driver1.glb',
      'driver5.glb',
      'ui/bar_fill.png',
    ].every((i) => exportFile(i).existsSync());
const noExports = 'no exports: run tool/export first (README)';

Future<Uint8List> _read(String path) async =>
    Uint8List.fromList(await exportFile(path).readAsBytes());

Future<(PlaySession, Hud)> loadFromDisk() => loadPlay(_read);
Future<(StreetSession, Hud)> loadStreetFromDisk() => loadStreet(_read);
