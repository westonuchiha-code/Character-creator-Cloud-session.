part of '../home.dart';

/// What the Room Creator keeps while the creator is elsewhere: the room
/// and its history, the hand and cursor, its camera, the tab it was on,
/// and its saves.
class RoomSession {
  RoomSession({this.library, RoomController? controller, this.category = 0})
    : ctl = controller ?? RoomController();
  final RoomController ctl;
  final cam = RoomCam();
  int category;
  FacetLook look = FacetLook.ps1;
  bool lookRead = false;

  /// The id of the save the room was loaded from (or last saved as):
  /// saving replaces just that one. Null: saved as a new one.
  String? get savedId => ctl.savedId;
  set savedId(String? id) => ctl.savedId = id;
  RoomLibrary? library;

  /// The Item Creator's saved items (read only: the Objects page's Items).
  ItemLibrary? items;

  /// The Car Creator's saved cars (read only: the Objects page's
  /// Wrecked cars).
  CarLibrary? cars;

  /// Who walked the room last (walk mode).
  CharacterDesign? walker;
}

/// The Room Creator: the same screen as the other creators (tabs along
/// the top, rows on the left, the room on the right). Tabs: Room (size,
/// finishes, the inside view, indoors or outdoors, the floor plan
/// (Shape the floor: the d-pad moves over the grid, A takes floor out or
/// puts it in, B is done), decks with stairs and ramps), Openings (a picture grid of door and
/// window styles: pick one and it is in hand in Place; each one's
/// settings), Objects (a picture grid: pick one and it is in hand in
/// Place), Place (the d-pad moves the cursor on the floor grid, a door
/// or window in hand riding along the nearest wall; A puts down or picks
/// up, B picks up or puts away what is in hand, X copies, LB and RB turn
/// it: a door's way of opening), Logic (pick a thing from the list or
/// click it in the room: its state (a lamp off, on or broken; a chest
/// locked), its links (Link to: the d-pad points the cursor at a target,
/// A links or unlinks it, B is done), its contents and its text; every
/// thing's state under that). The right stick turns the camera round the room; the
/// walls on its side cut away. Inside (View, I, or the Room tab), it
/// stands in the room and the ceiling shows.
class RoomHome extends StatefulWidget {
  const RoomHome({
    super.key,
    required this.session,
    required this.sfx,
    required this.onSubject,
    required this.onLoadCharacter,
    this.characters,
  });
  final RoomSession session;
  final Sfx sfx;
  final ValueChanged<SubjectKind> onSubject;
  final ValueChanged<CharacterDesign> onLoadCharacter;

  /// My characters, for walk mode's pick (only read).
  final CharacterLibrary? characters;

  @override
  State<RoomHome> createState() => RoomHomeState();
}

class RoomHomeState extends State<RoomHome> with CreatorInput<RoomHome> {
  RoomSession get s => widget.session;
  RoomController get ctl => s.ctl;
  RoomCam get cam => s.cam;
  Sfx get sfx => widget.sfx;

  final _stageKey = GlobalKey<RoomStageState>();
  final _root = FocusNode(debugLabel: 'room creator');
  late final PanelNav nav = PanelNav(sfx: sfx);
  int _shot = 0;

  int get cat => s.category.clamp(0, roomCategories.length - 1);
  RoomCategory get category => roomCategories[cat];

  /// Place is on show: the d-pad, A, B and the bumpers drive the cursor.
  bool get placing => category.id == 'place';

  /// Logic is on show.
  bool get logic => category.id == 'logic';
  bool get platforms => category.id == 'platforms';

  /// The Battle page is on show (the spots show on the ground).
  bool get battle => category.id == 'battle';

  /// The Spots page is on show (the marked spots show on the ground; Move
  /// the spots moves them).
  bool get marking => category.id == 'spots';

  /// Moving the battle spots (the Battle page's Move the spots): the
  /// d-pad moves the cursor, A picks up the spot there or puts the one in
  /// hand down, B is done; a click or tap does what A does there.
  bool spotting = false;

  bool get _hasSpots =>
      marking ? ctl.design.marks.isNotEmpty : ctl.design.battle != null;

  void startSpotting() {
    if (spotting || !_hasSpots) return;
    spotting = true;
    padScopes.add(_spotPad);
    sfx.play(Blip.select);
    setState(() {});
  }

  void stopSpotting() {
    if (!spotting) return;
    spotting = false;
    ctl
      ..dropSpot()
      ..dropMark();
    padScopes.remove(_spotPad);
    if (mounted) setState(() {});
  }

  void _spotPad(PadButton b) {
    final (up, right) = cam.gridAxes;
    switch (b) {
      case PadButton.up:
        ctl.moveCursor(up.$1, up.$2);
      case PadButton.down:
        ctl.moveCursor(-up.$1, -up.$2);
      case PadButton.right:
        ctl.moveCursor(right.$1, right.$2);
      case PadButton.left:
        ctl.moveCursor(-right.$1, -right.$2);
      case PadButton.south:
        sfx.play(
          (marking ? ctl.markAction() : ctl.spotAction())
              ? Blip.select
              : Blip.error,
        );
        return;
      case PadButton.west when marking:
        sfx.play(ctl.turnMark(1) ? Blip.select : Blip.error);
        return;
      case PadButton.east || PadButton.start:
        if (ctl.heldSpot != null || ctl.heldMark != null) {
          ctl
            ..dropSpot()
            ..dropMark();
        } else {
          stopSpotting();
        }
        sfx.play(Blip.back);
        return;
      default:
        return;
    }
    sfx.play(Blip.move);
  }

  /// Looks through the battle camera (the Battle page's shot).
  void lookThroughBattle() {
    _shot = 0;
    cam.go('battle');
    sfx.play(Blip.tab);
    setState(() {});
  }

  /// The battle camera where the camera is now.
  void battleCameraHere() {
    final c = cam.camera;
    final f = c.forward;
    ctl.battleCameraFrom(
      (c.position.x, c.position.y, c.position.z),
      (f.x, f.y, f.z),
      c.fov,
    );
    sfx.play(Blip.select);
  }

  /// Pointing at link targets (Logic's Link to): the d-pad moves the
  /// cursor, A links or unlinks what is under it, B is done.
  bool pointing = false;

  /// Starts pointing at the picked object's link targets.
  void startPointing() {
    if (pointing ||
        ctl.picked == null ||
        ctl.design.object(ctl.picked!) == null) {
      return;
    }
    pointing = true;
    padScopes.add(_pointPad);
    sfx.play(Blip.select);
    setState(() {});
  }

