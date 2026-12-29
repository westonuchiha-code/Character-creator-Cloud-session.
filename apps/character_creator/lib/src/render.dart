import 'dart:async';

import 'blood_layer.dart';

import 'dart:convert';
import 'dart:io' show Platform;
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:app_shell/app_shell.dart';
import 'package:car_kit/car_kit.dart' show seatedGlbParts;
import 'package:character_kit/facet.dart';
import 'package:engine3d/engine3d.dart';
import 'package:engine3d/gpu.dart';
import 'package:material_ui/material_ui.dart';

import 'brush_clips.dart' show brushSizeOf;
import 'gun_clips.dart' show gunOf;
import 'cloth_markers.dart';
import 'glb_moves.dart';
import 'held_props.dart' show propFiles;
import 'graphics_safety.dart';
import 'shoe_markers.dart';
import 'weapons/weapon_render.dart';

/// Whether [d] has a walking stick in its right hand.
bool holdsStick(CharacterDesign d) =>
    d.rightHand != null && stickInfo(d.rightHand!) != null;

/// The size the walking stick in [d]'s right hand is held at (null: none).
List<double>? stickScaleOf(CharacterDesign d) {
  if (!holdsStick(d)) return null;
  final k = heldScale(d.toSpec(), WeaponKind.stick);
  return [k.x, k.y, k.z];
}

/// A model to build off the UI thread: the design (as JSON, so it can be
/// sent) and the look's index.
typedef ModelJob = (Map<String, Object?>, int);

/// Builds a model (meshes and painted pages): the slow part, run in the
/// background.
/// (A character with a sword is built with its right hand a fist; with a
/// vape wand, a cupped hand so the wand shows.)
FacetModel buildModelJob(ModelJob job) {
  final d = CharacterDesign.fromJson(job.$1);
  final r = d.rightHand;
  return FacetModel.holding(
    d.toSpec(),
    FacetLook.values[job.$2],
    right: r != null,
    left: d.leftHand != null,
    rightHand: handFor(r?.weaponTypeOf?.kind),
  );
}

/// A character's .glb (its model built and exported, its design in the
/// file's extras, the moves a game needs baked for it as named clips:
/// glb_moves.dart), run in the background.
Uint8List facetGlbJob(ModelJob job) =>
    _withBlood(_facetGlb(job, all: false), job.$1);

/// Like [facetGlbJob], with every move as a clip (the dances too).
Uint8List facetGlbAllMovesJob(ModelJob job) =>
    _withBlood(_facetGlb(job, all: true), job.$1);

// (The blood layer, the blood it wears and its shoes' prints:
// blood_layer.dart.)
Uint8List _withBlood(Uint8List glb, Map<String, Object?> design) =>
    characterBloodGlb(glb, CharacterDesign.fromJson(design));

/// A character's .glb as the Save menu exports it: the design and the
/// look's index, [all] moves or the game's, and which face pictures go
/// in ([FaceSets.toJson]), run in the background.
typedef GlbExportJob = (
  Map<String, Object?> design,
  int look,
  bool all,
  Map<String, Object?> faces,
  bool allLoadouts,
  int colourVariants,
);

/// Whether a character's .glb carries every loadout's clip variants, not
/// only those of what it carries (EXPORTS.md, Loadouts): the Save menu's
/// "All loadouts in .glb".
const allLoadoutsSetting = BoolSetting(
  key: 'glbAllLoadouts',
  title: 'All loadouts in character exports',
  subtitle:
      'Every loadout\'s clips (bare hands, sword, two swords, sword and '
      'shield, vape wand), for a game that changes what is carried',
  section: 'Exports',
);

/// Which face pictures a character's .glb carries beyond every mood in
/// full and talking (character_kit's [FaceSets] presets; EXPORTS.md,
/// Faces): the Save menu's "Faces in .glb".
const faceSetsSetting = ChoiceSetting(
  key: 'glbFaceSets',
  title: 'Faces in character exports',
  subtitle:
      'Which face pictures a character .glb carries (each costs file '
      'size). Small: the moods only. Standard: the moods blink and talk, '
      'and each at 50% too. Full: at 25, 50 and 75% too, all blinking and '
      'talking',
  section: 'Exports',
  defaultValue: 'standard',
  choices: faceSetsLabels,
);

