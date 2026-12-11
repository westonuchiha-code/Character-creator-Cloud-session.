// Fit checks for every weapon part with its neighbours (lib/weapon_check.dart):
// fails when a weapon draws worse than the limits below, or a part's
// option breaks a rule (a size option shrinking its part, a material
// changing another part or wiping a painted picture, a see-through part
// backed by a solid face).
//
//   flutter test test/weapon_fit_test.dart
//   flutter test test/weapon_fit_test.dart --dart-define=OUT=C:/some/dir
//       --dart-define=FULL=true
//
// OUT: also write summary.md and a sheet of the worst cases (sheet.png)
// there, each drawn in the PS1 look at its worst frame beside the same
// picture with what is wrong marked. FULL: every case (the default is a
// smaller set that still has every part and every neighbour pair).
// ONLY=text: just the cases whose label has it. LIMITS=false: report
// only.
//
// A second test, 'weapon junctions', looks close up where parts meet as
// the weapon tumbles (turned all round, tipped from well above to well
// below, rolled; and at random): a sword's guard with its grip, blade
// and jewels, a blade's own jewels and collars (a fork's throat), a
// pommel's jewels, a shield's jewels, from behind too. With OUT it
// writes junctions.md and junctions.png (the worst, marked).
//   flutter test test/weapon_fit_test.dart --plain-name "weapon junctions"
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:character_kit/facet.dart';
import 'package:character_kit/weapon_check.dart';
import 'package:engine3d/engine3d.dart';
import 'package:flutter/painting.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

const _out = String.fromEnvironment('OUT');
const _full = bool.fromEnvironment('FULL');
const _only = String.fromEnvironment('ONLY');
const _limits = bool.fromEnvironment('LIMITS', defaultValue: true);
const _sheetCount = int.fromEnvironment('SHEET', defaultValue: 30);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('weapon fit', () async {
    final cases = [
      for (final c in weaponFitCases(quick: !_full))
        if (_only.isEmpty || c.label.contains(_only)) c,
    ];
    final checker = WeaponChecker();
    final results = [for (final c in cases) checker.check(c)];
    final rules = _only.isEmpty ? weaponOptionProblems() : <String>[];
    if (_out.isNotEmpty) {
      Directory(_out).createSync(recursive: true);
      final s = StringBuffer(fitSummary(results))
        ..writeln()
        ..writeln('## Option rules broken (${rules.length})')
        ..writeln();
      for (final r in rules) {
        s.writeln('- $r');
      }
      File('$_out/summary.md').writeAsStringSync(s.toString());
      await _sheet(checker, results, '$_out/sheet.png');
    }
    if (!_limits) return;
    expect(rules, isEmpty, reason: rules.take(40).join('\n'));
    final problems = [for (final r in results) ..._overLimits(r)];
    expect(problems, isEmpty, reason: problems.take(40).join('\n'));
    // All told (the default set): no worse than when last measured.
    if (_full || _only.isNotEmpty) return;
    int sum(int Function(FitResult r) f) => results.fold(0, (a, r) => a + f(r));
    final px = sum((r) => r.pixels), wrong = sum((r) => r.wrongTotal);
    final totals = {
      'wrong pixels (per 10000)': (wrong * 1e4 / px).round(),
      'vanishing': sum((r) => r.vanish.values.fold(0, (a, b) => a + b)),
      'flicker': sum((r) => r.flickerTotal),
      'gaps': sum((r) => r.holes),
      'mesh problems': sum((r) => r.mesh.length),
    };
    // ignore: avoid_print
    print('weapon fit totals: $totals');
    for (final e in totals.entries) {
      expect(
        e.value,
        lessThanOrEqualTo(_totalLimits[e.key]!),
        reason: '${e.key} got worse',
      );
    }
  }, timeout: const Timeout(Duration(minutes: 90)));

  // Where the guard meets the grip and the blade (and a blade's own
  // jewels and collars: a fork's throat, its ferrule), close up, as the
  // sword tumbles: every design, every blade, guard and grip.
  test('weapon junctions', () async {
    final cases = [
      for (final c in weaponJunctionCases())
        if (_only.isEmpty || c.label.contains(_only)) c,
    ];
    final checker = WeaponChecker();
    final results = [for (final c in cases) checker.checkJunction(c)];
    if (_out.isNotEmpty) {
      Directory(_out).createSync(recursive: true);
      File('$_out/junctions.md').writeAsStringSync(_junctionSummary(results));
      await _junctionSheet(checker, results, '$_out/junctions.png');
    }
    int sum(int Function(JunctionResult r) f) =>
        results.fold(0, (a, r) => a + f(r));
    final px = math.max(1, sum((r) => r.pixels));
    final totals = {
      'junction wrong pixels (per 10000)': (sum((r) => r.wrongTotal) * 1e4 / px)
          .round(),
      'junction jewels half lost': sum((r) => r.gemLostTotal),
      'junction vanishing': sum((r) => r.vanishTotal),
      'junction flicker': sum((r) => r.flickerTotal),
    };
    // ignore: avoid_print
    print('weapon junction totals (${results.length} cases): $totals');
    if (!_limits) return;
    final problems = [
      for (final r in results) ...[
        if (r.wrongTotal / math.max(1, r.frames) > _maxJunctionWrong)
          '${r.fit.label}: '
              '${(r.wrongTotal / r.frames).toStringAsFixed(1)} wrong px a '
              'frame (${_top(r.wrong)})',
        if (r.gemLostTotal > _maxGemLost)
          '${r.fit.label}: jewel half lost ${r.gemLost}',
        if (r.flickerTotal > _maxJunctionFlicker)
          '${r.fit.label}: flicker ${r.flickerTotal} (${_top(r.flicker)})',
      ],
    ];
    expect(problems, isEmpty, reason: problems.take(40).join('\n'));
    if (_only.isNotEmpty) return;
    for (final e in totals.entries) {
      expect(
        e.value,
        lessThanOrEqualTo(_junctionLimits[e.key]!),
        reason: '${e.key} got worse',
      );
    }
  }, timeout: const Timeout(Duration(minutes: 90)));
}

