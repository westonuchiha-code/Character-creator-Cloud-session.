// A light that is off, in the room's .glb, looks as the Room Creator
// draws it (EXPORTS.md, Room .glb, "Glow"). The Creator lights an off
// light's glow parts (the `dim` surface: darker, lit by the room's
// light); a glow part's COLOR_0 cannot be both lit and unlit, so the file
// carries each glow part twice: `<name>` (lit up, shown in the states it
// glows in) and `<name>_off` (the room's light baked in, shown in the
// others). Every object that glows, each state: the file exported once,
// switched by what it says alone, its glow parts against the Creator's.
// Outdoors at dusk, the whole object: the file bakes the light the
// Creator lights it with there (outdoorLight: dimmer, cooler).
//
//   OUT=/some/dir writes glow_off_sheet.png (Creator | file, per state).
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:engine3d/engine3d.dart';
import 'package:engine3d/flush_check.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';

const _size = 96;
const _bg = 0xFF808080;

/// [root] with only its glow parts drawn: the nodes [keep] says yes to
/// and what is under them.
void _onlyGlow(Node root, bool Function(Node n) keep) {
  void walk(Node n, bool inside) {
    final k = inside || keep(n);
    // (Its own shape only: lights can hang under it, a ride's arms.)
    if (!k) n.mesh = null;
    for (final c in n.children) {
      walk(c, k);
    }
  }

  walk(root, false);
}

Node? _find(Node n, bool Function(Node) test) {
  if (test(n)) return n;
  for (final c in n.children) {
    if (_find(c, test) case final f?) return f;
  }
  return null;
}

Future<Uint8List> _shot(Node obj, Camera cam, (int, int) light) async {
  final scene = Scene(
    sky: _bg,
    ambient: light.$1,
    sunDirection: roomSunDirection.clone(),
    sunColor: light.$2,
  )..root.add(obj);
  final img = await Renderer().renderImage(
    scene,
    cam,
    const RenderOptions(fog: false, wobble: false),
    width: _size,
    height: _size,
  );
  final px = (await img.toByteData())!.buffer.asUint8List();
  img.dispose();
  return px;
}

const _out = String.fromEnvironment('OUT');

