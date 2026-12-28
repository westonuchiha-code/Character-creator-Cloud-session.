part of '../home.dart';

/// What the Car Creator keeps while the creator is elsewhere: the car
/// and its undo history, where its camera was, the page it was on, the
/// night preview, and the services that build its models and pictures.
class CarSession {
  CarSession({
    this.library,
    CarController? controller,
    this.category = 0,
    int page = 0,
  }) : ctl = controller ?? CarController() {
    if (page != 0) pages[category] = page;
  }
  final CarController ctl;
  final cam = CarCam();
  int category;
  final pages = <int, int>{};
  FacetLook look = FacetLook.ps1;
  bool lookRead = false;

  /// The night preview (the Lights pages' switch): a dark scene, the
  /// car's lamps and glow on.
  bool night = false;

  /// How the taxi and patrol lamps show (the Taxi and patrol category's
  /// Lamps page): a preview only, kept while the creator is elsewhere.
  CarServiceShow service = const CarServiceShow();

  /// How far down each side window is shown (the Body category's Windows
  /// page): a preview only, kept while the creator is elsewhere.
  Map<String, double> windows = const {};

  /// The feeling or status effect played on the Feelings pages (null:
  /// none): a preview only.
  String? act;

  /// The id of the save the car was loaded from (or last saved as).
  String? get savedId => ctl.savedId;
  set savedId(String? id) => ctl.savedId = id;
  CarLibrary? library;
  CarFactory? factory;
  CarThumbs? thumbs;
}

/// The Car Creator: the same screen as the other creators (title bar,
/// categories, pages, preview), over a [CarSession]. Each page has its
/// own camera; Engine opens the bonnet, Interior the doors.
class CarHome extends StatefulWidget {
  const CarHome({
    super.key,
    required this.session,
    required this.sfx,
    required this.onSubject,
  });
  final CarSession session;
  final Sfx sfx;

  /// Goes over to another creator.
  final ValueChanged<SubjectKind> onSubject;

  @override
  State<CarHome> createState() => CarHomeState();
}

class CarHomeState extends State<CarHome> with CreatorInput<CarHome> {
  CarSession get s => widget.session;
  CarController get ctl => s.ctl;
  CarCam get cam => s.cam;
  Sfx get sfx => widget.sfx;

  final _stageKey = GlobalKey<CarStageState>();
  final _root = FocusNode(debugLabel: 'car creator');
  late final PanelNav nav = PanelNav(sfx: sfx);
  int _shot = 0;

  List<CarCategory> get _cats => carCategories;
  int get cat => s.category.clamp(0, _cats.length - 1);
  CarCategory get category => _cats[cat];
  int get _pageIndex => (s.pages[cat] ?? 0).clamp(0, category.pages.length - 1);
  CarPage get page => category.pages[_pageIndex];

