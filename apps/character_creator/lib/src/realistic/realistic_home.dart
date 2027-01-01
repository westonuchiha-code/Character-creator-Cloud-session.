// The Character Creator (non-anime) (master list 10n; 'realistic' in the
// code): the Character Creator's second style, opened from the Start
// menu. People as a console of the early 2000s drew them: a low-poly
// man or woman, dressed (the clothes are the figure's own skin), mitten
// hands, one small painted picture. The body sliders every character
// has (Proportions and BodyTweaks, the very ones of the Body › Shape
// page), a live preview, saved to and loaded from the Asset Locker (kind
// 'character', model 'realistic') and exported as a .glb with every move
// baked for its body.
//
// A controller: LB and RB flip the pages, up and down move, left and
// right change a setting, A chooses, Y turns the view, X switches between
// the whole body and the face, B closes. Fingers and the mouse tap the
// pages and rows, drag the sliders and the preview. The Clothes page is
// the Character Creator's own (realistic_wear.dart): a page a slot (LT and
// RT), a grid of pictures on A.
import 'dart:async';
import 'dart:convert';

import 'package:app_shell/app_shell.dart';
import 'package:character_kit/facet.dart'
    show
        BodyTweaks,
        Proportions,
        WeaponDesign,
        bodyUseExtras,
        clipsSidecarSuffix,
        glbClipsSidecarBytes,
        PartSlot,
        gunInfo,
        npcBodyNote;
import 'package:character_kit/realistic.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pad_input/pad_input.dart';

import '../blood_layer.dart';
import '../backdrops/backdrop.dart';
import '../chrome.dart' show PageTabs;
import '../exports.dart';
import '../look_setting.dart';
import '../pad_core.dart';
import '../first_person.dart';
import '../render.dart' show Studio, gearGlbJob, shotOf;
import '../row_panel.dart';
import '../rows.dart' show NoteRow, PageRow;
import '../saves.dart'
    show LoadTab, LoadTile, PickFrame, pickCreation, showLoad;
import '../stage.dart' show CharacterStageState;
import '../tabs_gear.dart';
import '../text_entry.dart';
import '../theme.dart';
import '../weapons/weapon_controller.dart' show WeaponLibrary, weaponFromBytes;
import '../weapons/weapon_render.dart' show WeaponThumbs;
import '../widgets.dart' show compactUi;
import 'realistic_jobs.dart';
import 'realistic_face.dart';
import 'realistic_marks.dart';
import 'realistic_stage.dart';
import 'realistic_wear.dart';
import 'shooters.dart';

/// What the Start menu calls it.
const realisticCreatorName = 'Character Creator (non-anime)';

/// Shows the Character Creator (non-anime) ([pad]: the controller's kind,
/// null for a mouse or fingers), on [start] if given. [weapons]: the
/// Weapon Creator's saves, for its Gear page, and [thumbs] what pictures
/// them.
Future<void> openRealistic(
  BuildContext context, {
  PadKind? pad,
  RealisticDesign? start,
  WeaponLibrary? weapons,
  WeaponThumbs? thumbs,
}) async {
  // (The pictures of the options are made and kept with the creator's.)
  final studio = Studio.of(context);
  CharacterStageState.covered++;
  try {
    await showDialog<void>(
      context: context,
      builder: (context) => Studio(
        factory: studio.factory,
        thumbs: studio.thumbs,
        child: Theme(
          data: Cc.theme(),
          child: RealisticHome(
            pad: pad,
            start: start,
            weapons: weapons,
            thumbs: thumbs,
          ),
        ),
      ),
    );
  } finally {
    CharacterStageState.covered--;
  }
}

/// A realistic design as the Asset Locker keeps it.
Uint8List realisticBytes(RealisticDesign d) =>
    Uint8List.fromList(utf8.encode(jsonEncode(d.toJson())));

/// Whether [bytes] are a realistic character's file.
bool isRealisticBytes(List<int> bytes) {
  try {
    return RealisticDesign.isRealistic(jsonDecode(utf8.decode(bytes)));
  } on FormatException {
    return false;
  }
}

/// [bytes] read as a realistic design (a [FormatException] if they are
/// not one).
RealisticDesign realisticFromBytes(List<int> bytes) {
  final j = jsonDecode(utf8.decode(bytes));
  if (!RealisticDesign.isRealistic(j)) {
    throw const FormatException('Not a realistic character');
  }
  return RealisticDesign.fromJson((j as Map).cast<String, Object?>());
}

