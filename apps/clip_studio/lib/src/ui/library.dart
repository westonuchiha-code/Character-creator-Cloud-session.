/// What the screen offers to pick: songs in the music folder, people
/// (Locker presets and models, Creator design files, built-in people),
/// moves, sets and looks; and where clips and recipes go.
library;

import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:puppet_stage/clip_api.dart';

import '../locker.dart';
import '../plan.dart';
import '../scene.dart';

/// The clip folder: Projects/Clips in the user's home (clips, recipes/,
/// music/, designs/).
String get clipsDir {
  final home =
      Platform.environment['USERPROFILE'] ??
      Platform.environment['HOME'] ??
      '.';
  return p.join(home, 'Projects', 'Clips');
}

String get recipesDir => p.join(clipsDir, 'recipes');

/// Where scene recipes (skits) live.
String get skitsDir => p.join(clipsDir, 'skits');

/// A person to put in the clip, as a recipe cast entry.
class PersonChoice {
  const PersonChoice(this.name, this.entry, {this.thumb, this.what = ''});
  final String name;

  /// The cast entry ({"preset": ...}, {"glb": ...}...).
  final Map<String, Object?> entry;

  /// A picture of them (null: none).
  final String? thumb;

  /// Where they come from (Preset, Model, Design, Built-in).
  final String what;

  /// Whether the cast entry [e] is this person (by its source: a Locker
  /// id or name, a file, a kind; extras like a mood don't count).
  bool same(Map<String, Object?> e) {
    for (final k in const ['preset', 'glb', 'design', 'kind']) {
      final mine = entry[k];
      if (mine == null) continue;
      final theirs = '${e[k] ?? ''}'.toLowerCase();
      return theirs == '$mine'.toLowerCase() ||
          (k != 'kind' && k != 'design' && theirs == name.toLowerCase());
    }
    return false;
  }
}

class Library {
  Library({String? locker}) : locker = Locker(locker);
  final Locker locker;

  /// Songs (wav, mp3, ogg) in Clips/music and the Locker's Music.
  List<String> songs() {
    final out = <String>[];
    for (final d in [p.join(clipsDir, 'music'), p.join(locker.dir, 'Music')]) {
      final dir = Directory(d);
      if (!dir.existsSync()) continue;
      for (final f in dir.listSync().whereType<File>()) {
        final e = p.extension(f.path).toLowerCase();
        if (e == '.wav' || e == '.mp3' || e == '.ogg') out.add(f.path);
      }
    }
    return out..sort();
  }

  /// Everyone who can be in a clip: Locker presets and models, design
  /// files in Clips/designs, then the built-in people. Other creators'
  /// presets and exports (cars, rides, monsters, weapons, items,
  /// vehicles) are listed by what they are; rooms are sets, not cast.
  List<PersonChoice> people() {
    final out = <PersonChoice>[];
    for (final (folder, what) in [('Presets', 'Preset'), ('Models', 'Model')]) {
      final d = Directory(p.join(locker.dir, folder));
      if (!d.existsSync()) continue;
      final infos = d.listSync().whereType<File>().where(
        (f) => f.path.endsWith('.info.json'),
      );
      for (final f in infos) {
        try {
          final j = jsonDecode(f.readAsStringSync());
          if (j is! Map) continue;
          final id = '${j['id']}', name = '${j['name'] ?? id}';
          final ext = '${j['extension'] ?? ''}'.toLowerCase();
          String? kind;
          if (what == 'Preset') {
            final extra = j['extra'];
            kind = extra is Map ? '${extra['kind'] ?? 'character'}' : null;
          } else if (ext == 'glb') {
            kind = glbKindAt(p.join(d.path, '$id.glb'));
          } else {
            continue;
          }
          if (kind != null && !castKinds.contains(kind)) continue;
          final thumb = p.join(d.path, '$id.thumb.png');
          out.add(
            PersonChoice(
              name,
              // (By id: two Locker items can share a name.)
              {what == 'Preset' ? 'preset' : 'glb': id, 'name': name},
              thumb: File(thumb).existsSync() ? thumb : null,
              what: kind == null || kind == 'character'
                  ? what
                  : '${kindLabel(kind)} ($what)',
            ),
          );
        } on FormatException {
          continue;
        }
      }
    }
    final designs = Directory(p.join(clipsDir, 'designs'));
    if (designs.existsSync()) {
      for (final f in designs.listSync().whereType<File>()) {
        if (!f.path.endsWith('.json')) continue;
        String kind = 'character';
        try {
          final j = jsonDecode(f.readAsStringSync());
          if (j is Map && j['kind'] is String) kind = j['kind'] as String;
        } on FormatException {
          continue;
        }
        if (!castKinds.contains(kind)) continue;
        final png = '${p.withoutExtension(f.path)}.png';
        out.add(
          PersonChoice(
            p.basenameWithoutExtension(f.path),
            {'design': f.path},
            thumb: File(png).existsSync() ? png : null,
            what: kind == 'character'
                ? 'Design'
                : '${kindLabel(kind)} (Design)',
          ),
        );
      }
    }
    out.sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
    for (final k in Kind.values) {
      out.add(PersonChoice(k.label, {'kind': k.name}, what: 'Built-in'));
    }
    return out;
  }

