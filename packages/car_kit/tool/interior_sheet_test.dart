// Review sheets for the cars' interiors (step 7), drawn with engine3d's
// renderer:
//   interior.png  every option of every interior slot on the Hot Hatch,
//               each from the cut-away or open-door view that shows it
//               best, right- and left-hand drive, finished interiors,
//               the grey boxes' generic cabins
//   seated.png  small, medium and tall Character Creator people in the
//               driver's seat (through the open door, through the glass,
//               cut away), passengers, and the fit test's results
//
//   flutter test tool/interior_sheet_test.dart --dart-define=OUT=/some/dir
//   (ONLY=interior or seated draws one sheet)
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:car_kit/car_kit.dart';
import 'package:character_kit/facet.dart';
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

/// Who sits where: a person and the seat's id.
typedef _Sit = (FacetSpec spec, String seat);

/// A cell: its name, a note, the car, the view, whether the doors are
/// open, and who sits in it.
class _Cell {
  _Cell(
    this.name,
    this.design,
    this.view, {
    this.note = '',
    this.open = false,
    this.sitters = const [],
  });
  final String name, note, view;
  final CarDesign design;
  final bool open;
  final List<_Sit> sitters;
}

/// The small-to-tall sample: the three base bodies at the proportion
/// sliders' ends and middle.
List<(String, FacetSpec)> sample() => [
  for (final (n, d) in [
    ('Juno', junoDesign),
    ('Kei', keiDesign),
    ('Bo', boDesign),
  ])
    for (final k in [Proportions.min, 1.0, Proportions.max])
      (
        '$n x$k',
        d
            .copyWith(
              proportions: Proportions(height: k, legs: k),
            )
            .toSpec(),
      ),
];

