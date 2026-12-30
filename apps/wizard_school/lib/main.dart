import 'package:app_shell/app_shell.dart';

import 'src/game/play_page.dart';

const appConfig = AppShellConfig(
  id: 'wizard_school',
  name: 'Late for Class',
  version: '0.1.0',
  settings: [],
);

void main() => runShellApp(appConfig, (_) => const PlayPage());