/// What a weapon may show at most: a few stray pixels where faces meet
/// at a slant, nothing that comes and goes, no gaps, no small piece
/// lost, nothing wrong on the mesh.
List<String> _overLimits(FitResult r) {
  final out = <String>[];
  final perFrame = r.wrongTotal / math.max(1, r.frames);
  if (perFrame > _maxWrongPerFrame) {
    out.add(
      '${r.fit.label}: ${perFrame.toStringAsFixed(1)} wrong px a frame '
      '(${_top(r.wrong)})',
    );
  }
  final v = r.vanish.values.fold(0, (a, b) => a + b);
  if (v > _maxVanish) out.add('${r.fit.label}: vanishing ${r.vanish}');
  if (r.flickerTotal > _maxFlicker) {
    out.add('${r.fit.label}: flicker ${r.flickerTotal} (${_top(r.flicker)})');
  }
  if (r.holes > _maxHoles) {
    out.add('${r.fit.label}: ${r.holes} px of gaps (${r.holeFrame})');
  }
  for (final m in r.mesh) {
    if (_knownMesh.hasMatch(m)) continue;
    out.add('${r.fit.label}: $m');
  }
  return out;
}

// What no weapon may show (wrong pixels a frame at 240 lines,
// small-piece-lost frames, wrong overlaps coming and going, pixels of
// gaps): a little over the worst measured after the fitting rules.
// (The lost and flicker ceilings were raised with the shield pass: its
// chains and side straps joined the "every extra at once" cases, where
// seven extras now cross each other, the bars' and spokes' studs under
// the chains and straps.)
const _maxWrongPerFrame = 410.0;
const _maxVanish = 140;
const _maxFlicker = 760;
const _maxHoles = 250;

/// Mesh findings left for the designer (a jewel boss set off the face by
/// design, studs on a sharply curved rim).
final _knownMesh = RegExp(
  r'boss floats|studs stud off the rim|eyes floats|barrel floats|'
  r'stands out only',
);

/// The totals over the default set, measured after the fitting rules
/// (and a little room): any rise beyond them is a regression.
// (After the guard junction fix, 762 cases: 31, 1441, 64536, 11053, 95
// (grips and blades ended on the guard, not in it: a few more pixel
// cracks along those seams in the PS1 look). With the hilt pass's parts:
// 43, 1476, 87574, 10196, 94. Before them, 571 cases: 40, 1476, 69122,
// 8137, 95. Before the fitting rules the full set measured 111 wrong per
// 10000, 17559 vanishing, 117922 flicker, 198049 gaps, 1268 mesh
// problems. After the leftovers pass (guards ended on what they meet,
// curved shield backs in rings), 1140 cases: 33, 3002, 127775, 16214,
// 44; just before it 42, 2979, 136088, 16297, 44. The vanishing,
// flicker and gaps
// over these limits came with the shield pass's new parts and backs: the
// "every extra at once" shields, rim and extras studs under the chains
// and straps, a strap under a strap. Left where they were, to be brought
// down, not raised to pass. After the odds pass (studs near a boss
// sorted past it, buckles past their straps, rim pieces one to a
// stretch, the stick lying on the face): 28, 1482, 124839, 15368, 44.
// The flicker left is spread thin over many pairs (rim faces and their
// studs, a jewel boss and the field); the gaps mostly the narrow
// openings of knuckle bows and baskets seen at a slant.)
// Flicker and gaps: accepted as measured (owner, 2026-12-07), 124839
// and 15368 with see-through shield faces as stained glass, plus 3%.
const _totalLimits = {
  'wrong pixels (per 10000)': 34,
  'vanishing': 1520,
  'flicker': 128600,
  'gaps': 15830,
  'mesh problems': 46,
};