  void stopPointing() {
    if (!pointing) return;
    pointing = false;
    padScopes.remove(_pointPad);
    if (mounted) setState(() {});
  }

  /// Shaping the floor plan (the Room page's Shape the floor): the d-pad
  /// moves the cursor over the whole grid, A puts floor in or takes it
  /// out, B is done; a click does the same as A.
  bool shaping = false;

  void startShaping() {
    if (shaping) return;
    shaping = true;
    padScopes.add(_shapePad);
    sfx.play(Blip.select);
    setState(() {});
  }

  void stopShaping() {
    if (!shaping) return;
    shaping = false;
    padScopes.remove(_shapePad);
    if (mounted) setState(() {});
  }

  /// Sculpting the terrain (the Terrain page's Sculpt and paint): the
  /// d-pad moves the brush, A uses it there, X changes what it does, LB
  /// and RB make it smaller and bigger, B is done; a drag on the ground
  /// (the left mouse button, or a finger) brushes along it.
  bool sculpting = false;

  void startSculpting() {
    if (sculpting || ctl.design.terrain == null) return;
    sculpting = true;
    padScopes.add(_sculptPad);
    sfx.play(Blip.select);
    setState(() {});
  }

  void stopSculpting() {
    if (!sculpting) return;
    sculpting = false;
    ctl.endStroke();
    padScopes.remove(_sculptPad);
    if (mounted) setState(() {});
  }

  void _sculptPad(PadButton b) {
    final (up, right) = cam.gridAxes;
    // (A metre a press: big ground is crossed quickly.)
    const k = 2;
    switch (b) {
      case PadButton.up:
        ctl.moveCursor(up.$1 * k, up.$2 * k);
      case PadButton.down:
        ctl.moveCursor(-up.$1 * k, -up.$2 * k);
      case PadButton.right:
        ctl.moveCursor(right.$1 * k, right.$2 * k);
      case PadButton.left:
        ctl.moveCursor(-right.$1 * k, -right.$2 * k);
      case PadButton.south:
        final (x, z) = ctl.design.cellCentre(ctl.cursorX, ctl.cursorZ);
        sfx.play(ctl.sculptAt(x, z) ? Blip.select : Blip.error);
        return;
      case PadButton.west:
        ctl.stepTool(1);
        sfx.play(Blip.tab);
        return;
      case PadButton.l1:
        ctl.stepBrush(-1);
        sfx.play(Blip.tab);
        return;
      case PadButton.r1:
        ctl.stepBrush(1);
        sfx.play(Blip.tab);
        return;
      case PadButton.east || PadButton.start:
        stopSculpting();
        sfx.play(Blip.back);
        return;
      default:
        return;
    }
    sfx.play(Blip.move);
  }

  // ------------------------------------------------------------ walk mode

  /// Walk mode (the menu's Walk around): a character walks the room.
  RoomWalk? walk;
  final walkKey = GlobalKey<RoomWalkStageState>();

  /// Tests: the walk stick held (x right, y away from the camera).
  ({double mx, double my, bool run})? walkStick;

  /// When each d-pad direction was last pressed (it repeats while held).
  final _dpadAt = <PadButton, Duration>{};
  final _clock = Stopwatch()..start();

  /// The characters to walk with: the ready-made ones, then My
  /// characters (read only: walking never saves or changes them).
  static final readyMade = [
    for (final (name, base) in [
      ('Juno', junoDesign),
      ('Kei', keiDesign),
      ('Bo', boDesign),
    ])
      base.copyWith(name: name),
  ];

  /// Asks who walks (unless [who] is given), then walks the room as it
  /// is now.
  Future<void> startWalk([CharacterDesign? who]) async {
    if (walk != null) return;
    final studio = Studio.of(context);
    final factory = studio.factory;
    who ??= await _pickWalker(studio);
    if (who == null || !mounted) return;
    stopPointing();
    stopShaping();
    stopSculpting();
    stopSpotting();
    nav.closeLayers();
    final w = RoomWalk(ctl.design, who);
    s.walker = who;
    setState(() => walk = w);
    sfx.play(Blip.select);
    try {
      final model = await factory.build(who, s.look);
      if (!mounted || walk != w) return;
      await w.load(model);
    } catch (e, st) {
      FlutterError.reportError(FlutterErrorDetails(exception: e, stack: st));
      if (mounted && walk == w) {
        _snack('${who.name} could not be built to walk');
        stopWalk();
      }
      return;
    }
    if (mounted) setState(() {});
  }

  Future<CharacterDesign?> _pickWalker(Studio studio) {
    final mine = widget.characters?.items ?? const <CharacterDesign>[];
    final last = s.walker;
    Widget Function() art(CharacterDesign d) =>
        () => Studio(
          factory: studio.factory,
          thumbs: studio.thumbs,
          child: CharThumb(design: d, framing: Framing.full, look: s.look),
        );
    return showLoad<CharacterDesign>(
      context,
      title: 'WHO WALKS?',
      pad: inputMode == InputMode.pad ? padKind : null,
      first: last != null && mine.any((c) => c.name == last.name) ? 1 : 0,
      tabs: [
        LoadTab('Ready-made', [
          for (final c in readyMade)
            LoadTile(
              c.name,
              c,
              icon: Icons.person,
              art: art(c),
              selected: c.name == last?.name,
            ),
        ], empty: 'No characters.'),
        LoadTab('My characters ${mine.length}', [
          for (final c in mine)
            LoadTile(
              c.name,
              c,
              icon: Icons.person,
              picture: widget.characters?.thumb(c),
              art: art(c),
              selected: c.name == last?.name,
            ),
        ], empty: 'No characters saved yet: the Character Creator saves them.'),
      ],
    );
  }

  /// Back to editing: the room as it was, with the things' states as
  /// walking left them (one step to undo).
  void stopWalk() {
    final w = walk;
    if (w == null) return;
    final d = w.design;
    if (d != ctl.design) {
      ctl.set(d);
      // (They ended in another of the building's rooms: that one is not
      // the save this one was.)
      if (w.wentOn) ctl.startSlot();
    }
    w.dispose();
    setState(() => walk = null);
    _dpadAt.clear();
    sfx.play(Blip.back);
  }

