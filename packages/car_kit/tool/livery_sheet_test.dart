// Review sheets for the cars' livery (step 10), drawn with engine3d's
// renderer in the PS1 look:
//   livery.png       every livery on the Hot Hatch (and from behind and
//                    above: how it runs over the panels), race numbers
//                    and door stickers
//   livery_stickers.png  the sticker catalogue, stickers on the panels
//                    and the glass
//   livery_wear.png  the plates, wear and dirt, whole builds, and one
//                    car's texture page
//
//   flutter test tool/livery_sheet_test.dart --dart-define=OUT=/some/dir
//   (SECTION=<part of a section's name> draws those sections to
//   livery_part.png)
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:car_kit/car_kit.dart';
import 'package:engine3d/engine3d.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

const _bg = 0xFF2A2D36, _floor = 0xFF4A4D56;

double _text(
  ui.Canvas c,
  String s,
  double x,
  double y, {
  double size = 12,
  int color = 0xFFF2F2F4,
  double width = 1900,
}) {
  final pb =
      ui.ParagraphBuilder(
          ui.ParagraphStyle(fontFamily: 'Inter', fontSize: size),
        )
        ..pushStyle(ui.TextStyle(color: ui.Color(color)))
        ..addText(s);
  final p = pb.build()..layout(ui.ParagraphConstraints(width: width));
  c.drawParagraph(p, ui.Offset(x, y));
  return p.height;
}

Future<void> _fonts() async {
  final l = FontLoader('Inter');
  for (final path in [
    '/usr/share/fonts/opentype/inter/Inter-Regular.otf',
    'C:/Windows/Fonts/arial.ttf',
  ]) {
    final f = File(path);
    if (f.existsSync()) {
      l.addFont(Future.value(ByteData.sublistView(f.readAsBytesSync())));
    }
  }
  await l.load();
}

/// A cell: a car from a view, or a flat picture.
class _Cell {
  _Cell(this.name, this.design, this.view, [this.note = '']);
  final String name, view, note;
  final CarDesign design;
}

/// A section: cars, or a picture drawn flat ([flat]: its height).
class _Section {
  _Section(this.name, this.cells, {this.flat, this.flatHeight = 0});
  final String name;
  final List<_Cell> cells;
  final void Function(ui.Canvas c, double w)? flat;
  final double flatHeight;
}

