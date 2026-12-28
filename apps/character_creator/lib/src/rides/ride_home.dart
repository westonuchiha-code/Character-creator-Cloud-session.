part of '../home.dart';

/// What ride mode keeps while the creator is on the character: the ride
/// and its undo history, where its camera was, the page it was on, and
/// the services that build its models and pictures.
class RideSession {
  RideSession({
    this.library,
    RideController? controller,
    this.category = 0,
    int page = 0,
  }) : ctl = controller ?? RideController() {
    if (page != 0) pages[category] = page;
  }
  final RideController ctl;
  final cam = RideCam();
  int category;
  final pages = <int, int>{};
  FacetLook look = FacetLook.ps1;
  bool lookRead = false;

  /// The id of the save the ride was loaded from (or last saved as):
  /// saving replaces just that one. Null: saved as a new one.
  String? get savedId => ctl.savedId;
  set savedId(String? id) => ctl.savedId = id;
  RideLibrary? library;
  RideFactory? factory;
  RideThumbs? thumbs;

  /// The riding move the character plays on the ride (Rider page; null:
  /// the ride alone).
  final rider = ValueNotifier<String?>(null);
}

/// The creator in ride mode: the same screen as the character's (title
/// bar, categories, pages, preview), over a [RideSession].
class RideHome extends StatefulWidget {
  const RideHome({
    super.key,
    required this.session,
    required this.sfx,
    required this.onSubject,
    required this.onLoadCharacter,
    this.onLoadWeapon,
    this.characters,
    this.weapons,
    this.rider,
  });
  final RideSession session;
  final Sfx sfx;

  /// Goes over to another creator (the character, the weapons).
  final ValueChanged<SubjectKind> onSubject;

  /// A character was picked from the Asset Locker while in ride mode.
  final ValueChanged<CharacterDesign> onLoadCharacter;

  /// A weapon was picked from the saves or the Asset Locker.
  final ValueChanged<WeaponDesign>? onLoadWeapon;

  /// The characters and weapons saved on this device (for the saves
  /// screen).
  final CharacterLibrary? characters;
  final WeaponLibrary? weapons;

  /// The character in the Character Creator: it rides the ride on the
  /// Rider page.
  final CharacterDesign? rider;

  @override
  State<RideHome> createState() => RideHomeState();
}

class RideHomeState extends State<RideHome> with CreatorInput<RideHome> {
  RideSession get s => widget.session;
  RideController get ctl => s.ctl;
  RideCam get cam => s.cam;
  Sfx get sfx => widget.sfx;

  final _stageKey = GlobalKey<RideStageState>();
  final _root = FocusNode(debugLabel: 'ride creator');

  /// The page's cursor, its grids and the colour mixer.
  late final PanelNav nav = PanelNav(sfx: sfx);

  /// Where R3 is in the camera shots (0: the page's own).
  int _shot = 0;

  List<RideCategory> get _cats => rideCategories(ctl.type);
  int get cat => s.category.clamp(0, _cats.length - 1);
  RideCategory get category => _cats[cat];
  int get _pageIndex => (s.pages[cat] ?? 0).clamp(0, category.pages.length - 1);
  RidePage get page => category.pages[_pageIndex];

  @override
  void initState() {
    super.initState();
    ctl.addListener(_changed);
    nav.addListener(_redraw);
    s.rider.addListener(_redraw);
    cam.go(page.shot);
    startInput();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (s.factory == null) {
      // (As the character's: on this thread and without pictures in
      // widget tests.)
      final studio = Studio.of(context);
      s.factory = RideFactory(inline: studio.factory.inline);
      s.thumbs = RideThumbs(s.factory!, enabled: studio.thumbs.enabled);
    }
    if (!s.lookRead) {
      s.lookRead = true;
      s.look = savedLook(Shell.of(context).settings);
    }
    if (s.library == null) {
      s.library = RideLibrary(Shell.of(context).storage);
      s.library!.load().then((_) {
        if (mounted) setState(() {});
      });
    }
  }

