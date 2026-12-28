// The sound's menu: new, the ready sounds, open, save, rename.

import 'dart:math' as math;

import 'package:app_shell/app_shell.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:synth_engine/synth_engine.dart';

import '../controller.dart';
import 'look.dart';
import 'tunes_page.dart';

/// The sounds that come with the instrument, by file name.
const readySounds = {
  'warm_pad': 'Warm pad',
  'round_bass': 'Round bass',
  'singing_lead': 'Singing lead',
  'big_hit': 'Big hit',
  'electric_piano': 'Electric piano',
  'glass_bell': 'Glass bell',
  'drifting_pad': 'Drifting pad',
  'growl_bass': 'Growl bass',
  'touch_pluck': 'Touch pluck',
  'speeding_wobble': 'Speeding wobble',
  'restless_bells': 'Restless bells',
  'moving_choir': 'Moving choir',
  'bell_to_choir': 'Bell to choir',
  'gentle_to_fierce': 'Gentle to fierce',
  'two_faced_engine': 'Two-faced engine',
  'cave_to_sky': 'Cave to sky',
  'keys_and_strings': 'Keys and strings',
  'bass_and_lead': 'Bass and lead',
  'soft_loud_louder': 'Soft, loud, louder',
  'the_sky_opens': 'The sky opens',
  'talking_robot': 'Talking robot',
  'frozen_stars': 'Frozen stars',
  'spinning_organ': 'Spinning organ',
  'night_pulse': 'Night pulse',
  'lost_signal': 'Lost signal',
};

/// Everything the menu does. [context] is the panel's own.
class SoundActions {
  SoundActions(this.context, this.c);

  final BuildContext context;
  final SynthController c;

  void _note(String text) {
    if (!context.mounted) return;
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> _say(String title, String text) async {
    if (!context.mounted) return;
    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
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
    );
  }

  /// Asks before a sound with changes is replaced.
  Future<bool> _mayLeave() async {
    if (!c.canUndo) return true;
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        scrollable: true,
        title: const Text('Leave this sound?'),
        content: Text(
          '"${c.patch.name}" has changes. They are lost unless you save '
          'it to the Locker first.',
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

  Future<void> newSound() async {
    if (!await _mayLeave()) return;
    await c.open(Patch(name: 'New sound'));
  }

  Future<void> chooseSecond() =>
      _choose('Which sound should it turn into?', 'second', Use.second);

  Future<void> chooseLayer() =>
      _choose('Which sound should play along?', 'add', Use.layer);

  /// Asks for a ready sound or one from the Locker. [front] is the front
  /// of the rows' keys.
  Future<void> _choose(String title, String front, Use as) async {
    final file = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (context) => SafeArea(
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 18, 16, 6),
                child: Text(
                  title,
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              ListTile(
                key: ValueKey('$front:locker'),
                leading: const Icon(Icons.folder_open, color: Look.text),
                title: const Text('One of yours, from the Locker'),
                onTap: () => Navigator.pop(context, ''),
              ),
              for (final s in readySounds.entries)
                ListTile(
                  key: ValueKey('$front:${s.key}'),
                  dense: true,
                  leading: const Icon(Icons.graphic_eq, color: Look.gold),
                  title: Text(s.value, style: const TextStyle(fontSize: 15)),
                  onTap: () => Navigator.pop(context, s.key),
                ),
              const SizedBox(height: 10),
            ],
          ),
        ),
      ),
    );
    if (file == null || !context.mounted) return;
    if (file.isEmpty) {
      await openFromLocker(as);
    } else {
      await ready(file, as);
    }
  }

  Future<void> ready(String file, [Use as = Use.sound]) async {
    if (as == Use.sound && !await _mayLeave()) return;
    try {
      final text = await rootBundle.loadString(
        'packages/synth_engine/sounds/$file.synth.json',
      );
      final p = Patch.fromText(text, problem: (_) {});
      final said = await c.use(p, as);
      if (said.isNotEmpty) _note('Added, but ${said.join(', ')}.');
    } catch (e) {
      await _say('That sound could not be opened', '$e');
    }
  }

  Future<void> openFromLocker([Use as = Use.sound]) async {
    final locker = await _locker();
    if (locker == null || !context.mounted) return;
    final all = await locker.list(type: AssetType.preset);
    final sounds = [
      for (final a in all)
        if (a.tags.contains(SynthController.soundTag)) a,
    ];
    if (!context.mounted) return;
    if (sounds.isEmpty) {
      await _say(
        'No sounds yet',
        'Sounds you save to the Locker from the menu are listed here.',
      );
      return;
    }
    final picked = await showDialog<AssetInfo>(
      context: context,
      builder: (context) => AlertDialog(
        scrollable: true,
        title: const Text('Open a sound'),
        contentPadding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final a in sounds)
              ListTile(
                leading: const Icon(Icons.graphic_eq, color: Look.gold),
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
    );
    if (picked == null || as == Use.sound && !await _mayLeave()) return;
    try {
      final said = await c.openFrom(locker, picked, as: as);
      if (said.isNotEmpty) {
        await _say(
          'Opened, with a few things left out',
          said.map((s) => '\u2022 $s').join('\n'),
        );
      }
    } on FormatException catch (e) {
      await _say(
        'That sound could not be opened',
        '"${picked.name}": ${e.message}.',
      );
    } catch (e) {
      await _say('That sound could not be opened', '$e');
    }
  }

  Future<void> saveSound() async {
    final locker = await _locker();
    if (locker == null) return;
    try {
      final info = await c.saveSound(locker, c.patch);
      _note('Saved "${info.name}" to the Asset Locker.');
    } catch (e) {
      await _say('It could not be saved', '$e');
    }
  }

  Future<void> saveWav() async {
    final locker = await _locker();
    if (locker == null || !context.mounted) return;
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => WavDialog(c: c, locker: locker),
    );
  }

  Future<void> rename() async {
    final name = await showDialog<String>(
      context: context,
      builder: (_) => NameDialog(name: c.patch.name),
    );
    final n = name?.trim() ?? '';
    if (n.isNotEmpty) c.rename(n);
  }
}

