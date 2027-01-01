part of '../home.dart';

/// What the Item Creator keeps while the creator is elsewhere: the
/// item and its undo history, where its camera was, the page it was
/// on, and the services that build its models and pictures.
class ItemSession {
  ItemSession({
    this.library,
    ItemController? controller,
    this.category = 0,
    int page = 0,
  }) : ctl = controller ?? ItemController() {
    if (page != 0) pages[category] = page;
  }
  final ItemController ctl;
  final cam = ItemCam();
  int category;
  final pages = <int, int>{};
  FacetLook look = FacetLook.ps1;
  bool lookRead = false;

  /// The id of the save the item was loaded from (or last saved as).
  String? get savedId => ctl.savedId;
  set savedId(String? id) => ctl.savedId = id;
  ItemLibrary? library;
  ItemFactory? factory;
  ItemThumbs? thumbs;
}

/// The Item Creator: the same screen as the other creators (title bar,
/// categories, pages, preview), over a [ItemSession]. It never shows a
/// character (seat fit is checked in item_kit's tests).
class ItemHome extends StatefulWidget {
  const ItemHome({
    super.key,
    required this.session,
    required this.sfx,
    required this.onSubject,
  });
  final ItemSession session;
  final Sfx sfx;

  /// Goes over to another creator.
  final ValueChanged<SubjectKind> onSubject;

  @override
  State<ItemHome> createState() => ItemHomeState();
}

class ItemHomeState extends State<ItemHome> with CreatorInput<ItemHome> {
  ItemSession get s => widget.session;
  ItemController get ctl => s.ctl;
  ItemCam get cam => s.cam;
  Sfx get sfx => widget.sfx;

  final _stageKey = GlobalKey<ItemStageState>();
  final _root = FocusNode(debugLabel: 'item creator');
  late final PanelNav nav = PanelNav(sfx: sfx);
  int _shot = 0;

