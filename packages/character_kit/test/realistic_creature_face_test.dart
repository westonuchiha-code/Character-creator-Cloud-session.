// The realistic faces' creature eyes and mouths: whole painted eyes
// (cat, serpent, lens implant, titanium implant) and whole painted
// mouths (vampire, shark, serpent, orc, steel teeth). A face without
// them is painted as it ever was, byte for byte; the names saved
// characters have still load; every eye and mouth of the face system
// has a painted one; the skin round a painted eye is the face's own,
// light to dark; and all of it is in the exported file.
import 'dart:convert';
import 'dart:typed_data';

import 'package:character_kit/facet.dart';
import 'package:character_kit/realistic.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;

import 'shown_bodies.dart';

const _m = RealisticSex.male, _f = RealisticSex.female;
const _n = RFaceArt.tile;

// Every picture and layer a face has, as one number.
String _digest(RFaceLook look, RealisticSex sex) {
  final p = RFacePainter.of(look, sex);
  var h = 0xcbf29ce484222325;
  void add(Uint8List b) {
    for (final v in b) {
      h = ((h ^ v) * 0x100000001b3) & 0x7fffffffffffffff;
    }
  }

  for (final (_, parts) in realisticFaceList(FaceSets.small, null, sex)) {
    add(p.picture(parts));
  }
  add(p.bare);
  add(p.browsLayer);
  add(p.atlas());
  add(p.atlas(half: true));
  for (final s in [RMouthSet.mouths, RMouthSet.en, RMouthSet.ja]) {
    add(p.atlas(mouths: s));
  }
  add(p.atlas(mouths: RMouthSet.mouths, half: true));
  return h.toRadixString(16);
}

// How many texels of [px] (RGBA, [side] square) in a part of it (given
// in a face tile's own texels, 160 a side) are [of].
int _count(
  Uint8List px,
  int x0,
  int y0,
  int x1,
  int y1,
  bool Function(int r, int g, int b) of, {
  int side = _n,
}) {
  var c = 0;
  final k = side / _n;
  for (var y = (y0 * k).floor(); y < (y1 * k).ceil(); y++) {
    for (var x = (x0 * k).floor(); x < (x1 * k).ceil(); x++) {
      final o = (y * side + x) * 4;
      if (of(px[o], px[o + 1], px[o + 2])) c++;
    }
  }
  return c;
}

int _max(int r, int g, int b) => r > g ? (r > b ? r : b) : (g > b ? g : b);
int _min(int r, int g, int b) => r < g ? (r < b ? r : b) : (g < b ? g : b);

// What only the painted eyes and mouths have.
bool _catGreen(int r, int g, int b) => g > 110 && g > r && g > 3 * b;
bool _serpentOrange(int r, int g, int b) =>
    r > 170 && g > 60 && g < 0.75 * r && b < 0.35 * r;
bool _lensRed(int r, int g, int b) => r > 140 && g < 0.45 * r && b < 0.45 * r;
bool _metal(int r, int g, int b) =>
    _min(r, g, b) > 105 && _max(r, g, b) - _min(r, g, b) < 34;
bool _bone(int r, int g, int b) =>
    r > 165 && g > 140 && b > 95 && r - b < 110 && g > 0.78 * r;
bool _steel(int r, int g, int b) =>
    b > 95 && b >= r && g >= r - 6 && _max(r, g, b) - _min(r, g, b) < 60;
bool _tongue(int r, int g, int b) => r > 120 && g < 0.6 * r && b < 0.7 * r;

// The eyes' and the mouths' places in a face tile (each eye's own, the
// titanium plate's beside the picture's right eye).
const _eyeL = (46, 62, 74, 86), _eyeR = (86, 62, 114, 86);
const _plate = (112, 58, 128, 92);
const _mouth = (52, 106, 108, 142);

int _in(
  (int, int, int, int) box,
  Uint8List px,
  bool Function(int, int, int) of,
) => _count(px, box.$1, box.$2, box.$3, box.$4, of);