/// Asks for a name.
class NameDialog extends StatefulWidget {
  const NameDialog({
    super.key,
    required this.name,
    this.title = 'Name this sound',
  });

  final String name, title;

  @override
  State<NameDialog> createState() => _NameDialogState();
}

class _NameDialogState extends State<NameDialog> {
  late final _text = TextEditingController(text: widget.name);

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    scrollable: true,
    title: Text(widget.title),
    content: TextField(
      key: const ValueKey('name'),
      controller: _text,
      autofocus: true,
      textCapitalization: TextCapitalization.sentences,
      decoration: const InputDecoration(border: OutlineInputBorder()),
      onSubmitted: (v) => Navigator.pop(context, v),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Cancel'),
      ),
      FilledButton(
        onPressed: () => Navigator.pop(context, _text.text),
        child: const Text('Rename'),
      ),
    ],
  );
}

/// Opens the menu from the bottom of the screen.
Future<void> showSoundMenu(BuildContext context, SynthController c) {
  final act = SoundActions(context, c);
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    constraints: const BoxConstraints(maxWidth: 460),
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
      side: BorderSide(color: Look.line),
    ),
    builder: (sheet) {
      Widget item(
        String key,
        IconData icon,
        String title,
        Future<void> Function() run, {
        Color color = Look.text,
        bool enabled = true,
      }) => ListTile(
        key: ValueKey('menu:$key'),
        dense: true,
        enabled: enabled,
        leading: Icon(icon, color: enabled ? color : Look.faint, size: 20),
        title: Text(title, style: const TextStyle(fontSize: 14.5)),
        onTap: () {
          Navigator.pop(sheet);
          run();
        },
      );
      Widget heading(String text) => Padding(
        padding: const EdgeInsets.fromLTRB(18, 12, 18, 4),
        child: Text(
          text.toUpperCase(),
          style: Look.heading.copyWith(color: Look.dim, fontSize: 10),
        ),
      );
      return SingleChildScrollView(
        padding: const EdgeInsets.only(top: 8, bottom: 12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            item('new', Icons.add_circle_outline, 'New sound', act.newSound),
            heading('Ready sounds'),
            for (final s in readySounds.entries)
              item(
                s.key,
                Icons.graphic_eq,
                s.value,
                () => act.ready(s.key),
                color: Look.gold,
              ),
            heading('Whole tunes'),
            item(
              'tunes',
              Icons.queue_music_rounded,
              'Old music, played by this instrument',
              () async {
                c.silence();
                await showTunes(context);
              },
            ),
            heading('Your sounds'),
            item(
              'open',
              Icons.folder_open_rounded,
              'Open a sound from the Locker',
              act.openFromLocker,
            ),
            item(
              'save',
              Icons.save_outlined,
              'Save this sound to the Locker',
              act.saveSound,
            ),
            item(
              'wav',
              Icons.album_outlined,
              'Save it as a WAV sample\u2026',
              act.saveWav,
            ),
            item(
              'rename',
              Icons.drive_file_rename_outline,
              'Rename',
              act.rename,
            ),
            const Divider(height: 16),
            item(
              'undo',
              Icons.undo_rounded,
              'Undo the last change',
              () async => c.undo(),
              enabled: c.canUndo,
            ),
            item(
              'off',
              Icons.volume_off_outlined,
              'All notes off',
              () async => c.silence(),
              color: Look.coral,
            ),
          ],
        ),
      );
    },
  );
}