  /// The saved recipes (Clips/recipes, then Clips itself).
  List<String> recipes() {
    final out = <String>[];
    for (final d in [recipesDir, clipsDir]) {
      final dir = Directory(d);
      if (!dir.existsSync()) continue;
      for (final f in dir.listSync().whereType<File>()) {
        final name = p.basename(f.path);
        if (name.endsWith('.json') &&
            !name.startsWith('_') &&
            !SceneRecipe.isSceneFile(f.path)) {
          out.add(f.path);
        }
      }
    }
    return out;
  }

  /// Saved scene recipes (skits): Clips/skits, then any in the recipe
  /// folders.
  List<String> scenes() {
    final out = <String>[];
    for (final d in [skitsDir, recipesDir, clipsDir]) {
      final dir = Directory(d);
      if (!dir.existsSync()) continue;
      for (final f in dir.listSync().whereType<File>()) {
        final name = p.basename(f.path);
        if (name.endsWith('.json') &&
            !name.startsWith('_') &&
            SceneRecipe.isSceneFile(f.path)) {
          out.add(f.path);
        }
      }
    }
    return out;
  }
}

/// The kinds of creator designs and exports a cast can hold.
const castKinds = {
  'character',
  'monster',
  'car',
  'ride',
  'vehicle',
  'weapon',
  'item',
};

/// A kind's name to show ("Car", "Monster").
String kindLabel(String kind) =>
    kind.isEmpty ? kind : '${kind[0].toUpperCase()}${kind.substring(1)}';

/// Every move a dance list can hold: the grooves, then the hip hop steps.
List<String> get danceChoices => [...grooves, ...hipHopSteps];

/// A move's name to show ("Two-step", "Dance 12").
/// A move's name to show ("Two-step", "Dance 12"); a figure's own clip
/// from its exported file ("own:drinkPotion") shows its clip name.
String moveName(String id) => id.startsWith(ownPrefix)
    ? id.substring(ownPrefix.length)
    : moveById(id)?.label ?? id;

/// The sets by id, with their names.
final setChoices = {for (final s in StageSet.values) s.name: s.label};

/// The film looks ('' for none).
final filmChoices = ['', ...FilmLook.presets.keys.where((k) => k != 'Clean')];

/// A name for a person entry in a recipe.
String personName(Object? entry) {
  if (entry is String) return entry;
  if (entry is! Map) return '?';
  final n = entry['name'] ?? entry['preset'] ?? entry['glb'];
  if (n != null) return '$n';
  if (entry['design'] != null) {
    return p.basenameWithoutExtension('${entry['design']}');
  }
  final k = Kind.values.where((k) => k.name == entry['kind']).firstOrNull;
  return k?.label ?? '?';
}
