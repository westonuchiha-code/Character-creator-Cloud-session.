// Loadout sheets: each loadout's moves as the stage plays them (bare
// hands, a sword, two swords, a sword and a shield, a vape wand), each
// cell a moment of a move from the front or three-quarters.
//
//   cd apps/character_creator && flutter test tool/loadout_sheet_test.dart
//     --dart-define=OUT=/some/dir --dart-define=SHEET=guards|half|final
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:character_creator/src/moves/gear_moves.dart';
import 'package:character_creator/src/moves/moves.dart';
import 'package:character_creator/src/moves/rig.dart';
import 'package:character_kit/facet.dart';
import 'package:engine3d/engine3d.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' hide Action;

const _out = String.fromEnvironment('OUT', defaultValue: 'build/loadout');
const _which = String.fromEnvironment('SHEET', defaultValue: 'guards');
const _tag = '';

const _cell = 360, _gap = 4, _head = 34, _label = 24;
const _bg = 0xFF3A3F47;
const _front = 0.0, _threeQ = -0.65;

/// One picture: [who] holding [right] and [left], in move [move] at
/// [t] seconds, seen from [yaw]; [hand] frames the right hand (or the
/// left with 'L'), else the whole body.
class _Shot {
  const _Shot(
    this.label,
    this.move,
    this.t,
    this.yaw, {
    this.who = 'Juno',
    this.right = 'shortSword',
    this.left = 'roundShield',
    this.leftSword,
    this.hand = '',
    this.options = const {},
  });
  final String label, move, who, hand;
  final String? right, left, leftSword;
  final double t, yaw;
  final Map<String, double> options;
}

Mesh _disc(double r, [int n = 28]) {
  final b = MeshBuilder();
  final c = b.vertex(0, 0, 0, 0, 1, 0, 0, 0);
  for (var i = 0; i <= n; i++) {
    final a = 2 * math.pi * i / n;
    b.vertex(math.cos(a) * r, 0, -math.sin(a) * r, 0, 1, 0, 0, 0);
  }
  for (var i = 0; i < n; i++) {
    b.triangle(c, c + 2 + i, c + 1 + i);
  }
  return b.build();
}

TextPainter _text(String s, double size) => TextPainter(
  text: TextSpan(
    text: s,
    style: TextStyle(
      fontFamily: 'Sheet',
      fontSize: size,
      color: const Color(0xFFF2F2F4),
    ),
  ),
  textDirection: TextDirection.ltr,
)..layout(maxWidth: _cell - 6.0);

final _r = Renderer();

Future<ui.Image> _shoot(_Shot s) async {
  final design = facetBaseDesigns.firstWhere((d) => d.name == s.who);
  final look = FacetLook.ps1;
  final c = await instantiateFacet(
    FacetModel.holding(
      design.toSpec(),
      look,
      right: s.right != null,
      left: s.leftSword != null,
    ),
  );
  final carried = <Weapon>[
    if (s.right != null)
      await instantiateWeapon(
        buildWeaponModel(WeaponDesign(s.right!, '', '', const {}, s.options))!,
      ),
    if (s.left != null)
      await instantiateWeapon(buildWeaponModel(WeaponDesign(s.left!))!),
  ];
  for (final w in carried) {
    attachWeapon(c, w);
  }
  if (s.leftSword != null) {
    final w = await instantiateWeapon(
      buildWeaponModel(WeaponDesign(s.leftSword!))!,
    );
    attachWeapon(c, w, left: true);
    carried.add(w);
  }
  final rig = Character(
    'human',
    c.root,
    c.joints,
    c.rest,
    c.hipsY,
    liftRef: FacetCharacter.liftRef,
  );
  final m = gearMove(
    moveById(s.move)!,
    sword: s.right != null,
    shield: s.left != null,
    loadout: loadoutOf(
      sword: s.right != null,
      shield: s.left != null,
      leftSword: s.leftSword != null,
      vape: weaponType(s.right)?.kind == WeaponKind.vape,
    ),
  );
  final clip = buildClip(m, rig);
  restPose(rig);
  clip.apply(s.t);
  c.animate(0);
  final scene = Scene(sky: _bg, fogNear: 50, fogFar: 90)
    ..root.add(
      Node(
        mesh: _disc(1.6),
        material: Surface(color: 0xFF5A6070, lit: false),
        position: Vector3(0, -0.003, 0),
        layer: -1,
      ),
    )
    ..root.add(c.root);
  final h = c.model.spec.height;
  Vector3 target;
  double span;
  if (s.hand.isNotEmpty) {
    Matrix4? at;
    c.root.visit(Matrix4.identity(), (n, w) {
      if (identical(n, c.joints['hand${s.hand}'])) at = w.clone();
    });
    target = at!.getTranslation();
    span = h * 0.28;
  } else {
    target = Vector3(0, h * 0.55, 0);
    span = h * 1.25;
  }
  const fov = 26.0;
  final cam = Camera(yaw: s.yaw, pitch: -0.08, fov: fov);
  cam.position =
      target - cam.forward * (span / 2 / math.tan(fov / 2 * math.pi / 180));
  final pr = ui.PictureRecorder();
  _r.paint(
    ui.Canvas(pr),
    const ui.Size(_cell * 2.0, _cell * 2.0),
    scene,
    cam,
    look.render.copyWith(fog: false),
  );
  final pic = pr.endRecording();
  final img = await pic.toImage(_cell * 2, _cell * 2);
  pic.dispose();
  _r.clearCache();
  for (final w in carried) {
    w.dispose();
  }
  c.dispose();
  return img;
}

