import 'dart:io';
import 'dart:typed_data';

/// The exports are not in git: without them there is nothing to load.
final haveExports = File('assets/exports/yard.glb').existsSync();

Future<Uint8List> exported(String f) => File('assets/exports/$f').readAsBytes();
