// The instrument's one screen: the sound's name and menu on top, the
// pages of controls in the middle, the keys underneath.
import 'dart:async';

import 'package:app_shell/app_shell.dart';
import 'package:audio_kit/audio_kit.dart' show MicRecorder, pianoKeys;
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../controller.dart';
import '../midi/midi.dart';
import '../output.dart';
import 'look.dart';
import 'blend_panel.dart';
import 'layers_panel.dart';
import 'links_panel.dart';
import 'pages.dart';
import 'play_strip.dart';
import 'recording_card.dart';
import 'sound_menu.dart';
import 'steps_panel.dart';
import 'watch.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key, this.controller, this.recorder, this.midi});

  /// The instrument (tests pass one with a silent output).
  final SynthController? controller;
  final MicRecorder? recorder;

  /// Where keyboards are plugged in, when not this device itself.
  final MidiSource? midi;

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  static final _theme = Look.theme();

  SynthController? _made;
  MidiKeyboards? _midi;
  String _page = 'main';
  final _typing = <LogicalKeyboardKey, int>{};

  SynthController get _c => widget.controller ?? _made!;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (widget.controller == null && _made == null) {
      _made = SynthController(
        output: LiveOutput(),
        storage: Shell.of(context).storage,
      );
      unawaited(_start(_made!));
    }
    if (_midi != null) return;
    final midi =
        widget.midi ?? (widget.controller == null ? MidiSource.here() : null);
    if (midi == null) return;
    // Once this frame is done: it may find one at once.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _midi != null) return;
      try {
        _midi = MidiKeyboards(_c, midi);
        _c.addListener(_plugged);
        _plugged();
      } catch (e) {
        Breadcrumbs.note('no keyboards: $e');
      }
    });
  }

  int _keyboards = 0;

  /// Says so when a keyboard is plugged in.
  void _plugged() {
    final all = _c.keyboards, more = all.length > _keyboards;
    _keyboards = all.length;
    if (!more || !mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text('${all.last} is ready to play')));
  }

  Future<void> _start(SynthController c) async {
    try {
      await c.init();
    } catch (e) {
      Breadcrumbs.note('sound did not start: $e');
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('The sound could not start: $e')));
    }
  }

  @override
  void dispose() {
    if (_midi != null) _c.removeListener(_plugged);
    _midi?.dispose();
    _made?.dispose();
    super.dispose();
  }

  /// A computer's keyboard plays an octave and a bit: A is C, W is C#...
  KeyEventResult _onKey(FocusNode node, KeyEvent e) {
    if (e is KeyUpEvent) {
      final note = _typing.remove(e.logicalKey);
      if (note == null) return KeyEventResult.ignored;
      _c.release(note);
      return KeyEventResult.handled;
    }
    if (e is! KeyDownEvent) return KeyEventResult.ignored;
    final keys = HardwareKeyboard.instance;
    if (keys.isControlPressed || keys.isMetaPressed || keys.isAltPressed) {
      return KeyEventResult.ignored;
    }
    final label = e.logicalKey.keyLabel.toUpperCase();
    final at = label.length == 1 ? pianoKeys.indexOf(label) : -1;
    if (at < 0) return KeyEventResult.ignored;
    final note = baseNoteFor(_c.octave) + at;
    _typing[e.logicalKey] = note;
    _c.press(note);
    return KeyEventResult.handled;
  }

  Widget _topBar(BuildContext context) {
    final c = _c;
    IconButton button(
      String key,
      String tip,
      IconData icon,
      VoidCallback? onTap,
    ) => IconButton(
      key: ValueKey(key),
      tooltip: tip,
      icon: Icon(icon),
      onPressed: onTap,
    );
    return Container(
      decoration: const BoxDecoration(
        color: Look.bar,
        border: Border(bottom: BorderSide(color: Look.line)),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: IconButtonTheme(
        data: IconButtonThemeData(
          style: IconButton.styleFrom(
            visualDensity: VisualDensity.compact,
            foregroundColor: Look.text,
            disabledForegroundColor: Look.faint,
          ),
        ),
        child: Row(
          children: [
            button(
              'menu',
              'Sounds: new, open, save',
              Icons.menu_rounded,
              () => showSoundMenu(context, c),
            ),
            Expanded(
              child: InkWell(
                key: const ValueKey('sound-name'),
                borderRadius: BorderRadius.circular(8),
                onTap: () => SoundActions(context, c).rename(),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 6,
                  ),
                  child: Watch<String>(
                    on: c,
                    pick: () => c.patch.name,
                    builder: (context, name) => Text(
                      name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 0.2,
                      ),
                    ),
                  ),
                ),
              ),
            ),
            SoundSwitch(c: c),
            Watch<bool>(
              on: c,
              pick: () => c.canUndo,
              builder: (context, can) => button(
                'undo',
                'Undo',
                Icons.undo_rounded,
                can ? c.undo : null,
              ),
            ),
            ...shellActions(context),
          ],
        ),
      ),
    );
  }

  Widget _tab(SynthPage p, {required bool rail}) {
    final on = p.id == _page;
    final text = Text(
      p.title.toUpperCase(),
      maxLines: 1,
      style: Look.heading.copyWith(color: on ? p.color : Look.dim),
    );
    final mark = AnimatedContainer(
      duration: const Duration(milliseconds: 140),
      width: rail ? 3 : null,
      height: rail ? 16 : 2,
      decoration: BoxDecoration(
        color: on ? p.color : Colors.transparent,
        borderRadius: BorderRadius.circular(2),
      ),
    );
    return Semantics(
      button: true,
      selected: on,
      child: Builder(
        builder: (context) => InkWell(
          key: ValueKey('tab:${p.id}'),
          onTap: () {
            setState(() => _page = p.id);
            // Brings a tab at the edge of the strip fully into view.
            Scrollable.ensureVisible(
              context,
              alignment: 0.5,
              duration: const Duration(milliseconds: 220),
              curve: Curves.easeOut,
            );
          },
          child: rail
              ? Padding(
                  padding: const EdgeInsets.fromLTRB(8, 6, 8, 6),
                  child: Row(
                    children: [
                      mark,
                      const SizedBox(width: 8),
                      Expanded(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerLeft,
                          child: text,
                        ),
                      ),
                    ],
                  ),
                )
              : IntrinsicWidth(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(12, 10, 12, 7),
                        child: text,
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                        child: mark,
                      ),
                    ],
                  ),
                ),
        ),
      ),
    );
  }

  Widget _tabs({required bool rail}) => Material(
    color: Look.bar,
    child: rail
        ? SizedBox(
            width: 116,
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [for (final p in synthPages) _tab(p, rail: true)],
              ),
            ),
          )
        : SizedBox(
            width: double.infinity,
            child: SingleChildScrollView(
              key: const ValueKey('tabs'),
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Row(
                children: [for (final p in synthPages) _tab(p, rail: false)],
              ),
            ),
          ),
  );

  @override
  Widget build(BuildContext context) {
    final c = _c;
    return Theme(
      data: _theme,
      child: Builder(
        builder: (context) => Scaffold(
          resizeToAvoidBottomInset: false,
          body: SafeArea(
            child: Focus(
              autofocus: true,
              onKeyEvent: _onKey,
              onFocusChange: (here) {
                // A key let go while a window is open never says so here.
                if (here) return;
                _typing.values.toList().forEach(_c.release);
                _typing.clear();
              },
              child: DefaultTextStyle.merge(
                style: const TextStyle(color: Look.text),
                child: LayoutBuilder(
                  builder: (context, box) {
                    final short = box.maxHeight < 520;
                    final rail = short && box.maxWidth >= 700;
                    final page = KeyedSubtree(
                      key: ValueKey(_page),
                      child: ModulePage(
                        c: c,
                        page: _page,
                        short: short,
                        lead: switch (_page) {
                          'rec' => RecordingCard(
                            c: c,
                            recorder: widget.recorder,
                          ),
                          'links' => LinksPanel(c: c),
                          'steps' => StepsPanel(c: c),
                          'blend' => BlendPanel(c: c),
                          'layers' => LayersPanel(c: c),
                          _ => null,
                        },
                      ),
                    );
                    return Column(
                      children: [
                        _topBar(context),
                        if (!rail) _tabs(rail: false),
                        if (!rail) const Divider(height: 1),
                        Expanded(
                          child: rail
                              ? Row(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    _tabs(rail: true),
                                    const VerticalDivider(width: 1),
                                    Expanded(child: page),
                                  ],
                                )
                              : page,
                        ),
                        PlayStrip(c: c, short: short),
                      ],
                    );
                  },
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
