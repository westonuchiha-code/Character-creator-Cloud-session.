part of '../home.dart';

/// What the Monster Creator keeps while the creator is elsewhere: the
/// monster and its undo history, where its camera was, the page it was
/// on, the move on show, and the services that build its models and
/// pictures.
class MonsterSession {
  MonsterSession({
    this.library,
    MonsterController? controller,
    this.category = 0,
    int page = 0,
  }) : ctl = controller ?? MonsterController() {
    if (page != 0) pages[category] = page;
  }
  final MonsterController ctl;
  final cam = MonsterCam();
  int category;
  final pages = <int, int>{};
  FacetLook look = FacetLook.ps1;
  bool lookRead = false;

  /// The move the preview plays.
  String move = 'idle';

  /// The id of the save the monster was loaded from (or last saved as).
  String? get savedId => ctl.savedId;
  set savedId(String? id) => ctl.savedId = id;
  MonsterLibrary? library;
  MonsterFactory? factory;
  MonsterThumbs? thumbs;
}

/// The Monster Creator: the same screen as the other creators (title
/// bar, categories, pages, preview), over a [MonsterSession]. Each page
/// has its own camera; Moves plays the monster's moves.
class MonsterHome extends StatefulWidget {
  const MonsterHome({
    super.key,
    required this.session,
    required this.sfx,
    required this.onSubject,
  });
  final MonsterSession session;
  final Sfx sfx;

  /// Goes over to another creator.
  final ValueChanged<SubjectKind> onSubject;

  @override
  State<MonsterHome> createState() => MonsterHomeState();
}

