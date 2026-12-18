/// A clip recipe: a few lines of JSON saying which song, who dances what,
/// where, how the camera moves, the look, a caption and where the MP4
/// goes. See README.md for the format.
library;

import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;

/// One person in the clip.
class CastEntry {
  const CastEntry({
    this.preset,
    this.design,
    this.glb,
    this.kind,
    this.name,
    this.size,
    this.turn = 0,
    this.dances,
    this.mood,
    this.gear,
    this.seat,
    this.ride,
  });

  /// A character export standing on a ride of the scene's cast (the
  /// ride's name): walking cruises it, running pushes it, and its riding
  /// moves (`rideOllie`...) play on it.
  final String? ride;

  /// A character export sat in a car of the scene's cast:
  /// `{"in": "<the car's name>", "seat": "front.left"}` (the car's
  /// `seat_<id>` nodes).
  final ({String car, String seat})? seat;

  /// What a character export carries, as gear .glb files: each a file
  /// (its own `carry` says where it goes) or `{"file": ..., "on":
  /// "grip_L"}`. Null: the gear in the export's design, as the Creator
  /// exports it; `[]`: nothing.
  final List<({String file, String? on})>? gear;

  /// A Locker preset by name ("Yaba") or file name.
  final String? preset;

  /// A Character Creator design file (.json).
  final String? design;

  /// A .glb model: a Locker model's name ("Lucy") or a file path.
  final String? glb;

  /// A built-in Puppet Stage person (man, woman, girl, robot...).
  final String? kind;

  final String? name;

  /// A model's height in metres (null: as the file says).
  final double? size;

  /// Degrees a model is turned inside (for files that face away).
  final double turn;

  /// This person's own dances (null: the recipe's).
  final Object? dances;

  /// A Creator person's face (character_kit mood name, e.g. "joy").
  final String? mood;

  String get label =>
      name ?? preset ?? glb ?? kind ?? p.basenameWithoutExtension(design ?? '');

  factory CastEntry.fromJson(Object? j) {
    if (j is String) return CastEntry(preset: j);
    if (j is! Map) throw const FormatException('cast: each entry is an object');
    String? s(String k) => j[k] is String ? j[k] as String : null;
    final e = CastEntry(
      preset: s('preset'),
      design: s('design'),
      glb: s('glb'),
      kind: s('kind'),
      name: s('name'),
      size: (j['size'] as num?)?.toDouble(),
      turn: ((j['turn'] as num?) ?? 0).toDouble(),
      dances: j['dances'],
      mood: s('mood'),
      seat: j['seat'] is Map
          ? (
              car: '${(j['seat'] as Map)['in']}',
              seat: '${(j['seat'] as Map)['seat']}',
            )
          : null,
      ride: s('ride'),
      gear: j['gear'] == null
          ? null
          : [
              for (final g
                  in j['gear'] is List ? j['gear'] as List : [j['gear']])
                if (g is String)
                  (file: g, on: null)
                else if (g is Map && g['file'] is String)
                  (file: g['file'] as String, on: g['on'] as String?)
                else
                  throw FormatException(
                    'cast: gear is a file or {"file": ...} ($g)',
                  ),
            ],
    );
    final sources = [e.preset, e.design, e.glb, e.kind].whereType<String>();
    if (sources.length != 1) {
      throw FormatException(
        'cast: give exactly one of preset, design, glb or kind ($j)',
      );
    }
    return e;
  }
}

/// How the camera films: cut every [cutBeats] beats (halved on loud
/// bars), punch in [punch] on the beats, sway like a hand-held phone.
class CameraStyle {
  const CameraStyle({this.cutBeats = 2, this.punch = 0.5, this.sway = 0.5});
  final int cutBeats;
  final double punch, sway;

  static const presets = {
    'tiktok': CameraStyle(),
    'calm': CameraStyle(cutBeats: 8, punch: 0.15, sway: 0.3),
    'hype': CameraStyle(cutBeats: 1, punch: 0.9, sway: 0.7),
    'still': CameraStyle(cutBeats: 8, punch: 0, sway: 0),
  };

  factory CameraStyle.fromJson(Object? j) {
    if (j == null) return const CameraStyle();
    if (j is String) {
      final c = presets[j];
      if (c == null) {
        throw FormatException(
          'camera: "$j" is not one of ${presets.keys.join(', ')}',
        );
      }
      return c;
    }
    if (j is! Map) throw const FormatException('camera: a name or an object');
    final base = CameraStyle.fromJson(j['style'] ?? 'tiktok');
    return CameraStyle(
      cutBeats: ((j['cutBeats'] as num?) ?? base.cutBeats).toInt().clamp(1, 32),
      punch: ((j['punch'] as num?) ?? base.punch).toDouble().clamp(0.0, 1.0),
      sway: ((j['sway'] as num?) ?? base.sway).toDouble().clamp(0.0, 1.0),
    );
  }
}

class Caption {
  const Caption(this.text, {this.at = 'top', this.size = 64});
  final String text;

  /// top, middle or bottom.
  final String at;

  /// Letter height in pixels of the 1080-wide picture.
  final double size;

  static Caption? fromJson(Object? j) {
    if (j == null) return null;
    if (j is String) return j.trim().isEmpty ? null : Caption(j);
    if (j is! Map || j['text'] is! String) {
      throw const FormatException('caption: text, or {"text": ...}');
    }
    return Caption(
      j['text'] as String,
      at: (j['at'] as String?) ?? 'top',
      size: ((j['size'] as num?) ?? 64).toDouble(),
    );
  }
}

