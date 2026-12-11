/// The controller screen, made for the TV: tabs along the top (LB / RB),
/// rows on the left (up / down to move, left / right to change, A to
/// choose, X to take away), the live vertical preview on the right (Y
/// plays it), Start for the menu, B to go back.
library;

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pad_input/pad_input.dart';
import 'package:path/path.dart' as p;

import '../recipe.dart';
import '../render.dart';
import '../scene.dart';
import 'library.dart';
import 'preview.dart';
import 'theme.dart';

/// One line on a tab.
class RowSpec {
  const RowSpec(
    this.label,
    this.value, {
    this.sub,
    this.step,
    this.a,
    this.x,
    this.thumb,
    this.icon,
  });
  final String label, value;
  final String? sub, thumb;
  final IconData? icon;

  /// Left / right (-1, 1). Null: the value doesn't step.
  final void Function(int)? step;

  /// A (null: A steps forward, when it steps).
  final VoidCallback? a;

  /// X: take it away / back to automatic.
  final VoidCallback? x;
}

class PickItem {
  const PickItem(this.label, {this.sub, this.thumb, this.icon});
  final String label;
  final String? sub, thumb;
  final IconData? icon;
}

class _Picker {
  _Picker(this.title, this.items, this.onPick, {this.columns = 4, this.at = 0});
  final String title;
  final List<PickItem> items;
  final void Function(int) onPick;
  final int columns;
  int at;
}

class _Keys {
  _Keys(this.title, this.text, this.onDone);
  final String title;
  String text;
  final void Function(String) onDone;
  int row = 0, col = 0;
}

enum StudioTab {
  song('SONG', Icons.music_note),
  cast('CAST', Icons.groups),
  dances('DANCES', Icons.nightlife),
  stage('STAGE', Icons.theaters),
  camera('CAMERA', Icons.videocam),
  text('TEXT', Icons.title),
  make('MAKE', Icons.movie);

  const StudioTab(this.label, this.icon);
  final String label;
  final IconData icon;
}

class ClipStudioHome extends StatefulWidget {
  const ClipStudioHome({
    super.key,
    this.library,
    this.recipe,
    this.preview,
    this.onQuit,
    this.onFullscreen,
  });

  final Library? library;

  /// A recipe to start with (null: the last one, or a new one).
  final Map<String, Object?>? recipe;
  final Preview? preview;
  final VoidCallback? onQuit, onFullscreen;

  @override
  State<ClipStudioHome> createState() => ClipStudioHomeState();
}

/// The screen's state (public so tools can open each part of it).
class ClipStudioHomeState extends State<ClipStudioHome> {
  late final Library lib = widget.library ?? Library();
  late final Preview preview = widget.preview ?? Preview();
  late Map<String, Object?> r = _clean(widget.recipe ?? _lastOrNew());

  StudioTab tab = StudioTab.song;
  final _rowAt = <StudioTab, int>{};
  _Picker? _picker;
  _Keys? _keys;
  bool _menu = false;
  int _menuAt = 0;
  double? _rendering;
  bool _cancel = false;
  String? _toast;
  Timer? _toastTimer;
  final _rows = ScrollController(), _grid = ScrollController();

  late List<String> _songs = lib.songs();
  late List<PersonChoice> _people = lib.people();

  @override
  void initState() {
    super.initState();
    preview.addListener(_changed);
    preview.update(r);
    HardwareKeyboard.instance.addHandler(_key);
  }

  @override
  void dispose() {
    HardwareKeyboard.instance.removeHandler(_key);
    preview.removeListener(_changed);
    if (widget.preview == null) preview.dispose();
    _toastTimer?.cancel();
    super.dispose();
  }

  void _changed() => setState(() {});

  // ---- The recipe. ----

  Map<String, Object?> _newRecipe() {
    final songs = lib.songs();
    final people = lib.people();
    final star =
        people.where((x) => x.name.toLowerCase() == 'lucy').firstOrNull ??
        people.first;
    return {
      'name': 'clip',
      // No song unless the music folder has one: just a tempo.
      'song': {
        if (songs.isNotEmpty) 'file': songs.first,
        'start': 0,
        'length': 15,
        if (songs.isEmpty) 'bpm': 120,
      },
      'cast': [star.entry],
      'dances': 'auto',
      'sync': false,
      'set': 'studio',
      'camera': {'style': 'tiktok'},
      'look': 'ps1',
      // The owner's rule: no sound and no words unless asked for.
      'audio': false,
    };
  }

  Map<String, Object?> _lastOrNew() {
    try {
      final f = File(p.join(recipesDir, '_last.json'));
      if (f.existsSync()) {
        final j = jsonDecode(f.readAsStringSync());
        if (j is Map) return j.cast<String, Object?>();
      }
    } catch (_) {}
    return _newRecipe();
  }

  /// A recipe in the form the screen edits: the song as an object, the
  /// camera as an object, paths made whole.
  Map<String, Object?> _clean(Map<String, Object?> j, [String? from]) {
    final m = (jsonDecode(jsonEncode(j)) as Map).cast<String, Object?>();
    String whole(String f) => from == null || p.isAbsolute(f)
        ? f
        : p.normalize(p.join(p.dirname(from), f));
    final song = m['song'];
    String? songFile(Object? f) =>
        f is String && f.isNotEmpty ? whole(f) : null;
    m['song'] = song is Map
        ? ({...song}
            ..remove('file')
            ..addAll({'file': ?songFile(song['file'])}))
        : {'file': ?songFile(song), 'start': 0, 'length': 15};
    final cast = m['cast'];
    m['cast'] = [
      for (final c in cast is List ? cast : const [])
        if (c is String)
          {'preset': c}
        else if (c is Map)
          {
            ...c,
            if (c['design'] != null) 'design': whole('${c['design']}'),
            if (c['glb'] != null &&
                '${c['glb']}'.toLowerCase().endsWith('.glb'))
              'glb': whole('${c['glb']}'),
          },
    ];
    final cam = m['camera'];
    if (cam is! Map) m['camera'] = {'style': cam is String ? cam : 'tiktok'};
    m['name'] ??= from == null ? 'clip' : p.basenameWithoutExtension(from);
    return m;
  }