  /// The walk stick, run, and the camera's turn and tilt, as of now: the
  /// left stick (or a held d-pad direction, or WASD and the arrows), the
  /// right stick (or Q and E).
  ({double mx, double my, bool run, double turn, double tilt}) _walkInput() {
    var a = PadInput.instance.axes;
    final android = AndroidPadAxes.value;
    if (android.amount > a.amount) a = android;
    if (!a.idle && inputMode != InputMode.pad) setInputMode(InputMode.pad);
    var mx = a.lx, my = a.ly;
    final now = _clock.elapsed;
    bool held(PadButton b) {
      final at = _dpadAt[b];
      return at != null && now - at < const Duration(milliseconds: 480);
    }

    if (held(PadButton.up)) my += 1;
    if (held(PadButton.down)) my -= 1;
    if (held(PadButton.right)) mx += 1;
    if (held(PadButton.left)) mx -= 1;
    final keys = walkKeys();
    mx += keys.mx;
    my += keys.my;
    var run = keys.run;
    final t = walkStick;
    if (t != null) {
      mx = t.mx;
      my = t.my;
      run = t.run;
    }
    return (
      mx: mx.clamp(-1.0, 1.0),
      my: my.clamp(-1.0, 1.0),
      run: run,
      turn: -a.rx * 2.6 + keys.turn,
      tilt: a.ry * 1.4,
    );
  }

  /// The controller in walk mode: A does what the prompt says, X its
  /// second thing (a ride started or stopped), B stands up (standing:
  /// back to editing), Start goes back to editing, the d-pad walks too,
  /// LB and RB turn the camera, R3 puts it behind them.
  void _walkPad(PadButton b) {
    final w = walk!;
    switch (b) {
      case PadButton.up || PadButton.down || PadButton.left || PadButton.right:
        _dpadAt[b] = _clock.elapsed;
      case PadButton.south:
        if (w.actions.isNotEmpty) {
          w.act(0);
          sfx.play(Blip.select);
        }
      case PadButton.west:
        if (w.actions.length > 1) {
          w.act(1);
          sfx.play(Blip.select);
        }
      case PadButton.east:
        if (w.pose == WalkPose.seated || w.pose == WalkPose.sittingDown) {
          w.standUp();
          sfx.play(Blip.back);
        } else if (w.pose == WalkPose.standing) {
          stopWalk();
        }
      case PadButton.start:
        stopWalk();
      case PadButton.l1:
        w.turnCamera(1);
      case PadButton.r1:
        w.turnCamera(-1);
      case PadButton.r3 || PadButton.l3:
        w.cameraBehind();
      default:
        return;
    }
    if (mounted) setState(() {});
  }

  List<LegendItem> get _walkLegend {
    final w = walk!;
    final seated = w.pose != WalkPose.standing;
    return [
      (buttons: const [PadButton.l3], keys: 'W A S D', label: 'Walk'),
      if (w.actions.isNotEmpty)
        (
          buttons: const [PadButton.south],
          keys: 'Enter',
          label: w.actions.first.label,
        ),
      if (w.actions.length > 1)
        (buttons: const [PadButton.west], keys: 'R', label: w.actions[1].label),
      (buttons: const [PadButton.r3], keys: 'Q  E', label: 'Camera'),
      (
        buttons: const [PadButton.east],
        keys: 'Esc',
        label: seated ? 'Stand up' : 'Back to editing',
      ),
    ];
  }

  /// Walk mode's keys (WASD, the arrows, Shift and Q/E are read as held).
  KeyEventResult _walkKey(LogicalKeyboardKey k) {
    switch (k) {
      case LogicalKeyboardKey.enter ||
          LogicalKeyboardKey.numpadEnter ||
          LogicalKeyboardKey.space:
        _walkPad(PadButton.south);
      case LogicalKeyboardKey.keyR:
        _walkPad(PadButton.west);
      case LogicalKeyboardKey.escape:
        _walkPad(PadButton.east);
      case LogicalKeyboardKey.keyM:
        _walkPad(PadButton.start);
      case LogicalKeyboardKey.keyV:
        _walkPad(PadButton.r3);
      case LogicalKeyboardKey.keyH || LogicalKeyboardKey.f1:
        setState(() => helpOpen = true);
      default:
        break;
    }
    return KeyEventResult.handled;
  }

  Widget _walkScreen(RoomWalk w) => inputScope(
    child: Focus(
      focusNode: _root,
      autofocus: true,
      onKeyEvent: _onKey,
      child: Scaffold(
        backgroundColor: Cc.ink,
        body: SafeArea(
          child: Column(
            children: [
              Expanded(
                child: RoomWalkStage(
                  key: walkKey,
                  walk: w,
                  input: _walkInput,
                  hint: (b, k) => hint(b, k),
                  look: s.look,
                  backdrop: _backdrop,
                  // (By touch there are no buttons: the prompt is
                  // tapped, and a corner button goes back.)
                  onAct: inputMode == InputMode.touch
                      ? (i) =>
                            _walkPad(i == 0 ? PadButton.south : PadButton.west)
                      : null,
                  onExit: inputMode == InputMode.touch
                      ? () {
                          sfx.play(Blip.back);
                          stopWalk();
                        }
                      : null,
                ),
              ),
              legendBar(big: true),
            ],
          ),
        ),
      ),
    ),
  );

  void _shapePad(PadButton b) {
    final (up, right) = cam.gridAxes;
    switch (b) {
      case PadButton.up:
        ctl.moveCursor(up.$1, up.$2);
      case PadButton.down:
        ctl.moveCursor(-up.$1, -up.$2);
      case PadButton.right:
        ctl.moveCursor(right.$1, right.$2);
      case PadButton.left:
        ctl.moveCursor(-right.$1, -right.$2);
      case PadButton.south:
        if (ctl.togglePlanCell(ctl.cursorX, ctl.cursorZ)) sfx.play(Blip.select);
        return;
      case PadButton.east || PadButton.start:
        stopShaping();
        sfx.play(Blip.back);
        return;
      default:
        return;
    }
    sfx.play(Blip.move);
  }

  void _pointPad(PadButton b) {
    final (up, right) = cam.gridAxes;
    switch (b) {
      case PadButton.up:
        ctl.moveCursor(up.$1, up.$2);
      case PadButton.down:
        ctl.moveCursor(-up.$1, -up.$2);
      case PadButton.right:
        ctl.moveCursor(right.$1, right.$2);
      case PadButton.left:
        ctl.moveCursor(-right.$1, -right.$2);
      case PadButton.south:
        if (ctl.linkHere()) sfx.play(Blip.select);
        return;
      case PadButton.east || PadButton.start:
        stopPointing();
        sfx.play(Blip.back);
        return;
      default:
        return;
    }
    sfx.play(Blip.move);
  }

