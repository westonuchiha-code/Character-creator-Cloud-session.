// Pictures of the moving platforms (room_kit's platforms.dart).
//
//   flutter test --enable-impeller --enable-flutter-gpu \
//     tool/platform_sheet_test.dart --dart-define=OUT=/some/dir
//
// platforms_made.png: what each is made of, in the four finishes, from
// above and from below. platforms_kinds.png: each kind at five moments.
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:character_creator/src/render.dart' show relaxArms;
import 'package:character_kit/facet.dart';
import 'package:engine3d/engine3d.dart';
import 'package:engine3d/gpu.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';

const out = String.fromEnvironment('OUT', defaultValue: 'build/platforms');
const cell = 480;

typedef Shot = (String, ui.Image);

Future<ui.Image> _shoot(
  Node root,
  Vector3 eye,
  Vector3 at, {
  int width = cell,
  int height = cell,
  double fov = 45,
  RoomView? room,
}) {
  final s = Scene(
    sky: 0xFF2A2E3E,
    ambient: roomAmbient,
    sunColor: roomSunColour,
    sunDirection: roomSunDirection.clone(),
  )..root.add(root);
  room?.light(s);
  final way = (at - eye)..normalize();
  final cam = Camera(
    position: eye,
    yaw: math.atan2(-way.x, -way.z),
    pitch: math.asin(way.y),
    fov: fov,
  );
  return GpuRenderer().renderImage(
    s,
    cam,
    const RenderOptions(fog: false),
    width: width,
    height: height,
  );
}

Future<void> _sheet(
  String name,
  List<Shot> shots,
  int across, {
  ui.Image? first,
}) async {
  final rec = ui.PictureRecorder();
  final c = ui.Canvas(rec);
  const label = 30;
  final top = first?.height ?? 0;
  final rows = (shots.length / across).ceil();
  final tall = top + rows * (cell + label);
  c.drawPaint(ui.Paint()..color = const ui.Color(0xFF16181F));
  if (first != null) c.drawImage(first, ui.Offset.zero, ui.Paint());
  for (final (i, (text, img)) in shots.indexed) {
    final x = (i % across) * cell.toDouble();
    final y = top + (i ~/ across) * (cell + label).toDouble();
    c.drawImage(img, ui.Offset(x, y + label), ui.Paint());
    final p =
        (ui.ParagraphBuilder(
                ui.ParagraphStyle(fontSize: 18, fontFamily: 'Barlow'),
              )
              ..pushStyle(ui.TextStyle(color: const ui.Color(0xFFFFFFFF)))
              ..addText(text))
            .build()
          ..layout(ui.ParagraphConstraints(width: cell - 10.0));
    c.drawParagraph(p, ui.Offset(x + 8, y + 3));
  }
  final img = await rec.endRecording().toImage(cell * across, tall);
  final png = await img.toByteData(format: ui.ImageByteFormat.png);
  File('$out/$name.png')
    ..createSync(recursive: true)
    ..writeAsBytesSync(png!.buffer.asUint8List());
}