  Map<String, Object?> get song => (r['song'] as Map).cast<String, Object?>();
  List<Object?> get cast => r['cast'] as List<Object?>;
  Map<String, Object?> get camera =>
      (r['camera'] as Map).cast<String, Object?>();

  void edit(void Function() change) {
    setState(change);
    preview.update(r);
    _autosave();
  }

  void _autosave() {
    try {
      Directory(recipesDir).createSync(recursive: true);
      File(p.join(recipesDir, '_last.json'))
          .writeAsStringSync(const JsonEncoder.withIndent(' ').convert(r));
    } catch (_) {}
  }

  void toast(String s) {
    _toastTimer?.cancel();
    setState(() => _toast = s);
    _toastTimer = Timer(const Duration(seconds: 4), () {
      if (mounted) setState(() => _toast = null);
    });
  }

  String get clipName => '${r['name'] ?? 'clip'}';

  // ---- Tabs. ----

  static T _cycle<T>(List<T> l, T now, int d) {
    final i = l.indexOf(now);
    return l[((i < 0 ? 0 : i + d) % l.length + l.length) % l.length];
  }

  List<RowSpec> rowsFor(StudioTab t) => switch (t) {
    StudioTab.song => _songRows(),
    StudioTab.cast => _castRows(),
    StudioTab.dances => _danceRows(),
    StudioTab.stage => _stageRows(),
    StudioTab.camera => _cameraRows(),
    StudioTab.text => _textRows(),
    StudioTab.make => _makeRows(),
  };

  List<RowSpec> _songRows() {
    final file = '${song['file'] ?? ''}';
    final bpm = (song['bpm'] as num?)?.toDouble();
    final heard = preview.job?.map.bpm;
    final start = ((song['start'] as num?) ?? 0).toDouble();
    final length = ((song['length'] as num?) ?? 15).toDouble();
    final choices = ['', ..._songs];
    if (file.isEmpty) {
      return [
        RowSpec(
          'Song',
          'No song: just a tempo',
          sub: _songs.isEmpty
              ? 'Songs go in ${p.join(clipsDir, 'music')}'
              : '1/${choices.length}',
          icon: Icons.music_off,
          step: _songs.isEmpty
              ? null
              : (d) => _pickSong(_cycle(choices, file, d)),
          a: openSongPicker,
        ),
        RowSpec(
          'Tempo',
          '${(bpm ?? 120).toStringAsFixed(0)} BPM',
          step: (d) => edit(
            () => song['bpm'] = ((bpm ?? 120).round() + d).clamp(60, 200),
          ),
        ),
        RowSpec(
          'Length',
          '${length.round()} s',
          step: (d) => edit(
            () =>
                song['length'] = _cycle(const [15, 30, 60], length.round(), d),
          ),
        ),
      ];
    }
    return [
      RowSpec(
        'Song',
        p.basenameWithoutExtension(file),
        sub: '${_songs.indexOf(file) + 1}/${choices.length}',
        icon: Icons.music_note,
        step: (d) => _pickSong(_cycle(choices, file, d)),
        a: openSongPicker,
      ),
      RowSpec(
        'Start',
        '${start.toStringAsFixed(1)} s',
        step: (d) =>
            edit(() => song['start'] = (start + d * 0.5).clamp(0.0, 600.0)),
      ),
      RowSpec(
        'Length',
        '${length.round()} s',
        step: (d) => edit(
          () => song['length'] = _cycle(const [15, 30, 60], length.round(), d),
        ),
      ),
      RowSpec(
        'Tempo',
        bpm == null
            ? 'Auto${heard == null ? '' : ' (${heard.toStringAsFixed(0)} BPM)'}'
            : '${bpm.toStringAsFixed(0)} BPM',
        step: (d) => edit(
          () =>
              song['bpm'] = ((bpm ?? heard ?? 120).round() + d).clamp(60, 200),
        ),
        x: () => edit(() => song.remove('bpm')),
      ),
      RowSpec(
        'Sound in the clip',
        r['audio'] == true ? 'On' : 'Off',
        step: (_) => edit(() => r['audio'] = r['audio'] != true),
      ),
    ];
  }

  PersonChoice? _choiceFor(Object? e) => e is Map
      ? _people.where((c) => c.same(e.cast<String, Object?>())).firstOrNull
      : null;

  List<RowSpec> _castRows() => [
    for (final (i, e) in cast.indexed)
      () {
        final c = _choiceFor(e);
        return RowSpec(
          i == 0 ? 'Star' : 'Guest $i',
          personName(e),
          sub: c?.what,
          thumb: c?.thumb,
          icon: Icons.person,
          step: (d) => edit(() {
            final now = c ?? _people.first;
            cast[i] = Map.of(_cycle(_people, now, d).entry);
          }),
          a: () => openPeoplePicker(i),
          x: cast.length > 1 ? () => edit(() => cast.removeAt(i)) : null,
        );
      }(),
    if (cast.length < 4)
      RowSpec(
        'Add someone',
        '+',
        icon: Icons.person_add,
        a: () => openPeoplePicker(cast.length),
      ),
  ];

