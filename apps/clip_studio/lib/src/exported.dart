/// Characters on Clip Studio's stage come from their exported files: a
/// character .glb as a game reads it ([ExportFigure]), with the gear and
/// props it carries as their own .glb files. A Creator design (a Locker
/// preset or a design file) is first exported in memory by the Creator's
/// own export (every move, the dances too), so it plays every Creator
/// move and shows what any game would.
library;

import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:app_shell/app_shell.dart' show runInBackground;
import 'package:character_creator/exports_api.dart';
import 'package:character_kit/facet.dart' as ck;
import 'package:character_kit/realistic.dart' show RealisticDesign;
import 'package:path/path.dart' as p;

import 'export_figure.dart';

/// Whether a character's [design] is a non-anime one (its own creator
/// page's, `model: realistic`).
bool isNonAnime(Map<Object?, Object?> design) =>
    design['model'] == RealisticDesign.model;

/// The gear a character export carries, as the Creator exports each
/// piece (its own .glb, EXPORTS.md Weapon / shield), from the design in
/// the file's extras: the right hand's on `grip_R`, a second sword on
/// `grip_L`, a shield on `shield_L`.
List<GearFile> carriedGear(Map<String, Object?> design, ck.FacetLook look) {
  // (A non-anime character's design has no gear slots.)
  if (isNonAnime(design)) return const [];
  final d = ck.CharacterDesign.fromJson(design);
  return [
    for (final (w, on) in [
      (d.rightHand, 'grip_R'),
      (d.leftHand, 'grip_L'),
      (d.leftArm, 'shield_L'),
    ])
      if (w != null)
        if (gearGlbJob((w.toJson(), look.index)) case final glb?)
          (glb: glb, on: on),
  ];
}

/// The props a character export's clips show (EXPORTS.md Props): the
/// files beside [file] named as its `clipSet.props` says
/// (`<name> - prop - <id>.glb`), else made as the Creator makes them
/// from the design in the file.
List<GearFile> clipProps(Uint8List glb, {String? file}) {
  final extras = glbChunks(glb).$1['extras'] as Map? ?? const {};
  final props = (extras['clipSet'] as Map?)?['props'];
  final out = <GearFile>[];
  final missing = <String>{};
  if (props is Map) {
    for (final e in props.entries) {
      final suffix = (e.value as Map?)?['fileSuffix'];
      final beside = file == null || suffix is! String
          ? null
          : File(p.withoutExtension(file) + suffix);
      if (beside != null && beside.existsSync()) {
        out.add((glb: beside.readAsBytesSync(), on: null));
      } else {
        missing.add('${e.key}');
      }
    }
  }
  final design = extras['design'];
  if (missing.isEmpty || design is! Map) return out;
  final (spec, own) = () {
    final j = design.cast<String, Object?>();
    if (isNonAnime(design)) {
      final d = RealisticDesign.fromJson(j);
      return (d.spec, d.name);
    }
    final d = ck.CharacterDesign.fromJson(j);
    return (d.toSpec(), d.name);
  }();
  final moves = {
    for (final c in ((extras['clips'] as Map?) ?? const {}).values)
      if (c is Map && c['moveId'] is String) c['moveId'] as String,
  };
  for (final (suffix, bytes) in propFiles(spec, moves, name: own)) {
    final id = suffix.split(' - prop - ').last.replaceAll('.glb', '');
    if (props is! Map || missing.contains(id)) {
      out.add((glb: bytes, on: null));
    }
  }
  return out;
}

/// The look Creator exports are made in for the clip's look.
ck.FacetLook exportLook({bool clean = false}) =>
    clean ? ck.FacetLook.clean : ck.FacetLook.ps1;

/// Character exports made in memory, kept for the next build (the app
/// rebuilds a clip on every change).
final _made = <String, Future<Uint8List>>{};

/// The Creator's export of character [design] with every move (its
/// "all moves" .glb), made in the background ([inline]: on this
/// thread, for tools and tests).
Future<Uint8List> exportCharacter(
  Map<String, Object?> design,
  ck.FacetLook look, {
  bool inline = false,
}) {
  final key = '${look.name}|${jsonEncode(design)}';
  final have = _made.remove(key);
  if (have != null) return _made[key] = have;
  final job = (design, look.index);
  final theirs = (design, true);
  final f = isNonAnime(design)
      ? inline
            ? Future.sync(() => realisticExportJob(theirs))
            : runInBackground(realisticExportJob, theirs)
      : inline
      ? Future.sync(() => facetGlbAllMovesJob(job))
      : runInBackground(facetGlbAllMovesJob, job);
  _made[key] = f;
  f.catchError((Object _) {
    _made.remove(key);
    return Uint8List(0);
  }).ignore();
  while (_made.length > 6) {
    _made.remove(_made.keys.first);
  }
  return f;
}

/// A character .glb on the stage with what it carries: [gear] if given
/// (else the gear in its design, exported), its clips' props.
Future<ExportFigure> exportFigure(
  Uint8List glb, {
  required String name,
  String? file,
  List<GearFile>? gear,
}) async {
  final extras = (glbChunks(glb).$1['extras'] as Map?) ?? const {};
  final design = extras['design'];
  // (Its gear in the character's own look.)
  final look = ck.FacetLook.values
      .where((l) => l.name == extras['look'])
      .firstOrNull;
  return ExportFigure.load(
    glb,
    name: name,
    gear:
        gear ??
        (design is Map
            ? carriedGear(
                design.cast<String, Object?>(),
                look ?? ck.FacetLook.ps1,
              )
            : const []),
    props: clipProps(glb, file: file),
  );
}

/// The .glb a creator's design (any kind but a character: weapon, ride,
/// room, item, vehicle, car, monster) exports to, as its Export menu
/// makes it, or null if [design] is none of them.
Future<Uint8List?> thingExport(
  Uint8List design,
  ck.FacetLook look, {
  bool inline = false,
}) async {
  Object? j;
  try {
    j = jsonDecode(utf8.decode(design));
  } on FormatException {
    return null;
  }
  if (j is! Map) return null;
  if (j['kind'] == 'monster') {
    final job = (j.cast<String, Object?>(), look.index);
    return inline ? monsterGlbJob(job) : runInBackground(monsterGlbJob, job);
  }
  for (final kind in const [
    'weapon',
    'ride',
    'item',
    'vehicle',
    'car',
    'room',
  ]) {
    try {
      final job = (kind, design, look.index);
      final files = inline
          ? packThingJob(job)
          : await runInBackground(packThingJob, job);
      return files.glb;
    } on Object {
      continue;
    }
  }
  return null;
}
