// The Game UI screen: browse and export the game UI kit of
// packages/game_ui_kit (arrows, hands, buttons, prompts, numbers, icons,
// windows, bars, animations) in its themes. Opens from the Start menu.
// A controller: LB/RB flip the groups, up/down pick, left/right change
// the theme, A exports this one, X the group, Y the whole kit, B closes.
// Exports go to Documents/Character Creator/Game UI as `<name>.png`,
// `<name>.ui.json` and `<name>.pixelforge.json` (EXPORTS.md, "Game UI").
import 'dart:async';
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:app_shell/app_shell.dart';
import 'package:flutter/scheduler.dart';
import 'package:game_ui_kit/game_ui_kit.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pad_input/pad_input.dart';
import 'package:path/path.dart' as p;

import 'backdrops/backdrop.dart';
import 'exports.dart';
import 'pad_core.dart';
import 'saves.dart' show PickFrame;
import 'theme.dart';
import 'widgets.dart' show compactUi;

/// Shows the Game UI screen ([pad]: the controller's kind, null for a
/// mouse or fingers).
Future<void> openGameUi(BuildContext context, {PadKind? pad}) =>
    showDialog<void>(
      context: context,
      builder: (context) => Theme(
        data: Cc.theme(),
        child: GameUiPage(pad: pad),
      ),
    );

class _Pics {
  _Pics(this.images, this.piece);
  final List<ui.Image> images;
  final UiPiece piece;
}

class GameUiPage extends StatefulWidget {
  const GameUiPage({super.key, this.pad});
  final PadKind? pad;

  @override
  State<GameUiPage> createState() => GameUiPageState();
}

