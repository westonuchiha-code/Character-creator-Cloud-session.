import 'package:app_shell/app_shell.dart';
import 'package:material_ui/material_ui.dart';

import 'src/battle_page.dart';

const appConfig = AppShellConfig(
  id: 'battle_test',
  name: 'Battle Test',
  version: '0.1.0',
  settings: [],
);

void main() => runShellApp(appConfig, (_) => const HomePage());

/// Straight into the fight.
class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) => const BattlePage();
}