  static const _modes = ['auto', 'grooves', 'hiphop', 'list'];
  static const _modeNames = {
    'auto': 'Auto (fits the beat)',
    'grooves': 'Grooves',
    'hiphop': 'Hip hop steps',
    'list': 'My list',
  };

  String get danceMode =>
      r['dances'] is List ? 'list' : '${r['dances'] ?? 'auto'}';

  List<RowSpec> _danceRows() {
    final mode = danceMode;
    final list = r['dances'] is List
        ? (r['dances'] as List).cast<Object?>()
        : null;
    return [
      RowSpec(
        'Dances',
        _modeNames[mode] ?? mode,
        step: (d) => edit(() {
          final next = _cycle(_modes, mode, d);
          r['dances'] = next == 'list' ? ['twoStep', 'runningMan'] : next;
        }),
      ),
      RowSpec(
        'Everyone together',
        r['sync'] == true ? 'On' : 'Off',
        step: (_) => edit(() => r['sync'] = r['sync'] != true),
      ),
      if (list != null) ...[
        for (final (i, id) in list.indexed)
          RowSpec(
            'Dance ${i + 1}',
            moveName('$id'),
            sub: '$id',
            icon: Icons.directions_run,
            step: (d) => edit(() => list[i] = _cycle(danceChoices, '$id', d)),
            a: () => openDancePicker(i),
            x: list.length > 1 ? () => edit(() => list.removeAt(i)) : null,
          ),
        if (list.length < 16)
          RowSpec(
            'Add a dance',
            '+',
            icon: Icons.add,
            a: () => openDancePicker(list.length),
          ),
      ],
    ];
  }

  List<RowSpec> _stageRows() {
    final set = '${r['set'] ?? 'studio'}';
    final film = '${r['film'] ?? ''}';
    final seed = ((r['seed'] as num?) ?? 1).toInt();
    return [
      RowSpec(
        'Set',
        setChoices[set] ?? set,
        icon: Icons.theaters,
        step: (d) =>
            edit(() => r['set'] = _cycle(setChoices.keys.toList(), set, d)),
        a: openSetPicker,
      ),
      RowSpec(
        'Look',
        r['look'] == 'clean' ? 'Clean' : 'PS1',
        step: (_) =>
            edit(() => r['look'] = r['look'] == 'clean' ? 'ps1' : 'clean'),
      ),
      RowSpec(
        'Film look',
        film.isEmpty ? 'None' : film,
        step: (d) => edit(() {
          final f = _cycle(filmChoices, film, d);
          if (f.isEmpty) {
            r.remove('film');
          } else {
            r['film'] = f;
          }
        }),
      ),
      RowSpec(
        'Shuffle',
        '#$seed',
        sub: 'Other dances and shots',
        step: (d) => edit(() => r['seed'] = (seed + d).clamp(1, 999)),
      ),
    ];
  }

  List<RowSpec> _cameraRows() {
    final style = CameraStyle.fromJson(camera);
    final name = '${camera['style'] ?? 'tiktok'}';
    String pct(double v) => '${(v * 100).round()} %';
    return [
      RowSpec(
        'Camera',
        switch (name) {
          'hype' => 'Hype',
          'calm' => 'Calm',
          'still' => 'Still',
          _ => 'TikTok',
        },
        step: (d) => edit(() {
          final next = _cycle(CameraStyle.presets.keys.toList(), name, d);
          r['camera'] = {'style': next};
        }),
      ),
      RowSpec(
        'Cut every',
        '${style.cutBeats} beat${style.cutBeats == 1 ? '' : 's'}',
        step: (d) => edit(
          () => camera['cutBeats'] = _cycle(
            const [1, 2, 4, 8],
            style.cutBeats,
            d,
          ),
        ),
      ),
      RowSpec(
        'Zoom punch',
        pct(style.punch),
        step: (d) => edit(
          () => camera['punch'] =
              ((style.punch * 10).round() + d).clamp(0, 10) / 10,
        ),
      ),
      RowSpec(
        'Hand-held sway',
        pct(style.sway),
        step: (d) => edit(
          () => camera['sway'] =
              ((style.sway * 10).round() + d).clamp(0, 10) / 10,
        ),
      ),
    ];
  }

  Map<String, Object?>? get caption => r['caption'] is Map
      ? (r['caption'] as Map).cast<String, Object?>()
      : null;

  List<RowSpec> _textRows() {
    final c = caption;
    final at = '${c?['at'] ?? 'top'}';
    final size = ((c?['size'] as num?) ?? 64).toInt();
    return [
      RowSpec(
        'Caption',
        c == null ? 'Off' : '"${c['text']}"',
        icon: Icons.title,
        a: () => openKeyboard(
          'Caption',
          '${c?['text'] ?? ''}',
          (t) => edit(() {
            if (t.trim().isEmpty) {
              r.remove('caption');
            } else {
              r['caption'] = {...?caption, 'text': t};
            }
          }),
        ),
        x: c == null ? null : () => edit(() => r.remove('caption')),
      ),
      if (c != null) ...[
        RowSpec(
          'Position',
          '${at[0].toUpperCase()}${at.substring(1)}',
          step: (d) => edit(
            () => c['at'] = _cycle(const ['top', 'middle', 'bottom'], at, d),
          ),
        ),
        RowSpec(
          'Size',
          '$size',
          step: (d) => edit(() => c['size'] = (size + d * 8).clamp(40, 128)),
        ),
      ],
    ];
  }