/// What one weapon may show close up at its junctions (wrong pixels a
/// frame at 240 lines, frames with a jewel half lost, wrong overlaps
/// coming and going between steps of the tumble): a little over the
/// worst measured after the leftovers pass (about 692, 26, 259; after
/// the junction fix 694, 49, 246; before it 2359, 81, 373).
const _maxJunctionWrong = 730.0;
const _maxGemLost = 30;
const _maxJunctionFlicker = 270;

/// The junction totals: no worse than when last measured. (185 cases,
/// after the leftovers pass: 40, 97, 59, 12432; just before it 48, 172,
/// 53, 12801: vanishing up 6, the swept hilt's end jewels, no longer
/// sorted out past the bars they hang from (they drew over them: 26000
/// fewer wrong pixels), now and then lost behind them. 171 cases, after
/// the junction fix: 44, 184, 51, 11327. Before it: 166 wrong per 10000,
/// 596 jewels half lost, 52 vanishing, 14229 flicker.)
const _junctionLimits = {
  'junction wrong pixels (per 10000)': 41,
  'junction jewels half lost': 100,
  'junction vanishing': 60,
  'junction flicker': 12500,
};

String _junctionSummary(List<JunctionResult> results) {
  final s = StringBuffer('# Weapon junctions: ${results.length} swords\n\n');
  final worst = [...results]..sort((a, b) => b.score.compareTo(a.score));
  s.writeln('| sword | wrong px/frame | jewel lost | lost | flicker | worst |');
  s.writeln('|---|---|---|---|---|---|');
  for (final r in worst) {
    s.writeln(
      '| ${r.fit.label} | ${(r.wrongTotal / r.frames).toStringAsFixed(1)} '
      '| ${r.gemLostTotal} | ${r.vanishTotal} | ${r.flickerTotal} '
      '| ${_top(r.wrong)} |',
    );
  }
  return s.toString();
}

