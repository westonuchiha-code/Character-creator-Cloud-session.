/// Picking a car (the nine exported ones, or one saved by the Car
/// Creator in the Asset Locker) and where to drive it: the picked car
/// turning on the page, the lists beside it.
library;

import 'dart:math' as math;

import 'package:app_shell/app_shell.dart';
import 'package:material_ui/material_ui.dart';

import '../exports/asset_catalog.dart';
import '../exports/world_source.dart' show tiledWorlds;
import '../scene/car_view.dart';
import '../ui/kit_widgets.dart';
import '../ui/ui_kit.dart';
import 'car_stage.dart';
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
  late Future<(AssetCatalog, UiKit)> _ready = _load();
  late final _show = CarOnShow(widget.assets.car);

  Future<(AssetCatalog, UiKit)> _load() =>
      (widget.assets.catalog(), widget.assets.ui()).wait;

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

  @override
  void dispose() {
    _show.dispose();
    super.dispose();
  }

  /// A drive is on top: the controller is its own.
  bool _away = false;
  VoidCallback? _go;

  Future<void> _drive(
    UiKit kit,
    AssetEntry area,
    String carName,
    Future<CarView> Function() loadCar,
  ) async {
    final tiled = GameAssets.tiledWorld(area.id) != null;
    final there = Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => DrivePage(
          kit: kit,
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
    _show.clear();
    await there;
    if (mounted) setState(() => _away = false);
  }

  /// A car the Car Creator saved: its .glb in the Locker (EXPORTS.md,
  /// Cars), the same kind of file as the game's own.
  Future<void> _fromLocker(UiKit kit, AssetEntry area) async {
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
      await _drive(kit, area, info.name, () async => view);
    } on FormatException {
      if (mounted) say('"${info.name}" is not a car');
    }
  }

  @override
  Widget build(BuildContext context) => PadMenu(
    enabled: !_away,
    onStart: () => _go?.call(),
    child: FutureBuilder(
      future: _ready,
      builder: (context, snap) {
        if (snap.hasError) return _missing();
        final d = snap.data;
        if (d == null) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }
        final (c, kit) = d;
        return Scaffold(
          backgroundColor: Color(kit.panel),
          body: KitScope.fit(
            kit: kit,
            child: Builder(builder: (context) => _picker(context, c, kit)),
          ),
        );
      },
    ),
  );

  /// Without the exports there is nothing of the kit to show it with.
  Widget _missing() => Scaffold(
    appBar: AppBar(
      title: const Text('Pick a car'),
      actions: shellActions(context),
    ),
    body: Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text('The exported cars and areas are not in this build.'),
          TextButton(
            onPressed: () => setState(() => _ready = _load()),
            child: const Text('Try again'),
          ),
        ],
      ),
    ),
  );

  Widget _picker(BuildContext context, AssetCatalog c, UiKit kit) {
    final car = c.cars.firstWhere((e) => e.id == _car, orElse: () => c.cars[0]);
    // The race tracks first, the stand-in world last.
    final standIn = tiledWorlds.first.id;
    final areas = [
      for (final w in _worlds)
        if (w.id != standIn) w,
      ...c.areas,
      for (final w in _worlds)
        if (w.id == standIn) w,
    ];
    final area = areas.firstWhere((e) => e.id == _area, orElse: () => areas[0]);
    if (!_away) _show.show(car);
    void go() => _drive(kit, area, car.name, () => _show.take(car));
    _go = go;
    final dot = KitScope.of(context).dot;
    final plate = kit.piece('title_plate').middles[0];

    Widget plateOf(String text, {int size = 1}) => Align(
      alignment: Alignment.centerLeft,
      child: IntrinsicWidth(
        child: KitSlice(
          'title_plate',
          pad: EdgeInsets.fromLTRB(7, 2.0 + size * 2, 7, 1.0 + size * 2),
          child: KitText(text, title: true, size: size, ground: plate),
        ),
      ),
    );

    // One page of [all] in [across] columns, each row [high] dots.
    Widget grid(
      List<AssetEntry> all,
      String chosen,
      int across,
      double high,
      ValueChanged<String> pick, {
      bool start = false,
    }) => Column(
      children: [
        for (var i = 0; i < all.length; i += across)
          Padding(
            padding: EdgeInsets.only(top: 2 * dot),
            child: SizedBox(
              height: (high - 2) * dot,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (var k = i; k < i + across; k++) ...[
                    if (k > i) SizedBox(width: 2 * dot),
                    Expanded(
                      child: k >= all.length
                          ? const SizedBox()
                          : KitButton(
                              // (The tiled places come a moment later: a
                              // button keeps its focus when it moves.)
                              key: GlobalObjectKey(all[k]),
                              text: all[k].name,
                              chosen: all[k].id == chosen,
                              // (Where a controller starts.)
                              autofocus: start && all[k].id == chosen,
                              onTap: () => pick(all[k].id),
                            ),
                    ),
                  ],
                ],
              ),
            ),
          ),
      ],
    );

    Widget lists(double wide, double tall) {
      final across = _across(wide);
      final n = _need(wide, c.cars.length, areas.length, 1) - _listsFixed;
      // (Everything on one page where a finger still hits a row; else it
      // scrolls.)
      final high = ((tall - _listsFixed) / n).clamp(26.0, 48.0);
      return KitSlice(
        'window',
        pad: const EdgeInsets.all(8),
        child: SingleChildScrollView(
          child: Padding(
            padding: EdgeInsets.all(2 * dot),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                plateOf('Car'),
                grid(
                  c.cars,
                  car.id,
                  across,
                  high,
                  (id) => setState(() => _car = id),
                  start: true,
                ),
                SizedBox(height: 6 * dot),
                plateOf('Where'),
                grid(
                  areas,
                  area.id,
                  across,
                  high,
                  (id) => setState(() => _area = id),
                ),
              ],
            ),
          ),
        ),
      );
    }

    final stage = ClipRect(
      child: Stack(
        fit: StackFit.expand,
        children: [
          ListenableBuilder(
            listenable: _show,
            builder: (context, _) {
              final v = _show.view;
              return v == null || _away
                  ? const Center(child: KitAnimation('loading_arrow'))
                  : CarStage(key: ObjectKey(v), car: v, kit: kit);
            },
          ),
          Align(
            alignment: Alignment.bottomLeft,
            child: Padding(
              padding: EdgeInsets.all(4 * dot),
              child: IntrinsicWidth(
                child: KitSlice(
                  'place_banner',
                  pad: const EdgeInsets.fromLTRB(18, 4, 18, 3),
                  // (Not its name again to a screen reader.)
                  child: ExcludeSemantics(
                    child: KitText(
                      car.name.toUpperCase(),
                      title: true,
                      ground: kit.piece('place_banner').middles[0],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );

    final head = Row(
      children: [
        plateOf('Pick a car', size: 2),
        SizedBox(width: 10 * dot),
        const Expanded(
          child: Align(
            alignment: Alignment.centerRight,
            child: KitPrompt(PromptFor.pick, label: 'Pick'),
          ),
        ),
        SizedBox(width: 8 * dot),
        KitRoundButton(
          tip: 'Settings',
          icon: 'icon_settings',
          onTap: () => Navigator.of(
            context,
          ).push(MaterialPageRoute<void>(builder: (_) => const SettingsPage())),
        ),
        SizedBox(width: 4 * dot),
        KitRoundButton(
          tip: 'About',
          icon: 'icon_about',
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute<void>(builder: (_) => const AboutShellPage()),
          ),
        ),
      ],
    );

    Widget foot(double high) => SizedBox(
      height: high * dot,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            flex: 2,
            child: KitButton(
              text: 'A car from the Asset Locker',
              icon: const KitPicture('icon_saved'),
              onTap: () => _fromLocker(kit, area),
            ),
          ),
          SizedBox(width: 6 * dot),
          Expanded(
            flex: 3,
            child: KitButton(
              text: 'Drive the ${car.name}',
              title: true,
              main: true,
              prompt: KitPrompt(PromptFor.start, label: 'Start', ground: plate),
              onTap: go,
            ),
          ),
        ],
      ),
    );

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.all(6 * dot),
        child: LayoutBuilder(
          builder: (context, box) {
            final w = box.maxWidth / dot, h = box.maxHeight / dot;
            final bar = h < 400 ? 34.0 : 40.0;
            final middle = h - 34 - bar - 10;
            final beside = w >= 560 && w > h * 1.25;
            // One under the other: the lists take what they need, the car
            // the rest (at least a quarter).
            final need = math.min(
              middle * 0.75,
              _need(w - 20, c.cars.length, areas.length, h > w ? 40 : 26),
            );
            return Column(
              children: [
                SizedBox(height: 34 * dot, child: head),
                SizedBox(height: 5 * dot),
                Expanded(
                  child: beside
                      ? Row(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Expanded(child: stage),
                            SizedBox(width: 6 * dot),
                            SizedBox(
                              width: w * 0.6 * dot,
                              child: lists(w * 0.6 - 20, middle),
                            ),
                          ],
                        )
                      : Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Expanded(child: stage),
                            SizedBox(height: 4 * dot),
                            SizedBox(
                              height: need * dot,
                              child: lists(w - 20, need),
                            ),
                          ],
                        ),
                ),
                SizedBox(height: 5 * dot),
                foot(bar),
              ],
            );
          },
        ),
      ),
    );
  }

  static int _across(double wide) => wide >= 330 ? 3 : 2;

  /// How high the two lists are in a window [wide] dots wide, [high] dots
  /// a row (with their titles and the room round them).
  static double _need(double wide, int cars, int places, double high) {
    final n = _across(wide);
    return ((cars + n - 1) ~/ n + (places + n - 1) ~/ n) * high + _listsFixed;
  }

  static const _listsFixed = 64.0;
}