/// Every light in [room], each state: the Creator against the file (its
/// glow parts only, or the [whole] object), lit as the Creator lights
/// [room]. The sheet's rows.
Future<List<(String, List<(String, Uint8List, Uint8List)>)>> _check(
  RoomDesign room, {
  bool whole = false,
}) async {
  final light = outdoorLight(room);
  final rows = <(String, List<(String, Uint8List, Uint8List)>)>[];
  var lights = 0;
  final skipped = <String>[];
  {
    for (final t in roomObjects) {
      final states = t.tags.states;
      if (!states.any(PlacedObject.glows)) continue;
      // (Every light, a big one in a room it fits, a wall one on the back
      // wall: none is left out.)
      final fits = room.copyWith(
        width: math.max(room.width, t.w + 6),
        depth: math.max(room.depth, t.d + 6),
      );
      final placed =
          placeObject(fits, t.id, 3, 3, 0, id: 'o').$1 ??
          placeObject(fits, t.id, 3, 0, 0, id: 'o').$1;
      if (placed == null) {
        skipped.add(t.id);
        continue;
      }
      // The file, exported once as the object starts.
      final glb = exportRoomGlb(placed);
      final json = glbJson(glb);
      final sw =
          (((json['nodes'] as List).cast<Map>().firstWhere(
                    (n) => n['name'] == 'obj_o',
                  )['extras']
                  as Map)['switch']
              as Map?) ??
          const {};
      final glowIn = ((sw['glowIn'] as List?) ?? const []).cast<String>();
      final names = {
        for (final n in (json['nodes'] as List).cast<Map>())
          if ((n['extras'] as Map?)?['glow'] == true) n['name'] as String,
      };
      // (Parts of one state only, a fire's flames: `shownIn` names the
      // states their node is shown in.)
      final shownIn = {
        for (final n in (json['nodes'] as List).cast<Map>())
          if ((n['extras'] as Map?)?['shownIn'] case final List l)
            n['name'] as String: l.cast<String>(),
      };
      // (Its halo is drawn only while it glows.)
      final halos = {
        for (final n in (json['nodes'] as List).cast<Map>())
          if ((n['extras'] as Map?)?['halo'] == true) n['name'] as String,
      };
      if (names.isEmpty) continue;
      lights++;
      final shots = <(String, Uint8List, Uint8List)>[];
      for (final state in states) {
        final why = '${t.id} $state';
        final lit = glowIn.contains(state);
        // The Creator, in that state.
        final d = placed.withObject(placed.object('o')!.withValue(state));
        final view = await instantiateRoom(buildRoomModel(d));
        final live = view.root.find('obj_o')!;
        if (!whole) _onlyGlow(live, (n) => names.contains(n.name));
        // The file, switched: the glow nodes shown in the states they
        // glow in, their `_off` copies in the others.
        final file = (await loadGltfModel(glb, name: 'f')).node;
        final copies = <String>{};
        // (A ride's marquee bulb is lit as the pattern its extras carry
        // has it, here as the ride starts.)
        final marquee = t.tags.ride?.lights;
        void flip(Node n, [bool on = true]) {
          final bulb = RegExp(r'^o_bulb(\d+)_(\d+)$').firstMatch(n.name);
          if (marquee != null && bulb != null) {
            on = marquee.on(int.parse(bulb[1]!), int.parse(bulb[2]!), 0);
          }
          if (shownIn[n.name] case final only?) {
            n.visible = only.contains(state);
          }
          if (names.contains(n.name) || halos.contains(n.name)) {
            n.visible = lit && on;
          }
          if (n.name.endsWith('_off') &&
              names.contains(n.name.substring(0, n.name.length - 4))) {
            n.visible = !(lit && on);
            copies.add(n.name);
          }
          for (final c in n.children) {
            flip(c, on);
          }
        }

        flip(file);
        expect(copies.length, names.length, reason: '$why: a dark copy each');
        if (!whole) {
          _onlyGlow(
            file,
            (n) =>
                names.contains(n.name) ||
                (n.name.endsWith('_off') &&
                    names.contains(n.name.substring(0, n.name.length - 4))),
          );
        }
        final obj = _find(file, (n) => n.name == 'obj_o')!;
        final bounds = visibleBounds(live);
        if (bounds == null) {
          view.dispose();
          continue;
        }
        var worst = 0.0;
        for (final (yaw, pitch) in flushViews(turns: 4, pitches: [-0.3])) {
          final cam = flushCamera(bounds, yaw, pitch);
          final a = await _shot(live, cam, light),
              b = await _shot(obj, cam, light);
          // (The mean difference over what either draws.)
          var sum = 0, n = 0;
          for (var i = 0; i < a.length; i += 4) {
            final bgA = a[i] == 0x80 && a[i + 1] == 0x80 && a[i + 2] == 0x80;
            final bgB = b[i] == 0x80 && b[i + 1] == 0x80 && b[i + 2] == 0x80;
            if (bgA && bgB) continue;
            n++;
            for (var c = 0; c < 3; c++) {
              sum += (a[i + c] - b[i + c]).abs();
            }
          }
          if (n > 0) worst = worst > sum / n / 3 ? worst : sum / n / 3;
          if (yaw == 0) shots.add((state, a, b));
        }
        // ignore: avoid_print
        if (_out.isNotEmpty) print('$why: ${worst.toStringAsFixed(1)}');
        expect(worst, lessThan(4), reason: '$why: mean difference $worst');
        view.dispose();
      }
      rows.add((t.id, shots));
    }
    expect(lights, greaterThan(5));
    // (Outdoors has no ceiling or wall to hang these on.)
    expect(
      skipped,
      room.outdoor
          ? ['skPendant', 'grLights', 'lgSwitch', 'dwWallLever', 'dwTorch']
          : isEmpty,
    );
  }
  return rows;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('every light, on and off: the file as the Creator draws it', () async {
    final rows = await _check(
      const RoomDesign(name: 'x', width: 12, depth: 12),
    );
    if (_out.isNotEmpty) await _sheet(rows, _out, 'glow_off_sheet.png');
  }, timeout: const Timeout(Duration(minutes: 30)));

  test('outdoors at dusk: every light, the whole object', () async {
    const dusk = RoomDesign(
      name: 'x',
      width: 12,
      depth: 12,
      outdoor: true,
      sky: 0xFF2C3466,
    );
    // (Dusk: the Creator's light is not the indoor one.)
    expect(outdoorLight(dusk), isNot((roomAmbient, roomSunColour)));
    final rows = await _check(dusk, whole: true);
    if (_out.isNotEmpty) await _sheet(rows, _out, 'glow_dusk_sheet.png');
  }, timeout: const Timeout(Duration(minutes: 30)));
}

