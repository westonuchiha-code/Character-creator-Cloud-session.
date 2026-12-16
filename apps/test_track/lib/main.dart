import 'package:app_shell/app_shell.dart';
import 'package:car_kit/car_kit.dart';
import 'package:material_ui/material_ui.dart';

import 'src/race_car.dart';
import 'src/race_page.dart';

const appConfig = AppShellConfig(
  id: 'test_track',
  name: 'Test Track',
  version: '0.1.0',
  settings: [],
);

void main() => runShellApp(appConfig, (_) => const HomePage());

/// Picking a car: the nine stock bodies, or one saved by the Car
/// Creator in the Asset Locker.
class HomePage extends StatelessWidget {
  const HomePage({super.key});

  static final _cars = CarKit.presets;

  void _drive(BuildContext context, CarDesign d) =>
      Navigator.of(context)
          .push(MaterialPageRoute<void>(builder: (_) => RacePage(design: d)));

  Future<void> _fromLocker(BuildContext context) async {
    final locker = Shell.of(context).locker;
    if (!locker.ready && !await locker.connect()) return;
    if (!context.mounted) return;
    final info = await pickFromLocker(
      context,
      locker,
      types: const [AssetType.preset],
    );
    if (info == null || !context.mounted) return;
    final bytes = await locker.read(info);
    final d = bytes == null ? null : carFromLocker(bytes);
    if (!context.mounted) return;
    if (d == null) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('"${info.name}" is not a car')));
      return;
    }
    _drive(context, d);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Pick a car'),
        actions: shellActions(context),
      ),
      body: ListView(
        padding: const EdgeInsets.symmetric(vertical: 8),
        children: [
          for (final d in _cars)
            ListTile(
              leading: const Icon(Icons.directions_car_filled),
              title: Text(d.name),
              subtitle: Text(CarKit.bodyOf(d).note),
              onTap: () => _drive(context, d),
            ),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.folder_shared_outlined),
            title: const Text('A car from the Asset Locker'),
            subtitle: const Text('Saved by the Car Creator'),
            onTap: () => _fromLocker(context),
          ),
        ],
      ),
    );
  }
}
