// The pictures in the Room Creator's school frames, made in our own
// creators and kept small as packages/room_kit/lib/src/
// school_pictures.g.dart: four busts of the ready-made cast (tall
// frames), four of Vista's landscapes (wide), four of our items (small)
// and four of our monsters (round), each on a painted backdrop and taken
// down to 40 colours.
//
//   flutter test --enable-impeller --enable-flutter-gpu \
//     tool/school_pictures_test.dart [--dart-define=OUT=/some/dir]
//
// OUT: a sheet of them there, and the kept file left as it is.
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:character_creator/src/icons.dart';
import 'package:character_creator/src/monsters/monster_pictures.dart';
import 'package:character_creator/src/portraits.dart';
import 'package:character_kit/facet.dart';
import 'package:engine3d/engine3d.dart';
import 'package:engine3d/gpu.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:item_kit/item_kit.dart';
import 'package:landscape/landscape.dart';
import 'package:monster_kit/monster_kit.dart';
import 'package:pixel_kit/pixel_kit.dart'
    show medianCut, Palette, reduceToPalette;

const _out = String.fromEnvironment('OUT');
const _file = '../../packages/room_kit/lib/src/school_pictures.g.dart';

typedef _Pic = ({int w, int h, Uint32List px});

Future<_Pic> _pixels(ui.Image i) async {
  final b = (await i.toByteData(format: ui.ImageByteFormat.rawStraightRgba))!;
  final px = Uint32List(i.width * i.height);
  for (var k = 0; k < px.length; k++) {
    px[k] =
        b.getUint8(k * 4 + 3) << 24 |
        b.getUint8(k * 4) << 16 |
        b.getUint8(k * 4 + 1) << 8 |
        b.getUint8(k * 4 + 2);
  }
  return (w: i.width, h: i.height, px: px);
}

/// [p] in the middle of a clear square [size] across (a round frame cuts
/// the corners).
_Pic _margin(_Pic p, int size) {
  final out = Uint32List(size * size), at = (size - p.w) ~/ 2;
  for (var y = 0; y < p.h; y++) {
    out.setRange(
      (y + at) * size + at,
      (y + at) * size + at + p.w,
      p.px,
      y * p.w,
    );
  }
  return (w: size, h: size, px: out);
}

int _mix(int a, int b, double t) {
  int ch(int s) {
    final x = (a >> s) & 0xFF, y = (b >> s) & 0xFF;
    return (x + (y - x) * t).round().clamp(0, 255) << s;
  }

  return 0xFF000000 | ch(16) | ch(8) | ch(0);
}

