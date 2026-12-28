// The Sound effects screen: find, hear and export the sounds of
// packages/sfx_kit. Opens from the Start menu of every creator. Tap a
// sound to play it (a loop goes round until it is stopped); a sound with
// several takes shows them, and one that is not a loop can be made
// higher, bigger or longer. Find looks through every group.
// A controller: LB/RB flip the groups, up/down pick, left/right change
// the take, A plays, X exports (this one, the group or all), Y turns the
// knobs (up/down pick one, left/right turn it), Select finds, B closes.
// A keyboard: the arrows, Page Up/Down, Enter, E, K, F and Escape.
// Exports go to Documents/Character Creator/Sound effects, on Android to
// the Asset Locker's folder (sound_export.dart; EXPORTS.md, "Sound
// effects"). Nothing is rendered until a sound is played or exported.
import 'dart:async';
import 'dart:math' as math;

import 'package:app_shell/app_shell.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pad_input/pad_input.dart';
import 'package:sfx_kit/sfx_kit.dart' as kit;

import '../game_pack/game_pack_page.dart' show PackPlace;
import '../pad_core.dart';
import '../saves.dart' show PickFrame;
import '../sfx.dart' show Sfx;
import '../text_entry.dart';
import '../theme.dart';
import '../widgets.dart' show compactUi;
import 'sound_export.dart';
import 'sound_player.dart';

/// Shows the Sound effects screen ([pad]: the controller's kind, null for
/// a mouse or fingers). The menu's music ([sfx]) waits while it is open.
Future<void> openSounds(BuildContext context, {PadKind? pad, Sfx? sfx}) async {
  sfx?.hush(true);
  try {
    await showDialog<void>(
      context: context,
      builder: (context) => Theme(
        data: Cc.theme(),
        child: SoundsPage(pad: pad),
      ),
    );
  } finally {
    sfx?.hush(false);
  }
}

/// The groups' tabs, in the library's order.
const soundGroupNames = <String, String>{
  'ui': 'Menus',
  'battle': 'Battle',
  'magic': 'Magic',
  'step': 'Footsteps',
  'body': 'Body',
  'world': 'Doors and machines',
  'creature': 'Monsters and animals',
  'place': 'Weather and places',
  'board': 'Boards',
  'car': 'Cars',
  'thing': 'Things',
  'scrap': 'Junkyard monsters',
  'voice': 'People',
  'kit': 'Game kits',
};

const _words = {
  'gameboy': 'Game Boy',
  'nes': 'NES',
  'c64': 'C64',
  'fm': 'FM',
  'amiga': 'Amiga',
  'snes': 'SNES',
  'adlib': 'AdLib',
};

/// A sound's name in plain words (`ui_nes_confirm`: NES confirm).
String soundLabel(kit.Sfx s) {
  final t = [for (final w in s.name.split('_').skip(1)) _words[w] ?? w]
      .join(' ');
  return '${t[0].toUpperCase()}${t.substring(1)}';
}

/// Whether [s] has every word of [query] in its name, its group or what
/// it is for.
bool soundMatches(kit.Sfx s, String query) {
  final text =
      '${s.name.replaceAll('_', ' ')} ${soundLabel(s)} ${s.about} '
              '${soundGroupNames[s.group]}'
          .toLowerCase();
  return query
      .toLowerCase()
      .split(RegExp(r'[\s_]+'))
      .where((w) => w.isNotEmpty)
      .every(text.contains);
}

/// The knobs, by name.
const knobNames = ['Pitch', 'Size', 'Length'];

/// What a knob can be turned to (1: as made).
const knobSteps = [
  0.5, 0.6, 0.7, 0.8, 0.9, 1.0, 1.1, 1.25, 1.5, 1.75, 2.0, //
];

/// The knobs that do something on [s]. (None on a loop: a changed one may
/// no longer join its own start, and a game plays a loop faster or slower
/// itself. Some car sounds keep their pitch.)
List<int> knobsOf(kit.Sfx s) => s.loop
    ? const []
    : s.tags.containsKey('fixedPitch')
    ? const [1, 2]
    : const [0, 1, 2];

