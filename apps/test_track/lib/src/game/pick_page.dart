/// Picking a car (the nine exported ones, or one saved by the Car
/// Creator in the Asset Locker) and where to drive it.
library;

import 'package:app_shell/app_shell.dart';
import 'package:material_ui/material_ui.dart';

import '../exports/asset_catalog.dart';
import '../scene/car_view.dart';
import 'drive_page.dart';
import 'game_assets.dart';
import 'pad_menu.dart';

class PickPage extends StatefulWidget {
  const PickPage({super.key, required this.assets});
  final GameAssets assets;

  @override
  State<PickPage> createState() => _PickPageState();
}

class _PickPageState extends State<PickPage> {
  late Future<AssetCatalog> _catalog = widget.assets.catalog();
  String? _car, _area;

  /// The tiled worlds whose files are in this build: more places.
  List<AssetEntry> _worlds = const [];

  @override
  void initState() {
    super.initState();
    widget.assets.worlds().then((w) {
      if (mounted && w.isNotEmpty) setState(() => _worlds = w);
    }, onError: (Object _) {});
  }

  /// A drive is on top: the controller is its own.
  bool _away = false;
  VoidCallback? _go;

  Future<void> _drive(
    AssetEntry area,
    String carName,
    Future<CarView> Function() loadCar,
  ) async {
    final tiled = GameAssets.tiledWorld(area.id) != null;
    final there = Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => DrivePage(
          carName: carName,
          areaName: area.name,
          loadArea: tiled ? null : () => widget.assets.area(area),
          loadPlace: tiled
              ? (gpu) => widget.assets.worldPlace(id: area.id, gpu: gpu)
              : null,
          loadCar: loadCar,
          loadSmoke: widget.assets.smoke,
        ),
      ),
    );
    setState(() => _away = true);
    await there;
    if (mounted) setState(() => _away = false);
  }

  /// A car the Car Creator saved: its .glb in the Locker (EXPORTS.md,
  /// Cars), the same kind of file as the game's own.
  Future<void> _fromLocker(AssetEntry area) async {
    final locker = Shell.of(context).locker;
    if (!locker.ready && !await locker.connect()) return;
    if (!mounted) return;
    final info = await pickFromLocker(
      context,
      locker,
      types: const [AssetType.model],
    );
    if (info == null || !mounted) return;
    final bytes = await locker.read(info);
    if (!mounted) return;
    void say(String text) =>
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(text)));
    if (bytes == null) return say('"${info.name}" could not be read');
    try {
      final view = await GameAssets.carFromBytes(info.id, bytes);
      if (!mounted) return view.dispose();
      await _drive(area, info.name, () async => view);
    } on FormatException {
      if (mounted) say('"${info.name}" is not a car');
    }
  }

  @override
  Widget build(BuildContext context) => PadMenu(
    enabled: !_away,
    onStart: () => _go?.call(),
    child: _page(context),
  );

  Widget _page(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('Pick a car'),
      actions: shellActions(context),
    ),
    body: FutureBuilder(
      future: _catalog,
      builder: (context, snap) {
        if (snap.hasError) {
          return Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'The exported cars and areas are not in this build.',
                ),
                TextButton(
                  onPressed: () =>
                      setState(() => _catalog = widget.assets.catalog()),
                  child: const Text('Try again'),
                ),
              ],
            ),
          );
        }
        final c = snap.data;
        if (c == null) return const Center(child: CircularProgressIndicator());
        return _picker(context, c);
      },
    ),
  );

  Widget _picker(BuildContext context, AssetCatalog c) {
    final car = c.cars.firstWhere((e) => e.id == _car, orElse: () => c.cars[0]);
    final areas = [...c.areas, ..._worlds];
    final area = areas.firstWhere((e) => e.id == _area, orElse: () => areas[0]);
    void go() => _drive(area, car.name, () => widget.assets.car(car));
    _go = go;
    Widget choice(AssetEntry e, bool on, IconData icon, VoidCallback pick) =>
        FocusRing(
          child: Card(
            margin: const EdgeInsets.all(2),
            color: on ? Theme.of(context).colorScheme.primaryContainer : null,
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: pick,
              // (Where a controller starts.)
              autofocus: on && e.kind == AssetKind.car,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Row(
                  children: [
                    Icon(icon, size: 20),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(e.name, overflow: TextOverflow.ellipsis),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
    Widget grid(List<Widget> children) => GridView.extent(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      maxCrossAxisExtent: 210,
      mainAxisExtent: 56,
      children: children,
    );
    return SafeArea(
      child: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(12, 4, 12, 12),
              children: [
                grid([
                  for (final e in c.cars)
                    choice(
                      e,
                      e.id == car.id,
                      Icons.directions_car_filled,
                      () => setState(() => _car = e.id),
                    ),
                ]),
                const Padding(
                  padding: EdgeInsets.fromLTRB(6, 12, 6, 4),
                  child: Text('Where'),
                ),
                grid([
                  for (final e in areas)
                    choice(
                      e,
                      e.id == area.id,
                      Icons.map_outlined,
                      () => setState(() => _area = e.id),
                    ),
                ]),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
            child: Row(
              children: [
                Expanded(
                  child: FocusRing(
                    radius: 24,
                    child: OutlinedButton.icon(
                      onPressed: () => _fromLocker(area),
                      icon: const Icon(Icons.folder_shared_outlined),
                      label: const Text('A car from the Asset Locker'),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FocusRing(
                    radius: 24,
                    child: FilledButton.icon(
                      onPressed: go,
                      icon: const Icon(Icons.flag),
                      label: Text('Drive the ${car.name}'),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
