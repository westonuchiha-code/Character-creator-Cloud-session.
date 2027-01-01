import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:character_creator/src/moves/hand_place.dart' show handsetInHand;
import 'package:character_creator/src/moves/moves.dart';
import 'package:character_creator/src/moves/moves_everyday.dart';
import 'package:character_creator/src/moves/rig.dart';
import 'package:character_creator/src/realistic/realistic_jobs.dart';
import 'package:character_creator/src/realistic_moves.dart';
import 'package:character_kit/facet.dart';
import 'package:character_kit/realistic.dart';
import 'package:engine3d/engine3d.dart';
import 'package:engine3d/gpu.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';
import '../test/equip_fit_common.dart' show equipBases;

final env = Platform.environment;
String e(String k, String d) => env[k] ?? d;
final cell = int.parse(e('CELL', '300'));
final _r = GpuRenderer();

Uint8List shaped(Uint8List glb, Map<String, String> want) {
  final long = ByteData.sublistView(glb).getUint32(12, Endian.little);
  final json = jsonDecode(utf8.decode(Uint8List.sublistView(glb, 20, 20 + long))) as Map;
  final names = {for (final x in want.entries) 'mesh_hand_${x.key}_${x.value}'};
  for (final n in (json['nodes'] as List).cast<Map>()) {
    if (!'${n['name']}'.startsWith('mesh_hand_')) continue;
    if (names.contains(n['name'])) {
      n.remove('extensions');
      n['skin'] = 0;
    } else {
      n['extensions'] = {'KHR_node_visibility': {'visible': false}};
    }
  }
  final t = utf8.encode(jsonEncode(json));
  final b = [...t, for (var i = t.length; i % 4 != 0; i++) 32];
  final rest = Uint8List.sublistView(glb, 20 + long);
  Uint8List u(int v) => (ByteData(4)..setUint32(0, v, Endian.little)).buffer.asUint8List();
  return (BytesBuilder()
        ..add(Uint8List.sublistView(glb, 0, 8))
        ..add(u(20 + b.length + rest.length))
        ..add(u(b.length))
        ..add(Uint8List.sublistView(glb, 16, 20))
        ..add(b)
        ..add(rest))
      .takeBytes();
}

