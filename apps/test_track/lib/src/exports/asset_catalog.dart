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

/// What a whole set of exports holds: a set from before is written again
/// (2: the tyre smoke's effects and rigs; 3: rails that break, with their
/// sparks and dust; 4: what the wheels throw off soft ground).
const exportsVersion = 4;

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
  const AssetCatalog(
    this.entries, {
    this.version = exportsVersion,
    this.effects = const [],
    this.rigs = const [],
  });

  /// Reads the manifest's [text].
  factory AssetCatalog.parse(String text) {
    final j = jsonDecode(text) as Map<String, Object?>;
    return AssetCatalog(
      [
        for (final f in (j['files']! as List).cast<Map<String, Object?>>())
          AssetEntry(
            AssetKind.values.byName(f['kind']! as String),
            f['id']! as String,
            f['name']! as String,
            f['file']! as String,
          ),
      ],
      version: (j['version'] as num?)?.toInt() ?? 1,
      effects: [...((j['effects'] as List?) ?? const []).cast<String>()],
      rigs: [...((j['rigs'] as List?) ?? const []).cast<String>()],
    );
  }

  final List<AssetEntry> entries;
  final int version;

  /// The effects (`<name>.png` and `<name>.vfx.json`) and the racing rigs
  /// (`<name>.racingrig.json`) beside the files.
  final List<String> effects, rigs;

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