class SoundsPage extends StatefulWidget {
  const SoundsPage({super.key, this.pad, this.player, this.place});
  final PadKind? pad;

  /// What plays the sounds (tests: their own).
  final SoundPlayer? player;

  /// Where exports go (null: [defaultSoundsPlace]).
  final Future<PackPlace?> Function()? place;

  @override
  State<SoundsPage> createState() => SoundsPageState();
}

class SoundsPageState extends State<SoundsPage> {
  static final _groups = [
    for (final g in soundGroupNames.keys)
      (
        g,
        [
          for (final s in kit.allSfx)
            if (s.group == g) s,
        ],
      ),
  ];

  /// What was asked for in Find ('': nothing), and what it found: the
  /// first tab while there is any.
  String query = '';
  List<kit.Sfx> _found = const [];

  int tab = 0, at = 0, take = 0;

  /// The knobs, as [knobSteps] (in the order of [knobNames]).
  final turned = [1.0, 1.0, 1.0];

  /// A controller or keyboard is on the knobs: which (null: the list).
  int? knobAt;

  /// What is playing (its [_key]), and what went wrong if it could not.
  String? _playing;
  String _trouble = '';

  late final SoundPlayer _player = widget.player ?? SoundPlayer();
  final _exports = SoundExports.instance;
  final _made = <String, Uint8List>{};
  int _asked = 0;
  Timer? _end, _soon;
  final _scroll = ScrollController();
  final _node = FocusNode(debugLabel: 'sounds');
  late final AppLifecycleListener _life;

  List<kit.Sfx> get shown => query.isEmpty
      ? _groups[tab].$2
      : tab == 0
      ? _found
      : _groups[tab - 1].$2;

  List<String> get _tabs => [
    if (query.isNotEmpty) 'Found: $query',
    for (final (g, _) in _groups) soundGroupNames[g]!,
  ];

  /// The one picked (null: Find found nothing).
  kit.Sfx? get selected => at < shown.length ? shown[at] : null;

  SoundKnobs get knobs =>
      (pitch: turned[0], size: turned[1], length: turned[2]);

  bool get playing => _playing != null;

  String _key(kit.Sfx s) => '${s.name}/$take/$turned';

  @override
  void initState() {
    super.initState();
    _exports.addListener(_changed);
    _life = AppLifecycleListener(onHide: stop);
  }

  @override
  void dispose() {
    _life.dispose();
    _exports.removeListener(_changed);
    _end?.cancel();
    _soon?.cancel();
    _player.stop();
    _scroll.dispose();
    _node.dispose();
    super.dispose();
  }

  void _changed() {
    if (mounted) setState(() {});
  }

  // --------------------------------------------------------------- play

  /// Plays the one picked from its start (a loop that is playing stops).
  Future<void> play() async {
    final s = selected;
    if (s == null) return;
    final key = _key(s);
    if (s.loop && _playing == key) return stop();
    stop();
    final mine = _asked;
    setState(() {
      _playing = key;
      _trouble = '';
    });
    try {
      final wav = _made[key] ??= await runInBackground(soundPreviewJob, (
        s.name,
        take,
        knobs,
      ));
      // (The last few are kept: takes are gone back and forth between.)
      while (_made.length > 12) {
        _made.remove(_made.keys.first);
      }
      if (!mounted || mine != _asked) return;
      await _player.play(wav, loop: s.loop);
      if (!mounted || mine != _asked || s.loop) return;
      final seconds =
          (wav.length - 44) / (kit.sampleRate * 2 * (s.stereo ? 2 : 1));
      _end = Timer(Duration(milliseconds: (seconds * 1000).round() + 60), () {
        if (mounted) setState(() => _playing = null);
      });
    } catch (e) {
      if (!mounted || mine != _asked) return;
      setState(() {
        _playing = null;
        _trouble = 'Could not play: $e';
      });
    }
  }