Future<void> _sheet(
  String name,
  String title,
  List<_Shot> shots, {
  int cols = 4,
}) async {
  final rows = (shots.length / cols).ceil();
  final width = _gap + cols * (_cell + _gap);
  final height = _head + rows * (_cell + _label + _gap) + _gap;
  final rec = ui.PictureRecorder();
  final canvas = ui.Canvas(rec)
    ..drawRect(
      ui.Rect.fromLTWH(0, 0, width.toDouble(), height.toDouble()),
      ui.Paint()..color = const ui.Color(0xFF1C1F24),
    );
  _text(title, 20).paint(canvas, const ui.Offset(8, 7));
  final keep = <ui.Image>[];
  for (final (i, s) in shots.indexed) {
    final img = await _shoot(s);
    keep.add(img);
    final x = _gap + (i % cols) * (_cell + _gap) + 0.0;
    final y = _head + (i ~/ cols) * (_cell + _label + _gap) + 0.0;
    canvas.drawImageRect(
      img,
      ui.Rect.fromLTWH(0, 0, _cell * 2.0, _cell * 2.0),
      ui.Rect.fromLTWH(x, y, _cell + 0.0, _cell + 0.0),
      ui.Paint()..filterQuality = ui.FilterQuality.medium,
    );
    _text(s.label, 14).paint(canvas, ui.Offset(x + 3, y + _cell + 3.0));
  }
  final sheet = await rec.endRecording().toImage(width, height);
  final bytes = await sheet.toByteData(format: ui.ImageByteFormat.png);
  File('$_out/$name$_tag.png').writeAsBytesSync(bytes!.buffer.asUint8List());
  sheet.dispose();
  for (final i in keep) {
    i.dispose();
  }
}

List<_Shot> _both(
  String label,
  String move,
  double t, {
  String who = 'Juno',
  String? right = 'shortSword',
  String? left = 'roundShield',
  String? leftSword,
  String hand = '',
  Map<String, double> options = const {},
  double side = _threeQ,
}) => [
  for (final (yaw, v) in [(_front, 'front'), (side, '3/4')])
    _Shot(
      '$label, $v',
      move,
      t,
      yaw,
      who: who,
      right: right,
      left: left,
      leftSword: leftSword,
      hand: hand,
      options: options,
    ),
];

/// A loadout's gear: (label, right, left shield, left sword).
const _kits = <(String, String?, String?, String?)>[
  ('bare hands', null, null, null),
  ('sword', 'shortSword', null, null),
  ('two swords', 'shortSword', null, 'shortSword'),
  ('sword, shield', 'shortSword', 'roundShield', null),
  ('vape', 'steelPen', null, null),
];

