// A look at the scrap piles made of real car parts (scrap_pile.dart), before
// they go into the Room Creator:
//   flutter test --enable-impeller --enable-flutter-gpu \
//     tool/scrap_pile_sheet_test.dart --dart-define=OUT=/some/dir
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:car_kit/car_kit.dart';
import 'package:engine3d/engine3d.dart';
import 'package:engine3d/gpu.dart';
import 'package:flutter_test/flutter_test.dart';

import 'scrap_pile.dart';

const cars = [
  ('hotHatch', 0xFFE0508C, 2),
  ('keiVan', 0xFFF28A1E, 3),
  ('tallWagon', 0xFF22B0A0, 2),
  ('roadster', 0xFFD8262C, 1),
  ('kei4x4', 0xFF8ACC2E, 3),
  ('retroCoupe', 0xFF6A48C0, 2),
  ('gullwingCoupe', 0xFFF4F0E4, 1),
  ('microVan', 0xFFF6CC1C, 2),
  ('keiTruck', 0xFF3A86E0, 3),
];

List<ScrapPart> loose(List<ScrapCar> cs, math.Random r) {
  final big = <ScrapPart>[], small = <ScrapPart>[];
  for (final c in cs) {
    void b(ScrapPart? p) {
      if (p != null) big.add(p);
    }

    void s(ScrapPart? p) {
      if (p != null) small.add(p);
    }

    final ids = {for (final p in c.model.pieces) ?p.damagePart};
    for (final id in ids) {
      if (id.startsWith('door') || id == 'bonnet' || id == 'boot')
        b(c.group(id));
      if (id.startsWith('bumper') ||
          id == 'wing.front.left' ||
          id == 'wing.front.right')
        s(c.group(id));
      if (id.startsWith('headlight') || id == 'exhaust') s(c.group(id));
    }
    for (final w in ['front.right', 'rear.left'])
      s(c.named('wheel', 'wheel.$w'));
    s(
      c.part(
        'seat',
        (p) => p.name.contains('.front.left') && p.name.startsWith('seat'),
      ),
    );
    s(c.named('steering', 'steering'));
  }
  big.shuffle(r);
  small.shuffle(r);
  final out = <ScrapPart>[];
  while (big.isNotEmpty || small.isNotEmpty) {
    if (big.isNotEmpty) out.add(big.removeLast());
    for (var i = 0; i < 2; i++)
      if (small.isNotEmpty) out.add(small.removeLast());
  }
  return out;
}