  void stop() {
    _asked++;
    _end?.cancel();
    _soon?.cancel();
    _player.stop();
    if (_playing != null && mounted) setState(() => _playing = null);
  }

  /// Plays once the buttons rest: a knob held down turns first.
  void _playSoon() {
    stop();
    _soon = Timer(const Duration(milliseconds: 220), () => unawaited(play()));
  }

  // --------------------------------------------------------------- pick

  void select(int t, int i) {
    final n = _tabs.length;
    stop();
    setState(() {
      tab = (t % n + n) % n;
      at = math.max(0, math.min(i, shown.length - 1));
      take = 0;
      turned.fillRange(0, 3, 1.0);
      knobAt = null;
      _trouble = '';
    });
    _reveal();
  }

  void _reveal() => WidgetsBinding.instance.addPostFrameCallback((_) {
    if (!mounted || !_scroll.hasClients) return;
    final h = _rowHeight;
    final top = at * h, view = _scroll.position.viewportDimension;
    if (top < _scroll.offset) {
      _scroll.jumpTo(top);
    } else if (top + h > _scroll.offset + view) {
      _scroll.jumpTo(top + h - view);
    }
  });

  double get _rowHeight =>
      widget.pad == null ? 44 : (compactUi(context) ? 34 : 44);

  void setTake(int t) {
    final n = selected?.variations ?? 1;
    if (n < 2) return;
    setState(() => take = (t % n + n) % n);
    _playSoon();
  }

  /// Turns knob [k] one step.
  void turn(int k, int step) {
    final to = knobSteps.indexOf(turned[k]) + step;
    if (to < 0 || to >= knobSteps.length) return;
    setState(() => turned[k] = knobSteps[to]);
    _playSoon();
  }

  /// Asks for a word and shows every sound that has it (nothing: the
  /// groups again).
  Future<void> find() async {
    final q = await askText(
      context,
      title: 'Find a sound',
      initial: query,
      pad: widget.pad,
    );
    if (q == null || !mounted) return;
    setFind(q);
  }

  void setFind(String q) {
    // (Back to the groups: to the one the sound picked is in.)
    final was = selected;
    query = q.trim();
    _found = query.isEmpty
        ? const []
        : [
            for (final s in kit.allSfx)
              if (soundMatches(s, query)) s,
          ];
    if (query.isEmpty && was != null) {
      final g = _groups.indexWhere((e) => e.$1 == was.group);
      return select(g, _groups[g].$2.indexOf(was));
    }
    select(0, 0);
  }

  // ------------------------------------------------------------- export

  Future<void> _export(
    List<kit.Sfx> list,
    String what, {
    SoundKnobs knobs = plainKnobs,
  }) {
    final locker = Shell.of(context).locker;
    return _exports.run(
      widget.place ?? () => defaultSoundsPlace(locker),
      list,
      what,
      knobs: knobs,
    );
  }

  /// The one picked, every take, with its knobs as they are turned.
  Future<void> exportSelected() async {
    final s = selected;
    if (s != null) await _export([s], soundLabel(s), knobs: knobs);
  }

  /// The group on show (or what Find found), as made.
  Future<void> exportGroup() async {
    if (shown.isNotEmpty) await _export(shown, _tabs[tab]);
  }

  Future<void> exportAll() => _export(kit.allSfx, 'all sounds');

  static String _count(List<kit.Sfx> l) {
    final n = l.fold(0, (n, s) => n + s.variations);
    return '$n ${n == 1 ? 'file' : 'files'}';
  }

  /// The three exports, to pick from with a controller or keys.
  Future<void> askExport() async {
    final s = selected;
    if (s == null || _exports.busy) return;
    final pick = await showDialog<int>(
      context: context,
      builder: (context) => Theme(
        data: Cc.theme(),
        child: PadScope(
          focusFirst: true,
          child: SimpleDialog(
            title: Text('EXPORT', style: Cc.head(20, color: Cc.amber)),
            children: [
              for (final (i, t) in [
                '${soundLabel(s)} (${_count([s])})',
                '${_tabs[tab]} (${_count(shown)})',
                'All sounds (${_count(kit.allSfx)})',
              ].indexed)
                SimpleDialogOption(
                  key: ValueKey('soundExport$i'),
                  onPressed: () => Navigator.pop(context, i),
                  child: Text(t, style: Cc.label(17)),
                ),
            ],
          ),
        ),
      ),
    );
    if (!mounted) return;
    switch (pick) {
      case 0:
        await exportSelected();
      case 1:
        await exportGroup();
      case 2:
        await exportAll();
    }
  }

