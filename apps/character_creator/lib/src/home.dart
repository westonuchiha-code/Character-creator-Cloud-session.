import 'dart:convert';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:app_shell/app_shell.dart';
import 'package:character_kit/facet.dart';
import 'package:flutter/services.dart';
import 'package:lighting_kit/lighting_kit.dart'
    show lightingLabel, stepLighting;
import 'package:material_ui/material_ui.dart';
import 'package:pad_input/pad_input.dart' show PadButton, PadInput;
import 'package:room_kit/room_kit.dart'
    show
        OpeningKind,
        PlatformMade,
        RoomBuilding,
        RoomDesign,
        apartmentBuilding,
        buildingRoomOf,
        dungeonBuildings,
        dungeonKindWords,
        dungeonKinds,
        freshDungeon,
        freshDungeons,
        colourwaysOf,
        roomObjectType,
        roomSkidCompanions;
import 'package:vehicle_kit/vehicle_kit.dart' show VehicleDesign, VehicleKit;
import 'package:item_kit/item_kit.dart' show GameItemDesign, ItemKit, familyOf;
import 'package:car_kit/car_kit.dart'
    show CarDesign, CarKit, CarPicture, CarText, DamageStage, Drive, sceneryCar;
import 'package:monster_kit/monster_kit.dart'
    show DogSpec, MonsterDesign, SlimeSpec;

import 'blood_layer.dart';
import 'backdrops/backdrop.dart';
import 'catalog.dart';
import 'cars/car_controller.dart';
import 'cars/car_render.dart';
import 'cars/car_stage.dart';
import 'cars/car_tabs.dart';
import 'cars/car_wrap_picture.dart';
import 'chrome.dart';
import 'controller.dart';
import 'exports.dart';
import 'fonts/fonts_page.dart' show openFonts;
import 'glb_files.dart';
import 'graphics_safety.dart';
import 'icons.dart';
import 'library.dart';
import 'look_setting.dart';
import 'effects_page.dart';
import 'game_ui_page.dart';
import 'menu.dart';
import 'monsters/monster_controller.dart';
import 'monsters/monster_pictures.dart' show monsterPictures;
import 'monsters/monster_render.dart';
import 'monsters/monster_stage.dart';
import 'monsters/monster_tabs.dart';
import 'moves/gear_moves.dart';
import 'moves_picker.dart';
import 'pad_core.dart';
import 'portraits.dart';
import 'game_pack/equip_set.dart' show openEquipSet;
import 'game_pack/game_pack_page.dart';
import 'game_pack/place_export.dart' as place_export;
import 'game_pack/place_export.dart' show readyPlaces;
import 'posters/poster_page.dart';
import 'realistic/realistic_home.dart';
import 'render.dart';
import 'rides/ride_controller.dart';
import 'rides/ride_render.dart';
import 'rides/ride_stage.dart';
import 'rides/ride_tabs.dart';
import 'rooms/room_buildings.dart';
import 'rooms/room_controller.dart';
import 'rooms/room_stage.dart';
import 'rooms/room_tabs.dart';
import 'rooms/room_walk.dart';
import 'rooms/world_page.dart';
import 'row_panel.dart';
import 'saves.dart';
import 'sfx.dart';
import 'sounds/sounds_page.dart' show openSounds;
import 'stage.dart';
import 'subject.dart';
import 'tabs.dart';
import 'text_entry.dart';
import 'theme.dart';
import 'ui_scale.dart';
import 'items/item_controller.dart';
import 'items/item_render.dart';
import 'items/item_stage.dart';
import 'items/item_tabs.dart';
import 'vehicles/vehicle_controller.dart';
import 'vehicles/vehicle_render.dart';
import 'vehicles/vehicle_stage.dart';
import 'vehicles/vehicle_tabs.dart';
import 'weapons/weapon_controller.dart';
import 'weapons/weapon_render.dart';
import 'weapons/weapon_stage.dart';
import 'weapons/weapon_tabs.dart';
import 'worn_icon_saver.dart';

export 'chrome.dart' show Fit, fitOf;

// Ride mode's screen (RideHome), which shares this file's private widgets.
part 'rides/ride_home.dart';
// The Weapon Creator's screen (WeaponHome), the same way.
part 'weapons/weapon_home.dart';
// The Room Creator's screen (RoomHome), the same way.
part 'rooms/room_home.dart';
// The Vehicle Creator's screen (VehicleHome), the same way.
part 'vehicles/vehicle_home.dart';
// The Item Creator's screen (ItemHome), the same way.
part 'items/item_home.dart';
// The Car Creator's screen (CarHome), the same way.
part 'cars/car_home.dart';
// The Monster Creator's screen (MonsterHome), the same way.
part 'monsters/monster_home.dart';

/// The Character Creator.
class CreatorHome extends StatefulWidget {
  const CreatorHome({
    super.key,
    this.controller,
    this.sfx,
    this.library,
    this.startCategory = 0,
    this.startSub = 0,
    this.startSubject = SubjectKind.character,
    this.rideLibrary,
    this.rideController,
    this.weaponLibrary,
    this.weaponController,
    this.roomLibrary,
    this.roomController,
  });
  final CreatorController? controller;
  final Sfx? sfx;
  final CharacterLibrary? library;
  final int startCategory, startSub;

  /// What it opens on: the character, ride mode or the Weapon Creator
  /// (then [startCategory] and [startSub] are theirs).
  final SubjectKind startSubject;
  final RideLibrary? rideLibrary;
  final RideController? rideController;
  final WeaponLibrary? weaponLibrary;
  final WeaponController? weaponController;
  final RoomLibrary? roomLibrary;
  final RoomController? roomController;

  @override
  State<CreatorHome> createState() => CreatorHomeState();
}

