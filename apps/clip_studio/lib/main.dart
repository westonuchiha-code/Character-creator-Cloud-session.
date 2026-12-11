import 'dart:async';
import 'dart:io';

import 'package:app_shell/app_shell.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pad_input/pad_input.dart' show leftStickAsDpad;
import 'package:window_manager/window_manager.dart';

import 'src/ui/home.dart';
import 'src/ui/theme.dart';

const fullscreenSetting = BoolSetting(
  key: 'fullscreen',
  title: 'Full screen',
  subtitle: 'Fill the screen (F11 switches it)',
  defaultValue: true,
);

const appConfig = AppShellConfig(
  id: 'clip_studio',
  name: 'Clip Studio',
  version: '0.2.0',
  description:
      'Vertical dance clips from Puppet Stage people, picked with a '
      'controller and rendered to MP4.',
  accent: Cs.orange,
  defaultThemeMode: ThemeMode.dark,
  settings: [fullscreenSetting],
);

void main() {
  // The left stick moves through the rows, like the d-pad.
  leftStickAsDpad = true;
  runShellApp(appConfig, (_) => const ClipStudioApp());
}

class ClipStudioApp extends StatefulWidget {
  const ClipStudioApp({super.key});

  @override
  State<ClipStudioApp> createState() => _ClipStudioAppState();
}

class _ClipStudioAppState extends State<ClipStudioApp> {
  bool? _full;

  Future<void> _apply(bool full) async {
    try {
      if (Platform.isWindows || Platform.isLinux) {
        await windowManager.ensureInitialized();
        await windowManager.setFullScreen(full);
      }
    } catch (_) {}
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final full = Shell.of(context).settings.get(fullscreenSetting);
    if (full != _full) {
      _full = full;
      unawaited(_apply(full));
    }
  }

  @override
  Widget build(BuildContext context) => Theme(
    data: Cs.theme(),
    child: ClipStudioHome(
      onFullscreen: () {
        final s = Shell.of(context).settings;
        s.set(fullscreenSetting, !s.get(fullscreenSetting));
      },
      onQuit: () => SystemNavigator.pop(),
    ),
  );
}