  @override
  void dispose() {
    ctl.removeListener(_changed);
    nav.removeListener(_redraw);
    s.rider.removeListener(_redraw);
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

  /// What a page needs to build its rows (null until the services are
  /// made).
  RideCtx? get rideCtx => s.thumbs == null
      ? null
      : RideCtx(
          ctl,
          s.look,
          s.thumbs!,
          onShot: (shot) => setState(() => cam.go(shot)),
          rider: s.rider,
          hasRider: widget.rider != null,
        );

  /// Points the cursor's memory at the page on show.
  void _syncNav() {
    nav.source = () {
      final c = rideCtx;
      return c == null ? const [] : page.rows(c);
    };
    nav.showPage('ride/${ctl.type.id}/${category.id}/${page.label}');
  }

  void _snack(String text) {
    // (A save or export still going when the screen changed.)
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
    // (Everything new: a new ride, not the save it came from.)
    if (all) ctl.startSlot();
    sfx.play(Blip.random);
  }

  List<String> get _views => [
    'full',
    for (final f in ctl.type.surfaces) f.shot,
  ];

  /// The shots R3 steps through: the page's own, then each view.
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
    // (A controller's buttons come through PadListener.)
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

  /// The backdrop (a setting, shared with the character's).
  Backdrop get _backdrop => savedBackdrop(Shell.of(context).settings);

  Future<Uint8List?> picture(int size) async {
    final st = _stageKey.currentState;
    if (st == null || st.ride == null) return null;
    final img = await st.snapshot(ui.Size(size + 0.0, size + 0.0));
    final bytes = await img.toByteData(format: ui.ImageByteFormat.png);
    return bytes?.buffer.asUint8List();
  }

  /// Asks what to call the ride being saved: not empty, not another
  /// saved ride's name.
  Future<String?> askRideName() {
    final lib = s.library!;
    final was = ctl.design.name.trim();
    return askSaveName(
      context,
      title: 'Name this ${ctl.type.label.toLowerCase()}',
      initial: was.isEmpty ? ctl.type.label : was,
      taken: (n) => lib.nameTaken(n, exceptId: s.savedId),
      refuse: _snack,
      stillHere: () => mounted,
      pad: inputMode == InputMode.pad ? padKind : null,
    );
  }

  Future<void> save() => tellTrouble(_snack, () async {
    final lib = s.library!;
    final name = await askRideName();
    if (name == null) return;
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
      bytes: rideBytes(d),
      extension: 'json',
      tags: ['ride', d.type, 'character creator'],
      thumbnail: thumb,
      extra: const {'kind': ItemDesign.kind},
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
    );
    if (info == null) return;
    final bytes = await locker.read(info);
    if (bytes == null) return;
    try {
      if (isRideBytes(bytes)) {
        ctl.load(rideFromBytes(bytes));
        ctl.startSlot();
        sfx.play(Blip.select);
      } else if (isWeaponBytes(bytes)) {
        widget.onLoadWeapon?.call(weaponFromBytes(bytes));
      } else {
        // (A character: the creator goes back to it.)
        widget.onLoadCharacter(characterFromBytes(bytes));
      }
    } on Object {
      _snack('"${info.name}" is not a ride, a weapon or a character');
    }
  }

  Future<void> openSaves() async {
    final pick = await showSaves(
      context,
      characters: widget.characters,
      rides: s.library,
      weapons: widget.weapons,
      first: SavesTab.rides,
      pad: inputMode == InputMode.pad ? padKind : null,
    );
    if (!mounted) return;
    switch (pick) {
      case PickRide(:final design):
        ctl.load(design);
        ctl.startSlot(s.library?.savedIdOf(design));
        sfx.play(Blip.select);
      case PickCharacter(:final design):
        widget.onLoadCharacter(design);
      case PickWeapon(:final design):
        widget.onLoadWeapon?.call(design);
      case PickLocker():
        await loadFromLocker();
      case null:
        break;
    }
  }

  /// The Load screen: the ready-made rides of this kind and the ones
  /// saved on this device, as pictures. Picking one makes it the ride (to
  /// undo like any change).
  Future<void> openLoad() async {
    final thumbs = s.thumbs;
    if (thumbs == null) return;
    final d = ctl.design, type = ctl.type;
    Widget art(ItemDesign r) =>
        RideThumb(thumbs: thumbs, design: r, shot: 'full', look: s.look);
    final mine = [
      for (final r in s.library?.items ?? const <ItemDesign>[])
        if (r.type == d.type) r,
    ];
    final kind = type.label.toLowerCase();
    final pick = await showLoad<(ItemDesign, bool)>(
      context,
      title: 'LOAD',
      pad: inputMode == InputMode.pad ? padKind : null,
      tabs: [
        LoadTab('Ready-made', [
          for (final (name, r, on) in readyRides(d, type))
            LoadTile(
              name,
              (r, false),
              icon: Icons.skateboarding,
              art: () => art(r),
              selected: on,
            ),
        ], empty: 'No ready-made ${kind}s.'),
        LoadTab(
          'My ${kind}s',
          [
            for (final r in mine)
              LoadTile(
                r.name,
                (r, true),
                icon: Icons.skateboarding,
                art: () => art(r),
                selected: sameRide(d, r),
                delete: () => s.library!.delete(r),
              ),
          ],
          empty: 'No ${kind}s saved yet: Save is in this menu.',
          counted: true,
        ),
      ],
    );
    if (pick == null || !mounted) return;
    final (r, saved) = pick;
    ctl.set(r);
    ctl.startSlot(saved ? s.library?.savedIdOf(r) : null);
    sfx.play(Blip.select);
  }

  /// The ride as a 3D model file, also kept in the Locker's Models.
  Future<void> exportGlb() => tellTrouble(_snack, () async {
    final services = Shell.of(context);
    final d = ctl.design;
    // (A rider riding a snowboard: its bindings fitted to the rider's
    // shoes, as on the stage.)
    final foot = s.rider.value == null ? null : riderFootFor(d, widget.rider);
    final glb = await runInBackground(rideGlbJob, (
      d.toJson(),
      s.look.index,
      foot?.toJson(),
    ));
    if (!mounted) return;
    final msg = await Exports.save(
      services.exporter,
      '${Exports.fileName(d.name, 'ride')}.glb',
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
        tags: ['ride', d.type, 'character creator'],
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
      '${Exports.fileName(d.name, 'ride')}.png',
      png,
      pad: inputMode == InputMode.pad,
      mimeType: 'image/png',
    );
    // (Pictures go to the Locker's Pictures too.)
    final locker = services.locker;
    if (locker.ready) {
      await locker.save(
        type: AssetType.picture,
        name: d.name,
        bytes: png,
        extension: 'png',
        tags: ['ride', d.type, 'character creator'],
        thumbnail: await picture(256),
      );
    }
    if (msg != null) _snack(msg);
  });

  /// Asks for the ride's name (a controller: on the on-screen keyboard).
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
    'full': 'Whole ride',
    'deck top': 'Top',
    'underside': 'Underside',
  };

