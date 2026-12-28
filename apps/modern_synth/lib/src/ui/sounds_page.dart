// The ready sounds: found by kind or by a word, heard with a tap and played
// on the keys below. Also where a second sound or a layer is chosen.
import 'dart:async';
import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:synth_engine/synth_engine.dart';

import '../controller.dart';
import 'look.dart';
import 'play_strip.dart';

/// A sound that comes with the instrument.
class ReadySound {
  const ReadySound(this.id, this.name, this.kind, this.about);

  final String id, name, kind, about;

  static const home = 'packages/synth_engine/sounds/';

  /// All of them, in the order of [soundKinds].
  static Future<List<ReadySound>> all() async => [
    for (final s in jsonDecode(
      await rootBundle.loadString('${home}sounds.json'),
    ) as List)
      ReadySound(
        s['id'] as String,
        s['name'] as String,
        s['kind'] as String,
        s['about'] as String,
      ),
  ];

  Future<Patch> read() async => Patch.fromText(
    await rootBundle.loadString('$home$id.synth.json'),
    problem: (_) {},
  );

  /// Whether every word of [text] is in its name, kind or description.
  bool has(String text) {
    final all = '$name $kind $about'.toLowerCase();
    return text
        .toLowerCase()
        .split(RegExp(r'\s+'))
        .every((w) => all.contains(w));
  }
}

/// Opens the ready sounds. [front] is the front of the rows' keys. With
/// [open], a tap opens the sound and plays it; without it a tap chooses the
/// sound, which is given back (or '' for one from the Locker).
Future<String?> showSounds(
  BuildContext context,
  SynthController c, {
  required String title,
  required String front,
  Future<bool> Function(String id)? open,
}) => Navigator.of(context).push(
  MaterialPageRoute<String>(
    builder: (_) => SoundsPage(c: c, title: title, front: front, open: open),
  ),
);

class SoundsPage extends StatefulWidget {
  const SoundsPage({
    super.key,
    required this.c,
    required this.title,
    required this.front,
    this.open,
  });

  final SynthController c;
  final String title, front;

  /// Opens a sound; whether it did.
  final Future<bool> Function(String id)? open;

  @override
  State<SoundsPage> createState() => _SoundsPageState();
}

class _SoundsPageState extends State<SoundsPage> {
  static final _theme = Look.theme();

  late final Future<List<ReadySound>> _all = ReadySound.all();
  final _text = TextEditingController();
  final _list = ScrollController();
  String? _kind;

  /// Only those with a star.
  bool _stars = false;

  /// The one opened here last.
  String? _id;
  bool _opening = false;

  @override
  void dispose() {
    // Not while the page is being taken down.
    scheduleMicrotask(widget.c.stopDemo);
    _text.dispose();
    _list.dispose();
    super.dispose();
  }

  void _show(VoidCallback change) {
    setState(change);
    if (_list.hasClients) _list.jumpTo(0);
  }

  Future<void> _tap(ReadySound s) async {
    final open = widget.open;
    if (open == null) return Navigator.pop(context, s.id);
    if (_opening) return;
    // The one that is open, untouched since: hear it again, or stop.
    if (_id == s.id && !widget.c.canUndo) {
      widget.c.demo ? widget.c.stopDemo() : widget.c.playDemo();
      return;
    }
    _opening = true;
    try {
      if (!await open(s.id) || !mounted) return;
      setState(() => _id = s.id);
      widget.c.playDemo();
    } finally {
      _opening = false;
    }
  }

  Widget _starChip(int many) => Padding(
    padding: const EdgeInsets.only(right: 6),
    child: ChoiceChip(
      key: const ValueKey('kind:stars'),
      avatar: Icon(
        _stars ? Icons.star_rounded : Icons.star_outline_rounded,
        color: Look.gold,
        size: 18,
      ),
      label: Text('$many'),
      tooltip: 'Only your favourites',
      labelStyle: const TextStyle(color: Look.text, fontSize: 13),
      selected: _stars,
      showCheckmark: false,
      backgroundColor: Look.well,
      selectedColor: Look.gold.withValues(alpha: 0.28),
      side: BorderSide(color: _stars ? Look.gold : Look.line),
      visualDensity: VisualDensity.compact,
      onSelected: (v) => _show(() => _stars = v),
    ),
  );

  Widget _chip(String? kind, int many) {
    final on = _kind == kind;
    return Padding(
      padding: const EdgeInsets.only(right: 6),
      child: ChoiceChip(
        key: ValueKey('kind:${kind ?? 'all'}'),
        label: Text('${kind ?? 'All'}  $many'),
        labelStyle: const TextStyle(color: Look.text, fontSize: 13),
        selected: on,
        showCheckmark: false,
        backgroundColor: Look.well,
        selectedColor: Look.gold.withValues(alpha: 0.28),
        side: BorderSide(color: on ? Look.gold : Look.line),
        visualDensity: VisualDensity.compact,
        onSelected: (_) => _show(() => _kind = on ? null : kind),
      ),
    );
  }