void _decal(ui.Canvas c, Decal d, double x, double y, double k) {
  final p = ui.Paint();
  // (On a mid grey card, as on a panel.)
  c.drawRect(
    ui.Rect.fromLTWH(x - k, y - k, (d.w + 2) * k, (d.h + 2) * k),
    p..color = const ui.Color(0xFF6A7078),
  );
  for (var j = 0; j < d.h; j++) {
    for (var i = 0; i < d.w; i++) {
      final v = d.at(i, j);
      if (v == 0) continue;
      c.drawRect(
        ui.Rect.fromLTWH(x + i * k, y + j * k, k, k),
        p..color = ui.Color(v),
      );
    }
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const out = String.fromEnvironment('OUT', defaultValue: '.');
  const pick = String.fromEnvironment('SECTION');

  test('livery sheets', () async {
    await _fonts();
    Directory(out).createSync(recursive: true);
    const cols = 4, cw = 480.0, ch = 340.0, label = 40.0, title = 34.0;
    const ps1 = RenderOptions(fog: false);
    final floor = Node(
      name: 'floor',
      mesh: planeMesh(200, 200, split: 20),
      material: Surface(color: _floor, lit: false, fogged: false),
      layer: -2,
    );
    CarDesign car(
      Map<String, String> parts, {
      Map<String, int> colors = const {},
      Map<String, String> texts = const {},
      String body = 'hotHatch',
    }) => CarKit.repair(
      CarDesign(
        parts: {'body': body, 'twoTone': 'mono', ...parts},
        colors: colors,
        texts: texts,
      ),
    );
    String opt(String slot, String id) => CarKit.slot(slot)!.option(id)!.label;

    // A colour set for each livery: bold pairings, none from a real
    // car.
    const sets = <Livery, Map<String, int>>{
      Livery.none: {'paint': 0xFF2BA8A4},
      Livery.twinStripes: {
        'paint': 0xFF1D2B5C,
        'livery1': 0xFFF4F1E6,
        'livery2': 0xFFE8742A,
      },
      Livery.centreStripe: {
        'paint': 0xFFF2D640,
        'livery1': 0xFF202226,
        'livery2': 0xFFE0408C,
      },
      Livery.offsetStripe: {
        'paint': 0xFFF0F0EC,
        'livery1': 0xFF1E8C8A,
        'livery2': 0xFFE8742A,
      },
      Livery.beltStripe: {
        'paint': 0xFFC8302C,
        'livery1': 0xFFF4F1E6,
        'livery2': 0xFFF2D640,
      },
      Livery.rockerStripe: {
        'paint': 0xFF9EDFC0,
        'livery1': 0xFF5B2E5E,
        'livery2': 0xFFE0408C,
      },
      Livery.rallySplit: {
        'paint': 0xFFF0F0EC,
        'livery1': 0xFF1D2B5C,
        'livery2': 0xFFE8742A,
        'livery3': 0xFFF2D640,
      },
      Livery.fadeBack: {'paint': 0xFFF2D640, 'livery1': 0xFFE0408C},
      Livery.fadeUp: {'paint': 0xFFB8A2E0, 'livery1': 0xFF1D2B5C},
      Livery.speedBlocks: {
        'paint': 0xFFF0F0EC,
        'livery1': 0xFFC8302C,
        'livery2': 0xFFE8742A,
      },
      Livery.zigzag: {
        'paint': 0xFF5B2E5E,
        'livery1': 0xFF38C0D8,
        'livery2': 0xFFF2D640,
      },
      Livery.swoosh: {
        'paint': 0xFFF0F0EC,
        'livery1': 0xFF1E8C8A,
        'livery2': 0xFF7848B8,
      },
      Livery.heritage: {
        'paint': 0xFFF4F1E6,
        'livery1': 0xFFC8302C,
        'livery2': 0xFFE8742A,
        'livery3': 0xFFF2D640,
      },
      Livery.checker: {
        'paint': 0xFFE8742A,
        'livery1': 0xFFF4F1E6,
        'livery2': 0xFF202226,
      },
      Livery.flames: {
        'paint': 0xFF202226,
        'livery1': 0xFFE8742A,
        'livery2': 0xFFF2D640,
      },
    };
    CarDesign liv(Livery l, [Map<String, String> more = const {}]) =>
        car({'livery': l.name, ...more}, colors: sets[l] ?? const {});

    const teal = {'paint': 0xFF2BA8A4};
    const cream = {'paint': 0xFFF4F1E6};
    const navy = {'paint': 0xFF1D2B5C};
    final sections = <_Section>[
      _Section('Liveries (each in its own colours: three livery channels)', [
        for (final l in Livery.values) _Cell(l.label, liv(l), 'car', l.note),
      ]),
      _Section('How they run over the panels: from behind, from above', [
        for (final l in [
          Livery.twinStripes,
          Livery.beltStripe,
          Livery.rallySplit,
          Livery.heritage,
          Livery.speedBlocks,
          Livery.zigzag,
          Livery.swoosh,
          Livery.fadeBack,
        ])
          _Cell('${l.label}: behind', liv(l), 'rear'),
        for (final l in [
          Livery.twinStripes,
          Livery.offsetStripe,
          Livery.rallySplit,
          Livery.heritage,
          Livery.flames,
          Livery.centreStripe,
        ])
          _Cell('${l.label}: above', liv(l), 'top'),
        _Cell(
          'Twin stripes, metallic, doors and bonnet open',
          liv(Livery.twinStripes, const {'paintFinish': 'metallic'}),
          'open',
        ),
        _Cell(
          'Rally split on an aero kit',
          liv(Livery.rallySplit, const {
            'bumperF': 'aero',
            'bumperR': 'diffuser',
            'skirts': 'aero',
            'wing': 'gtLow',
          }),
          'car',
        ),
      ]),
      _Section('Race numbers and door stickers (both sides read true)', [
        _Cell(
          'Roundel, 7',
          car(
            const {'number': 'roundel'},
            colors: teal,
            texts: const {'number': '7'},
          ),
          'side',
        ),
        _Cell(
          'Roundel, 23, left side',
          car(
            const {'number': 'roundel'},
            colors: navy,
            texts: const {'number': '23'},
          ),
          'sideLeft',
        ),
        _Cell(
          'Panel, 86, with a row',
          car(
            const {'number': 'panel', 'stickerDoor': 'rowTurbo'},
            colors: cream,
            texts: const {'number': '86'},
          ),
          'side',
        ),
        _Cell(
          'Plain, 5, with a row and a stack',
          car(
            const {
              'number': 'plain',
              'stickerDoor': 'rowStreet',
              'stickerQuarter': 'stackTurbo',
            },
            colors: const {'paint': 0xFFC8302C},
            texts: const {'number': '5'},
          ),
          'side',
        ),
        for (final (i, r) in makerRows.keys.indexed)
          _Cell(
            'Door row: ${opt('stickerDoor', r)}',
            car({
              'stickerDoor': r,
              'stickerQuarter': makerStacks.keys.elementAt(i % 3),
            }, colors: i.isEven ? cream : navy),
            i.isEven ? 'door' : 'doorLeft',
          ),
      ]),
      _Section(
        'The sticker catalogue (as painted: one texel is 1.7 cm on a '
        'panel; the words are the owner\'s)',
        const [],
        flatHeight: 360,
        flat: (c, w) {
          var x = 16.0;
          const k = 5.0;
          _text(c, 'Scene stickers', 16, 0, size: 12);
          for (final s in sceneStickers) {
            _decal(c, s.art, x + k, 26, k);
            _text(c, s.label, x, 30 + 17 * k, size: 10.5, width: 110);
            x += (s.art.w + 2) * k + 18;
          }
          x = 16;
          _text(c, "Makers' labels (what each makes)", 16, 142, size: 12);
          for (final s in makerStickers) {
            _decal(c, s.art, x + k, 166, k);
            _text(c, '${s.label}: ${s.note}', x, 166 + 11 * k, size: 10.5);
            x += (s.art.w + 2) * k + 18;
          }
          const k2 = 4.0;
          _text(c, 'Back window stickers', 16, 250, size: 12);
          x = 16;
          for (final s in rearStickers) {
            _decal(c, s.art, x + k2, 274, k2);
            _text(c, s.label, x, 274 + 14 * k2, size: 10.5);
            x += (s.art.w + 2) * k2 + 14;
          }
          _text(c, 'Windscreen banners', x + 20, 250, size: 12);
          x += 20;
          for (final id in bannerIds) {
            _decal(c, bannerArt(id, 'KEI CLUB'), x + 3, 274, 3);
            _text(c, bannerLabels[id]!.$1, x, 274 + 14 * k2, size: 10.5);
            x += 66 * 3 + 12;
          }
        },
      ),
      _Section('Stickers on the panels', [
        for (final (i, s) in sceneStickers.indexed)
          _Cell(
            '${s.label}: ${i.isEven ? 'rear quarter' : 'bonnet'}',
            car(
              {
                i.isEven ? 'stickerQuarter' : 'stickerBonnet': s.id,
                if (i.isEven)
                  'stickerBonnet':
                      sceneStickers[(i + 1) % sceneStickers.length].id,
                if (i.isOdd) 'stickerQuarter': sceneStickers[i - 1].id,
              },
              colors: {
                'paint': const [
                  0xFFF4F1E6,
                  0xFF1D2B5C,
                  0xFF2BA8A4,
                  0xFFE8742A,
                  0xFF5B2E5E,
                  0xFFC8302C,
                  0xFF9EDFC0,
                  0xFF4A5560,
                ][(i ~/ 2) % 8],
              },
            ),
            i.isEven ? 'quarter' : 'bonnet',
          ),
      ]),
      _Section('Stickers on the glass', [
        for (final id in bannerIds)
          _Cell(
            'Banner: ${opt('banner', id)}',
            car(
              {'banner': id},
              colors: id == 'bearYellow' ? navy : cream,
              texts: const {'banner': 'KEI CLUB'},
            ),
            'screen',
          ),
        _Cell(
          'Banner: your words (NITE RUN 86)',
          car(
            const {'banner': 'text'},
            colors: teal,
            texts: const {'banner': 'NITE RUN 86'},
          ),
          'screen',
        ),
        for (final s in rearStickers)
          _Cell(
            'Back window: ${s.label}',
            car({
              'stickerRear': s.id,
              'stickerWindow': sceneStickers[rearStickers.indexOf(s) * 3].id,
            }, colors: rearStickers.indexOf(s).isEven ? cream : teal),
            'rearGlass',
          ),
        _Cell(
          'Back window: a scene sticker (hatch open)',
          car(const {'stickerRear': 'peak'}, colors: navy),
          'hatchOpen',
        ),
        for (final (i, id) in ['cat', 'flower', 'bolt', 'die'].indexed)
          _Cell(
            'Side windows: ${opt('stickerWindow', id)}',
            car({'stickerWindow': id}, colors: i.isEven ? cream : navy),
            i.isEven ? 'quarterGlass' : 'quarterGlassLeft',
          ),
      ]),
    ];

    final wearSections = <_Section>[
      _Section('Plates (our own styles; the text is the owner\'s)', [
        for (final (i, p) in PlateStyle.values.indexed)
          _Cell(
            '${p.label}: ${const ['58-21', '7-04', 'KEI-8', '33-90', 'T0-K1'][i]}',
            car(
              {'plate': p.name},
              colors: i.isEven ? teal : cream,
              texts: {
                'plate': const ['58-21', '7-04', 'KEI-8', '33-90', 'T0-K1'][i],
              },
            ),
            i.isEven ? 'plateF' : 'plateR',
            p.note,
          ),
        _Cell(
          'Front plate taken off',
          car(const {'plateFront': 'none'}, colors: teal),
          'plateF',
        ),
        _Cell(
          'Rear: yellow, 12-34',
          car(
            const {'plate': 'yellow'},
            colors: navy,
            texts: const {'plate': '12-34'},
          ),
          'plateR',
        ),
        _Cell(
          'Blank plate',
          car(
            const {'plate': 'black'},
            colors: cream,
            texts: const {'plate': ''},
          ),
          'plateR',
        ),
      ]),
      _Section('Wear', [
        for (final w in Wear.values) ...[
          _Cell(
            w.label,
            car({'wear': w.name}, colors: const {'paint': 0xFF2E58C8}),
            w == Wear.primerDoor ? 'carLeft' : 'car',
            w.note,
          ),
          if (w != Wear.showroom)
            _Cell(
              '${w.label}: ${w == Wear.weathered ? 'above' : 'behind'}',
              car({'wear': w.name}, colors: const {'paint': 0xFFC8302C}),
              w == Wear.weathered
                  ? 'top'
                  : (w == Wear.primerDoor ? 'sideLeft' : 'rear'),
            ),
        ],
        _Cell(
          'Rusty, close: the rear arch and sill',
          car(const {'wear': 'rusty'}, colors: cream),
          'quarter',
        ),
        _Cell(
          'Scratched, close: the nose',
          car(const {'wear': 'scratched'}, colors: navy),
          'noseSide',
        ),
        _Cell(
          'Weathered, metallic',
          car(
            const {'wear': 'weathered', 'paintFinish': 'metallic'},
            colors: const {'paint': 0xFF1E8C8A},
          ),
          'car',
        ),
      ]),
      _Section('Dirt', [
        for (final d in Dirt.values) ...[
          _Cell(
            d.label,
            car({'dirt': d.name}, colors: const {'paint': 0xFFF0F0EC}),
            'car',
            d.note,
          ),
          _Cell(
            '${d.label}: behind',
            car({'dirt': d.name}, colors: const {'paint': 0xFF1D2B5C}),
            'rear',
          ),
        ],
        _Cell(
          'Muddy, side',
          car(
            const {'dirt': 'muddy', 'ride': 'lifted', 'tyre': 'mud'},
            colors: const {'paint': 0xFFF2D640},
          ),
          'side',
        ),
        _Cell(
          'Dusty and rusty',
          car(
            const {'dirt': 'dusty', 'wear': 'rusty'},
            colors: const {'paint': 0xFF9EDFC0},
          ),
          'rear',
        ),
      ]),
      _Section('Whole builds', [
        for (final (name, parts, colors, texts, view) in [
          (
            'Club racer',
            const {
              'livery': 'twinStripes',
              'number': 'roundel',
              'stickerDoor': 'rowTurbo',
              'stickerQuarter': 'stackTrack',
              'banner': 'shopGreen',
              'bumperF': 'lip',
              'wing': 'gtLow',
              'ride': 'lowered',
              'plateFront': 'none',
            },
            const {
              'paint': 0xFFC8302C,
              'livery1': 0xFFF4F1E6,
              'livery2': 0xFF202226,
            },
            const {'number': '23', 'plate': '23-07'},
            'car',
          ),
          (
            'Rally car, muddy',
            const {
              'livery': 'rallySplit',
              'number': 'panel',
              'stickerDoor': 'rowTrack',
              'bumperF': 'rally',
              'fogLamps': 'rallyPods',
              'roofRack': 'podRack',
              'ride': 'lifted',
              'tyre': 'allTerrain',
              'dirt': 'muddy',
              'wear': 'scratched',
            },
            const {
              'paint': 0xFFF0F0EC,
              'livery1': 0xFF1E8C8A,
              'livery2': 0xFFF2D640,
              'livery3': 0xFFE0408C,
            },
            const {'number': '86', 'plate': '86-11'},
            'car',
          ),
          (
            "'90s street",
            const {
              'livery': 'swoosh',
              'stickerQuarter': 'flower',
              'stickerBonnet': 'sun',
              'banner': 'moonNavy',
              'stickerRear': 'moonNavy',
              'stickerWindow': 'cat',
              'plate': 'yellow',
              'ride': 'lowered',
              'paintFinish': 'pearl',
            },
            const {
              'paint': 0xFFF0F0EC,
              'livery1': 0xFFE0408C,
              'livery2': 0xFF38C0D8,
            },
            const {'plate': '90-90'},
            'car',
          ),
          (
            'Barn find',
            const {
              'wear': 'rusty',
              'dirt': 'dusty',
              'paintFinish': 'matte',
              'plate': 'black',
              'stickerRear': 'bearYellow',
              'livery': 'beltStripe',
            },
            const {
              'paint': 0xFF3C6E3A,
              'livery1': 0xFFD8B47A,
              'livery2': 0xFFF4F1E6,
            },
            const {'plate': '04-52'},
            'car',
          ),
        ]) ...[
          _Cell(name, car(parts, colors: colors, texts: texts), view),
          _Cell(
            '$name: behind',
            car(parts, colors: colors, texts: texts),
            'rearLeft',
          ),
        ],
      ]),
    ];

    final renderer = Renderer();
    Future<void> sheet(
      String file,
      String heading,
      String intro,
      List<_Section> all,
      CarDesign? pageOf,
    ) async {
      final shown = [
        for (final s in all)
          if (pick.isEmpty || s.name.contains(pick)) s,
      ];
      if (shown.isEmpty) return;
      const rowH = label + ch;
      const pageK = 3.0;
      var h = 70.0;
      for (final s in shown) {
        h +=
            title +
            (s.flat != null
                ? s.flatHeight
                : rowH * ((s.cells.length + cols - 1) ~/ cols));
      }
      if (pageOf != null) h += title + pageTexels * pageK + 16;
      const w = cw * cols;
      final rec = ui.PictureRecorder();
      final canvas = ui.Canvas(rec);
      canvas.drawRect(
        ui.Rect.fromLTWH(0, 0, w, h),
        ui.Paint()..color = const ui.Color(_bg),
      );
      _text(canvas, heading, 12, 10, size: 19);
      _text(canvas, intro, 12, 38, size: 13, width: w - 24);
      var y = 70.0;
      for (final s in shown) {
        _text(canvas, s.name, 12, y + 8, size: 15);
        y += title;
        if (s.flat != null) {
          canvas.save();
          canvas.translate(0, y);
          s.flat!(canvas, w);
          canvas.restore();
          y += s.flatHeight;
          continue;
        }
        for (final (i, cell) in s.cells.indexed) {
          final x = (i % cols) * cw, top = y + (i ~/ cols) * rowH;
          final c = await instantiateCar(buildCarModel(cell.design));
          final m = c.model;
          if (cell.view == 'open') c.pose = CarPose.allOpen;
          if (cell.view == 'hatchOpen') {
            c.pose = CarPose.shut.withPart('hatch', 1);
          }
          _text(canvas, cell.name, x + 8, top + 3, size: 12);
          _text(
            canvas,
            '${cell.note.isEmpty ? '' : '${cell.note}. '}'
            '${m.triangleCount} tris',
            x + 8,
            top + 20,
            size: 9.5,
            color: 0xFFB8BAC4,
            width: cw - 16,
          );
          final lift = m.lift;
          final nx = m.body.length / 2;
          const q = math.pi / 4;
          final (yaw, pitch, span, target) = switch (cell.view) {
            'rear' => (-q, -0.3, 3.3, Vector3(0, 0.62 + lift, 0)),
            'rearLeft' => (-3 * q, -0.3, 3.3, Vector3(0, 0.62 + lift, 0)),
            'carLeft' => (3 * q, -0.3, 3.3, Vector3(0, 0.62 + lift, 0)),
            'top' => (q * 0.6, -1.0, 3.5, Vector3(0, 0.6 + lift, 0)),
            'open' => (q, -0.42, 4.0, Vector3(0, 0.8 + lift, 0)),
            'hatchOpen' => (-q * 1.5, -0.1, 4.2, Vector3(-0.6, 1.0 + lift, 0)),
            'side' => (0.0, -0.06, 3.5, Vector3(0, 0.65 + lift, 0)),
            'sideLeft' => (math.pi, -0.06, 3.5, Vector3(0, 0.65 + lift, 0)),
            'door' => (0.12, -0.05, 2.0, Vector3(0.15, 0.55 + lift, 0.7)),
            'doorLeft' => (
              math.pi - 0.12,
              -0.05,
              2.0,
              Vector3(0.15, 0.55 + lift, -0.7),
            ),
            'quarter' => (-0.35, -0.08, 1.7, Vector3(-0.95, 0.55 + lift, 0.7)),
            'bonnet' => (
              math.pi / 2 - 0.2,
              -0.62,
              1.9,
              Vector3(nx - 0.5, 0.75 + lift, 0),
            ),
            'screen' => (
              math.pi / 2 - 0.35,
              -0.3,
              2.1,
              Vector3(0.75, 1.05 + lift, 0),
            ),
            'rearGlass' => (
              -math.pi / 2 + 0.55,
              -0.16,
              2.2,
              Vector3(-1.3, 0.98 + lift, 0.1),
            ),
            'quarterGlass' => (-0.3, -0.1, 1.5, Vector3(-0.9, 1.0 + lift, 0.6)),
            'quarterGlassLeft' => (
              math.pi + 0.3,
              -0.1,
              1.5,
              Vector3(-0.9, 1.0 + lift, -0.6),
            ),
            'plateF' => (
              math.pi / 2 - 0.25,
              -0.08,
              1.2,
              Vector3(nx, 0.42 + lift, 0),
            ),
            'plateR' => (
              -math.pi / 2 + 0.25,
              -0.08,
              1.2,
              Vector3(-nx, 0.6 + lift, 0),
            ),
            'noseSide' => (
              q * 1.3,
              -0.12,
              1.9,
              Vector3(nx - 0.4, 0.5 + lift, 0.4),
            ),
            _ => (q, -0.3, 3.3, Vector3(0, 0.62 + lift, 0)),
          };
          final scene =
              Scene(
                  sky: _bg,
                  fogNear: 150,
                  fogFar: 200,
                  ambient: 0xFF9098A0,
                  sunDirection: Vector3(-0.5, -1, -0.45),
                )
                ..root.add(floor)
                ..root.add(c.root);
          const fov = 14.0;
          final cam = Camera(yaw: yaw, pitch: pitch, fov: fov, near: 0.1);
          cam.position =
              target -
              cam.forward * (span / 2 / math.tan(fov / 2 * math.pi / 180));
          canvas.save();
          canvas.translate(x, top + label);
          canvas.clipRect(ui.Rect.fromLTWH(0, 0, cw - 2, ch - 2));
          renderer.paint(canvas, ui.Size(cw - 2, ch - 2), scene, cam, ps1);
          canvas.restore();
          renderer.clearCache();
          c.dispose();
        }
        y += rowH * ((s.cells.length + cols - 1) ~/ cols);
      }
      if (pageOf != null) {
        _text(
          canvas,
          'One car\'s texture page (256 x 256, three times its size): the '
          'livery, stickers, wear and dirt are in it; the plate, the '
          'banner and the window stickers have tiles of their own',
          12,
          y + 8,
          size: 15,
        );
        y += title;
        final m = buildCarModel(pageOf);
        final p = ui.Paint();
        for (var j = 0; j < pageTexels; j++) {
          for (var i = 0; i < pageTexels; i++) {
            canvas.drawRect(
              ui.Rect.fromLTWH(12 + i * pageK, y + j * pageK, pageK, pageK),
              p..color = ui.Color(m.page![j * pageTexels + i] | 0xFF000000),
            );
          }
        }
      }
      final img = await rec.endRecording().toImage(w.round(), h.round());
      final png = await img.toByteData(format: ui.ImageByteFormat.png);
      File('$out/$file').writeAsBytesSync(png!.buffer.asUint8List());
    }

    await sheet(
      pick.isEmpty ? 'livery.png' : 'livery_part.png',
      'Car Creator, step 10: livery and stickers (PS1 look)',
      'Everything here is painted into the car\'s texture page once, when '
          'the car is built. A livery is laid over the car by where each '
          'point is (how far back, how high, how far out), so it runs on '
          'across doors, bumpers and the roof. Stickers keep their own '
          'colours; their words are typed in our Small font.',
      pick.isEmpty ? sections.sublist(0, 3) : sections,
      null,
    );
    if (pick.isEmpty) {
      await sheet(
        'livery_stickers.png',
        'Car Creator, step 10: stickers (PS1 look)',
        'Our own stickers and makers\' labels (the owner\'s words), as they are painted '
            '(none can be recoloured), then on the panels and on the glass.',
        sections.sublist(3),
        null,
      );
    }
    await sheet(
      pick.isEmpty ? 'livery_wear.png' : 'livery_wear_part.png',
      'Car Creator, step 10: plates, wear and dirt (PS1 look)',
      'Plates are our own styles with made-up numbers (the owner types '
          'the text). Wear and dirt are painted over the finish where a car '
          'really wears: corners, edges, arches, sills, the tail.',
      wearSections,
      pick.isEmpty
          ? car(
              const {
                'livery': 'heritage',
                'number': 'roundel',
                'stickerDoor': 'rowTurbo',
                'stickerQuarter': 'star',
                'stickerBonnet': 'bolt',
                'banner': 'text',
                'stickerRear': 'stripYellow',
                'stickerWindow': 'cat',
                'wear': 'rusty',
                'dirt': 'dusty',
              },
              colors: const {
                'paint': 0xFF2BA8A4,
                'livery1': 0xFFC8302C,
                'livery2': 0xFFE8742A,
                'livery3': 0xFFF2D640,
              },
              texts: const {'number': '23'},
            )
          : null,
    );
  }, timeout: const Timeout(Duration(minutes: 30)));
}
