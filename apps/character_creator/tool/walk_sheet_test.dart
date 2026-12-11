// Walk mode's pictures: Juno in the skater bedroom (walking in, the door
// opened, sat on the chair) and riding the carousel in the fun park, each
// frame as the walk screen draws it (the PS1 look).
//
//   flutter test tool/walk_sheet_test.dart --dart-define=OUT=/some/file.png
import 'dart:io';
import 'dart:ui' as ui;

import 'package:character_creator/src/render.dart';
import 'package:character_creator/src/rooms/room_walk.dart';
import 'package:character_kit/facet.dart';
import 'package:engine3d/engine3d.dart';
import 'package:engine3d/flush_check.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';

const _w = 640.0, _h = 420.0, _head = 40.0;

void _text(ui.Canvas c, String s, double x, double y, {double size = 15}) {
  final pb =
      ui.ParagraphBuilder(ui.ParagraphStyle(fontFamily: 'Inter', fontSize: size))
        ..pushStyle(ui.TextStyle(color: const ui.Color(0xFFF2F2F4)))
        ..addText(s);
  final p = pb.build()..layout(const ui.ParagraphConstraints(width: 1900));
  c.drawParagraph(p, ui.Offset(x, y));
}

Future<void> _fonts() async {
  final l = FontLoader('Inter');
  for (final path in ['C:/Windows/Fonts/arial.ttf', 'C:/Windows/Fonts/arialbd.ttf']) {
    final f = File(path);
    if (f.existsSync()) {
      l.addFont(Future.value(ByteData.sublistView(f.readAsBytesSync())));
    }
  }
  await l.load();
}

/// Steps [w] [seconds] at 30 frames a second with the stick at ([mx], [my]).
void _run(RoomWalk w, double seconds, {double mx = 0, double my = 0}) {
  for (var i = 0; i < seconds * 30; i++) {
    w.step(1 / 30, mx: mx, my: my);
  }
}

