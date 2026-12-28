// Walks the Car Creator's rows on some of the nine bodies (a file for
// each few: a car takes a while to build).
import 'package:car_kit/car_kit.dart';
import 'package:character_creator/src/cars/car_controller.dart';
import 'package:character_creator/src/cars/car_render.dart';
import 'package:character_creator/src/cars/car_tabs.dart';
import 'package:character_kit/facet.dart';
import 'package:engine3d/engine3d.dart' show Mesh;
import 'package:flutter_test/flutter_test.dart';

import 'row_walk.dart';

/// What car [d] looks like: every piece, its corners, and what they wear
/// of its pages by day and lit.
int carLook(CarDesign d) {
  final m = buildCarModel(d);
  var h = 7;
  void add(int v) => h = (h * 31 + v) & 0x3FFFFFFFFFFFFF;
  final body = <Mesh>[], cabin = <Mesh>[];
  add(m.glassTint);
  add(m.glowColor);
  // (What is seen under the open bonnet.)
  m.bayPicture?.forEach(add);
  // (What lies on it, outside and in: blood, mud, paint, snow, bullet
  // holes. One picture over the whole car.)
  m.overPage?.$1.forEach(add);
  for (final p in m.pieces) {
    final mesh = p.mesh;
    add(Object.hash(p.glass, p.tint, p.plastic, p.dark, p.room));
    for (final v in p.position.storage) {
      add((v * 10000).round());
    }
    for (final v in mesh.positions) {
      add((v * 10000).round());
    }
    for (final c in mesh.colors ?? const <int>[]) {
      add(c);
    }
    // (A Room Creator thing's picture and the drawn engine are not on
    // the car's pages.)
    if (p.room != null || p.picture) continue;
    (p.cabin || p.engine ? cabin : body).add(mesh);
  }
  for (final (meshes, size, pages) in [
    (body, m.pageSize, [m.page, m.litPage]),
    (cabin, m.cabinPageSize, [m.cabinPage, m.litCabinPage]),
  ]) {
    for (final page in pages) {
      if (page != null) add(wornLook(meshes, page, size));
    }
  }
  return h;
}

/// Cars dressed up at random, on body [i]: more parts for the rows to
/// change ([n] of them).
List<(String, CarDesign)> _dressed(int i, int n) => [
  for (var k = 0; k < n; k++)
    if (CarKit.shuffle(CarKit.presets[i], null, i * 10 + k) case final d)
      (
        '${CarKit.presets[i].name} ${k + 1}',
        // (The rear rims' own colour never by chance the front ones'.)
        d.copyWith(colors: {...d.colors, 'rimRear': 0xFF3CC8A0}),
      ),
];

/// Every row on the bodies [from] to [to] of the nine: as they come and
/// dressed up.
void walkCars(int from, int to) =>
    test('every row changes the car or says why', () {
      TestWidgetsFlutterBinding.ensureInitialized();
      final c = CarController();
      final ctx = CarCtx(
        c,
        FacetLook.values.first,
        CarThumbs(CarFactory(), enabled: false),
      );
      walkRows<CarDesign>(
        designs: [
          for (var i = from; i < to; i++) ...[
            (CarKit.presets[i].name, CarKit.presets[i]),
            ..._dressed(i, 2),
          ],
        ],
        // (Lamps, windows and doors to look at, feelings and battle moves to
        // play (car_act_test plays them): no part of the car.)
        preview: (r, _) =>
            r.id == 'night' ||
            r.id.startsWith('lamp:') ||
            r.id.startsWith('window') ||
            r.id.startsWith('act:'),
        said: carSaid,
        everyChoice: false,
        load: c.load,
        design: () => c.design,
        pages: () => [
          for (final cat in carCategories)
            for (final p in cat.pages)
              ('${cat.label} > ${p.label}', () => p.rows(ctx)),
        ],
        json: (d) => d.toJson(),
        look: carLook,
      );
    }, timeout: const Timeout(Duration(minutes: 5)));

/// Rows that may show nothing where their page says why.
final carSaid = <Said>[
  for (final id in [
    'part:intake',
    'part:intercooler',
    'part:strutBrace',
    'part:battery',
    'part:radiator',
    'colour:camCover',
    'colour:plugLeads',
  ])
    (id, 'The bay shows a picture'),
  ('part:livery', 'may hide it'),
  ('colour:livery1', 'may hide it'),
  ('colour:livery2', 'may hide it'),
  ('colour:livery3', 'may hide it'),
  ('part:rimRear', 'front rims\' colour'),
  ('colour:rimRear', 'front rims\' colour'),
  ('part:finish2', 'over the second colour and may hide it'),
  ('colour:paint2', 'over the second colour and may hide it'),
  ('part:pattern', 'over the pattern and may hide it'),
  ('colour:pattern1', 'over the pattern and may hide it'),
  ('colour:pattern2', 'over the pattern and may hide it'),
  ('part:doorCrest', 'has the crest'),
  ('part:stickerBonnet', 'has the sticker'),
  ('part:cornerLamps', 'they are left off'),
  ('colour:accent', 'some cars wear nothing in it'),
];
