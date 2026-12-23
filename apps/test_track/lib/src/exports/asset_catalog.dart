/// The game's exported assets: what `tool/export_assets_test.dart`
/// wrote (the creators' own .glb files and a manifest listing them).
/// They are not in git; the folder is `assets/exports` in the app
/// (bundled when present) and tests read it from disk.
library;

import 'dart:convert';

/// The folder the exports are written to and bundled from.
const exportsFolder = 'assets/exports';

/// The manifest's file name in [exportsFolder].
const manifestFile = 'manifest.json';

enum AssetKind { area, car }

class AssetEntry {
  const AssetEntry(this.kind, this.id, this.name, this.file);
  final AssetKind kind;

  /// `town_streets`, `car_hotHatch`.
  final String id;

  /// The name its creator gave it.
  final String name;

  /// Its file's name in [exportsFolder].
  final String file;
}

class AssetCatalog {
  const AssetCatalog(this.entries);

  /// Reads the manifest's [text].
  factory AssetCatalog.parse(String text) {
    final j = jsonDecode(text) as Map<String, Object?>;
    return AssetCatalog([
      for (final f in (j['files']! as List).cast<Map<String, Object?>>())
        AssetEntry(
          AssetKind.values.byName(f['kind']! as String),
          f['id']! as String,
          f['name']! as String,
          f['file']! as String,
        ),
    ]);
  }

  final List<AssetEntry> entries;

  List<AssetEntry> get areas => [
    for (final e in entries)
      if (e.kind == AssetKind.area) e,
  ];

  List<AssetEntry> get cars => [
    for (final e in entries)
      if (e.kind == AssetKind.car) e,
  ];

  AssetEntry byId(String id) => entries.firstWhere((e) => e.id == id);
}