class GameUiPageState extends State<GameUiPage>
    with SingleTickerProviderStateMixin {
  int group = 0, at = 0, themeAt = 0;
  String message = '';
  bool busy = false;

  /// How many pieces the last export added to the Asset Locker.
  int lockerSaved = 0;

  final _byTheme = <String, List<UiPiece>>{};
  final _pics = <String, _Pics>{};
  final _loading = <String>{};
  final _time = ValueNotifier<double>(0);
  late final Ticker _ticker;
  final _scroll = ScrollController();
  double? _frozen;

  /// Holds the clock at [t] seconds (a picture of one moment, tests).
  @visibleForTesting
  void freezeAt(double t) => _time.value = _frozen = t;

  UiTheme get theme => uiThemes[themeAt];

  /// Every piece in the theme picked.
  List<UiPiece> get items => _byTheme[theme.id] ??= uiPieces(theme);

  List<UiPiece> get shown => [
    for (final i in items)
      if (i.group == uiGroups[group]) i,
  ];

  UiPiece get selected => shown[at];

  /// Whether the picture of the one picked is made (tests).
  @visibleForTesting
  bool get loaded => _pics.containsKey(selected.name);

  @override
  void initState() {
    super.initState();
    _ticker = createTicker((d) {
      if (_frozen == null) _time.value = d.inMicroseconds / 1e6;
    })..start();
    _want();
  }

  @override
  void dispose() {
    _ticker.dispose();
    _time.dispose();
    _scroll.dispose();
    for (final s in _pics.values) {
      for (final i in s.images) {
        i.dispose();
      }
    }
    super.dispose();
  }

  /// Starts making the pictures of the one picked.
  void _want() {
    final piece = selected;
    final key = piece.name;
    if (_pics.containsKey(key) || !_loading.add(key)) return;
    final demo = piece.demo;
    final images = List<ui.Image?>.filled(demo.length, null);
    var left = demo.length;
    for (final (k, f) in demo.indexed) {
      ui.decodeImageFromPixels(f.rgba, f.w, f.h, ui.PixelFormat.rgba8888, (
        img,
      ) {
        images[k] = img;
        if (--left > 0) return;
        _loading.remove(key);
        final all = images.cast<ui.Image>();
        if (!mounted) {
          for (final i in all) {
            i.dispose();
          }
          return;
        }
        setState(() => _pics[key] = _Pics(all, piece));
      });
    }
  }

  void _select(int g, int i) {
    setState(() {
      group = (g % uiGroups.length + uiGroups.length) % uiGroups.length;
      at = i.clamp(0, shown.length - 1);
    });
    _want();
    _reveal();
  }

  void setTheme(int step) {
    final id = selected.id;
    setState(() {
      themeAt = (themeAt + step) % uiThemes.length;
      // (The same piece in the new theme; the list is the same.)
      at = math.max(0, shown.indexWhere((p) => p.id == id));
    });
    _want();
  }

  void _reveal() => WidgetsBinding.instance.addPostFrameCallback((_) {
    if (!_scroll.hasClients) return;
    final h = _rowHeight;
    final top = at * h, view = _scroll.position.viewportDimension;
    if (top < _scroll.offset) {
      _scroll.jumpTo(top);
    } else if (top + h > _scroll.offset + view) {
      _scroll.jumpTo(top + h - view);
    }
  });

  double get _rowHeight => compactUi(context) ? 34 : 44;

  bool _onPad(PadButton b) {
    switch (b) {
      case PadButton.l1:
        _select(group - 1, 0);
      case PadButton.r1:
        _select(group + 1, 0);
      case PadButton.up:
        _select(group, math.max(0, at - 1));
      case PadButton.down:
        _select(group, at + 1);
      case PadButton.left:
        setTheme(uiThemes.length - 1);
      case PadButton.right:
        setTheme(1);
      case PadButton.south:
        unawaited(exportSelected());
      case PadButton.west:
        unawaited(exportGroup());
      case PadButton.north:
        unawaited(exportAll());
      default:
        return false;
    }
    return true;
  }

  // ------------------------------------------------------------ export

  /// Where the files go: Documents/Character Creator/Game UI.
  static Future<Directory> folder() async =>
      Directory(p.join((await Exports.folder()).path, 'Game UI'));

  /// Writes [list] into the folder; how many. One piece at a time is
  /// also kept in the Asset Locker (once per name).
  Future<int> exportList(List<UiPiece> list, {bool locker = false}) async {
    final shell = locker ? Shell.of(context).locker : null;
    final dir = await folder();
    await dir.create(recursive: true);
    final kept = shell != null && shell.ready
        ? {
            for (final a in await shell.list(type: AssetType.sprite))
              if (a.tags.contains('game ui')) a.name,
          }
        : null;
    var n = 0;
    for (final piece in list) {
      exportPiece(piece, dir.path);
      if (kept != null && kept.add(piece.name)) {
        await shell!.save(
          type: AssetType.sprite,
          name: piece.name,
          bytes: File(p.join(dir.path, '${piece.name}.png')).readAsBytesSync(),
          extension: 'png',
          tags: [
            'game ui',
            piece.group.toLowerCase(),
            if (piece.theme != null) piece.theme!.id,
            'character creator',
          ],
          extra: {'ui': piece.sidecar},
        );
        lockerSaved++;
      }
      n++;
      if (list.length > 1 && n % 10 == 0) {
        if (mounted) setState(() => message = 'Exporting $n of ${list.length}');
        // (A frame now and then, so the screen keeps up.)
        await Future<void>.delayed(Duration.zero);
      }
    }
    return n;
  }

  Future<void> _export(
    List<UiPiece> list,
    String what, {
    bool locker = false,
  }) async {
    if (busy) return;
    setState(() {
      busy = true;
      message = 'Exporting...';
    });
    String msg;
    lockerSaved = 0;
    try {
      final n = await exportList(list, locker: locker);
      msg =
          'Saved $what ($n) in Documents/${Exports.folderName}/Game UI'
          '${lockerSaved > 0 ? ' and the Asset Locker' : ''}';
    } catch (e) {
      msg = 'Could not export: $e';
    }
    if (!mounted) return;
    setState(() {
      busy = false;
      message = msg;
    });
  }

  Future<void> exportSelected() =>
      _export([selected], selected.name, locker: true);
  Future<void> exportGroup() =>
      _export(shown, '${uiGroups[group]}, ${theme.name}');

  /// The whole kit: every themed piece in every theme, the rest once.
  Future<void> exportAll() => _export(allUiPieces(), 'the whole kit');

  // ------------------------------------------------------------- build

  @override
  Widget build(BuildContext context) {
    final big = !compactUi(context);
    final pad = widget.pad;
    final list = shown;
    return PadScope(
      autofocus: false,
      onButton: _onPad,
      child: PickFrame(
        title: 'GAME UI',
        pad: pad,
        tabs: uiGroups,
        tab: group,
        onTab: (g) => _select(g, 0),
        prompts: [
          (PadButton.south, 'Export'),
          (PadButton.west, 'Group'),
          (PadButton.north, 'All'),
          (PadButton.east, 'Close'),
        ],
        child: Row(
          children: [
            SizedBox(
              width: big ? 300 : 170,
              child: ListView.builder(
                key: const Key('uiList'),
                controller: _scroll,
                itemExtent: _rowHeight,
                itemCount: list.length,
                itemBuilder: (context, i) => _Row(
                  key: ValueKey('ui ${list[i].id}'),
                  piece: list[i],
                  on: i == at,
                  big: big,
                  onTap: () => _select(group, i),
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(child: _preview(big, pad == null)),
          ],
        ),
      ),
    );
  }

  Widget _preview(bool big, bool buttons) {
    final s = selected;
    final frames = s.frames.length;
    final kind = switch (s.kind) {
      UiKind.animation =>
        '$frames frames, ${s.loop ? 'loops' : 'plays once and holds'}',
      UiKind.variants => s.frameNames!.join(', '),
      UiKind.glyphs => '${s.glyphs!.length} characters',
      UiKind.nineSlice =>
        '9-slice${s.frameNames != null ? ': ${s.frameNames!.join(', ')}' : ''}',
      UiKind.still => 'one picture',
    };
    final info = '${s.width} x ${s.height}, $kind';
    final backdrop = savedBackdrop(Shell.of(context).settings);
    final label = Cc.label(big ? 17 : 13, color: Cc.dim);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: ClipRect(
            child: CustomPaint(
              key: const Key('uiStage'),
              painter: _StagePainter(
                backdrop: backdrop,
                time: _time,
                pics: _pics[s.name],
                repaint: Listenable.merge([
                  _time,
                  BackdropCache.instance.changed,
                ]),
              ),
            ),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          s.name,
          style: Cc.head(big ? 22 : 16, color: Cc.amber),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        Text(
          s.about.isEmpty ? info : '${s.about}. $info',
          style: label,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),
        Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            runSpacing: 4,
            children: [
              Text('Theme', style: label),
              const SizedBox(width: 8),
              for (final (i, t) in uiThemes.indexed)
                GestureDetector(
                  key: ValueKey('theme ${t.id}'),
                  onTap: () => setTheme(
                    (i - themeAt + uiThemes.length) % uiThemes.length,
                  ),
                  child: Container(
                    width: big ? 34 : 24,
                    height: big ? 34 : 24,
                    margin: const EdgeInsets.only(right: 6),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Color(t.panel[0] | 0xFF000000),
                          Color(t.accent[1]),
                        ],
                      ),
                      border: Border.all(
                        color: i == themeAt ? Cc.amber : Cc.line,
                        width: i == themeAt ? 3 : 1,
                      ),
                    ),
                  ),
                ),
              if (big)
                Text(
                  s.theme == null ? '${theme.name} (own colours)' : theme.name,
                  style: label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
            ],
          ),
        ),
        if (buttons)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                FilledButton(
                  key: const Key('uiExportOne'),
                  onPressed: busy ? null : exportSelected,
                  child: const Text('Export this'),
                ),
                OutlinedButton(
                  key: const Key('uiExportGroup'),
                  onPressed: busy ? null : exportGroup,
                  child: Text('Export ${uiGroups[group]}'),
                ),
                OutlinedButton(
                  key: const Key('uiExportAll'),
                  onPressed: busy ? null : exportAll,
                  child: const Text('Export all'),
                ),
              ],
            ),
          ),
        Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Text(
            message.isEmpty
                ? 'Saves to Documents/${Exports.folderName}/Game UI'
                : message,
            key: const Key('uiMessage'),
            style: label,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({
    super.key,
    required this.piece,
    required this.on,
    required this.big,
    required this.onTap,
  });
  final UiPiece piece;
  final bool on, big;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => InkWell(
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
              piece.id.replaceAll('_', ' '),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Cc.label(big ? 20 : 15, color: on ? Cc.amber : Cc.text),
            ),
          ),
          if (piece.kind == UiKind.animation)
            Icon(Icons.play_arrow, size: big ? 18 : 14, color: Cc.dim),
        ],
      ),
    ),
  );
}