  // -------------------------------------------------------------- input

  bool _onPad(PadButton b) {
    final knobs = selected == null ? const <int>[] : knobsOf(selected!);
    if (knobAt case final k?) {
      final i = knobs.indexOf(k);
      switch (b) {
        case PadButton.up:
          setState(() => knobAt = knobs[math.max(0, i - 1)]);
          return true;
        case PadButton.down:
          setState(() => knobAt = knobs[math.min(knobs.length - 1, i + 1)]);
          return true;
        case PadButton.left:
          turn(k, -1);
          return true;
        case PadButton.right:
          turn(k, 1);
          return true;
        case PadButton.north:
        case PadButton.east:
          setState(() => knobAt = null);
          return true;
        default:
          break;
      }
    }
    switch (b) {
      case PadButton.l1:
        select(tab - 1, 0);
      case PadButton.r1:
        select(tab + 1, 0);
      case PadButton.up:
        select(tab, at - 1);
      case PadButton.down:
        select(tab, at + 1);
      case PadButton.left:
        setTake(take - 1);
      case PadButton.right:
        setTake(take + 1);
      case PadButton.south:
        unawaited(play());
      case PadButton.west:
        unawaited(askExport());
      case PadButton.north:
        if (knobs.isNotEmpty) setState(() => knobAt = knobs.first);
      case PadButton.select:
        unawaited(find());
      default:
        return false;
    }
    return true;
  }

  static final _keys = {
    LogicalKeyboardKey.arrowUp: PadButton.up,
    LogicalKeyboardKey.arrowDown: PadButton.down,
    LogicalKeyboardKey.arrowLeft: PadButton.left,
    LogicalKeyboardKey.arrowRight: PadButton.right,
    LogicalKeyboardKey.pageUp: PadButton.l1,
    LogicalKeyboardKey.pageDown: PadButton.r1,
    LogicalKeyboardKey.enter: PadButton.south,
    LogicalKeyboardKey.numpadEnter: PadButton.south,
    LogicalKeyboardKey.space: PadButton.south,
    LogicalKeyboardKey.keyE: PadButton.west,
    LogicalKeyboardKey.keyK: PadButton.north,
    LogicalKeyboardKey.keyF: PadButton.select,
  };

  KeyEventResult _onKey(FocusNode node, KeyEvent e) {
    final b = _keys[e.logicalKey];
    // (A button reached with Tab keeps its own Enter and Space.)
    if (b == null || (b == PadButton.south && !node.hasPrimaryFocus)) {
      return KeyEventResult.ignored;
    }
    // (Android's arrow keys are the controller's d-pad: PadScope has them.)
    if (b.isDirection && defaultTargetPlatform == TargetPlatform.android) {
      return KeyEventResult.ignored;
    }
    if (e is KeyDownEvent || (e is KeyRepeatEvent && b.isDirection)) _onPad(b);
    return KeyEventResult.handled;
  }

  // -------------------------------------------------------------- build