/// How many colour variants a character's .glb carries besides its own
/// colours (master list step 5; EXPORTS.md, Colour variants): the Save
/// menu's "Colour variants in .glb".
const colourVariantsSetting = ChoiceSetting(
  key: 'glbColourVariants',
  title: 'Colour variants in character exports',
  subtitle:
      'Other colour sets of the character in its .glb (its clothes, hair '
      'and jewellery recoloured, its skin and eyes kept), for a game\'s '
      'enemy and NPC variants: switch them in the game',
  section: 'Exports',
  defaultValue: '0',
  choices: colourVariantsLabels,
);

/// [colourVariantsSetting]'s choices.
const colourVariantsLabels = {'0': 'None', '2': '2', '4': '4', '8': '8'};

/// The colour variants [d]'s .glb carries ([n] of them): [d] recoloured
/// ([colourVariantOf]), each seed from its design, so the same character
/// gets the same variants every time.
List<CharacterDesign> glbColourVariants(CharacterDesign d, int n) {
  var h = 0x811C9DC5;
  // (Without the lighting look it is shown in: the same character.)
  for (final c in jsonEncode(d.plain.toJson()).codeUnits) {
    h = ((h ^ c) * 0x01000193) & 0x7FFFFFFF;
  }
  return [
    for (var k = 1; k <= n; k++)
      colourVariantOf(d, h + k * 104729, name: '${d.name} ${k + 1}'),
  ];
}

/// [FaceSets.named] for people: short names (a menu row's value); what
/// each carries is in [faceSetsSetting]'s subtitle.
const faceSetsLabels = {
  'small': 'Small',
  'standard': 'Standard',
  'full': 'Full',
};

/// The face sets the settings ask for, as [FaceSets.toJson] (to send to
/// a background job).
Map<String, Object?> chosenFaceSets(SettingsStore settings) =>
    FaceSets.fromJson(settings.get(faceSetsSetting)).toJson();

/// [facetGlbJob] / [facetGlbAllMovesJob] with the face sets and colour
/// variants chosen, the
/// face pictures painted and the cloth solved on several isolates first
/// (the same bytes as one at a time: character_kit's paintFacePngs and
/// solveClothKeys).
Future<Uint8List> facetGlbExportJob(GlbExportJob job) async {
  final faceSets = FaceSets.fromJson(job.$4);
  final model = buildModelJob((job.$1, job.$2));
  // (With hanging cloth (a long coat, a skirt) baking the clips takes
  // long: they are baked on several isolates, each building the figure.
  // Without, building it again costs more than sharing the baking saves.)
  List<FacetClip>? baked;
  Map<String, Object?>? markers;
  if (ClothRig.of(model).grids.isNotEmpty) {
    final n = math.max(1, math.min(Platform.numberOfProcessors, 8));
    final shares = await Future.wait([
      for (var w = 0; w < n; w++)
        runInBackground(_clipsShare, (job.$1, job.$2, job.$3, job.$5, w, n)),
    ]);
    baked = [
      for (var i = 0; i < shares.fold(0, (a, s) => a + s.length); i++)
        shares[i % n][i ~/ n],
    ];
    // (And its cloth markers, measured the same way: cloth_markers.dart.)
    markers = {
      for (final share in await Future.wait([
        for (var w = 0; w < n; w++)
          runInBackground(_markersShare, (job.$1, job.$2, job.$3, w, n)),
      ]))
        ...share,
    };
  }
  final parts = _glbParts(
    job.$1,
    model,
    all: job.$3,
    allLoadouts: job.$5,
    baked: baked,
    markers: markers,
  );
  final (faces, cloth) = await (
    paintFacePngs(model, faceSets),
    solveClothKeys(model, parts.clips),
  ).wait;
  return _withBlood(
    exportFacetGlb(
      model,
      design: job.$1,
      clips: parts.clips,
      extras: parts.extras,
      hairVariants: parts.hairVariants,
      stand: glbStand(model, rightHandGear(CharacterDesign.fromJson(job.$1))),
      faceSets: faceSets,
      facePngs: faces,
      clothKeys: cloth,
      colourVariants: [
        for (final v in glbColourVariants(
          CharacterDesign.fromJson(job.$1),
          job.$6,
        ))
          FacetColourVariant(
            v.name,
            buildModelJob((v.toJson(), job.$2)),
            design: v.toJson(),
          ),
      ],
    ),
    job.$1,
  );
}