/// [p] (drawn four times as big) at [w] x [h] on a backdrop: [mid] glowing
/// behind the sitter, [edge] at the corners, in loose brush dabs.
Uint32List _paint(_Pic p, int w, int h, int mid, int edge) {
  final f = p.w ~/ w, out = Uint32List(w * h);
  for (var y = 0; y < h; y++) {
    for (var x = 0; x < w; x++) {
      final dab = math.sin((x + y * 0.6) * 0.5) * math.cos((y - x * 0.4) * 0.4);
      final dx = x / w - 0.5, dy = y / h - 0.42;
      final far = math.sqrt(dx * dx + dy * dy) * 1.7 + dab * 0.09;
      final back = _mix(mid, edge, far.clamp(0.0, 1.0));
      var r = 0.0, g = 0.0, b = 0.0, a = 0.0;
      for (var j = 0; j < f; j++) {
        for (var i = 0; i < f; i++) {
          final c = p.px[(y * f + j) * p.w + x * f + i];
          final k = (c >> 24 & 255) / 255;
          a += k;
          r += (c >> 16 & 255) * k;
          g += (c >> 8 & 255) * k;
          b += (c & 255) * k;
        }
      }
      if (a == 0) {
        out[y * w + x] = back;
        continue;
      }
      final c =
          0xFF000000 |
          (r / a).round() << 16 |
          (g / a).round() << 8 |
          (b / a).round();
      out[y * w + x] = _mix(back, c, a / (f * f));
    }
  }
  return out;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(GpuRenderer.prepare);

  test('the school frames\' pictures', () async {
    final made = <String, (int, int, Uint32List)>{};

    // Busts of the cast.
    const cast = [
      ('Root', null, 0xFFE8A050, 0xFF4C2440),
      ('Crystal', Mood.smug, 0xFF58B8B8, 0xFF1C2C54),
      ('Cream', Mood.joy, 0xFFD878A8, 0xFF402458),
      ('Midnight', Mood.determination, 0xFFA8B850, 0xFF1C3C38),
    ];
    for (final (i, (name, mood, mid, edge)) in cast.indexed) {
      final d = castDesigns.firstWhere((d) => d.name == name);
      final rig = await PortraitRig.build(d, FacetLook.clean);
      await rig.setMood(mood);
      final img = await rig.shot(bust: true, w: 54 * 4, h: 72 * 4);
      made['tall$i'] = (54, 72, _paint(await _pixels(img), 54, 72, mid, edge));
      img.dispose();
      rig.dispose();
    }

    // Beasts.
    const beasts = [
      ('cat', 0xFFE89858, 0xFF502848),
      ('bat', 0xFF9888D8, 0xFF241C48),
      ('slime', 0xFFF0B8D0, 0xFF703868),
      ('mushroom', 0xFF78C8A8, 0xFF1C4448),
    ];
    for (final (i, (type, mid, edge)) in beasts.indexed) {
      final d = MonsterKit.of(type)!.presets.first;
      final img = await monsterImage(
        buildMonsterModel(d, FacetLook.clean),
        'picture',
        size: 38 * 4,
      );
      made['round$i'] = (
        48,
        48,
        _paint(_margin(await _pixels(img), 48 * 4), 48, 48, mid, edge),
      );
      img.dispose();
    }

    // Things.
    const things = [
      ('potion', 0xFFF0C060, 0xFF683848),
      ('gem', 0xFF6880C8, 0xFF1C1C48),
      ('orb', 0xFFE888A8, 0xFF3C2058),
      ('mushroom', 0xFF90C078, 0xFF24403C),
    ];
    for (final (i, (family, mid, edge)) in things.indexed) {
      final png = await itemIconPng(
        buildItemModel(ItemKit.startOf(family), FacetLook.clean),
        FacetLook.clean.render,
        size: 48 * 4,
      );
      final img = (await (await ui.instantiateImageCodec(
        png,
      )).getNextFrame()).image;
      made['square$i'] = (
        48,
        48,
        _paint(await _pixels(img), 48, 48, mid, edge),
      );
      img.dispose();
    }

    // Landscapes: from a little way over the ground at the edge, looking
    // across the middle.
    final lands = [
      (presets['islands']!.$2, 0.4, 16.0),
      (
        presets['alps']!.$2.copyWith(time: 17.5, seaLevel: 0.4, seed: 7),
        2.2,
        9.0,
      ),
      (presets['alps']!.$2.copyWith(time: 10), 3.6, 12.0),
      (presets['canyon']!.$2, 5.1, 12.0),
    ];
    for (final (i, (s, turn, up)) in lands.indexed) {
      final world = await VistaWorld.build(s, generate(s), detail: 193);
      final cam = Camera(yaw: turn, pitch: -0.06, fov: 42);
      const from = LandSettings.worldSize * 0.36;
      final at = cam.forward * -from;
      cam.position = Vector3(at.x, world.groundAt(at.x, at.z) + up, at.z);
      world.follow(cam);
      final img = await renderPicture(
        GpuRenderer(),
        world.scene,
        cam,
        RenderOptions.clean.copyWith(drawDistance: 500),
        112 * 4,
        63 * 4,
      );
      made['wide$i'] = (112, 63, _paint(await _pixels(img), 112, 63, 0, 0));
      img.dispose();
    }

    final b = StringBuffer(
      '/// The pictures in the school frames (school_art.dart): each its '
      'size, its\n/// colours and one byte a dot, packed. Written by '
      "the Character Creator's\n/// tool/school_pictures_test.dart.\n"
      'library;\n\n'
      'const schoolPictures = <String, (int, int, List<int>, String)>{\n',
    );
    final sheet = Uint32List(4 * 120 * 4 * 76);
    final rows = ['tall', 'wide', 'square', 'round'];
    for (final e in made.entries) {
      final (w, h, px) = e.value;
      final pal = Palette('p', medianCut(px, 40));
      final low = reduceToPalette(px, w, pal, dither: true, strength: 10);
      final colours = low.toSet().toList()..sort();
      final data = base64Encode(
        zlib.encode([for (final c in low) colours.indexOf(c)]),
      );
      b
        ..writeln("  '${e.key}': (")
        ..writeln('    $w,')
        ..writeln('    $h,')
        ..writeln('    [')
        ..writeln(
          [
            for (final c in colours)
              '      0x${c.toRadixString(16).toUpperCase()},',
          ].join('\n'),
        )
        ..writeln('    ],')
        ..writeln("    '$data',")
        ..writeln('  ),');
      final n = e.key.length - 1;
      final row = rows.indexOf(e.key.substring(0, n));
      final col = int.parse(e.key.substring(n));
      for (var y = 0; y < h; y++) {
        for (var x = 0; x < w; x++) {
          sheet[(row * 76 + y) * 480 + col * 120 + x] = low[y * w + x];
        }
      }
    }
    b.writeln('};');
    if (_out.isEmpty) {
      File(_file).writeAsStringSync('$b');
    } else {
      File('$_out/school_pictures.png')
        ..parent.createSync(recursive: true)
        ..writeAsBytesSync(argbToPng(sheet, 480, 304));
    }
  }, timeout: const Timeout(Duration(minutes: 10)));
}