/// The Locker's details of a saved realistic design.
const realisticLockerExtra = {
  'kind': RealisticDesign.kind,
  'model': RealisticDesign.model,
};

/// The pages, in tab order.
const realisticPages = [
  'Body',
  'Part by part',
  'Face',
  'Skin marks',
  'Clothes',
  'Gear',
  'Save',
];

/// A row of a page: a choice or slider changed with left and right, or
/// an action run with A.
class RealisticRow {
  RealisticRow(
    this.label, {
    this.value,
    this.slider,
    this.onStep,
    this.run,
    this.icon,
  });
  final String label;
  final String Function()? value;

  /// A slider's place: its value, ends and what sets it.
  final ({
    double value,
    double min,
    double max,
    int steps,
    ValueChanged<double> set,
  })?
  slider;
  final void Function(int direction)? onStep;
  final Future<void> Function()? run;
  final IconData? icon;
}

class RealisticHome extends StatefulWidget {
  const RealisticHome({
    super.key,
    this.pad,
    this.start,
    this.weapons,
    this.thumbs,
  });
  final PadKind? pad;
  final WeaponLibrary? weapons;
  final WeaponThumbs? thumbs;
  final RealisticDesign? start;

  @override
  State<RealisticHome> createState() => RealisticHomeState();
}

class RealisticHomeState extends State<RealisticHome> {
  late RealisticDesign design = widget.start ?? mainMan();
  int page = 0, at = 0;
  String message = '';
  bool busy = false;
  final cam = RealisticCam();
  final stageKey = GlobalKey<RealisticStageState>();
  final _scroll = ScrollController();

  // ---- the clothes: the Character Creator's own pages

  /// Which of [realisticWearPages] is on show.
  int wearPage = 0;

  /// The cursor in the clothes' rows and grids.
  final nav = PanelNav();

  /// An option being looked at before it is chosen.
  RealisticDesign? _preview;

  /// Whether the clothes' pages are on show.
  bool get onClothes =>
      realisticPages[page] == 'Clothes' && design.outfit != null;

  // ---- the marks on the skin (realistic_marks.dart)

  /// Whether the skin marks' page is on show.
  bool get onMarks =>
      realisticPages[page] == 'Skin marks' && design.outfit != null;

  late final marks = RealisticMarks(
    design: () => design,
    onSet: set,
    onPreview: (d) => setState(() => _preview = d),
    look: _lookAtMark,
  );

  // The camera to the place of the mark chosen.
  void _lookAtMark() {
    final v = marks.area?.view;
    cam.shot = RealisticShot.body;
    if (v != null) cam.turnTo(v.yaw);
  }

  /// Whether the Gear page is on show (the low-poly figure's: the earlier
  /// detailed body has no closed hands).
  bool get onGear => realisticPages[page] == 'Gear' && design.outfit != null;

  /// Whether the Face page is on show (realistic_face.dart).
  bool get onFace => realisticPages[page] == 'Face';

  /// The Face page's: the face and what is in it, by their pictures, then
  /// the beard's and the others'.
  List<PageRow> facePageRows() => [
    ...realisticFaceRows(
      design: design,
      onSet: set,
      onPreview: (d) => setState(() => _preview = d),
    ),
    for (final r in _faceRows())
      StepRow(r.label, shown: r.value!, onStep: r.onStep!),
  ];

  /// Whether the page on show is one of rows and grids ([nav]).
  bool get _onPanel => onClothes || onMarks || onGear || onFace;

  RealisticWearCtx get _wearCtx => RealisticWearCtx(
    design: () => design,
    slot: realisticWearPages[wearPage].slot,
    look: savedLook(Shell.of(context).settings),
    onSet: set,
    onPreview: (d) => setState(() => _preview = d),
  );

  List<PageRow> wearRows() =>
      realisticWearRows(_wearCtx, realisticWearPages[wearPage]);

  /// The rows of the page on show: the marks', the face's, the gear's or
  /// the clothes'.
  List<PageRow> panelRows() => onMarks
      ? marks.rows()
      : onFace
      ? facePageRows()
      : onGear
      ? carriedRows()
      : wearRows();