/// One isolate's share of a character's clips ([glbClips] with `part`,
/// `parts`): (design, look, all moves, all loadouts, part, parts).
List<FacetClip> _clipsShare(
  (Map<String, Object?>, int, bool, bool, int, int) job,
) {
  final d = CharacterDesign.fromJson(job.$1);
  final model = buildModelJob((job.$1, job.$2));
  final big = carriedBigness(d);
  return glbClips(
    model,
    sword: d.rightHand != null,
    shield: d.leftArm != null,
    loadout: designLoadout(d),
    all: job.$3,
    bigRight: big.right,
    bigLeft: big.left,
    rightHand: rightHandGear(d),
    allLoadouts: job.$4,
    part: job.$5,
    parts: job.$6,
  );
}

/// One isolate's share of a character's cloth markers
/// ([clothMarkerMoves] with `part`, `parts`): (design, look, all moves,
/// part, parts).
Map<String, Object?> _markersShare(
  (Map<String, Object?>, int, bool, int, int) job,
) {
  final d = CharacterDesign.fromJson(job.$1);
  return clothMarkerMoves(
    buildModelJob((job.$1, job.$2)),
    glbMoveIds(
      all: job.$3,
      loadout: designLoadout(d),
      brush: brushSizeOf(d),
      gun: gunOf(d),
      stick: holdsStick(d),
    ),
    mini: d.body == 'kid',
    part: job.$4,
    parts: job.$5,
  );
}

Uint8List _facetGlb(
  ModelJob job, {
  required bool all,
  FaceSets faceSets = FaceSets.standard,
  bool allLoadouts = false,
}) {
  final model = buildModelJob(job);
  final parts = _glbParts(job.$1, model, all: all, allLoadouts: allLoadouts);
  return exportFacetGlb(
    model,
    design: job.$1,
    clips: parts.clips,
    extras: parts.extras,
    hairVariants: parts.hairVariants,
    stand: glbStand(model, rightHandGear(CharacterDesign.fromJson(job.$1))),
    faceSets: faceSets,
  );
}

/// A character's clips, file extras and hair variants as its .glb
/// carries them ([all]: every move; [allLoadouts]: every loadout's).
({
  List<FacetClip> clips,
  Map<String, Object?> extras,
  Map<String, Float32List> hairVariants,
})
_glbParts(
  Map<String, Object?> design,
  FacetModel model, {
  required bool all,
  bool allLoadouts = false,
  List<FacetClip>? baked,
  Map<String, Object?>? markers,
}) {
  final d = CharacterDesign.fromJson(design);
  final sword = d.rightHand != null, shield = d.leftArm != null;
  final loadout = designLoadout(d);
  // (Oversized gear is held further out, as on the stage.)
  final big = carriedBigness(d);
  // (Sat in every seat of every car body: EXPORTS.md, Car seats.)
  final seats = seatedGlbParts(model);
  return (
    clips: [
      ...?baked,
      if (baked == null)
        ...glbClips(
          model,
          sword: sword,
          shield: shield,
          loadout: loadout,
          all: all,
          bigRight: big.right,
          bigLeft: big.left,
          rightHand: rightHandGear(d),
          allLoadouts: allLoadouts,
        ),
      ...seats.clips,
    ],
    extras: {
      ...glbClipSet(
        all: all,
        sword: sword,
        shield: shield,
        loadout: loadout,
        allLoadouts: allLoadouts,
        brush: brushSizeOf(d),
        gun: gunOf(d),
        stick: stickScaleOf(d),
      ),
      ...seats.extras,
      // (Where the shins stand out of the shoes: shoe_markers.dart.)
      ...shoeMarkers(d),
      // (How the hanging clothes work in each move: cloth_markers.dart.)
      ...clothMarkers(
        model,
        glbMoveIds(
          all: all,
          loadout: loadout,
          brush: brushSizeOf(d),
          gun: gunOf(d),
          stick: holdsStick(d),
        ),
        mini: d.body == 'kid',
        measured: markers,
      ),
    },
    hairVariants: seats.hairVariants,
  );
}