  Widget _row(ReadySound s) {
    final here = _id == s.id;
    return ListenableBuilder(
      listenable: widget.c,
      builder: (context, _) => ListTile(
        key: ValueKey('${widget.front}:${s.id}'),
        dense: true,
        selected: here,
        selectedTileColor: Look.gold.withValues(alpha: 0.12),
        leading: Icon(
          here && widget.c.demo ? Icons.stop_rounded : Icons.graphic_eq,
          color: Look.gold,
          size: 22,
        ),
        title: Text(
          s.name,
          style: const TextStyle(fontSize: 15, color: Look.text),
        ),
        subtitle: Text(
          s.about,
          style: const TextStyle(fontSize: 12.5, color: Look.dim),
        ),
        trailing: IconButton(
          key: ValueKey('star:${s.id}'),
          tooltip: widget.c.starred.contains(s.id)
              ? 'Take the star off'
              : 'Keep as a favourite',
          icon: Icon(
            widget.c.starred.contains(s.id)
                ? Icons.star_rounded
                : Icons.star_outline_rounded,
            color: widget.c.starred.contains(s.id) ? Look.gold : Look.dim,
            size: 22,
          ),
          onPressed: () {
            widget.c.star(s.id);
            setState(() {});
          },
        ),
        onTap: () => _tap(s),
      ),
    );
  }

  Widget _found(List<ReadySound> all) {
    final text = _text.text.trim();
    final named = [
      for (final s in all)
        if (text.isEmpty || s.has(text)) s,
    ];
    final stars = [
      for (final s in named)
        if (widget.c.starred.contains(s.id)) s,
    ];
    final by = _stars ? stars : named;
    final show = [
      for (final s in by)
        if (_kind == null || s.kind == _kind) s,
    ];
    return Column(
      children: [
        SizedBox(
          height: 46,
          child: ListView(
            key: const ValueKey('kinds'),
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            children: [
              _starChip(stars.length),
              _chip(null, by.length),
              for (final k in soundKinds)
                _chip(k, by.where((s) => s.kind == k).length),
            ],
          ),
        ),
        const Divider(height: 1),
        Expanded(
          child: show.isEmpty
              ? Center(
                  child: Text(
                    _stars && widget.c.starred.isEmpty
                        ? 'Tap the star beside a sound to keep it here'
                        : 'No sound like that',
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Look.dim),
                  ),
                )
              : ListView.builder(
                  key: const ValueKey('found'),
                  controller: _list,
                  padding: const EdgeInsets.only(bottom: 12),
                  itemCount: show.length,
                  itemBuilder: (_, i) => _row(show[i]),
                ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) => Theme(
    data: _theme,
    child: Scaffold(
      resizeToAvoidBottomInset: false,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, box) {
            final short = box.maxHeight < 520;
            final typing = MediaQuery.viewInsetsOf(context).bottom > 0;
            return Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(4, 4, 12, 2),
                  child: Row(
                    children: [
                      IconButton(
                        key: const ValueKey('sounds-back'),
                        tooltip: 'Back',
                        icon: const Icon(Icons.arrow_back),
                        onPressed: () => Navigator.pop(context),
                      ),
                      Expanded(
                        child: TextField(
                          key: const ValueKey('sounds-search'),
                          controller: _text,
                          style: const TextStyle(fontSize: 15),
                          textInputAction: TextInputAction.search,
                          decoration: InputDecoration(
                            isDense: true,
                            hintText: widget.title,
                            prefixIcon: const Icon(Icons.search, size: 20),
                            suffixIcon: _text.text.isEmpty
                                ? null
                                : IconButton(
                                    key: const ValueKey('sounds-clear'),
                                    tooltip: 'Clear',
                                    icon: const Icon(Icons.close, size: 18),
                                    onPressed: () => _show(_text.clear),
                                  ),
                            border: const OutlineInputBorder(),
                          ),
                          onChanged: (_) => _show(() {}),
                        ),
                      ),
                    ],
                  ),
                ),
                if (widget.open == null)
                  ListTile(
                    key: ValueKey('${widget.front}:locker'),
                    dense: true,
                    leading: const Icon(
                      Icons.folder_open,
                      color: Look.text,
                      size: 22,
                    ),
                    title: const Text(
                      'One of yours, from the Locker',
                      style: TextStyle(fontSize: 15),
                    ),
                    onTap: () => Navigator.pop(context, ''),
                  ),
                Expanded(
                  child: FutureBuilder(
                    future: _all,
                    builder: (context, got) => got.hasError
                        ? Center(child: Text('${got.error}'))
                        : got.hasData
                        ? _found(got.data!)
                        : const SizedBox(),
                  ),
                ),
                if (widget.open != null && !typing)
                  PlayStrip(c: widget.c, short: short),
              ],
            );
          },
        ),
      ),
    ),
  );
}