/// The worst junctions, each in the PS1 look at its worst frame beside
/// the same picture with what is wrong marked.
Future<void> _junctionSheet(
  WeaponChecker checker,
  List<JunctionResult> results,
  String path,
) async {
  await _font();
  final worst = [...results]..sort((a, b) => b.score.compareTo(a.score));
  final shown = worst.take(_sheetCount).where((r) => r.score > 0).toList();
  final rows = math.max(1, (shown.length / _per).ceil());
  const cw = _cell * 2 + _pad * 2;
  const ch = _cell + _textH + _pad;
  const head = 70;
  final w = _per * cw, h = head + rows * ch;
  final rec = ui.PictureRecorder();
  final canvas = ui.Canvas(rec)
    ..drawRect(
      ui.Rect.fromLTWH(0, 0, w.toDouble(), h.toDouble()),
      ui.Paint()..color = const ui.Color(0xFF1C1F24),
    );
  _text(
    'Weapon junctions close up: the ${shown.length} worst of '
    '${results.length}. Left: the PS1 look at the worst frame. Right: '
    'magenta = drawn over something nearer.',
    22,
    w - 40.0,
  ).paint(canvas, const ui.Offset(20, 18));
  final r = Renderer();
  for (final (i, res) in shown.indexed) {
    final x = (i % _per) * cw + _pad, y = head + (i ~/ _per) * ch;
    final frame = res.worstFrame.isEmpty ? '0 tumble 0' : res.worstFrame;
    final model = buildWeaponModel(res.fit.design)!;
    final (z, span, view) = checker.junctionViewOf(model, res, frame);
    final weapon = await instantiateWeapon(model);
    final (scene, cam, _) = checker.junctionScene(
      model,
      view,
      z,
      node: weapon.node,
      sky: 0xFF3A3F47,
      span: span,
    );
    final s = checker.size;
    final pr = ui.PictureRecorder();
    r.paint(
      ui.Canvas(pr),
      ui.Size(s.toDouble(), s.toDouble()),
      scene,
      cam,
      checker.options.copyWith(fog: false),
    );
    final pic = pr.endRecording();
    final img = await pic.toImage(s, s);
    pic.dispose();
    final f = checker.junctionFrame(model, view, z, span);
    final dst = ui.Rect.fromLTWH(
      x.toDouble(),
      y + _textH.toDouble(),
      _cell.toDouble(),
      _cell.toDouble(),
    );
    final src = ui.Rect.fromLTWH(0, 0, s.toDouble(), s.toDouble());
    final nearest = ui.Paint()..filterQuality = ui.FilterQuality.none;
    canvas.drawImageRect(img, src, dst, nearest);
    final dst2 = dst.shift(const ui.Offset(_cell + 8.0, 0));
    canvas
      ..drawImageRect(
        img,
        src,
        dst2,
        nearest
          ..colorFilter = const ui.ColorFilter.mode(
            ui.Color(0x99000000),
            ui.BlendMode.srcATop,
          ),
      )
      ..save()
      ..translate(dst2.left, dst2.top)
      ..scale(_cell / s);
    final p = ui.Paint()..color = const ui.Color(0xFFFF3CE6);
    for (final at in f.wrongAt) {
      canvas.drawRect(
        ui.Rect.fromLTWH((at % s).toDouble(), (at ~/ s).toDouble(), 1, 1),
        p,
      );
    }
    canvas.restore();
    img.dispose();
    weapon.dispose();
    _text(
      '${i + 1}. ${res.fit.label}  ($frame)',
      19,
      cw - _pad * 2.0,
      bold: true,
    ).paint(canvas, ui.Offset(x.toDouble(), y.toDouble()));
    _text(
      [
        '${(res.wrongTotal / res.frames).toStringAsFixed(1)} wrong px/frame: '
            '${_top(res.wrong)}',
        if (res.gemLost.isNotEmpty) 'jewel half lost: ${res.gemLost}',
        if (res.flickerTotal > 0) 'flicker ${res.flickerTotal}',
      ].join('  |  '),
      14,
      cw - _pad * 2.0,
      lines: 3,
    ).paint(canvas, ui.Offset(x.toDouble(), y + 28.0));
  }
  final pic = rec.endRecording();
  final img = await pic.toImage(w, h);
  final png = await img.toByteData(format: ui.ImageByteFormat.png);
  File(path).writeAsBytesSync(png!.buffer.asUint8List());
}

Future<void> _font() async {
  final l = FontLoader('Inter');
  for (final p in const [
    '/usr/share/fonts/opentype/inter/Inter-Regular.otf',
    'C:/Windows/Fonts/segoeui.ttf',
    'C:/Windows/Fonts/arial.ttf',
  ]) {
    final f = File(p);
    if (!f.existsSync()) continue;
    l.addFont(Future.value(ByteData.sublistView(f.readAsBytesSync())));
    break;
  }
  await l.load();
}

String _top(Map<String, int> m) {
  final e = m.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
  return e.take(2).map((x) => '${x.key} ${x.value}').join(', ');
}

// ---- the sheet

const _cell = 420, _per = 3, _textH = 96, _pad = 16;