ScrapPart shell(ScrapCar c, double q) => c.part(
  'car',
  (p) => !p.cabin && !p.engine && !p.bay && !p.wheel && !p.unsprung,
  squash: q,
)!;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(GpuRenderer.prepare);
  test('look', () async {
    final cs = [
      for (final (b, p, s) in cars) ScrapCar(b, p, DamageStage.values[s]),
    ];
    final r = math.Random(4);
    final small = ScrapPile(2, 2, 2.2, 3);
    {
      final names = <String>{};
      for (final p in cs[0].model.pieces)
        if ((p.damagePart ?? '').startsWith('door.right') ||
            p.damagePart == 'bonnet' ||
            p.damagePart == 'bumper.front' ||
            p.damagePart == 'boot')
          names.add('${p.name}:${p.mesh.triangleCount}');
      print('L names $names');
    }
    print(
      'L shell ${small.drop(shell(cs[2], 0.55), x: 0, z: 0, askew: 0.05, up: Vector3(0, 1, 0), yaw: 0.5, tries: 20)}',
    );
    final ps = loose(cs, r);
    var n = 0;
    for (final p in ps.take(46)) {
      if (small.drop(p)) n++;
    }
    final big = ScrapPile(4.5, 3, 4.9, 5);
    for (final (i, x, z, y, q) in [
      (0, -1.9, -1.3, 0.1, 0.6),
      (1, -1.6, 1.1, 0.1, 0.55),
      (4, 2.0, 0.3, 1.3, 0.6),
    ]) {
      big.drop(
        shell(cs[i], q),
        x: x,
        z: z,
        askew: 0.05,
        up: Vector3(0, 1, 0),
        yaw: y,
        tries: 20,
      );
    }
    final pb = loose(cs, math.Random(8));
    var nb = 0;
    for (final p in pb.take(30)) {
      if (big.drop(p, tries: 60)) nb++;
    }
    for (final (i, x, z, y, q) in [
      (5, -1.2, -0.2, 0.5, 0.6),
      (8, 0.9, -0.5, 2.6, 0.6),
    ])
      big.drop(shell(cs[i], q), x: x, z: z, askew: 0.12, yaw: y, tries: 60);
    for (final p in pb.skip(30).take(14)) {
      if (big.drop(p, tries: 60)) nb++;
    }
    big.drop(
      shell(cs[3], 0.65),
      x: -0.4,
      z: 0.3,
      askew: 0.2,
      yaw: -0.5,
      tries: 60,
    );
    for (final p in pb.skip(44).take(60)) {
      if (big.drop(p, tries: 50)) nb++;
    }
    for (final (nm, p) in [('small', small), ('big', big)])
      print(
        'L $nm ${p.lying.length} lying, ${p.lying.fold(0, (a, l) => a + l.part.count)} tris, top ${p.top.reduce(math.max)}',
      );
    final imgs = <ScrapSkin, ui.Image>{};
    Future<Node> node(ScrapPile pile) async {
      final by = <ScrapSkin, (List<double>, List<double>, List<double>)>{};
      for (final l in pile.lying) {
        for (final MapEntry(key: s, value: (p, u)) in l.part.tris.entries) {
          final (op, ou, on) = by[s] ??= ([], [], []);
          for (var t = 0; t < p.length; t += 9) {
            final v = [
              for (var i = 0; i < 9; i += 3)
                l.turn.transform3(
                      Vector3(p[t + i], p[t + i + 1], p[t + i + 2]),
                    ) +
                    l.at,
            ];
            final f = (v[1] - v[0]).cross(v[2] - v[0]);
            if (f.length > 1e-12) f.normalize();
            for (final q in v) {
              op.addAll([q.x, q.y, q.z]);
              on.addAll([f.x, f.y, f.z]);
            }
          }
          ou.addAll(u);
        }
      }
      final root = Node();
      for (final MapEntry(key: s, value: (p, u, n)) in by.entries) {
        final img = imgs[s] ??= await imageFromArgb(s.page, s.size, s.size);
        root.add(
          Node(
            mesh: Mesh(
              positions: Float32List.fromList(p),
              normals: Float32List.fromList(n),
              uvs: Float32List.fromList(u),
              indices: Uint32List.fromList([
                for (var i = 0; i < p.length ~/ 3; i++) i,
              ]),
            ),
            material: Surface(texture: img, fogged: false, doubleSided: true),
          ),
        );
      }
      return root;
    }

    const w = 1100.0, h = 800.0;
    final rec = ui.PictureRecorder();
    final cv = ui.Canvas(rec);
    for (final (i, (pile, yaw, span)) in [
      (small, 0.7, 4.6),
      (small, 3.6, 4.6),
      (big, 0.5, 9.0),
      (big, 3.5, 9.0),
    ].indexed) {
      final sc =
          Scene(
              sky: 0xFF9CB8CC,
              fogNear: 150,
              fogFar: 200,
              ambient: 0xFF8890A0,
              sunDirection: Vector3(-0.5, -1, -0.45),
            )
            ..root.add(
              Node(
                mesh: planeMesh(40, 40, split: 20),
                material: Surface(color: 0xFF9A8468, lit: false, fogged: false),
                layer: -1,
              ),
            )
            ..root.add(await node(pile));
      final cam = Camera(yaw: yaw, pitch: -0.28, fov: 24, near: 0.3);
      cam.position =
          Vector3(0, pile.h * 0.42, 0) -
          cam.forward * (span / 2 / math.tan(12 * math.pi / 180));
      cv.drawImage(
        await GpuRenderer().renderImage(
          sc,
          cam,
          RenderOptions.clean,
          width: w.round(),
          height: h.round(),
        ),
        ui.Offset(i % 2 * w, i ~/ 2 * h),
        ui.Paint(),
      );
    }
    final im = await rec.endRecording().toImage(
      (w * 2).round(),
      (h * 2).round(),
    );
    File(
      '${const String.fromEnvironment('OUT', defaultValue: 'build')}/scrap_piles.png',
    ).writeAsBytesSync(
      (await im.toByteData(format: ui.ImageByteFormat.png))!.buffer
          .asUint8List(),
    );
  }, timeout: const Timeout(Duration(minutes: 5)));
}
