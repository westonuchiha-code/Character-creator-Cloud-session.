import 'dart:async';
import 'dart:convert';
import 'dart:ui' as ui;

import 'package:engine3d/engine3d.dart' show imageFromArgb, releaseImage;
import 'package:flutter/services.dart';
import 'package:item_kit/item_kit.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pad_input/pad_input.dart';

import '../pad_core.dart';
import '../text_entry.dart';
import '../theme.dart';
import 'item_controller.dart';

/// Opens the book being made at its first pages: two facing pages, which
/// can be turned and written on. [pad]: the controller in use (its
/// buttons are shown, and the page is typed on its keyboard).
Future<void> openBookReader(
  BuildContext context,
  ItemController controller, {
  PadKind? pad,
}) => Navigator.of(context).push(
  PageRouteBuilder<void>(
    opaque: true,
    pageBuilder: (_, _, _) => BookReader(controller: controller, pad: pad),
    transitionsBuilder: (_, a, _, child) =>
        FadeTransition(opacity: a, child: child),
  ),
);

/// The Read view: the open book's pages as two facing pages (the
/// owner's paper tile in the book's page colour, the text in the book's
/// own font, page numbers). The d-pad moves between pages and turns at
/// the edge of a spread, the shoulder buttons turn a whole spread; A
/// writes on the page, Y puts in a blank page after it, X takes it out,
/// B or Start closes. Touch: tap a page to pick it (tap it again to
/// write), swipe to turn; the buttons along the foot do the rest. Every
/// change is one step of the creator's undo.
class BookReader extends StatefulWidget {
  const BookReader({super.key, required this.controller, this.pad});
  final ItemController controller;
  final PadKind? pad;

  @override
  State<BookReader> createState() => BookReaderState();
}

class BookReaderState extends State<BookReader> {
  ItemController get ctl => widget.controller;
  GameItemDesign get d => ctl.design;

  /// The page the cursor is on (0 first).
  int page = 0;
  bool _busy = false;

  /// Pictures of the pages on show, by page, with the design they were
  /// drawn from.
  final _images = <int, (String, ui.Image)>{};
  final _cut = <int, bool>{};

  /// How many times the pages were drawn: a drawing overtaken by a later
  /// one (pages turned fast) stops, or it would let go of the later
  /// one's pictures.
  int _drawn = 0;
  final _focus = FocusNode(debugLabel: 'book reader');

  int get count => bookPageCount(d);

  @override
  void initState() {
    super.initState();
    ctl.addListener(_changed);
    _draw();
  }

