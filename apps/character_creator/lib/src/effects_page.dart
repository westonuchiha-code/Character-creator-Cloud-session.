// The Effects screen: browse, watch and export the effects library of
// packages/vfx_kit (effects, smoke, vape spells, status loops, magic,
// field effects, emotes, shooting, wasteland) and its paint and mud splatters.
// Opens from the Start menu. A controller: LB/RB flip the groups, the
// d-pad picks (up/down) and tints or sizes (left/right), Select flips 2D / Voxel
// (effects with a voxel version), A exports this one, X the group, Y all,
// B closes. Exports go to Documents/Character Creator/Effects as
// `<name>.png` + `<name>.vfx.json`, or in Voxel `<name>.voxel.glb` +
// `<name>.vox` + `<name>.voxel.json` (EXPORTS.md, "Effects"). Exporting
// all also writes the energy attacks' pieces into `Effects/energy`
// (EXPORTS.md, "Energy attacks"). The Paint group's textures go to
// `Effects/paint_splatter`, the whole set at once, and its tyre tracks (in
// paint and mud) to `Effects/tyre_tracks`.
import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:app_shell/app_shell.dart';
import 'package:engine3d/engine3d.dart' show releaseImage;
import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pad_input/pad_input.dart';
import 'package:path/path.dart' as p;
import 'package:skid_kit/skid_kit.dart' show TreadPattern, treadPatterns;
import 'package:vfx_kit/vfx_kit.dart' hide BlendMode, Key;

import 'blood_files.dart';
import 'backdrops/backdrop.dart';
import 'effects_voxel.dart';
import 'exports.dart';
import 'pad_core.dart';
import 'saves.dart' show PickFrame;
import 'theme.dart';
import 'tyre_tracks.dart';
import 'widgets.dart' show compactUi;

/// Shows the Effects screen ([pad]: the controller's kind, null for a
/// mouse or fingers).
Future<void> openEffects(BuildContext context, {PadKind? pad}) =>
    showDialog<void>(
      context: context,
      builder: (context) => Theme(
        data: Cc.theme(),
        child: EffectsPage(pad: pad),
      ),
    );

/// The groups, in tab order.
final effectGroups = [
  'Effects',
  'Smoke',
  'Vape spells',
  'Status',
  'Magic',
  'Field',
  'Blood',
  'Paint',
  'Mud',
  'Emotes',
  'Shooting',
  'Wasteland',
  ...moreEffectGroups.keys,
];

/// One thing in the list: an effect of the library, a paint or mud splatter or
/// an emote.
class FxItem {
  const FxItem(this.name, this.group, {this.fx, this.splat, this.tread});
  final String name;
  final String group;

  /// Null for an emote or a paint splatter.
  final VfxEffect? fx;

  /// The paint or mud splatter it is, if it is one.
  final PaintSplat? splat;

  /// The tread whose tracks in paint and mud it is, if it is one.
  final TreadPattern? tread;

  /// Whether it is a hit that comes in sizes (vfx_kit's [HitSize]).
  bool get sized => hitMetres.containsKey(name);

  bool get tintable =>
      splat != null ||
      tread != null ||
      group == 'Smoke' ||
      magicTintable.contains(name) ||
      shootingTintable.contains(name) ||
      wastelandTintable.contains(name) ||
      moreTintable.contains(name) ||
      tyreSmokeNames.contains(name) ||
      fieldTintable.contains(name);

  /// The tints it can be given (null: as authored or as made).
  Map<String, int?> get tints => splat != null
      ? {for (final c in _tonesFor(splat!)) c.name: 0xFF000000 | c.body}
      : tread != null
      ? {for (final c in trackColours) c.name: 0xFF000000 | c.tones.body}
      : tyreSmokeNames.contains(name)
      ? tyreSmokeChoices
      : group == 'Smoke'
      ? effectTints
      : group == 'Shooting' ||
            group == 'Wasteland' ||
            moreTintable.contains(name)
      ? shootingTintChoices
      : magicTintChoices;
}

/// The colours [s] comes in.
List<PaintTones> _tonesFor(PaintSplat s) => s.mud ? mudColours : paintColours;

/// Every library effect, paint and mud splatter and emote, grouped.
List<FxItem> effectItems() {
  final smoke = {
    for (final f in [...smokeEffects, ...summonEffects]) f.name,
  };
  final spells = {for (final f in spellEffects) f.name};
  final status = {for (final f in statusEffects) f.name};
  final magic = {for (final f in magicEffects) f.name};
  final field = {for (final f in fieldVoxelEffects) f.name};
  final shooting = {for (final f in shootingEffects) f.name};
  final wasteland = {for (final f in wastelandEffects) f.name};
  return [
    for (final f in vfxLibrary)
      FxItem(
        f.name,
        moreGroupOf(f.name) ??
            (bloodEffectBase(f.name) != null
                ? 'Blood'
                : shooting.contains(f.name)
                ? 'Shooting'
                : wasteland.contains(f.name)
                ? 'Wasteland'
                : field.contains(f.name)
                ? 'Field'
                : smoke.contains(f.name)
                ? 'Smoke'
                : magic.contains(f.name)
                ? 'Magic'
                : spells.contains(f.name) || f.name.startsWith('vape_')
                ? 'Vape spells'
                : status.contains(f.name) ||
                      (f.name.endsWith('_hit') && f.name != 'blunt_hit')
                ? 'Status'
                : 'Effects'),
        fx: f,
      ),
    for (final s in paintLibrary) FxItem(s.id, 'Paint', splat: s),
    for (final t in treadPatterns)
      FxItem('tyre_track_${t.id}', 'Paint', tread: t),
    for (final s in mudLibrary) FxItem(s.id, 'Mud', splat: s),
    for (final n in emoteGlyphs.keys) FxItem('emote_$n', 'Emotes'),
  ];
}