  @override
  void initState() {
    super.initState();
    ctl.addListener(_changed);
    nav.addListener(_redraw);
    cam.go(carShotOf(page.view));
    startInput();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (s.factory == null) {
      final studio = Studio.of(context);
      s.factory = CarFactory(inline: studio.factory.inline);
      s.thumbs = CarThumbs(s.factory!, enabled: studio.thumbs.enabled);
    }
    if (!s.lookRead) {
      s.lookRead = true;
      s.look = savedLook(Shell.of(context).settings);
    }
    if (s.library == null) {
      s.library = CarLibrary(Shell.of(context).storage);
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

  CarCtx? get carCtx => s.thumbs == null
      ? null
      : CarCtx(
          ctl,
          s.look,
          s.thumbs!,
          night: s.night,
          onNight: setNight,
          service: s.service,
          onService: setService,
          windows: s.windows,
          onWindows: setWindows,
          act: s.act,
          onAct: setAct,
          typeText: _typeText,
          pickPicture: _pickWrapPicture,
        );

  /// Switches the night preview on or off.
  void setNight(bool on) {
    if (on == s.night) return;
    setState(() => s.night = on);
    sfx.play(Blip.select);
  }

  /// Shows the taxi and patrol lamps as [show] says.
  void setService(CarServiceShow show) {
    if (show == s.service) return;
    setState(() => s.service = show);
    sfx.play(Blip.select);
  }

  /// Shows the side windows as far down as [windows] says.
  void setWindows(Map<String, double> windows) {
    if (windows.length == s.windows.length &&
        windows.entries.every((e) => s.windows[e.key] == e.value)) {
      return;
    }
    setState(() => s.windows = windows);
    sfx.play(Blip.select);
  }

  /// Plays the feeling or status effect [name] on the car (null: none).
  void setAct(String? name) {
    if (name == s.act) return;
    setState(() => s.act = name);
    sfx.play(Blip.select);
  }

  Future<String?> _typeText(BuildContext context, CarText t) {
    final chars = t.allowed.split('').map(RegExp.escape).join('|');
    return askText(
      context,
      title: t.label,
      initial: t.valueIn(ctl.design),
      maxLength: t.maxLength.clamp(1, 24),
      allowed: RegExp('^(?:$chars)\$', caseSensitive: false),
      upper: true,
      pad: inputMode == InputMode.pad ? padKind : null,
    );
  }

  /// A picture for the car's wrap: the portrait of a saved character, or
  /// a picture from the Locker.
  Future<CarPicture?> _pickWrapPicture(
    BuildContext context, {
    required bool character,
  }) async {
    final locker = Shell.of(context).locker;
    if (!locker.ready && !await locker.connect()) return null;
    if (!context.mounted) return null;
    final pad = inputMode == InputMode.pad ? padKind : null;
    final info = character
        ? await pickCreation(
            context,
            locker,
            pad: pad,
            kinds: const {CharacterDesign.kind},
          )
        : await pickFromLocker(
            context,
            locker,
            types: const [AssetType.picture],
          );
    if (info == null) return null;
    final bytes = await locker.read(info);
    if (bytes == null) return null;
    if (!character) {
      final pic = await wrapPictureOfBytes(bytes);
      if (pic == null) _snack('"${info.name}" is not a picture');
      return pic;
    }
    try {
      final d = CharacterDesign.fromJson(jsonDecode(utf8.decode(bytes)));
      return await wrapPictureOfCharacter(d, s.look);
    } on FormatException {
      _snack('"${info.name}" is not a character');
      return null;
    }
  }

  void _syncNav() {
    nav.source = () {
      final c = carCtx;
      return c == null ? const [] : page.rows(c);
    };
    nav.showPage('car/${category.id}/${page.label}');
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
    cam.go(carShotOf(page.view));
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
    ctl.randomise(all ? null : category.areas);
    if (all) ctl.startSlot();
    sfx.play(Blip.random);
  }

  static const _views = [
    'full',
    'side',
    'front',
    'back',
    'wheel',
    'cabin',
    'engine',
    'under',
  ];
  List<String> get _shots => [carShotOf(page.view), ..._views];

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
    if (st == null || st.car == null) return null;
    final img = await st.snapshot(ui.Size(size + 0.0, size + 0.0));
    final bytes = await img.toByteData(format: ui.ImageByteFormat.png);
    return bytes?.buffer.asUint8List();
  }

  Future<void> save() => tellTrouble(_snack, () async {
    final lib = s.library!;
    final was = ctl.design.name.trim();
    final name = await askSaveName(
      context,
      title: 'Name this car',
      initial: was.isEmpty ? 'Car' : was,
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
      bytes: carBytes(d),
      extension: 'json',
      tags: ['car', d.body, 'character creator'],
      thumbnail: thumb,
      extra: const {'kind': CarDesign.kind},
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
      kinds: const {CarDesign.kind},
    );
    if (info == null) return;
    final bytes = await locker.read(info);
    if (bytes == null) return;
    final d = readDesign(bytes, carFromBytes);
    if (d != null) {
      ctl.load(d);
      ctl.startSlot();
      sfx.play(Blip.select);
    } else {
      _snack('"${info.name}" is not a car');
    }
  }

  /// The Load screen: the ready-made cars and the ones saved on this
  /// device, as pictures ([mine]: open on the saved ones).
  Future<void> openLoad({bool mine = false}) async {
    final thumbs = s.thumbs;
    if (thumbs == null) return;
    final d = ctl.design;
    Widget art(CarDesign r) =>
        CarThumb(thumbs: thumbs, design: r, view: 'full', look: s.look);
    final saved = s.library?.items ?? const <CarDesign>[];
    final ready = LoadTab('Ready-made', [
      for (final (name, r, on) in readyCars(d))
        LoadTile(
          name,
          (r, false),
          icon: Icons.directions_car_filled,
          art: () => art(r),
          selected: on,
        ),
    ], empty: 'No ready-made cars.');
    final own = LoadTab(
      'My cars',
      [
        for (final r in saved)
          LoadTile(
            r.name,
            (r, true),
            icon: Icons.directions_car_filled,
            art: () => art(r),
            selected: sameCar(d, r),
            delete: () => s.library!.delete(r),
          ),
      ],
      empty: 'No cars saved yet: Save is in this menu.',
      counted: true,
    );
    final pick = await showLoad<(CarDesign, bool)>(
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

  /// The car as a .glb (car_kit's `exportCarGlb`: nose +Z, everything
  /// shut; EXPORTS.md, "Cars"; every damage stage in it as
  /// [carDamageSetting] says, its feelings as [carActsSetting] says), to the exports folder and the Locker.
  Future<void> exportGlb() => tellTrouble(_snack, () async {
    final services = Shell.of(context);
    final d = ctl.design;
    final glb = await runInBackground(carGlbActsJob, (
      d.toJson(),
      s.look.index,
      services.settings.get(carDamageSetting),
      services.settings.get(carActsSetting),
    ));
    if (!mounted) return;
    final msg = await Exports.save(
      services.exporter,
      '${Exports.fileName(d.name, 'car')}.glb',
      glb,
      pad: inputMode == InputMode.pad,
      mimeType: 'model/gltf-binary',
    );
    final locker = services.locker;
    if (locker.ready) {
      await locker.save(
        type: AssetType.model,
        name: d.name,
        bytes: glb,
        extension: 'glb',
        tags: ['car', d.body, 'character creator'],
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
      '${Exports.fileName(d.name, 'car')}.png',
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
        tags: ['car', d.body, 'character creator'],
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
    'full': 'Whole car',
    'side': 'Side',
    'front': 'Front',
    'back': 'Back',
    'wheel': 'Wheel',
    'cabin': 'Cabin',
    'engine': 'Engine bay',
    'under': 'Underside',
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
        subject: SubjectKind.cars,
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
        loadLabel: 'Load car',
        lighting: ctl.design.lighting,
        onLighting: (d) => ctl.set(
          ctl.design.withLighting(stepLighting(ctl.design.lighting, d)),
          group: 'lighting',
        ),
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
      case 'subject:vehicles':
        widget.onSubject(SubjectKind.vehicles);
      case 'subject:monsters':
        widget.onSubject(SubjectKind.monsters);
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
    final body = CarKit.bodyOf(d);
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
                  '${body.label} · ${d.drive == Drive.lhd ? 'LHD' : 'RHD'} · '
                  '${category.label} › ${page.label}',
              shot: _shotName,
              onMenu: _menu,
              onView: _cycleView,
              onRename: rename,
              onUndo: ctl.canUndo ? ctl.undo : null,
              onShuffle: _randomise,
              shuffleTip: 'Randomise the ${category.label.toLowerCase()}',
              stage: CarStage(
                key: _stageKey,
                controller: ctl,
                factory: s.factory!,
                cam: cam,
                look: s.look,
                backdrop: _backdrop,
                view: page.view,
                night: s.night,
                service: s.service,
                windows: s.windows,
                act: category.id == carActsCategory ? s.act : null,
              ),
              panel: (compact) => RowPanel(
                key: ValueKey('car/${category.id}/${page.label}'),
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