Mesh box(double w, double h, double d) => boxMesh(w, h, d);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('sheet', () async {
    await GpuRenderer.prepare();
    final out = e('OUT', '/tmp/x');
    final views = {
      'front': 0.0, 'right': -math.pi / 2 , 'left': math.pi / 2, 'fr': -0.8, 'fl': 0.8, 'back': math.pi, 'br': -2.3, 'bl': 2.3,
    };
    final moves = e('MOVES', 'phonePickUp').split(',');
    final phoneT = roomObjects.firstWhere((t) => t.id == 'ctSlimPhone');
    for (final id in moves) {
      final ev = everydayById[id]!;
      final times = [for (final t in e('TIMES', '0').split(',')) double.parse(t)];
      final vs = e('VIEWS', 'fr').split(',');
      final imgs = <ui.Image>[];
      final bodies = e('BODIES', 'Realistic man').split(',');
      for (final b in bodies) {
        late Node root;
        late AnimationClip clip;
        late double k;
        late void Function(double) pose;
        late List<AttachPoint> points;
        late double height;
        final held = ev.held.first, side = held.hand == 'left' ? 'L' : 'R';
        if (b.startsWith('Realistic')) {
          final d = RealisticDesign.dressed(sex: b.endsWith('woman') ? RealisticSex.female : RealisticSex.male);
          final glb = realisticGlbJob((d.toJson(), [id], false, 512));
          final m = await loadGltfModel(shaped(glb, {side: 'cup', side == 'L' ? 'R' : 'L': 'open'}), name: b);
          root = m.node;
          clip = m.animations[id]!;
          k = d.spec.hipsY / 0.865;
          final body = RealisticBody.build(d);
          points = realisticAttachPoints(d.spec, d.sex, d.face.outline, body.ps2);
          height = d.spec.height;
          pose = (t) { clip.apply(t); updateSkins(root); };
        } else {
          final d = b.startsWith('@') ? castDesigns.firstWhere((c) => c.name == b.substring(1)) : equipBases.firstWhere((x) => x.$1 == b).$2;
          final c = await instantiateFacet(FacetModel.build(d.toSpec(), FacetLook.ps1));
          c.setHandShape(side, HandShape.cup);
          final rig = Character('human', c.root, c.joints, c.rest, c.hipsY, liftRef: FacetCharacter.liftRef);
          root = c.root;
          clip = buildClip(moveById(id)!, rig);
          k = everydayScale(rig);
          points = facetAttachPoints(c.model.spec);
          height = c.model.spec.height;
          pose = (t) { restPose(rig); clip.apply(t); c.animate(0); updateSkins(root); };
        }
        final h = handsetInHand(points.firstWhere((p) => p.name == 'grip_$side'));
        final set = Node(name: 'set', position: h.position, rotation: h.rotation);
        for (final p in slimHandsetPieces()) {
          set.add(Node(mesh: p.mesh, material: Surface(color: p.colour, texture: p.tex == null ? null : roomTextureImage(p.tex!))));
        }
        final cp = slimCordPiece();
        final out1 = Node(mesh: cp.mesh, material: Surface(color: cp.colour), position: Vector3(0, -0.105, 0.0117));
        set.add(out1);
        root.find('hand$side')!.add(set);
        final phone = objectNode(phoneT);
        final up = _pick(id, side);
        phone.position = Vector3(up.$1 * k, up.$2 * k, up.$3 * k);
        phone.rotation = Quaternion.axisAngle(Vector3(0, 1, 0), (side == 'L' ? 1 : -1) * math.pi / 2);
        final cord = phone.find('x_cord')!, onBase = phone.find('x_handset')!;
        
        for (final t in times) {
          pose(math.min(t, ev.duration - 1e-4));
          final inHand = !(held.take != null && t < held.take!) && !(held.release != null && t >= held.release!);
          set.visible = inHand;
          onBase.visible = !inHand;
          final scene = Scene(sky: 0xFF3A3F47, fogNear: 50, fogFar: 90)..root.add(root);
          final f = up;
          scene.root.add(Node(mesh: box(0.4 * k, 0.03, 0.34 * k), material: Surface(color: 0xFF9A7A58), position: Vector3(f.$1 * k, f.$2 * k - 0.015, f.$3 * k)));
          scene.root.add(Node(mesh: box(0.36 * k, f.$2 * k - 0.03, 0.3 * k), material: Surface(color: 0xFF7A5C40), position: Vector3(f.$1 * k, (f.$2 * k - 0.03) / 2, f.$3 * k)));
          scene.root.add(phone);
          cord.visible = true;
          out1.visible = inHand;
          if (inHand) {
            final w = <Node, Matrix4>{};
            scene.root.visit(Matrix4.identity(), (n, m) => w[n] = m.clone());
            final to = Matrix4.inverted(w[set]!).transformed3(w[cord]!.getTranslation()) - out1.position;
            out1.rotation = Quaternion.fromTwoVectors(Vector3(0, 1, 0), to.normalized());
            out1.scale = Vector3(1, to.length, 1);
          }
          cord.visible = !inHand;
          final z = [for (final v in e('ZOOM', '0,0.5,0.05,1.15').split(',')) double.parse(v)];
          final target = Vector3(height * z[0], height * z[1], height * z[2]);
          for (final v in vs) {
            const fov = 24.0;
            final cam = Camera(yaw: views[v]!, pitch: double.parse(e('PITCH', '-0.12')), fov: fov);
            cam.position = target - cam.forward * (height * z[3] / 2 / math.tan(fov / 2 * math.pi / 180));
            final pr = ui.PictureRecorder();
            _r.paint(ui.Canvas(pr), ui.Size(cell * 2.0, cell * 2.0), scene, cam, FacetLook.clean.render.copyWith(fog: false));
            final p = pr.endRecording();
            imgs.add(await p.toImage(cell * 2, cell * 2));
          }
          scene.root.children.clear();
        }
        _r.clearCache();
      }
      final cols = vs.length * times.length;
      final rows = bodies.length;
      final rec = ui.PictureRecorder();
      final cv = ui.Canvas(rec);
      for (final (i, im) in imgs.indexed) {
        cv.drawImageRect(im, ui.Rect.fromLTWH(0, 0, cell * 2.0, cell * 2.0),
            ui.Rect.fromLTWH((i % cols) * (cell + 4.0), (i ~/ cols) * (cell + 4.0), cell + 0.0, cell + 0.0),
            ui.Paint()..filterQuality = ui.FilterQuality.medium);
      }
      final im = await rec.endRecording().toImage(cols * (cell + 4), rows * (cell + 4));
      File('$out/$id${e('TAG', '')}.png').writeAsBytesSync((await im.toByteData(format: ui.ImageByteFormat.png))!.buffer.asUint8List());
    }
  }, timeout: const Timeout(Duration(minutes: 9)));
}

(double, double, double) _pick(String id, String side) {
  final f = everydayById[side == 'L' ? 'phonePickUpLeft' : 'phonePickUp']!.furniture.first;
  return (f.x, f.top, f.z);
}