class CreatorHomeState extends State<CreatorHome>
    with CreatorInput<CreatorHome> {
  late final CreatorController ctl = widget.controller ?? CreatorController();
  late final Sfx sfx = widget.sfx ?? Sfx();
  CharacterLibrary? _library;
  final cam = StageCam();
  final _stageKey = GlobalKey<CharacterStageState>();
  late final bool _startOnRide = widget.startSubject == SubjectKind.rides;
  late final bool _startOnWeapon = widget.startSubject == SubjectKind.weapons;
  late final bool _startOnRoom = widget.startSubject == SubjectKind.rooms;
  late final bool _startOnVehicle = widget.startSubject == SubjectKind.vehicles;
  late final bool _startOnItem = widget.startSubject == SubjectKind.items;
  late final bool _startOnCar = widget.startSubject == SubjectKind.cars;
  late final bool _startOnMonster = widget.startSubject == SubjectKind.monsters;
  late final bool _startOnCharacter =
      !_startOnRide &&
      !_startOnWeapon &&
      !_startOnRoom &&
      !_startOnVehicle &&
      !_startOnItem &&
      !_startOnCar &&
      !_startOnMonster;
  late int cat = _startOnCharacter ? widget.startCategory : 0;
  late final List<int> _sub = [
    for (var i = 0; i < categories.length; i++)
      _startOnCharacter && i == widget.startCategory ? widget.startSub : 0,
  ];

  // ---- ride mode (rides/ride_home.dart)

  /// What is being made: the character (this screen) or a ride
  /// ([RideHome], which keeps its state in [rides]).
  late SubjectKind subject = widget.startSubject;
  late final rides = RideSession(
    library: widget.rideLibrary,
    controller: widget.rideController,
    category: _startOnRide ? widget.startCategory : 0,
    page: _startOnRide ? widget.startSub : 0,
  );

  // ---- the Weapon Creator (weapons/weapon_home.dart)
  late final weapons = WeaponSession(
    library: widget.weaponLibrary,
    controller: widget.weaponController,
    category: _startOnWeapon ? widget.startCategory : 0,
    page: _startOnWeapon ? widget.startSub : 0,
  );

  // ---- the Vehicle Creator (vehicles/vehicle_home.dart)
  late final vehicles = VehicleSession(
    category: _startOnVehicle ? widget.startCategory : 0,
    page: _startOnVehicle ? widget.startSub : 0,
  );

  // ---- the Item Creator (items/item_home.dart)
  late final items = ItemSession(
    category: _startOnItem ? widget.startCategory : 0,
    page: _startOnItem ? widget.startSub : 0,
  );

  // ---- the Car Creator (cars/car_home.dart)
  late final cars = CarSession(
    category: _startOnCar ? widget.startCategory : 0,
    page: _startOnCar ? widget.startSub : 0,
  );

  // ---- the Monster Creator (monsters/monster_home.dart)
  late final monsters = MonsterSession(
    category: _startOnMonster ? widget.startCategory : 0,
    page: _startOnMonster ? widget.startSub : 0,
  );

  // ---- the Room Creator (rooms/room_home.dart)
  late final rooms = RoomSession(
    library: widget.roomLibrary,
    controller: widget.roomController,
    category: _startOnRoom ? widget.startCategory : 0,
  );

  void setSubject(SubjectKind k) {
    if (k == subject) return;
    ctl.endPreview();
    FocusManager.instance.primaryFocus?.unfocus();
    if (k == SubjectKind.weapons) {
      // (The Weapon Creator opens on its Type tab.)
      weapons.category = 0;
      weapons.pages[0] = 0;
    }
    setState(() => subject = k);
    sfx.play(Blip.tab);
  }

  // ----
  FacetLook look = FacetLook.ps1;

  /// The backdrop behind the character (a setting, shared with the ride).
  Backdrop get backdrop => savedBackdrop(Shell.of(context).settings);
  final _root = FocusNode(debugLabel: 'creator');

  /// The page's cursor, its grids and the colour mixer.
  late final PanelNav nav = PanelNav(sfx: sfx);

  /// Where R3 is in the camera shots (0: the page's own).
  int _shot = 0;

  Category get category => categories[cat];
  SubTab get sub => category.subs[_sub[cat]];

  @override
  void initState() {
    super.initState();
    ctl.addListener(_changed);
    nav.addListener(_redraw);
    stagePlay.addListener(_redraw);
    _syncNav();
    cam.go(sub.framing, orbit: sub.orbit);
    startInput();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_lookRead) {
      _lookRead = true;
      look = savedLook(Shell.of(context).settings);
    }
    if (_library == null) {
      _library = widget.library ?? CharacterLibrary(Shell.of(context).storage);
      if (!_library!.loaded) _library!.load();
    }
    // (The character's Gear page lists the saved weapons.)
    if (weapons.library == null) {
      weapons.library = WeaponLibrary(Shell.of(context).storage);
      weapons.library!.load().then((_) => _redraw());
    }
    weapons.thumbs ??= WeaponThumbs(
      Studio.of(context).weapons,
      enabled: Studio.of(context).thumbs.enabled,
    );
  }

  @override
  void dispose() {
    ctl.removeListener(_changed);
    nav.removeListener(_redraw);
    stagePlay.removeListener(_redraw);
    stagePlay.posing = false;
    stopInput();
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
      _snack('Can\'t wear that: $p');
    }
    setState(() {});
  }

  void _redraw() {
    if (mounted) setState(() {});
  }

  /// What a page needs to build its rows.
  TabCtx get tabCtx => TabCtx(
    ctl,
    look,
    library: _library,
    onBackView: (_) => cam.go(Framing.back),
    onLoaded: (d) => ctl.startSlot(d == null ? null : _library?.savedIdOf(d)),
    onRename: rename,
    onRandomAll: () => _randomise(Shuffle.all),
    weapons: weapons.library,
    weaponThumbs: weapons.thumbs,
    onLockerWeapon: _weaponFromLocker,
  );

  /// Picks a weapon from the Asset Locker for the character to carry.
  Future<void> _weaponFromLocker() async {
    final locker = Shell.of(context).locker;
    if (!locker.ready && !await locker.connect()) return;
    if (!mounted) return;
    final info = await pickCreation(
      context,
      locker,
      pad: inputMode == InputMode.pad ? padKind : null,
      kinds: const {WeaponDesign.kind},
    );
    if (info == null) return;
    final bytes = await locker.read(info);
    if (bytes == null || !mounted) return;
    try {
      final w = weaponFromBytes(bytes);
      ctl.set(ctl.design.withWeapon(w.carry!, w));
      sfx.play(Blip.select);
    } on Object {
      _snack('"${info.name}" is not a weapon');
    }
  }

  /// Points the cursor's memory at the page on show.
  void _syncNav() {
    nav.source = () => sub.rows(tabCtx);
    nav.showPage('${category.id}/${sub.label}');
    // (The Pose page holds the portrait's pose on the stage.)
    final posing =
        subject == SubjectKind.character &&
        category.id == 'moves' &&
        sub.label == 'Pose';
    if (stagePlay.posing != posing) {
      stagePlay.posing = posing;
      stagePlay.endTry();
    }
  }

  void _snack(String text) {
    // (A save or export still going when the screen changed.)
    if (!mounted) return;
    ScaffoldMessenger.maybeOf(context)
      ?..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text)));
  }

  // ------------------------------------------------------------ navigation

  void goCategory(int i, {int? subIndex}) {
    final n = categories.length;
    nav.closeLayers();
    setState(() {
      cat = (i % n + n) % n;
      if (subIndex != null) _sub[cat] = subIndex;
    });
    _pageChanged();
  }

  void goSub(int i) {
    final n = category.subs.length;
    nav.closeLayers();
    setState(() => _sub[cat] = (i % n + n) % n);
    _pageChanged();
  }

  void _pageChanged() {
    ctl.endPreview();
    stagePlay.endTry();
    _syncNav();
    _shot = 0;
    cam.go(sub.framing, orbit: sub.orbit);
    sfx.play(Blip.tab);
  }

  /// Whether the page has a shuffle of its own (not the Moves pages:
  /// a move is not part of the character; nor Gear, which is picked).
  @override
  bool get canShuffle => category.id != 'moves' && category.id != 'gear';

  void _randomise([Shuffle? what]) {
    if (what == null && !canShuffle) return;
    ctl.randomise(what ?? category.shuffle);
    // (Everything new: a new character, not the save it came from.)
    if (what == Shuffle.all) ctl.startSlot();
    sfx.play(Blip.random);
  }

  /// The camera shots R3 steps through: the page's own, closer in,
  /// then the whole body, the face and the back.
  static const shotNames = [
    'This page',
    'Close up',
    'Whole body',
    'Face',
    'From behind',
  ];

  void _goShot(int i) {
    _shot = i % shotNames.length;
    switch (_shot) {
      case 0:
        cam.go(sub.framing, orbit: sub.orbit);
      case 1:
        cam
          ..go(sub.framing, orbit: sub.orbit)
          ..zoom(1.6);
      case 2:
        cam.go(Framing.full);
      case 3:
        cam.go(Framing.face);
      default:
        cam.go(Framing.back);
    }
    setState(() {});
  }

  void _cycleView() => _goShot(_shot + 1);

  bool _lookRead = false;

  /// Steps the look [step] places along PS1 … Clean, wrapping round.
  @override
  void toggleLook([int step = 1]) {
    setState(() => look = look.step(step));
    saveLook(Shell.of(context).settings, look);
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
      _randomise(Shuffle.all);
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
  int get pageCount => category.subs.length;
  @override
  bool get inputActive => subject == SubjectKind.character;
  @override
  void stepCategory(int direction) => goCategory(cat + direction);
  @override
  void stepPage(int direction) => goSub(_sub[cat] + direction);
  @override
  void shuffleHere() => _randomise();
  @override
  void openMenu() => _menu();
  @override
  void nextShot() => _cycleView();
  @override
  void pageShot() => _goShot(0);
  @override
  void dropPreview() {
    ctl.endPreview();
    stagePlay.endTry();
  }

  // ------------------------------------------------------------ actions

  Future<Uint8List?> picture(int size) async {
    final st = _stageKey.currentState;
    if (st == null) return null;
    final img = await st.snapshot(
      ui.Size(size + 0.0, size + 0.0),
      pose: stagePlay.portrait,
    );
    final bytes = await img.toByteData(format: ui.ImageByteFormat.png);
    return bytes?.buffer.asUint8List();
  }

  /// The id of the save the character was loaded from (or last saved
  /// as): saving replaces just that one. Null: a new character, saved as
  /// a new one (names can repeat).
  String? get savedId => ctl.savedId;
  set savedId(String? id) => ctl.savedId = id;

  Future<void> save() => tellTrouble(_snack, () async {
    final lib = _library!;
    final d = ctl.design;
    final services = Shell.of(context);
    final thumb = await picture(256);
    // (Its id from now on, before the save is written: saving again at
    // once replaces it too.)
    await lib.save(d, id: savedId ??= newSaveId(), thumb: thumb);
    final locker = services.locker;
    if (!locker.ready && !await locker.connect()) {
      sfx.play(Blip.save);
      _snack('Saved "${d.name}" on this device');
      return;
    }
    await locker.save(
      type: AssetType.preset,
      name: d.name,
      bytes: characterBytes(d),
      extension: 'json',
      tags: const ['character', 'character creator'],
      thumbnail: thumb,
      extra: const {'kind': CharacterDesign.kind},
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
    _loadBytes(bytes);
  }

  /// Loads a design from a .glb file the Creator exported (its design is
  /// in the file's extras): new here, so it is never saved over a saved
  /// one; saving it adds a save.
  Future<void> loadGlbFile() async {
    final pad = inputMode == InputMode.pad;
    final shell = Shell.of(context);
    final files = await scanGlbFiles(await Exports.folder());
    if (!mounted) return;
    // (A pad can't drive the system's file dialog: the list is all it
    // has. With a mouse the list is first, and "Browse" opens the dialog.)
    if (files.isEmpty && !pad) return _browseGlb(shell);
    LoadTile<List<int>> tile(GlbFile f) => LoadTile(
      '${f.name}  ${f.modified.toString().substring(0, 16)}',
      f.designBytes,
      icon: switch (f.kind) {
        'ride' => Icons.skateboarding,
        'weapon' => Icons.shield_outlined,
        'room' => Icons.home_outlined,
        _ => Icons.person,
      },
    );
    LoadTab<List<int>> tab(String label, String kind) {
      final mine = files.where(
        (f) => kind == 'character'
            ? !const {'ride', 'weapon', 'room'}.contains(f.kind)
            : f.kind == kind,
      );
      return LoadTab('$label ${mine.length}', [
        for (final f in mine) tile(f),
      ], empty: 'No exported $label in Documents/${Exports.folderName}.');
    }

    final pick = await showLoad<List<int>>(
      context,
      title: 'LOAD .GLB',
      pad: pad ? padKind : null,
      tabs: [
        tab('Characters', 'character'),
        tab('Rides', 'ride'),
        tab('Weapons', 'weapon'),
        tab('Rooms', 'room'),
        if (!pad)
          LoadTab('Browse', [
            LoadTile('Browse files...', const <int>[], icon: Icons.folder_open),
          ], empty: ''),
      ],
    );
    if (pick == null || !mounted) return;
    if (pick.isEmpty) return _browseGlb(shell);
    _loadBytes(pick);
  }

  /// Loads a .glb picked in the system's file dialog (a mouse's).
  Future<void> _browseGlb(ShellServices shell) async {
    final picked = await shell.exporter.importFile(const [
      'glb',
    ], label: '3D models');
    if (picked == null || !mounted) return;
    final (name, bytes) = picked;
    final design = glbDesign(bytes);
    if (design == null) {
      _snack('$name has no Character Creator design in it');
      return;
    }
    _loadBytes(utf8.encode(jsonEncode(design)));
  }

  /// Loads a design's JSON [bytes] as a new, unsaved one, going over to
  /// the creator it belongs to.
  void _loadBytes(List<int> bytes) {
    try {
      // (From the Locker or a file: new here, so saving adds a save.)
      if (isRideBytes(bytes)) {
        // (A ride: the creator goes over to it.)
        rides.ctl.load(rideFromBytes(bytes));
        rides.ctl.startSlot();
        setSubject(SubjectKind.rides);
        return;
      }
      if (isWeaponBytes(bytes)) {
        weapons.ctl.load(weaponFromBytes(bytes));
        weapons.ctl.startSlot();
        setSubject(SubjectKind.weapons);
        return;
      }
      if (isRoomBytes(bytes)) {
        rooms.ctl.load(roomFromBytes(bytes));
        rooms.ctl.startSlot();
        setSubject(SubjectKind.rooms);
        return;
      }
      ctl.load(characterFromBytes(bytes));
      ctl.startSlot();
      sfx.play(Blip.select);
    } on FormatException catch (e) {
      _snack('Not a character, a ride or a weapon: ${e.message}');
    } on Object {
      _snack('It is broken: there is nothing to load in it');
    }
  }

  /// The saves screen: load or delete what is saved on this device, or
  /// go on to the Asset Locker.
  Future<void> openSaves() async {
    final pick = await showSaves(
      context,
      characters: _library,
      rides: rides.library,
      weapons: weapons.library,
      pad: inputMode == InputMode.pad ? padKind : null,
    );
    if (!mounted) return;
    switch (pick) {
      case PickCharacter(:final design):
        ctl.load(design);
        ctl.startSlot(_library?.savedIdOf(design));
        sfx.play(Blip.select);
      case PickRide(:final design):
        rides.ctl.load(design);
        rides.ctl.startSlot(rides.library?.savedIdOf(design));
        setSubject(SubjectKind.rides);
      case PickWeapon(:final design):
        weapons.ctl.load(design);
        weapons.ctl.startSlot(weapons.library?.savedIdOf(design));
        setSubject(SubjectKind.weapons);
      case PickLocker():
        await loadFromLocker();
      case null:
        break;
    }
  }

  /// The character as a .glb with the moves a game needs as clips ([all]:
  /// every move, the dances too).
  Future<void> exportGlb({bool all = false, bool props = false}) =>
      tellTrouble(_snack, () async {
        final services = Shell.of(context);
        final d = ctl.design;
        // (Built, its moves baked, and exported off the UI thread, as a
        // ride's is.)
        // (With the face pictures the Save menu's "Faces in .glb" asks for.)
        final glb = await runInBackground(facetGlbExportJob, (
          d.toJson(),
          look.index,
          all,
          chosenFaceSets(services.settings),
          services.settings.get(allLoadoutsSetting),
          int.parse(services.settings.get(colourVariantsSetting)),
        ));
        if (!mounted) return;
        // Each clip's loop flag and group beside the .glb, for engines that
        // drop glTF extras (Godot): `<name>.clips.json` (EXPORTS.md).
        final clips = glbClipsSidecarBytes(glb);
        final name = Exports.fileName(d.name, 'character');
        // ([props]: the held props its clips show, each its own .glb beside
        // it, in a folder of their own: EXPORTS.md, Props.)
        final propFiles = props
            ? await runInBackground(facetPropsJob, (d.toJson(), all))
            : const <(String, Uint8List)>[];
        if (!mounted) return;
        final msg = props
            ? await Exports.saveSet(
                services.exporter,
                '$name.glb',
                glb,
                pad: inputMode == InputMode.pad,
                folderLabel: '$name props',
                mimeType: 'model/gltf-binary',
                companions: {
                  clipsSidecarSuffix: ?clips,
                  for (final (suffix, bytes) in propFiles) suffix: bytes,
                },
              )
            : await Exports.save(
                services.exporter,
                '$name.glb',
                glb,
                pad: inputMode == InputMode.pad,
                mimeType: 'model/gltf-binary',
                companions: {clipsSidecarSuffix: ?clips},
              );
        final locker = services.locker;
        if (locker.ready) {
          final info = await locker.save(
            type: AssetType.model,
            name: d.name,
            bytes: glb,
            extension: 'glb',
            tags: const ['character', 'character creator'],
            thumbnail: await picture(256),
          );
          if (clips != null) {
            await locker.fs.write(
              '${info.type.folder}/${info.id}$clipsSidecarSuffix',
              clips,
            );
          }
        }
        if (msg != null) _snack(msg);
      });

  /// The character as a .glb without what it wears that moves with one
  /// joint, and each of those as its own .glb beside it (EXPORTS.md,
  /// Equipment): a game takes them off and puts them back on.
  Future<void> exportEquipment() => tellTrouble(_snack, () async {
    final services = Shell.of(context);
    final d = ctl.design;
    final (glb, items) = await runInBackground(facetEquipmentJob, (
      d.toJson(),
      look.index,
      chosenFaceSets(services.settings),
      allLoadouts: services.settings.get(allLoadoutsSetting),
    ));
    if (!mounted) return;
    final name = Exports.fileName(d.name, 'character');
    final msg = await Exports.saveSet(
      services.exporter,
      '$name.glb',
      glb,
      pad: inputMode == InputMode.pad,
      folderLabel: '$name equipment',
      mimeType: 'model/gltf-binary',
      companions: {
        clipsSidecarSuffix: ?glbClipsSidecarBytes(glb),
        for (final (suffix, bytes) in items) suffix: bytes,
      },
    );
    if (msg != null && mounted) _snack(msg);
  });

  /// What the character carries ([d]), as its own .glb.
  Future<void> exportGear(WeaponDesign? d) => tellTrouble(_snack, () async {
    if (d == null) return;
    final msg = await Exports.saveGear(
      Shell.of(context),
      d,
      pad: inputMode == InputMode.pad,
      look: look,
    );
    if (msg != null && mounted) _snack(msg);
  });

  Future<void> exportPng() => tellTrouble(_snack, () async {
    final services = Shell.of(context);
    final png = await picture(1024);
    if (png == null) return;
    final name = ctl.design.name;
    final msg = await Exports.save(
      services.exporter,
      '${Exports.fileName(name, 'character')}.png',
      png,
      pad: inputMode == InputMode.pad,
      mimeType: 'image/png',
    );
    // (Pictures go to the Locker's Pictures too.)
    final locker = services.locker;
    if (locker.ready) {
      await locker.save(
        type: AssetType.picture,
        name: name,
        bytes: png,
        extension: 'png',
        tags: const ['character', 'character creator'],
        thumbnail: await picture(256),
      );
    }
    if (msg != null) _snack(msg);
  });

  bool _portraitsBusy = false;

  /// A head-and-shoulders portrait of the character for every basic
  /// emotion ([portraitEmotions]), saved to the Locker's Pictures.
  Future<void> makePortraits() async {
    if (_portraitsBusy) return;
    final locker = Shell.of(context).locker;
    if (!locker.ready && !await locker.connect()) {
      _snack('Portraits need the Asset Locker');
      return;
    }
    if (!mounted) return;
    _portraitsBusy = true;
    final d = ctl.design, l = look;
    _snack('Making ${portraitEmotions.length} portraits of "${d.name}"…');
    try {
      final model = await runInBackground(buildModelJob, (d.toJson(), l.index));
      final rig = await PortraitRig.build(
        d,
        l,
        model: model,
        render: GraphicsSafety.stage(l),
      );
      try {
        for (final e in portraitEmotions) {
          final png = await rig.portrait(e);
          await locker.save(
            type: AssetType.picture,
            name: portraitName(d.name, e),
            bytes: png,
            extension: 'png',
            tags: ['character', 'character creator', 'portrait', e.id],
            thumbnail: png,
            extra: {'portrait': e.id, 'character': d.name},
          );
        }
      } finally {
        rig.dispose();
      }
      sfx.play(Blip.save);
      _snack(
        'Saved ${portraitEmotions.length} portraits of "${d.name}" '
        '(Asset Locker: Pictures)',
      );
    } finally {
      _portraitsBusy = false;
    }
  }

  bool _wornIconsBusy = false;

  /// The inventory icon of each thing the character wears (as its equip
  /// set has them: worn_icons.dart), saved to the Locker's Pictures.
  Future<void> makeWornIcons() async {
    if (_wornIconsBusy) return;
    final locker = Shell.of(context).locker;
    if (!locker.ready && !await locker.connect()) {
      _snack('Icons need the Asset Locker');
      return;
    }
    if (!mounted) return;
    _wornIconsBusy = true;
    final d = ctl.design;
    _snack('Making the icons of what "${d.name}" wears…');
    try {
      final n = await saveWornIcons(locker, d, look);
      if (!mounted) return;
      sfx.play(Blip.save);
      _snack(
        'Saved $n icons of what "${d.name}" wears (Asset Locker: Pictures)',
      );
    } finally {
      _wornIconsBusy = false;
    }
  }

  /// Asks for the character's name (a controller: on the on-screen keyboard).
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

  /// Steps the backdrop [step] places through the list, wrapping round.
  void stepBackdrop(int step) {
    saveBackdrop(Shell.of(context).settings, backdrop.step(step));
    setState(() {});
  }

  Future<void> _menu() async {
    final moves = categories.indexWhere((c) => c.id == 'moves');
    final choice = await showCreatorMenu(
      context,
      input: this,
      pages: () => creatorMenuPages(
        context,
        subject: SubjectKind.character,
        name: ctl.design.name,
        canUndo: ctl.canUndo,
        canRedo: ctl.canRedo,
        look: look,
        backdrop: backdrop,
        shot: shotNames[_shot],
        onLook: toggleLook,
        onBackdrop: stepBackdrop,
        onShot: (d) => _goShot(_shot + d + shotNames.length),
        heldWeapon: ctl.design.rightHand,
        heldLeft: ctl.design.leftHand,
        heldShield: ctl.design.leftArm,
        lighting: ctl.design.lighting,
        onLighting: (d) => ctl.set(
          ctl.design.withLighting(stepLighting(ctl.design.lighting, d)),
          group: 'lighting',
        ),
        blood: ctl.design.blood,
        onBlood: (b) => ctl.set(ctl.design.withBlood(b), group: 'blood'),
      ),
    );
    if (!mounted) return;
    switch (choice) {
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
      case 'loadglb':
        await loadGlbFile();
      case 'glb':
        await exportGlb();
      case 'glb:all':
        await exportGlb(all: true);
      case 'glb:props':
        await exportGlb(props: true);
      case 'glb:equip':
        await exportEquipment();
      case 'glb:equipset':
        await openEquipSet(
          context,
          player: ctl.design,
          look: look,
          faceSets: chosenFaceSets(Shell.of(context).settings),
        );
      case 'glb:weapon':
        await exportGear(ctl.design.rightHand);
      case 'glb:leftHand':
        await exportGear(ctl.design.leftHand);
      case 'glb:shield':
        await exportGear(ctl.design.leftArm);
      case 'png':
        await exportPng();
      case 'portraits':
        await makePortraits();
      case 'icons:worn':
        await makeWornIcons();
      case 'random':
        _randomise(Shuffle.all);
      case 'subject:rides':
        setSubject(SubjectKind.rides);
      case 'subject:weapons':
        setSubject(SubjectKind.weapons);
      case 'subject:rooms':
        setSubject(SubjectKind.rooms);
      case 'subject:vehicles':
        setSubject(SubjectKind.vehicles);
      case 'subject:items':
        setSubject(SubjectKind.items);
      case 'subject:cars':
        setSubject(SubjectKind.cars);
      case 'subject:monsters':
        setSubject(SubjectKind.monsters);
      case 'moves':
        goCategory(moves);
      case 'help':
        setState(() => helpOpen = true);
      case 'effects':
        await openEffects(
          context,
          pad: inputMode == InputMode.pad ? padKind : null,
        );
      case 'realistic':
        await openRealistic(
          context,
          pad: inputMode == InputMode.pad ? padKind : null,
          weapons: weapons.library,
          thumbs: weapons.thumbs,
        );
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
      case 'posters':
        await openPosters(
          context,
          current: ctl.design,
          savedCharacters: [...?_library?.items],
          savedCars: [...?cars.library?.items],
          savedWeapons: [...?weapons.library?.items],
          look: look,
          pad: inputMode == InputMode.pad ? padKind : null,
        );
      case 'gamepack':
        await openGamePack(
          context,
          look: look,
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
    void loadCharacter(CharacterDesign d) {
      ctl.load(d);
      ctl.startSlot(_library?.savedIdOf(d));
      setSubject(SubjectKind.character);
    }

    if (subject == SubjectKind.rides) {
      return RideHome(
        session: rides,
        sfx: sfx,
        onSubject: setSubject,
        characters: _library,
        weapons: weapons.library,
        rider: ctl.design,
        onLoadCharacter: loadCharacter,
        onLoadWeapon: (d) {
          weapons.ctl.load(d);
          weapons.ctl.startSlot(weapons.library?.savedIdOf(d));
          setSubject(SubjectKind.weapons);
        },
      );
    }
    if (subject == SubjectKind.vehicles) {
      return VehicleHome(session: vehicles, sfx: sfx, onSubject: setSubject);
    }
    if (subject == SubjectKind.items) {
      return ItemHome(session: items, sfx: sfx, onSubject: setSubject);
    }
    if (subject == SubjectKind.cars) {
      return CarHome(session: cars, sfx: sfx, onSubject: setSubject);
    }
    if (subject == SubjectKind.monsters) {
      return MonsterHome(session: monsters, sfx: sfx, onSubject: setSubject);
    }
    if (subject == SubjectKind.rooms) {
      return RoomHome(
        session: rooms,
        sfx: sfx,
        onSubject: setSubject,
        onLoadCharacter: loadCharacter,
        characters: _library,
      );
    }
    if (subject == SubjectKind.weapons) {
      return WeaponHome(
        session: weapons,
        sfx: sfx,
        onSubject: setSubject,
        characters: _library,
        rides: rides.library,
        onLoadCharacter: loadCharacter,
        onLoadRide: (d) {
          rides.ctl.load(d);
          rides.ctl.startSlot(rides.library?.savedIdOf(d));
          setSubject(SubjectKind.rides);
        },
      );
    }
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
              tabs: [for (final c in categories) (c.icon, c.label)],
              category: cat,
              onCategory: goCategory,
              pages: [for (final s in category.subs) s.label],
              page: _sub[cat],
              onPage: goSub,
              name: ctl.design.name,
              caption: '${category.label} › ${sub.label}',
              shot: shotNames[_shot],
              onMenu: _menu,
              onView: _cycleView,
              onRename: rename,
              onUndo: ctl.canUndo ? ctl.undo : null,
              onShuffle: canShuffle ? _randomise : null,
              shuffleTip: 'Randomise ${category.label.toLowerCase()}',
              stage: _stage(),
              panel: (compact) => RowPanel(
                key: ValueKey('${category.id}/${sub.label}'),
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

  Widget _stage() => ListenableBuilder(
    listenable: Listenable.merge([stagePlay, panelNav]),
    builder: (context, _) => CharacterStage(
      key: _stageKey,
      controller: ctl,
      cam: cam,
      look: look,
      backdrop: backdrop,
      move: _stageMove,
      ruler: _onHeightRow,
    ),
  );

  /// What the stage plays: the Gear page's battle stance there, else the
  /// move picked (a move that does not fit the gear held is played with
  /// the gear put away: the stage does that).
  String get _stageMove =>
      category.id == 'gear' ? gearStanceId : stagePlay.shown;

  /// The cursor is on Body › Shape's Height row (the stage shows a ruler).
  bool get _onHeightRow {
    if (category.id != 'body' || sub.label != 'Shape') return false;
    final rows = panelNav.rows();
    final i = panelNav.cursorIn(rows);
    return i >= 0 && rows[i].label == 'Height';
  }
}

/// The Start menu's pages, for the character, a ride or a weapon.
List<MenuPage> creatorMenuPages(
  BuildContext context, {
  required SubjectKind subject,
  required String name,
  required bool canUndo,
  required bool canRedo,
  required FacetLook look,
  required Backdrop backdrop,
  required String shot,
  required ValueChanged<int> onLook,
  required ValueChanged<int> onBackdrop,
  required ValueChanged<int> onShot,
  String? loadLabel,
  WeaponDesign? heldWeapon,
  WeaponDesign? heldLeft,
  WeaponDesign? heldShield,
  String? lighting,
  BloodWear? blood,
  ValueChanged<BloodWear?>? onBlood,
  ValueChanged<int>? onLighting,
  bool tiles = false,
}) {
  final settings = Shell.of(context).settings;
  final sizes = textSizes.keys.toList();
  final label = switch (subject) {
    SubjectKind.character => 'Character',
    SubjectKind.rides => 'Ride',
    SubjectKind.weapons => 'Weapon',
    SubjectKind.rooms => 'Room',
    SubjectKind.vehicles => 'Vehicle',
    SubjectKind.items => 'Item',
    SubjectKind.cars => 'Car',
    SubjectKind.monsters => 'Monster',
  };
  return [
    MenuPage(label, [
      const MenuEntry('resume', Icons.play_arrow_rounded, 'Resume'),
      // (Undo on a controller: a shuffle or a wrong pick can be taken
      // back without a keyboard.)
      if (canUndo) const MenuEntry('undo', Icons.undo, 'Undo'),
      if (canRedo) const MenuEntry('redo', Icons.redo, 'Redo'),
      // (The ready-made and saved designs of the Weapon and Ride
      // Creators: they open straight on the parts.)
      if (loadLabel != null)
        MenuEntry('library', Icons.collections_outlined, loadLabel),
      // (A character from the Character Creator walks round the room.)
      if (subject == SubjectKind.rooms)
        const MenuEntry('walk', Icons.directions_walk, 'Walk around'),
      MenuEntry('name', Icons.edit_outlined, 'Name: $name'),
      const MenuEntry('random', Icons.casino_outlined, 'Randomise everything'),
      // (The other creators of the suite.)
      if (subject != SubjectKind.character)
        const MenuEntry('subject:character', Icons.person, 'Character Creator'),
      if (subject != SubjectKind.rides)
        const MenuEntry('subject:rides', Icons.skateboarding, 'Ride Creator'),
      if (subject != SubjectKind.weapons)
        const MenuEntry(
          'subject:weapons',
          Icons.shield_outlined,
          'Weapon Creator',
        ),
      if (subject != SubjectKind.rooms)
        const MenuEntry(
          'subject:rooms',
          Icons.meeting_room_outlined,
          'Room Creator',
        ),
      if (subject != SubjectKind.vehicles)
        const MenuEntry(
          'subject:vehicles',
          Icons.directions_car_outlined,
          'Vehicle Creator',
        ),
      if (subject != SubjectKind.items)
        const MenuEntry(
          'subject:items',
          Icons.local_drink_outlined,
          'Item Creator',
        ),
      if (subject != SubjectKind.cars)
        const MenuEntry(
          'subject:cars',
          Icons.directions_car_filled_outlined,
          'Car Creator',
        ),
      if (subject != SubjectKind.monsters)
        const MenuEntry(
          'subject:monsters',
          Icons.pest_control_outlined,
          'Monster Creator',
        ),
      // (The Character Creator's second style: painted-texture people.)
      if (subject == SubjectKind.character)
        const MenuEntry(
          'realistic',
          Icons.face_retouching_natural,
          realisticCreatorName,
        ),
      const MenuEntry('effects', Icons.auto_awesome, 'Effects'),
      const MenuEntry('gameui', Icons.grid_view, 'Game UI'),
      const MenuEntry('sounds', Icons.volume_up_outlined, 'Sound effects'),
      // (Our own pixel fonts, as .ttf and glyph sheets for a game. Like
      // Effects, Game UI, Sound effects and the Game pack: the suite's own tools, the
      // same in every creator, each creator's menu opening them.)
      const MenuEntry('fonts', Icons.font_download_outlined, 'Fonts'),
      // (Posters of characters and cars, to the Locker's Pictures. Hidden
      // (owner, 2026-12-24): shown only in a build made with
      // --dart-define=POSTERS=true.)
      if (subject == SubjectKind.character &&
          const bool.fromEnvironment('POSTERS'))
        const MenuEntry(
          'posters',
          Icons.photo_library_outlined,
          'Poster maker',
        ),
      // (What the creators saved, written into one folder a game loads.)
      const MenuEntry('gamepack', Icons.inventory_2_outlined, 'Game pack'),
    ]),
    MenuPage('Save', [
      MenuEntry('save', Icons.save_outlined, 'Save ${label.toLowerCase()}'),
      const MenuEntry('saves', Icons.collections_bookmark_outlined, 'My saves'),
      const MenuEntry(
        'load',
        Icons.folder_open_outlined,
        'Load from Asset Locker',
      ),
      // (A character .glb carries its design: it loads as a new one.)
      if (subject == SubjectKind.character)
        const MenuEntry('loadglb', Icons.file_open_outlined, 'Load .glb file'),
      const MenuEntry(
        'glb',
        Icons.view_in_ar_outlined,
        'Export 3D model (.glb)',
      ),
      // (A building or a dungeon whole: every room and the file that
      // joins them. EXPORTS.md, Whole places.)
      if (subject == SubjectKind.rooms)
        const MenuEntry('place', Icons.apartment, 'Export whole place'),
      // (A big outdoor area as the pieces a game loads: world_page.dart.)
      if (tiles) const MenuEntry('tiles', Icons.grid_on, 'Export in tiles'),
      // (The plain export has the game's moves; this one every dance too.)
      if (subject == SubjectKind.character)
        const MenuEntry(
          'glb:all',
          Icons.view_in_ar_outlined,
          'Export 3D model, all moves (.glb)',
        ),
      // (The props its moves hold, a potion bottle..., each as its own
      // .glb beside it.)
      if (subject == SubjectKind.character)
        const MenuEntry(
          'glb:props',
          Icons.view_in_ar_outlined,
          'Export 3D model with props',
        ),
      // (Hats, glasses, bags... each as its own .glb beside it.)
      if (subject == SubjectKind.character)
        const MenuEntry(
          'glb:equip',
          Icons.view_in_ar_outlined,
          'Export with separate equipment',
        ),
      // (A bare body and every garment of the outfits ticked fitted to
      // it, each its own .glb, with equip.json: a game's equip screen.)
      if (subject == SubjectKind.character)
        const MenuEntry(
          'glb:equipset',
          Icons.checkroom_outlined,
          'Export equip set',
        ),
      // (Which face pictures a character's .glb carries: each costs
      // file size. EXPORTS.md, Faces.)
      if (subject == SubjectKind.character)
        MenuEntry(
          'faceSets',
          Icons.face_outlined,
          'Faces in .glb',
          value: () => faceSetsLabels[settings.get(faceSetsSetting)] ?? '',
          onStep: (d) {
            final keys = faceSetsLabels.keys.toList();
            final i = keys.indexOf(settings.get(faceSetsSetting));
            settings.set(
              faceSetsSetting,
              keys[(i + d + keys.length) % keys.length],
            );
          },
        ),
      // (Every loadout's clips, not only what it carries: a game's equip
      // screen can change it. EXPORTS.md, Loadouts.)
      if (subject == SubjectKind.character)
        MenuEntry(
          'allLoadouts',
          Icons.swap_horiz,
          'All loadouts in .glb',
          value: () => settings.get(allLoadoutsSetting) ? 'On' : 'Off',
          onStep: (_) => settings.set(
            allLoadoutsSetting,
            !settings.get(allLoadoutsSetting),
          ),
        ),
      // (Its kind's colourways in a monster's .glb, for a game's enemy
      // variants. EXPORTS.md, Colour variants.)
      if (subject == SubjectKind.monsters)
        MenuEntry(
          'monsterColourways',
          Icons.palette_outlined,
          'Colourways in .glb',
          value: () => settings.get(monsterColourwaysSetting) ? 'On' : 'Off',
          onStep: (_) => settings.set(
            monsterColourwaysSetting,
            !settings.get(monsterColourwaysSetting),
          ),
        ),
      // (Every part's damage stages in a car's .glb, for a game that
      // damages it part by part; off: a smaller file. EXPORTS.md, Cars:
      // Damage.)
      if (subject == SubjectKind.cars)
        MenuEntry(
          'carDamage',
          Icons.car_crash_outlined,
          'Damage stages in .glb',
          value: () => settings.get(carDamageSetting) ? 'On' : 'Off',
          onStep: (_) =>
              settings.set(carDamageSetting, !settings.get(carDamageSetting)),
        ),
      // (A car's feelings and moves as clips in its .glb. EXPORTS.md,
      // Cars: Feelings and moves.)
      if (subject == SubjectKind.cars)
        MenuEntry(
          'carActs',
          Icons.mood,
          'Feelings in .glb',
          value: () => settings.get(carActsSetting) ? 'On' : 'Off',
          onStep: (_) =>
              settings.set(carActsSetting, !settings.get(carActsSetting)),
        ),
      // (Other colour sets of it in its .glb, for a game's enemy and NPC
      // variants. EXPORTS.md, Colour variants.)
      if (subject == SubjectKind.character)
        MenuEntry(
          'colourVariants',
          Icons.palette_outlined,
          'Colour variants in .glb',
          value: () =>
              colourVariantsLabels[settings.get(colourVariantsSetting)] ?? '',
          onStep: (d) {
            final keys = colourVariantsLabels.keys.toList();
            final i = keys.indexOf(settings.get(colourVariantsSetting));
            settings.set(
              colourVariantsSetting,
              keys[(i + d + keys.length) % keys.length],
            );
          },
        ),
      // (What the character carries, each as its own .glb.)
      if (heldWeapon != null)
        const MenuEntry(
          'glb:weapon',
          Icons.view_in_ar_outlined,
          'Export held sword (.glb)',
        ),
      if (heldLeft != null)
        const MenuEntry(
          'glb:leftHand',
          Icons.view_in_ar_outlined,
          'Export left-hand sword (.glb)',
        ),
      if (heldShield != null)
        const MenuEntry(
          'glb:shield',
          Icons.view_in_ar_outlined,
          'Export shield (.glb)',
        ),
      const MenuEntry('png', Icons.image_outlined, 'Export picture (.png)'),
      // (A face picture for every basic emotion, to the Locker's Pictures.)
      if (subject == SubjectKind.character)
        const MenuEntry(
          'portraits',
          Icons.face_retouching_natural,
          'Make portraits (every emotion)',
        ),
      // (A small menu picture, the kind a game's item list shows, to the
      // Locker's Pictures.)
      if (subject == SubjectKind.weapons || subject == SubjectKind.items)
        const MenuEntry(
          'icon',
          Icons.inventory_2_outlined,
          'Make inventory icon',
        ),
      // (The same of each thing the character wears: hats, clothes,
      // jewellery.)
      if (subject == SubjectKind.character)
        const MenuEntry(
          'icons:worn',
          Icons.inventory_2_outlined,
          'Make inventory icons (worn things)',
        ),
    ]),
    MenuPage('View', [
      MenuEntry(
        'look',
        Icons.blur_on,
        'Look',
        value: () => look.label,
        onStep: onLook,
      ),
      MenuEntry(
        'backdrop',
        Icons.wallpaper,
        'Backdrop',
        value: () => backdrop.label,
        onStep: onBackdrop,
      ),
      MenuEntry(
        'shot',
        Icons.cameraswitch_outlined,
        'Camera',
        value: () => shot,
        onStep: onShot,
      ),
      // (The lighting look it is shown in, kept with the design and
      // named in its .glb: none, every look, every shot set-up of the
      // lighting set. EXPORTS.md, Lighting.)
      if (onLighting != null)
        MenuEntry(
          'lighting',
          Icons.wb_incandescent_outlined,
          'Lighting',
          value: () => lightingLabel(lighting),
          onStep: onLighting,
        ),
      // (Kept with the design; its .glb wears it. EXPORTS.md, Blood on
      // characters.)
      if (onBlood != null) ...[
        MenuEntry(
          'blood',
          Icons.water_drop_outlined,
          'Blood',
          value: () => bloodLabel(blood),
          onStep: (d) => onBlood(stepBlood(blood, d)),
        ),
        MenuEntry(
          'bloodColour',
          Icons.palette_outlined,
          'Blood colour',
          value: () => bloodColourLabel(blood),
          onStep: (d) => onBlood(stepBloodColour(blood, d)),
        ),
        MenuEntry(
          'bloodFade',
          Icons.opacity,
          'Blood fade',
          value: () => bloodFadeLabel(blood),
          onStep: (d) => onBlood(stepBloodFade(blood, d)),
        ),
      ],
      MenuEntry(
        'textSize',
        Icons.format_size,
        'Text size',
        value: () => textSizes[settings.get(textSizeSetting)] ?? '',
        onStep: (d) {
          final i = sizes.indexOf(settings.get(textSizeSetting));
          settings.set(
            textSizeSetting,
            sizes[(i + d + sizes.length) % sizes.length],
          );
        },
      ),
      if (subject == SubjectKind.character)
        const MenuEntry('moves', Icons.directions_run, 'Moves and poses'),
    ]),
    const MenuPage('More', [
      MenuEntry('help', Icons.sports_esports_outlined, 'Controls'),
      MenuEntry('settings', Icons.settings_outlined, 'Settings'),
      MenuEntry('about', Icons.info_outline, 'About'),
    ]),
  ];
}