  /// The Gear page's: the Character Creator's own.
  List<PageRow> carriedRows() {
    RealisticDesign put(GearSlot slot, WeaponDesign? w) =>
        slot == GearSlot.leftHand
        ? design.withLeftHand(w)
        : design.withWeapon(slot.carry, w);
    return [
      ...gearRows(
        GearPage(
          on: (slot) => switch (slot) {
            GearSlot.rightHand => design.rightHand,
            GearSlot.leftArm => design.leftArm,
            GearSlot.leftHand => design.leftHand,
          },
          put: (slot, w) => set(put(slot, w)),
          preview: (slot, w) => setState(() => _preview = put(slot, w)),
          endPreview: () => setState(() => _preview = null),
          look: savedLook(Shell.of(context).settings),
          mine: widget.weapons?.items ?? const [],
          thumbs: widget.thumbs,
          onLocker: () => unawaited(gearFromLocker()),
        ),
      ),
      NoteRow(
        'Make your own in the Weapon Creator (Start menu); its saves show '
        'here. The left hand and a shield take each other\'s place.',
      ),
    ];
  }

  /// Puts a weapon from the Asset Locker where it is carried.
  Future<void> gearFromLocker() async {
    final locker = Shell.of(context).locker;
    if (!locker.ready && !await locker.connect()) {
      _say('The Asset Locker is not set up');
      return;
    }
    if (!mounted) return;
    final info = await pickCreation(
      context,
      locker,
      pad: widget.pad,
      kinds: const {WeaponDesign.kind},
    );
    if (info == null) return;
    final bytes = await locker.read(info);
    if (bytes == null || !mounted) return;
    try {
      final w = weaponFromBytes(bytes);
      set(design.withWeapon(w.carry!, w));
    } on Object {
      _say('"${info.name}" is not a weapon');
    }
  }

  void _redraw() {
    if (mounted) setState(() {});
  }

  /// Shows page [i] of the clothes, the camera where it looks.
  void selectWear(int i) {
    final n = realisticWearPages.length;
    nav.closeLayers();
    setState(() {
      wearPage = (i % n + n) % n;
      cam.shot = RealisticShot.body;
    });
  }

  // What the preview shows: the option looked at or the design, without
  // what would hide it. (The same object while neither changes: the
  // preview builds a new one's body.)
  RealisticDesign? _seenOf, _seen;
  int _seenPage = -1;
  SkinMarkArea? _seenArea;
  RealisticDesign get seen {
    if (onGear || onFace) return _preview ?? design;
    if (!_onPanel) return design;
    final of = _preview ?? design;
    final area = onMarks ? marks.areaOf(of) : null;
    if (!identical(of, _seenOf) ||
        _seenPage != (onMarks ? -2 : wearPage) ||
        _seenArea != area) {
      _seenOf = of;
      _seenPage = onMarks ? -2 : wearPage;
      _seenArea = area;
      _seen = onMarks
          ? area == null
                ? of
                : uncoveredMark(of, area)
          : uncovered(of, realisticWearPages[wearPage].slot);
    }
    return _seen!;
  }

  @override
  void initState() {
    super.initState();
    nav
      ..source = panelRows
      ..addListener(_redraw);
  }

  @override
  void dispose() {
    nav
      ..removeListener(_redraw)
      ..dispose();
    _scroll.dispose();
    super.dispose();
  }

  void set(RealisticDesign d) => setState(() => design = d);

  // ------------------------------------------------------------ rows

  List<RealisticRow> rowsOf(int page) => switch (realisticPages[page]) {
    'Body' => _bodyRows(),
    'Part by part' => _partRows(),
    'Face' => _faceRows(),
    // (The marks have the shared rows; the earlier detailed body, which
    // only an old file has, takes none.)
    'Skin marks' => [
      RealisticRow('This older body takes no marks', icon: Icons.info_outline),
    ],
    'Clothes' => [..._accessoryRows(), ..._bloodRows()],
    'Gear' => [_plainBodyGearRow()],
    _ => _saveRows(),
  };

  List<RealisticRow> get rows => rowsOf(page);

  List<RealisticRow> _bodyRows() {
    final p = design.proportions;
    Proportions with_(String k, double v) =>
        Proportions.fromJson({...p.toJson(), k: (v * 1000).round() / 1000});
    void sex(int _) {
      final other = design.sex == RealisticSex.male
          ? RealisticSex.female
          : RealisticSex.male;
      // (Each body starts in its own outfit; one that was picked or
      // changed stays on.)
      final as = design.outfit;
      final started =
          as == ROutfit.of(design.sex) &&
          design.clothes.isEmpty &&
          design.colors.isEmpty;
      set(
        design.copyWith(
          sex: other,
          outfit: () => started ? ROutfit.of(other) : as,
        ),
      );
    }

    return [
      RealisticRow(
        'Body',
        value: () => design.sex.label,
        onStep: sex,
        run: () async => sex(1),
        icon: Icons.wc,
      ),
      for (final (label, key, value) in [
        ('Height', 'height', p.height),
        ('Head', 'head', p.head),
        ('Legs', 'legs', p.legs),
        ('Shoulders', 'shoulders', p.shoulders),
        ('Build', 'build', p.build),
      ])
        RealisticRow(
          label,
          value: () => '${(value * 100).round()}%',
          slider: (
            value: value,
            min: Proportions.min,
            max: Proportions.max,
            steps: 20,
            set: (v) => set(design.copyWith(proportions: with_(key, v))),
          ),
        ),
      RealisticRow(
        'As measured',
        icon: Icons.restart_alt,
        run: () async => set(
          design.copyWith(
            proportions: const Proportions(),
            tweaks: const BodyTweaks(),
            shape: const RBodyShape(),
          ),
        ),
      ),
    ];
  }

