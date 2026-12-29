// The recording a sound uses: where it comes from (microphone, a WAV
// file, the Asset Locker) and its waveform with the trim and the loop.
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:app_shell/app_shell.dart';
import 'package:audio_kit/audio_kit.dart' show MicRecorder, MicState;
import 'package:file_selector/file_selector.dart';
import 'package:material_ui/material_ui.dart';
import 'package:synth_engine/synth_engine.dart';

import '../controller.dart';
import 'look.dart';
import 'only_this.dart';
import 'pages.dart';
import 'sound_menu.dart';
import 'watch.dart';

/// The sources a sound has besides the recording.
class RecordingCard extends StatefulWidget {
  const RecordingCard({super.key, required this.c, this.recorder});

  final SynthController c;

  /// The microphone (tests pass their own).
  final MicRecorder? recorder;

  @override
  State<RecordingCard> createState() => _RecordingCardState();
}

class _RecordingCardState extends State<RecordingCard> {
  late final MicRecorder _mic = widget.recorder ?? MicRecorder();
  File? _take;
  bool _busy = false;

  SynthController get _c => widget.c;

  @override
  void dispose() {
    if (widget.recorder == null) _mic.dispose();
    super.dispose();
  }

  void _say(String text) {
    if (!mounted) return;
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        scrollable: true,
        content: Text(text, key: const ValueKey('said')),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  /// Puts [bytes] into the sound, or says plainly why it can't.
  Future<void> _use(String name, Uint8List bytes, {AssetInfo? asset}) async {
    setState(() => _busy = true);
    try {
      final r = await SynthController.read(name, bytes, asset: asset);
      await _c.setRecording(r);
    } on FormatException catch (e) {
      _say(
        '"$name" can\'t be used: ${e.message}.\n\n'
        'Only WAV recordings work here. If it is an MP3 or another kind '
        'of sound file, save it as a WAV first.',
      );
    } catch (e) {
      _say('"$name" could not be opened: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _record() async {
    final file = Shell.of(context).storage.file('take.wav');
    await file.parent.create(recursive: true);
    if (await _mic.start(file)) {
      _take = file;
    } else {
      _say(_mic.error ?? 'The microphone could not start.');
    }
  }

  Future<void> _stop() async {
    final info = await _mic.stop();
    final file = _take;
    if (info == null || file == null) return;
    final now = DateTime.now();
    String two(int n) => '$n'.padLeft(2, '0');
    await _use(
      'Recording ${two(now.hour)}.${two(now.minute)}.${two(now.second)}',
      await file.readAsBytes(),
    );
  }

  Future<void> _openFile() async {
    try {
      final file = await openFile(
        acceptedTypeGroups: [
          // Android's picker can't be relied on to filter by extension.
          if (!Platform.isAndroid)
            const XTypeGroup(label: 'WAV recordings', extensions: ['wav']),
        ],
      );
      if (file == null) return;
      await _use(file.name, await file.readAsBytes());
    } catch (e) {
      _say('That file could not be opened: $e');
    }
  }

  Future<void> _fromLocker() async {
    final locker = Shell.of(context).locker;
    if (!locker.ready && !await locker.connect()) return;
    if (!mounted) return;
    final info = await pickFromLocker(
      context,
      locker,
      types: const [AssetType.recording, AssetType.sample],
    );
    if (info == null) return;
    final bytes = await locker.read(info);
    if (bytes == null) {
      _say('"${info.name}" is missing from the Asset Locker.');
      return;
    }
    await _use(info.name, bytes, asset: info);
  }

  Future<void> _itself() async {
    setState(() => _busy = true);
    try {
      await _c.recordItself();
    } catch (e) {
      _say('This sound could not be recorded: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = _c;
    return Panel(
      title: 'Recording or instrument',
      color: Look.sky,
      trailing: Watch<bool>(
        on: c,
        pick: () => c.preparing || _busy,
        builder: (context, on) => on
            ? const Text('Getting it ready\u2026', style: Look.label)
            : const SizedBox(),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          ListenableBuilder(
            listenable: _mic,
            builder: (context, _) {
              final recording = _mic.state != MicState.idle;
              return Wrap(
                spacing: 8,
                runSpacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  if (recording) ...[
                    _Source(
                      key: const ValueKey('rec-stop'),
                      icon: Icons.stop_rounded,
                      label: 'Stop and use it',
                      color: Look.coral,
                      filled: true,
                      onTap: _stop,
                    ),
                    _Level(level: _mic.level, clipped: _mic.clipped),
                    Text(
                      '${_mic.seconds.toStringAsFixed(1)} s',
                      style: Look.value.copyWith(
                        color: Look.text,
                        fontSize: 14,
                      ),
                    ),
                  ] else ...[
                    _Source(
                      key: const ValueKey('rec-mic'),
                      icon: Icons.mic_rounded,
                      label: 'Record',
                      color: Look.coral,
                      onTap: _busy ? null : _record,
                    ),
                    _Source(
                      key: const ValueKey('rec-file'),
                      icon: Icons.folder_open_rounded,
                      label: 'Open a WAV file',
                      color: Look.sky,
                      onTap: _busy ? null : _openFile,
                    ),
                    _Source(
                      key: const ValueKey('rec-locker'),
                      icon: Icons.inventory_2_outlined,
                      label: 'From the Locker',
                      color: Look.sky,
                      onTap: _busy ? null : _fromLocker,
                    ),
                    _Source(
                      key: const ValueKey('rec-sound'),
                      icon: Icons.library_music_outlined,
                      label: 'Record another sound',
                      color: Look.gold,
                      onTap: _busy
                          ? null
                          : () => SoundActions(context, c).chooseRecording(),
                    ),
                    _Source(
                      key: const ValueKey('rec-itself'),
                      icon: Icons.replay_rounded,
                      label: 'Record this sound',
                      color: Look.gold,
                      onTap: _busy ? null : _itself,
                    ),
                  ],
                ],
              );
            },
          ),
          const SizedBox(height: 12),
          Watch<LoadedRecording?>(
            on: c,
            pick: () => c.recording,
            builder: (context, r) => r == null
                ? const Text(
                    'Record a sound with the microphone or open one, then '
                    'play it on the keys. It goes through the same filter, '
                    'envelopes and effects as the oscillators. Instrument '
                    'files (a real piano or violin, note by note) open the '
                    'same way.',
                    style: TextStyle(color: Look.dim, height: 1.35),
                  )
                : r.audio.map == null
                ? _Loaded(c: c, r: r)
                : _Instrument(c: c, map: r.audio.map!),
          ),
        ],
      ),
    );
  }
}

class _Loaded extends StatelessWidget {
  const _Loaded({required this.c, required this.r});

  final SynthController c;
  final LoadedRecording r;

  @override
  Widget build(BuildContext context) {
    final seconds = r.audio.length / r.audio.rate;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                r.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
            ),
            const SizedBox(width: 8),
            Text(
              '${seconds.toStringAsFixed(2)} s',
              style: Look.value.copyWith(color: Look.sky, fontSize: 12),
            ),
          ],
        ),
        const SizedBox(height: 8),
        TrimView(c: c, peaks: r.peaks),
        const SizedBox(height: 6),
        Watch<(bool, bool)>(
          on: c,
          pick: () => (c['rec.loop'] > 0.5, c['grain.level'] > 0),
          builder: (context, on) => Text(
            on.$2
                ? 'Drag the dot to choose where the grains come from, the '
                      'tabs to trim it.'
                : on.$1
                ? 'Drag the top tabs to trim it, the bottom tabs to set '
                      'the loop.'
                : 'Drag the tabs to trim it. Turn Loop on to keep it '
                      'going while a key is held.',
            style: Look.label,
          ),
        ),
        OnlyThis(c: c, level: 'rec.level', what: 'the recording'),
      ],
    );
  }
}