/// Creator | file for each state, a row a light.
Future<void> _sheet(
  List<(String, List<(String, Uint8List, Uint8List)>)> rows,
  String out,
  String name,
) async {
  final l = FontLoader('Inter');
  final f = File('/usr/share/fonts/opentype/inter/Inter-Regular.otf');
  if (f.existsSync()) {
    l.addFont(Future.value(ByteData.sublistView(f.readAsBytesSync())));
  }
  await l.load();
  final cols = rows.fold(0, (m, r) => r.$2.length > m ? r.$2.length : m);
  final w = 160 + cols * 2 * (_size + 2), h = rows.length * (_size + 16);
  final rec = ui.PictureRecorder();
  final c = ui.Canvas(rec)
    ..drawRect(
      ui.Rect.fromLTWH(0, 0, w.toDouble(), h.toDouble()),
      ui.Paint()..color = const ui.Color(0xFF303036),
    );
  for (final (r, (id, shots)) in rows.indexed) {
    final y = r * (_size + 16) + 14.0;
    final pb =
        ui.ParagraphBuilder(
            ui.ParagraphStyle(fontFamily: 'Inter', fontSize: 11),
          )
          ..pushStyle(ui.TextStyle(color: const ui.Color(0xFFFFFFFF)))
          ..addText(id);
    c.drawParagraph(
      pb.build()..layout(const ui.ParagraphConstraints(width: 150)),
      ui.Offset(4, y + _size / 2),
    );
    for (final (k, (state, a, b)) in shots.indexed) {
      for (final (j, px) in [a, b].indexed) {
        final buf = await ui.ImmutableBuffer.fromUint8List(px);
        final desc = ui.ImageDescriptor.raw(
          buf,
          width: _size,
          height: _size,
          pixelFormat: ui.PixelFormat.rgba8888,
        );
        final img =
            (await (await desc.instantiateCodec()).getNextFrame()).image;
        final x = 160.0 + (k * 2 + j) * (_size + 2);
        c.drawImage(img, ui.Offset(x, y), ui.Paint());
        final lb =
            ui.ParagraphBuilder(
                ui.ParagraphStyle(fontFamily: 'Inter', fontSize: 9),
              )
              ..pushStyle(ui.TextStyle(color: const ui.Color(0xFFCCCCCC)))
              ..addText('$state: ${j == 0 ? 'Creator' : 'file'}');
        c.drawParagraph(
          lb.build()..layout(const ui.ParagraphConstraints(width: 96)),
          ui.Offset(x, y - 12),
        );
      }
    }
  }
  final img = await rec.endRecording().toImage(w, h);
  final png = await img.toByteData(format: ui.ImageByteFormat.png);
  Directory(out).createSync(recursive: true);
  File('$out/$name').writeAsBytesSync(png!.buffer.asUint8List());
}