  List<RealisticRow> _partRows() {
    final t = design.tweaks;
    return [
      for (final id in BodyTweaks.ids)
        RealisticRow(
          BodyTweaks.labels[id]!,
          value: () {
            final v = (t[id] * 100).round();
            return v > 0 ? '+$v' : '$v';
          },
          slider: (
            value: t[id],
            min: BodyTweaks.min,
            max: BodyTweaks.max,
            steps: 20,
            set: (v) => set(
              design.copyWith(tweaks: t.withValue(id, (v * 10).round() / 10)),
            ),
          ),
        ),
      if (design.outfit != null)
        for (final e in RBodyShape.labels.entries)
          RealisticRow(
            e.value,
            value: () {
              final v = (design.shape[e.key] * 100).round();
              return v > 0 ? '+$v' : '$v';
            },
            slider: (
              value: design.shape[e.key],
              min: RBodyShape.min,
              max: RBodyShape.max,
              steps: 20,
              set: (v) => set(
                design.copyWith(
                  shape: design.shape.withValue(e.key, (v * 10).round() / 10),
                ),
              ),
            ),
          ),
      RealisticRow(
        'Parts as measured',
        icon: Icons.restart_alt,
        run: () async => set(
          design.copyWith(
            tweaks: const BodyTweaks(),
            shape: const RBodyShape(),
          ),
        ),
      ),
    ];
  }

  List<RealisticRow> _faceRows() {
    final f = design.face;
    void beard(int d) {
      const all = RBeard.values;
      final next = all[(f.beard.index + d + all.length) % all.length];
      set(design.copyWith(face: f.copyWith(beard: next)));
    }

    void moustache(int _) =>
        set(design.copyWith(face: f.copyWith(moustache: !f.moustache)));
    // (Its own first, then each creature's or machine's.)
    void eyes(int d) {
      const all = [null, ...RIris.values];
      final next = all[(all.indexOf(f.iris) + d + all.length) % all.length];
      set(design.copyWith(face: f.copyWith(iris: () => next)));
    }

    void teeth(int d) {
      const all = [null, ...RTeeth.values];
      final next = all[(all.indexOf(f.teeth) + d + all.length) % all.length];
      set(design.copyWith(face: f.copyWith(teeth: () => next)));
    }

    return [
      RealisticRow(
        'Beard',
        value: () => f.beard.label,
        onStep: beard,
        run: () async => beard(1),
        icon: Icons.face_6_outlined,
      ),
      RealisticRow(
        'Moustache',
        value: () => f.moustache ? 'On' : 'Off',
        onStep: moustache,
        run: () async => moustache(1),
        icon: Icons.face_6_outlined,
      ),
      RealisticRow(
        'Creature eyes',
        value: () => f.iris?.label ?? 'None',
        onStep: eyes,
        run: () async => eyes(1),
        icon: Icons.visibility_outlined,
      ),
      RealisticRow(
        'Teeth',
        value: () => f.teeth?.label ?? 'Their own',
        onStep: teeth,
        run: () async => teeth(1),
        icon: Icons.mood_outlined,
      ),
    ];
  }

  /// The blood on it: which, and its colour (blood_layer.dart).
  List<RealisticRow> _bloodRows() => [
    for (final (label, value, step) in [
      ('Blood', bloodLabel, stepBlood),
      ('Blood colour', bloodColourLabel, stepBloodColour),
      ('Blood fade', bloodFadeLabel, stepBloodFade),
    ])
      () {
        void by(int d) {
          final b = step(design.blood, d);
          set(design.copyWith(blood: () => b));
        }

        return RealisticRow(
          label,
          value: () => value(design.blood),
          onStep: by,
          run: () async => by(1),
          icon: Icons.water_drop_outlined,
        );
      }(),
  ];