  /// A click on the room's floor in Logic: pointing, it links or unlinks
  /// what is there; otherwise it picks it.
  void _tapCell(int x, int z) {
    if (spotting) {
      ctl
        ..cursorX = x
        ..cursorZ = z;
      sfx.play(
        (marking ? ctl.markAction() : ctl.spotAction())
            ? Blip.select
            : Blip.error,
      );
      return;
    }
    if (shaping) {
      ctl
        ..cursorX = x
        ..cursorZ = z;
      if (ctl.togglePlanCell(x, z)) sfx.play(Blip.select);
      return;
    }
    if (placing) {
      // (What is in hand goes there, its middle under the finger; with
      // nothing in hand, what stands there is pointed at. The page's
      // buttons do the rest.)
      final (w, dd) = ctl.cursorSize;
      ctl.moveCursor(
        x - (w - 1) ~/ 2 - ctl.cursorX,
        z - (dd - 1) ~/ 2 - ctl.cursorZ,
      );
      sfx.play(Blip.move);
      return;
    }
    if (!logic) return;
    ctl
      ..cursorX = x
      ..cursorZ = z;
    if (pointing) {
      if (ctl.linkHere()) sfx.play(Blip.select);
      return;
    }
    final id = ctl.thingHere;
    if (id != null && logicThings(ctl.design).contains(id)) {
      ctl.pickThing(id);
      sfx.play(Blip.select);
    } else {
      ctl.refuse(id == null ? 'Nothing there' : 'That has no logic');
    }
  }

  Future<String?> _ask(String title, String initial, int max) => askText(
    context,
    title: title,
    initial: initial,
    maxLength: max,
    pad: inputMode == InputMode.pad ? padKind : null,
  );

  // (On a controller's keys the number starts empty: it is quicker to
  // type than to rub out. A box starts with it picked, to type over.)
  Future<String?> _askNumber(String title, String now) {
    final pad = inputMode == InputMode.pad;
    return askText(
      context,
      title: pad ? '$title (now $now)' : title,
      initial: pad ? '' : now,
      maxLength: 8,
      number: true,
      pad: pad ? padKind : null,
    );
  }

  @override
  void initState() {
    super.initState();
    ctl.addListener(_changed);
    nav.addListener(_redraw);
    cam.battlePose = () => ctl.battleCamera;
    cam.go(category.shot);
    startInput();
    // (Made ahead, for Load and for where the doors lead. One that fails
    // is told when Load is opened.)
    if (!ReadyRooms.inline) {
      ReadyRooms.load().then((_) => _redraw(), onError: (Object _) {});
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!s.lookRead) {
      s.lookRead = true;
      s.look = savedLook(Shell.of(context).settings);
    }
    if (s.library == null) {
      s.library = RoomLibrary(Shell.of(context).storage);
      s.library!.load().then((_) => _redraw());
    }
    // (Read again each time the Room Creator opens: the Item Creator may
    // have saved more.)
    if (!_itemsRead) {
      _itemsRead = true;
      (s.items ??= ItemLibrary(
        Shell.of(context).storage,
      )).load().then((_) => _redraw());
      (s.cars ??= CarLibrary(
        Shell.of(context).storage,
      )).load().then((_) => _redraw());
    }
  }

  bool _itemsRead = false;

  /// The cars to stand as wrecks: the saved ones, then the ready-made.
  late final _wrecks = <CarDesign, Map<String, Object?>>{};
  Map<String, Object?> _wreckOf(CarDesign c) =>
      _wrecks[c] ??= sceneryCar(c, stage: DamageStage.wrecked);

  /// Puts a car (its design's JSON) in hand and goes to Place.
  void holdCar(Map<String, Object?> car) {
    if (!ctl.holdCar(car)) return;
    final place = roomCategories.indexWhere((c) => c.id == 'place');
    Future.microtask(() {
      if (mounted) goCategory(place);
    });
  }

  @override
  void dispose() {
    ctl.removeListener(_changed);
    nav.removeListener(_redraw);
    padScopes.remove(_pointPad);
    padScopes.remove(_shapePad);
    padScopes.remove(_sculptPad);
    padScopes.remove(_spotPad);
    walk?.dispose();
    stopInput();
    nav.dispose();
    _root.dispose();
    super.dispose();
  }

  void _redraw() {
    if (mounted) setState(() {});
  }

  void _changed() {
    if (!mounted) return;
    final p = ctl.problem;
    if (p != null) {
      ctl.problem = null;
      sfx.play(Blip.error);
      _snack(p);
    }
    // (Something went with the change: said, not a mistake.)
    if (ctl.notice case final gone?) {
      ctl.notice = null;
      _snack(gone);
    }
    // (What was being worked on is gone, undone or another room loaded:
    // its mode ends, or the buttons would do nothing until B.)
    if (sculpting && ctl.design.terrain == null) stopSculpting();
    if (spotting && !_hasSpots) stopSpotting();
    if (pointing && ctl.design.object(ctl.picked ?? '') == null) {
      stopPointing();
    }
    setState(() {});
  }

  /// On the Buildings page: the building being changed and the wing
  /// whose rows the cursor is on.
  (String, int?)? get _buildingFocus {
    if (category.id != 'buildings') return null;
    final b = pickedBuilding(roomCtx);
    if (b == null) return null;
    final m = RegExp(r'^wing(\d+):').firstMatch(nav.current?.id ?? '');
    return (b.id, m == null ? null : int.parse(m[1]!));
  }

  RoomCtx get roomCtx => RoomCtx(
    ctl,
    onHold: hold,
    onHoldOpening: holdOpening,
    inside: cam.inside,
    onInside: setInside,
    onPoint: startPointing,
    onShape: startShaping,
    onSculpt: startSculpting,
    onSpots: startSpotting,
    onPlace: inputMode == InputMode.touch ? _place : null,
    onBattleView: lookThroughBattle,
    onBattleCameraHere: battleCameraHere,
    ask: _ask,
    askNumber: _askNumber,
    items: [
      for (final i in s.items?.items ?? const <GameItemDesign>[])
        (
          name: i.name,
          item: i.toJson(),
          picture: _itemThumbs[i] ??= s.items!.thumb(i),
        ),
    ],
    onHoldItem: holdItem,
    cars: [
      for (final c in s.cars?.items ?? const <CarDesign>[])
        (name: c.name, item: _wreckOf(c), picture: s.cars!.thumb(c)),
      for (final c in CarKit.presets)
        (name: c.name, item: _wreckOf(c), picture: null),
    ],
    onHoldCar: holdCar,
    onHoldPlatform: holdPlatform,
    roomsOf: () => {
      for (final r in s.library?.items ?? const <RoomDesign>[]) r.name,
      for (final r in ReadyRooms.now) r.name,
    }.toList(),
  );