/// What is taken off a car for a cut-away view, by the start of its
/// pieces' names.
const _top = ['roof', 'headliner', 'glass', 'visor', 'louvre'];
const _back = ['hatch', 'panel.rear', 'light.tail', 'lens.tail', 'plate.rear'];

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const out = String.fromEnvironment('OUT', defaultValue: '.');
  const only = String.fromEnvironment('ONLY');
  const pick = String.fromEnvironment('SECTION');

  test('interior sheets', () async {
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
    // The options' cars: a warm cabin so the parts read.
    const warm = {
      'paint': 0xFF2BA8A4,
      'accent': 0xFFF2A21E,
      'interior': 0xFF8C8172,
      'seat': 0xFF7A4A34,
      'seat2': 0xFFD8B078,
    };
    CarDesign car(
      Map<String, String> parts, {
      Map<String, int> colors = warm,
      CarColorway? way,
      String body = 'hotHatch',
    }) {
      var d = CarDesign(parts: {'body': body, ...base});
      if (way != null) d = way.applyTo(d);
      return CarKit.repair(
        d.copyWith(
          parts: {...d.parts, ...parts},
          colors: {...d.colors, if (way == null) ...colors},
        ),
      );
    }

    final stock = buildCarModel(car(const {})).triangleCount;
    List<_Cell> slotRow(
      String slot,
      String view, {
      Map<String, String> more = const {},
      bool open = false,
    }) => [
      for (final o in CarKit.slot(slot)!.options)
        _Cell(
          o.label,
          car({...more, slot: o.id}),
          view,
          note: o.note,
          open: open,
        ),
    ];

    final people = sample();
    FacetSpec who(String name) => people.firstWhere((p) => p.$1 == name).$2;
    final small = who('Juno x0.85'), mid = who('Kei x1.0');
    final tall = who('Kei x1.15'), tiny = who('Bo x0.85');

    // Finished interiors.
    final builds =
        <(String, Map<String, String>, Map<String, int>, CarColorway)>[
          (
            'Kei stock: a bench in velour',
            {'seats': 'bench', 'seatCover': 'velour', 'shifter': 'column'},
            {'seat': 0xFF5A4A6E, 'seat2': 0xFF8E7CA8, 'interior': 0xFF4A4654},
            way('Showroom White'),
          ),
          (
            'Race: buckets, cage, harness, deep dish',
            {
              'seats': 'racing',
              'harness': 'fourPoint',
              'rollCage': 'full',
              'steering': 'deepDish',
              'shifter': 'short',
              'shiftKnob': 'tall',
              'dash': 'gaugePod',
              'rearCabin': 'cargoFloor',
              'mats': 'chequer',
              'wing': 'gtLow',
              'ride': 'lowered',
            },
            {'seat': 0xFF1E1E22, 'seat2': 0xFFC8302C, 'interior': 0xFF2E2A30},
            way('Arcade Night'),
          ),
          (
            'Retro: corduroy, a thin wooden wheel',
            {
              'seats': 'splitBench',
              'seatCover': 'corduroy',
              'steering': 'thinRetro',
              'shifter': 'column',
              'shiftKnob': 'ball',
              'trimStyle': 'chrome',
            },
            {'seat': 0xFF9A7A52, 'seat2': 0xFFC8A878, 'interior': 0xFF5C4038},
            way('Mustard Brick'),
          ),
          (
            'VIP: quilted captain chairs',
            {
              'seats': 'captain',
              'seatCover': 'quilted',
              'steering': 'threeSpoke',
              'shiftKnob': 'clear',
              'dash': 'screen',
              'mats': 'chequer',
              'ride': 'lowered',
            },
            {'seat': 0xFFB88A5A, 'seat2': 0xFF1E6E64, 'interior': 0xFF3A3A34},
            way('Midnight Cherry'),
          ),
          (
            'Cargo van: fold-flat, check cloth',
            {
              'seats': 'buckets',
              'seatCover': 'check',
              'rearCabin': 'foldFlat',
              'rollCage': 'none',
              'roofRack': 'rack',
            },
            {'seat': 0xFF2E4A8C, 'seat2': 0xFFE0D8C8, 'interior': 0xFF4A4C50},
            way('Tricolour'),
          ),
          (
            'Street: velour buckets, a small wheel',
            {
              'seatCover': 'velour',
              'steering': 'smallRace',
              'shifter': 'short',
              'shiftKnob': 'clear',
              'rollCage': 'half',
              'dash': 'gaugePod',
            },
            {'seat': 0xFF3A3050, 'seat2': 0xFF9EE6C8, 'interior': 0xFF3A3050},
            way('Grape Soda'),
          ),
        ];
    _Cell built(int i, String view, {bool open = false, bool lhd = false}) {
      final (name, parts, colors, w) = builds[i];
      final d = car({...parts, if (lhd) 'drive': 'lhd'}, way: w);
      return _Cell(
        lhd ? '$name (left-hand drive)' : name,
        d.copyWith(colors: {...d.colors, ...colors}),
        view,
        open: open,
      );
    }

    // What repair swapped on a grey box, and why.
    const greyParts = {
      'seats': 'captain',
      'seatCover': 'quilted',
      'steering': 'threeSpoke',
      'rollCage': 'full',
      'rearCabin': 'cargoFloor',
      'dash': 'gaugePod',
    };
    String swaps(String body) {
      final b = carBody(body)!;
      final no = [
        for (final e in greyParts.entries)
          if (CarKit.slot(e.key)!.option(e.value) case final o?)
            if (CarKit.fitProblem(o, b) case final why?) '${o.label}: $why',
      ];
      return no.isEmpty ? 'everything fits' : 'no ${no.join('; no ')}';
    }

    String fitLine(String body, Map<String, String> parts) {
      final m = buildCarModel(car(parts, body: body));
      return [
        for (final s in m.seats)
          '${s.id}: to ${(s.tallest * 100).round()} cm'
              '${s.driver ? ' (drives from ${(s.shortest * 100).round()} cm)' : ''}',
      ].join('; ');
    }

    final sheets = <(String, String, String, List<(String, List<_Cell>)>)>[
      (
        'interior',
        'Car Creator, step 7: the interior, every option',
        'PS1 look, on the Hot Hatch (stock: $stock triangles), cut away '
            'or with the doors open. Every part is built from the body\'s '
            'cabin mount alone. Under each name: the whole car\'s '
            'triangles (and the change from stock).',
        [
          (
            'Seats (front; the rear seat where the body has one)',
            [
              ...slotRow('seats', 'seats'),
              _Cell(
                'Racing buckets, from behind',
                car({'seats': 'racing', 'harness': 'fourPoint'}),
                'seatsRear',
              ),
            ],
          ),
          (
            'Seat cover (the door cards are panelled to match)',
            [
              ...slotRow('seatCover', 'seats'),
              for (final c in [SeatCover.quilted, SeatCover.check])
                _Cell(
                  '${c.label}: the door card',
                  car({'seatCover': c.name}),
                  'door',
                  open: true,
                ),
            ],
          ),
          ('Steering wheel', slotRow('steering', 'wheel')),
          (
            'Gear lever and knob',
            [...slotRow('shifter', 'lever'), ...slotRow('shiftKnob', 'knob')],
          ),
          (
            'Dash (dials are ticks and a needle; no lettering)',
            slotRow('dash', 'dash'),
          ),
          (
            'Mats, roll cage, harness',
            [
              ...slotRow('mats', 'mats'),
              ...slotRow('rollCage', 'cage').skip(1),
              _Cell(
                'Full cage, doors open',
                car({'rollCage': 'full', 'seats': 'racing'}),
                'doorIn',
                open: true,
              ),
              _Cell(
                'Four-point harness (on the racing buckets)',
                car({'seats': 'racing', 'harness': 'fourPoint'}),
                'seats',
                note:
                    'On other seats: ${CarKit.comboProblem(car({'seats': 'buckets'}), CarKit.slot('harness')!.options.last)}',
              ),
            ],
          ),
          (
            'Rear',
            [
              ...slotRow('rearCabin', 'rear'),
              for (final o in RearCabin.values)
                _Cell(
                  '${o.label}, hatch open',
                  car({'rearCabin': o.name}),
                  'boot',
                  open: true,
                ),
            ],
          ),
          (
            'Right-hand drive (the default) and left-hand drive: the '
                'cabin mirrors',
            [
              for (final d in Drive.values) ...[
                _Cell(d.label, car({'drive': d.name}), 'above'),
                _Cell(
                  '${d.label}: through the windscreen',
                  car({'drive': d.name}),
                  'screen',
                ),
                _Cell(
                  "${d.label}: in at the driver's door",
                  car({'drive': d.name, 'dash': 'gaugePod'}),
                  'doorIn',
                  open: true,
                ),
              ],
            ],
          ),
          (
            'Finished interiors, cut away',
            [for (var i = 0; i < builds.length; i++) built(i, 'above')],
          ),
          (
            "In at the driver's door",
            [
              for (var i = 0; i < builds.length; i++)
                built(i, 'doorIn', open: true, lhd: i == 3),
            ],
          ),
          (
            'Shut, through the tinted glass',
            [for (var i = 0; i < builds.length; i++) built(i, 'glass')],
          ),
          (
            'All open, from behind',
            [
              for (var i = 0; i < builds.length; i++)
                built(i, 'openRear', open: true),
            ],
          ),
          (
            'The grey boxes: a generic cabin from each cabin mount (the '
                'box drawn clear); what a cabin has no room for is '
                'swapped by repair, and says why',
            [
              for (final b in carBodies.skip(1))
                _Cell(
                  b.label,
                  car(greyParts, body: b.id),
                  'grey',
                  note: swaps(b.id),
                ),
            ],
          ),
        ],
      ),
      (
        'seated',
        'Car Creator, step 7: seating',
        'Character Creator people sat with the car\'s sit pose: hips on '
            'the seat spot, feet on the pedals, hands on the wheel. The '
            'seat slides, drops and reclines for them; the car never '
            'changes size.',
        [
          (
            'Small, medium and tall in the driver\'s seat, through the '
                'open door',
            [
              for (final (n, s) in [
                ('Small (Bo x0.85)', tiny),
                ('Small (Juno x0.85)', small),
                ('Medium (Kei x1.0)', mid),
                ('Tall (Kei x1.15)', tall),
              ])
                _Cell(
                  n,
                  car(const {}),
                  'doorSide',
                  open: true,
                  sitters: [(s, 'front.right')],
                ),
              _Cell(
                'Medium, left-hand drive',
                car({'drive': 'lhd'}),
                'doorSide',
                open: true,
                sitters: [(mid, 'front.left')],
              ),
              _Cell(
                'Tall in a racing bucket, full cage',
                car({
                  'seats': 'racing',
                  'harness': 'fourPoint',
                  'rollCage': 'full',
                  'steering': 'deepDish',
                }),
                'doorSide',
                open: true,
                sitters: [(tall, 'front.right')],
              ),
            ],
          ),
          (
            'The same, cut away from the side',
            [
              for (final (n, s) in [
                ('Small (Bo x0.85)', tiny),
                ('Small (Juno x0.85)', small),
                ('Medium (Kei x1.0)', mid),
                ('Tall (Kei x1.15)', tall),
              ])
                _Cell(
                  n,
                  car(const {}),
                  'cutSide',
                  sitters: [(s, 'front.right')],
                ),
              _Cell(
                'Medium: hands on the wheel',
                car(const {}),
                'hands',
                sitters: [(mid, 'front.right')],
              ),
              _Cell(
                'Tall: a small race wheel',
                car({'steering': 'smallRace', 'seats': 'racing'}),
                'hands',
                sitters: [(tall, 'front.right')],
              ),
            ],
          ),
          (
            'From outside, through the tinted glass',
            [
              for (final (n, s) in [
                ('Small (Juno x0.85)', small),
                ('Medium (Kei x1.0)', mid),
                ('Tall (Kei x1.15)', tall),
              ])
                _Cell(
                  n,
                  car(const {}),
                  'glassSide',
                  sitters: [(s, 'front.right')],
                ),
              _Cell(
                'Medium, three-quarter',
                car(const {}, way: way('Tangerine Cream')),
                'glass',
                sitters: [(mid, 'front.right')],
              ),
              _Cell(
                'A full car, through the windscreen',
                car(const {}, way: way('Seafoam Coral')),
                'screen',
                sitters: [
                  (mid, 'front.right'),
                  (small, 'front.left'),
                  (tiny, 'rear.left'),
                  (who('Juno x1.0'), 'rear.right'),
                ],
              ),
              _Cell(
                'A full car, cut away',
                car(const {}, way: way('Seafoam Coral')),
                'above',
                sitters: [
                  (mid, 'front.right'),
                  (small, 'front.left'),
                  (tiny, 'rear.left'),
                  (who('Juno x1.0'), 'rear.right'),
                ],
              ),
            ],
          ),
          (
            'Other seats and bodies (grey boxes drawn clear)',
            [
              _Cell(
                'A bench: driver and passenger',
                car({'seats': 'bench', 'shifter': 'column'}),
                'above',
                sitters: [(mid, 'front.right'), (small, 'front.left')],
              ),
              _Cell(
                'Captain chairs',
                car({'seats': 'captain', 'seatCover': 'quilted'}),
                'cutSide',
                sitters: [(mid, 'front.right')],
              ),
              for (final body in [
                'keiTruck',
                'roadster',
                'tallWagon',
                'microVan',
              ])
                _Cell(
                  '${carBody(body)!.label}: tall',
                  car(const {}, body: body),
                  'greySide',
                  note: fitLine(body, const {}),
                  sitters: [(tall, 'driver')],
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
      // The fit test's table under the seated sheet.
      final table = file == 'seated' ? _fitTable(people) : const <String>[];
      final tableH = table.isEmpty ? 0.0 : 50 + table.length * 34.0;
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
          if (cell.open) c.pose = CarPose.allOpen;
          final m = c.model;
          final b = m.body;
          final lift = m.lift;
          final tris = m.triangleCount;
          final own = buildCarModel(car(const {}, body: d.body)).triangleCount;
          final cab = m.mounts.cabin;
          final dz = cab.driverSide.sign;
          final drv = m.driverSeat.hip;
          // Who sits in it.
          final sat = <FacetCharacter>[];
          final notes = <String>[];
          for (final (spec, id) in cell.sitters) {
            final seat = id == 'driver'
                ? m.driverSeat
                : m.seats.firstWhere((s) => s.id == id);
            final p = await instantiateFacet(
              FacetModel.holding(
                spec,
                FacetLook.ps1,
                left: seat.driver,
                right: seat.driver,
              ),
            );
            final pose = seatCharacter(p, c, seat);
            sat.add(p);
            final f = pose.fit;
            notes.add(
              '${(spec.height * 100).round()} cm: '
              '${f.fits ? 'fits' : 'does not fit (${f.why})'}'
              '${f.slide.abs() > 0.004 ? ', slid ${(f.slide * 1000).round()} mm' : ''}'
              '${f.drop > 0.001 ? ', dropped ${(f.drop * 1000).round()} mm' : ''}'
              '${f.recline > seat.recline + 0.005 ? ', reclined to ${(f.recline * 180 / math.pi).round()} deg' : ''}'
              ', ${((f.roof - f.headTop) * 1000).round()} mm headroom',
            );
          }
          final note = [
            if (cell.sitters.isEmpty)
              '$tris tris (${tris - own >= 0 ? '+' : ''}${tris - own})',
            if (cell.note.isNotEmpty) cell.note,
            ...notes,
          ].join('. ');
          _text(canvas, cell.name, x + 8, top + 3, size: 12);
          _text(
            canvas,
            note,
            x + 8,
            top + 20,
            size: 9.5,
            color: 0xFFDADADF,
            width: cw - 16,
          );
          final nx = b.length / 2;
          final hub = cab.columnTo + Vector3(0, lift, 0);
          // A view: yaw (as for a right-hand-drive car: mirrored for
          // left-hand drive), pitch, metres across, what it looks at,
          // what is taken off.
          final (yaw0, pitch, span, target, hide) = switch (cell.view) {
            'seats' => (
              math.pi / 2 - 0.7,
              -0.5,
              2.5,
              Vector3(drv.x - 0.35, 0.6 + lift, 0),
              [..._top, 'door.right', 'mirror.right', 'dash', 'cowl'],
            ),
            'seatsRear' => (
              -math.pi / 2 - 0.6,
              -0.45,
              2.3,
              Vector3(drv.x - 0.1, 0.65 + lift, 0),
              [..._top, ..._back, 'seat.rear', 'seatbase.rear', 'quarter.left'],
            ),
            'wheel' => (
              -math.pi / 2 + 0.35,
              -0.22,
              0.95,
              hub + Vector3(0, 0.02, -dz * 0.04),
              [..._top, ..._back, 'seat', 'quarter', 'door'],
            ),
            'lever' => (
              -math.pi / 2 + 0.5,
              -0.5,
              1.15,
              Vector3(drv.x + 0.42, 0.5 + lift, dz * 0.08),
              [..._top, ..._back, 'seat', 'quarter', 'door'],
            ),
            'knob' => (
              -math.pi / 2 + 0.5,
              -0.4,
              0.6,
              Vector3(drv.x + 0.4, 0.5 + lift, 0),
              [..._top, ..._back, 'seat', 'quarter', 'door'],
            ),
            'dash' => (
              -math.pi / 2 + 0.3,
              -0.3,
              1.25,
              Vector3(cab.dashX, cab.dashTopY - 0.05 + lift, 0),
              [..._top, ..._back, 'seat', 'quarter', 'door'],
            ),
            'mats' => (
              math.pi / 2 - 0.4,
              -1.0,
              2.6,
              Vector3(drv.x + 0.1, 0.3 + lift, 0),
              [..._top, 'dash', 'cowl', 'bonnet'],
            ),
            'cage' => (
              -math.pi / 2 - 0.75,
              -0.4,
              3.0,
              Vector3(-0.3, 0.8 + lift, 0),
              [..._top, 'door.left', 'mirror.left', 'quarter.left'],
            ),
            'rear' => (
              -math.pi / 2 - 0.6,
              -0.55,
              2.5,
              Vector3(-0.75, 0.55 + lift, 0),
              [..._top, ..._back],
            ),
            'boot' => (
              -math.pi / 2 - 0.35,
              -0.32,
              3.3,
              Vector3(-nx + 0.9, 0.8 + lift, 0),
              const <String>[],
            ),
            'above' => (
              math.pi / 2 - 0.5,
              -0.95,
              3.3,
              Vector3(-0.1, 0.6 + lift, 0),
              _top,
            ),
            'screen' => (
              math.pi / 2 + 0.22,
              -0.2,
              1.9,
              Vector3(0.5, 0.85 + lift, 0),
              const <String>[],
            ),
            'door' => (
              -1.0,
              -0.12,
              1.6,
              Vector3(0.3, 0.62 + lift, 1.0),
              const <String>[],
            ),
            'doorIn' => (
              -0.5,
              -0.3,
              2.3,
              Vector3(0.45, 0.6 + lift, 0.45),
              const <String>[],
            ),
            'doorSide' => (
              -0.32,
              -0.18,
              2.2,
              Vector3(drv.x + 0.2, 0.75 + lift, 0.45),
              const <String>[],
            ),
            'cutSide' => (
              0.0,
              -0.06,
              2.1,
              Vector3(drv.x + 0.2, 0.75 + lift, 0),
              [
                'door.right',
                'glass',
                'mirror.right',
                'seat.front.left',
                'seatback.front.left',
                'quarter.right',
                'visor',
              ],
            ),
            'hands' => (
              0.55,
              -0.5,
              1.35,
              hub + Vector3(-0.25, -0.05, 0),
              [..._top, 'door.right', 'mirror.right'],
            ),
            'glassSide' => (
              0.25,
              -0.08,
              2.4,
              Vector3(drv.x + 0.1, 0.85 + lift, 0),
              const <String>[],
            ),
            'glass' => (
              math.pi / 4,
              -0.2,
              3.0,
              Vector3(0.1, 0.85 + lift, 0),
              const <String>[],
            ),
            'openRear' => (
              -math.pi / 2 - 0.6,
              -0.3,
              4.2,
              Vector3(-0.1, 0.9 + lift, 0),
              const <String>[],
            ),
            'grey' => (
              math.pi / 2 - 0.6,
              -0.5,
              3.6,
              Vector3(0, 0.75 + lift, 0),
              const <String>[],
            ),
            'greySide' => (
              0.3,
              -0.12,
              3.4,
              Vector3(0, 0.85 + lift, 0),
              const <String>[],
            ),
            _ => (
              math.pi / 4,
              -0.22,
              3.6,
              Vector3(0.2, 0.8 + lift, 0),
              const <String>[],
            ),
          };
          final yaw = dz > 0 ? yaw0 : math.pi - yaw0;
          target.z *= dz;
          bool off(String name) => hide.any(
            (h) => name.startsWith(
              dz > 0
                  ? h
                  : (h.contains('.right')
                        ? h.replaceAll('.right', '.left')
                        : h.replaceAll('.left', '.right')),
            ),
          );
          final parts = c.root.byName();
          for (final e in parts.entries) {
            if (off(e.key)) e.value.visible = false;
          }
          // A grey box is solid: drawn clear, to show the cabin in it.
          if (modelledBodies[b.id] == null) {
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
          for (final p in sat) {
            p.dispose();
          }
        }
        y += rowH * ((cells.length + cols - 1) ~/ cols);
      }
      if (table.isNotEmpty) {
        _text(canvas, 'The fit test (test/fit_test.dart)', 12, y + 8, size: 15);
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

/// The fit test's results in words: per body, each seat's tallest
/// sitter and who of the sample fits it.
List<String> _fitTable(List<(String, FacetSpec)> people) {
  final out = <String>[
    'The sample: ${[for (final (n, s) in people) '$n ${(s.height * 100).round()} cm'].join(', ')}.',
  ];
  for (final b in carBodies) {
    final m = buildCarModel(CarKit.repair(CarDesign(parts: {'body': b.id})));
    final cab = m.mounts.cabin;
    final parts = <String>[];
    for (final s in m.seats) {
      final seat = s.copyWith(hip: s.hip - Vector3(0, m.lift, 0));
      final no = [
        for (final (n, spec) in people)
          if (!fitSeat(cab, m.interior, seat, Sitter.of(spec)).fits) n,
      ];
      final set = [
        for (final (_, spec) in people)
          fitSeat(cab, m.interior, seat, Sitter.of(spec)),
      ];
      final moved = set
          .where((f) => f.drop > 0 || f.recline > s.recline)
          .length;
      parts.add(
        '${s.id}${s.driver ? ' (driver)' : ''}: tallest '
        '${(s.tallest * 100).round()} cm'
        '${s.driver ? ', shortest driver ${(s.shortest * 100).round()} cm' : ''}'
        ', $moved of ${people.length} need the seat down or back'
        '${no.isEmpty ? ', all fit' : ', does not fit: ${no.join(', ')}'}',
      );
    }
    out.add(
      '${b.label} (roof lining ${(cab.headroomY * 1000).round()} mm): ${parts.join('.  ')}',
    );
  }
  return out;
}