List<_Shot> _kit(
  (String, String?, String?, String?) k,
  String label,
  String move,
  double t, {
  bool both = true,
}) => both
    ? _both(
        '${k.$1}: $label',
        move,
        t,
        right: k.$2,
        left: k.$3,
        leftSword: k.$4,
      )
    : [
        _Shot(
          '${k.$1}: $label',
          move,
          t,
          _threeQ,
          right: k.$2,
          left: k.$3,
          leftSword: k.$4,
        ),
      ];

/// The time of the guard's middle, the hit's blow, the attack's cut.
double _mid(String id) => switch (id) {
  'guard' => 0.5,
  'hit' => 0.16,
  'attack' => 0.5,
  'castMagic' => 1.0,
  'victory' => 1.2,
  _ => 0.0,
};

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('loadout sheets', () async {
    final l = FontLoader('Sheet');
    final f = File(r'C:\Windows\Fonts\arial.ttf');
    if (f.existsSync()) {
      l.addFont(Future.value(ByteData.sublistView(f.readAsBytesSync())));
    }
    await l.load();
    Directory(_out).createSync(recursive: true);
    final sword = _kits[1], dual = _kits[2], shield = _kits[3];
    final bare = _kits[0], vape = _kits[4];
    // Vape magic (moves_vape.dart): Juno and Bo with a pen, frame by
    // frame (SHEET=vape:<move>[+<move>...]:<file>:<t,t,...>[/<t,...>]
    // [:yaw]: a row of times per move, each for Juno, then Bo).
    if (_which.startsWith('vape:')) {
      final p = _which.split(':');
      final ids = p[1].split('+');
      final times = [
        for (final row in p[3].split('/'))
          [for (final t in row.split(',')) double.parse(t)],
      ];
      final yaw = p.length > 4 ? double.parse(p[4]) : _threeQ;
      await _sheet(p[2], '${ids.join(', ')} (vape wand): Juno, Bo', [
        for (final (i, id) in ids.indexed)
          for (final who in ['Juno', 'Bo'])
            for (final t in times[i])
              _Shot(
                '$id, $who ${t.toStringAsFixed(2)} s',
                id,
                t,
                yaw,
                who: who,
                right: 'steelPen',
                left: null,
              ),
      ], cols: times.first.length);
      return;
    }
    if (_which == 'guards') {
      await _sheet('progress_1', 'Juno guards', [
        ..._kit(shield, 'guard', 'guard', 0.5),
        ..._kit(sword, 'guard', 'guard', 0.5),
        ..._kit(dual, 'guard', 'guard', 0.5),
        ..._kit(bare, 'guard', 'guard', 0.5),
      ]);
    } else if (_which == 'half') {
      final dl = moveById('attack')!.duration;
      await _sheet('progress_2', 'Halfway: two swords, bare hands, vape', [
        ..._kit(dual, 'idle', 'battleIdle', 0),
        for (final t in [0.3, 0.5, 1.0, 1.25])
          ..._kit(
            dual,
            'attack ${t.toStringAsFixed(2)} s',
            'attack',
            t,
            both: false,
          ),
        ..._kit(dual, 'victory', 'victory', 1.2),
        ..._kit(bare, 'idle', 'battleIdle', 0),
        ..._kit(vape, 'cast', 'castMagic', 1.0),
        ..._kit(vape, 'heal', 'heal', 1.3),
        ..._kit(sword, 'idle', 'battleIdle', 0),
      ]);
      // ignore: avoid_print
      print('dual attack: $dl s as keyed');
    } else {
      await _sheet(
        'loadouts',
        'Loadouts: idle, attack, guard, hit, victory (3/4)',
        [
          for (final k in _kits)
            for (final id in [
              'battleIdle',
              k == vape
                  ? 'castMagic'
                  : k == bare
                  ? 'punch'
                  : 'attack',
              'guard',
              'hit',
              'victory',
            ])
              ..._kit(k, id, id, id == 'punch' ? 0.17 : _mid(id), both: false),
        ],
        cols: 5,
      );
    }
  }, timeout: const Timeout(Duration(minutes: 20)));
}