/// A real instrument: what it is, who recorded it, and the way to hear it
/// as it was recorded.
class _Instrument extends StatelessWidget {
  const _Instrument({required this.c, required this.map});

  final SynthController c;
  final Keymap map;

  void _terms(BuildContext context) => showDialog<void>(
    context: context,
    builder: (context) => AlertDialog(
      scrollable: true,
      title: Text(map.name),
      content: Text(
        [
          'Recorded by ${map.maker}',
          if (map.source.isNotEmpty) map.source,
          map.licence,
        ].join('\n\n'),
        key: const ValueKey('terms-text'),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('OK'),
        ),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) {
    final touches = map.touches;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          map.name,
          key: const ValueKey('instrument'),
          style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 16),
        ),
        const SizedBox(height: 4),
        Text(
          'Recorded by ${map.maker}. ${map.zones.length} recorded notes, '
          '${noteName(map.low)} to ${noteName(map.high)}'
          '${touches > 1 ? ', $touches touches from soft to hard' : ''}.',
          style: const TextStyle(color: Look.dim, height: 1.35),
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            _Source(
              key: const ValueKey('as-recorded'),
              icon: Icons.hearing_rounded,
              label: 'Play it as recorded',
              color: Look.gold,
              onTap: () => c.setAll({
                for (final id in sourceLevels) id: 0,
                ...plainInstrument,
              }),
            ),
            _Source(
              key: const ValueKey('terms'),
              icon: Icons.description_outlined,
              label: 'Who made it and its terms',
              color: Look.sky,
              onTap: () => _terms(context),
            ),
          ],
        ),
      ],
    );
  }
}