/// Pixels where [w]'s walker and the room are drawn the wrong way round
/// against a depth buffer, over 32 views round them; each pair counted
/// in [pairs] by node names.
int _wrongHere(RoomWalk w, Map<String, int> pairs) {
  bool mine(Node x) =>
      x.name.startsWith('skin:') ||
      x.name.startsWith('move:') ||
      x.name.startsWith('wrist');
  var n = 0;
  for (final (yaw, pitch) in flushViews(pitches: const [-0.3, -0.55])) {
    w
      ..camYaw = yaw
      ..camPitch = pitch;
    flushFrame(
      Renderer(),
      w.scene,
      w.camera(1),
      200,
      blame: (shown, nearest) {
        // (Not the floor and rugs: drawn first under everything, a sole a
        // little into them stays over them, as wanted.)
        if (shown.node.layer < 0 || nearest.node.layer < 0) return;
        if (mine(shown.node) != mine(nearest.node)) {
          n++;
          final k = '${shown.node.name} over ${nearest.node.name}';
          pairs[k] = (pairs[k] ?? 0) + 1;
        }
      },
    );
  }
  return n;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const out = String.fromEnvironment('OUT', defaultValue: 'build/rooms/walk.png');
  const only = String.fromEnvironment('ONLY');
  test('walk mode sheet', () async {
    await _fonts();
    File(out).parent.createSync(recursive: true);
    final juno = junoDesign.copyWith(name: 'Juno');
    final model = buildModelJob((juno.toJson(), FacetLook.ps1.index));
    const o = RenderOptions(lowRes: 300, wobble: false);
    final frames = <(String, RoomWalk)>[];
    final shots = <(String, ui.Image)>[];
    Future<void> shoot(String label, RoomWalk w) async {
      final rec = ui.PictureRecorder();
      final c = ui.Canvas(rec);
      c.drawRect(
        const ui.Rect.fromLTWH(0, 0, _w, _h),
        ui.Paint()..color = const ui.Color(0xFF15143A),
      );
      w.paint(c, const ui.Size(_w, _h), o);
      final say = w.say;
      final prompt = w.actions.map((a) => a.label).join('  ·  ');
      if (prompt.isNotEmpty) _text(c, '[A] $prompt', 12, _h - 28, size: 14);
      if (say != null) _text(c, say, 12, 10, size: 14);
      shots.add((label, await rec.endRecording().toImage(_w.toInt(), _h.toInt())));
      frames.add((label, w));
    }

    // The skater bedroom.
    final bed = RoomWalk(skaterBedroomSample, juno);
    await bed.load(model);
    _run(bed, 0.5);
    await shoot('In the skater bedroom (just inside the door)', bed);
    // Walk in a little, turn back to the door and open it.
    _run(bed, 1.2, my: 0.7);
    await shoot('Walking (left stick)', bed);
    final door = skaterBedroomSample.openings.first;
    final (dx, dz) = skaterBedroomSample.cellCentre(door.wall == RoomWall.left ? 0 : 0, door.at + 1);
    bed
      ..x = dx + 0.45
      ..z = dz - 0.25
      ..facing = -1.5708
      ..cameraBehind();
    _run(bed, 0.3);
    await shoot('At the door: "${bed.actions.firstOrNull?.label}"', bed);
    bed.act(0);
    _run(bed, 0.8);
    bed.camYaw += 0.9;
    _run(bed, 0.4);
    await shoot('A: the door opens', bed);
    if (only != 'door') {
      final chair = skaterBedroomSample.objects.firstWhere((x) => x.type == 'skChair');
      final (cx, cz) = skaterBedroomSample.cellCentre(chair.x, chair.z);
      bed
        ..x = cx
        ..z = cz - 0.7
        ..facing = 3.1416;
      bed.cameraBehind();
      _run(bed, 0.2);
      bed.sitOn(chair.id, 0);
      _run(bed, 2.6);
      bed.camYaw = bed.facing + 0.7;
      _run(bed, 0.6);
      await shoot('Sitting on the chair', bed);
      // The fun park: the carousel.
      final park = RoomWalk(funParkSample, juno);
      await park.load(model);
      final car = funParkSample.objects.firstWhere((x) => x.type == 'rdCarousel');
      final (kx, kz) = funParkSample.cellCentre(car.x + 7, car.z + 15);
      park
        ..x = kx
        ..z = kz
        ..facing = 3.1416
        ..cameraBehind();
      _run(park, 0.3);
      await shoot('By the carousel: "${park.actions.firstOrNull?.label}"', park);
      park.act(0);
      _run(park, 3.4);
      await shoot('Riding the carousel', park);
      _run(park, 2.5);
      await shoot('...going round with its horse', park);
    }

    // How Juno sorts against the bedroom: wrong pixels against a depth
    // buffer where she and the room overlap, in her own sort group (as
    // before) and in the room's (walk mode).
    if (only != 'door') {
      // (Sat on the chair by the cut-away front wall, then up and close
      // beside the bed, the bookcase, the crates and the desk.)
      final d = skaterBedroomSample;
      final spots = <(double, double)?>[
        null,
        for (final type in ['skBed', 'skBookcase', 'skCratePink', 'skDoorDesk'])
          () {
            final o = d.objects.firstWhere((x) => x.type == type);
            final t = roomObjectType(o.type)!;
            final (fw, fd) = t.footprint(o.turn);
            final (cx, cz) = d.cellCentre(o.x + (fw - 1) / 2, o.z + (fd - 1) / 2);
            final p = bed.map.nearestFit(cx, cz, 0)!;
            return (p.$1, p.$2);
          }(),
      ];
      final pairs = <String, int>{};
      int wrong() {
        var n = 0;
        for (final spot in spots) {
          if (spot != null && bed.pose != WalkPose.standing) {
            bed.standUp();
            _run(bed, 2);
          }
          if (spot != null) {
            bed
              ..x = spot.$1
              ..z = spot.$2;
            _run(bed, 0.1);
          }
          n += _wrongHere(bed, pairs);
        }
        if (bed.pose == WalkPose.standing) {
          final chair = d.objects.firstWhere((x) => x.type == 'skChair');
          bed.sitOn(chair.id, 0);
          _run(bed, 2.6);
        }
        return n;
      }

      void group(Node n, int g) {
        if (n.mesh != null) n.sortGroup = g;
        for (final c in n.children) {
          group(c, g);
        }
      }

      final after = wrong();
      group(bed.char!.root, facetSortGroup);
      final before = wrong();
      group(bed.char!.root, roomSortGroup);
      // ignore: avoid_print
      print('Juno against the skater bedroom, wrong px over ${spots.length} '
          'places x 32 views: $before in her own sort group, $after in the '
          'room\'s');
      final top = pairs.entries.toList()..sort((a, b) => b.value - a.value);
      // ignore: avoid_print
      print(top.take(8).map((e) => '${e.key}: ${e.value}').join('\n'));
      if (only == 'sort') return;
      // Frame time, the PS1 look at 1280 x 720: the fun park and the
      // bedroom, with her in the room's sort group, in her own, without.
      for (final w in [frames.last.$2, bed]) {
        String time() {
          final r = Renderer();
          var ms = 0.0;
          for (var i = 0; i < 6; i++) {
            final rec = ui.PictureRecorder();
            r.paint(ui.Canvas(rec), const ui.Size(1280, 720), w.scene,
                w.camera(1280 / 720), const RenderOptions());
            rec.endRecording().dispose();
            if (i > 0) ms += r.stats.ms;
          }
          return '${(ms / 5).toStringAsFixed(1)} ms (${r.stats.drawn} drawn)';
        }

        final joined = time();
        group(w.char!.root, facetSortGroup);
        final own = time();
        w.scene.root.children.remove(w.char!.root);
        final none = time();
        w.scene.root.add(w.char!.root);
        group(w.char!.root, roomSortGroup);
        // ignore: avoid_print
        print('${w.design.name} frame: joined $joined, own group $own, '
            'no character $none');
      }
    }

    const cols = 2;
    final rows = (shots.length + cols - 1) ~/ cols;
    final rec = ui.PictureRecorder();
    final c = ui.Canvas(rec);
    final sw = _w * cols, sh = _head + (_h + 26) * rows;
    c.drawRect(ui.Rect.fromLTWH(0, 0, sw, sh), ui.Paint()..color = const ui.Color(0xFF2A2A30));
    _text(c, 'Room Creator walk mode: a character from the Character Creator walks the room and uses things', 12, 10, size: 18);
    for (final (i, (label, img)) in shots.indexed) {
      final x = (i % cols) * _w, y = _head + (i ~/ cols) * (_h + 26);
      _text(c, label, x + 10, y + 4, size: 15);
      c.drawImage(img, ui.Offset(x, y + 26), ui.Paint());
    }
    final sheet = await rec.endRecording().toImage(sw.toInt(), sh.toInt());
    final png = await sheet.toByteData(format: ui.ImageByteFormat.png);
    File(out).writeAsBytesSync(png!.buffer.asUint8List());
    for (final (_, w) in frames.toSet()) {
      w.dispose();
    }
  }, timeout: const Timeout(Duration(minutes: 10)));
}
