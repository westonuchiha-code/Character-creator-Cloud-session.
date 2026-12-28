import 'package:app_shell/app_shell.dart';
import 'package:material_ui/material_ui.dart';

import 'src/ui/home.dart';
import 'src/ui/look.dart';

export 'src/ui/home.dart' show HomePage;

const appConfig = AppShellConfig(
  id: 'modern_synth',
  name: 'Modern Synth',
  version: '0.1.0',
  description:
      'A modern synthesizer: warm analog sounds, and your own recordings '
      'through the same filters and effects.',
  accent: Look.gold,
  defaultThemeMode: ThemeMode.dark,
  settings: [],
);

void main() => runShellApp(appConfig, (_) => const HomePage());