/// The folder, in Effects, the blood spatter textures are written to.
const spatterFolder = 'blood_spatter';

/// Every blood spatter file by name (vfx_kit's [spatterFiles]), for the
/// background.
Map<String, Uint8List> spatterFilesJob(Object? _) => {
  for (final e in spatterFiles(encodePng, text: utf8.encode).entries)
    e.key: Uint8List.fromList(e.value),
};

/// The folder, in Effects, the paint splatter textures are written to.
const paintFolder = 'paint_splatter';

/// The folder, in Effects, the mud splatter textures are written to.
const mudFolder = 'mud_splatter';

/// The folder, in Effects, the tyre tracks in paint and mud are written
/// to.
const tyreTracksFolder = 'tyre_tracks';

/// Every paint splatter file by name (vfx_kit's [paintFiles]), for the
/// background.
Map<String, Uint8List> paintFilesJob(Object? _) => {
  for (final e in paintFiles(encodePng, text: utf8.encode).entries)
    e.key: Uint8List.fromList(e.value),
};

/// Every mud splatter file by name (vfx_kit's [mudFiles]), for the
/// background.
Map<String, Uint8List> mudFilesJob(Object? _) => {
  for (final e in mudFiles(encodePng, text: utf8.encode).entries)
    e.key: Uint8List.fromList(e.value),
};

/// [s] in [c] on a square picture [side] across, as big as it goes.
FxImage _paintPicture(PaintSplat s, PaintTones c, int side) {
  final pic = renderPaint(s, c), out = FxImage(side, side);
  final k = side ~/ math.max(s.width, s.height);
  final ox = (side - s.width * k) ~/ 2, oy = (side - s.height * k) ~/ 2;
  for (var y = 0; y < s.height * k; y++) {
    for (var x = 0; x < s.width * k; x++) {
      final from = ((y ~/ k) * s.width + x ~/ k) * 4;
      final to = ((oy + y) * side + ox + x) * 4;
      out.rgba.setRange(to, to + 4, pic.rgba, from);
    }
  }
  return out;
}

/// The folder, in Effects, the energy attacks' pieces are written to.
const energyFolder = 'energy';

/// Every energy file by name (vfx_kit's [energyFiles]), for the
/// background.
Map<String, Uint8List> energyFilesJob(Object? _) => energyFiles();

/// The tints a tintable effect can be given (null: as authored).
final effectTints = <String, int?>{'white': null, ...smokeTints};

/// The tints a tintable magic effect can be given (null: as made).
final magicTintChoices = <String, int?>{'as made': null, ...magicTints};

/// The colours the tyre smoke can be given (null: white).
final tyreSmokeChoices = <String, int?>{'white': null, ...tyreSmokeTints};

/// The tints a tintable shooting effect can be given (null: as made).
final shootingTintChoices = <String, int?>{'as made': null, ...shootingTints};

class _Sheet {
  _Sheet(
    this.image,
    this.frames,
    this.fps,
    this.loop,
    this.size, {
    this.stays = false,
    this.ending = 0,
    this.share = 1,
  }) : pictures = null;

  /// The voxel version: one picture a frame.
  _Sheet.voxel(
    List<ui.Image> this.pictures,
    this.fps,
    this.loop, {
    this.ending = 0,
    this.share = 1,
  }) : image = null,
       frames = pictures.length,
       stays = false,
       size = voxelPreviewSize;

  final ui.Image? image;
  final List<ui.Image>? pictures;
  final int frames, size;
  final double fps;
  final bool loop;

  /// Whether its last picture stays up once it has played (an emote's
  /// bubble, a single picture); any other effect is gone, as in a game.
  final bool stays;
  double get duration => frames / fps;

  /// Frames at the end in which it only finishes: what follows it starts
  /// when they do, over them.
  final int ending;
  double get next => (frames - ending) / fps;

  /// How much of the stage's side it takes: a hit in one of its sizes
  /// beside the large one; any other effect all of it.
  final double share;

  void dispose() {
    // (Late: the last frame drawn may still be with the driver.)
    releaseImage(image);
    pictures?.forEach(releaseImage);
  }
}

/// Writes an effect's files into a folder (the background job).
void _exportEffectJob((VfxEffect, String) job) => exportEffect(job.$1, job.$2);