  List<RowSpec> _makeRows() => [
    RowSpec(
      preview.playing ? 'Stop the preview' : 'Play the preview',
      preview.playing ? 'Playing' : '',
      icon: preview.playing ? Icons.stop : Icons.play_arrow,
      a: togglePlay,
    ),
    RowSpec(
      'Preview music',
      preview.sound ? 'On' : 'Off',
      step: (_) => unawaited(preview.setSound(!preview.sound)),
    ),
    RowSpec(
      'Clip name',
      clipName,
      icon: Icons.edit,
      a: () => openKeyboard(
        'Clip name',
        clipName,
        (t) => edit(() => r['name'] = _fileName(t)),
      ),
    ),
    RowSpec(
      'Render the MP4',
      '$clipName.mp4',
      sub: clipsDir,
      icon: Icons.movie_creation,
      a: () => unawaited(renderClip()),
    ),
    RowSpec('Save the recipe', '', icon: Icons.save, a: saveRecipe),
    RowSpec('Load a recipe', '', icon: Icons.folder_open, a: openRecipePicker),
    RowSpec('New recipe', '', icon: Icons.note_add, a: newRecipe),
    RowSpec(
      'Render a scene',
      'skit',
      sub: skitsDir,
      icon: Icons.theater_comedy,
      a: openScenePicker,
    ),
  ];

  static String _fileName(String t) {
    final s = t.trim().replaceAll(RegExp(r'[<>:"/\\|?*]'), '');
    return s.isEmpty ? 'clip' : s;
  }

  // ---- Pickers, keyboard, menu. ----

  void _openPicker(_Picker pk) {
    setState(() => _picker = pk);
    WidgetsBinding.instance.addPostFrameCallback((_) => _showPick());
  }

  /// A song file, or '' for no song (just a tempo).
  void _pickSong(String f) => edit(() {
    if (f.isEmpty) {
      song.remove('file');
      song['bpm'] ??= 120;
    } else {
      song['file'] = f;
    }
  });

  void openSongPicker() {
    _songs = lib.songs();
    final file = '${song['file'] ?? ''}';
    _openPicker(
      _Picker(
        'Pick a song',
        [
          const PickItem(
            'No song: just a tempo',
            sub: 'BPM only',
            icon: Icons.music_off,
          ),
          for (final s in _songs)
            PickItem(
              p.basenameWithoutExtension(s),
              sub: p.extension(s).substring(1).toUpperCase(),
              icon: Icons.music_note,
            ),
        ],
        (i) => _pickSong(i == 0 ? '' : _songs[i - 1]),
        columns: 3,
        at: _songs.indexOf(file) + 1,
      ),
    );
  }

  void openPeoplePicker(int slot) {
    _people = lib.people();
    final now = slot < cast.length ? _choiceFor(cast[slot]) : null;
    _openPicker(
      _Picker(
        slot == 0 ? 'Pick the star' : 'Pick a guest',
        [
          for (final c in _people)
            PickItem(c.name, sub: c.what, thumb: c.thumb, icon: Icons.person),
        ],
        (i) => edit(() {
          final e = Map.of(_people[i].entry);
          if (slot < cast.length) {
            cast[slot] = e;
          } else {
            cast.add(e);
          }
        }),
        at: now == null ? 0 : _people.indexOf(now),
      ),
    );
  }

  void openDancePicker(int slot) {
    final list = (r['dances'] as List).cast<Object?>();
    final ids = danceChoices;
    _openPicker(
      _Picker(
        'Pick a dance',
        [
          for (final id in ids)
            PickItem(moveName(id), sub: id, icon: Icons.directions_run),
        ],
        (i) => edit(() {
          if (slot < list.length) {
            list[slot] = ids[i];
          } else {
            list.add(ids[i]);
          }
        }),
        columns: 5,
        at: slot < list.length ? ids.indexOf('${list[slot]}') : 0,
      ),
    );
  }

  void openSetPicker() {
    final ids = setChoices.keys.toList();
    _openPicker(
      _Picker(
        'Pick a set',
        [for (final id in ids) PickItem(setChoices[id]!, icon: Icons.theaters)],
        (i) => edit(() => r['set'] = ids[i]),
        columns: 3,
        at: ids.indexOf('${r['set']}').clamp(0, ids.length),
      ),
    );
  }

  void openRecipePicker() {
    final files = lib.recipes();
    if (files.isEmpty) {
      toast('No saved recipes yet');
      return;
    }
    _openPicker(
      _Picker(
        'Load a recipe',
        [
          for (final f in files)
            PickItem(
              p.basenameWithoutExtension(f),
              sub: p.basename(p.dirname(f)),
              icon: Icons.description,
            ),
        ],
        (i) => loadRecipe(files[i]),
        columns: 3,
      ),
    );
  }

  /// Picks a saved scene recipe (a skit) and renders it.
  void openScenePicker() {
    final files = lib.scenes();
    if (files.isEmpty) {
      toast('No scenes in $skitsDir yet');
      return;
    }
    _openPicker(
      _Picker(
        'Render a scene',
        [
          for (final f in files)
            PickItem(
              p.basenameWithoutExtension(f),
              sub: p.basename(p.dirname(f)),
              icon: Icons.theater_comedy,
            ),
        ],
        (i) => unawaited(renderScene(files[i])),
        columns: 3,
      ),
    );
  }

  void openKeyboard(String title, String text, void Function(String) done) =>
      setState(() => _keys = _Keys(title, text, done));

  void openMenu() => setState(() {
    _menu = true;
    _menuAt = 0;
  });

  // ---- Doing things. ----

  void togglePlay() {
    if (preview.playing) {
      unawaited(preview.stop());
    } else {
      unawaited(preview.play());
    }
  }