/// The character's .glb without what it wears that moves with one joint
/// (hats, glasses, earrings, bags, bracelets, rings), and each of those
/// as a .glb of its own (EXPORTS.md, Equipment), run in the background:
/// the character first, then `(file name suffix, bytes)` per item.
/// [faces]: which face pictures go in ([FaceSets.toJson]).
/// [allLoadouts]: every loadout's clips ([allLoadoutsSetting]).
(Uint8List, List<(String, Uint8List)>) facetEquipmentJob(
  (Map<String, Object?>, int, Map<String, Object?> faces, {bool allLoadouts})
  job,
) {
  final d = CharacterDesign.fromJson(job.$1);
  final model = buildModelJob((job.$1, job.$2));
  final sword = d.rightHand != null, shield = d.leftArm != null;
  final loadout = designLoadout(d);
  final big = carriedBigness(d);
  final out = exportFacetWithEquipment(
    model,
    design: job.$1,
    clips: glbClips(
      model,
      sword: sword,
      shield: shield,
      loadout: loadout,
      bigRight: big.right,
      bigLeft: big.left,
      rightHand: rightHandGear(d),
      allLoadouts: job.allLoadouts,
    ),
    extras: {
      ...glbClipSet(
        all: false,
        sword: sword,
        shield: shield,
        loadout: loadout,
        allLoadouts: job.allLoadouts,
        brush: brushSizeOf(d),
        gun: gunOf(d),
        stick: stickScaleOf(d),
      ),
      // (Where the shins stand out of the shoes: shoe_markers.dart.)
      ...shoeMarkers(d),
      // (How the hanging clothes work in each move: cloth_markers.dart.)
      ...clothMarkers(
        model,
        glbMoveIds(
          loadout: loadout,
          brush: brushSizeOf(d),
          gun: gunOf(d),
          stick: holdsStick(d),
        ),
        mini: d.body == 'kid',
      ),
    },
    // (Sat in every seat of every car body: EXPORTS.md, Car seats.)
    more: seatedGlbParts,
    stand: glbStand(model, rightHandGear(d)),
    faceSets: FaceSets.fromJson(job.$3),
  );
  final frame = BloodFrame.of(out.character.bytes);
  return (
    characterBloodGlb(out.character.bytes, d),
    [
      for (final i in out.items)
        (' - ${i.fileStem}.glb', garmentBloodGlb(i.bytes, frame, d.blood)),
      // (The props its clips show: held_props.dart.)
      ...propFiles(model.spec, glbMoveIds(loadout: loadout), name: d.name),
    ],
  );
}

/// The props the character's game clips show ([all]: every move's), each
/// as `(file name suffix, bytes)` (held_props.dart), run in the
/// background.
List<(String, Uint8List)> facetPropsJob((Map<String, Object?>, bool) job) {
  final d = CharacterDesign.fromJson(job.$1);
  return propFiles(
    d.toSpec(),
    glbMoveIds(all: job.$2, loadout: designLoadout(d)),
    name: d.name,
  );
}

/// A weapon's or shield's own .glb (null: a design this kit does not
/// know), run in the background: the design and the look's index (its
/// page's filter).
Uint8List? gearGlbJob((Map<String, Object?>, int) job) {
  final d = WeaponDesign.fromJson(job.$1);
  return d == null ? null : exportGearGlb(d, look: FacetLook.values[job.$2]);
}

