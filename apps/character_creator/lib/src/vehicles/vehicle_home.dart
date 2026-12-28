part of '../home.dart';

/// What the Vehicle Creator keeps while the creator is elsewhere: the
/// vehicle and its undo history, where its camera was, the page it was
/// on, and the services that build its models and pictures.
class VehicleSession {
  VehicleSession({
    this.library,
    VehicleController? controller,
    this.category = 0,
    int page = 0,
  }) : ctl = controller ?? VehicleController() {
    if (page != 0) pages[category] = page;
  }
  final VehicleController ctl;
  final cam = VehicleCam();
  int category;
  final pages = <int, int>{};
  FacetLook look = FacetLook.ps1;
  bool lookRead = false;

  /// The id of the save the vehicle was loaded from (or last saved as).
  String? get savedId => ctl.savedId;
  set savedId(String? id) => ctl.savedId = id;
  VehicleLibrary? library;
  VehicleFactory? factory;
  VehicleThumbs? thumbs;
}

/// The Vehicle Creator: the same screen as the other creators (title bar,
/// categories, pages, preview), over a [VehicleSession]. It never shows a
/// character (seat fit is checked in vehicle_kit's tests).
class VehicleHome extends StatefulWidget {
  const VehicleHome({
    super.key,
    required this.session,
    required this.sfx,
    required this.onSubject,
  });
  final VehicleSession session;
  final Sfx sfx;

  /// Goes over to another creator.
  final ValueChanged<SubjectKind> onSubject;

  @override
  State<VehicleHome> createState() => VehicleHomeState();
}

