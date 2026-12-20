// Review sheet of an equip set's hanging cloth (EXPORTS.md, Equip set):
// per base, a row a garment (the long coat buttoned and open, the long
// skirt, the tassets), a column a moment of a move; each as the
// Creator's stage (left) | the equip set's bare body and the garment's
// piece read back from their files and played as a game plays them (the
// body's clip on the body and the piece, the piece's cloth clip of the
// same name with it).
//
//   flutter test tool/equip_cloth_sheet_test.dart --enable-impeller \
//     --enable-flutter-gpu --dart-define=OUT=/some/dir
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:character_creator/src/glb_moves.dart';
import 'package:character_creator/src/graphics_safety.dart';
import 'package:character_creator/src/moves/gear_moves.dart' show gearMove;
import 'package:character_creator/src/moves/moves.dart';
import 'package:character_creator/src/moves/rig.dart';
import 'package:character_kit/facet.dart';
import 'package:engine3d/engine3d.dart';
import 'package:engine3d/gpu.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

const _out = String.fromEnvironment('OUT', defaultValue: '.');
const _bg = 0xFF3A3F47;
const _tile = 150, _gap = 4, _pairGap = 14, _top = 70, _left = 120;

const _moments = [
  ('kick', 0.35),
  ('kneel', 0.7),
  ('seizaBow', 1.0),
  ('dogeza', 0.6),
  ('run', 0.3),
];

final _wear = <(String, String, CharacterDesign Function(CharacterDesign))>[
  (
    'long coat',
    pieceOuter,
    (d) => d.copyWith(outer: 'coat_long', outerOpen: false),
  ),
  (
    'open long coat',
    pieceOuter,
    (d) => d.copyWith(outer: 'coat_long', outerOpen: true),
  ),
  ('long skirt', pieceBottoms, (d) => d.copyWith(bottom: 'skirt_long_flowy')),
  ('tassets', pieceBottoms, (d) => d.copyWith(bottom: 'armour_tassets')),
];

void _text(
  ui.Canvas c,
  String t,
  double x,
  double y,
  double w,
  double size, {
  int color = 0xFFFFFFFF,
}) {
  final tp = TextPainter(
    text: TextSpan(
      text: t,
      style: TextStyle(
        fontFamily: 'Inter',
        fontSize: size,
        fontWeight: FontWeight.bold,
        color: Color(color),
      ),
    ),
    textDirection: TextDirection.ltr,
    maxLines: 1,
    ellipsis: '…',
  )..layout(maxWidth: w);
  tp.paint(c, ui.Offset(x + (w - tp.width) / 2, y));
}

