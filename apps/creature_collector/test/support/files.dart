import 'dart:io';
import 'dart:typed_data';

/// The creators' exports are not in git: tests that read them say so and
/// are left out where they have not been written (tool/export).
final haveExports = File('assets/exports/home_bedroom.glb').existsSync();
const noExports = 'needs tool/export to have run';

Future<Uint8List> exported(String path) async =>
    File('assets/exports/$path').readAsBytesSync();