  /// The name of the camera shot on show.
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
        subject: SubjectKind.rides,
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
        loadLabel: 'Load ${ctl.type.label.toLowerCase()}',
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
        await openSaves();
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
      case 'subject:weapons':
        widget.onSubject(SubjectKind.weapons);
      case 'subject:rooms':
        widget.onSubject(SubjectKind.rooms);
      case 'subject:vehicles':
        widget.onSubject(SubjectKind.vehicles);
      case 'subject:monsters':
        widget.onSubject(SubjectKind.monsters);
      case 'subject:cars':
        widget.onSubject(SubjectKind.cars);
      case 'subject:items':
        widget.onSubject(SubjectKind.items);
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
              name: ctl.design.name,
              caption: '${ctl.type.label} · ${category.label} › ${page.label}',
              shot: _shotName,
              onMenu: _menu,
              onView: _cycleView,
              onRename: rename,
              onUndo: ctl.canUndo ? ctl.undo : null,
              onShuffle: _randomise,
              shuffleTip: category.area == null
                  ? 'Randomise everything'
                  : 'Randomise the ${category.label.toLowerCase()}',
              stage: RideStage(
                key: _stageKey,
                controller: ctl,
                factory: s.factory!,
                cam: cam,
                look: s.look,
                backdrop: _backdrop,
                rider: widget.rider,
                riderMove: s.rider,
              ),
              panel: (compact) => RowPanel(
                key: ValueKey('ride/${category.id}/${page.label}'),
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