const _rest = RFaceParts.rest;
const _angry = RFaceParts(eyeR: 4, eyeL: 4);
const _wide = RFaceParts(eyeR: 6, eyeL: 6);
const _blink = RFaceParts(eyeR: 12, eyeL: 12);
const _open = RFaceParts(mouthSet: RMouthSet.mouths, mouth: 6);
const _grin = RFaceParts(mouthSet: RMouthSet.mouths, mouth: 2);
const _gritted = RFaceParts(mouthSet: RMouthSet.mouths, mouth: 5);

class _Glb {
  _Glb(Uint8List glb) {
    final d = ByteData.sublistView(glb);
    final len = d.getUint32(12, Endian.little);
    json = jsonDecode(
      utf8.decode(glb.sublist(20, 20 + len)),
    ) as Map<String, Object?>;
    bin = Uint8List.sublistView(glb, 20 + len + 8);
  }
  late final Map<String, Object?> json;
  late final Uint8List bin;

  Map get faces => (json['extras']! as Map)['faces'] as Map;

  /// Face picture [name] as the file has it: RGBA, and its side.
  (Uint8List, int) face(String name) {
    final texture = (faces['textures'] as Map)[name] as int;
    final image =
        ((json['textures']! as List)[texture] as Map)['source'] as int;
    final v =
        (json['bufferViews']! as List)[((json['images']! as List)[image]
                    as Map)['bufferView']
                as int]
            as Map;
    final at = v['byteOffset'] as int? ?? 0;
    final p = img
        .decodePng(
          Uint8List.sublistView(bin, at, at + (v['byteLength'] as int)),
        )!
        .convert(numChannels: 4);
    return (p.getBytes(order: img.ChannelOrder.rgba), p.width);
  }
}

