import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pad_input/pad_input.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import 'sfx.dart';
import 'theme.dart';

/// Select (or F12) takes a screenshot from anywhere in the app: every
/// page, the menus and pop-ups too. Goes round the whole app (above its
/// navigator) and takes the button before any screen does. The picture
/// is exactly what is on screen, at the window's full resolution, saved
/// as a PNG named by the time ([fileName]); a white flash, a sound and a
/// short "Screenshot saved" note say so (none of them in the picture).
class ScreenshotHost extends StatefulWidget {
  const ScreenshotHost({super.key, required this.child});
  final Widget child;

  /// The menu sounds, once the app has made them.
  static Sfx? sfx;

  /// Where pictures go instead of [defaultFolder] (tests: a temp one).
  static Future<Directory> Function()? folder;

  /// The keyboard's screenshot key.
  static const keyboardKey = LogicalKeyboardKey.f12;

  /// `%USERPROFILE%\Projects\Screenshots\character-creator` on Windows;
  /// elsewhere a Screenshots folder in the app's documents.
  static Future<Directory> defaultFolder() async {
    final home = Platform.isWindows
        ? Platform.environment['USERPROFILE']
        : null;
    if (home != null && home.isNotEmpty) {
      return Directory(
        p.join(home, 'Projects', 'Screenshots', 'character-creator'),
      );
    }
    final docs = await getApplicationDocumentsDirectory();
    return Directory(p.join(docs.path, 'Screenshots'));
  }

  /// `yyyy-MM-dd_HH-mm-ss.png` for [t].
  static String fileName(DateTime t) {
    String two(int n) => n.toString().padLeft(2, '0');
    return '${t.year}-${two(t.month)}-${two(t.day)}_'
        '${two(t.hour)}-${two(t.minute)}-${two(t.second)}.png';
  }

  @override
  State<ScreenshotHost> createState() => ScreenshotHostState();
}

class ScreenshotHostState extends State<ScreenshotHost>
    with SingleTickerProviderStateMixin {
  final _boundary = GlobalKey(debugLabel: 'screenshot');
  late final _flash = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 280),
  );
  bool _busy = false;
  DateTime? _last;
  String? _note;
  Timer? _noteTimer;

  /// The last picture saved (tests).
  File? lastSaved;

  @override
  void initState() {
    super.initState();
    PadInput.intercept = _onPad;
    FocusManager.instance.addEarlyKeyEventHandler(_onKey);
  }

  @override
  void dispose() {
    if (PadInput.intercept == _onPad) PadInput.intercept = null;
    FocusManager.instance.removeEarlyKeyEventHandler(_onKey);
    _noteTimer?.cancel();
    _flash.dispose();
    super.dispose();
  }

  bool _onPad(PadButton b) {
    if (b != PadButton.select || !mounted) return false;
    unawaited(shoot());
    return true;
  }

  // (Android's controllers are key events: their Select too. Taken here,
  // before any screen's own key handling.)
  KeyEventResult _onKey(KeyEvent e) {
    final k = e.logicalKey;
    if (k != LogicalKeyboardKey.gameButtonSelect &&
        k != ScreenshotHost.keyboardKey) {
      return KeyEventResult.ignored;
    }
    if (e is KeyDownEvent) unawaited(shoot());
    return KeyEventResult.handled;
  }

  /// Saves what is on screen now; the file, or null if it could not.
  Future<File?> shoot() async {
    final now = DateTime.now();
    // (One press can arrive twice: as a button and as a key.)
    if (_busy ||
        (_last != null &&
            now.difference(_last!) < const Duration(milliseconds: 250))) {
      return null;
    }
    _busy = true;
    _last = now;
    try {
      // (After a frame: everything is drawn, nothing half painted.)
      await SchedulerBinding.instance.endOfFrame;
      if (!mounted) return null;
      final box = _boundary.currentContext?.findRenderObject();
      if (box is! RenderRepaintBoundary) return null;
      final ratio = View.of(context).devicePixelRatio;
      final image = box.toImageSync(pixelRatio: ratio);
      _show();
      final ByteData? png;
      try {
        png = await image.toByteData(format: ui.ImageByteFormat.png);
      } finally {
        image.dispose();
      }
      if (png == null) throw StateError('no PNG');
      final dir =
          await (ScreenshotHost.folder ?? ScreenshotHost.defaultFolder)();
      await dir.create(recursive: true);
      var file = File(p.join(dir.path, ScreenshotHost.fileName(now)));
      // (Two in one second: the second gets a number.)
      for (var n = 2; await file.exists(); n++) {
        file = File(
          p.join(
            dir.path,
            ScreenshotHost.fileName(now).replaceFirst('.png', '_$n.png'),
          ),
        );
      }
      await file.writeAsBytes(png.buffer.asUint8List(), flush: true);
      lastSaved = file;
      _say('Screenshot saved');
      return file;
    } catch (e, st) {
      FlutterError.reportError(
        FlutterErrorDetails(exception: e, stack: st, library: 'screenshot'),
      );
      _say('Screenshot failed');
      ScreenshotHost.sfx?.play(Blip.error);
      return null;
    } finally {
      _busy = false;
    }
  }

  void _show() {
    _flash.forward(from: 0);
    ScreenshotHost.sfx?.play(Blip.save);
  }

  void _say(String text) {
    if (!mounted) return;
    setState(() => _note = text);
    _noteTimer?.cancel();
    _noteTimer = Timer(const Duration(milliseconds: 1500), () {
      if (mounted) setState(() => _note = null);
    });
  }

  @override
  Widget build(BuildContext context) {
    final h = MediaQuery.maybeSizeOf(context)?.height ?? 720;
    final size = (h / 34).clamp(15.0, 40.0);
    final note = _note;
    return Stack(
      fit: StackFit.expand,
      textDirection: TextDirection.ltr,
      children: [
        // (Only this is in the picture: the flash and the note are not.)
        RepaintBoundary(key: _boundary, child: widget.child),
        IgnorePointer(
          child: AnimatedBuilder(
            animation: _flash,
            builder: (context, _) {
              final a = _flash.isAnimating ? 0.75 * (1 - _flash.value) : 0.0;
              return a <= 0
                  ? const SizedBox.shrink()
                  : ColoredBox(color: Colors.white.withValues(alpha: a));
            },
          ),
        ),
        if (note != null)
          Positioned(
            top: size * 1.2,
            left: 0,
            right: 0,
            child: IgnorePointer(
              child: Center(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: Cc.night.withValues(alpha: 0.92),
                    border: Border.all(color: Cc.cyan, width: 2),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Padding(
                    padding: EdgeInsets.symmetric(
                      horizontal: size * 0.8,
                      vertical: size * 0.35,
                    ),
                    child: Text(
                      note,
                      key: const Key('screenshotNote'),
                      textDirection: TextDirection.ltr,
                      style: Cc.label(size)
                          .copyWith(decoration: TextDecoration.none),
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