void main() {
  setUpAll(() async {
    await GpuRenderer.prepare();
    await ui.loadFontFromList(
      File('assets/fonts/Barlow-600.ttf').readAsBytesSync(),
      fontFamily: 'Barlow',
    );
  });

  test('made', () async {
    final shots = <Shot>[];
    for (final made in PlatformMade.values) {
      for (var l = 0; l < 4; l++) {
        final p = RoomPlatform.of(made, l == 3 ? PlatformKind.swing : null)
            .copyWith(
              width: l == 1 ? 6 : 4,
              motion: l == 3 ? PlatformMotion.of(PlatformKind.swing) : null,
            )
            .tidied();
        Node n() => objectNode(
          platformObjectType(p.typeId)!,
          state: {'on': true, ...lookFlags(l)},
          value: 'on',
        );
        shots.add((
          '${made.label}, ${workingLooks[l]}',
          await _shoot(n(), Vector3(2.4, 3.2, 3.6), Vector3(0, 0.9, 0)),
        ));
      }
      final p = RoomPlatform.of(
        made,
        PlatformKind.crush,
      ).copyWith(top: 1.6, width: 3, depth: 3);
      shots.add((
        '${made.label}, a crusher from below',
        await _shoot(
          objectNode(
            platformObjectType(p.typeId)!,
            state: {'on': true},
            value: 'on',
          ),
          Vector3(2.4, 0.3, 3.2),
          Vector3(0, 1.1, 0),
        ),
      ));
    }
    final round = <Shot>[];
    for (final (i, made) in PlatformMade.values.indexed) {
      for (final (name, k, size, eye) in [
        ('round', PlatformKind.glide, 4, Vector3(2.4, 3.2, 3.6)),
        ('8 m', PlatformKind.glide, 16, Vector3(6, 7, 9)),
        ('a round crusher', PlatformKind.crush, 4, Vector3(2.6, 0.2, 3.8)),
        ('hung', PlatformKind.swing, 5, Vector3(3.4, 4, 5)),
      ]) {
        final p = RoomPlatform.of(
          made,
          k,
        ).copyWith(round: true, width: size, top: 1.6).tidied();
        round.add((
          '${made.label}, $name',
          await _shoot(
            objectNode(
              platformObjectType(p.typeId)!,
              state: {'on': true, ...lookFlags(i)},
              value: 'on',
            ),
            eye,
            Vector3(0, 1.2, 0),
          ),
        ));
      }
    }
    await _sheet('platforms_round', round, 4);
    await _sheet('platforms_made', shots, 5);
  }, timeout: Timeout.none);

  test('hall', () async {
    final d = platformHallSample;
    final view = await instantiateRoom(buildRoomModel(d));
    final person = await instantiateFacet(FacetModel.build(keiDesign.toSpec()));
    person.restPose();
    relaxArms(person);
    void at(double t) {
      view.restPlatforms();
      for (var i = 0; i <= (t * 30).round(); i++) {
        view.animatePlatforms(i / 30, riders: true);
      }
    }

    // The hall from the door's side.
    final eye = Vector3(0, 10, 15.5), to = Vector3(0, 0.2, -0.8);
    view.cutaway((to - eye)..normalize());
    at(1.7);
    final wide = await _shoot(
      view.root,
      eye,
      to,
      width: cell * 4,
      height: 860,
      room: view,
      fov: 36,
    );
    // Each kind close to, at a moment that shows it.
    final shots = <Shot>[];
    for (final (kind, t) in const [
      (PlatformKind.glide, 2.0),
      (PlatformKind.circle, 0.8),
      (PlatformKind.ride, 1.0),
      (PlatformKind.sink, 0.35),
      (PlatformKind.crumble, 0.3),
      (PlatformKind.spring, 0.1),
      (PlatformKind.swing, 0.7),
      (PlatformKind.blink, 0.5),
      (PlatformKind.path, 0.5),
      (PlatformKind.turn, 1.9),
      (PlatformKind.crush, 1.75),
      (PlatformKind.drop, 0.35),
    ]) {
      final o = d.objects.firstWhere((o) => o.platform?.motion.kind == kind);
      at(t);
      final (x, y, z, turn) = objectPlacement(d, o);
      final m = platformMotionIn(d, o)!;
      final rides = switch (kind) {
        PlatformKind.crush || PlatformKind.drop => false,
        _ => true,
      };
      final s = PlatformState(m);
      var now = platformAt(m, s, 0, false);
      if (kind == PlatformKind.drop) s.on = true;
      for (var i = 0; i < (t * 30).round(); i++) {
        now = platformAt(m, s, 1 / 30, rides);
      }
      final (ox, oy, oz) = now.offset;
      final root = Node(name: 'shot');
      root.add(view.root);
      final up = kind == PlatformKind.spring ? 1.6 : 0.0;
      final stand = Node(
        name: 'person',
        rotation: Quaternion.axisAngle(Vector3(0, 1, 0), now.turn),
        position: rides
            ? Vector3(x + ox, y + o.platform!.top + oy + up, z + oz)
            : Vector3(x + 1.7, 0, z + 0.6),
      )..add(person.root);
      root.add(stand);
      root.add(_way(o, m, Vector3(x, y, z), turn));
      final mid = Vector3(x + ox * 0.5, 1.5, z + oz * 0.5);
      shots.add((
        kind.label,
        await _shoot(root, mid + Vector3(1.6, 2.4, 5.6), mid, room: view),
      ));
      root.children.clear();
      stand.children.clear();
    }
    await _sheet('platform_hall', shots, 4, first: wide);
  }, timeout: Timeout.none);
}

/// [o]'s way as an orange line, as the Platforms page draws it.
Node _way(PlacedObject o, PlatformMotion m, Vector3 at, double turn) {
  final root = Node(
    name: 'way',
    position: at + Vector3(0, o.platform!.top + 0.04, 0),
    rotation: Quaternion.axisAngle(Vector3(0, 1, 0), turn),
  );
  final way = [
    for (final (x, y, z) in m.way) Vector3(x, y, z),
    if (m.kind == PlatformKind.spring) Vector3(0, m.launch, 0),
  ];
  if (m.closed) way.add(way.first);
  for (var i = 0; i + 1 < way.length; i++) {
    final dir = way[i + 1] - way[i];
    if (dir.length < 1e-4) continue;
    root.add(
      Node(
        name: 'beam',
        mesh: boxMesh(0.05, 0.05, dir.length, split: 1),
        material: Surface(color: 0xFFFFB02A, lit: false, fogged: false),
        position: (way[i] + way[i + 1]) * 0.5,
        rotation: Quaternion.fromTwoVectors(Vector3(0, 0, 1), dir.normalized()),
        layer: 1,
      ),
    );
  }
  return root;
}