/// Plays one note into a WAV: which key, how long it is held; then
/// saves it as a sample and shows what was made.
class WavDialog extends StatefulWidget {
  const WavDialog({super.key, required this.c, required this.locker});

  final SynthController c;
  final AssetLocker locker;

  @override
  State<WavDialog> createState() => _WavDialogState();
}

class _WavDialogState extends State<WavDialog> {
  static const _lengths = [
    0.05, 0.1, 0.2, 0.3, 0.5, 0.75, 1.0, 1.5, 2.0, 3.0, 4.0, 6.0, 8.0, 12.0, //
  ];

  /// What is held, from the note chosen.
  static const _chords = {
    'One note': [0],
    'Fifth': [0, 7],
    'Major': [0, 4, 7],
    'Minor': [0, 3, 7],
    'Major 7': [0, 4, 7, 11],
    'Minor 7': [0, 3, 7, 10],
    'Minor 9': [0, 3, 7, 10, 14],
    'Hanging': [0, 5, 7],
  };
  static const _bars = [1, 2, 4, 8];

  late int _key = widget.c.patch.play.firstOrNull?.key ?? 60;
  late final _played = widget.c.played;
  String _chord = 'One note';
  int _length = 6;

  /// Bars of a loop; 0: no loop.
  int _loop = 0;

  /// What was played instead of a note or chord.
  bool _mine = false;
  bool _working = false;
  String? _wrong;
  Map<String, Object?>? _made;

  Future<void> _save() async {
    setState(() {
      _working = true;
      _wrong = null;
    });
    try {
      final (Uint8List wav, report) = await widget.c.toWav(
        _mine
            ? _played
            : [
                for (final n in _chords[_chord]!)
                  if (_key + n < 128)
                    PlayedNote(_key + n, 0, _lengths[_length]),
              ],
        loop: _mine || _loop == 0 ? null : barSeconds(widget.c.patch, _loop),
      );
      await widget.locker.save(
        type: AssetType.sample,
        name: widget.c.patch.name,
        bytes: wav,
        extension: 'wav',
      );
      if (mounted) setState(() => _made = report);
    } catch (e) {
      if (mounted) setState(() => _wrong = 'It could not be saved: $e');
    } finally {
      if (mounted) setState(() => _working = false);
    }
  }

  Widget _pick(String key, String text, bool on, VoidCallback tap) =>
      ChoiceChip(
        key: ValueKey(key),
        label: Text(text),
        labelStyle: const TextStyle(color: Look.text, fontSize: 12.5),
        selected: on,
        showCheckmark: false,
        backgroundColor: Look.well,
        selectedColor: Look.gold.withValues(alpha: 0.28),
        side: BorderSide(color: on ? Look.gold : Look.line),
        visualDensity: VisualDensity.compact,
        onSelected: _working ? null : (_) => setState(tap),
      );

  Widget _heading(String text) =>
      Text(text, style: Look.heading.copyWith(color: Look.gold));

  Widget _step(String key, String text, int by) => OutlinedButton(
    key: ValueKey(key),
    style: OutlinedButton.styleFrom(
      minimumSize: const Size(44, 38),
      padding: const EdgeInsets.symmetric(horizontal: 8),
      visualDensity: VisualDensity.compact,
    ),
    onPressed: _working
        ? null
        : () => setState(() => _key = (_key + by).clamp(0, 127)),
    child: Text(text),
  );

