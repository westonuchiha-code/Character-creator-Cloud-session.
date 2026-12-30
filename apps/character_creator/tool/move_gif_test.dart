// GIFs of moves, one a move: from the side and from the front at once, on
// an anime or a realistic character, played from its exported .glb with
// the hands each clip asks for.
//
//   cd apps/character_creator && flutter test tool/move_gif_test.dart
//     --enable-impeller --enable-flutter-gpu --dart-define=OUT=/some/dir
//     --dart-define=GIFS=cartwheel:dramaCartwheel:woman,what:dramaWhat:kei
//
// Options (all --dart-define=...):
//   OUT=dir      where the GIFs go: <name>.gif
//   GIFS=...     name:move:who, commas between; who: juno, kei (anime),
//                man, woman, teeMan, teeWoman (realistic)
//   SET=swagger  a whole set of [sets] instead (swagger, drama, party)
//   SIZE=320     a picture's size (two side by side)
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:character_creator/src/moves/moves.dart';
import 'package:character_creator/src/realistic/realistic_jobs.dart';
import 'package:character_creator/src/glb_moves.dart' show glbMoveIds;
import 'package:character_creator/src/moves/stack_track.dart' show stackNodes;
import 'package:character_creator/src/render.dart';
import 'package:character_creator/src/stack_export.dart';
import 'package:character_kit/facet.dart';
import 'package:character_kit/realistic.dart';
import 'package:engine3d/engine3d.dart';
import 'package:engine3d/gpu.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pixel_kit/pixel_kit.dart' show Frame, Sprite, spriteToGif;

import 'hands_shown.dart';

const _out = String.fromEnvironment('OUT', defaultValue: 'build/move_gifs');
const _gifs = String.fromEnvironment('GIFS');
const _set = String.fromEnvironment('SET');
const _size = int.fromEnvironment('SIZE', defaultValue: 320);

/// Sets of moves made from one batch of ideas.
const sets = {
  'swagger':
      'collar_tug:swagCollar:teeMan,arms_crossed_rock:standCrossedRock:teeMan,'
      'high_steps:swagHighStep:man,fist_out:swagFistPoint:woman,'
      'pocket_walk:walkPocket:man,shades_off:swagShades:juno,'
      'tensing_up:swagTense:kei,arm_chop:swagArmChop:juno,'
      'deadpan_hop:swagHopOut:kei,fold_away:swagFoldAway:juno,'
      'arms_up:swagArmsUp:kei',
  'drama':
      'hide_face:dramaHideFace:juno,hips:dramaHips:woman,'
      'little_hand_dance:dramaHandPlay:kei,middle_finger:dramaFinger:woman,'
      'middle_finger_anime:dramaFinger:juno,cartwheel:dramaCartwheel:woman,'
      'cartwheel_anime:dramaCartwheel:juno,splits:dramaSplits:woman,'
      'hair_bounce:dramaHairBounce:juno,villain_laugh:dramaLaugh:man,'
      'scream_at_the_sky:dramaScream:kei',
  'party':
      'sofa_laugh:benchLaugh:man,biting_nails:dramaNails:juno,'
      'what:dramaWhat:woman,shouting_at_phone:dramaPhone:teeMan,'
      'stage_singing:partyStageSing:man,hair_flick:dramaHairFlick:juno,'
      'hair_toss:dramaHairToss:juno,come_here:dramaComeHere:woman,'
      'grand_entrance:dramaPresent:kei,party_stomp:partyStomp:kei,'
      'party_cheer:partyCheer:juno,sharp_arms:partySharp:teeMan,'
      'hands_by_head:partyHeadHands:kei,wide_dance:partyWide:woman,'
      'crawl_hair_whip:partyCrawl:juno',
};

final _realistic = <String, RealisticDesign>{
  'man': RealisticDesign.dressed(),
  'woman': RealisticDesign.dressed(sex: RealisticSex.female),
  'teeMan': const RealisticDesign(outfit: ROutfit.stripedTee, stubble: 0.7),
  'teeWoman': const RealisticDesign(
    sex: RealisticSex.female,
    outfit: ROutfit.stripedTee,
  ),
};
final _anime = {'juno': junoDesign, 'kei': keiDesign};