class MonsterHomeState extends State<MonsterHome>
    with CreatorInput<MonsterHome> {
  MonsterSession get s => widget.session;
  MonsterController get ctl => s.ctl;
  MonsterCam get cam => s.cam;
  Sfx get sfx => widget.sfx;

  final _stageKey = GlobalKey<MonsterStageState>();
  final _root = FocusNode(debugLabel: 'monster creator');
  late final PanelNav nav = PanelNav(sfx: sfx);
  int _shot = 0;

  List<MonsterCategory> get _cats => monsterCategoriesOf(ctl.type);
  int get cat => s.category.clamp(0, _cats.length - 1);
  MonsterCategory get category => _cats[cat];
  int get _pageIndex => (s.pages[cat] ?? 0).clamp(0, category.pages.length - 1);
  MonsterPage get page => category.pages[_pageIndex];

  @override
  void initState() {
    super.initState();
    _type = ctl.type.id;
    ctl.addListener(_changed);
    nav.addListener(_redraw);
    cam.go(page.view);
    startInput();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (s.factory == null) {
      final studio = Studio.of(context);
      s.factory = MonsterFactory(inline: studio.factory.inline);
      s.thumbs = MonsterThumbs(s.factory!, enabled: studio.thumbs.enabled);
    }
    s.factory!.open = true;
    if (!s.lookRead) {
      s.lookRead = true;
      s.look = savedLook(Shell.of(context).settings);
    }
    if (s.library == null) {
      s.library = MonsterLibrary(Shell.of(context).storage);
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
    s.factory?.open = false;
    super.dispose();
  }

  String? _type;

  void _changed() {
    if (!mounted) return;
    final t = ctl.type;
    if (_type != null && _type != t.id) {
      // (Another kind of monster: its own pages, and the move it shows
      // itself off in.)
      s.move = t.showMove;
      _type = t.id;
      _arrive();
    }
    _type = t.id;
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

  MonsterCtx? get monsterCtx => s.thumbs == null
      ? null
      : MonsterCtx(ctl, s.look, s.thumbs!, move: s.move, onMove: setMove);

  /// Plays move [id] on the preview.
  void setMove(String id) {
    if (id == s.move) return;
    setState(() => s.move = id);
    sfx.play(Blip.select);
  }

  void _syncNav() {
    nav.source = () {
      final c = monsterCtx;
      return c == null ? const [] : page.rows(c);
    };
    nav.showPage('monster/${category.id}/${page.label}');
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
    cam.go(page.view);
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

  int _moveSeed = 0;

  void _randomise({bool all = false}) {
    if (!all && category.areas.isEmpty) {
      // (The Moves page: another move.)
      final others = [
        for (final m in ctl.type.moves)
          if (m.id != s.move) m.id,
      ];
      setMove(others[(++_moveSeed * 7) % others.length]);
      return;
    }
    ctl.randomise(all ? null : category.areas);
    if (all) ctl.startSlot();
    sfx.play(Blip.random);
  }

  static const _views = ['full', 'side', 'top', 'face', 'back'];
  List<String> get _shots => [page.view, ..._views];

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
    if (st == null || st.monster == null) return null;
    final img = await st.snapshot(ui.Size(size + 0.0, size + 0.0));
    final bytes = await img.toByteData(format: ui.ImageByteFormat.png);
    return bytes?.buffer.asUint8List();
  }

  List<String> _tags(MonsterDesign d) => [
    'monster',
    d.type,
    'character creator',
  ];

  Future<void> save() => tellTrouble(_snack, () async {
    final lib = s.library!;
    final was = ctl.design.name.trim();
    final name = await askSaveName(
      context,
      title: 'Name this monster',
      initial: was.isEmpty ? 'Monster' : was,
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
      bytes: monsterBytes(d),
      extension: 'json',
      tags: _tags(d),
      thumbnail: thumb,
      extra: const {'kind': MonsterDesign.kind},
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
      kinds: const {MonsterDesign.kind},
    );
    if (info == null) return;
    final bytes = await locker.read(info);
    if (bytes == null) return;
    final d = readDesign(bytes, monsterFromBytes);
    if (d != null) {
      ctl.load(d);
      ctl.startSlot();
      sfx.play(Blip.select);
    } else {
      _snack('"${info.name}" is not a monster');
    }
  }

  /// The Load screen: the ready-made monsters and the ones saved on this
  /// device, as pictures ([mine]: open on the saved ones).
  Future<void> openLoad({bool mine = false}) async {
    final thumbs = s.thumbs;
    if (thumbs == null) return;
    final d = ctl.design;
    Widget art(MonsterDesign r) =>
        MonsterThumb(thumbs: thumbs, design: r, view: 'full', look: s.look);
    final saved = s.library?.items ?? const <MonsterDesign>[];
    final ready = LoadTab('Ready-made', [
      for (final (name, r, on) in readyMonsters(d))
        LoadTile(
          name,
          (r, false),
          icon: Icons.pest_control_outlined,
          art: () => art(r),
          selected: on,
        ),
    ], empty: 'No ready-made monsters.');
    final own = LoadTab(
      'My monsters',
      [
        for (final r in saved)
          LoadTile(
            r.name,
            (r, true),
            icon: Icons.pest_control_outlined,
            art: () => art(r),
            selected: sameMonster(d, r),
            delete: () => s.library!.delete(r),
          ),
      ],
      empty: 'No monsters saved yet: Save is in this menu.',
      counted: true,
    );
    final pick = await showLoad<(MonsterDesign, bool)>(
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

  /// The monster as a .glb (monster_kit's `exportMonsterGlb`: facing +Z,
  /// skinned, every move a named clip; EXPORTS.md), to the exports folder
  /// and the Locker, its pictures beside it ([monsterPictures]).
  Future<void> exportGlb() => tellTrouble(_snack, () async {
    final services = Shell.of(context);
    final d = ctl.design;
    final glb = await runInBackground(monsterGlbVariantsJob, (
      d.toJson(),
      s.look.index,
      services.settings.get(monsterColourwaysSetting),
    ));
    // (A graphics card that will not draw them must not cost the .glb.)
    var pictures = const <String, Uint8List>{};
    Object? noPictures;
    try {
      pictures = await monsterPictures(d);
    } catch (e) {
      noPictures = e;
    }
    // A ready-made monster's rare colours, beside it (EXPORTS.md, Rare
    // colours). (One changed so that a look no longer fits its shape goes
    // without.)
    final stem = Exports.fileName(d.name, 'monster');
    var rare = const <String, Uint8List>{};
    if (rareLooksOf(d).isNotEmpty) {
      try {
        rare = await runInBackground(monsterRareJob, (
          d.toJson(),
          s.look.index,
          stem,
        ));
      } catch (_) {}
    }
    if (!mounted) return;
    final msg = await Exports.save(
      services.exporter,
      '$stem.glb',
      glb,
      pad: inputMode == InputMode.pad,
      mimeType: 'model/gltf-binary',
      companions: {
        ...pictures,
        for (final e in rare.entries) e.key.substring(stem.length): e.value,
      },
    );
    final locker = services.locker;
    if (locker.ready) {
      final info = await locker.save(
        type: AssetType.model,
        name: d.name,
        bytes: glb,
        extension: 'glb',
        tags: _tags(d),
        thumbnail: await picture(256),
      );
      for (final e in pictures.entries) {
        await locker.fs.write(
          '${info.type.folder}/${info.id}${e.key}',
          e.value,
        );
      }
      for (final e in monsterRareFilesAs(rare, stem, info.id).entries) {
        await locker.fs.write('${info.type.folder}/${e.key}', e.value);
      }
    }
    if (msg != null) {
      _snack(
        noPictures == null ? msg : '$msg, without its pictures ($noPictures)',
      );
    }
  });

  Future<void> exportPng() => tellTrouble(_snack, () async {
    final services = Shell.of(context);
    final png = await picture(1024);
    if (png == null) return;
    final d = ctl.design;
    final msg = await Exports.save(
      services.exporter,
      '${Exports.fileName(d.name, 'monster')}.png',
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
        tags: _tags(d),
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
    'full': 'Whole monster',
    'side': 'Side',
    'top': 'From above',
    'face': 'Eyes and jaws',
    'back': 'Abdomen',
  };

  static const _batViewNames = <String, String>{
    'face': 'Face',
    'back': 'Tail',
    'moves': 'Flying room',
  };

  static const _ratViewNames = <String, String>{
    'face': 'Face',
    'side': 'Side, legs',
    'top': 'Markings',
    'back': 'Tail',
    'moves': 'Moving room',
  };

  static const _dogViewNames = <String, String>{
    'face': 'Face',
    'side': 'Side, legs',
    'top': 'From above',
    'back': 'Tail',
    'moves': 'Moving room',
  };

  static const _slimeViewNames = <String, String>{
    'face': 'Face',
    'back': 'Back',
    'inside': 'Inside',
    'moves': 'Moving room',
  };

  static const _scorpionCrabViewNames = <String, String>{
    'side': 'Side, legs',
    'legs': 'Legs',
    'top': 'Shell from above',
    'face': 'Eyes and feelers',
    'back': 'From behind',
    'body': 'Shell and back',
    'claws': 'Claws',
    'tail': 'Tail',
    'moves': 'Moving room',
  };

  static const _junkBirdViewNames = <String, String>{
    'face': 'Face',
    'side': 'Side',
    'back': 'From behind',
    'top': 'From above',
    'moves': 'Moving room',
  };

  static const _junkSnakeViewNames = <String, String>{
    'face': 'Face',
    'side': 'Side',
    'back': 'From behind',
    'top': 'From above',
    'moves': 'Moving room',
  };

  static const _junkApeViewNames = <String, String>{
    'face': 'Face',
    'fists': 'Fists',
    'side': 'Side',
    'back': 'Spine from behind',
    'top': 'From above',
    'moves': 'Moving room',
  };

  static const _junkCatViewNames = <String, String>{
    'face': 'Face',
    'paws': 'Paws',
    'side': 'Side',
    'back': 'Tail from behind',
    'top': 'From above',
    'moves': 'Moving room',
  };

  static const _junkDogViewNames = <String, String>{
    'face': 'Face',
    'side': 'Side',
    'back': 'Tail and haunches',
    'top': 'From above',
    'moves': 'Moving room',
  };

  static const _mushroomViewNames = <String, String>{
    'cap': 'Cap from above',
    'under': 'Under the cap',
    'face': 'Face',
    'arms': 'Arms',
    'legs': 'Legs',
    'side': 'Side',
    'back': 'From behind',
    'moves': 'Moving room',
  };

  static const _fairyViewNames = <String, String>{
    'face': 'Face',
    'crown': 'Hair, feelers and horns',
    'side': 'Side',
    'back': 'Wings',
    'moves': 'Flying room',
  };

  String get _shotName {
    if (_shot == 0) return 'This page';
    final v = _shots[_shot % _shots.length];
    return switch (ctl.type.id) {
          'bat' => _batViewNames[v],
          'rat' => _ratViewNames[v],
          'dog' || 'cat' => _dogViewNames[v],
          'slime' => _slimeViewNames[v],
          'scorpionCrab' => _scorpionCrabViewNames[v],
          'mushroom' => _mushroomViewNames[v],
          'fairy' => _fairyViewNames[v],
          'junkApe' => _junkApeViewNames[v],
          'junkSnake' => _junkSnakeViewNames[v],
          'junkBird' => _junkBirdViewNames[v],
          'junkCat' => _junkCatViewNames[v],
          'junkDog' => _junkDogViewNames[v],
          _ => null,
        } ??
        _viewNames[v] ??
        v;
  }

  Future<void> _menu() async {
    final choice = await showCreatorMenu(
      context,
      input: this,
      pages: () => creatorMenuPages(
        context,
        subject: SubjectKind.monsters,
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
        loadLabel: 'Load monster',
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

  (MonsterDesign, double)? _slimeTall;

  /// A slime's height (its spec, kept for the design it was worked out for).
  double _slimeHeight(MonsterDesign d) {
    final have = _slimeTall;
    if (have != null && identical(have.$1, d)) return have.$2;
    final h = SlimeSpec(d).height;
    _slimeTall = (d, h);
    return h;
  }

  /// A dog's or cat's height at the shoulder, in metres.
  double _dogHeight(MonsterDesign d) {
    final s = DogSpec(d);
    return s.standHeight + s.trunk.point(0.62, 0).y;
  }

  @override
  Widget build(BuildContext context) {
    _syncNav();
    final d = ctl.design;
    final legs = ctl.type.slot('legCount')?.valueIn(d);
    final wings = ctl.type.slider('size');
    final what = legs != null
        ? '$legs legs'
        : ctl.type.id == 'rat'
        ? '${wings?.valueIn(d).toStringAsFixed(2)} m long'
        : ctl.type.id == 'dog' || ctl.type.id == 'cat'
        ? '${_dogHeight(d).toStringAsFixed(2)} m at the shoulder'
        : ctl.type.id == 'slime'
        ? '${_slimeHeight(d).toStringAsFixed(2)} m tall'
        : wings == null
        ? null
        : '${wings.valueIn(d).toStringAsFixed(2)} m${switch (ctl.type.id) {
            'bat' => ' wings',
            'mushroom' || 'fairy' => ' tall',
            _ => '',
          }}';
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
                  '${ctl.type.label} · ${what == null ? '' : '$what · '}'
                  '${category.label} › ${page.label}',
              shot: _shotName,
              onMenu: _menu,
              onView: _cycleView,
              onRename: rename,
              onUndo: ctl.canUndo ? ctl.undo : null,
              onShuffle: _randomise,
              shuffleTip: category.areas.isEmpty
                  ? 'Play another move'
                  : 'Randomise the ${category.label.toLowerCase()}',
              stage: MonsterStage(
                key: _stageKey,
                controller: ctl,
                factory: s.factory!,
                cam: cam,
                look: s.look,
                backdrop: _backdrop,
                move: s.move,
              ),
              panel: (compact) => RowPanel(
                key: ValueKey('monster/${category.id}/${page.label}'),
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
