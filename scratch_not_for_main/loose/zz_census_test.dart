// Scratch: every jump of an arm joint on every base, and every arm's path.
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:character_creator/src/glb_moves.dart';
import 'package:character_creator/src/moves/moves.dart';
import 'package:character_creator/src/moves/moves_manners.dart'
    show fallOnHands;
import 'package:character_creator/src/moves/spacing.dart' show armInBody;
import 'package:character_creator/src/moves/steady_arms.dart' show armJumpLeft;
import 'package:character_kit/facet.dart';
import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';

import 'zz_bases.dart';
import 'clip_smooth_test.dart' show jumpsOf;

const out = String.fromEnvironment('OUT');
const which = String.fromEnvironment('BASES');
const only = String.fromEnvironment('MOVES');
const js = [
  'upperArmL',
  'lowerArmL',
  'handL',
  'upperArmR',
  'lowerArmR',
  'handR',
];
double turn(Float32List r, int i, int k) {
  var d = 0.0;
  for (var a = 0; a < 4; a++) d += r[i * 4 + a] * r[k * 4 + a];
  return 2 * math.acos(d.abs().clamp(0.0, 1.0)) * 180 / math.pi;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  for (final n in which.split(',').map(int.parse)) {
    final (name, rig) = zzBase(n);
    test('census $name', () {
      final lines = StringBuffer();
      final paths = BytesBuilder();
      final index = StringBuffer();
      for (final id in glbMoveIds(all: true, loadout: Loadout.vape)) {
        if (only.isNotEmpty && !only.split(',').contains(id)) continue;
        final baked = bakeGlbClip(id, rig);
        final frames =
            baked.rotations['hips']?.length ??
            baked.rotations.values.first.length;
        final f = frames ~/ 4;
        var h = 17;
        for (final e in baked.rotations.entries) {
          if (js.contains(e.key)) continue;
          for (final x in e.value)
            h = (h * 31 + (x * 1e5).round()) & 0x3fffffff;
        }
        // Arms' places and how deep they are in the body, frame by frame.
        final clip = buildClip(moveById(id)!, rig);
        final row = Float32List(f * 14);
        final track = Float32List(f * 6 * 4);
        for (var i = 0; i < f; i++) {
          restPose(rig);
          clip.apply(math.min(i / glbClipFps, clip.duration));
          final w = <String, Matrix4>{};
          for (final c in rig.root.children) {
            c.visit(Matrix4.identity(), (n, m) {
              if (n.name.isNotEmpty) w[n.name] = m.clone();
            });
          }
          for (final (k, s) in ['L', 'R'].indexed) {
            final e = w['lowerArm$s']!.getTranslation(),
                hd = w['hand$s']!.getTranslation();
            row.setAll(i * 14 + k * 6, [e.x, e.y, e.z, hd.x, hd.y, hd.z]);
            row[i * 14 + 12 + k] = armInBody(rig.root, s);
          }
          for (final (k, j) in js.indexed) {
            final r = baked.rotations[j]!;
            track.setAll(i * 24 + k * 4, r.sublist(i * 4, i * 4 + 4));
          }
        }
        index.writeln('$id $f $h');
        paths.add(row.buffer.asUint8List());
        paths.add(track.buffer.asUint8List());
        final masked = armsSpaced(id) || fallOnHands.containsKey(id);
        for (final (k, j) in js.indexed) {
          final o = (k ~/ 3) * 6;
          double step(int i, int at) => math.sqrt(
            [
              for (var a = 0; a < 3; a++)
                math.pow(
                  row[i * 14 + o + at + a] - row[(i - 1) * 14 + o + at + a],
                  2,
                ),
            ].fold(0.0, (a, b) => a + b),
          );
          for (final (i, deg, what) in jumpsOf(baked.rotations[j]!)) {
            final skip =
                (j.startsWith('lowerArm') && masked) ||
                ((id == 'energyFire' || id == 'energyBlast') &&
                    j.startsWith('lowerArm'));
            lines.writeln(
              '${name.replaceAll(' ', '_')} $id $j $what ${deg.round()} ${(i / glbClipFps).toStringAsFixed(2)} ${skip ? 'skipped' : 'RED'} elbow ${(step(i, 0) * 1000).round()} hand ${(step(i, 3) * 1000).round()}',
            );
          }
        }
      }
      File('$out/$n.txt').writeAsStringSync(lines.toString());
      print('LEFT $name ${armJumpLeft[rig.root]}');
      File('$out/$n.idx').writeAsStringSync(index.toString());
      File('$out/$n.bin').writeAsBytesSync(paths.takeBytes());
    }, timeout: Timeout.none);
  }
}