Map<String, Node> _named(Node root) {
  final out = <String, Node>{};
  root.visit(Matrix4.identity(), (n, _) {
    if (n.name.isNotEmpty) out.putIfAbsent(n.name, () => n);
  });
  return out;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('equip set cloth: stage | files', () async {
    final l = FontLoader('Inter');
    final f = File('/usr/share/fonts/opentype/inter/Inter-Bold.otf');
    if (f.existsSync()) {
      l.addFont(Future.value(ByteData.sublistView(f.readAsBytesSync())));
    }
    await l.load();
    await GpuRenderer.prepare();
    Directory(_out).createSync(recursive: true);
    final r = GpuRenderer();
    final look = GraphicsSafety.stage(FacetLook.ps1);
    for (final base in facetBaseDesigns) {
      final pairW = 2 * _tile + _gap;
      final w = _left + _moments.length * (pairW + _pairGap);
      final ht = _top + _wear.length * (_tile + _gap) + _gap;
      final rec = ui.PictureRecorder();
      final canvas = ui.Canvas(rec)
        ..drawRect(
          ui.Rect.fromLTWH(0, 0, w.toDouble(), ht.toDouble()),
          ui.Paint()..color = const ui.Color(0xFF1C1F24),
        );
      _text(
        canvas,
        '${base.name}: hanging cloth on the Creator\'s stage (left) and from '
        'the equip set\'s files, body + piece (right)',
        0,
        8,
        w.toDouble(),
        20,
      );
      for (final (k, (id, t)) in _moments.indexed) {
        final x = (_left + k * (pairW + _pairGap)).toDouble();
        _text(canvas, '$id ${t}s', x, 36, pairW.toDouble(), 15);
        _text(canvas, 'stage', x, 54, _tile.toDouble(), 11, color: 0xFF9FB4C8);
        _text(
          canvas,
          'equip set',
          x + _tile + _gap,
          54,
          _tile.toDouble(),
          11,
          color: 0xFFE0B070,
        );
      }
      for (final (row, (what, slot, dress)) in _wear.indexed) {
        final player = dress(base);
        final loadout = designLoadout(player);
        final ids = {for (final (id, _) in _moments) id};
        final set = exportEquipSet(
          player,
          clips: (body) => [
            for (final c in glbClips(body, all: true, loadout: loadout))
              if (ids.contains(c.name)) c,
          ],
        );
        final list = jsonDecode(utf8.decode(set.files[equipSetFile]!)) as Map;
        final item = (list['items']! as List).cast<Map>().firstWhere(
          (i) => i['slot'] == slot,
        );
        final file =
            ((item['hemEnds'] as Map?)?['over'] as Map?)?['file'] ??
            item['file'];
        final body = await loadGltfModel(
          set.files[(list['body']! as Map)['file']]!,
          name: 'body',
        );
        final piece = await loadGltfModel(set.files[file]!, name: 'piece');
        // (The other garments the outfit wears, so the body is dressed as
        // on the stage: every item of the player's own outfit.)
        final others = <GltfModel>[];
        for (final i in (list['items']! as List).cast<Map>()) {
          if (i['slot'] == slot || i['mount'] != 'skin') continue;
          if (!((i['from']! as List).contains(player.name))) continue;
          final f =
              ((i['hemEnds'] as Map?)?['over'] as Map?)?['file'] ?? i['file'];
          others.add(await loadGltfModel(set.files[f]!, name: 'other'));
        }
        final exportScene = Scene(sky: _bg, fogNear: 50, fogFar: 90)
          ..root.add(body.node)
          ..root.add(piece.node);
        for (final o in others) {
          exportScene.root.add(o.node);
        }
        final bodyNodes = _named(body.node);
        final model = FacetModel.build(player.toSpec(), FacetLook.ps1);
        final c = await instantiateFacet(model);
        final stage = Character(
          'human',
          c.root,
          c.joints,
          c.rest,
          c.hipsY,
          liftRef: FacetCharacter.liftRef,
        );
        final stageScene = Scene(sky: _bg, fogNear: 50, fogFar: 90)
          ..root.add(c.root);
        final spec = player.toSpec();
        const fov = 26.0;
        final cam = Camera(yaw: 0.75, pitch: -0.12, fov: fov);
        final span = spec.height * 1.15;
        cam.position =
            Vector3(0, spec.height * 0.45, 0) -
            cam.forward * (span / 2 / math.tan(fov / 2 * math.pi / 180));
        final y = (_top + row * (_tile + _gap)).toDouble();
        _text(canvas, what, 0, y + _tile / 2 - 8, _left - 4.0, 14);
        for (final (k, (id, t)) in _moments.indexed) {
          final x = (_left + k * (pairW + _pairGap)).toDouble();
          restPose(stage);
          buildClip(gearMove(moveById(id)!, loadout: loadout), stage).apply(t);
          updateSkins(c.root);
          final a = await r.renderImage(
            stageScene,
            cam,
            look,
            width: _tile,
            height: _tile,
          );
          body.animations[id]!.apply(t);
          // (The body's clip on every piece's skeleton too: the same
          // joints by name, as when bound to the body's.)
          for (final m in [piece, ...others]) {
            for (final e in _named(m.node).entries) {
              final from = bodyNodes[e.key];
              if (from == null || e.value == m.node) continue;
              e.value
                ..position = from.position.clone()
                ..rotation = from.rotation.clone()
                ..scale = from.scale.clone();
            }
          }
          piece.animations[id]?.apply(t);
          final b = await r.renderImage(
            exportScene,
            cam,
            look,
            width: _tile,
            height: _tile,
          );
          canvas
            ..drawImage(a, ui.Offset(x, y), ui.Paint())
            ..drawImage(b, ui.Offset(x + _tile + _gap, y), ui.Paint());
        }
        c.dispose();
      }
      final out = await rec.endRecording().toImage(w, ht);
      final png = await out.toByteData(format: ui.ImageByteFormat.png);
      final file = File('$_out/equip_cloth_${base.body}.png')
        ..writeAsBytesSync(png!.buffer.asUint8List());
      // ignore: avoid_print
      print(file.path);
    }
  }, timeout: const Timeout(Duration(minutes: 40)));
}