  List<ItemCategory> get _cats => itemCategoriesFor(ctl.design.family);
  int get cat => s.category.clamp(0, _cats.length - 1);
  ItemCategory get category => _cats[cat];
  int get _pageIndex => (s.pages[cat] ?? 0).clamp(0, category.pages.length - 1);
  ItemPage get page => category.pages[_pageIndex];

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
      s.factory = ItemFactory(inline: studio.factory.inline);
      s.thumbs = ItemThumbs(s.factory!, enabled: studio.thumbs.enabled);
    }
    if (!s.lookRead) {
      s.lookRead = true;
      s.look = savedLook(Shell.of(context).settings);
    }
    if (s.library == null) {
      s.library = ItemLibrary(Shell.of(context).storage);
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

  ItemCtx? get itemCtx =>
      s.thumbs == null ? null : ItemCtx(ctl, s.look, s.thumbs!, shake: _shake);

  void _shake() {
    _stageKey.currentState?.shake();
    sfx.play(Blip.select);
  }

  void _syncNav() {
    nav.source = () {
      final c = itemCtx;
      return c == null ? const [] : page.rows(c);
    };
    nav.showPage('item/${category.id}/${page.label}');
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

  static const _views = [
    'item',
    'front',
    'back',
    'label',
    'cap',
    'top',
    'full',
  ];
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
      title: 'Name this item',
      initial: was.isEmpty ? 'Item' : was,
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
      bytes: itemBytes(d),
      extension: 'json',
      tags: ['item', d.family, ItemKit.mainPart(d), 'character creator'],
      thumbnail: thumb,
      extra: const {'kind': GameItemDesign.kind},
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
      kinds: const {GameItemDesign.kind},
    );
    if (info == null) return;
    final bytes = await locker.read(info);
    if (bytes == null) return;
    final d = readDesign(bytes, itemFromBytes);
    if (d != null) {
      ctl.load(d);
      ctl.startSlot();
      sfx.play(Blip.select);
    } else {
      _snack('"${info.name}" is not an item');
    }
  }

  /// The Load screen: the ready-made items and the ones saved on this
  /// device, as pictures ([mine]: open on the saved ones).
  Future<void> openLoad({bool mine = false}) async {
    final thumbs = s.thumbs;
    if (thumbs == null) return;
    final d = ctl.design;
    IconData icon(GameItemDesign r) => switch (r.family) {
      'key' => Icons.vpn_key,
      'coin' => Icons.monetization_on,
      'gem' => Icons.diamond,
      'book' => Icons.menu_book,
      'box' => Icons.inventory_2,
      'spikeball' => Icons.brightness_7,
      'orb' => Icons.blur_circular,
      'mushroom' => Icons.forest,
      'desk' => Icons.desk,
      'chest' => Icons.lock_outline,
      'cure' => Icons.medical_services_outlined,
      'supply' => Icons.build_outlined,
      'keyitem' => Icons.badge_outlined,
      'scrap' => Icons.settings_outlined,
      'drop' => Icons.pets_outlined,
      'material' => Icons.diamond_outlined,
      'trinket' => Icons.auto_awesome_outlined,
      'ammo' => Icons.adjust,
      'bomb' => Icons.crisis_alert,
      'pickup' => Icons.volunteer_activism,
      'food' => Icons.breakfast_dining_outlined,
      _ => Icons.local_drink,
    };
    Widget art(GameItemDesign r) =>
        ItemThumb(thumbs: thumbs, design: r, shot: 'full', look: s.look);
    final saved = s.library?.items ?? const <GameItemDesign>[];
    final ready = LoadTab('Ready-made', [
      for (final (name, r, on) in readyItems(d))
        LoadTile(
          name,
          (r, false),
          icon: icon(r),
          art: () => art(r),
          selected: on,
        ),
    ], empty: 'No ready-made items.');
    final own = LoadTab(
      'My items',
      [
        for (final r in saved)
          LoadTile(
            r.name,
            (r, true),
            icon: icon(r),
            art: () => art(r),
            selected: sameItem(d, r),
            delete: () => s.library!.delete(r),
          ),
      ],
      empty: 'No items saved yet: Save is in this menu.',
      counted: true,
    );
    final pick = await showLoad<(GameItemDesign, bool)>(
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

  /// The item as a 3D model with its game data beside it
  /// (`<name>.glb` and `<name>.item.json`); the model is kept in the
  /// Locker's Models too.
  Future<void> exportGlb() => tellTrouble(_snack, () async {
    final services = Shell.of(context);
    final d = ctl.design;
    final job = (d.toJson(), s.look.index);
    final glb = await runInBackground(itemGlbJob, job);
    final side = await runInBackground(itemSidecarJob, job);
    if (!mounted) return;
    final base = Exports.fileName(d.name, 'item');
    final msg = await Exports.save(
      services.exporter,
      '$base.glb',
      glb,
      pad: inputMode == InputMode.pad,
      mimeType: 'model/gltf-binary',
      companions: {'.item.json': utf8.encode(side)},
    );
    final locker = services.locker;
    if (locker.ready) {
      await locker.save(
        type: AssetType.model,
        name: d.name,
        bytes: glb,
        extension: 'glb',
        tags: ['item', d.family, ItemKit.mainPart(d), 'character creator'],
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
      '${Exports.fileName(d.name, 'item')}.png',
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
        tags: ['item', d.family, ItemKit.mainPart(d), 'character creator'],
        thumbnail: await picture(256),
      );
    }
    if (msg != null) _snack(msg);
  });

  bool _iconBusy = false;

  /// A small menu picture of the item (icons.dart), saved to the
  /// Locker's Pictures under its name.
  Future<void> makeIcon() => tellTrouble(_snack, () async {
    if (_iconBusy) return;
    final locker = Shell.of(context).locker;
    if (!locker.ready && !await locker.connect()) {
      _snack('Icons need the Asset Locker');
      return;
    }
    if (!mounted) return;
    _iconBusy = true;
    final d = ctl.design;
    final model = s.factory!.build(d, s.look);
    try {
      final png = await itemIconPng(await model, GraphicsSafety.stage(s.look));
      final name = iconName(d.name, familyOf(d.family).noun);
      await locker.save(
        type: AssetType.picture,
        name: name,
        bytes: png,
        extension: 'png',
        tags: [
          'item',
          d.family,
          ItemKit.mainPart(d),
          'character creator',
          'icon',
        ],
        thumbnail: png,
        extra: const {'icon': 'item'},
      );
      sfx.play(Blip.save);
      _snack('Saved the icon of "$name" (Asset Locker: Pictures)');
    } finally {
      _iconBusy = false;
    }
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
    'full': 'Everything',
    'item': 'Whole item',
    'front': 'Front',
    'back': 'Back',
    'label': 'Label',
    'cap': 'Cap',
    'top': 'From above',
  };

  String get _shotName {
    if (_shot == 0) return 'This page';
    final v = _shots[_shot % _shots.length];
    return switch ((ctl.design.family, v)) {
      ('key', 'label') => 'Bow',
      ('key', 'cap') => 'Bit',
      ('coin', 'label') => 'Face',
      ('coin', 'cap') => 'Edge',
      ('gem', 'label') => 'Close up',
      ('gem', 'cap') => 'Table',
      ('book', 'label') => 'Cover',
      ('book', 'cap') => 'Spine',
      ('box', 'label') => 'Front',
      ('box', 'cap') => 'From above',
      ('spikeball', 'label') => 'Close up',
      ('spikeball', 'cap') => 'Fitting',
      ('orb', 'label') => 'Close up',
      ('orb', 'cap') => 'From above',
      ('mushroom', 'label') => 'Cap',
      ('mushroom', 'cap') => 'Stem',
      _ => _viewNames[v] ?? v,
    };
  }

  Future<void> _menu() async {
    final choice = await showCreatorMenu(
      context,
      input: this,
      pages: () => creatorMenuPages(
        context,
        subject: SubjectKind.items,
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
        loadLabel: 'Load item',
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
      case 'icon':
        await makeIcon();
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
      case 'subject:vehicles':
        widget.onSubject(SubjectKind.vehicles);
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
    final family = familyOf(d.family).label;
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
                  '$family: ${ItemKit.mainLabel(d)} · '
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
              stage: ItemStage(
                key: _stageKey,
                controller: ctl,
                factory: s.factory!,
                cam: cam,
                look: s.look,
                backdrop: _backdrop,
              ),
              panel: (compact) => RowPanel(
                key: ValueKey('item/${category.id}/${page.label}'),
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