  void newRecipe() {
    edit(() => r = _clean(_newRecipe()));
    toast('A new recipe');
  }

  void saveRecipe() {
    try {
      Directory(recipesDir).createSync(recursive: true);
      final f = p.join(recipesDir, '$clipName.json');
      File(f).writeAsStringSync(
        const JsonEncoder.withIndent(' ').convert(_forFile()),
      );
      toast('Saved $f');
    } catch (e) {
      toast('Could not save: $e');
    }
  }

  /// The recipe as a file: the same JSON the render tool reads.
  Map<String, Object?> _forFile() =>
      {...r, 'out': p.join(clipsDir, '$clipName.mp4')}..remove('name');

  void loadRecipe(String file) {
    try {
      final j = jsonDecode(File(file).readAsStringSync());
      if (j is! Map) throw const FormatException('Not a recipe');
      Recipe.fromJson(j, file);
      edit(() => r = _clean(j.cast<String, Object?>(), file));
      toast('Loaded ${p.basename(file)}');
    } catch (e) {
      toast('Could not load ${p.basename(file)}: $e');
    }
  }

  Future<void> renderClip() async {
    if (_rendering != null) return;
    await preview.stop();
    setState(() {
      _rendering = 0;
      _cancel = false;
    });
    try {
      final file = p.join(recipesDir, '$clipName.json');
      final recipe = Recipe.fromJson(_forFile(), file);
      final job = await ClipJob.prepare(recipe, factory: preview.factory);
      final out = await job.render(
        progress: (v) {
          if (mounted) setState(() => _rendering = v);
        },
        cancelled: () => _cancel,
      );
      job.dispose();
      toast(out == null ? 'Stopped' : 'Saved ${out.path}');
    } catch (e) {
      toast('Could not render: $e');
    }
    if (mounted) setState(() => _rendering = null);
  }

  /// Renders the scene recipe at [file] to its MP4 (next to it, unless
  /// it says otherwise).
  Future<void> renderScene(String file) async {
    if (_rendering != null) return;
    await preview.stop();
    setState(() {
      _rendering = 0;
      _cancel = false;
    });
    try {
      final job = await SceneJob.prepare(
        SceneRecipe.load(file),
        factory: preview.factory,
      );
      final out = await job.render(
        progress: (v) {
          if (mounted) setState(() => _rendering = v);
        },
        cancelled: () => _cancel,
      );
      job.dispose();
      toast(out == null ? 'Stopped' : 'Saved ${out.path}');
    } catch (e) {
      toast('Could not render ${p.basename(file)}: $e');
    }
    if (mounted) setState(() => _rendering = null);
  }

  // ---- Buttons. ----

  bool _key(KeyEvent e) {
    if (e is! KeyDownEvent && e is! KeyRepeatEvent) return false;
    final k = e.logicalKey;
    if (k == LogicalKeyboardKey.f11 && e is KeyDownEvent) {
      widget.onFullscreen?.call();
      return true;
    }
    final b = switch (k) {
      LogicalKeyboardKey.enter => PadButton.south,
      LogicalKeyboardKey.escape => PadButton.east,
      LogicalKeyboardKey.keyQ => PadButton.l1,
      LogicalKeyboardKey.keyE => PadButton.r1,
      LogicalKeyboardKey.keyX => PadButton.west,
      LogicalKeyboardKey.keyY => PadButton.north,
      LogicalKeyboardKey.keyM => PadButton.start,
      _ => null,
    };
    if (b == null) return false;
    press(b);
    return true;
  }

  /// One controller button.
  void press(PadButton b) {
    if (_rendering != null) {
      if (b == PadButton.east) setState(() => _cancel = true);
      return;
    }
    if (_keys != null) return _keyPress(b);
    if (_picker != null) return _pickPress(b);
    if (_menu) return _menuPress(b);
    final rows = rowsFor(tab);
    var at = (_rowAt[tab] ?? 0).clamp(0, rows.length - 1);
    final row = rows[at];
    switch (b) {
      case PadButton.l1 || PadButton.r1:
        final i = StudioTab.values.indexOf(tab) + (b == PadButton.l1 ? -1 : 1);
        setState(() => tab = StudioTab.values[i % StudioTab.values.length]);
        _rows.jumpTo(0);
        WidgetsBinding.instance.addPostFrameCallback((_) => _showRow());
      case PadButton.up || PadButton.down:
        at = (at + (b == PadButton.up ? -1 : 1)) % rows.length;
        setState(() => _rowAt[tab] = at);
        _showRow();
      case PadButton.left:
        row.step?.call(-1);
      case PadButton.right:
        row.step?.call(1);
      case PadButton.south:
        if (row.a != null) {
          row.a!();
        } else {
          row.step?.call(1);
        }
      case PadButton.west:
        row.x?.call();
      case PadButton.north:
        togglePlay();
      case PadButton.start:
        openMenu();
      default:
    }
  }

  static const rowHeight = 104.0;

  void _showRow() {
    if (!_rows.hasClients) return;
    final at = (_rowAt[tab] ?? 0) * rowHeight;
    final view = _rows.position.viewportDimension;
    var off = _rows.offset;
    if (at < off) off = at;
    if (at + rowHeight > off + view) off = at + rowHeight - view;
    _rows.jumpTo(off.clamp(0, _rows.position.maxScrollExtent));
  }

  static const _tileH = 230.0, _textTileH = 120.0;