  @override
  Widget build(BuildContext context) {
    final big = !compactUi(context);
    final pad = widget.pad;
    final list = shown;
    final s = selected;
    final rows = list.isEmpty
        ? Center(
            child: Text(
              'No sound has "$query"',
              style: Cc.label(big ? 18 : 14, color: Cc.dim),
              textAlign: TextAlign.center,
            ),
          )
        : ListView.builder(
            key: const Key('soundList'),
            controller: _scroll,
            itemExtent: _rowHeight,
            itemCount: list.length,
            itemBuilder: (context, i) => _SoundRow(
              key: ValueKey('sound ${list[i].name}'),
              sound: list[i],
              on: i == at,
              big: big,
              // (A tap picks it and plays it; again: from the start.)
              onTap: () {
                if (i != at) select(tab, i);
                unawaited(play());
              },
            ),
          );
    final detail = _detail(s, big);
    return PadScope(
      autofocus: false,
      onButton: _onPad,
      child: Focus(
        focusNode: _node,
        autofocus: true,
        onKeyEvent: _onKey,
        child: PickFrame(
          title: 'SOUND EFFECTS',
          pad: pad,
          tabs: _tabs,
          tab: tab,
          onTab: (t) => select(t, 0),
          prompts: knobAt != null
              ? const [
                  (PadButton.south, 'Play'),
                  (PadButton.west, 'Export'),
                  (PadButton.east, 'Back to the list'),
                ]
              : [
                  (PadButton.south, _loopOn(s) ? 'Stop' : 'Play'),
                  (PadButton.west, 'Export'),
                  if (s != null && knobsOf(s).isNotEmpty)
                    (PadButton.north, 'Change'),
                  (PadButton.select, 'Find'),
                  (PadButton.east, 'Close'),
                ],
          child: LayoutBuilder(
            builder: (context, box) {
              // (A phone held upright: the list over the sound.)
              if (box.maxWidth < 560 && box.maxHeight > box.maxWidth) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(child: rows),
                    Container(
                      height: 2,
                      color: Cc.line,
                      margin: const EdgeInsets.symmetric(vertical: 6),
                    ),
                    // (Always as high, or the list would jump about.)
                    SizedBox(height: box.maxHeight * 0.55, child: detail),
                  ],
                );
              }
              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(width: big ? 340 : 180, child: rows),
                  const SizedBox(width: 12),
                  Expanded(child: detail),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  bool _loopOn(kit.Sfx? s) => s != null && s.loop && _playing == _key(s);

  Widget _detail(kit.Sfx? s, bool big) {
    final buttons = widget.pad == null;
    final small = Cc.label(big ? 17 : 13, color: Cc.dim);
    final busy = _exports.busy;
    final gap = SizedBox(height: big ? 12 : 6);
    final about = SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (s != null) ...[
            Text(soundLabel(s), style: Cc.head(big ? 24 : 17, color: Cc.amber)),
            Text(s.about, style: Cc.label(big ? 18 : 14)),
            gap,
          ],
          Wrap(
            spacing: 8,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              if (buttons && s != null)
                FilledButton.icon(
                  key: const Key('soundPlay'),
                  onPressed: () => unawaited(play()),
                  icon: Icon(
                    _loopOn(s) ? Icons.stop : Icons.play_arrow_rounded,
                  ),
                  label: Text(_loopOn(s) ? 'Stop' : 'Play'),
                ),
              if (buttons)
                OutlinedButton.icon(
                  key: const Key('soundFind'),
                  onPressed: () => unawaited(find()),
                  icon: const Icon(Icons.search),
                  label: const Text('Find'),
                ),
              if (buttons && query.isNotEmpty)
                OutlinedButton(
                  key: const Key('soundFindOff'),
                  onPressed: () => setFind(''),
                  child: const Text('Show all'),
                ),
            ],
          ),
          if (s != null) ...[
            if (s.variations > 1) ...[
              if (buttons) gap,
              Wrap(
                spacing: 6,
                runSpacing: 6,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text('Take', style: small),
                  for (var i = 0; i < s.variations; i++)
                    _Chip(
                      key: ValueKey('take$i'),
                      label: '${i + 1}',
                      on: i == take,
                      big: big,
                      onTap: () => setTake(i),
                    ),
                ],
              ),
            ],
          ],
          if (buttons) ...[
            gap,
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                if (s != null)
                  FilledButton(
                    key: const Key('exportOne'),
                    onPressed: busy ? null : exportSelected,
                    child: const Text('Export this'),
                  ),
                if (shown.isNotEmpty)
                  OutlinedButton(
                    key: const Key('exportGroup'),
                    onPressed: busy ? null : exportGroup,
                    child: Text(
                      query.isNotEmpty && tab == 0
                          ? 'Export found (${shown.length})'
                          : 'Export ${_tabs[tab]}',
                    ),
                  ),
                OutlinedButton(
                  key: const Key('exportAll'),
                  onPressed: busy ? null : exportAll,
                  child: const Text('Export all'),
                ),
              ],
            ),
          ],
          if (s != null) ...[
            gap,
            if (s.loop)
              Text('A loop: it goes round without a join.', style: small),
            for (final k in knobsOf(s)) _knob(k, big, small),
          ],
        ],
      ),
    );
    // (How an export goes stays in sight under what scrolls.)
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(child: about),
        const SizedBox(height: 6),
        if (busy) LinearProgressIndicator(value: _exports.progress),
        Text(
          _trouble.isNotEmpty
              ? _trouble
              : _exports.message.isNotEmpty
              ? _exports.message
              : 'Saves to $soundsShown',
          key: const Key('soundMessage'),
          style: small,
          maxLines: 3,
          overflow: TextOverflow.ellipsis,
        ),
      ],
    );
  }

  Widget _knob(int k, bool big, TextStyle small) {
    final v = turned[k], i = knobSteps.indexOf(v);
    final on = knobAt == k;
    Widget step(int d, IconData icon) => IconButton(
      key: ValueKey('knob$k${d < 0 ? '-' : '+'}'),
      tooltip: '${knobNames[k]} ${d < 0 ? 'down' : 'up'}',
      visualDensity: VisualDensity.compact,
      onPressed: i + d < 0 || i + d >= knobSteps.length
          ? null
          : () => turn(k, d),
      icon: Icon(icon),
    );
    return Container(
      decoration: BoxDecoration(
        color: on ? Cc.line : null,
        border: Border(
          left: BorderSide(color: on ? Cc.amber : Colors.transparent, width: 4),
        ),
      ),
      padding: const EdgeInsets.only(left: 4),
      child: Row(
        children: [
          SizedBox(
            width: big ? 70 : 52,
            child: Text(knobNames[k], style: small),
          ),
          if (widget.pad == null) step(-1, Icons.remove),
          SizedBox(
            width: 52,
            child: Text(
              '${(v * 100).round()}%',
              textAlign: TextAlign.center,
              style: Cc.label(
                big ? 18 : 14,
                color: on || v != 1 ? Cc.amber : Cc.text,
              ),
            ),
          ),
          if (widget.pad == null) step(1, Icons.add),
        ],
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip({
    super.key,
    required this.label,
    required this.on,
    required this.big,
    required this.onTap,
  });
  final String label;
  final bool on, big;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    child: Container(
      width: big ? 40 : 34,
      height: big ? 40 : 34,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        border: Border.all(color: on ? Cc.amber : Cc.line, width: on ? 3 : 1),
      ),
      child: Text(
        label,
        style: Cc.label(big ? 18 : 14, color: on ? Cc.amber : Cc.text),
      ),
    ),
  );
}

class _SoundRow extends StatelessWidget {
  const _SoundRow({
    super.key,
    required this.sound,
    required this.on,
    required this.big,
    required this.onTap,
  });
  final kit.Sfx sound;
  final bool on, big;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => InkWell(
    // (The page's own keys pick and play: the list is not walked by focus.)
    canRequestFocus: false,
    onTap: onTap,
    child: Container(
      alignment: Alignment.centerLeft,
      padding: const EdgeInsets.symmetric(horizontal: 10),
      decoration: BoxDecoration(
        color: on ? Cc.line : null,
        border: Border(
          left: BorderSide(color: on ? Cc.amber : Colors.transparent, width: 4),
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              soundLabel(sound),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Cc.label(big ? 20 : 15, color: on ? Cc.amber : Cc.text),
            ),
          ),
          if (sound.loop)
            Icon(Icons.repeat, size: big ? 18 : 14, color: Cc.dim),
        ],
      ),
    ),
  );
}