/// Builds models in the background ([inline] in tests: on this thread),
/// keeping the last few: an option's thumbnail and its preview on the big
/// model share one build.
class ModelFactory {
  ModelFactory({this.inline = false, this.keep = 10});
  final bool inline;
  final int keep;
  final _recent = <String, Future<FacetModel>>{};

  Future<FacetModel> build(CharacterDesign d, FacetLook look) {
    // (The model is the same whatever lighting look it is shown in.)
    final json = d.plain.toJson();
    final key = '${look.name}|${jsonEncode(json)}';
    final have = _recent.remove(key);
    if (have != null) return _recent[key] = have;
    final job = (json, look.index);
    final f = inline
        ? Future.sync(() => buildModelJob(job))
        : runInBackground(buildModelJob, job);
    _recent[key] = f;
    f.catchError((Object _) {
      _recent.remove(key);
      return Future<FacetModel>.error('');
    }).ignore();
    while (_recent.length > keep) {
      _recent.remove(_recent.keys.first);
    }
    return f;
  }
}

/// How a picture of a character is framed.
enum Framing {
  full,
  head,
  face,
  eyes,
  torso,
  legs,
  feet,
  back,
  neck,
  ears,
  wrist,
  hands,
  backTorso,

  /// Face on to the chest (painting a chest print).
  chest,

  /// Waist to mid thigh (underwear).
  hips,
}

/// How [f] frames [s]: the height looked at, the height of the view
/// there, the camera's pitch and its turn round the character (0: from
/// the front; a little turned for a 3/4 view).
({double y, double span, double pitch, double yaw}) shotOf(
  FacetSpec s,
  Framing f,
) {
  final h = s.height, head = s.head.height;
  final chin = h - head;
  final eyes = chin + head * s.head.eyeY;
  // (Arms hang at the sides: from the side a wrist is mid-picture.)
  final wrist = s.shoulderY - (s.upperArm + s.foreArm) * 0.96;
  final (y, span, pitch, yaw) = switch (f) {
    Framing.full => (h * 0.5, h * 1.14, -0.06, 0.38),
    Framing.back => (h * 0.5, h * 1.14, -0.06, math.pi + 0.38),
    Framing.head => (h - head * 0.55, head * 2.0, -0.08, 0.5),
    Framing.face => (chin + head * 0.48, head * 1.35, -0.03, 0.28),
    Framing.eyes => (eyes, head * 0.85, -0.02, 0.22),
    Framing.torso => (
      (s.neckY + s.hipsY) / 2,
      (s.neckY - s.hipsY) * 2.0,
      -0.05,
      0.42,
    ),
    Framing.legs => (s.legTopY * 0.5, s.legTopY * 1.25, -0.1, 0.42),
    Framing.hips => (s.legTopY * 0.97, s.legTopY * 0.8, -0.05, 0.42),
    Framing.feet => (0.12, 0.62, -0.42, 0.65),
    // (Chin to stomach: a choker and a long chain both show.)
    Framing.neck => (
      s.neckY - (s.neckY - s.hipsY) * 0.3,
      (s.neckY - s.hipsY) * 1.12,
      -0.04,
      0.3,
    ),
    Framing.backTorso => (
      (s.neckY + s.hipsY) / 2,
      (s.neckY - s.hipsY) * 2.0,
      -0.05,
      math.pi + 0.3,
    ),
    Framing.chest => (
      s.chestY - (s.neckY - s.hipsY) * 0.12,
      (s.neckY - s.hipsY) * 1.5,
      -0.03,
      0.12,
    ),
    Framing.ears => (chin + head * 0.42, head * 1.2, -0.03, 1.15),
    Framing.wrist => (wrist, head * 1.5, -0.12, 1.5),
    // (Both hands, from the front: a ring on the right hand shows too. The
    // arms hang at about 24 degrees from the body.)
    Framing.hands => (
      wrist - s.handLen * 0.6,
      math.max(
        head * 1.15,
        2 * (s.shoulderX + (s.upperArm + s.foreArm) * 0.41 + s.handW) * 1.3,
      ),
      -0.16,
      0.2,
    ),
  };
  return (y: y, span: span, pitch: pitch, yaw: yaw);
}