void main() {
  test('a face without them is painted as it ever was, byte for byte', () {
    // (The numbers are of the pictures as they were before the painted
    // eyes and mouths came: every face picture and every layer of a
    // man's and a woman's own head, a dark head, a bare face, a head
    // with its tone and parts changed and a beard, and the irises and
    // robot eyes that are not painted ones.)
    // (Since then picked lips keep their own colour and no beard hair
    // lies on a tongue: 'bare' and 'changed' are of that.)
    final looks = <(String, RFaceLook, RealisticSex, String)>[
      ('man', RFaceLook.man, _m, 'c1a9319140e744b'),
      ('woman', RFaceLook.woman, _f, '6ac555141cce5fc6'),
      ('dark', const RFaceLook(head: 21), _m, '10526c1b9011d01a'),
      (
        'bare',
        const RFaceLook(face: 12, shape: 3, age: 0.6),
        _f,
        '2657811adff1fbbb',
      ),
      (
        'changed',
        const RFaceLook(
          head: 25,
          tone: 30,
          eyes: 7,
          lips: 9,
          nose: 3,
          brows: 2, //
          beard: RBeard.goatee,
          moustache: true,
        ),
        _m,
        '3dc2a78510ad09eb',
      ),
      (
        'goat',
        const RFaceLook(head: 20, iris: RIris.goat),
        _m,
        '405150857127bf93',
      ),
      (
        'android',
        const RFaceLook(head: 0, iris: RIris.android),
        _f,
        '54e415306f202634',
      ),
    ];
    for (final (name, look, sex, was) in looks) {
      expect(_digest(look, sex), was, reason: name);
    }
  }, timeout: const Timeout(Duration(minutes: 10)));

  test('the names saved characters have still load', () {
    // Every iris and every set of teeth a file could name before.
    const irises = [
      'cat', 'goat', 'frog', 'snake', 'dragon', 'owl', 'octopus', 'lizard', //
      'undead', 'demon', 'glowing', 'robot', 'targeting', 'hypnotic', 'star',
      'twin', 'camera', 'android', 'screen',
    ];
    for (final (i, name) in irises.indexed) {
      final iris = RIris.of(name);
      expect(iris, isNotNull, reason: name);
      // (Its place in the irises' own sheet is the same.)
      expect(iris!.index, i, reason: name);
      final look = RFaceLook.fromJson({'head': 20, 'iris': name});
      expect(look.iris, iris);
      expect(RFaceLook.fromJson(look.toJson()), look);
    }
    for (final name in ['vampire', 'shark', 'serpent', 'orc', 'robot']) {
      final look = RFaceLook.fromJson({'head': 20, 'teeth': name});
      expect(look.teeth, RTeeth.values.byName(name));
      expect(RFaceLook.fromJson(look.toJson()), look);
    }
    // The cat's and the serpent's eyes and the lens are the painted ones
    // now, the titanium implant is new; the other robot eyes are the
    // metal ones they were.
    expect(RIris.cat.painted, 0);
    expect(RIris.snake.painted, 1);
    expect(RIris.camera.painted, 2);
    expect(RIris.titanium.painted, 3);
    expect(RIris.camera.machine, isNull);
    expect(RIris.android.machine, 1);
    expect(RIris.screen.machine, 2);
    expect(RIris.values.where((i) => i.painted != null).length, 4);
    final ti = RFaceLook.fromJson({'head': 0, 'iris': 'titanium'});
    expect(ti.iris, RIris.titanium);
    expect(RFaceLook.fromJson(ti.toJson()), ti);
  });

  test('each painted eye is its own, in every way the eyes are held', () {
    for (final sex in [_m, _f]) {
      final head = sex == _m ? RFaceLook.man : RFaceLook.woman;
      final plain = RFacePainter.of(head, sex);
      for (final iris in RIris.values.where((i) => i.painted != null)) {
        final p = RFacePainter.of(head.copyWith(iris: () => iris), sex);
        final why = '${iris.name} ${sex.name}';
        final rest = p.picture(_rest), angry = p.picture(_angry);
        final wide = p.picture(_wide), blink = p.picture(_blink);
        // Not the plain face's eyes, and each way of holding them its
        // own picture.
        expect(rest, isNot(plain.picture(_rest)), reason: why);
        expect({rest, angry, wide, blink}.length, 4, reason: why);
        final mark = switch (iris) {
          RIris.cat => _catGreen,
          RIris.snake => _serpentOrange,
          RIris.camera => _lensRed,
          _ => _metal,
        };
        for (final (name, px) in [
          ('rest', rest),
          ('angry', angry),
          ('wide', wide),
        ]) {
          if (iris == RIris.titanium) {
            // The plate beside the picture's right eye only.
            expect(
              _in(_plate, px, mark),
              greaterThan(20),
              reason: '$why $name',
            );
            expect(_in(_eyeL, px, mark), lessThan(6), reason: '$why $name');
          } else {
            // (A lens's red light is a few texels, an iris many.)
            final least = iris == RIris.camera ? 2 : 12;
            expect(
              _in(_eyeL, px, mark),
              greaterThan(least),
              reason: '$why $name',
            );
            expect(
              _in(_eyeR, px, mark),
              greaterThan(least),
              reason: '$why $name',
            );
          }
          // (The plain face has none of it.)
          final own = plain.picture(
            name == 'rest' ? _rest : (name == 'angry' ? _angry : _wide),
          );
          expect(
            _in(iris == RIris.titanium ? _plate : _eyeL, own, mark),
            lessThan(iris == RIris.titanium ? 8 : 2),
            reason: '$why $name plain',
          );
        }
        // Shut, there is no iris and no lens to see; the plate stays.
        if (iris == RIris.titanium) {
          expect(_in(_plate, blink, mark), greaterThan(20), reason: why);
        } else {
          expect(_in(_eyeL, blink, mark), 0, reason: why);
          expect(_in(_eyeR, blink, mark), 0, reason: why);
        }
        // A lens has its steel ring round the red.
        if (iris == RIris.camera) {
          expect(_in(_eyeL, wide, _metal), greaterThan(6), reason: why);
        }
        // A wide eye shows more of the iris than one at rest, an angry
        // or a half shut one less.
        if (iris == RIris.cat || iris == RIris.snake) {
          final half = p.picture(const RFaceParts(eyeR: 13, eyeL: 13));
          int both(Uint8List px) => _in(_eyeL, px, mark) + _in(_eyeR, px, mark);
          expect(both(wide), greaterThan(both(rest)), reason: why);
          expect(both(half), lessThan(both(rest)), reason: why);
          expect(both(half), greaterThan(0), reason: why);
        }
        // A wink: one eye shut, the other as it was (each half of the
        // face has its own eye).
        final wink = p.picture(const RFaceParts(eyeR: 12, eyeL: 0));
        for (var y = 50; y < 96; y++) {
          for (var x = 30; x < 130; x++) {
            final o = (y * _n + x) * 4;
            final from = x < 80 ? blink : rest;
            expect(wink[o], from[o], reason: '$why wink $x $y');
          }
        }
        // Every one of the sixteen eyes, and halfway to each, is a
        // painted pair: nothing of them outside the eyes' own part of
        // the face, and never the plain face's eyes.
        for (var i = 0; i < 16; i++) {
          for (final half in [false, true]) {
            final parts = RFaceParts(eyeR: i, eyeL: i, eyesHalf: half);
            final px = p.picture(parts), own = plain.picture(parts);
            var inside = 0;
            for (var k = 0; k < _n * _n; k++) {
              final x = k % _n, y = k ~/ _n;
              final same =
                  px[k * 4] == own[k * 4] &&
                  px[k * 4 + 1] == own[k * 4 + 1] &&
                  px[k * 4 + 2] == own[k * 4 + 2];
              if (x >= 30 && x < 130 && y >= 36 && y < 96) {
                if (!same) inside++;
              } else {
                expect(same, isTrue, reason: '$why eyes $i $half at $x $y');
              }
            }
            expect(inside, greaterThan(200), reason: '$why eyes $i $half');
          }
        }
      }
    }
  }, timeout: const Timeout(Duration(minutes: 10)));

  test('each painted mouth is its own, in every shape a mouth has', () {
    // (The approved man and woman, and a dark man and woman: on a dark
    // skin nothing but a tooth is the colour of bone.)
    for (final (sex, n) in [(_m, 20), (_f, 0), (_m, 21), (_f, 10)]) {
      final head = RFaceLook(head: n);
      final darkSkin = n == 21 || n == 10;
      final plain = RFacePainter.of(head, sex);
      for (final teeth in RTeeth.values) {
        final p = RFacePainter.of(head.copyWith(teeth: () => teeth), sex);
        final why = '${teeth.name} ${sex.name} $n';
        final shut = p.picture(_rest), grin = p.picture(_grin);
        final gritted = p.picture(_gritted), open = p.picture(_open);
        expect({shut, grin, gritted, open}.length, 4, reason: why);
        // Shut, a mouth shows no teeth: it is the face's own, byte for
        // byte. An orc's has its tusks.
        expect(
          _same(shut, plain.picture(_rest)),
          teeth != RTeeth.orc,
          reason: why,
        );
        final tooth = teeth == RTeeth.robot ? _steel : _bone;
        // Its teeth show wherever a mouth shows teeth, and are the
        // painted ones: bone tusks and fangs, or steel.
        if (darkSkin) {
          for (final (name, px) in [
            ('grin', grin),
            ('gritted', gritted),
            ('open', open),
          ]) {
            expect(
              _in(_mouth, px, tooth),
              greaterThan(teeth == RTeeth.serpent ? 2 : 8),
              reason: '$why $name',
            );
          }
          // (Shut, an orc's tusks stand up from between its lips, big
          // enough to be told: more of them than the plain face has
          // of anything so light there.)
          if (teeth == RTeeth.orc) {
            expect(
              _count(shut, 56, 104, 104, 123, _bone),
              greaterThan(
                _count(plain.picture(_rest), 56, 104, 104, 123, _bone) + 30,
              ),
              reason: why,
            );
          }
        }
        if (teeth == RTeeth.robot) {
          // (No plain mouth has steel in it.)
          expect(_in(_mouth, plain.picture(_grin), _steel), lessThan(4));
        }
        // An orc's tusks are lighter than the skin they stand on, on
        // any skin.
        if (teeth == RTeeth.orc) {
          final own = plain.picture(_rest);
          var lighter = 0;
          for (var y = 104; y < 123; y++) {
            for (var x = 56; x < 104; x++) {
              final o = (y * _n + x) * 4;
              if (shut[o + 1] > own[o + 1] + 12) lighter++;
            }
          }
          expect(lighter, greaterThan(30), reason: why);
        }
        if (teeth == RTeeth.serpent) {
          expect(_in(_mouth, open, _tongue), greaterThan(3), reason: why);
        }
        // Every mouth the face system can ask for is one of the three
        // painted ones (grin, gritted, open) or, shut, the face's own
        // as it is held then (a smile, a frown, a kiss: byte for byte
        // the plain face's; an orc's with its tusks, and nothing else
        // other), and nothing of it is outside the mouth's own part of
        // the face.
        final three = [grin, gritted, open];
        int which(RFaceParts parts) {
          final px = p.picture(parts), own = plain.picture(parts);
          final painted = three.indexWhere((f) => _same(f, px));
          if (painted >= 0) return painted;
          if (teeth != RTeeth.orc) {
            expect(_same(px, own), isTrue, reason: '$why ${parts.key}');
            return 3;
          }
          var tusks = 0;
          for (var k = 0; k < _n * _n; k++) {
            if (px[k * 4] == own[k * 4] &&
                px[k * 4 + 1] == own[k * 4 + 1] &&
                px[k * 4 + 2] == own[k * 4 + 2]) {
              continue;
            }
            final x = k % _n, y = k ~/ _n;
            expect(
              x >= 56 && x < 104 && y >= 104 && y < 124,
              isTrue,
              reason: '$why ${parts.key} at $x $y',
            );
            tusks++;
          }
          expect(tusks, greaterThan(30), reason: '$why ${parts.key}');
          return 3;
        }

        var seen = <int>{};
        for (final m in MouthShape.values) {
          final parts = RFaceParts.of(FaceState(mouth: m, mouthOpen: 0.5));
          seen.add(
            which(RFaceParts(mouthSet: parts.mouthSet, mouth: parts.mouth)),
          );
        }
        expect(seen.length, 4, reason: why);
        for (final set in [RMouthSet.mouths, RMouthSet.en, RMouthSet.ja]) {
          seen = <int>{};
          final shuts = <int>{};
          for (var i = 0; i < 16; i++) {
            final parts = RFaceParts(mouthSet: set, mouth: i);
            final px = p.picture(parts), own = plain.picture(parts);
            final w = which(parts);
            seen.add(w);
            if (w == 3) shuts.add(Object.hashAll(px));
            for (var k = 0; k < _n * _n; k++) {
              final x = k % _n, y = k ~/ _n;
              if (x >= 48 && x < 112 && y >= 104 && y < 144) continue;
              expect(px[k * 4], own[k * 4], reason: '$why $i at $x $y');
            }
          }
          // (Speech is told by all four: the mouth moves.)
          expect(seen.length, 4, reason: '$why ${set.name}');
          // (And the shut ones keep their own shapes: not one mouth for
          // all of them.)
          expect(shuts.length, greaterThan(1), reason: '$why ${set.name}');
        }
        // Halfway to an open mouth is that mouth half open: less of
        // the face is other than with the mouth shut.
        int other(Uint8List px) {
          var c = 0;
          for (var k = 0; k < _n * _n; k++) {
            if (px[k * 4] != shut[k * 4] || px[k * 4 + 1] != shut[k * 4 + 1]) {
              c++;
            }
          }
          return c;
        }

        final halfOpen = p.picture(
          const RFaceParts(
            mouthSet: RMouthSet.mouths,
            mouth: 6,
            mouthHalf: true,
          ),
        );
        expect(other(halfOpen), greaterThan(60), reason: why);
        expect(other(halfOpen), lessThan(other(open) - 40), reason: why);
      }
    }
  }, timeout: const Timeout(Duration(minutes: 10)));

  test('the skin round a painted eye is the face\'s own, light to dark', () {
    // Whole heads and bare faces, both sexes, the fairest to the
    // darkest skins.
    final looks = <(RFaceLook, RealisticSex)>[
      (RFaceLook.man, _m),
      (RFaceLook.woman, _f),
      (const RFaceLook(head: 21), _m),
      (const RFaceLook(head: 10), _f),
      (const RFaceLook(head: 32), _m),
      (const RFaceLook(head: 4), _f),
      for (final tone in [0, 13, 27, 40]) ...[
        (RFaceLook(face: 5, tone: tone), _f),
        (RFaceLook(face: 30, tone: tone, shape: 24), _m),
      ],
    ];
    for (final (look, sex) in looks) {
      final plain = RFacePainter.of(look, sex);
      // (The face with no eyes on it: the skin as it is there.)
      final bare = Uint8List.fromList(plain.bare);
      for (final iris in RIris.values.where((i) => i.painted != null)) {
        final px = RFacePainter.of(
          look.copyWith(iris: () => iris),
          sex,
        ).picture(_blink);
        final (art, what) = RFaceArt.creatureEyes(
          iris.painted!,
          sex == _f,
          3,
          3,
        );
        final why = '${iris.name} ${sex.name} ${look.key}';
        // Where the painted skin fades out (below the brows, which are
        // drawn over it), the face is the bare face's: no edge of a
        // patch.
        var edge = 0.0, edges = 0, worst = 0;
        // Where it is wholly there, its skin is as light as the face's
        // own there: no lighter or darker a patch.
        var mine = 0.0, own = 0.0, skins = 0;
        for (var y = 68; y < 96; y++) {
          for (var x = 30; x < 130; x++) {
            final o = (y * _n + x) * 4;
            final a = art.px[o + 3], skin = what.px[o];
            if (a > 0.02 && a < 0.3) {
              for (var c = 0; c < 3; c++) {
                final d = (px[o + c] - bare[o + c]).abs();
                edge += d;
                if (d > worst) worst = d;
              }
              edges += 3;
            }
            if (a > 0.9 && skin > 0.95) {
              mine += 0.3 * px[o] + 0.59 * px[o + 1] + 0.11 * px[o + 2];
              own += 0.3 * bare[o] + 0.59 * bare[o + 1] + 0.11 * bare[o + 2];
              skins++;
            }
          }
        }
        expect(edges, greaterThan(300), reason: why);
        expect(skins, greaterThan(150), reason: why);
        expect(edge / edges, lessThan(2.5), reason: '$why edge');
        expect(worst, lessThan(16), reason: '$why worst edge');
        expect(mine / own, inInclusiveRange(0.93, 1.06), reason: '$why skin');
      }
    }
  }, timeout: const Timeout(Duration(minutes: 10)));

  test('a cat\'s and a serpent\'s iris take the eyes\' colour chosen', () {
    // (A face's eye colour is the colour of the eyes chosen for it.)
    for (final iris in [RIris.cat, RIris.snake]) {
      final mark = iris == RIris.cat ? _catGreen : _serpentOrange;
      final own = RFacePainter.of(RFaceLook(head: 20, iris: iris), _m);
      final seen = <String>{};
      for (final eyes in [3, 12, 20, 33]) {
        final look = RFaceLook(head: 20, iris: iris, eyes: eyes);
        final p = RFacePainter.of(look, _m);
        final px = Uint8List.fromList(p.picture(_wide));
        final was = own.picture(_wide);
        // The mean colour of what was the painted iris.
        var r = 0.0, g = 0.0, b = 0.0, n = 0;
        for (var y = 62; y < 86; y++) {
          for (var x = 46; x < 114; x++) {
            final o = (y * _n + x) * 4;
            if (!mark(was[o], was[o + 1], was[o + 2])) continue;
            r += px[o];
            g += px[o + 1];
            b += px[o + 2];
            n++;
          }
        }
        expect(n, greaterThan(30), reason: '${iris.name} $eyes');
        seen.add(
          '${(r / n / 24).round()} ${(g / n / 24).round()} '
          '${(b / n / 24).round()}',
        );
        // As bright as it is painted, and the slit still black in it.
        final light = 0.3 * r / n + 0.59 * g / n + 0.11 * b / n;
        expect(light, greaterThan(95), reason: '${iris.name} $eyes');
        expect(
          _in(_eyeL, px, (r, g, b) => r < 60 && g < 60 && b < 60),
          greaterThan(3),
          reason: '${iris.name} $eyes',
        );
      }
      // (Different eyes, different colours.)
      expect(seen.length, greaterThan(1), reason: iris.name);
    }
    // The titanium implant's other eye is the face's own colour.
    final a = RFacePainter.of(
      const RFaceLook(head: 20, iris: RIris.titanium, eyes: 3),
      _m,
    ).picture(_wide);
    final b = RFacePainter.of(
      const RFaceLook(head: 20, iris: RIris.titanium, eyes: 33),
      _m,
    ).picture(_wide);
    var changed = 0;
    for (var y = 62; y < 86; y++) {
      for (var x = 46; x < 74; x++) {
        final o = (y * _n + x) * 4;
        if (a[o] != b[o] || a[o + 1] != b[o + 1]) changed++;
      }
    }
    expect(changed, greaterThan(12));
  }, timeout: const Timeout(Duration(minutes: 10)));

  test('they are in the exported file, as painted', () {
    // (A file's face picture named [name] is [parts].)
    const names = {
      'face_neutral': _rest,
      'eyes_angry': _angry,
      'eyes_surprise': _wide,
      'face_blink': _blink,
      'eyes_closed': _blink,
      'mouth_shout': _open,
      'mouth_grin': _grin,
      'mouth_clench': _gritted,
    };
    final plainMan = _Glb(
      exportRealisticBody(
        RealisticDesign(name: 'Man', sex: _m, face: RFaceLook.man),
        picture: 256,
        fine: 1,
        faceSets: FaceSets.small,
      ).glb,
    );
    // (The approved man, the approved woman, and dark heads: on a dark
    // skin nothing but a tooth is the colour of bone.)
    for (final (iris, teeth, sex, head) in [
      (RIris.cat, RTeeth.vampire, _m, 20),
      (RIris.snake, RTeeth.serpent, _f, 0),
      (RIris.camera, RTeeth.robot, _m, 21),
      (RIris.titanium, RTeeth.shark, _f, 10),
      (RIris.cat, RTeeth.orc, _m, 21),
      (RIris.snake, RTeeth.vampire, _f, 10),
      (RIris.titanium, RTeeth.serpent, _m, 32),
    ]) {
      final look = RFaceLook(head: head, iris: iris, teeth: teeth);
      final d = RealisticDesign(name: 'X', sex: sex, face: look);
      final glb = exportRealisticBody(
        d,
        picture: 256,
        fine: 1,
        faceSets: FaceSets.small,
      ).glb;
      final g = _Glb(glb);
      final why = '${iris.name} ${teeth.name}';
      // The look is carried in the file.
      final back = realisticGlbDesign(glb)!;
      expect(back.face.iris, iris, reason: why);
      expect(back.face.teeth, teeth, reason: why);
      final p = RFacePainter.of(look, sex);
      final eyeMark = switch (iris) {
        RIris.cat => _catGreen,
        RIris.snake => _serpentOrange,
        RIris.camera => _lensRed,
        _ => _metal,
      };
      final eyeBox = iris == RIris.titanium ? _plate : _eyeR;
      names.forEach((name, parts) {
        final (px, side) = g.face(name);
        expect(side, _n, reason: '$why $name');
        // The very picture the painter makes of the painted eyes and
        // mouth.
        final made = p.picture(parts);
        for (var k = 0; k < _n * _n; k++) {
          if (px[k * 4] != made[k * 4] ||
              px[k * 4 + 1] != made[k * 4 + 1] ||
              px[k * 4 + 2] != made[k * 4 + 2]) {
            fail('$why $name: not the painted picture at ${k % _n} ${k ~/ _n}');
          }
        }
        // And the painted eye is to be seen in it (but in a blink, when
        // only the plate is).
        final shut = parts.eyeR == 12;
        if (shut && iris != RIris.titanium) {
          expect(_in(eyeBox, px, eyeMark), 0, reason: '$why $name');
        } else {
          expect(
            _in(eyeBox, px, eyeMark),
            greaterThan(iris == RIris.titanium ? 20 : 2),
            reason: '$why $name',
          );
        }
        if (head == 20) {
          // Not the plain face's picture: other eyes, another mouth.
          final (own, _) = plainMan.face(name);
          expect(_same(px, own), isFalse, reason: '$why $name');
          var eyes = 0, mouth = 0;
          for (var k = 0; k < _n * _n; k++) {
            if (px[k * 4] == own[k * 4] && px[k * 4 + 1] == own[k * 4 + 1]) {
              continue;
            }
            k ~/ _n < 100 ? eyes++ : mouth++;
          }
          expect(eyes, greaterThan(200), reason: '$why $name');
          // (Shut, the mouth is the face's own.)
          if (name == 'face_neutral') {
            expect(mouth, 0, reason: '$why $name');
          } else if (name.startsWith('mouth_')) {
            expect(mouth, greaterThan(20), reason: '$why $name');
          }
        }
      });
      // The teeth in the file's open mouth.
      if (head != 20 && head != 0) {
        final (open, _) = g.face('mouth_shout');
        expect(
          _in(_mouth, open, teeth == RTeeth.robot ? _steel : _bone),
          greaterThan(teeth == RTeeth.serpent ? 2 : 8),
          reason: why,
        );
      }
      // The layers a game lays itself have the painted eyes and mouths
      // too.
      final layers = ((g.faces['layers'] as Map)['textures'] as Map)
          .cast<String, int>();
      expect(layers, contains('atlas_eyes'));
      expect(layers, contains('atlas_mouths'));
    }
  }, timeout: const Timeout(Duration(minutes: 15)));

  test('the low-poly figure the creator starts has them in its file', () {
    // (Its face pictures are laid round its own head, smaller: the
    // painted eyes are told by their colour.)
    for (final (iris, sex, head) in [
      (RIris.cat, _m, 21),
      (RIris.snake, _f, 10),
      (RIris.camera, _m, 32),
    ]) {
      RealisticDesign of(RFaceLook face) => onShown(
        RealisticDesign.fromJson({
          'kind': 'character',
          'version': 2,
          'model': 'realistic',
          'name': 'x',
          'body': sex.name,
          'outfit': 'hoodie',
          'face': face.toJson(),
        }),
      );
      final g = _Glb(
        exportRealisticBody(
          of(RFaceLook(head: head, iris: iris, teeth: RTeeth.shark)),
          picture: 512,
          faceSets: FaceSets.small,
        ).glb,
      );
      // (The same eyes, its own mouth.)
      final ownMouth = _Glb(
        exportRealisticBody(
          of(RFaceLook(head: head, iris: iris)),
          picture: 512,
          faceSets: FaceSets.small,
        ).glb,
      );
      final mark = switch (iris) {
        RIris.cat => _catGreen,
        RIris.snake => _serpentOrange,
        _ => _lensRed,
      };
      int count(_Glb g, String name, bool Function(int, int, int) of) {
        final (px, side) = g.face(name);
        return _count(px, 0, 0, _n, _n, of, side: side);
      }

      for (final name in ['face_neutral', 'eyes_angry', 'eyes_surprise']) {
        expect(count(g, name, mark), greaterThan(3), reason: '$iris $name');
      }
      expect(count(g, 'face_blink', mark), 0, reason: '$iris');
      // Its open mouths are the painted ones, not the face's own; shut,
      // its mouth is the face's own.
      for (final name in ['face_neutral', 'mouth_shout', 'mouth_grin']) {
        final (px, side) = g.face(name);
        final (own, _) = ownMouth.face(name);
        var mouth = 0;
        for (var k = 0; k < side * side; k++) {
          if (px[k * 4] != own[k * 4] || px[k * 4 + 1] != own[k * 4 + 1]) {
            mouth++;
          }
        }
        if (name == 'face_neutral') {
          expect(mouth, 0, reason: '$iris $name');
        } else {
          expect(mouth, greaterThan(20), reason: '$iris $name');
        }
      }
    }
  }, timeout: const Timeout(Duration(minutes: 15)));
}

bool _same(Uint8List a, Uint8List b) {
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}
