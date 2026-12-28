// The tunes: which there are, and the one that is open with its place, its
// speed, its parts and the ways to save it.
import 'dart:async';

import 'package:app_shell/app_shell.dart';
import 'package:material_ui/material_ui.dart';

import '../tunes.dart';
import 'look.dart';
import 'sound_menu.dart' show NameDialog, WavResult;

Future<void> showTunes(BuildContext context) =>
    Navigator.of(context)
        .push(MaterialPageRoute<void>(builder: (_) => const TunesPage()));

String _time(double s) =>
    '${s ~/ 60}:${(s.floor() % 60).toString().padLeft(2, '0')}';

class TunesPage extends StatefulWidget {
  const TunesPage({super.key, this.controller});

  /// Tests pass one with a silent speaker.
  final TuneController? controller;

  @override
  State<TunesPage> createState() => _TunesPageState();
}

class _TunesPageState extends State<TunesPage> {
  static final _theme = Look.theme();

  late final TuneController _t = widget.controller ?? TuneController();

  /// The ready tune that is open, if it is one.
  String? _id;

  /// Being saved.
  bool _saving = false;

  /// Where the place's slider is held, before it is let go.
  double? _held;

  /// The speed and levels being dragged.
  double? _speed;
  final _levels = <int, double>{};

  @override
  void dispose() {
    if (widget.controller == null) _t.dispose();
    super.dispose();
  }