Future<void> _sheet(
  WeaponChecker checker,
  List<FitResult> results,
  String path,
) async {
  final l = FontLoader('Inter');
  for (final p in const [
    '/usr/share/fonts/opentype/inter/Inter-Regular.otf',
    'C:/Windows/Fonts/segoeui.ttf',
    'C:/Windows/Fonts/arial.ttf',
  ]) {
    final f = File(p);
    if (!f.existsSync()) continue;
    l.addFont(Future.value(ByteData.sublistView(f.readAsBytesSync())));
    break;
  }
  await l.load();

  final worst = [...results]..sort((a, b) => b.score.compareTo(a.score));
  final shown = worst.take(_sheetCount).toList();
  final rows = (shown.length / _per).ceil();
  const cw = _cell * 2 + _pad * 2;
  const ch = _cell + _textH + _pad;
  const head = 70;
  final w = _per * cw, h = head + rows * ch;
  final rec = ui.PictureRecorder();
  final canvas = ui.Canvas(rec)
    ..drawRect(
      ui.Rect.fromLTWH(0, 0, w.toDouble(), h.toDouble()),
      ui.Paint()..color = const ui.Color(0xFF1C1F24),
    );
  _text(
    'Weapon fit check: the ${shown.length} worst of ${results.length}. '
    'Left: the PS1 look at the worst frame. Right: magenta = drawn over '
    'something nearer (clipping), cyan = gap, yellow = small piece lost.',
    22,
    w - 40.0,
  ).paint(canvas, const ui.Offset(20, 18));
  final r = Renderer();
  for (final (i, res) in shown.indexed) {
    final x = (i % _per) * cw + _pad, y = head + (i ~/ _per) * ch;
    final frameName = res.worstFrame.isNotEmpty
        ? res.worstFrame
        : (res.holeFrame.isNotEmpty ? res.holeFrame : 'turn 6');
    final view = checker.viewOf(res.fit, frameName);
    final model = buildWeaponModel(res.fit.design)!;
    final weapon = await instantiateWeapon(model);
    final (scene, cam, _) = checker.sceneFor(
      model,
      view,
      node: weapon.node,
      sky: 0xFF3A3F47,
    );
    final s = checker.size;
    final pr = ui.PictureRecorder();
    r.paint(
      ui.Canvas(pr),
      ui.Size(s.toDouble(), s.toDouble()),
      scene,
      cam,
      checker.options.copyWith(fog: false),
    );
    final pic = pr.endRecording();
    final img = await pic.toImage(s, s);
    pic.dispose();
    final f = checker.frame(model, view);
    final dst = ui.Rect.fromLTWH(
      x.toDouble(),
      y + _textH.toDouble(),
      _cell.toDouble(),
      _cell.toDouble(),
    );
    final src = ui.Rect.fromLTWH(0, 0, s.toDouble(), s.toDouble());
    final nearest = ui.Paint()..filterQuality = ui.FilterQuality.none;
    canvas.drawImageRect(img, src, dst, nearest);
    final dst2 = dst.shift(const ui.Offset(_cell + 8.0, 0));
    canvas
      ..drawImageRect(
        img,
        src,
        dst2,
        nearest
          ..colorFilter = const ui.ColorFilter.mode(
            ui.Color(0x99000000),
            ui.BlendMode.srcATop,
          ),
      )
      ..save()
      ..translate(dst2.left, dst2.top)
      ..scale(_cell / s);
    void mark(Iterable<int> at, int color) {
      final p = ui.Paint()..color = ui.Color(color);
      for (final i in at) {
        canvas.drawRect(
          ui.Rect.fromLTWH((i % s).toDouble(), (i ~/ s).toDouble(), 1, 1),
          p,
        );
      }
    }

    mark(f.wrongAt, 0xFFFF3CE6);
    mark(f.holeAt, 0xFF3CF0FF);
    // Small pieces lost: where they are, drawn over.
    final lost = <int>{};
    for (final e in f.truePx.entries) {
      final shownPx = f.shownPx[e.key] ?? 0;
      if (e.value >= 4 && shownPx * 4 <= e.value) lost.add(e.key);
    }
    mark([
      for (var p = 0; p < s * s; p++)
        if (lost.contains(f.truth[p]) && f.shown[p] != f.truth[p]) p,
    ], 0xFFFFE03C);
    canvas.restore();
    img.dispose();
    weapon.dispose();
    final issues = <String>[
      if (res.wrongTotal > 0)
        '${(res.wrongTotal / res.frames).toStringAsFixed(0)} wrong px/frame: '
            '${_top(res.wrong)}',
      if (res.vanish.isNotEmpty) 'lost: ${res.vanish.keys.join(', ')}',
      if (res.flickerTotal > 0) 'flicker ${res.flickerTotal}',
      if (res.holes > 0) 'gaps ${res.holes} px',
      ...res.mesh.take(2),
    ];
    _text(
      '${i + 1}. ${res.fit.label}  ($frameName)',
      19,
      cw - _pad * 2.0,
      bold: true,
    ).paint(canvas, ui.Offset(x.toDouble(), y.toDouble()));
    _text(
      issues.join('  |  '),
      14,
      cw - _pad * 2.0,
      lines: 3,
    ).paint(canvas, ui.Offset(x.toDouble(), y + 28.0));
  }
  final pic = rec.endRecording();
  final img = await pic.toImage(w, h);
  final png = await img.toByteData(format: ui.ImageByteFormat.png);
  File(path).writeAsBytesSync(png!.buffer.asUint8List());
}

TextPainter _text(
  String s,
  double size,
  double maxWidth, {
  bool bold = false,
  int? lines,
}) => TextPainter(
  text: TextSpan(
    text: s,
    style: TextStyle(
      fontFamily: 'Inter',
      fontSize: size,
      fontWeight: bold ? FontWeight.w700 : FontWeight.w400,
      color: const Color(0xFFF2F2F4),
    ),
  ),
  maxLines: lines,
  ellipsis: lines == null ? null : '...',
  textDirection: TextDirection.ltr,
)..layout(maxWidth: maxWidth);