class VehicleHomeState extends State<VehicleHome>
    with CreatorInput<VehicleHome> {
  VehicleSession get s => widget.session;
  VehicleController get ctl => s.ctl;
  VehicleCam get cam => s.cam;
  Sfx get sfx => widget.sfx;

  final _stageKey = GlobalKey<VehicleStageState>();
  final _root = FocusNode(debugLabel: 'vehicle creator');
  late final PanelNav nav = PanelNav(sfx: sfx);
  int _shot = 0;

  List<VehicleCategory> get _cats => vehicleCategories;
  int get cat => s.category.clamp(0, _cats.length - 1);
  VehicleCategory get category => _cats[cat];
  int get _pageIndex => (s.pages[cat] ?? 0).clamp(0, category.pages.length - 1);
  VehiclePage get page => category.pages[_pageIndex];

  @override
  void initState() {
    super.initState();
    ctl.addListener(_changed);
    nav.addListener(_redraw);
    cam.go(page.shot);
    startInput();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (s.factory == null) {
      final studio = Studio.of(context);
      s.factory = VehicleFactory(inline: studio.factory.inline);
      s.thumbs = VehicleThumbs(s.factory!, enabled: studio.thumbs.enabled);
    }
    if (!s.lookRead) {
      s.lookRead = true;
      s.look = savedLook(Shell.of(context).settings);
    }
    if (s.library == null) {
      s.library = VehicleLibrary(Shell.of(context).storage);
      s.library!.load().then((_) {
        if (mounted) setState(() {});
      });
    }
  }

  @override
  void dispose() {
    ctl.removeListener(_changed);
    nav.removeListener(_redraw);
    stopInput();
    ctl.endPreview();
    nav.dispose();
    _root.dispose();
    super.dispose();
  }

  void _changed() {
    if (!mounted) return;
    final p = ctl.problem;
    if (p != null) {
      ctl.problem = null;
      sfx.play(Blip.error);
      _snack('Can\'t do that: $p');
    }
    setState(() {});
  }

  void _redraw() {
    if (mounted) setState(() {});
  }

  VehicleCtx? get vehicleCtx =>
      s.thumbs == null ? null : VehicleCtx(ctl, s.look, s.thumbs!);

  void _syncNav() {
    nav.source = () {
      final c = vehicleCtx;
      return c == null ? const [] : page.rows(c);
    };
    nav.showPage('vehicle/${category.id}/${page.label}');
  }

  void _snack(String text) {
    if (!mounted) return;
    ScaffoldMessenger.maybeOf(context)
      ?..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text)));
  }

  // ------------------------------------------------------------ navigation

  void _arrive() {
    ctl.endPreview();
    _syncNav();
    _shot = 0;
    cam.go(page.shot);
    sfx.play(Blip.tab);
  }

  void goCategory(int i, {int? pageIndex}) {
    final n = _cats.length;
    nav.closeLayers();
    setState(() {
      s.category = (i % n + n) % n;
      if (pageIndex != null) s.pages[s.category] = pageIndex;
    });
    _arrive();
  }

  void goPage(int i) {
    final n = category.pages.length;
    nav.closeLayers();
    setState(() => s.pages[cat] = (i % n + n) % n);
    _arrive();
  }

  void _randomise({bool all = false}) {
    ctl.randomise(all ? null : category.area);
    if (all) ctl.startSlot();
    sfx.play(Blip.random);
  }

  static const _views = ['full', 'side', 'front', 'back', 'top', 'cockpit'];
  List<String> get _shots => [page.shot, ..._views];

  void _goShot(int i) {
    final order = _shots;
    _shot = i % order.length;
    cam.go(order[_shot]);
    setState(() {});
  }

  void _cycleView() => _goShot(_shot + 1);

  @override
  void toggleLook([int step = 1]) {
    setState(() => s.look = s.look.step(step));
    saveLook(Shell.of(context).settings, s.look);
  }

  KeyEventResult _onKey(FocusNode node, KeyEvent e) {
    if (e is! KeyDownEvent && e is! KeyRepeatEvent) {
      return KeyEventResult.ignored;
    }
    if (isPadKey(e.logicalKey)) return KeyEventResult.ignored;
    setInputMode(InputMode.keys);
    final k = e.logicalKey;
    final ctrl =
        HardwareKeyboard.instance.isControlPressed ||
        HardwareKeyboard.instance.isMetaPressed;
    final shift = HardwareKeyboard.instance.isShiftPressed;
    if (ctrl && k == LogicalKeyboardKey.keyZ) {
      shift ? ctl.redo() : ctl.undo();
      return KeyEventResult.handled;
    }
    if (ctrl && k == LogicalKeyboardKey.keyY) {
      ctl.redo();
      return KeyEventResult.handled;
    }
    if (ctrl && k == LogicalKeyboardKey.keyS) {
      save();
      return KeyEventResult.handled;
    }
    if (ctrl) return KeyEventResult.ignored;
    if (shift && k == LogicalKeyboardKey.keyR) {
      _randomise(all: true);
      return KeyEventResult.handled;
    }
    final b = keyButton(k);
    if (b != null) {
      dispatch(b);
      return KeyEventResult.handled;
    }
    switch (k) {
      case LogicalKeyboardKey.keyH || LogicalKeyboardKey.f1:
        setState(() => helpOpen = true);
      case LogicalKeyboardKey.keyA:
        cam.drag(-40, 0);
      case LogicalKeyboardKey.keyD:
        cam.drag(40, 0);
      case LogicalKeyboardKey.keyW:
        cam.zoom(1.15);
      case LogicalKeyboardKey.keyS:
        cam.zoom(1 / 1.15);
      default:
        return KeyEventResult.ignored;
    }
    return KeyEventResult.handled;
  }

  // ---- what the controller does (pad_core.dart)

  @override
  OrbitCam get orbitCam => cam;
  @override
  Sfx get inputSfx => sfx;
  @override
  PanelNav get panelNav => nav;
  @override
  int get pageCount => category.pages.length;
  @override
  void stepCategory(int direction) => goCategory(cat + direction);
  @override
  void stepPage(int direction) => goPage(_pageIndex + direction);
  @override
  void shuffleHere() => _randomise();
  @override
  void openMenu() => _menu();
  @override
  void nextShot() => _cycleView();
  @override
  void pageShot() => _goShot(0);
  @override
  void dropPreview() => ctl.endPreview();

  // ------------------------------------------------------------ actions

  Backdrop get _backdrop => savedBackdrop(Shell.of(context).settings);

  Future<Uint8List?> picture(int size) async {
    final st = _stageKey.currentState;
    if (st == null || st.ride == null) return null;
    final img = await st.snapshot(ui.Size(size + 0.0, size + 0.0));
    final bytes = await img.toByteData(format: ui.ImageByteFormat.png);
    return bytes?.buffer.asUint8List();
  }

  Future<void> save() => tellTrouble(_snack, () async {
    final lib = s.library!;
    final was = ctl.design.name.trim();
    final name = await askSaveName(
      context,
      title: 'Name this vehicle',
      initial: was.isEmpty ? 'Vehicle' : was,
      taken: (n) => lib.nameTaken(n, exceptId: s.savedId),
      refuse: _snack,
      stillHere: () => mounted,
      pad: inputMode == InputMode.pad ? padKind : null,
    );
    if (name == null || !mounted) return;
    ctl.rename(name);
    final d = ctl.design;
    final services = Shell.of(context);
    final thumb = await picture(256);
    await lib.save(d, id: s.savedId ??= newSaveId(), thumb: thumb);
    final locker = services.locker;
    if (!locker.ready && !await locker.connect()) {
      sfx.play(Blip.save);
      _snack('Saved "${d.name}" on this device');
      return;
    }
    await locker.save(
      type: AssetType.preset,
      name: d.name,
      bytes: vehicleBytes(d),
      extension: 'json',
      tags: ['vehicle', d.chassis, d.body, 'character creator'],
      thumbnail: thumb,
      extra: const {'kind': VehicleDesign.kind},
    );
    sfx.play(Blip.save);
    _snack('Saved "${d.name}" (Asset Locker: Presets)');
  });

  Future<void> loadFromLocker() async {
    final locker = Shell.of(context).locker;
    if (!locker.ready && !await locker.connect()) return;
    if (!mounted) return;
    final info = await pickCreation(
      context,
      locker,
      pad: inputMode == InputMode.pad ? padKind : null,
      kinds: const {VehicleDesign.kind},
    );
    if (info == null) return;
    final bytes = await locker.read(info);
    if (bytes == null) return;
    final d = readDesign(bytes, vehicleFromBytes);
    if (d != null) {
      ctl.load(d);
      ctl.startSlot();
      sfx.play(Blip.select);
    } else {
      _snack('"${info.name}" is not a vehicle');
    }
  }

  /// The Load screen: the ready-made vehicles and the ones saved on this
  /// device, as pictures ([mine]: open on the saved ones).
  Future<void> openLoad({bool mine = false}) async {
    final thumbs = s.thumbs;
    if (thumbs == null) return;
    final d = ctl.design;
    Widget art(VehicleDesign r) =>
        VehicleThumb(thumbs: thumbs, design: r, shot: 'full', look: s.look);
    final saved = s.library?.items ?? const <VehicleDesign>[];
    final ready = LoadTab('Ready-made', [
      for (final (name, r, on) in readyVehicles(d))
        LoadTile(
          name,
          (r, false),
          icon: Icons.directions_car,
          art: () => art(r),
          selected: on,
        ),
    ], empty: 'No ready-made vehicles.');
    final own = LoadTab(
      'My vehicles',
      [
        for (final r in saved)
          LoadTile(
            r.name,
            (r, true),
            icon: Icons.directions_car,
            art: () => art(r),
            selected: sameVehicle(d, r),
            delete: () => s.library!.delete(r),
          ),
      ],
      empty: 'No vehicles saved yet: Save is in this menu.',
      counted: true,
    );
    final pick = await showLoad<(VehicleDesign, bool)>(
      context,
      title: mine ? 'MY SAVES' : 'LOAD',
      pad: inputMode == InputMode.pad ? padKind : null,
      tabs: mine ? [own, ready] : [ready, own],
    );
    if (pick == null || !mounted) return;
    final (r, isSaved) = pick;
    ctl.set(r);
    ctl.startSlot(isSaved ? s.library?.savedIdOf(r) : null);
    sfx.play(Blip.select);
  }

  /// The vehicle as a 3D model with its game data beside it
  /// (`<name>.glb` and `<name>.vehicle.json`); the model is kept in the
  /// Locker's Models too.
  Future<void> exportGlb() => tellTrouble(_snack, () async {
    final services = Shell.of(context);
    final d = ctl.design;
    final job = (d.toJson(), s.look.index);
    final glb = await runInBackground(vehicleGlbJob, job);
    final side = await runInBackground(vehicleSidecarJob, job);
    if (!mounted) return;
    final base = Exports.fileName(d.name, 'vehicle');
    final msg = await Exports.save(
      services.exporter,
      '$base.glb',
      glb,
      pad: inputMode == InputMode.pad,
      mimeType: 'model/gltf-binary',
      companions: {'.vehicle.json': utf8.encode(side)},
    );
    final locker = services.locker;
    if (locker.ready) {
      await locker.save(
        type: AssetType.model,
        name: d.name,
        bytes: glb,
        extension: 'glb',
        tags: ['vehicle', d.chassis, d.body, 'character creator'],
        thumbnail: await picture(256),
      );
    }
    if (msg != null) _snack(msg);
  });

  Future<void> exportPng() => tellTrouble(_snack, () async {
    final services = Shell.of(context);
    final png = await picture(1024);
    if (png == null) return;
    final d = ctl.design;
    final msg = await Exports.save(
      services.exporter,
      '${Exports.fileName(d.name, 'vehicle')}.png',
      png,
      pad: inputMode == InputMode.pad,
      mimeType: 'image/png',
    );
    final locker = services.locker;
    if (locker.ready) {
      await locker.save(
        type: AssetType.picture,
        name: d.name,
        bytes: png,
        extension: 'png',
        tags: ['vehicle', d.chassis, d.body, 'character creator'],
        thumbnail: await picture(256),
      );
    }
    if (msg != null) _snack(msg);
  });

  Future<void> rename() async {
    final name = await askText(
      context,
      title: 'Name',
      initial: ctl.design.name,
      pad: inputMode == InputMode.pad ? padKind : null,
    );
    if (name == null || name.isEmpty || !mounted) return;
    ctl.rename(name);
    sfx.play(Blip.select);
  }

  static const _viewNames = <String, String>{
    'full': 'Whole vehicle',
    'side': 'Side',
    'front': 'Front',
    'back': 'Back',
    'top': 'Top',
    'cockpit': 'Cockpit',
    'wheels': 'Wheel',
  };

  String get _shotName {
    if (_shot == 0) return 'This page';
    final v = _shots[_shot % _shots.length];
    return _viewNames[v] ?? v;
  }

  Future<void> _menu() async {
    final choice = await showCreatorMenu(
      context,
      input: this,
      pages: () => creatorMenuPages(
        context,
        subject: SubjectKind.vehicles,
        name: ctl.design.name,
        canUndo: ctl.canUndo,
        canRedo: ctl.canRedo,
        look: s.look,
        backdrop: _backdrop,
        shot: _shotName,
        onLook: toggleLook,
        onBackdrop: (d) {
          saveBackdrop(Shell.of(context).settings, _backdrop.step(d));
          setState(() {});
        },
        onShot: (d) => _goShot(_shot + d + _shots.length),
        loadLabel: 'Load vehicle',
      ),
    );
    if (!mounted) return;
    switch (choice) {
      case 'library':
        await openLoad();
      case 'undo':
        ctl.undo();
        sfx.play(Blip.back);
      case 'redo':
        ctl.redo();
        sfx.play(Blip.select);
      case 'name':
        await rename();
      case 'save':
        await save();
      case 'saves':
        await openLoad(mine: true);
      case 'load':
        await loadFromLocker();
      case 'glb':
        await exportGlb();
      case 'png':
        await exportPng();
      case 'random':
        _randomise(all: true);
      case 'subject:character':
        widget.onSubject(SubjectKind.character);
      case 'subject:rides':
        widget.onSubject(SubjectKind.rides);
      case 'subject:weapons':
        widget.onSubject(SubjectKind.weapons);
      case 'subject:rooms':
        widget.onSubject(SubjectKind.rooms);
      case 'subject:items':
        widget.onSubject(SubjectKind.items);
      case 'subject:monsters':
        widget.onSubject(SubjectKind.monsters);
      case 'subject:cars':
        widget.onSubject(SubjectKind.cars);
      case 'help':
        setState(() => helpOpen = true);
      case 'effects':
        await openEffects(
          context,
          pad: inputMode == InputMode.pad ? padKind : null,
        );
      // (The suite's own tools: the same in every creator.)
      case 'gameui':
        await openGameUi(
          context,
          pad: inputMode == InputMode.pad ? padKind : null,
        );
      case 'sounds':
        await openSounds(
          context,
          sfx: sfx,
          pad: inputMode == InputMode.pad ? padKind : null,
        );
      case 'fonts':
        await openFonts(
          context,
          pad: inputMode == InputMode.pad ? padKind : null,
        );
      case 'gamepack':
        await openGamePack(
          context,
          look: s.look,
          pad: inputMode == InputMode.pad ? padKind : null,
        );
      case 'settings':
        await openShellPage(context, const SettingsPage());
      case 'about':
        await openShellPage(context, const AboutShellPage());
    }
  }

  // ------------------------------------------------------------ building

  @override
  Widget build(BuildContext context) {
    _syncNav();
    final d = ctl.design;
    String label(String slot) =>
        VehicleKit.slot(slot)!.option(VehicleKit.slot(slot)!.valueIn(d))!.label;
    return inputScope(
      child: Focus(
        focusNode: _root,
        autofocus: true,
        onKeyEvent: _onKey,
        child: Scaffold(
          backgroundColor: Cc.ink,
          body: SafeArea(
            child: CreatorFrame(
              input: this,
              tabs: [for (final c in _cats) (c.icon, c.label)],
              category: cat,
              onCategory: goCategory,
              pages: [for (final p in category.pages) p.label],
              page: _pageIndex,
              onPage: goPage,
              name: d.name,
              caption:
                  '${label('body')} on ${label('chassis')} · '
                  '${category.label} › ${page.label}',
              shot: _shotName,
              onMenu: _menu,
              onView: _cycleView,
              onRename: rename,
              onUndo: ctl.canUndo ? ctl.undo : null,
              onShuffle: _randomise,
              shuffleTip: category.area == null
                  ? 'Randomise everything'
                  : 'Randomise the ${category.label.toLowerCase()}',
              stage: VehicleStage(
                key: _stageKey,
                controller: ctl,
                factory: s.factory!,
                cam: cam,
                look: s.look,
                backdrop: _backdrop,
              ),
              panel: (compact) => RowPanel(
                key: ValueKey('vehicle/${category.id}/${page.label}'),
                nav: nav,
                rows: nav.rows(),
                showCursor: inputMode != InputMode.touch,
                compact: compact,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