class _Source extends StatelessWidget {
  const _Source({
    super.key,
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
    this.filled = false,
  });

  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback? onTap;
  final bool filled;

  @override
  Widget build(BuildContext context) => Opacity(
    opacity: onTap == null ? 0.5 : 1,
    child: Material(
      color: filled ? color.withValues(alpha: 0.2) : Look.well,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
        side: BorderSide(color: filled ? color : Look.line),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 18, color: color),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  label,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: Look.text,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

class _Level extends StatelessWidget {
  const _Level({required this.level, required this.clipped});

  final double level;
  final bool clipped;

  @override
  Widget build(BuildContext context) => Container(
    width: 90,
    height: 10,
    decoration: BoxDecoration(
      color: Look.well,
      borderRadius: BorderRadius.circular(5),
      border: Border.all(color: Look.line),
    ),
    alignment: Alignment.centerLeft,
    child: FractionallySizedBox(
      widthFactor: level.clamp(0.0, 1.0),
      child: Container(
        decoration: BoxDecoration(
          color: clipped ? Look.coral : Look.mint,
          borderRadius: BorderRadius.circular(5),
        ),
      ),
    ),
  );
}

/// The waveform with its start and end (tabs on top) and, when the loop
/// is on, the loop's start and end (tabs at the bottom).
class TrimView extends StatefulWidget {
  const TrimView({super.key, required this.c, required this.peaks});

  final SynthController c;
  final Float32List peaks;

  @override
  State<TrimView> createState() => _TrimViewState();
}

class _TrimViewState extends State<TrimView> {
  static const _height = 104.0;
  String? _held;

  SynthController get _c => widget.c;

  void _grab(Offset at, double width) {
    final u = at.dx / width;
    final start = _c['rec.start'], end = _c['rec.end'];
    final loop = _c['rec.loop'] > 0.5 && at.dy > _height / 2;
    final (a, b) = loop
        ? (
            start + (end - start) * _c['rec.loopStart'],
            start + (end - start) * _c['rec.loopEnd'],
          )
        : (start, end);
    final first = (u - a).abs() <= (u - b).abs();
    // The dot in the middle, unless a tab is what was reached for.
    if (_c['grain.level'] > 0 && (at.dy - _height / 2).abs() < 26) {
      _held = 'grain.place';
      return _drag(at, width);
    }
    _held = loop
        ? (first ? 'rec.loopStart' : 'rec.loopEnd')
        : (first ? 'rec.start' : 'rec.end');
    _drag(at, width);
  }

  void _drag(Offset at, double width) {
    final id = _held;
    if (id == null) return;
    final u = (at.dx / width).clamp(0.0, 1.0);
    final start = _c['rec.start'], end = _c['rec.end'];
    final inside = ((u - start) / math.max(end - start, 1e-6)).clamp(0.0, 1.0);
    _c.turn(id, switch (id) {
      'rec.start' => math.min(u, end - 0.005),
      'rec.end' => math.max(u, start + 0.005),
      'grain.place' => inside,
      'rec.loopStart' => math.min(inside, _c['rec.loopEnd'] - 0.01),
      _ => math.max(inside, _c['rec.loopStart'] + 0.01),
    });
  }

  void _drop() {
    _held = null;
    _c.letGo();
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final w = box.maxWidth;
      return GestureDetector(
        key: const ValueKey('trim'),
        behavior: HitTestBehavior.opaque,
        onHorizontalDragStart: (d) => _grab(d.localPosition, w),
        onHorizontalDragUpdate: (d) => _drag(d.localPosition, w),
        onHorizontalDragEnd: (_) => _drop(),
        onHorizontalDragCancel: _drop,
        child: RepaintBoundary(
          child:
              Watch<
                (double, double, double, double, double, (double, double)?)
              >(
                on: _c,
                pick: () => (
                  _c['rec.start'],
                  _c['rec.end'],
                  _c['rec.loop'],
                  _c['rec.loopStart'],
                  _c['rec.loopEnd'],
                  _c['grain.level'] > 0
                      ? (_c['grain.place'], _c['grain.spray'])
                      : null,
                ),
                builder: (context, v) => CustomPaint(
                  size: Size(w, _height),
                  painter: _TrimPainter(
                    widget.peaks,
                    v.$1,
                    v.$2,
                    v.$3 > 0.5,
                    v.$4,
                    v.$5,
                    v.$6,
                  ),
                ),
              ),
        ),
      );
    },
  );
}

class _TrimPainter extends CustomPainter {
  _TrimPainter(
    this.peaks,
    this.start,
    this.end,
    this.loop,
    this.loopStart,
    this.loopEnd,
    this.grains,
  );