  // What is worn in each accessory slot: none, or one of the realistic
  // style's own pieces for it. (The low-poly figure's clothes have the
  // Character Creator's own pages: [wearRows]; these slots are for the
  // earlier detailed body only, as a file saved with it loads.)
  List<RealisticRow> _accessoryRows() {
    if (design.outfit != null) return const [];
    const slots = [
      ('hair', 'Hair', Icons.face_outlined),
      ('head', 'Hat', Icons.checkroom_outlined),
      ('face', 'Glasses', Icons.visibility_outlined),
      ('ears', 'Earrings', Icons.diamond_outlined),
      ('neck', 'Necklace', Icons.diamond_outlined),
      ('wrists', 'Wrist', Icons.watch_outlined),
      ('top', 'Top', Icons.checkroom_outlined),
      ('bottom', 'Bottoms', Icons.checkroom_outlined),
      ('shoes', 'Shoes', Icons.directions_walk_outlined),
    ];
    return [
      for (final (slot, label, icon) in slots)
        () {
          final all = [
            for (final a in RAccessory.all)
              if (a.slot == slot) a,
          ];
          void step(int d) {
            final now = all.indexWhere((a) => a.id == design.accessories[slot]);
            // (-1 is none: one step before the first.)
            final next = (now + 1 + d + all.length + 1) % (all.length + 1) - 1;
            final worn = {...design.accessories}..remove(slot);
            if (next >= 0) worn[slot] = all[next].id;
            set(design.copyWith(accessories: worn));
          }

          return RealisticRow(
            label,
            value: () =>
                RAccessory.of(design.accessories[slot] ?? '')?.label ?? 'None',
            onStep: step,
            run: () async => step(1),
            icon: icon,
          );
        }(),
    ];
  }

  // (What the Gear page says for the earlier detailed body.)
  RealisticRow _plainBodyGearRow() => RealisticRow(
    'Dress it to carry gear',
    icon: Icons.checkroom_outlined,
    run: () async => set(design.copyWith(outfit: () => ROutfit.of(design.sex))),
  );

  List<RealisticRow> _saveRows() => [
    RealisticRow(
      'Name',
      value: () => design.name,
      icon: Icons.edit_outlined,
      run: rename,
    ),
    RealisticRow('Save to Asset Locker', icon: Icons.save_outlined, run: save),
    RealisticRow(
      'Load from Asset Locker',
      icon: Icons.folder_open_outlined,
      run: load,
    ),
    RealisticRow(
      'Ready-made characters',
      icon: Icons.groups_outlined,
      run: loadReady,
    ),
    RealisticRow(
      'Export 3D model (.glb)',
      icon: Icons.view_in_ar_outlined,
      run: () => exportGlb(),
    ),
    RealisticRow(
      'Export 3D model, all moves (.glb)',
      icon: Icons.view_in_ar_outlined,
      run: () => exportGlb(all: true),
    ),
    RealisticRow(
      'New character',
      icon: Icons.person_add_alt,
      run: () async {
        marks.forget();
        set(RealisticDesign.dressed(sex: design.sex));
      },
    ),
  ];

  // ---------------------------------------------------------- actions

  void _say(String m) {
    if (mounted) setState(() => message = m);
  }

