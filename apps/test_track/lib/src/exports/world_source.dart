/// Where a world's files are read from: its map file's folder, with
/// `tiles/` and `pictures/` under it. Something that can be handed to a
/// background job, which then reads there itself.
library;

import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

/// Whether this build offers the older test areas and the stand-in world
/// too (`--dart-define=TEST_AREAS=true`, given to the asset tool as well,
/// which leaves their files out otherwise): the demo is its five
/// mountain tracks.
const testAreasAsked = bool.fromEnvironment('TEST_AREAS');

/// A tiled world the game can open: one more place to pick.
class TiledWorldEntry {
  const TiledWorldEntry({
    required this.id,
    required this.name,
    required this.folder,
    required this.mapFile,
    this.startX = 0,
    this.startZ = 0,
    this.heading,
    this.testArea = false,
  });

  /// Only offered with the other test areas ([testAreasAsked]).
  final bool testArea;

  /// Its id among the places to pick, and the name shown.
  final String id, name;

  /// Its folder among the exports (`assets/exports/<folder>`) and its
  /// map file there.
  final String folder, mapFile;

  /// Where a drive starts: on the road nearest this place, world
  /// metres, facing most nearly [heading] (radians, 0 along +Z, a
  /// quarter turn along +X; null: as that road runs).
  final double startX, startZ;
  final double? heading;
}

/// The tiled worlds of this build. ADD A WORLD HERE: one entry, and its
/// folders under `assets:` in pubspec.yaml (the folder itself and its
/// `tiles/`, `pictures/` and, when it has far blocks, `far/`). A world
/// whose files are not in the build is simply not offered.
///
/// The first is the STAND-IN (tool/standin_world.dart): three samples
/// repeated, a test area.
const tiledWorlds = [
  TiledWorldEntry(
    id: 'world',
    name: 'World (stand-in)',
    folder: 'world',
    mapFile: 'standin.world.json',
    testArea: true,
  ),
  // The race tracks (tool/export_tracks.dart).
  TiledWorldEntry(
    id: 'switchback',
    name: 'Switchback',
    folder: 'switchback',
    mapFile: 'switchback.world.json',
    startX: 8.75,
    startZ: 225.45,
    heading: -math.pi / 2,
  ),
  TiledWorldEntry(
    id: 'ridge_run',
    name: 'Ridge run',
    folder: 'ridge_run',
    mapFile: 'ridge_run.world.json',
    startX: 107.75,
    startZ: -172.55,
    heading: -math.pi / 2,
  ),
  TiledWorldEntry(
    id: 'west_pass',
    name: 'West pass',
    folder: 'west_pass',
    mapFile: 'west_pass.world.json',
    startX: 8.25,
    startZ: -236.05,
    heading: -math.pi / 2,
  ),
  TiledWorldEntry(
    id: 'east_pass',
    name: 'East pass',
    folder: 'east_pass',
    mapFile: 'east_pass.world.json',
    startX: -358.25,
    startZ: -184.95,
    heading: math.pi / 2,
  ),
  TiledWorldEntry(
    id: 'rally',
    name: 'Dust rally',
    folder: 'rally',
    mapFile: 'rally.world.json',
    startX: -173.75,
    startZ: 337.95,
    heading: -math.pi / 2,
  ),
];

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

/// The race beside a world's map file (`<id>.world.json`:
/// `<id>.track.json`), an entry as an area's `extras.tracks` has them.
String raceFileOf(String mapFile) =>
    mapFile.replaceFirst('.world.json', '.track.json');