  List<Widget> _held() => [
    _heading('THE NOTE'),
    const SizedBox(height: 6),
    Wrap(
      alignment: WrapAlignment.center,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 6,
      runSpacing: 6,
      children: [
        _step('note-12', '\u221212', -12),
        _step('note-1', '\u22121', -1),
        SizedBox(
          width: 58,
          child: Text(
            noteName(_key),
            key: const ValueKey('note'),
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w600,
              fontFeatures: Look.figures,
            ),
          ),
        ),
        _step('note+1', '+1', 1),
        _step('note+12', '+12', 12),
      ],
    ),
    const SizedBox(height: 14),
    Wrap(
      spacing: 6,
      children: [
        for (final (i, name) in _chords.keys.indexed)
          _pick('chord:$i', name, _chord == name, () => _chord = name),
      ],
    ),
    const SizedBox(height: 14),
    _heading('A LOOP THAT GOES ROUND WITHOUT A GAP'),
    const SizedBox(height: 4),
    Wrap(
      spacing: 6,
      children: [
        _pick('loop:0', 'No', _loop == 0, () => _loop = 0),
        for (final b in _bars)
          _pick(
            'loop:$b',
            b == 1 ? '1 bar' : '$b bars',
            _loop == b,
            () => _loop = b,
          ),
      ],
    ),
    const SizedBox(height: 14),
    if (_loop > 0)
      Text(
        'Held all the way round: '
        '${barSeconds(widget.c.patch, _loop).toStringAsFixed(2)} s at '
        '${widget.c.patch['tempo.bpm'].round()} beats a minute.',
        style: const TextStyle(color: Look.dim),
      )
    else ...[
      Row(
        children: [
          Expanded(child: _heading('HELD FOR')),
          Text(
            '${_lengths[_length]} s',
            style: const TextStyle(
              fontWeight: FontWeight.w600,
              fontFeatures: Look.figures,
            ),
          ),
        ],
      ),
      Slider(
        key: const ValueKey('held'),
        value: _length.toDouble(),
        max: _lengths.length - 1,
        divisions: _lengths.length - 1,
        onChanged: _working ? null : (v) => setState(() => _length = v.round()),
      ),
    ],
  ];

  @override
  Widget build(BuildContext context) {
    final made = _made;
    if (made != null) {
      return WavResult(name: widget.c.patch.name, report: made);
    }
    return AlertDialog(
      scrollable: true,
      title: const Text('Save as a WAV sample'),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 360),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (_played.isNotEmpty) ...[
              _heading('WHAT TO PLAY'),
              const SizedBox(height: 6),
              Wrap(
                spacing: 6,
                children: [
                  _pick(
                    'wav-notes',
                    'A note or chord',
                    !_mine,
                    () => _mine = false,
                  ),
                  _pick(
                    'wav-played',
                    'What you just played',
                    _mine,
                    () => _mine = true,
                  ),
                ],
              ),
              const SizedBox(height: 14),
            ],
            if (_mine)
              Text(
                '${_played.length} ${_played.length == 1 ? 'note' : 'notes'}, '
                '${_played.map((n) => n.at + n.length).reduce(math.max).toStringAsFixed(1)} s, '
                'played by the sound as it is now and left to ring out.',
                style: const TextStyle(color: Look.dim),
              )
            else
              ..._held(),
            if (_working)
              const Padding(
                padding: EdgeInsets.only(top: 4),
                child: Row(
                  children: [
                    SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                    SizedBox(width: 10),
                    Expanded(child: Text('Playing it into the file\u2026')),
                  ],
                ),
              ),
            if (_wrong != null)
              Text(_wrong!, style: const TextStyle(color: Look.coral)),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _working ? null : () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          key: const ValueKey('wav-save'),
          onPressed: _working ? null : _save,
          child: const Text('Save'),
        ),
      ],
    );
  }
}

/// What a saved WAV measures.
class WavResult extends StatelessWidget {
  const WavResult({super.key, required this.name, required this.report});

  final String name;

  /// As the engine's report writes it.
  final Map<String, Object?> report;

  @override
  Widget build(BuildContext context) {
    final clipped = (report['clipped_samples'] as num?)?.toInt() ?? 0;
    Widget row(String what, String value) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: [
          Expanded(
            child: Text(what, style: const TextStyle(color: Look.dim)),
          ),
          Text(
            value,
            style: const TextStyle(
              fontWeight: FontWeight.w600,
              fontFeatures: Look.figures,
            ),
          ),
        ],
      ),
    );
    return AlertDialog(
      scrollable: true,
      title: const Text('Saved to the Locker'),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 360),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('"$name" is with your samples.'),
            const SizedBox(height: 10),
            row('Length', '${report['seconds']} s'),
            row('Loudness', '${report['loudness_db']} dB'),
            row('Loudest peak', '${report['peak_db']} dB'),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: (clipped > 0 ? Look.coral : Look.mint).withValues(
                  alpha: 0.1,
                ),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: clipped > 0 ? Look.coral : Look.mint),
              ),
              child: Text(
                clipped > 0
                    ? 'It clipped: the loudest parts were cut off and will '
                          'sound harsh. Turn Volume down and save it again.'
                    : 'It did not clip.',
                key: const ValueKey('clip'),
              ),
            ),
          ],
        ),
      ),
      actions: [
        FilledButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Done'),
        ),
      ],
    );
  }
}