const _fps = 30, _fov = 24.0;

Node _box(double w, double h, double d, int colour, Vector3 at) => Node(
  mesh: boxMesh(w, h, d),
  material: Surface(color: colour),
)..position.setFrom(at);

/// The 255 most used colours of a picture (at 5 bits a channel), the rest
/// to the nearest of them.
Uint32List _fewer(Uint8List px) {
  final out = Uint32List(px.length ~/ 4), used = <int, int>{};
  for (var p = 0; p < out.length; p++) {
    final c =
        0xFF000000 |
        (px[p * 4] & 0xF8) << 16 |
        (px[p * 4 + 1] & 0xF8) << 8 |
        (px[p * 4 + 2] & 0xF8);
    out[p] = c;
    used[c] = (used[c] ?? 0) + 1;
  }
  final kept =
      (used.keys.toList()..sort((a, b) => used[b]!.compareTo(used[a]!)))
          .take(255)
          .toList();
  final near = {for (final c in kept) c: c};
  int far(int a, int b) {
    var d = 0;
    for (final s in const [16, 8, 0]) {
      final e = (a >> s & 255) - (b >> s & 255);
      d += e * e;
    }
    return d;
  }

  for (var p = 0; p < out.length; p++) {
    final c = out[p];
    out[p] = near[c] ??= kept.reduce((a, b) => far(b, c) < far(a, c) ? b : a);
  }
  return out;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('gifs', () async {
    final list = [
      for (final g in (_gifs.isEmpty ? sets[_set] ?? '' : _gifs).split(','))
        if (g.isNotEmpty) g.split(':'),
    ];
    expect(list, isNotEmpty, reason: 'GIFS=name:move:who or SET=...');
    expect(await GpuRenderer.prepare(), isTrue);
    Directory(_out).createSync(recursive: true);
    for (final who in {for (final g in list) g[2]}) {
      final mine = [
        for (final g in list)
          if (g[2] == who) g,
      ];
      final real = _realistic[who];
      final glb = real != null
          ? realisticGlbJob((
              real.toJson(),
              [for (final g in mine) g[1]],
              false,
              1024,
            ))
          // (the game's own moves, or every one where another is asked for)
          : (mine.every((g) => glbMoveIds().contains(g[1]))
                ? facetGlbJob
                : facetGlbAllMovesJob)((
              _anime[who]!.toJson(),
              FacetLook.ps1.index,
            ));
      // The monitor two of which a stack move carries, on its own nodes.
      final monitor = mine.any((g) => stackMoves.contains(g[1]))
          ? exportStackMonitorGlb((real?.spec ?? _anime[who]!.toSpec()).hipsY)
          : null;
      for (final [name, move, _] in mine) {
        final length = moveById(move)!.duration;
        final n = (length * _fps).round();
        double at(int i) => math.min(length * i / n, length - 1e-4);

        // (a figure for each way the hands are held in the clip)
        final figures = <String, GltfModel>{};
        final by = <GltfModel>[];
        for (var i = 0; i < n; i++) {
          final h = handsAt(glb, move, at(i));
          var figure = figures['$h'];
          if (figure == null) {
            figure = figures['$h'] = await loadGltfModel(
              withHands(glb, h),
              name: 'export',
            );
            if (stackMoves.contains(move)) {
              for (final node in stackNodes) {
                figure.node
                    .find(node)!
                    .add((await loadGltfModel(monitor!, name: node)).node);
              }
            }
          }
          by.add(figure);
        }
        // Where its joints go, for a camera that follows the hips softly.
        final joints = <List<Vector3>>[], hips = <Vector3>[];
        for (var i = 0; i < n; i++) {
          by[i].animations[move]!.apply(at(i));
          final ps = <Vector3>[];
          var hip = Vector3.zero();
          by[i].node.visit(Matrix4.identity(), (q, w) {
            if (q.mesh != null) return;
            final p = w.getTranslation();
            // (the file's own root stays where the move began)
            if (p.x == 0 && p.y == 0 && p.z == 0) return;
            if (q.name == 'hips') hip = p;
            ps.add(p);
            // (A carried monitor is all in the picture, wherever it falls.)
            if (stackNodes.contains(q.name)) {
              for (final d in const [-0.3, 0.3]) {
                ps
                  ..add(p + Vector3(d, 0.3, 0))
                  ..add(p + Vector3(0, 0.3, d));
              }
            }
          });
          joints.add(ps);
          hips.add(hip);
        }
        final eyes = [
          for (var i = 0; i < n; i++)
            () {
              final lo = math.max(0, i - 12), hi = math.min(n, i + 13);
              final s = hips.sublist(lo, hi).reduce((a, b) => a + b);
              return s / (hi - lo).toDouble();
            }(),
        ];
        final travels = eyes.last.distanceTo(eyes.first) > 0.7;
        final props = [
          Node(
            mesh: planeMesh(14, 14, split: 28),
            material: Surface(color: 0xFF5B6B62),
            layer: -2,
          ),
          for (var k = -8; k <= 14; k++)
            _box(9, 0.002, 0.02, 0xFF6E8074, Vector3(0, 0.001, k * 0.5))
              ..layer = -1,
          if (move == 'benchLaugh')
            _box(1.1, 0.44, 0.44, 0xFF4A5F8C, Vector3(0, 0.22, -0.42)),
        ];
        final shots = [
          for (final yaw in travels ? [90.0, 25.0] : [50.0, 0.0])
            () {
              final cam = Camera(
                yaw: yaw * math.pi / 180,
                pitch: -0.08,
                fov: _fov,
                near: 0.05,
              );
              final f = cam.forward, side = Vector3(f.z, 0, -f.x)..normalize();
              var top = 0.0, wide = 0.0;
              for (var i = 0; i < n; i++) {
                for (final p in joints[i]) {
                  top = math.max(top, p.y);
                  wide = math.max(wide, (p - eyes[i]).dot(side).abs());
                }
              }
              return (
                cam,
                (top + 0.12) / 2,
                math.max(top + 0.5, 2 * wide + 0.3),
              );
            }(),
        ];
        final sprite = Sprite.blank(_size * 2, _size)..frames.clear();
        final r = GpuRenderer();
        for (var i = 0; i < n; i++) {
          by[i].animations[move]!.apply(at(i));
          updateSkins(by[i].node);
          final rec = ui.PictureRecorder(), canvas = ui.Canvas(rec);
          final keep = <ui.Image>[];
          for (final (k, (cam, middle, span)) in shots.indexed) {
            cam.position =
                Vector3(eyes[i].x, middle, eyes[i].z) -
                cam.forward * (span / 2 / math.tan(_fov / 2 * math.pi / 180));
            final scene = Scene(sky: 0xFF39424E, fogNear: 50, fogFar: 90);
            props.forEach(scene.root.add);
            scene.root.add(by[i].node);
            final img = await r.renderImage(
              scene,
              cam,
              (real != null ? RenderOptions.clean : FacetLook.ps1.render)
                  .copyWith(fog: false),
              width: _size,
              height: _size,
            );
            scene.root.children.clear();
            keep.add(img);
            canvas.drawImage(img, ui.Offset(k * _size + 0.0, 0), ui.Paint());
          }
          final whole = await rec.endRecording().toImage(_size * 2, _size);
          final px = (await whole.toByteData())!.buffer.asUint8List();
          sprite.frames.add(
            Frame([_fewer(px)], durationMs: i % 3 == 2 ? 40 : 30),
          );
          whole.dispose();
          for (final k in keep) {
            k.dispose();
          }
        }
        r.clearCache();
        File('$_out/$name.gif').writeAsBytesSync(spriteToGif(sprite));
        // ignore: avoid_print
        print('-> $_out/$name.gif ($move, $who)');
      }
    }
  }, timeout: Timeout.none);
}