  void _showPick() {
    final pk = _picker;
    if (pk == null || !_grid.hasClients) return;
    final h = pk.items.any((x) => x.thumb != null) ? _tileH : _textTileH;
    final at = (pk.at ~/ pk.columns) * (h + 14);
    final view = _grid.position.viewportDimension;
    var off = _grid.offset;
    if (at < off) off = at;
    if (at + h > off + view) off = at + h - view;
    _grid.jumpTo(off.clamp(0, _grid.position.maxScrollExtent));
  }

  void _pickPress(PadButton b) {
    final pk = _picker!;
    final n = pk.items.length;
    switch (b) {
      case PadButton.left:
        pk.at = (pk.at - 1).clamp(0, n - 1);
      case PadButton.right:
        pk.at = (pk.at + 1).clamp(0, n - 1);
      case PadButton.up:
        pk.at = (pk.at - pk.columns).clamp(0, n - 1);
      case PadButton.down:
        pk.at = (pk.at + pk.columns).clamp(0, n - 1);
      case PadButton.south:
        setState(() => _picker = null);
        if (n > 0) pk.onPick(pk.at);
        return;
      case PadButton.east:
        setState(() => _picker = null);
        return;
      default:
        return;
    }
    setState(() {});
    _showPick();
  }

  static const keyRows = [
    ['A', 'B', 'C', 'D', 'E', 'F', 'G', 'H', 'I', 'J'],
    ['K', 'L', 'M', 'N', 'O', 'P', 'Q', 'R', 'S', 'T'],
    ['U', 'V', 'W', 'X', 'Y', 'Z', '.', ',', '!', '?'],
    ['1', '2', '3', '4', '5', '6', '7', '8', '9', '0'],
    ['abc', '-', "'", '#', '&', '@', 'Space', 'Delete', 'Done'],
  ];
  bool _lower = false;

  void _keyPress(PadButton b) {
    final k = _keys!;
    String key(int row, int col) => keyRows[row][col];
    switch (b) {
      case PadButton.up || PadButton.down:
        k.row = (k.row + (b == PadButton.up ? -1 : 1)) % keyRows.length;
        k.col = k.col.clamp(0, keyRows[k.row].length - 1);
      case PadButton.left || PadButton.right:
        final n = keyRows[k.row].length;
        k.col = (k.col + (b == PadButton.left ? -1 : 1)) % n;
      case PadButton.south:
        final s = key(k.row, k.col);
        switch (s) {
          case 'abc':
            _lower = !_lower;
          case 'Space':
            k.text += ' ';
          case 'Delete':
            if (k.text.isNotEmpty) {
              k.text = k.text.substring(0, k.text.length - 1);
            }
          case 'Done':
            setState(() => _keys = null);
            k.onDone(k.text);
            return;
          default:
            if (k.text.length < 60) k.text += _lower ? s.toLowerCase() : s;
        }
      case PadButton.west:
        if (k.text.isNotEmpty) k.text = k.text.substring(0, k.text.length - 1);
      case PadButton.north:
        k.text += ' ';
      case PadButton.start:
        setState(() => _keys = null);
        k.onDone(k.text);
        return;
      case PadButton.east:
        setState(() => _keys = null);
        return;
      default:
        return;
    }
    setState(() {});
  }

  List<(String, VoidCallback)> get menuItems => [
    ('Back to the clip', () {}),
    (preview.playing ? 'Stop the preview' : 'Play the preview', togglePlay),
    ('Render the MP4', () => unawaited(renderClip())),
    ('Save the recipe', saveRecipe),
    ('Load a recipe', openRecipePicker),
    ('New recipe', newRecipe),
    ('Render a scene', openScenePicker),
    if (widget.onFullscreen != null) ('Full screen', widget.onFullscreen!),
    if (widget.onQuit != null) ('Quit', widget.onQuit!),
  ];

  void _menuPress(PadButton b) {
    final items = menuItems;
    switch (b) {
      case PadButton.up || PadButton.down:
        setState(
          () =>
              _menuAt = (_menuAt + (b == PadButton.up ? -1 : 1)) % items.length,
        );
      case PadButton.south:
        setState(() => _menu = false);
        items[_menuAt].$2();
      case PadButton.east || PadButton.start:
        setState(() => _menu = false);
      default:
    }
  }

  // ---- Drawing. ----