  Future<void> _busy(Future<void> Function() work) async {
    if (busy) return;
    setState(() => busy = true);
    try {
      await work();
    } catch (e) {
      _say('Something went wrong: $e');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> rename() async {
    final name = await askText(
      context,
      title: 'Name',
      initial: design.name,
      pad: widget.pad,
    );
    if (name == null || name.trim().isEmpty || !mounted) return;
    set(design.copyWith(name: name.trim()));
  }

  /// Saves the design to the Asset Locker (its Presets), with a picture.
  Future<void> save() => _busy(() async {
    final locker = Shell.of(context).locker;
    if (!locker.ready && !await locker.connect()) {
      _say('The Asset Locker is not set up');
      return;
    }
    final thumb = await stageKey.currentState?.picture(256);
    await locker.save(
      type: AssetType.preset,
      name: design.name,
      bytes: realisticBytes(design),
      extension: 'json',
      tags: const ['character', 'character creator', 'realistic'],
      thumbnail: thumb,
      extra: realisticLockerExtra,
    );
    _say('Saved "${design.name}" (Asset Locker: Presets)');
  });

  /// Loads a realistic design from the Asset Locker.
  Future<void> load() async {
    final locker = Shell.of(context).locker;
    if (!locker.ready && !await locker.connect()) {
      _say('The Asset Locker is not set up');
      return;
    }
    if (!mounted) return;
    final info = await pickCreation(
      context,
      locker,
      pad: widget.pad,
      kinds: const {RealisticDesign.kind},
    );
    if (info == null) return;
    final bytes = await locker.read(info);
    if (bytes == null || !mounted) return;
    loadBytes(bytes);
  }

  /// The ready-made characters, as pictures: the one picked is on show, to
  /// be changed, saved and exported like any other.
  Future<void> loadReady() async {
    final ctx = _wearCtx;
    final studio = Studio.of(context);
    final now = jsonEncode(design.toJson());
    final pick = await showLoad<RealisticDesign>(
      context,
      title: 'READY-MADE CHARACTERS',
      pad: widget.pad,
      tabs: [
        LoadTab('With guns', [
          for (final s in shooters)
            LoadTile(
              s.label,
              s.design,
              icon: Icons.person_outline,
              // (The pictures' maker does not reach into a dialog by itself.)
              art: () => Studio(
                factory: studio.factory,
                thumbs: studio.thumbs,
                child: ctx.armed(s.design),
              ),
              selected: jsonEncode(s.design.toJson()) == now,
            ),
        ], empty: 'No ready-made characters.'),
      ],
    );
    if (pick == null || !mounted) return;
    marks.forget();
    set(pick);
    _say('Loaded "${pick.name}"');
  }

  /// [bytes] (a saved design) on show; a base-set character is refused.
  void loadBytes(List<int> bytes) {
    try {
      marks.forget();
      set(realisticFromBytes(bytes));
      _say('Loaded "${design.name}"');
    } on FormatException {
      _say(
        'That is a Character Creator (base set) character: '
        'load it in the Character Creator',
      );
    }
  }

  /// Exports the .glb: the body, its sliders (the design in its extras),
  /// every game move baked for it ([all]: every dance too), with the
  /// clips' sidecar beside it.
  Future<void> exportGlb({bool all = false}) => _busy(() async {
    _say('Exporting…');
    final services = Shell.of(context);
    final glb = await runInBackground(realisticExportJob, (
      design.toJson(),
      all,
    ));
    if (!mounted) return;
    // (The props its clips show, each its own file: EXPORTS.md, Props; the
    // monitor of the stack moves too, where every move goes in.)
    final props = await runInBackground(realisticPropsJob, (
      design.toJson(),
      all,
    ));
    if (!mounted) return;
    final name = Exports.fileName(design.name, 'character');
    final msg = await Exports.save(
      services.exporter,
      '$name.glb',
      glb,
      pad: widget.pad != null,
      mimeType: 'model/gltf-binary',
      companions: {
        clipsSidecarSuffix: ?glbClipsSidecarBytes(glb),
        for (final (suffix, bytes) in props) suffix: bytes,
        // (What it carries: each its own file, named as in the packs.)
        for (final (slot, w) in [
          ('rightHand', design.rightHand),
          ('leftArm', design.leftArm),
          ('leftHand', design.leftHand),
        ])
          if (w != null)
            ' - carried $slot.glb': ?await runInBackground(gearGlbJob, (
              w.toJson(),
              savedLook(services.settings).index,
            )),
        // (Its own arms and the camera, for a game seen through its eyes.)
        if (design.rightHand case final w? when gunInfo(w) != null)
          firstPersonSuffix: ?await runInBackground(realisticFirstPersonJob, (
            design.toJson(),
            1024,
          )),
      },
    );
    _say(msg ?? '');
  });

  // ------------------------------------------------------------ input

  void selectPage(int p) {
    final n = realisticPages.length;
    nav.closeLayers();
    setState(() {
      _preview = null;
      final was = page;
      page = (p % n + n) % n;
      at = 0;
      // (The face's page looks at the face.)
      final face = realisticPages.indexOf('Face');
      if (page == face) {
        cam.shot = RealisticShot.face;
      } else if (was == face) {
        cam.shot = RealisticShot.body;
      }
      if (onMarks) _lookAtMark();
    });
    _reveal();
  }

  void moveTo(int i) {
    setState(() => at = i.clamp(0, rows.length - 1));
    _reveal();
  }

  void step(int direction) {
    final r = rows[at];
    if (r.onStep != null) return r.onStep!(direction);
    final s = r.slider;
    if (s == null) return;
    final by = (s.max - s.min) / s.steps;
    s.set((s.value + by * direction).clamp(s.min, s.max).toDouble());
  }

  Future<void> choose() async {
    final r = rows[at];
    if (r.run != null) return r.run!();
    step(1);
  }

  void _reveal() => WidgetsBinding.instance.addPostFrameCallback((_) {
    if (!_scroll.hasClients) return;
    final h = _rowHeight;
    final top = at * h, view = _scroll.position.viewportDimension;
    if (top < _scroll.offset) {
      _scroll.jumpTo(top);
    } else if (top + h > _scroll.offset + view) {
      _scroll.jumpTo(top + h - view);
    }
  });

  double get _rowHeight => compactUi(context) ? 40 : 54;

  bool onPad(PadButton b) {
    if (busy && b != PadButton.east) return true;
    if (_onPanel) {
      if (nav.layer != null) return nav.handle(b, context);
      if (onClothes && (b == PadButton.l2 || b == PadButton.r2)) {
        selectWear(wearPage + (b == PadButton.l2 ? -1 : 1));
        return true;
      }
      if (nav.handle(b, context)) return true;
    }
    switch (b) {
      case PadButton.l1:
        selectPage(page - 1);
      case PadButton.r1:
        selectPage(page + 1);
      case PadButton.up:
        moveTo(at - 1);
      case PadButton.down:
        moveTo(at + 1);
      case PadButton.left:
        step(-1);
      case PadButton.right:
        step(1);
      case PadButton.south:
        unawaited(choose());
      case PadButton.north:
        cam.turn(0.785);
      case PadButton.west:
        setState(
          () => cam.shot = cam.shot == RealisticShot.body
              ? RealisticShot.face
              : RealisticShot.body,
        );
      default:
        return false;
    }
    return true;
  }

  // ------------------------------------------------------------ build

  @override
  Widget build(BuildContext context) {
    final big = !compactUi(context);
    final settings = Shell.of(context).settings;
    final list = rows;
    if (at >= list.length) at = list.isEmpty ? 0 : list.length - 1;
    final clothes = onClothes, panel = _onPanel;
    final wear = realisticWearPages[wearPage];
    if (clothes) {
      nav.showPage('realistic/${wear.label}');
      final shot = shotOf(design.spec, wear.framing);
      cam.close = wear.slot == null ? null : (y: shot.y, span: shot.span);
    } else if (onMarks) {
      nav.showPage('realistic/marks');
      final v = marks.areaOf(_preview ?? design)?.view;
      final s = design.spec;
      cam.close = v == null
          ? null
          : (y: v.y * s.height, span: v.span * s.height / 1.7);
      cam.aside = v == null ? 0 : v.x * s.height / 1.7;
    } else {
      cam.close = null;
      if (onGear) nav.showPage('realistic/gear');
      if (onFace) nav.showPage('realistic/face');
    }
    if (!onMarks) cam.aside = 0;
    // (A phone held upright: the preview above the rows, not squeezed
    // beside them.)
    final view = MediaQuery.sizeOf(context);
    final tall = view.height > view.width * 1.2;
    final rowList = ListView.builder(
      key: const Key('realisticRows'),
      controller: _scroll,
      itemExtent: _rowHeight,
      itemCount: list.length,
      itemBuilder: (context, i) => _Row(
        key: ValueKey('realistic ${list[i].label}'),
        row: list[i],
        on: i == at,
        big: big,
        onTap: () {
          moveTo(i);
          if (list[i].run != null && !busy) unawaited(choose());
        },
      ),
    );
    final preview = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: ClipRect(
            child: RealisticStage(
              key: stageKey,
              design: seen,
              cam: cam,
              look: savedLook(settings),
              backdrop: savedBackdrop(settings),
            ),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          '${design.name}: ${design.sex.label.toLowerCase()}, '
          '${(design.spec.height * 100).round()} cm',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: Cc.head(big ? 20 : 15, color: Cc.amber),
        ),
        // (the note on a far-stretched body, by its size sliders)
        if (page == 0 && bodyUseExtras(design.toJson()) != null)
          Text(npcBodyNote, style: Cc.label(big ? 16 : 12, color: Cc.dim)),
        // (the note on a beard arms go through, on the Beards page)
        if (onClothes &&
            realisticWearPages[wearPage].slot == PartSlot.beard &&
            beardInTheWay(design.wear?.at(PartSlot.beard)))
          Text(
            beardFitNote,
            key: const Key('beardFitNote'),
            style: Cc.label(big ? 16 : 12, color: Cc.dim),
          ),
        Text(
          busy ? 'Working…' : message,
          key: const Key('realisticMessage'),
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: Cc.label(big ? 16 : 12, color: Cc.dim),
        ),
      ],
    );
    final side = !panel
        ? rowList
        : !clothes
        ? RowPanel(
            key: ValueKey(nav.page),
            nav: nav,
            rows: nav.rows(),
            showCursor: widget.pad != null,
            compact: !big,
          )
        : Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (clothes)
                PageTabs(
                  labels: [for (final p in realisticWearPages) p.label],
                  selected: wearPage,
                  onPick: selectWear,
                  mode: widget.pad == null ? InputMode.touch : InputMode.pad,
                  // (The bumpers flip the creator's own pages: the triggers
                  // flip these.)
                  hint: (b, key, {double size = 22}) => PadGlyph(
                    b == PadButton.l1 ? PadButton.l2 : PadButton.r2,
                    widget.pad!,
                    size: size,
                  ),
                  big: big,
                ),
              Expanded(
                child: RowPanel(
                  key: ValueKey(nav.page),
                  nav: nav,
                  rows: nav.rows(),
                  showCursor: widget.pad != null,
                  compact: !big,
                ),
              ),
            ],
          );
    final toFace = cam.shot == RealisticShot.body ? 'Face' : 'Body';
    return PadScope(
      autofocus: false,
      onButton: onPad,
      child: PickFrame(
        title: realisticCreatorName.toUpperCase(),
        pad: widget.pad,
        tabs: realisticPages,
        tab: page,
        onTab: selectPage,
        prompts: [
          if (panel) ...[
            for (final l in nav.legend())
              if (l.buttons.last != PadButton.down) (l.buttons.last, l.label),
          ] else
            (PadButton.south, list[at].run != null ? 'Choose' : 'Change'),
          if (!panel || nav.layer == null) ...[
            (PadButton.west, toFace),
            (PadButton.north, 'Turn'),
            (PadButton.east, 'Close'),
          ],
        ],
        child: tall
            ? Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(flex: 5, child: preview),
                  const SizedBox(height: 8),
                  Expanded(flex: 6, child: side),
                ],
              )
            : Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SizedBox(
                    width: panel ? (big ? 500 : 236) : (big ? 360 : 200),
                    child: side,
                  ),
                  const SizedBox(width: 10),
                  Expanded(child: preview),
                ],
              ),
      ),
    );
  }

  /// The design on show (tests).
  @visibleForTesting
  RealisticDesign get shown => design;
}