/// The backdrop, a dark plate, and the piece on it in whole-number
/// steps: an animation plays, other kinds show all their pictures.
class _StagePainter extends CustomPainter {
  _StagePainter({
    required this.backdrop,
    required this.time,
    required this.pics,
    required Listenable repaint,
  }) : super(repaint: repaint);
  final Backdrop backdrop;
  final ValueNotifier<double> time;
  final _Pics? pics;

  @override
  void paint(Canvas canvas, Size size) {
    paintBackdrop(canvas, size, backdrop, t: time.value);
    final s = pics;
    if (s == null) return;
    final piece = s.piece;
    final List<ui.Image> show;
    if (piece.kind == UiKind.animation) {
      final ms = piece.durationsMs!;
      final total = ms.fold(0, (a, b) => a + b) + (piece.loop ? 0 : 600);
      var t = (time.value * 1000).round() % total;
      var f = 0;
      while (f < ms.length - 1 && t >= ms[f]) {
        t -= ms[f];
        f++;
      }
      show = [s.images[f]];
    } else {
      show = s.images;
    }
    const gap = 6.0;
    final w = show.fold(0.0, (a, i) => a + i.width) + gap * (show.length - 1);
    final h = show.fold(0, (a, i) => math.max(a, i.height)).toDouble();
    final k = math
        .min((size.width - 24) / w, (size.height - 24) / h)
        .floorToDouble()
        .clamp(1.0, 10.0);
    final plate = Rect.fromCenter(
      center: size.center(Offset.zero),
      width: w * k + 24,
      height: h * k + 24,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(plate, const Radius.circular(6)),
      Paint()..color = const Color(0x8C101018),
    );
    var x = plate.left + 12;
    final paint = Paint()..filterQuality = FilterQuality.none;
    for (final img in show) {
      final r = Rect.fromLTWH(
        x,
        plate.top + 12 + (h - img.height) * k / 2,
        img.width * k,
        img.height * k,
      );
      canvas.drawImageRect(
        img,
        Rect.fromLTWH(0, 0, img.width.toDouble(), img.height.toDouble()),
        r,
        paint,
      );
      x += img.width * k + gap * k;
    }
  }

  @override
  bool shouldRepaint(_StagePainter old) =>
      old.backdrop != backdrop || old.pics != pics;
}