  @override
  Widget build(BuildContext context) => PadListener(
    onButton: press,
    child: Scaffold(
      backgroundColor: Cs.ink,
      body: FittedBox(
        child: SizedBox(
          width: 1920,
          height: 1080,
          child: Stack(
            children: [
              Positioned.fill(child: _page()),
              if (_picker != null) Positioned.fill(child: _pickerView()),
              if (_keys != null) Positioned.fill(child: _keysView()),
              if (_menu) Positioned.fill(child: _menuView()),
              if (_rendering != null) Positioned.fill(child: _renderView()),
              if (_toast != null)
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 30,
                  child: Center(
                    child: BevelPanel(
                      color: Cs.panelHi,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 34,
                        vertical: 18,
                      ),
                      child: Text(_toast!, style: Cs.head(28)),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    ),
  );

  Widget _page() => Column(
    children: [
      const SizedBox(height: 34),
      _tabStrip(),
      const SizedBox(height: 12),
      Container(height: 2, color: Cs.line),
      const SizedBox(height: 20),
      Expanded(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(70, 0, 70, 50),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(child: _rowsPanel()),
              const SizedBox(width: 40),
              _previewPanel(),
            ],
          ),
        ),
      ),
    ],
  );

  Widget _tabStrip() => Row(
    mainAxisAlignment: MainAxisAlignment.center,
    children: [
      Padding(
        padding: const EdgeInsets.only(right: 40),
        child: Text('CLIP STUDIO', style: Cs.title(44, color: Cs.amber)),
      ),
      const ButtonBadge('LB'),
      const SizedBox(width: 16),
      for (final t in StudioTab.values)
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6),
          child: SizedBox(
            width: 150,
            height: 112,
            child: BevelPanel(
              color: t == tab ? Cs.orange : Cs.panel,
              glow: t == tab ? Cs.orange : null,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(t.icon, size: 40, color: t == tab ? Cs.ink : Cs.text),
                  const SizedBox(height: 6),
                  Text(
                    t.label,
                    style: Cs.head(24, color: t == tab ? Cs.ink : Cs.text),
                  ),
                ],
              ),
            ),
          ),
        ),
      const SizedBox(width: 16),
      const ButtonBadge('RB'),
    ],
  );

  Widget _rowsPanel() {
    final rows = rowsFor(tab);
    final at = (_rowAt[tab] ?? 0).clamp(0, rows.length - 1);
    return BevelPanel(
      padding: const EdgeInsets.fromLTRB(26, 22, 26, 22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(width: 12, height: 12, color: Cs.orange),
              const SizedBox(width: 12),
              Text(tab.label, style: Cs.head(30, color: Cs.amber)),
              const SizedBox(width: 16),
              Expanded(child: Container(height: 2, color: Cs.line)),
            ],
          ),
          const SizedBox(height: 18),
          Expanded(
            child: ListView.builder(
              controller: _rows,
              itemExtent: rowHeight,
              itemCount: rows.length,
              itemBuilder: (_, i) => Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: _row(rows[i], i == at),
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// A solid triangle pointing left or right (as the Creator's rows).
  Widget _arrow(IconData icon, bool on) => SizedBox(
    width: 44,
    height: 44,
    child: CustomPaint(
      painter: _Triangle(
        icon == Icons.arrow_left,
        on ? Cs.amber : Cs.dim.withValues(alpha: 0.85),
      ),
    ),
  );

  Widget _row(RowSpec s, bool on) {
    final value = Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text(
          s.value,
          style: Cs.head(32),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        if (s.sub != null)
          Text(
            s.sub!,
            style: Cs.label(20, color: on ? Cs.cyan : Cs.dim),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
      ],
    );
    return Container(
      decoration: BoxDecoration(
        color: on ? Cs.focus : Cs.night,
        border: Border.all(color: on ? Cs.cyan : Cs.line, width: on ? 3.5 : 2),
      ),
      child: Row(
        children: [
          Container(width: 8, color: on ? Cs.cyan : Colors.transparent),
          const SizedBox(width: 18),
          if (s.thumb != null)
            Padding(
              padding: const EdgeInsets.only(right: 16),
              child: Image.file(
                File(s.thumb!),
                width: 76,
                height: 76,
                fit: BoxFit.cover,
                filterQuality: FilterQuality.medium,
              ),
            )
          else if (s.icon != null)
            Padding(
              padding: const EdgeInsets.only(right: 16),
              child: Icon(s.icon, size: 40, color: on ? Cs.amber : Cs.dim),
            ),
          SizedBox(
            width: 300,
            child: Text(
              s.label,
              style: Cs.label(30, color: on ? Cs.amber : Cs.dim),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          if (s.step != null) _arrow(Icons.arrow_left, on),
          Expanded(child: value),
          if (s.step != null) _arrow(Icons.arrow_right, on),
          const SizedBox(width: 14),
        ],
      ),
    );
  }

  Widget _previewPanel() {
    final img = preview.image;
    final job = preview.job;
    final info = job == null
        ? ''
        : '${job.map.bpm.toStringAsFixed(0)} BPM · '
              '${job.movie.shots.length} shots · '
              '${job.seconds.toStringAsFixed(0)} s';
    return SizedBox(
      width: 620,
      child: BevelPanel(
        padding: const EdgeInsets.all(14),
        child: StripeBackdrop(
          child: Stack(
            children: [
              Center(
                child: AspectRatio(
                  aspectRatio: 9 / 16,
                  child: Container(
                    decoration: BoxDecoration(
                      color: Cs.ink,
                      border: Border.all(color: Cs.bevelHi, width: 3),
                    ),
                    child: img == null
                        ? null
                        : RawImage(
                            image: img,
                            fit: BoxFit.fill,
                            filterQuality: FilterQuality.none,
                          ),
                  ),
                ),
              ),
              if (preview.status != null)
                Center(
                  child: Padding(
                    padding: const EdgeInsets.all(40),
                    child: BevelPanel(
                      color: preview.failed
                          ? const Color(0xFF5A1A3A)
                          : Cs.panelHi,
                      padding: const EdgeInsets.all(20),
                      child: Text(
                        preview.status!,
                        style: Cs.head(24),
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ),
                ),
              Positioned(
                left: 10,
                bottom: 10,
                child: BevelPanel(
                  color: Cs.panel,
                  padding: const EdgeInsets.fromLTRB(20, 12, 24, 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        clipName.toUpperCase(),
                        style: Cs.title(34, color: Cs.amber),
                      ),
                      Text(
                        preview.playing ? '▶ $info' : info,
                        style: Cs.label(22, color: Cs.dim),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _dim(Widget child) => ColoredBox(
    color: Cs.ink.withValues(alpha: 0.78),
    child: Center(child: child),
  );

  Widget _pickerView() {
    final pk = _picker!;
    final thumbs = pk.items.any((x) => x.thumb != null);
    final h = thumbs ? _tileH : _textTileH;
    return _dim(
      SizedBox(
        width: 1600,
        height: 900,
        child: BevelPanel(
          padding: const EdgeInsets.all(30),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(pk.title.toUpperCase(), style: Cs.head(34, color: Cs.amber)),
              const SizedBox(height: 20),
              Expanded(
                child: pk.items.isEmpty
                    ? Center(
                        child: Text('Nothing here yet', style: Cs.head(30)),
                      )
                    : GridView.builder(
                        controller: _grid,
                        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: pk.columns,
                          mainAxisExtent: h,
                          mainAxisSpacing: 14,
                          crossAxisSpacing: 14,
                        ),
                        itemCount: pk.items.length,
                        itemBuilder: (_, i) =>
                            _tile(pk.items[i], i == pk.at, thumbs),
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _tile(PickItem it, bool on, bool thumbs) => Container(
    decoration: BoxDecoration(
      color: on ? Cs.focus : Cs.night,
      border: Border.all(color: on ? Cs.cyan : Cs.line, width: on ? 4 : 2),
    ),
    padding: const EdgeInsets.all(10),
    child: Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (thumbs)
          Expanded(
            child: it.thumb != null
                ? Image.file(
                    File(it.thumb!),
                    fit: BoxFit.contain,
                    filterQuality: FilterQuality.medium,
                  )
                : Icon(it.icon ?? Icons.person, size: 90, color: Cs.dim),
          )
        else if (it.icon != null)
          Icon(it.icon, size: 34, color: on ? Cs.amber : Cs.dim),
        Text(
          it.label,
          style: Cs.head(26, color: on ? Cs.amber : Cs.text),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        if (it.sub != null)
          Text(
            it.sub!,
            style: Cs.label(18, color: Cs.dim),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
      ],
    ),
  );

  Widget _keysView() {
    final k = _keys!;
    return _dim(
      SizedBox(
        width: 1400,
        child: BevelPanel(
          padding: const EdgeInsets.all(34),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(k.title.toUpperCase(), style: Cs.head(34, color: Cs.amber)),
              const SizedBox(height: 18),
              Container(
                height: 90,
                alignment: Alignment.centerLeft,
                padding: const EdgeInsets.symmetric(horizontal: 24),
                decoration: BoxDecoration(
                  color: Cs.ink,
                  border: Border.all(color: Cs.cyan, width: 3),
                ),
                child: Text('${k.text}_', style: Cs.head(44)),
              ),
              const SizedBox(height: 24),
              for (final (ri, row) in keyRows.indexed)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Row(
                    children: [
                      for (final (ci, key) in row.indexed)
                        Expanded(
                          flex: key.length > 3 ? 2 : 1,
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 5),
                            child: _keyCap(
                              key == 'abc' ? (_lower ? 'ABC' : 'abc') : key,
                              ri == k.row && ci == k.col,
                              lower: _lower && key.length == 1,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _keyCap(String s, bool on, {bool lower = false}) => Container(
    height: 84,
    alignment: Alignment.center,
    decoration: BoxDecoration(
      color: on ? Cs.orange : Cs.night,
      border: Border.all(color: on ? Cs.amber : Cs.line, width: on ? 4 : 2),
    ),
    child: Text(
      lower ? s.toLowerCase() : s,
      style: Cs.head(34, color: on ? Cs.ink : Cs.text),
    ),
  );

  Widget _menuView() {
    final items = menuItems;
    return _dim(
      SizedBox(
        width: 720,
        child: BevelPanel(
          padding: const EdgeInsets.all(34),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('MENU', style: Cs.title(46, color: Cs.amber)),
              const SizedBox(height: 22),
              for (final (i, it) in items.indexed)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Container(
                    height: 82,
                    alignment: Alignment.centerLeft,
                    padding: const EdgeInsets.symmetric(horizontal: 28),
                    decoration: BoxDecoration(
                      color: i == _menuAt ? Cs.focus : Cs.night,
                      border: Border.all(
                        color: i == _menuAt ? Cs.cyan : Cs.line,
                        width: i == _menuAt ? 3.5 : 2,
                      ),
                    ),
                    child: Text(
                      it.$1,
                      style: Cs.head(
                        32,
                        color: i == _menuAt ? Cs.amber : Cs.text,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _renderView() {
    final v = _rendering ?? 0;
    return _dim(
      SizedBox(
        width: 1100,
        child: BevelPanel(
          padding: const EdgeInsets.all(40),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                _cancel ? 'STOPPING...' : 'RENDERING $clipName.mp4',
                style: Cs.head(36, color: Cs.amber),
              ),
              const SizedBox(height: 26),
              Container(
                height: 40,
                decoration: BoxDecoration(
                  color: Cs.bevelLo,
                  border: Border.all(color: Cs.line, width: 2),
                ),
                alignment: Alignment.centerLeft,
                child: FractionallySizedBox(
                  widthFactor: v.clamp(0.0, 1.0),
                  child: Container(color: Cs.orange),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                '${(v * 100).round()} %',
                style: Cs.label(26, color: Cs.dim),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Triangle extends CustomPainter {
  _Triangle(this.left, this.color);
  final bool left;
  final Color color;

  @override
  void paint(Canvas canvas, Size s) {
    final w = s.width * 0.62, h = s.height * 0.8;
    final x0 = (s.width - w) / 2, y0 = (s.height - h) / 2;
    final path = left
        ? (Path()
            ..moveTo(x0 + w, y0)
            ..lineTo(x0, s.height / 2)
            ..lineTo(x0 + w, y0 + h)
            ..close())
        : (Path()
            ..moveTo(x0, y0)
            ..lineTo(x0 + w, s.height / 2)
            ..lineTo(x0, y0 + h)
            ..close());
    canvas.drawPath(path, Paint()..color = color);
  }

  @override
  bool shouldRepaint(_Triangle old) => old.color != color || old.left != left;
}
