/// Where a world's files are read from: its map file's folder, with
/// `tiles/` and `pictures/` under it. Something that can be handed to a
/// background job, which then reads there itself.
library;

import 'dart:io';
import 'dart:typed_data';

/// The world the game opens: its folder among the exports and its map
/// file there. The STAND-IN (tool/standin_world.dart) until the Room
/// Creator exports real worlds: then this names the real one.
const worldFolder = 'world';
const worldMapFile = 'standin.world.json';

abstract class WorldSource {
  /// The bytes of [file], named from the map file's folder
  /// (`tiles/2_1.glb`).
  Future<Uint8List> read(String file);
}

/// A folder on disk.
class FolderSource implements WorldSource {
  const FolderSource(this.folder);
  final String folder;

  @override
  Future<Uint8List> read(String file) =>
      File.fromUri(Directory(folder).uri.resolve(file)).readAsBytes();
}

/// A tile's or a time's file name where a .glb's own `uri` points
/// (`../pictures/<hash>.png` from `tiles/`): its name from the map
/// file's folder.
String worldFileOf(String uri, {String from = 'tiles/'}) =>
    Uri.parse(from).resolve(uri).path;