  @override
  void didUpdateWidget(BookReader oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller.removeListener(_changed);
      ctl.addListener(_changed);
      page = 0;
      _draw();
    }
  }

  @override
  void dispose() {
    ctl.removeListener(_changed);
    for (final (_, img) in _images.values) {
      releaseImage(img);
    }
    _focus.dispose();
    super.dispose();
  }

  void _changed() {
    if (!mounted) return;
    page = page.clamp(0, count - 1);
    _draw();
  }

  /// The design's look and the page's text: what a page's picture shows.
  String _key(int i) => jsonEncode([
    d.colors['bookPages'],
    d.part('bookFont'),
    d.part('bookType'),
    d.sliders,
    bookPageText(d, i),
  ]);

  Future<void> _draw() async {
    final turn = ++_drawn;
    final (l, r) = bookSpreadOf(d, page);
    for (final i in [l, r]) {
      final key = _key(i);
      if (_images[i]?.$1 == key) continue;
      final art = paintBookReaderPage(d, i, left: i == l);
      final img = await imageFromArgb(art.argb, art.width, art.height);
      if (!mounted || turn != _drawn) {
        releaseImage(img);
        return;
      }
      final old = _images[i];
      _images[i] = (key, img);
      _cut[i] = art.cut;
      if (old != null) releaseImage(old.$2);
    }
    // (Pages no longer on show are let go.)
    for (final i in _images.keys.toList()) {
      if (i != l && i != r) releaseImage(_images.remove(i)!.$2);
    }
    if (mounted) setState(() {});
  }

  // ------------------------------------------------------------ actions

  void go(int i) {
    final next = i.clamp(0, count - 1);
    if (next == page) return;
    setState(() => page = next);
    _draw();
  }

  /// Turns a whole spread ([dir] 1: on, -1: back).
  void turn(int dir) => go(page - page % 2 + 2 * dir);

  /// Moves the cursor one page across the spread as it is seen (on a
  /// manga the right page comes first).
  void step(int dir) {
    final rtl = bookSpreadOf(d, 0).$1 == 1;
    go(page + (rtl ? -dir : dir));
  }

  Future<void> edit() async {
    if (_busy) return;
    _busy = true;
    try {
      final w = await askText(
        context,
        title: 'Page ${page + 1}',
        initial: bookPageText(d, page),
        maxLength: bookPageMax,
        pad: widget.pad,
      );
      if (w != null && mounted) {
        ctl.set(withBookPage(d, page, w), group: 'page');
      }
    } finally {
      _busy = false;
      if (mounted) _focus.requestFocus();
    }
  }

  void addPage() {
    if (d.pages.length >= bookPagesMax) return;
    if (ctl.set(withPageInserted(d, page + 1))) go(page + 1);
  }

  void removePage() {
    if (page >= d.pages.length) return;
    ctl.set(withPageRemoved(d, page));
  }

  bool _onPad(PadButton b) {
    switch (b) {
      case PadButton.left:
        step(-1);
      case PadButton.right:
        step(1);
      case PadButton.up:
        go(0);
      case PadButton.down:
        go(count - 1);
      case PadButton.l1 || PadButton.l2:
        turn(-1);
      case PadButton.r1 || PadButton.r2:
        turn(1);
      case PadButton.south:
        edit();
      case PadButton.north:
        addPage();
      case PadButton.west:
        removePage();
      default:
        // (B and Start close it.)
        return false;
    }
    return true;
  }

  KeyEventResult _onKey(FocusNode node, KeyEvent e) {
    if (e is! KeyDownEvent && e is! KeyRepeatEvent) {
      return KeyEventResult.ignored;
    }
    if (isGameButtonKey(e.logicalKey)) return KeyEventResult.ignored;
    final b = switch (e.logicalKey) {
      LogicalKeyboardKey.arrowLeft => PadButton.left,
      LogicalKeyboardKey.arrowRight => PadButton.right,
      LogicalKeyboardKey.home => PadButton.up,
      LogicalKeyboardKey.end => PadButton.down,
      LogicalKeyboardKey.pageUp => PadButton.l1,
      LogicalKeyboardKey.pageDown => PadButton.r1,
      LogicalKeyboardKey.enter => PadButton.south,
      LogicalKeyboardKey.insert => PadButton.north,
      LogicalKeyboardKey.delete => PadButton.west,
      _ => null,
    };
    if (b != null) {
      if (e is KeyDownEvent || b.isDirection) _onPad(b);
      return KeyEventResult.handled;
    }
    if (e.logicalKey == LogicalKeyboardKey.escape && e is KeyDownEvent) {
      Navigator.of(context).maybePop();
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  // ------------------------------------------------------------ building

  Widget _page(int i, double w, double h) {
    final img = _images[i]?.$2;
    final on = i == page;
    return GestureDetector(
      key: Key('bookPage$i'),
      onTap: () => on ? edit() : go(i),
      child: Container(
        width: w,
        height: h,
        decoration: BoxDecoration(
          border: Border.all(
            color: on ? Cc.amber : Colors.transparent,
            width: 3,
          ),
        ),
        child: img == null
            ? const SizedBox()
            : RawImage(
                image: img,
                fit: BoxFit.fill,
                filterQuality: FilterQuality.none,
              ),
      ),
    );
  }

  Widget _button(
    String label,
    IconData icon,
    PadButton b,
    VoidCallback? run,
    double size,
  ) {
    final pad = widget.pad;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: TextButton(
        onPressed: run,
        style: TextButton.styleFrom(
          minimumSize: const Size(48, 48),
          foregroundColor: Cc.text,
          backgroundColor: Cc.panel,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (pad != null)
              PadGlyph(b, pad, size: size)
            else
              Icon(icon, size: size),
            const SizedBox(width: 6),
            Text(label, style: Cc.label(size * 0.7, color: Cc.text)),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final (l, r) = bookSpreadOf(d, page);
    // (The app's own fonts have no kana: such a title is shown by the
    // book's name.)
    final t = bookTitleOf(d);
    final title = t.runes.any((c) => c >= 0x3000) ? d.name : t;
    final cut = _cut[page] ?? false;
    final inBook = page < d.pages.length;
    return PadScope(
      onButton: _onPad,
      autofocus: false,
      child: Focus(
        focusNode: _focus,
        autofocus: true,
        onKeyEvent: _onKey,
        child: Scaffold(
          backgroundColor: Cc.ink,
          body: SafeArea(
            child: LayoutBuilder(
              builder: (context, box) {
                final small = box.maxHeight < 500 || box.maxWidth < 600;
                final glyph = small ? 18.0 : 26.0;
                final (pw, ph) = bookPageSize(d);
                // The spread as big as the screen lets it be.
                final room = Size(
                  box.maxWidth - 24,
                  box.maxHeight - (small ? 110 : 150),
                );
                final k = [
                  room.width / (2 * pw + 8),
                  room.height / ph,
                ].reduce((a, b) => a < b ? a : b);
                final w = pw * k, h = ph * k;
                return Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: Cc.head(small ? 16 : 22, color: Cc.amber),
                            ),
                          ),
                          Text(
                            'Page ${page + 1} of $count'
                            '${cut ? ' · full: the rest is cut' : ''}',
                            key: const Key('bookPageCaption'),
                            style: Cc.small(small ? 12 : 16, color: Cc.dim),
                          ),
                        ],
                      ),
                    ),
                    Expanded(
                      child: Center(
                        child: GestureDetector(
                          onHorizontalDragEnd: (e) {
                            final v = e.primaryVelocity ?? 0;
                            if (v.abs() < 200) return;
                            final rtl = l > r;
                            turn((v < 0) != rtl ? 1 : -1);
                          },
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              _page(l, w, h),
                              // The spine between them.
                              Container(
                                width: 8,
                                height: h,
                                color: const Color(0xFF2A241E),
                              ),
                              _page(r, w, h),
                            ],
                          ),
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.all(6),
                      child: Wrap(
                        alignment: WrapAlignment.center,
                        runSpacing: 4,
                        children: [
                          _button(
                            'Back',
                            Icons.chevron_left,
                            PadButton.l1,
                            page > 1 ? () => turn(-1) : null,
                            glyph,
                          ),
                          _button(
                            'Write',
                            Icons.edit_outlined,
                            PadButton.south,
                            edit,
                            glyph,
                          ),
                          _button(
                            'Add page',
                            Icons.note_add_outlined,
                            PadButton.north,
                            addPage,
                            glyph,
                          ),
                          _button(
                            'Remove',
                            Icons.delete_outline,
                            PadButton.west,
                            inBook ? removePage : null,
                            glyph,
                          ),
                          _button(
                            'On',
                            Icons.chevron_right,
                            PadButton.r1,
                            page - page % 2 + 2 < count ? () => turn(1) : null,
                            glyph,
                          ),
                          _button(
                            'Close',
                            Icons.close,
                            PadButton.east,
                            () => Navigator.of(context).maybePop(),
                            glyph,
                          ),
                        ],
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}