class EffectsPage extends StatefulWidget {
  const EffectsPage({super.key, this.pad});
  final PadKind? pad;

  @override
  State<EffectsPage> createState() => EffectsPageState();
}

class EffectsPageState extends State<EffectsPage>
    with SingleTickerProviderStateMixin {
  final items = effectItems();
  int group = 0, at = 0, tintAt = 0;

  /// The size a hit is shown and exported in (null: as made).
  HitSize? hitSize;

  /// Showing (and exporting) the voxel versions, where there are some.
  bool voxel = false;

  /// Showing the clean looks ([cleanLooks]), where there are some. (Only
  /// what is shown: an effect is always exported in every look.)
  bool clean = false;
  String message = '';
  bool busy = false;

  /// How many effects the last export added to the Asset Locker.
  int lockerSaved = 0;

  final _sheets = <String, _Sheet>{};
  final _loading = <String>{};
  final _time = ValueNotifier<double>(0);
  late final Ticker _ticker;
  final _scroll = ScrollController();
  double? _frozen;

  /// Holds the clock at [t] seconds (a picture of one moment, tests).
  @visibleForTesting
  void freezeAt(double t) => _time.value = _frozen = t;

  List<FxItem> get shown => [
    for (final i in items)
      if (i.group == effectGroups[group]) i,
  ];

  FxItem get selected => shown[at];

  /// Whether [i] has a voxel version.
  static bool hasVoxels(FxItem i) => voxelEffectNames.contains(i.name);

  /// Whether [i] is shown and exported in voxels now.
  bool inVoxels(FxItem i) => voxel && hasVoxels(i);

  /// Flips between the flat effects and their voxel versions.
  void setVoxel(bool on) {
    setState(() => voxel = on);
    _want();
  }

  /// Whether [i] has a clean look, and whether it is shown in it now.
  static bool hasClean(FxItem i) => cleanLooks.containsKey(i.name);
  bool inClean(FxItem i) => clean && hasClean(i) && !inVoxels(i);

  /// Flips between the effects' own looks and their clean ones.
  void setClean(bool on) {
    setState(() => clean = on);
    _want();
  }

  /// Picks the effect called [name] (tests).
  @visibleForTesting
  void pick(String name) {
    final i = items.firstWhere((i) => i.name == name);
    final g = effectGroups.indexOf(i.group);
    _select(g, items.where((e) => e.group == i.group).toList().indexOf(i));
  }

  /// Whether the picture of the one picked is made (tests).
  @visibleForTesting
  bool get loaded => _sheets.containsKey(_key(selected));

  int? get tint => selected.tintable
      ? selected.tints.values.elementAt(tintAt % selected.tints.length)
      : null;

  /// The effect as it will play and export (in its size, tinted).
  VfxEffect? _tinted(FxItem i, int? tint, HitSize? size) {
    final own = i.fx;
    final fx = own != null && size != null && i.sized
        ? sizedHit(own, size)
        : own;
    if (fx == null || !i.tintable || tint == null) return fx;
    final name = [
      for (final e in i.tints.entries)
        if (e.value == tint) e.key,
    ].firstOrNull;
    return name == null ? fx : fx.withTint(tint, suffix: name);
  }

  /// The cast and impact of a spell, shown together (the one picked
  /// first, the other after it).
  List<FxItem> get _panels {
    final s = selected;
    final n = s.name.endsWith('_cast')
        ? s.name.substring(0, s.name.length - 5)
        : s.name;
    final cast = items.where((i) => i.name == '${n}_cast');
    final hit = items.where((i) => i.name == n);
    return cast.isNotEmpty && hit.isNotEmpty ? [cast.first, hit.first] : [s];
  }

  @override
  void initState() {
    super.initState();
    _ticker = createTicker((d) {
      if (_frozen == null) _time.value = d.inMicroseconds / 1e6;
    })..start();
    _want();
  }

  @override
  void dispose() {
    _ticker.dispose();
    _time.dispose();
    _scroll.dispose();
    for (final s in _sheets.values) {
      s.dispose();
    }
    super.dispose();
  }

  String _key(FxItem i) =>
      '${i.name}/${i.tintable ? tint : null}/${i.sized ? hitSize?.name : null}${inVoxels(i)
          ? '/voxel'
          : inClean(i)
          ? '/clean'
          : ''}';

  /// Starts making the pictures of what is on show.
  void _want() {
    for (final i in _panels) {
      final key = _key(i);
      if (_sheets.containsKey(key) || !_loading.add(key)) continue;
      final fx = _tinted(i, i.tintable ? tint : null, hitSize);
      if (fx != null && inVoxels(i)) {
        voxelPreviewFrames(fx).then(
          (pics) {
            _loading.remove(key);
            if (!mounted) {
              for (final p in pics) {
                p.dispose();
              }
              return;
            }
            setState(
              () => _sheets[key] = _Sheet.voxel(
                pics,
                fx.fps,
                fx.loop,
                ending: fx.ending,
                share: i.sized
                    ? fx.frameMetres /
                          sizedHit(i.fx!, HitSize.large).frameMetres
                    : 1,
              ),
            );
          },
          onError: (Object e) {
            _loading.remove(key);
            if (mounted) setState(() => message = 'Voxel preview failed: $e');
          },
        );
        continue;
      }
      if (fx != null && inClean(i)) {
        final look = cleanLookOf(fx)!;
        runInBackground(renderSheet, look).then(
          (sheet) => _keep(
            key,
            sheet,
            look.frames,
            look.fps,
            look.loop,
            exportFrameSize(look),
            ending: look.ending,
          ),
          onError: (Object e) {
            _loading.remove(key);
            if (mounted) setState(() => message = 'Preview failed: $e');
          },
        );
        continue;
      }
      final FxImage sheet;
      final int frames, size;
      final double fps;
      final bool loop;
      if (fx != null) {
        sheet = renderSheet(fx);
        (frames, size, fps, loop) = (
          fx.frames,
          exportFrameSize(fx),
          fx.fps,
          fx.loop,
        );
      } else if (i.splat case final splat?) {
        sheet = _paintPicture(
          splat,
          _tonesFor(splat)[tintAt % _tonesFor(splat).length],
          256,
        );
        (frames, size, fps, loop) = (1, 256, 1.0, true);
      } else if (i.tread case final tread?) {
        sheet = trackPreview(tread, trackColours[tintAt % trackColours.length]);
        (frames, size, fps, loop) = (1, 256, 1.0, true);
      } else {
        final s = emoteSprite(i.name.substring(6));
        sheet = emoteSheet(s);
        (frames, size, fps, loop) = (s.frames.length, emoteSize, 8.0, false);
      }
      _keep(
        key,
        sheet,
        frames,
        fps,
        loop,
        size,
        stays: fx == null || frames == 1,
        ending: fx?.ending ?? 0,
        share: i.sized && fx != null
            ? fx.frameMetres / sizedHit(i.fx!, HitSize.large).frameMetres
            : 1,
      );
    }
  }

  /// Makes the picture of [sheet] and shows it as [key].
  void _keep(
    String key,
    FxImage sheet,
    int frames,
    double fps,
    bool loop,
    int size, {
    bool stays = false,
    int ending = 0,
    double share = 1,
  }) => ui.decodeImageFromPixels(
    sheet.rgba,
    sheet.width,
    sheet.height,
    ui.PixelFormat.rgba8888,
    (img) {
      _loading.remove(key);
      if (!mounted) return img.dispose();
      setState(
        () => _sheets[key] = _Sheet(
          img,
          frames,
          fps,
          loop,
          size,
          stays: stays,
          ending: ending,
          share: share,
        ),
      );
    },
  );

  void _select(int g, int i) {
    setState(() {
      group =
          (g % effectGroups.length + effectGroups.length) % effectGroups.length;
      at = i.clamp(0, shown.length - 1);
      if (!selected.tintable) tintAt = 0;
    });
    _want();
    _reveal();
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

  double get _rowHeight => compactUi(context) ? 34 : 44;

  void setTint(int step) {
    if (!selected.tintable) return;
    final n = selected.tints.length;
    setState(() => tintAt = ((tintAt + step) % n + n) % n);
    _want();
  }

  /// Shows and exports the hits in [size] (null: as made).
  void setHitSize(HitSize? size) {
    setState(() => hitSize = size);
    _want();
  }

  void _stepSize(int step) {
    const all = [null, ...HitSize.values];
    setHitSize(all[(all.indexOf(hitSize) + step) % all.length]);
  }

  bool _onPad(PadButton b) {
    switch (b) {
      case PadButton.l1:
        _select(group - 1, 0);
      case PadButton.r1:
        _select(group + 1, 0);
      case PadButton.up:
        _select(group, math.max(0, at - 1));
      case PadButton.down:
        _select(group, at + 1);
      case PadButton.left:
        selected.sized ? _stepSize(-1) : setTint(-1);
      case PadButton.right:
        selected.sized ? _stepSize(1) : setTint(1);
      case PadButton.select:
        hasClean(selected) && !hasVoxels(selected)
            ? setClean(!clean)
            : setVoxel(!voxel);
      case PadButton.south:
        unawaited(exportSelected());
      case PadButton.west:
        unawaited(exportGroup());
      case PadButton.north:
        unawaited(exportAll());
      default:
        return false;
    }
    return true;
  }

  // ------------------------------------------------------------ export

  /// Where the files go: Documents/Character Creator/Effects.
  static Future<Directory> folder() async =>
      Directory(p.join((await Exports.folder()).path, 'Effects'));

  /// Writes [list] (tinted by [tint] and in [hitSize] where they can
  /// be) into [folder];
  /// how many effects were written.
  Future<int> exportList(List<FxItem> list, {Directory? into}) async {
    // (As picked now: the screen can be used, or left, meanwhile.)
    final locker = into == null ? Shell.of(context).locker : null;
    final tint = this.tint, voxel = this.voxel, size = hitSize;
    final dir = into ?? await folder();
    await dir.create(recursive: true);
    final kept = locker != null && locker.ready
        ? {
            for (final a in await locker.list(type: AssetType.sprite))
              if (a.tags.contains('effect')) a.name,
          }
        : null;
    final keptVoxels = locker != null && locker.ready && voxel
        ? {
            for (final a in await locker.list(type: AssetType.model))
              if (a.tags.contains('voxel')) a.name,
          }
        : null;
    var n = 0;
    // (The flipbooks written for the rigs so far.)
    final parts = <String>{};
    for (final i in list) {
      // (Paint and mud splatters and tyre tracks go all together:
      // [exportPaintTextures], [exportMudTextures], [exportTyreTracks].)
      if (i.splat != null || i.tread != null) continue;
      final fx = _tinted(i, i.tintable ? tint : null, size);
      if (fx != null && voxel && hasVoxels(i)) {
        // The voxel version: built in the background, then written.
        final (frames, meshes) = await runInBackground(bakeVoxels, fx);
        exportVoxelEffect(fx, dir.path, frames: frames, meshes: meshes);
        if (keptVoxels != null && keptVoxels.add(fx.name)) {
          await locker!.save(
            type: AssetType.model,
            name: fx.name,
            bytes: File(p.join(dir.path, '${fx.name}.voxel.glb'))
                .readAsBytesSync(),
            extension: 'glb',
            tags: [
              'effect',
              'voxel',
              i.group.toLowerCase(),
              'character creator',
            ],
            extra: {'voxel': voxelSidecar(fx, frames, meshes)},
          );
          lockerSaved++;
        }
        n++;
        if (list.length > 1 && mounted) {
          setState(() => message = 'Exporting $n of ${list.length}');
        }
        continue;
      }
      // (The files written: the effect, and its clean look beside it.)
      final ids = <String>[];
      if (fx != null) {
        exportEffect(fx, dir.path);
        ids.add(fx.name);
        if (cleanLookOf(fx) case final look?) {
          await runInBackground(_exportEffectJob, (look, dir.path));
          ids.add(look.name);
        }
        // A fire also writes its rigs (`<rig>.firerig.json`: the fire laid
        // out on a bonnet, a line, a point or a leak) and the parts' flipbooks
        // they are laid out from (EXPORTS.md, Effects: Fire).
        for (final rig in fireRigsOf(fx.name)) {
          exportFireRig(rig, dir.path);
          for (final c in rig.cards) {
            if (parts.add(c.effect)) {
              exportEffect(
                vfxLibrary.firstWhere((e) => e.name == c.effect),
                dir.path,
              );
            }
          }
        }
        // A racing effect also writes the racing rigs that use it
        // (`<rig>.racingrig.json`: laid out on a car's racing seats) and
        // the other flipbooks those rigs draw (EXPORTS.md, Effects:
        // Racing rigs).
        parts.add(fx.name);
        for (final rig in racingRigsOf(fx.name)) {
          exportRacingRig(rig, dir.path);
          for (final e in racingRigEffects(rig)) {
            if (parts.add(e)) {
              exportEffect(vfxLibrary.firstWhere((x) => x.name == e), dir.path);
            }
          }
        }
      } else {
        _exportEmote(i.name.substring(6), dir.path);
        ids.add(i.name);
      }
      // Also into the Asset Locker (once per name): the sheet as a
      // sprite, its flipbook description in `extra`.
      for (final id in ids) {
        if (kept == null || !kept.add(id)) continue;
        final png = File(p.join(dir.path, '$id.png')).readAsBytesSync();
        final side = jsonDecode(
          File(p.join(dir.path, '$id.vfx.json')).readAsStringSync(),
        ) as Map<String, Object?>;
        await locker!.save(
          type: AssetType.sprite,
          name: id,
          bytes: png,
          extension: 'png',
          tags: ['effect', 'vfx', i.group.toLowerCase(), 'character creator'],
          extra: {
            'vfx': side,
            // (Where it glows by itself: its `glowImage`.)
            if (side['glowImage'] case final String glow)
              'glowPng': base64Encode(
                File(p.join(dir.path, glow)).readAsBytesSync(),
              ),
          },
        );
        lockerSaved++;
      }
      n++;
      if (list.length > 1) {
        if (mounted) setState(() => message = 'Exporting $n of ${list.length}');
        // (A frame between each, so the screen keeps up.)
        await Future<void>.delayed(Duration.zero);
      }
    }
    return n;
  }

  /// Writes the energy attacks' pieces (each `<name>.glb` +
  /// `<name>.energy.json`, the texture page, the colourways and
  /// `energy_attacks.json`: what a character's energy clips are played
  /// with) into `energy` in [into] (default: [folder]); how many pieces.
  Future<int> exportEnergyPieces({Directory? into}) async {
    final dir = Directory(p.join((into ?? await folder()).path, energyFolder));
    await dir.create(recursive: true);
    final files = await runInBackground(energyFilesJob, null);
    for (final e in files.entries) {
      File(p.join(dir.path, e.key)).writeAsBytesSync(e.value);
    }
    return files.keys.where((n) => n.endsWith('.glb')).length;
  }

  /// Writes the blood spatter textures (every spatter's pictures in
  /// every colour, wet and dried, the ones to tint, and
  /// `blood_spatter.json`: what the Blood effects name as what they
  /// leave) into `blood_spatter` in [into] (default: [folder]); how many
  /// spatters.
  Future<int> exportSpatterTextures({Directory? into}) async {
    final dir = Directory(p.join((into ?? await folder()).path, spatterFolder));
    await dir.create(recursive: true);
    final files = await runInBackground(spatterFilesJob, null);
    for (final e in files.entries) {
      File(p.join(dir.path, e.key)).writeAsBytesSync(e.value);
    }
    return spatterLibrary.length;
  }

  /// Writes the blood for characters into `body_blood` and the prints of
  /// every shoe on every body into `footprints` in [into] (default:
  /// [folder]); how many bloods and soles.
  Future<int> exportBodyBlood({Directory? into}) async {
    final root = (into ?? await folder()).path;
    var n = 0;
    for (final (name, job) in [
      (bodyBloodFolder, bodyBloodFilesJob),
      (footprintsFolder, footprintFilesJob),
    ]) {
      final dir = Directory(p.join(root, name));
      await dir.create(recursive: true);
      final files = await runInBackground(job, null);
      for (final e in files.entries) {
        File(p.join(dir.path, e.key)).writeAsBytesSync(e.value);
      }
      n += files.keys.where((f) => f.endsWith('_tint.png')).length;
    }
    return n;
  }

  /// Writes the paint splatter textures (every splatter's pictures in
  /// every colour, wet and dried, the ones to tint, and
  /// `paint_splatter.json`) into `paint_splatter` in [into] (default:
  /// [folder]); how many splatters.
  Future<int> exportPaintTextures({Directory? into}) async {
    final dir = Directory(p.join((into ?? await folder()).path, paintFolder));
    await dir.create(recursive: true);
    final files = await runInBackground(paintFilesJob, null);
    for (final e in files.entries) {
      File(p.join(dir.path, e.key)).writeAsBytesSync(e.value);
    }
    return paintLibrary.length;
  }

  /// Writes the mud splatter textures, as [exportPaintTextures] does the
  /// paint's, into `mud_splatter`; how many splatters.
  Future<int> exportMudTextures({Directory? into}) async {
    final dir = Directory(p.join((into ?? await folder()).path, mudFolder));
    await dir.create(recursive: true);
    final files = await runInBackground(mudFilesJob, null);
    for (final e in files.entries) {
      File(p.join(dir.path, e.key)).writeAsBytesSync(e.value);
    }
    return mudLibrary.length;
  }

  /// Writes the tyre tracks (every tread's every mark in mud and in each
  /// paint, wet and dried, the ones to tint, and `tyre_tracks.json`) into
  /// `tyre_tracks` in [into] (default: [folder]); how many treads.
  Future<int> exportTyreTracks({Directory? into}) async {
    final dir = Directory(
      p.join((into ?? await folder()).path, tyreTracksFolder),
    );
    await dir.create(recursive: true);
    final files = await runInBackground(tyreTrackFilesJob, null);
    for (final e in files.entries) {
      File(p.join(dir.path, e.key)).writeAsBytesSync(e.value);
    }
    return treadPatterns.length;
  }

  void _exportEmote(String name, String dir) {
    for (final e in emoteFiles(name).entries) {
      File(p.join(dir, e.key)).writeAsBytesSync(e.value);
    }
  }

  Future<void> _export(
    List<FxItem> list,
    String what, {
    bool energy = false,
  }) async {
    if (busy) return;
    setState(() {
      busy = true;
      message = 'Exporting...';
    });
    String msg;
    lockerSaved = 0;
    try {
      var n = await exportList(list);
      if (energy) n += await exportEnergyPieces();
      // (With any Blood effect: the spatter textures they leave.)
      if (list.any((i) => i.group == 'Blood')) {
        n += await exportSpatterTextures();
        n += await exportBodyBlood();
      }
      if (list.any((i) => i.splat?.mud == false)) {
        n += await exportPaintTextures();
      }
      if (list.any((i) => i.splat?.mud == true)) n += await exportMudTextures();
      if (list.any((i) => i.tread != null)) n += await exportTyreTracks();
      msg =
          'Saved $what ($n) in Documents/${Exports.folderName}/Effects'
          '${lockerSaved > 0 ? ' and the Asset Locker' : ''}';
    } catch (e) {
      msg = 'Could not export: $e';
    }
    if (!mounted) return;
    setState(() {
      busy = false;
      message = msg;
    });
  }

  Future<void> exportSelected() => _export(
    [selected],
    selected.splat != null
        ? 'the ${selected.splat!.mud ? 'mud' : 'paint'} splatters'
        : selected.tread != null
        ? 'the tyre tracks'
        : selected.name,
  );
  Future<void> exportGroup() => _export(shown, effectGroups[group]);

  /// Everything: every effect and emote, and the energy attacks' pieces.
  Future<void> exportAll() => _export(items, 'everything', energy: true);

  // ------------------------------------------------------------- build

  @override
  Widget build(BuildContext context) {
    final big = !compactUi(context);
    final pad = widget.pad;
    final list = shown;
    final row = _rowHeight;
    return PadScope(
      autofocus: false,
      onButton: _onPad,
      child: PickFrame(
        title: 'EFFECTS',
        pad: pad,
        tabs: effectGroups,
        tab: group,
        onTab: (g) => _select(g, 0),
        prompts: [
          if (hasVoxels(selected))
            (PadButton.select, voxel ? '2D' : 'Voxel')
          else if (hasClean(selected))
            (PadButton.select, clean ? 'Original' : 'Clean'),
          (PadButton.south, 'Export'),
          (PadButton.west, 'Group'),
          (PadButton.north, 'All'),
          (PadButton.east, 'Close'),
        ],
        child: Row(
          children: [
            SizedBox(
              width: big ? 300 : 190,
              child: ListView.builder(
                key: const Key('fxList'),
                controller: _scroll,
                itemExtent: row,
                itemCount: list.length,
                itemBuilder: (context, i) => _FxRow(
                  key: ValueKey('fx ${list[i].name}'),
                  item: list[i],
                  on: i == at,
                  big: big,
                  onTap: () => _select(group, i),
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(child: _preview(big, pad == null)),
          ],
        ),
      ),
    );
  }

  Widget _preview(bool big, bool buttons) {
    final s = selected;
    final panels = _panels;
    final tinted = s.tintable;
    final fx = s.fx;
    final across = !s.sized ? null : hitSize?.metres ?? hitMetres[s.name]!;
    final cubes = inVoxels(s);
    final splat = s.splat;
    final info = splat != null
        ? '${splat.number}. ${splat.label}, about ${splat.metres[0]} m wide '
              '(exports with the whole ${splat.mud ? 'mud' : 'paint'} set)'
        : s.tread != null
        ? '${s.tread!.label} tyre out of a puddle: rolling, braking, '
              'sliding, a burnout, a flat (exports with every tread)'
        : fx == null
        ? 'Emote bubble, 5 frames, holds the last'
        : '${fx.frames} frames at ${fx.fps.round()} fps, '
              '${fx.loop ? 'loops' : 'plays once'}, '
              '${cubes ? 'voxels (self-lit cubes)' : fx.blend.name}'
              '${across == null ? '' : ', about $across m across'}'
              '${panels.length > 1 ? '. Cast, then impact.' : ''}';
    final backdrop = savedBackdrop(Shell.of(context).settings);
    return LayoutBuilder(
      builder: (context, box) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: ClipRect(
              child: CustomPaint(
                key: const Key('fxStage'),
                painter: _StagePainter(
                  backdrop: backdrop,
                  time: _time,
                  sheets: [for (final i in panels) _sheets[_key(i)]],
                  repaint: Listenable.merge([
                    _time,
                    BackdropCache.instance.changed,
                  ]),
                ),
              ),
            ),
          ),
          // (What is said and picked takes the room it needs, up to nearly
          // all of a small screen: past that it scrolls.)
          ConstrainedBox(
            constraints: BoxConstraints(maxHeight: box.maxHeight * 0.85),
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const SizedBox(height: 6),
                  Text(s.name, style: Cc.head(big ? 22 : 16, color: Cc.amber)),
                  Text(info, style: Cc.label(big ? 17 : 13, color: Cc.dim)),
                  if (hasVoxels(s))
                    Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Wrap(
                        spacing: 8,
                        children: [
                          ChoiceChip(
                            key: const Key('view2d'),
                            label: const Text('2D'),
                            selected: !voxel,
                            onSelected: (_) => setVoxel(false),
                          ),
                          ChoiceChip(
                            key: const Key('viewVoxel'),
                            label: const Text('Voxel'),
                            selected: voxel,
                            onSelected: (_) => setVoxel(true),
                          ),
                        ],
                      ),
                    ),
                  if (s.sized)
                    Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Wrap(
                        spacing: 8,
                        children: [
                          for (final z in [null, ...HitSize.values])
                            ChoiceChip(
                              key: ValueKey('hitSize ${z?.name ?? 'as made'}'),
                              label: Text(switch (z) {
                                null => 'As made',
                                HitSize.small => 'Small',
                                HitSize.medium => 'Medium',
                                HitSize.large => 'Large',
                              }),
                              selected: hitSize == z,
                              onSelected: (_) => setHitSize(z),
                            ),
                        ],
                      ),
                    ),
                  if (hasClean(s))
                    Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Wrap(
                        spacing: 8,
                        children: [
                          ChoiceChip(
                            key: const Key('lookOriginal'),
                            label: const Text('Original'),
                            selected: !clean,
                            onSelected: (_) => setClean(false),
                          ),
                          ChoiceChip(
                            key: const Key('lookClean'),
                            label: const Text('Clean'),
                            selected: clean,
                            onSelected: (_) => setClean(true),
                          ),
                        ],
                      ),
                    ),
                  if (tinted)
                    Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Wrap(
                        crossAxisAlignment: WrapCrossAlignment.center,
                        runSpacing: 4,
                        children: [
                          Text(
                            splat != null || s.tread != null
                                ? 'Colour'
                                : 'Tint',
                            style: Cc.label(big ? 17 : 13, color: Cc.dim),
                          ),
                          const SizedBox(width: 8),
                          for (final (i, e) in s.tints.entries.indexed)
                            GestureDetector(
                              key: ValueKey('tint ${e.key}'),
                              onTap: () {
                                setState(() => tintAt = i);
                                _want();
                              },
                              child: Container(
                                width: big ? 34 : 28,
                                height: big ? 34 : 28,
                                margin: const EdgeInsets.only(right: 6),
                                decoration: BoxDecoration(
                                  color: Color(
                                    e.value ?? fx?.tint ?? 0xFFFFFFFF,
                                  ),
                                  border: Border.all(
                                    color: i == tintAt ? Cc.amber : Cc.line,
                                    width: i == tintAt ? 3 : 1,
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  if (buttons)
                    Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Wrap(
                        spacing: 8,
                        children: [
                          FilledButton(
                            key: const Key('exportOne'),
                            onPressed: busy ? null : exportSelected,
                            child: const Text('Export this'),
                          ),
                          OutlinedButton(
                            key: const Key('exportGroup'),
                            onPressed: busy ? null : exportGroup,
                            child: Text('Export ${effectGroups[group]}'),
                          ),
                          OutlinedButton(
                            key: const Key('exportAll'),
                            onPressed: busy ? null : exportAll,
                            child: const Text('Export all'),
                          ),
                        ],
                      ),
                    ),
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(
                      message.isEmpty
                          ? 'Saves to Documents/${Exports.folderName}/Effects'
                                '${cubes ? ' as .voxel.glb + .vox' : ''}'
                          : message,
                      key: const Key('fxMessage'),
                      style: Cc.label(big ? 17 : 13, color: Cc.dim),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _FxRow extends StatelessWidget {
  const _FxRow({
    super.key,
    required this.item,
    required this.on,
    required this.big,
    required this.onTap,
  });
  final FxItem item;
  final bool on, big;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    child: Container(
      alignment: Alignment.centerLeft,
      padding: const EdgeInsets.symmetric(horizontal: 10),
      decoration: BoxDecoration(
        color: on ? Cc.line : null,
        border: Border(
          left: BorderSide(color: on ? Cc.amber : Colors.transparent, width: 4),
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              item.name.replaceAll('_', ' '),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Cc.label(big ? 20 : 15, color: on ? Cc.amber : Cc.text),
            ),
          ),
          if (item.fx?.loop ?? false)
            Icon(Icons.repeat, size: big ? 18 : 14, color: Cc.dim),
        ],
      ),
    ),
  );
}

/// The backdrop with the effect (or the cast and impact side by side)
/// playing on it, hard pixels.
class _StagePainter extends CustomPainter {
  _StagePainter({
    required this.backdrop,
    required this.time,
    required this.sheets,
    required Listenable repaint,
  }) : super(repaint: repaint);
  final Backdrop backdrop;
  final ValueNotifier<double> time;
  final List<_Sheet?> sheets;

  @override
  void paint(Canvas canvas, Size size) {
    paintBackdrop(canvas, size, backdrop, t: time.value);
    final n = sheets.length;
    final cell = math.min(size.height, size.width / n);
    // One-shots play in turn, then rest; loops just go.
    final done = sheets.whereType<_Sheet>().toList();
    var total = 0.0, at = 0.0;
    for (final s in done) {
      if (s.loop) continue;
      total = math.max(total, at + s.duration);
      at += s.next;
    }
    final u = total > 0 ? time.value % (total + 0.8) : time.value;
    var start = 0.0;
    for (final (i, s) in sheets.indexed) {
      if (s == null) continue;
      final int f;
      if (s.loop) {
        f = (time.value * s.fps).floor() % s.frames;
      } else {
        final k = ((u - start) * s.fps).floor();
        start += s.next;
        // (Not yet, or over.)
        if (k < 0 || (k >= s.frames && !(s.stays && i == n - 1))) continue;
        f = math.min(s.frames - 1, k);
      }
      final side = cell * math.min(1.0, s.share);
      final rect = Rect.fromCenter(
        center: Offset(
          (size.width - cell * n) / 2 + (i + 0.5) * cell,
          size.height / 2,
        ),
        width: side,
        height: side,
      );
      final pics = s.pictures;
      if (pics != null) {
        final pic = pics[f];
        canvas.drawImageRect(
          pic,
          Rect.fromLTWH(0, 0, pic.width + 0.0, pic.height + 0.0),
          rect,
          Paint()..filterQuality = FilterQuality.none,
        );
        continue;
      }
      canvas.drawImageRect(
        s.image!,
        Rect.fromLTWH(
          f * s.size.toDouble(),
          0,
          s.size.toDouble(),
          s.size.toDouble(),
        ),
        rect,
        Paint()..filterQuality = FilterQuality.none,
      );
    }
  }

  @override
  bool shouldRepaint(_StagePainter old) =>
      old.backdrop != backdrop || !listEquals(old.sheets, sheets);
}
