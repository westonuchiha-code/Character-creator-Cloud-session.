// ignore_for_file: unused_element, unused_element_parameter
// Field move sheets: the field moves cut from the walk, the jumps and
// the emotes (moves_remix.dart), Juno bare-handed, key frames from
// three-quarters; and the root motion each exports (glb_moves.dart).
//
//   cd apps/character_creator && flutter test tool/field_sheet_test.dart
//     --dart-define=OUT=/some/dir --dart-define=SHEET=one|final
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:character_creator/src/glb_moves.dart';
import 'package:character_creator/src/moves/gear_moves.dart';
import 'package:character_creator/src/moves/moves.dart';
import 'package:character_creator/src/moves/moves_remix.dart';
import 'package:character_creator/src/moves/rig.dart';
import 'package:character_creator/src/render.dart';
import 'package:character_kit/facet.dart';
import 'package:engine3d/engine3d.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' hide Action;

const _out = String.fromEnvironment('OUT', defaultValue: 'build/field');
const _which = String.fromEnvironment('SHEET', defaultValue: 'final');
const _tag = '';

const _cell = 250, _gap = 4, _head = 34, _label = 24;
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
    this.follow = false,
  });
  final String label, move, who, hand;
  final String? right, left, leftSword;
  final double t, yaw;
  final Map<String, double> options;

  /// The camera follows the hips (a move that goes up or far).
  final bool follow;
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
  } else if (s.follow) {
    Matrix4? at;
    c.root.visit(Matrix4.identity(), (n, w) {
      if (identical(n, c.joints['hips'])) at = w.clone();
    });
    target = at!.getTranslation()..y += h * 0.05;
    span = h * 1.35;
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

/// [n] frames of [id] from its start to its end, Juno bare-handed.
List<_Shot> _row(
  String id, {
  int n = 6,
  String right = '',
  String left = '',
  bool follow = false,
  double yaw = _threeQ,
}) {
  final d = moveById(id)!.duration;
  return [
    for (var i = 0; i < n; i++)
      _Shot(
        '$id${right.isEmpty ? '' : ' ($right)'} ${(d * i / (n - 1)).toStringAsFixed(2)} s',
        id,
        d * i / (n - 1),
        yaw,
        right: right.isEmpty ? null : right,
        left: left.isEmpty ? null : left,
        follow: follow,
      ),
  ];
}

/// How far (cm) a planted foot drifts on the floor in move [id] on [rig]
/// once the root moves at [speed] m/s (along [dir], [x, z]; [climb] m/s
/// up a ladder: a foot on a rung, while it goes down): the most over any
/// stretch it stays flat on the floor (on its rung).
double _slip(
  String id,
  Character rig,
  double speed, {
  List<num> dir = const [0, 1],
  double climb = 0,
}) {
  final m = moveById(id)!;
  final clip = buildClip(m, rig);
  const fps = 60;
  final n = (m.duration * fps).round();
  final feet = <String, List<Vector3>>{'footL': [], 'footR': []};
  for (var k = 0; k <= n; k++) {
    restPose(rig);
    clip.apply(math.min(m.duration - 1e-6, k / fps));
    rig.root.visit(Matrix4.identity(), (nd, w) {
      if (feet.containsKey(nd.name)) {
        // (in the floor's frame: the root moving at [speed])
        feet[nd.name]!.add(
          w.getTranslation()
            ..x += speed * dir[0] * k / fps
            ..z += speed * dir[1] * k / fps
            ..y += climb * k / fps,
        );
      }
    });
  }
  var most = 0.0;
  for (final f in feet.values) {
    final low = f.map((p) => p.y).reduce(math.min);
    Vector3? from;
    for (final (i, p) in f.indexed) {
      final off = climb > 0
          ? i + 1 >= f.length || f[i + 1].y - p.y >= climb / fps - 1e-5
          : p.y > low + 0.004;
      if (off) {
        from = null;
        continue;
      }
      from ??= p;
      final dx = p.x - from.x, dz = p.z - from.z;
      most = math.max(most, math.sqrt(dx * dx + dz * dz));
    }
  }
  return most * 100;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('field sheets', () async {
    final l = FontLoader('Sheet');
    final f = File(r'C:\Windows\Fonts\arial.ttf');
    if (f.existsSync()) {
      l.addFont(Future.value(ByteData.sublistView(f.readAsBytesSync())));
    }
    await l.load();
    Directory(_out).createSync(recursive: true);
    if (_which == 'three') {
      await _sheet('field3', 'Field moves 3 (Juno)', [
        ..._row('ladderClimb', yaw: -math.pi / 2),
        ..._row('ladderClimbTop', follow: true),
        ..._row('ladderClimbTop', follow: true, yaw: -math.pi / 2),
        ..._row('ledgeClimbUp', follow: true, yaw: -math.pi / 2),
        ..._row('doorPull', follow: true),
        ..._row('doorPull', follow: true, yaw: math.pi / 2),
      ], cols: 6);
    } else if (_which == 'two') {
      await _sheet('field2', 'Field moves 2 (Juno)', [
        ..._row('strafeLeft'),
        ..._row('strafeRight'),
        ..._row('ladderClimb'),
        ..._row('ladderClimb', yaw: -math.pi / 2),
        ..._row('ledgeClimbUp', follow: true),
        ..._row('ledgeClimbUp', follow: true, yaw: -math.pi / 2),
        ..._row('doorOpen', follow: true),
        ..._row('giveItem'),
        ..._row('receiveItem', yaw: -_threeQ),
      ], cols: 6);
    } else if (_which == 'one') {
      await _sheet('progress_1', 'Juno: turn left, walk back, jump back', [
        ..._row('turnLeft'),
        ..._row('walkBack'),
        ..._row('jumpBack'),
      ], cols: 6);
    } else {
      await _sheet(
        'field',
        'Field moves (Juno; the last row with a sword and shield)',
        [
          for (final m in remixField) ..._row(m.id),
          ..._row('walk', right: 'shortSword', left: 'roundShield'),
          ..._row('run', right: 'shortSword', left: 'roundShield'),
        ],
        cols: 6,
      );
    }
    final model = buildModelJob((junoDesign.toJson(), FacetLook.ps1.index));
    final rig = facetRig(model);
    for (final id in ['walk', 'run', ...remixField.map((m) => m.id)]) {
      final e = bakeGlbClip(id, rig, use: gameClips[id]).extras;
      final speed = (e['rootSpeed'] as num?)?.toDouble() ?? 0;
      final climb = (e['rootClimb'] as num?)?.toDouble() ?? 0;
      final dir = (e['rootDir'] as List?)?.cast<num>() ?? const [0, 1];
      // ignore: avoid_print
      print(
        '$id: ${e['group']} ${e['loop'] == true ? 'loop' : 'once'} '
        '${e['duration']} s; rootSpeed ${e['rootSpeed']}, '
        'rootOffset ${e['rootOffset']}, turn ${e['rootTurnDegrees']}, '
        'seat ${e['seatOffset']}; dir ${e['rootDir']} climb $climb '
        'rise ${e['rootRise']} handle ${e['handleAt']} '
        'handoff ${e['handoffAt']} ${e['handoffPoint']}; planted foot slip '
        '${_slip(id, rig, speed, dir: dir, climb: climb).toStringAsFixed(1)} cm',
      );
    }
  }, timeout: const Timeout(Duration(minutes: 20)));
}