  final _itemThumbs = Expando<Future<Uint8List?>>('item picture');

  /// Puts an Item Creator item (its design's JSON) in hand and goes to
  /// Place.
  void holdItem(Map<String, Object?> item) {
    if (!ctl.holdItem(item)) return;
    final place = roomCategories.indexWhere((c) => c.id == 'place');
    Future.microtask(() {
      if (mounted) goCategory(place);
    });
  }

  /// Puts a new moving platform in hand and goes to Place.
  void holdPlatform(PlatformMade made) {
    ctl.holdPlatform(made);
    final place = roomCategories.indexWhere((c) => c.id == 'place');
    Future.microtask(() {
      if (mounted) goCategory(place);
    });
  }

  /// Puts a door or window of style [id] in hand ('plain:door',
  /// 'plain:window': the plain ones; '': one already picked up) and goes
  /// to Place.
  void holdOpening(String id) {
    if (id.startsWith('plain:')) {
      ctl.holdOpening(
        null,
        kind: id == 'plain:window' ? OpeningKind.window : OpeningKind.door,
      );
    } else if (id.isNotEmpty) {
      ctl.holdOpening(id);
    }
    final place = roomCategories.indexWhere((c) => c.id == 'place');
    Future.microtask(() {
      if (mounted) goCategory(place);
    });
  }

  /// Stands the camera in the room (the ceiling shows) or back outside.
  void setInside(bool on) {
    cam.setInside(on);
    _shot = on ? _shots.indexOf('inside') : 0;
    if (!on) cam.go(category.shot);
    sfx.play(Blip.tab);
    setState(() {});
  }

  /// Puts [type] in hand and goes to Place.
  void hold(String type) {
    ctl.hold(type);
    final place = roomCategories.indexWhere((c) => c.id == 'place');
    // (After the grid that picked it has closed.)
    Future.microtask(() {
      if (mounted) goCategory(place);
    });
  }

  void _syncNav() {
    nav.source = () => category.rows(roomCtx);
    nav.showPage('room/${category.id}');
  }