/// A camera framing [f] of [s].
Camera frameCamera(FacetSpec s, Framing f, {double fov = 26}) {
  final shot = shotOf(s, f);
  final dist = shot.span / 2 / math.tan(fov / 2 * math.pi / 180);
  final cam = Camera(yaw: shot.yaw, pitch: shot.pitch, fov: fov);
  cam.position = Vector3(0, shot.y, 0) - cam.forward * dist;
  return cam;
}

/// Lowers the arms from the bind pose (as the sheets do).
void relaxArms(FacetCharacter c, [double degrees = 24]) {
  c.joints['upperArmL']!.rotation = Quaternion.axisAngle(
    Vector3(0, 0, 1),
    degrees * math.pi / 180,
  );
  c.joints['upperArmR']!.rotation = Quaternion.axisAngle(
    Vector3(0, 0, 1),
    -degrees * math.pi / 180,
  );
}

/// Pictures of options on the character being made, rendered from models
/// built in the background and kept (the newest [keep]) by what they show.
class ThumbCache {
  ThumbCache(this.factory, {this._enabled = true, this.keep = 360});
  final ModelFactory factory;

  /// False: nothing is rendered (widget tests, or CREATOR_THUMBS=0).
  bool get enabled => _enabled && GraphicsSafety.thumbsEnabled;
  final bool _enabled;
  final int keep;

  /// Side of a picture in pixels.
  static const size = 176;

  final _done = <String, ui.Image>{};
  final _waiting = <String, _Job>{};
  final _order = <String>[];
  int _running = 0;
  // One at a time: fewer texture uploads in flight. The owner's NVIDIA
  // driver (RTX 5070, D3D11 via ANGLE) crashed on a worker thread while
  // pictures and the preview were being built together.
  static const _parallel = 1;
  final _renderer = GpuRenderer();

  static String keyOf(CharacterDesign d, Framing f, FacetLook look) =>
      '${f.name}|${look.name}|${jsonEncode(d.plain.toJson())}';

  ui.Image? peek(String key) {
    final i = _done.remove(key);
    if (i != null) _done[key] = i;
    return i;
  }

  /// The picture kept as [key], when it is ready ([draw] makes it, with
  /// this cache's renderer, in its turn).
  Future<ui.Image>? request(String key, PictureMaker draw) {
    if (!enabled) return null;
    final have = peek(key);
    if (have != null) return Future.value(have);
    final w = _waiting[key];
    if (w != null) {
      return w.done.future;
    }
    final job = _Job(draw);
    _waiting[key] = job;
    _order.add(key);
    _pump();
    return job.done.future;
  }

  /// Drops a request nobody waits for any more (not started yet).
  void cancel(String key) {
    final w = _waiting[key];
    if (w == null || w.started) return;
    _waiting.remove(key);
    _order.remove(key);
    w.done.completeError(StateError('cancelled'));
    unawaited(w.done.future.catchError((Object _) => _blank));
  }

  static final ui.Image _blank = _makeBlank();
  static ui.Image _makeBlank() {
    final r = ui.PictureRecorder();
    ui.Canvas(r);
    return r.endRecording().toImageSync(1, 1);
  }

  void _pump() {
    while (_running < _parallel && _order.isNotEmpty) {
      final key = _order.removeAt(0);
      final job = _waiting[key];
      if (job == null || job.started) continue;
      job.started = true;
      _running++;
      job
          .draw(this)
          .then(
            (img) {
              _done[key] = img;
              while (_done.length > keep) {
                // (Not disposed: a picture may still be on screen.)
                _done.remove(_done.keys.first);
              }
              job.done.complete(img);
            },
            onError: (Object e) {
              job.done.completeError(e);
              unawaited(job.done.future.catchError((Object _) => _blank));
            },
          )
          .whenComplete(() {
            _waiting.remove(key);
            _running--;
            _pump();
          });
    }
  }