  /// Where the grains come from and how far around it, if there are any.
  final (double, double)? grains;
  final Float32List peaks;
  final double start, end, loopStart, loopEnd;
  final bool loop;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height, mid = h / 2;
    final frame = RRect.fromRectAndRadius(
      Offset.zero & size,
      const Radius.circular(10),
    );
    canvas.drawRRect(frame, Paint()..color = Look.well);
    canvas.save();
    canvas.clipRRect(frame);
    final x0 = start * w, x1 = end * w;
    canvas.drawRect(
      Rect.fromLTRB(x0, 0, x1, h),
      Paint()..color = Look.sky.withValues(alpha: 0.07),
    );
    var top = 0.05;
    for (final p in peaks) {
      if (p > top) top = p;
    }
    final kept = Path(), cut = Path();
    for (var x = 1.0; x < w; x += 3) {
      final at = (x / w * peaks.length).floor().clamp(0, peaks.length - 1);
      final half = math.max(1.0, peaks[at] / top * (h * 0.4));
      (x >= x0 && x <= x1 ? kept : cut)
        ..moveTo(x, mid - half)
        ..lineTo(x, mid + half);
    }
    final bars = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6
      ..strokeCap = StrokeCap.round;
    canvas.drawPath(cut, bars..color = Look.faint.withValues(alpha: 0.6));
    canvas.drawPath(kept, bars..color = Look.sky);
    if (loop) {
      final l0 = x0 + (x1 - x0) * loopStart, l1 = x0 + (x1 - x0) * loopEnd;
      canvas.drawRect(
        Rect.fromLTRB(l0, 0, l1, h),
        Paint()..color = Look.violet.withValues(alpha: 0.16),
      );
      _handle(canvas, l0, h, Look.violet, bottom: true, right: true);
      _handle(canvas, l1, h, Look.violet, bottom: true, right: false);
    }
    if (grains case (final place, final spray)) {
      final x = x0 + (x1 - x0) * place, far = (x1 - x0) * spray;
      final color = Paint()..color = Look.gold;
      canvas.drawRect(
        Rect.fromLTRB(math.max(x0, x - far), 0, math.min(x1, x + far), h),
        Paint()..color = Look.gold.withValues(alpha: 0.16),
      );
      canvas
        ..drawRect(Rect.fromLTWH(x - 0.75, 0, 1.5, h), color)
        ..drawCircle(Offset(x, mid), 9, color);
    }
    _handle(canvas, x0, h, Look.text, bottom: false, right: true);
    _handle(canvas, x1, h, Look.text, bottom: false, right: false);
    canvas.restore();
  }

  void _handle(
    Canvas canvas,
    double x,
    double h,
    Color color, {
    required bool bottom,
    required bool right,
  }) {
    canvas.drawLine(
      Offset(x, 0),
      Offset(x, h),
      Paint()
        ..color = color
        ..strokeWidth = 1.5,
    );
    const tw = 13.0, th = 18.0;
    final left = right ? x : x - tw;
    final tab = RRect.fromRectAndCorners(
      Rect.fromLTWH(left, bottom ? h - th : 0, tw, th),
      topLeft: Radius.circular(!right && bottom ? 5 : 0),
      bottomLeft: Radius.circular(!right && !bottom ? 5 : 0),
      topRight: Radius.circular(right && bottom ? 5 : 0),
      bottomRight: Radius.circular(right && !bottom ? 5 : 0),
    );
    canvas.drawRRect(tab, Paint()..color = color);
    final grip = Paint()
      ..color = Look.well
      ..strokeWidth = 1.2;
    final gy = bottom ? h - th / 2 : th / 2;
    for (final dx in const [4.5, 8.5]) {
      canvas.drawLine(
        Offset(left + dx, gy - 4),
        Offset(left + dx, gy + 4),
        grip,
      );
    }
  }

  @override
  bool shouldRepaint(_TrimPainter old) =>
      old.peaks != peaks ||
      old.start != start ||
      old.end != end ||
      old.loop != loop ||
      old.loopStart != loopStart ||
      old.loopEnd != loopEnd ||
      old.grains != grains;
}