  void _snack(String text) {
    if (!mounted) return;
    ScaffoldMessenger.maybeOf(context)
      ?..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text)));
  }

  // ------------------------------------------------------------ navigation

  void goCategory(int i) {
    final n = roomCategories.length;
    stopPointing();
    stopShaping();
    stopSculpting();
    stopSpotting();
    nav.closeLayers();
    setState(() => s.category = (i % n + n) % n);
    _syncNav();
    // (Inside stays inside from tab to tab.)
    if (!cam.inside) {
      _shot = 0;
      cam.go(category.shot);
    }
    sfx.play(Blip.tab);
  }

  static const _shotNames = <String, String>{
    'corner': 'From the corner',
    'front': 'From the front',
    'above': 'From above',
    'low': 'Low down',
    'inside': 'Inside',
  };

  List<String> get _shots => [category.shot, ..._shotNames.keys];

  void _goShot(int i) {
    _shot = i % _shots.length;
    cam.go(_shots[_shot]);
    setState(() {});
  }

  String get _shotName =>
      _shot == 0 ? 'This page' : _shotNames[_shots[_shot]] ?? '';

  @override
  void toggleLook([int step = 1]) {
    setState(() => s.look = s.look.step(step));
    saveLook(Shell.of(context).settings, s.look);
  }

  // ---- what the controller does (pad_core.dart)

  @override
  OrbitCam get orbitCam => cam;
  @override
  Sfx get inputSfx => sfx;
  @override
  PanelNav get panelNav => nav;
  @override
  int get pageCount => 1;
  @override
  bool get canShuffle => false;
  @override
  void stepCategory(int direction) => goCategory(cat + direction);
  @override
  void stepPage(int direction) {}
  @override
  void shuffleHere() {}
  @override
  void openMenu() => _menu();
  @override
  void nextShot() => _goShot(_shot + 1);
  @override
  void pageShot() => _goShot(0);
  @override
  void dropPreview() {}

  // (Walking, the sticks are the walk's: the room's camera keeps still.)
  @override
  bool get inputActive => walk == null;

  @override
  void dispatch(PadButton b) {
    if (walk != null &&
        padScopes.isEmpty &&
        !helpOpen &&
        (ModalRoute.of(context)?.isCurrent ?? true)) {
      _walkPad(b);
      return;
    }
    final free =
        placing &&
        padScopes.isEmpty &&
        !helpOpen &&
        !camMode &&
        nav.layer == null &&
        (ModalRoute.of(context)?.isCurrent ?? true);
    if (free && _place(b)) return;
    super.dispatch(b);
  }

  /// Place's buttons: true if [b] was one of them.
  bool _place(PadButton b) {
    final (up, right) = cam.gridAxes;
    switch (b) {
      case PadButton.up:
        ctl.moveCursor(up.$1, up.$2);
      case PadButton.down:
        ctl.moveCursor(-up.$1, -up.$2);
      case PadButton.right:
        ctl.moveCursor(right.$1, right.$2);
      case PadButton.left:
        ctl.moveCursor(-right.$1, -right.$2);
      case PadButton.south:
        if (_holding) {
          if (ctl.place()) sfx.play(Blip.select);
        } else if (_somethingHere) {
          if (ctl.pickUp()) sfx.play(Blip.tab);
        } else {
          sfx.play(Blip.error);
        }
        return true;
      case PadButton.east:
        if (_holding) {
          ctl.drop();
          sfx.play(Blip.back);
        } else if (_somethingHere) {
          if (ctl.pickUp()) sfx.play(Blip.tab);
        }
        return true;
      case PadButton.west:
        // (Nothing here to copy, or something in hand: up on the deck, or
        // down to the floor again. The d-pad moves the cursor, so the
        // Level row is out of a controller's reach.)
        if (!_holding && ctl.duplicate()) {
          sfx.play(Blip.select);
        } else if (_canChangeLevel) {
          ctl.setLevel(1 - ctl.level);
          sfx.play(Blip.tab);
        } else {
          sfx.play(Blip.error);
        }
        return true;
      case PadButton.l1:
        ctl.turn(1);
        sfx.play(Blip.tab);
        return true;
      case PadButton.r1:
        ctl.turn(-1);
        sfx.play(Blip.tab);
        return true;
      case PadButton.north when _colourable:
        // (Y on a thing that has colourways: its Colour grid; elsewhere
        // Y is the camera, as on every page.)
        nav.openRow(context, 'colourway');
        return true;
      default:
        return false;
    }
    sfx.play(Blip.move);
    return true;
  }

  /// X changes the cursor's level: there is a deck, and nothing X would
  /// copy.
  bool get _canChangeLevel =>
      ctl.design.decks.isNotEmpty && (_holding || !_somethingHere);

  /// What is in hand, or under the cursor, has colourways to pick.
  bool get _colourable {
    final o = ctl.colourTarget;
    final t = o == null ? null : roomObjectType(o.type);
    return t != null && colourwaysOf(t).length > 1;
  }

  /// Something in hand: an object, or a door or window.
  bool get _holding => ctl.held != null || ctl.heldOpening != null;

  /// Something under the cursor: an object, or a door or window on the
  /// wall beside it.
  bool get _somethingHere => ctl.under != null || ctl.openingHere != null;

  @override
  List<LegendItem> get legendItems {
    if (walk != null) return _walkLegend;
    if (spotting) {
      final h = marking ? ctl.heldMark : ctl.heldSpot;
      return [
        (
          buttons: const [PadButton.up, PadButton.down],
          keys: '',
          label: 'Move',
        ),
        (
          buttons: const [PadButton.south],
          keys: 'Enter',
          label: h != null ? 'Put it here' : 'Pick up',
        ),
        (
          buttons: const [PadButton.east],
          keys: 'Esc',
          label: h != null ? 'Let go' : 'Done',
        ),
        if (marking)
          (buttons: const [PadButton.west], keys: 'R', label: 'Turn'),
      ];
    }
    if (sculpting) {
      return [
        (
          buttons: const [PadButton.up, PadButton.down],
          keys: '',
          label: 'Move',
        ),
        (
          buttons: const [PadButton.south],
          keys: 'Enter',
          label: ctl.terrainTool.label,
        ),
        (buttons: const [PadButton.west], keys: 'C', label: 'Brush'),
        (
          buttons: const [PadButton.l1, PadButton.r1],
          keys: 'Q  E',
          label: 'Size ${ctl.brushSize.round()}m',
        ),
        (buttons: const [PadButton.east], keys: 'Esc', label: 'Done'),
      ];
    }
    if (shaping) {
      final floor = ctl.design.isFloor(ctl.cursorX, ctl.cursorZ);
      return [
        (
          buttons: const [PadButton.up, PadButton.down],
          keys: '',
          label: 'Move',
        ),
        (
          buttons: const [PadButton.south],
          keys: 'Enter',
          label: floor ? 'Take floor out' : 'Put floor in',
        ),
        (buttons: const [PadButton.east], keys: 'Esc', label: 'Done'),
      ];
    }
    if (pointing) {
      final here = ctl.thingHere;
      final linked =
          here != null &&
          ctl.design.object(ctl.picked ?? '')?.linkTo(here) != null;
      return [
        (
          buttons: const [PadButton.up, PadButton.down],
          keys: '',
          label: 'Point',
        ),
        (
          buttons: const [PadButton.south],
          keys: 'Enter',
          label: linked ? 'Unlink' : 'Link',
        ),
        (buttons: const [PadButton.east], keys: 'Esc', label: 'Done'),
      ];
    }
    if (!placing || camMode || nav.layer != null) return super.legendItems;
    final holding = _holding, under = _somethingHere;
    return [
      (buttons: const [PadButton.up, PadButton.down], keys: '', label: 'Move'),
      if (holding || under)
        (
          buttons: const [PadButton.south],
          keys: 'Enter',
          label: holding ? 'Put down' : 'Pick up',
        ),
      if (holding || under)
        (
          buttons: const [PadButton.east],
          keys: 'Esc',
          label: holding ? 'Put away' : 'Pick up',
        ),
      if (!holding && under)
        (buttons: const [PadButton.west], keys: 'C', label: 'Copy'),
      if (_canChangeLevel)
        (
          buttons: const [PadButton.west],
          keys: 'C',
          label: ctl.level == 0 ? 'To the deck' : 'To the floor',
        ),
      if (holding || under)
        (
          buttons: const [PadButton.l1, PadButton.r1],
          keys: 'Q  E',
          label: 'Turn',
        ),
      (
        buttons: const [PadButton.north],
        keys: _colourable ? 'K' : '',
        label: _colourable ? 'Colour' : 'Camera',
      ),
      (buttons: const [PadButton.start], keys: 'M', label: 'Menu'),
    ];
  }

  KeyEventResult _onKey(FocusNode node, KeyEvent e) {
    if (e is! KeyDownEvent && e is! KeyRepeatEvent) {
      return KeyEventResult.ignored;
    }
    if (isPadKey(e.logicalKey)) return KeyEventResult.ignored;
    setInputMode(InputMode.keys);
    final k = e.logicalKey;
    if (walk != null) return _walkKey(k);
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
    final b = keyButton(k);
    if (b != null) {
      dispatch(b);
      return KeyEventResult.handled;
    }
    switch (k) {
      case LogicalKeyboardKey.keyC when placing || sculpting:
        dispatch(PadButton.west);
      case LogicalKeyboardKey.keyK when placing && _colourable:
        nav.openRow(context, 'colourway');
      case LogicalKeyboardKey.keyH || LogicalKeyboardKey.f1:
        setState(() => helpOpen = true);
      case LogicalKeyboardKey.keyI:
        setInside(!cam.inside);
      case LogicalKeyboardKey.pageUp when placing:
        ctl.setLevel(1);
      case LogicalKeyboardKey.pageDown when placing:
        ctl.setLevel(0);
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

  // ------------------------------------------------------------ actions

  Backdrop get _backdrop => savedBackdrop(Shell.of(context).settings);

  Future<Uint8List?> picture(int size) async {
    final st = _stageKey.currentState;
    // (A room just loaded or changed is still being built: its picture,
    // not the one's before it.)
    await st?.settled;
    if (st == null || !st.mounted || st.shown == null) return null;
    final img = await st.snapshot(ui.Size(size + 0.0, size + 0.0));
    final bytes = await img.toByteData(format: ui.ImageByteFormat.png);
    return bytes?.buffer.asUint8List();
  }

  /// Keeps the room on this device and in the Asset Locker (Presets, kind
  /// `room`, with its picture), its .glb beside it (Models).
  /// Asks what to call the room being saved: not empty, not another
  /// saved room's name.
  Future<String?> askRoomName() {
    final lib = s.library!;
    final was = ctl.design.name.trim();
    return askSaveName(
      context,
      title: 'Name this room',
      initial: was.isEmpty ? 'My room' : was,
      taken: (n) => lib.nameTaken(n, exceptId: s.savedId),
      refuse: _snack,
      stillHere: () => mounted,
      pad: inputMode == InputMode.pad ? padKind : null,
    );
  }

  Future<void> save() => tellTrouble(_snack, () async {
    final lib = s.library!;
    final name = await askRoomName();
    if (name == null || !mounted) return;
    ctl.rename(name);
    final d = ctl.design;
    final id = s.savedId ??= newSaveId();
    final services = Shell.of(context);
    final thumb = await picture(256);
    await lib.save(d, id: id, thumb: thumb);
    final locker = services.locker;
    if (!locker.ready && !await locker.connect()) {
      sfx.play(Blip.save);
      _snack('Saved "${d.name}" on this device');
      return;
    }
    await locker.save(
      type: AssetType.preset,
      name: d.name,
      bytes: roomBytes(d),
      extension: 'json',
      tags: const ['room', 'character creator'],
      thumbnail: thumb,
      extra: const {'kind': RoomDesign.kind},
    );
    final glb = await runInBackground(roomGlbJob, (d.toJson(), s.look.index));
    await locker.save(
      type: AssetType.model,
      name: d.name,
      bytes: glb,
      extension: 'glb',
      tags: const ['room', 'character creator'],
      thumbnail: thumb,
      extra: const {'kind': RoomDesign.kind},
    );
    sfx.play(Blip.save);
    _snack('Saved "${d.name}" (Asset Locker: Presets, and the .glb in Models)');
  });

  Future<void> loadFromLocker() async {
    final locker = Shell.of(context).locker;
    if (!locker.ready && !await locker.connect()) return;
    if (!mounted) return;
    final info = await pickCreation(
      context,
      locker,
      pad: inputMode == InputMode.pad ? padKind : null,
      kinds: const {RoomDesign.kind},
    );
    if (info == null) return;
    final bytes = await locker.read(info);
    if (bytes == null) return;
    try {
      ctl.load(roomFromBytes(bytes));
      ctl.startSlot(); // (From the Locker: saving adds a new save.)
      sfx.play(Blip.select);
    } on FormatException {
      _snack('"${info.name}" is not a room');
    }
  }

  /// The Load screen: the ready-made rooms and the ones saved here.
  Future<void> openLoad() async {
    final ready = await ReadyRooms.load();
    if (!mounted) return;
    final d = ctl.design;
    final lib = s.library;
    final mine = lib?.items ?? const <RoomDesign>[];
    final pick = await showLoad<(RoomDesign?, bool, String?)>(
      context,
      title: 'LOAD',
      first: mine.isEmpty ? 0 : 3,
      pad: inputMode == InputMode.pad ? padKind : null,
      tabs: [
        LoadTab('Ready-made', [
          for (final r in ready)
            LoadTile(
              r.name,
              (r, false, null),
              icon: Icons.meeting_room_outlined,
              selected: r == d,
            ),
        ], empty: 'No rooms.'),
        // (The building generator's: every unit, hall and stairwell of
        // Sunny Court; walk mode goes from room to room through them.)
        LoadTab('Apartments', [
          for (final r in apartmentBuilding.rooms)
            LoadTile(
              r.design.name,
              (r.design, false, null),
              icon: Icons.apartment,
              selected: r.design == d,
            ),
        ], empty: 'No rooms.'),
        // (The dungeons: caves, ruins, sewers, factories, every room of
        // each on its levels; walk mode goes through their passages and
        // down (or up) their ledges' stairs.)
        // (First: a new one of each kind from a number, then the new
        // ones made so far, newest first, then the four ready ones.)
        LoadTab('Dungeons', [
          for (final k in dungeonKinds)
            LoadTile('New ${dungeonKindWords[k]}', (
              null,
              false,
              k,
            ), icon: Icons.casino_outlined),
          for (final b in [...freshDungeons.reversed, ...dungeonBuildings])
            for (final r in b.rooms)
              LoadTile(
                '${r.design.name} (level ${r.floor})',
                (r.design, false, null),
                icon: Icons.terrain_outlined,
                selected: r.design == d,
              ),
        ], empty: 'No rooms.'),
        LoadTab(
          'My rooms',
          [
            for (final r in mine)
              LoadTile(
                r.name,
                (r, true, null),
                icon: Icons.meeting_room_outlined,
                picture: lib!.thumb(r),
                selected: r == d,
                delete: () => lib.delete(r),
              ),
          ],
          empty: 'No rooms saved yet: Save is in this menu.',
          counted: true,
        ),
      ],
    );
    if (pick == null || !mounted) return;
    final (r, saved, kind) = pick;
    if (kind != null) return newDungeon(kind);
    ctl.load(r!);
    ctl.startSlot(saved ? lib?.savedIdOf(r) : null);
    sfx.play(Blip.select);
  }

  /// The number offered for the next new dungeon (tests set it).
  @visibleForTesting
  int Function() nextDungeonNumber = () => 1 + math.Random().nextInt(99999);

  /// A new dungeon of [kind] from a number: a fresh number is offered
  /// (taken as it is, or typed over with an earlier one to get that
  /// dungeon again); its way in is opened, and the dungeon joins the
  /// Load screen's Dungeons and the whole places that can be exported.
  Future<void> newDungeon(String kind) async {
    final word = dungeonKindWords[kind]!;
    final text = await askText(
      context,
      title: 'New $word: its number',
      initial: '${nextDungeonNumber()}',
      maxLength: 9,
      allowed: RegExp('[0-9]'),
      pad: inputMode == InputMode.pad ? padKind : null,
    );
    if (text == null || !mounted) return;
    final n = int.tryParse(text.trim());
    if (n == null || n < 0) {
      _snack('A dungeon\'s number is digits only');
      return;
    }
    final RoomBuilding b;
    try {
      b = freshDungeon(kind, n);
    } on StateError {
      _snack('No $word comes of $n: try another number');
      return;
    }
    ctl
      ..load(b.room(b.outside.first.room)!.design)
      ..startSlot();
    sfx.play(Blip.select);
    _snack(
      '${b.name}: ${b.rooms.length} rooms on ${b.floors} levels. '
      'Number $n makes it again',
    );
  }

  Future<void> exportGlb() => tellTrouble(_snack, () async {
    final services = Shell.of(context);
    final d = ctl.design;
    final glb = await runInBackground(roomGlbJob, (d.toJson(), s.look.index));
    // (Beside it: its grounds' skid marks, skid_grounds.dart.)
    final skids = await runInBackground(roomSkidCompanions, glb);
    // (Beside it too: its other times of day, when it is set to one.)
    final times = await runInBackground(roomTimesJob, (
      d.toJson(),
      s.look.index,
    ));
    // (And each car standing in it, as its own file.)
    final cars = await runInBackground(roomCarsJob, (d.toJson(), s.look.index));
    if (!mounted) return;
    final msg = await Exports.save(
      services.exporter,
      '${Exports.fileName(d.name, 'room')}.glb',
      glb,
      pad: inputMode == InputMode.pad,
      mimeType: 'model/gltf-binary',
      companions: {...skids, ...times, ...cars},
    );
    if (msg != null) _snack(msg);
  });

  /// Where whole places are written (tests: a folder of their own).
  @visibleForTesting
  Future<PackPlace> Function()? placePlace;

  /// Where worlds are written (tests: a folder of their own).
  @visibleForTesting
  Future<WorldPlace?> Function()? worldPlace;

  bool _placeBusy = false;

  /// Exports a whole place: asks which (the one this room is of first),
  /// then writes its join file, every room's design and every room's
  /// model into a folder of its own (place_export.dart). The room in
  /// hand goes out as it is now, if it still has the place's doors.
  Future<void> exportPlace() async {
    if (_placeBusy) return;
    final d = ctl.design;
    final mine = buildingRoomOf(d)?.$1;
    final picked = await showLoad<RoomBuilding>(
      context,
      title: 'EXPORT WHOLE PLACE',
      pad: inputMode == InputMode.pad ? padKind : null,
      tabs: [
        LoadTab('Places', [
          for (final b in [?mine, ...readyPlaces.where((b) => b != mine)])
            LoadTile(
              '${b.name} (${b.rooms.length} rooms)',
              b,
              icon: b.dungeon == null
                  ? Icons.apartment
                  : Icons.terrain_outlined,
              selected: b == mine,
            ),
        ], empty: 'No places.'),
      ],
    );
    if (picked == null || !mounted) return;
    final locker = Shell.of(context).locker;
    _placeBusy = true;
    _snack('Exporting ${picked.name}: ${picked.rooms.length} rooms…');
    try {
      final place =
          await (placePlace ??
              () => defaultPackPlace(locker, androidFolder: 'Places'))();
      final folder = await place_export.exportPlace(
        place.fs,
        place.parent,
        picked.withRoom(d),
        look: s.look,
      );
      final where = place.parent.isEmpty
          ? folder
          : folder.substring(place.parent.length + 1);
      sfx.play(Blip.save);
      _snack(
        'Saved ${picked.name} (${picked.rooms.length} rooms) in '
        '${place.shown}/$where',
      );
    } catch (e) {
      _snack('Could not export ${picked.name}: $e');
    } finally {
      _placeBusy = false;
    }
  }

  Future<void> exportPng() => tellTrouble(_snack, () async {
    final services = Shell.of(context);
    final png = await picture(1024);
    if (png == null) return;
    final d = ctl.design;
    final msg = await Exports.save(
      services.exporter,
      '${Exports.fileName(d.name, 'room')}.png',
      png,
      pad: inputMode == InputMode.pad,
      mimeType: 'image/png',
    );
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

  Future<void> _menu() async {
    final choice = await showCreatorMenu(
      context,
      input: this,
      pages: () => creatorMenuPages(
        context,
        subject: SubjectKind.rooms,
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
        loadLabel: 'Load room',
        tiles: ctl.design.outdoor,
        lighting: ctl.design.lighting,
        onLighting: (d) => ctl.set(
          ctl.design.copyWith(
            lighting: () => stepLighting(ctl.design.lighting, d),
          ),
        ),
      ),
    );
    if (!mounted) return;
    switch (choice) {
      case 'library' || 'saves':
        await openLoad();
      case 'walk':
        await startWalk();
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
      case 'load':
        await loadFromLocker();
      case 'glb':
        await exportGlb();
      case 'png':
        await exportPng();
      case 'place':
        await exportPlace();
      case 'tiles':
        await openWorldExport(
          context,
          design: ctl.design,
          look: s.look,
          place: worldPlace,
        );
      case 'random':
        final ready = await ReadyRooms.load();
        if (!mounted) return;
        // (A ready-made room, one step to undo: a new one, never the save
        // it was.)
        ctl
          ..set(ready[DateTime.now().microsecond % ready.length])
          ..startSlot();
        sfx.play(Blip.random);
      case 'subject:character':
        widget.onSubject(SubjectKind.character);
      case 'subject:rides':
        widget.onSubject(SubjectKind.rides);
      case 'subject:weapons':
        widget.onSubject(SubjectKind.weapons);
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
    final w = walk;
    if (w != null) return _walkScreen(w);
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
              tabs: [for (final c in roomCategories) (c.icon, c.label)],
              category: cat,
              onCategory: goCategory,
              pages: [category.label],
              page: 0,
              onPage: (_) {},
              name: ctl.design.name,
              caption:
                  'Room · ${category.label} · ${ctl.design.objects.length}/${ctl.design.objectCap} objects',
              shot: _shotName,
              onMenu: _menu,
              onView: () => _goShot(_shot + 1),
              onRename: rename,
              onUndo: ctl.canUndo ? ctl.undo : null,
              stage: RoomStage(
                key: _stageKey,
                controller: ctl,
                cam: cam,
                look: s.look,
                backdrop: _backdrop,
                placing: placing,
                logic: logic,
                platforms: platforms,
                pointing: pointing,
                shaping: shaping,
                sculpting: sculpting,
                battle: battle,
                marking: marking,
                spotting: spotting,
                building: _buildingFocus,
                onTapCell: logic || shaping || spotting || placing
                    ? _tapCell
                    : null,
                onStroke: sculpting
                    ? (x, z, first) {
                        ctl.sculptAt(x, z, stroke: !first);
                        final (cx, cz) = (
                          ((x + ctl.design.widthM / 2) / RoomDesign.cell)
                              .floor(),
                          ((z + ctl.design.depthM / 2) / RoomDesign.cell)
                              .floor(),
                        );
                        ctl
                          ..cursorX = cx
                          ..cursorZ = cz
                          ..clampCursor();
                      }
                    : null,
                onStrokeEnd: ctl.endStroke,
              ),
              panel: (compact) => RowPanel(
                key: ValueKey('room/${category.id}'),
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