  /// The picture of a Character Creator character [d] framed as [f].
  Future<ui.Image> character(
    CharacterDesign d,
    Framing f,
    FacetLook look,
  ) async {
    final model = await factory.build(d, look);
    return inTurn(() async {
      final c = await instantiateFacet(model);
      try {
        relaxArms(c);
        return await drawn(c.root, model.spec, f, look);
      } finally {
        c.dispose();
      }
    });
  }

  /// [work] on the graphics card when it is a picture's turn (the preview
  /// comes first).
  Future<ui.Image> inTurn(Future<ui.Image> Function() work) async {
    await GraphicsSafety.beforeThumb();
    return GraphicsSafety.gpuWork(work);
  }

  /// [root], a body of [spec], framed as [f] on nothing.
  Future<ui.Image> drawn(
    Node root,
    FacetSpec spec,
    Framing f,
    FacetLook look,
  ) async {
    final scene = Scene(sky: 0x00000000, fogNear: 50, fogFar: 90)
      ..root.add(root);
    final img = await _renderer.renderImage(
      scene,
      frameCamera(spec, f),
      look.render.copyWith(
        fog: false,
        lowRes: GraphicsSafety.thumbLowRes(look, 120),
      ),
      width: size,
      height: size,
    );
    _renderer.clearCache();
    return img;
  }
}

/// Makes one picture for a [ThumbCache].
typedef PictureMaker = Future<ui.Image> Function(ThumbCache cache);

class _Job {
  _Job(this.draw);
  final PictureMaker draw;
  final done = Completer<ui.Image>();
  bool started = false;
}

/// The services the creator's widgets share.
class Studio extends InheritedWidget {
  const Studio({
    super.key,
    required this.factory,
    required this.thumbs,
    required super.child,
  });
  final ModelFactory factory;
  final ThumbCache thumbs;

  static Studio of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<Studio>()!;

  /// What builds weapons (the character's, the Weapon Creator's): one
  /// per model factory, on this thread when it is.
  WeaponFactory get weapons =>
      _weapons[factory] ??= WeaponFactory(inline: factory.inline);
  static final _weapons = Expando<WeaponFactory>('weapons');

  @override
  bool updateShouldNotify(Studio old) =>
      old.factory != factory || old.thumbs != thumbs;
}

/// A picture of [design] framed as [framing]; the last picture stays up
/// while a new one is made.
class CharThumb extends StatelessWidget {
  const CharThumb({
    super.key,
    required this.design,
    required this.framing,
    required this.look,
  });
  final CharacterDesign design;
  final Framing framing;
  final FacetLook look;

  @override
  Widget build(BuildContext context) => KeptPicture(
    ThumbCache.keyOf(design, framing, look),
    (cache) => cache.character(design, framing, look),
  );
}

/// The picture the shared [ThumbCache] keeps as [name], made by [draw]
/// when it is first asked for.
class KeptPicture extends StatefulWidget {
  const KeptPicture(this.name, this.draw, {super.key});
  final String name;
  final PictureMaker draw;

  @override
  State<KeptPicture> createState() => _ThumbState();
}

class _ThumbState extends State<KeptPicture> {
  ui.Image? _image;
  String? _key;
  ThumbCache? _cache;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _ask();
  }

  @override
  void didUpdateWidget(KeptPicture old) {
    super.didUpdateWidget(old);
    _ask();
  }

  void _ask() {
    final cache = _cache = Studio.of(context).thumbs;
    final key = widget.name;
    if (key == _key) return;
    if (_key != null) cache.cancel(_key!);
    _key = key;
    final have = cache.peek(key);
    if (have != null) {
      _image = have;
      return;
    }
    cache.request(key, widget.draw)?.then((img) {
      if (mounted && _key == key) setState(() => _image = img);
    }, onError: (Object _) {});
  }

  @override
  void dispose() {
    if (_key != null) _cache?.cancel(_key!);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final img = _image;
    if (img == null) {
      return Center(
        child: Icon(
          Icons.person_outline,
          size: 26,
          color: Colors.white.withValues(alpha: 0.12),
        ),
      );
    }
    return RawImage(image: img, fit: BoxFit.contain);
  }
}