class _Row extends StatelessWidget {
  const _Row({
    super.key,
    required this.row,
    required this.on,
    required this.big,
    required this.onTap,
  });
  final RealisticRow row;
  final bool on, big;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final s = row.slider;
    final text = Cc.label(big ? 19 : 14, color: on ? Cc.amber : Cc.text);
    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10),
        decoration: BoxDecoration(
          color: on ? Cc.line : null,
          border: Border(
            left: BorderSide(
              color: on ? Cc.amber : Colors.transparent,
              width: 4,
            ),
          ),
        ),
        child: Row(
          children: [
            if (row.icon != null) ...[
              Icon(row.icon, size: big ? 22 : 16, color: Cc.dim),
              const SizedBox(width: 8),
            ],
            if (s == null)
              // (A long label on a small screen shrinks to fit: it is
              // never cut short.)
              Expanded(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(row.label, maxLines: 1, style: text),
                ),
              )
            else
              SizedBox(
                width: big ? 130 : 72,
                child: Text(
                  row.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: text,
                ),
              ),
            if (s != null)
              Expanded(
                child: SliderTheme(
                  data: SliderTheme.of(context).copyWith(
                    trackHeight: 3,
                    thumbShape: RoundSliderThumbShape(
                      enabledThumbRadius: big ? 8 : 6,
                    ),
                    overlayShape: SliderComponentShape.noOverlay,
                    activeTrackColor: Cc.amber,
                    inactiveTrackColor: Cc.bevelLo,
                    thumbColor: on ? Cc.amber : Cc.text,
                  ),
                  child: Slider(
                    value: s.value.clamp(s.min, s.max).toDouble(),
                    min: s.min,
                    max: s.max,
                    divisions: s.steps,
                    onChanged: s.set,
                  ),
                ),
              ),
            if (row.value != null)
              SizedBox(
                width: s == null ? (big ? 150 : 90) : (big ? 52 : 36),
                child: Text(
                  row.value!(),
                  textAlign: TextAlign.right,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: text,
                ),
              ),
          ],
        ),
      ),
    );
  }
}
