// Review sheets for the cars' engine bays and undersides (step 8), drawn
// with engine3d's renderer:
//   engine.png        every option of every engine slot in the Hot
//                     Hatch's open bay, from above (bonnet taken off) and
//                     from the front corner (bonnet up); finished bays
//   engine_under.png  the underside from below, the grey boxes' generic
//                     engines (bodies drawn clear), the game data table
//
//   flutter test tool/engine_sheet_test.dart --dart-define=OUT=/some/dir
//   (ONLY=engine or engine_under draws one sheet; SECTION=<part of a
//   section's name> draws those sections to <sheet>_part.png)
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:car_kit/car_kit.dart';
import 'package:engine3d/engine3d.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

const _bg = 0xFF8C8C90, _floor = 0xFF76767C;

double _text(
  ui.Canvas c,
  String s,
  double x,
  double y, {
  double size = 12,
  int color = 0xFFF2F2F4,
  double width = 1600,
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

/// A cell: its name, a note, the car and the view.
class _Cell {
  _Cell(this.name, this.design, this.view, {this.note = ''});
  final String name, note, view;
  final CarDesign design;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const out = String.fromEnvironment('OUT', defaultValue: '.');
  const only = String.fromEnvironment('ONLY');
  const pick = String.fromEnvironment('SECTION');

  test('engine sheets', () async {
    await _fonts();
    Directory(out).createSync(recursive: true);
    const cols = 4, cw = 540.0, ch = 405.0, label = 52.0, title = 34.0;
    const ps1 = RenderOptions(fog: false);
    final floor = Node(
      name: 'floor',
      mesh: planeMesh(200, 200, split: 20),
      material: Surface(color: _floor, lit: false, fogged: false),
      layer: -2,
    );
    final ways = CarKit.hatchColorways;
    CarColorway way(String name) => ways.firstWhere((w) => w.label == name);
    const base = {
      'twoTone': 'mono',
      'paintFinish': 'solid',
      'trimStyle': 'plastic',
    };
    const warm = {'paint': 0xFF2BA8A4, 'accent': 0xFFF2A21E};
    CarDesign car(
      Map<String, String> parts, {
      Map<String, int> colors = const {},
      CarColorway? way,
      String body = 'hotHatch',
    }) {
      var d = CarDesign(parts: {'body': body, ...base});
      if (way != null) d = way.applyTo(d);
      return CarKit.repair(
        d.copyWith(
          parts: {...d.parts, ...parts},
          colors: {...d.colors, if (way == null) ...warm, ...colors},
        ),
      );
    }

    // Each option twice: from above, from the front corner.
    List<_Cell> slotRow(
      String slot, {
      Map<String, String> more = const {},
      List<String> views = const ['bayTop', 'bay'],
      String body = 'hotHatch',
    }) => [
      for (final o in CarKit.slot(slot)!.options)
        for (final v in views)
          _Cell(
            o.label,
            car({...more, slot: o.id}, body: body),
            v,
            note: o.note,
          ),
    ];

    // Finished cars.
    final builds =
        <(String, String, Map<String, String>, Map<String, int>, String)>[
          ('Stock kei', 'hotHatch', {}, {}, 'Showroom White'),
          (
            'Turbo street: top-mount under a scoop',
            'hotHatch',
            {
              'engine': 'turboThree',
              'intercooler': 'top',
              'intake': 'pod',
              'strutBrace': 'bar',
              'bonnet': 'scoop',
              'exhaust': 'singleRound',
              'ride': 'lowered',
            },
            {'camCover': 0xFFC8302C, 'plugLeads': 0xFF2A62D8},
            'Arcade Night',
          ),
          (
            'Four-cylinder swap: front-mount, pod filter',
            'hotHatch',
            {
              'engine': 'fourSwap',
              'intercooler': 'front',
              'grille': 'intercooler',
              'intake': 'pod',
              'battery': 'race',
              'radiator': 'race',
              'strutBrace': 'bar',
              'exhaust': 'twin',
            },
            {'camCover': 0xFF1E5CB8, 'plugLeads': 0xFFF2D640},
            'Tangerine Cream',
          ),
          ('Electric', 'hotHatch', {'engine': 'electric'}, {}, 'Tricolour'),
          (
            'Off-road: lifted, skid plates, a spare under the floor',
            'hotHatch',
            {
              'ride': 'lifted',
              'skidPlates': 'plates',
              'spareWheel': 'under',
              'bumperF': 'bullBar',
              'tyre': 'offroad',
            },
            {'camCover': 0xFF1E8C8A},
            'Mustard Brick',
          ),
        ];
    List<_Cell> built(int i, List<String> views) {
      final (name, body, parts, colors, w) = builds[i];
      final d = car(parts, way: way(w), body: body);
      final e = CarKit.engineOf(d);
      return [
        for (final v in views)
          _Cell(
            name,
            d.copyWith(colors: {...d.colors, ...colors}),
            v,
            note:
                '${e.engine.label}, ${e.intake.label.toLowerCase()} intake'
                '${e.cooler == Intercooler.none ? '' : ', ${e.cooler.label.toLowerCase()} intercooler'}',
          ),
      ];
    }

    // What a grey box does not take, by reason.
    String swaps(String body) {
      final b = carBody(body)!;
      final no = <String, List<String>>{};
      for (final s in CarKit.engineSlots) {
        for (final o in s.options) {
          final why = CarKit.fitProblem(o, b);
          if (why != null) (no[why] ??= []).add('${s.label} "${o.label}"');
        }
      }
      return no.isEmpty
          ? 'Everything fits'
          : [for (final e in no.entries) 'No ${e.value.join(', ')}: ${e.key}']
                .join('. ');
    }

    final greys = [
      for (final b in carBodies)
        if (modelledBodies[b.id] == null) b.id,
    ];
    final hatch = buildCarModel(car(const {}));

    final sheets = <(String, String, String, List<(String, List<_Cell>)>)>[
      (
        'engine',
        'Car Creator, step 8: the engine bay, every option',
        'PS1 look, in the Hot Hatch\'s open bay (stock: '
            '${hatch.triangleCount} triangles shut + '
            '${hatch.bayTriangleCount} in the bay, drawn only while the '
            'bonnet is open). Each option from above with the bonnet '
            'taken off, then from the front corner with it up. Under '
            'each name: the car\'s triangles shut + the bay\'s.',
        [
          ('Engine', slotRow('engine')),
          (
            'Intake (on the turbo three)',
            slotRow('intake', more: {'engine': 'turboThree'}),
          ),
          (
            'Intercooler (turbo three; the front-mount shows in the '
                'intercooler grille)',
            [
              ...slotRow('intercooler', more: {'engine': 'turboThree'}),
              _Cell(
                'Front-mount behind its grille',
                car({
                  'engine': 'turboThree',
                  'intercooler': 'front',
                  'grille': 'intercooler',
                }),
                'nose',
                note: 'The grille that shows a core needs this intercooler',
              ),
              _Cell(
                'Top-mount under a bonnet scoop',
                car({
                  'engine': 'turboThree',
                  'intercooler': 'top',
                  'bonnet': 'scoop',
                }),
                'bay',
              ),
            ],
          ),
          (
            'Dress-up: strut brace, battery, radiator',
            [
              ...slotRow('strutBrace', views: ['bay']),
              ...slotRow('battery', views: ['battery']),
              ...slotRow('radiator', views: ['bayTop']),
              _Cell(
                'Vented bonnet, open',
                car({'bonnet': 'ventedRace'}),
                'bay',
              ),
              _Cell('Bonnet shut: no bay drawn', car(const {}), 'shut'),
            ],
          ),
          (
            'Engine cover and plug lead colours',
            [
              for (final (i, (c, l)) in [
                (0xFFC8302C, 0xFF202226),
                (0xFF1E5CB8, 0xFFF2D640),
                (0xFFD8B04A, 0xFFC8302C),
                (0xFF7A3FA8, 0xFF6FD070),
              ].indexed)
                _Cell(
                  i.isEven ? 'Twin-cam turbo three' : 'Stock three',
                  car(
                    {'engine': i.isEven ? 'turboThree' : 'stockThree'},
                    colors: {'camCover': c, 'plugLeads': l},
                  ),
                  'bayTop',
                ),
            ],
          ),
          (
            'Finished bays',
            [
              for (var i = 0; i < builds.length; i++)
                ...built(i, ['bay', 'full']),
            ],
          ),
        ],
      ),
      (
        'engine_under',
        'Car Creator, step 8: the underside, the grey boxes, game data',
        'From below (the ground taken away). The underside is laid out '
            'from the mounts alone: the exhaust runs down its tip\'s '
            'side, the tank and the spare on the other; a propshaft '
            'takes the middle where the engine is not at the driven '
            'axle.',
        [
          (
            'Underside: Hot Hatch',
            [
              _Cell('Stock', car(const {}), 'under'),
              _Cell('Stock, from the rear', car(const {}), 'underRear'),
              ...slotRow('skidPlates', views: ['under']).skip(1),
              ...slotRow('spareWheel', views: ['underRear']).skip(1),
              _Cell(
                'Twin tips',
                car({'exhaust': 'twin', 'bumperR': 'diffuser'}),
                'underRear',
              ),
              _Cell('Side exit', car({'exhaust': 'sideExit'}), 'under'),
              _Cell(
                'Electric: a battery pack, no exhaust',
                car({'engine': 'electric'}),
                'under',
              ),
              _Cell(
                'Lifted, skid plates, spare',
                car({
                  'ride': 'lifted',
                  'skidPlates': 'plates',
                  'spareWheel': 'under',
                }),
                'under',
              ),
            ],
          ),
          (
            'Underside: grey boxes',
            [
              for (final b in greys)
                _Cell(
                  carBody(b)!.label,
                  car(const {
                    'skidPlates': 'plates',
                    'spareWheel': 'under',
                  }, body: b),
                  'under',
                  note: buildCarModel(car(const {}, body: b))
                      .gameData['drivetrain']
                      .toString(),
                ),
            ],
          ),
          (
            'Grey boxes: the generic engine in the body\'s bay (bodies '
                'drawn clear: their covers are not modelled yet)',
            [
              for (final b in greys)
                _Cell(
                  carBody(b)!.label,
                  car(const {
                    'engine': 'turboThree',
                    'intercooler': 'top',
                  }, body: b),
                  'grey',
                  note: swaps(b),
                ),
            ],
          ),
        ],
      ),
    ];

    final renderer = Renderer();
    for (final (file, heading, sub, all) in sheets) {
      if (only.isNotEmpty && file != only) continue;
      final sections = [
        for (final s in all)
          if (pick.isEmpty || s.$1.contains(pick)) s,
      ];
      const rowH = label + ch;
      var h = 64.0;
      for (final (_, cells) in sections) {
        h += title + rowH * ((cells.length + cols - 1) ~/ cols);
      }
      final table = file == 'engine_under' && pick.isEmpty
          ? _dataTable(car)
          : const <String>[];
      final tableH = table.isEmpty ? 0.0 : 50 + table.length * 20.0;
      const w = cw * cols;
      final rec = ui.PictureRecorder();
      final canvas = ui.Canvas(rec);
      canvas.drawRect(
        ui.Rect.fromLTWH(0, 0, w, h + tableH),
        ui.Paint()..color = const ui.Color(_bg),
      );
      _text(canvas, heading, 12, 10, size: 19);
      _text(canvas, sub, 12, 38, size: 13, width: w - 24);
      var y = 64.0;
      for (final (name, cells) in sections) {
        _text(canvas, name, 12, y + 8, size: 15);
        y += title;
        for (final (i, cell) in cells.indexed) {
          final x = (i % cols) * cw, top = y + (i ~/ cols) * rowH;
          final d = cell.design;
          final c = await instantiateCar(buildCarModel(d));
          final m = c.model;
          final b = m.body;
          final lift = m.lift;
          final grey = modelledBodies[b.id] == null;
          final below = cell.view.startsWith('under');
          if (cell.view != 'shut' && cell.view != 'nose' && !below) {
            c.pose = cell.view == 'full'
                ? CarPose({m.bayAccess: 1})
                : CarPose.allOpen;
          }
          _text(canvas, cell.name, x + 8, top + 3, size: 12);
          _text(
            canvas,
            [
              '${m.triangleCount} + ${m.bayTriangleCount} tris',
              if (cell.note.isNotEmpty) cell.note,
            ].join('. '),
            x + 8,
            top + 20,
            size: 9.5,
            color: 0xFFDADADF,
            width: cw - 16,
          );
          final box = m.mounts.find(MountKind.engineBay) as BoxMount;
          final mid = (box.min + box.max) * 0.5 + Vector3(0, lift, 0);
          final nx = b.length / 2;
          // Yaw, pitch, metres across, what it looks at, what is hidden.
          final (yaw, pitch, span, target, hide) = switch (cell.view) {
            'bayTop' => (
              math.pi / 2,
              -1.2,
              0.98,
              mid + Vector3(0.0, 0, 0),
              const ['bonnet'],
            ),
            'bay' => (
              math.pi / 2 - 0.5,
              -0.8,
              1.12,
              mid + Vector3(0, 0.05, 0),
              const <String>[],
            ),
            'battery' => (
              math.pi / 2 + 0.5,
              -0.75,
              0.9,
              mid + Vector3(0, 0.05, 0),
              const ['bonnet'],
            ),
            'nose' => (
              math.pi / 2 - 0.3,
              -0.1,
              1.15,
              Vector3(nx, 0.42 + lift, 0),
              const <String>[],
            ),
            'shut' => (
              math.pi / 2 - 0.55,
              -0.45,
              2.6,
              Vector3(nx - 0.5, 0.6 + lift, 0),
              const <String>[],
            ),
            'under' => (
              0.3,
              1.05,
              3.5,
              Vector3(0, 0.2 + lift, 0),
              const <String>[],
            ),
            'underRear' => (
              math.pi + 0.5,
              0.8,
              2.6,
              Vector3(-nx * 0.45, 0.2 + lift, 0),
              const <String>[],
            ),
            'grey' => (
              box.place == EnginePlace.front
                  ? math.pi / 2 - 0.7
                  : -math.pi / 2 + 0.7,
              box.place == EnginePlace.underSeat ? -0.3 : -0.42,
              2.1,
              mid + Vector3(0, 0.1, 0),
              const <String>[],
            ),
            _ => (
              math.pi / 4,
              -0.3,
              3.9,
              Vector3(0.1, 0.7 + lift, 0),
              const <String>[],
            ),
          };
          final parts = c.root.byName();
          for (final e in parts.entries) {
            if (hide.any(e.key.startsWith)) e.value.visible = false;
          }
          // A grey box is solid: drawn clear, to show the engine in it.
          if (grey && !below) {
            final clear = Surface(
              color: 0xFFC8D0D8,
              lit: false,
              doubleSided: true,
              clear: const Clear(tint: 0.25, cover: 0.12, edge: 0.3, shine: 0),
            );
            for (final name in ['body', 'glass']) {
              parts[name]?.material = clear;
            }
          }
          final scene = Scene(
            sky: _bg,
            fogNear: 150,
            fogFar: 200,
            ambient: below ? 0xFFD0D4D8 : 0xFF9098A0,
            sunDirection: below
                ? Vector3(-0.3, 1, -0.35)
                : Vector3(-0.5, -1, -0.45),
          );
          if (!below) scene.root.add(floor);
          scene.root.add(c.root);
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
        y += rowH * ((cells.length + cols - 1) ~/ cols);
      }
      if (table.isNotEmpty) {
        _text(
          canvas,
          'Game data (CarModel.gameData; labels and estimates)',
          12,
          y + 8,
          size: 15,
        );
        var ty = y + 34.0;
        for (final line in table) {
          ty += _text(canvas, line, 12, ty, size: 11.5, width: w - 24) + 3;
        }
      }
      final img = await rec.endRecording().toImage(
        w.round(),
        (h + tableH).round(),
      );
      final png = await img.toByteData(format: ui.ImageByteFormat.png);
      File('$out/$file${pick.isEmpty ? '' : '_part'}.png')
          .writeAsBytesSync(png!.buffer.asUint8List());
    }
  }, timeout: const Timeout(Duration(minutes: 20)));
}

/// The game data in words: each engine on the Hot Hatch, then each grey
/// box as it comes.
List<String> _dataTable(
  CarDesign Function(Map<String, String>, {String body}) car,
) {
  String line(String name, CarDesign d) {
    final g = buildCarModel(d).gameData;
    final dt = g['drivetrain']! as Map, e = g['engine']! as Map;
    final m = g['mass']! as Map;
    final c = m['centre'] as List;
    return '$name: ${dt['layout']} (engine ${dt['enginePlace']}, '
        '${dt['driven']} wheels driven), ${e['kind']}'
        '${e['cylinders'] == 0 ? '' : ', ${e['cylinders']} cylinders, ${e['displacementCc']} cc, ${e['cams']} cam${e['cams'] == 1 ? '' : 's'}, ${e['aspiration']}'}'
        ', power class "${e['powerClass']}" (about ${e['powerKw']} kW), '
        'sound "${e['soundClass']}", exhaust ${e['exhaust']}; about '
        '${m['kerbKg']} kg, centre of mass ${c[0]} m ahead of the middle '
        'and ${c[1]} m up, ${((m['frontShare'] as num) * 100).round()} % '
        'on the front wheels';
  }

  return [
    for (final e in Engine.values)
      line(
        'Hot Hatch, ${e.label.toLowerCase()}',
        car({
          'engine': e.name,
          if (e == Engine.turboThree) 'intercooler': 'top',
        }),
      ),
    for (final b in carBodies)
      if (modelledBodies[b.id] == null)
        line(b.label, car(const {}, body: b.id)),
  ];
}