  void _note(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> _say(String title, String text) async {
    if (!mounted) return;
    await showDialog<void>(
      context: context,
      builder: (context) => Theme(
        data: _theme,
        child: AlertDialog(
          scrollable: true,
          title: Text(title),
          content: Text(text),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('OK'),
            ),
          ],
        ),
      ),
    );
  }

  Future<bool> _mayLeave() async {
    if (!_t.changed) return true;
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => Theme(
        data: _theme,
        child: AlertDialog(
          scrollable: true,
          title: const Text('Leave this tune?'),
          content: Text(
            '"${_t.tune!.name}" has changes. They are lost unless you save '
            'the tune to the Locker first.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Stay'),
            ),
            FilledButton(
              key: const ValueKey('leave'),
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Leave it'),
            ),
          ],
        ),
      ),
    );
    return ok == true;
  }

  Future<AssetLocker?> _locker() async {
    final locker = Shell.of(context).locker;
    if (!locker.ready && !await locker.connect()) {
      _note('The Asset Locker folder has not been chosen.');
      return null;
    }
    return locker;
  }

  Future<void> _open(Future<void> Function() open, [String? id]) async {
    if (!await _mayLeave()) return;
    try {
      await open();
      if (mounted) setState(() => _id = id);
    } on FormatException catch (e) {
      await _say('That tune could not be opened', '${e.message}.');
    } catch (e) {
      await _say('That tune could not be opened', '$e');
    }
  }

  Future<void> _openSaved() async {
    final locker = await _locker();
    if (locker == null) return;
    final all = await TuneController.saved(locker);
    if (!mounted) return;
    if (all.isEmpty) {
      await _say(
        'No tunes yet',
        'Tunes you save to the Locker from this page are listed here.',
      );
      return;
    }
    final picked = await showDialog<AssetInfo>(
      context: context,
      builder: (context) => Theme(
        data: _theme,
        child: AlertDialog(
          scrollable: true,
          title: const Text('Open a tune'),
          contentPadding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final a in all)
                ListTile(
                  key: ValueKey('saved:${a.name}'),
                  leading: const Icon(Icons.music_note, color: Look.gold),
                  title: Text(a.name),
                  onTap: () => Navigator.pop(context, a),
                ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
          ],
        ),
      ),
    );
    if (picked != null) await _open(() => _t.openFrom(locker, picked));
  }

  Future<void> _rename() async {
    final name = await showDialog<String>(
      context: context,
      builder: (_) => Theme(
        data: _theme,
        child: NameDialog(name: _t.tune!.name, title: 'Name this tune'),
      ),
    );
    final n = name?.trim() ?? '';
    if (n.isNotEmpty) _t.rename(n);
  }

  Future<void> _save(Future<void> Function(AssetLocker) save) async {
    final locker = await _locker();
    if (locker == null) return;
    setState(() => _saving = true);
    try {
      await save(locker);
    } catch (e) {
      await _say('It could not be saved', '$e');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  // --- what is seen

  Widget _heading(String text, [Color color = Look.gold]) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 16, 16, 6),
    child: Text(text.toUpperCase(), style: Look.heading.copyWith(color: color)),
  );

  Widget _list() => ListView(
    key: const ValueKey('tune-list'),
    padding: const EdgeInsets.only(bottom: 16),
    children: [
      _heading('Old music, played by this instrument'),
      for (final MapEntry(key: id, value: (name, what)) in readyTunes.entries)
        ListTile(
          key: ValueKey('tune:$id'),
          selected: _id == id,
          selectedTileColor: Look.gold.withValues(alpha: 0.1),
          leading: const Icon(Icons.music_note, color: Look.gold),
          title: Text(name),
          subtitle: Text(what, style: const TextStyle(color: Look.dim)),
          onTap: () => _open(() => _t.openReady(id), id),
        ),
      _heading('Your tunes'),
      ListTile(
        key: const ValueKey('tune-open'),
        leading: const Icon(Icons.folder_open_rounded, color: Look.text),
        title: const Text('Open a tune from the Locker'),
        onTap: _openSaved,
      ),
    ],
  );

  Widget _transport() {
    final long = _t.seconds, at = (_held ?? _t.position).clamp(0.0, long);
    final working = _t.busy || _t.waiting;
    return Container(
      color: Look.bar,
      padding: const EdgeInsets.fromLTRB(10, 6, 14, 6),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              IconButton.filled(
                key: const ValueKey('tune-play'),
                style: IconButton.styleFrom(foregroundColor: Look.bar),
                tooltip: _t.playing || _t.waiting ? 'Stop' : 'Play',
                icon: Icon(
                  _t.playing || _t.waiting
                      ? Icons.stop_rounded
                      : Icons.play_arrow_rounded,
                ),
                onPressed: _t.playing || _t.waiting ? _t.pause : _t.play,
              ),
              Expanded(
                child: Slider(
                  key: const ValueKey('tune-place'),
                  value: at,
                  max: long,
                  onChanged: (v) => setState(() => _held = v),
                  onChangeEnd: (v) {
                    _held = null;
                    unawaited(_t.seek(v));
                  },
                ),
              ),
              Text(
                '${_time(at)} / ${_time(long)}',
                style: const TextStyle(fontFeatures: Look.figures),
              ),
            ],
          ),
          if (working)
            Padding(
              padding: const EdgeInsets.fromLTRB(6, 0, 0, 4),
              child: Row(
                children: [
                  SizedBox(
                    width: 14,
                    height: 14,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      value: _t.done == _t.all ? null : _t.done / _t.all,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      _t.done == _t.all
                          ? 'Putting them together\u2026'
                          : 'The instruments are playing it in: '
                                '${_t.done} of ${_t.all}\u2026',
                      key: const ValueKey('tune-working'),
                      style: const TextStyle(color: Look.dim, fontSize: 12.5),
                    ),
                  ),
                ],
              ),
            ),
          if (_t.wrong != null)
            Text(_t.wrong!, style: const TextStyle(color: Look.coral)),
        ],
      ),
    );
  }

  Widget _part(int i) {
    final p = _t.tune!.parts[i];
    final level = _levels[i] ?? p.level;
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 0, 16, 0),
      child: Row(
        children: [
          Switch(
            key: ValueKey('part-on:$i'),
            value: !p.off,
            // The last one stays on.
            onChanged: !p.off && _t.all == 1 ? null : (v) => _t.setOn(i, v),
          ),
          const SizedBox(width: 6),
          SizedBox(
            width: 84,
            child: Text(
              p.name,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(color: p.off ? Look.faint : Look.text),
            ),
          ),
          Expanded(
            child: Slider(
              key: ValueKey('part-level:$i'),
              value: level.clamp(-30, 12),
              min: -30,
              max: 12,
              divisions: 84,
              onChanged: p.off ? null : (v) => setState(() => _levels[i] = v),
              onChangeEnd: (v) {
                _levels.remove(i);
                _t.setLevel(i, v);
              },
            ),
          ),
          SizedBox(
            width: 62,
            child: Text(
              '${level > 0 ? '+' : ''}${level.toStringAsFixed(1)} dB'
                  .replaceFirst('-', '\u2212'),
              textAlign: TextAlign.end,
              maxLines: 1,
              style: Look.value.copyWith(color: p.off ? Look.faint : Look.text),
            ),
          ),
        ],
      ),
    );
  }

  Widget _tune() {
    final f = _t.file!, t = f.tune;
    final speed = _speed ?? t.speed;
    Widget save(
      String key,
      IconData icon,
      String title,
      String what,
      Future<void> Function(AssetLocker) run,
    ) => ListTile(
      key: ValueKey(key),
      enabled: !_saving,
      leading: Icon(icon, color: Look.mint),
      title: Text(title),
      subtitle: Text(what, style: const TextStyle(color: Look.dim)),
      onTap: () => _save(run),
    );
    return Column(
      children: [
        _transport(),
        const Divider(height: 1),
        Expanded(
          child: ListView(
            key: const ValueKey('tune-page'),
            padding: const EdgeInsets.only(bottom: 20),
            children: [
              ListTile(
                key: const ValueKey('tune-name'),
                title: Text(
                  t.name,
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                subtitle: Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text(t.about, style: const TextStyle(color: Look.dim)),
                ),
                trailing: const Icon(
                  Icons.drive_file_rename_outline,
                  color: Look.dim,
                  size: 20,
                ),
                onTap: _rename,
              ),
              _heading('Speed'),
              Padding(
                padding: const EdgeInsets.fromLTRB(8, 0, 16, 0),
                child: Row(
                  children: [
                    Expanded(
                      child: Slider(
                        key: const ValueKey('tune-speed'),
                        value: speed.clamp(0.5, 1.5),
                        min: 0.5,
                        max: 1.5,
                        divisions: 40,
                        onChanged: (v) => setState(() => _speed = v),
                        onChangeEnd: (v) {
                          _speed = null;
                          _t.setSpeed((v * 1000).round() / 1000);
                        },
                      ),
                    ),
                    Text(
                      '${(speed * 100).toStringAsFixed(speed * 200 % 1 < 0.01 && speed * 100 % 1 < 0.01 ? 0 : 1)}%',
                      style: Look.value,
                    ),
                  ],
                ),
              ),
              _heading('Instruments'),
              for (var i = 0; i < t.parts.length; i++) _part(i),
              _heading('Save to the Locker'),
              if (_saving)
                const LinearProgressIndicator(
                  key: ValueKey('tune-saving'),
                  minHeight: 2,
                ),
              save(
                'tune-wav',
                Icons.album_outlined,
                'As a WAV',
                'One file any game can play',
                (l) async {
                  final r = await _t.saveWav(l);
                  if (!mounted) return;
                  await showDialog<void>(
                    context: context,
                    builder: (_) => Theme(
                      data: _theme,
                      child: WavResult(name: t.name, report: r),
                    ),
                  );
                },
              ),
              save(
                'tune-parts',
                Icons.library_music_outlined,
                'Each instrument as its own WAV',
                'Played together they are the whole tune, so a game can bring '
                    'them in one by one',
                (l) async => _note('Saved ${await _t.saveParts(l)} WAVs.'),
              ),
              save(
                'tune-save',
                Icons.save_outlined,
                'The tune itself',
                'With your changes, to open again here',
                (l) async => _note('Saved "${(await _t.saveTune(l)).name}".'),
              ),
              _heading('Where it is from', Look.dim),
              for (final s in [
                [
                  f.score.name,
                  f.score.composer,
                ].where((x) => x.isNotEmpty).join('. '),
                f.score.source,
                f.score.free,
              ])
                if (s.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                    child: Text(s, style: const TextStyle(color: Look.dim)),
                  ),
            ],
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) => Theme(
    data: _theme,
    child: ListenableBuilder(
      listenable: _t,
      builder: (context, _) => LayoutBuilder(
        builder: (context, box) {
          final wide = box.maxWidth >= 760, open = _t.file != null;
          return PopScope(
            canPop: !_saving && !_t.changed && (wide || !open),
            onPopInvokedWithResult: (gone, _) async {
              if (gone || _saving) return;
              if (!await _mayLeave() || !context.mounted) return;
              if (wide || !open) {
                await _t.stop();
                if (context.mounted) Navigator.pop(context);
              } else {
                await _t.close();
                if (mounted) setState(() => _id = null);
              }
            },
            child: Scaffold(
              appBar: AppBar(
                toolbarHeight: 48,
                backgroundColor: Look.bar,
                title: const Text('Tunes', style: TextStyle(fontSize: 17)),
              ),
              body: SafeArea(
                // What is being saved stays as it is until it is.
                child: AbsorbPointer(
                  absorbing: _saving,
                  child: wide
                      ? Row(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            SizedBox(width: 330, child: _list()),
                            const VerticalDivider(width: 1),
                            Expanded(
                              child: open
                                  ? _tune()
                                  : const Center(
                                      child: Text(
                                        'Choose a tune.',
                                        style: TextStyle(color: Look.dim),
                                      ),
                                    ),
                            ),
                          ],
                        )
                      : open
                      ? _tune()
                      : _list(),
                ),
              ),
            ),
          );
        },
      ),
    ),
  );
}