class Recipe {
  Recipe({
    required this.path,
    this.song,
    this.start = 0,
    this.length = 15,
    this.bpm,
    this.offset,
    this.songMap,
    required this.cast,
    this.dances = 'auto',
    this.sync = false,
    this.set = 'studio',
    this.camera = const CameraStyle(),
    this.look = 'ps1',
    this.film,
    this.caption,
    required this.out,
    this.seed = 1,
    this.fps = 30,
    this.width = 1080,
    this.height = 1920,
    this.renderScale = 1,
    this.locker,
    this.audio = false,
  });

  /// Put the song into the MP4 (off: a silent clip; the song still sets
  /// the beat).
  final bool audio;

  /// The recipe file (relative paths are from its folder).
  final String path;

  /// The song (wav, mp3 or ogg), where in it to start, and how long the
  /// clip is (seconds).
  /// Null: no song, the clip runs on [bpm] alone (default 120).
  final String? song;
  final double start, length;

  /// Tempo, and where a beat falls in seconds from the clip's start (null:
  /// found from the audio).
  final double? bpm, offset;

  /// An exact song map (.songmap.json, from the album tools).
  final String? songMap;

  final List<CastEntry> cast;

  /// "auto", "grooves", "hiphop", or a list of move ids (played in turn).
  final Object dances;

  /// Everyone dances the same move at the same time.
  final bool sync;

  final String set;
  final CameraStyle camera;

  /// ps1 or clean.
  final String look;

  /// A Puppet Stage film look on top ("90s Video", "Noir"...).
  final String? film;
  final Caption? caption;
  final String out;
  final int seed, fps, width, height;

  /// Renders at width/renderScale and scales up (2: four times faster).
  final int renderScale;

  /// The Asset Locker folder (null: Documents/Asset Locker).
  final String? locker;

  bool get clean => look == 'clean';

  String resolve(String f) =>
      p.isAbsolute(f) ? f : p.normalize(p.join(p.dirname(p.absolute(path)), f));

  static Recipe load(String file) =>
      Recipe.fromJson(jsonDecode(File(file).readAsStringSync()), file);

  factory Recipe.fromJson(Object? j, String path) {
    if (j is! Map) throw const FormatException('A recipe is a JSON object');
    final song = j['song'];
    String? songFile;
    double start = 0, length = 15;
    double? bpm, offset;
    String? map;
    if (song is String) {
      songFile = song.isEmpty ? null : song;
    } else if (song == null || song is Map) {
      // No file: the clip is timed to bpm alone (120 if not given).
      final m = (song as Map?) ?? const {};
      final f = m['file'];
      songFile = f is String && f.isNotEmpty ? f : null;
      start = ((m['start'] as num?) ?? 0).toDouble();
      length = ((m['length'] as num?) ?? 15).toDouble();
      bpm = (m['bpm'] as num?)?.toDouble();
      // "offset": seconds from the clip's start to a beat; "songOffset":
      // seconds from the start of the whole file.
      offset = (m['offset'] as num?)?.toDouble();
      final inFile = (m['songOffset'] as num?)?.toDouble();
      if (offset == null && inFile != null) offset = inFile - start;
      map = m['map'] as String?;
    } else {
      throw const FormatException(
        'song: a file, {"file": ...} or {"bpm": ...}',
      );
    }
    final cast = j['cast'];
    if (cast is! List || cast.isEmpty) {
      throw const FormatException('cast: a list of one or more people');
    }
    final look = (j['look'] as String?) ?? 'ps1';
    if (look != 'ps1' && look != 'clean') {
      throw const FormatException('look: ps1 or clean');
    }
    final size = j['size'];
    final base = p.basenameWithoutExtension(path);
    final r = Recipe(
      path: path,
      song: songFile,
      start: start,
      length: length,
      bpm: bpm,
      offset: offset,
      songMap: map,
      cast: [for (final c in cast) CastEntry.fromJson(c)],
      dances: j['dances'] ?? 'auto',
      sync: j['sync'] == true,
      set: (j['set'] as String?) ?? 'studio',
      camera: CameraStyle.fromJson(j['camera']),
      look: look,
      film: j['film'] as String?,
      caption: Caption.fromJson(j['caption']),
      out: (j['out'] as String?) ?? '$base.mp4',
      seed: ((j['seed'] as num?) ?? 1).toInt(),
      fps: ((j['fps'] as num?) ?? 30).toInt().clamp(10, 60),
      width: size is List ? (size[0] as num).toInt() : 1080,
      height: size is List ? (size[1] as num).toInt() : 1920,
      renderScale: ((j['renderScale'] as num?) ?? 1).toInt().clamp(1, 4),
      locker: j['locker'] as String?,
      audio: j['audio'] == true,
    );
    return r;
  }
}

/// The recipes at [path]: the file, or every .json recipe in the folder.
List<String> recipeFiles(String path) {
  if (FileSystemEntity.isDirectorySync(path)) {
    return [
      for (final f in Directory(path).listSync().whereType<File>())
        if (f.path.toLowerCase().endsWith('.json') &&
            !f.path.toLowerCase().endsWith('.songmap.json'))
          f.path,
    ]..sort();
  }
  return [path];
}
