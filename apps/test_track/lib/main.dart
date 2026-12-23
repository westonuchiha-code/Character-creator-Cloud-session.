import 'package:app_shell/app_shell.dart';

import 'src/game/game_assets.dart';
import 'src/game/pick_page.dart';

const appConfig = AppShellConfig(
  id: 'test_track',
  name: 'Test Track',
  version: '0.2.0',
  settings: [],
);

void main() {
  final assets = GameAssets();
  runShellApp(appConfig, (_) => PickPage(assets: assets));
}
