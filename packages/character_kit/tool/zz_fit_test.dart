import 'dart:convert'; import 'dart:io';
import 'package:character_kit/facet.dart';
import 'package:character_kit/realistic.dart';
import 'package:flutter_test/flutter_test.dart';
import 'zz_measure.dart';
const who = String.fromEnvironment('WHO');
const keys = ['crotch','deltoids','chest','chestD','waist','waistD','hips','hipsD','thigh','thighD','knee','calf','ankle','upArm','foreArm','neck'];
const goals = {
 'man_1skinny':  [47.8,24.8,17.2,11.8,14.6,10.3,17.3,11.6, 8.8,10.2,6.0,6.1,3.4,4.5,4.0,6.5],
 'man_2average': [47.4,28.0,19.8,13.8,16.6,12.2,19.0,13.4,10.3,11.8,6.7,7.0,3.8,6.2,5.1,7.4],
 'man_3athletic':[47.4,31.0,22.2,14.6,16.4,11.8,19.4,14.0,11.2,13.0,6.9,7.6,3.8,7.6,5.8,8.2],
 'man_4stocky':  [46.4,30.5,22.4,16.0,20.4,15.4,21.0,15.4,11.6,13.4,7.4,8.0,4.2,7.6,6.0,8.4],
 'man_5heavy':   [46.6,31.0,23.0,17.5,24.5,20.5,23.0,17.5,12.2,14.2,7.6,8.2,4.2,7.8,6.0,8.4],
 'woman_1skinny':  [48.8,22.8,15.6,12.4,13.2, 9.4,18.8,12.4, 9.2,10.6,5.7,5.9,3.2,4.0,3.6,5.5],
 'woman_2average': [48.2,24.2,17.0,14.4,14.6,10.8,21.8,14.4,11.2,12.6,6.3,6.7,3.4,4.9,4.2,5.9],
 'woman_3athletic':[48.4,25.8,17.8,13.8,14.6,10.4,20.6,14.6,11.3,13.2,6.4,7.0,3.4,5.6,4.6,6.2],
 'woman_4curvy':   [48.2,24.4,17.4,15.6,14.0,10.8,23.6,16.0,12.4,14.0,6.5,6.9,3.4,5.1,4.3,5.9],
 'woman_5plus':    [47.6,28.0,20.6,18.5,21.0,17.0,26.5,19.0,13.8,16.0,7.4,7.9,3.8,6.7,5.1,6.8]};
const bust = {'woman_1skinny': -.5, 'woman_2average': .1, 'woman_3athletic': -.1, 'woman_4curvy': .7, 'woman_5plus': .9};
const hand = {'man_1skinny': [-.2, -.5, -.2], 'man_2average': [-.5, -.2, 0.0], 'man_3athletic': [.4, .6, .4], 'man_4stocky': [-.8, 0.0, .3], 'man_5heavy': [-1.0, -.7, -.3],
 'woman_1skinny': [0.0, -.3, 0.0], 'woman_2average': [-.4, -.3, -.4], 'woman_3athletic': [.7, .8, .4], 'woman_4curvy': [-.6, -.5, -.3], 'woman_5plus': [-1.0, -.8, -.6]};
const props = ['legs','shoulders','build'];
const twk = ['torsoWidth','torsoLength','hips','armWidth','legWidth','neckWidth','belly','muscle'];
const shp = ['waist','seat','thighs','calves'];
void main() => test('fit', () {
  final sex = who.split('_')[0], goal = goals[who]!;
  final base = jsonDecode(File('/tmp/claude-0/s/458543304456/scratchpad/body2/${sex}_slim_bare.json').readAsStringSync()) as Map<String, dynamic>;
  final v = {for (final k in props) k: 1.0, for (final k in [...twk, ...shp]) k: 0.0};
  var tall = 1.0;
  Map<String, dynamic> design() => {...base, 'name': who.split('_')[1],
    'proportions': {for (final k in props) k: v[k], 'height': tall, if (sex == 'woman') 'head': 1.04},
    'tweaks': {for (final k in twk) k: v[k], if (bust[who] != null) 'bust': bust[who], if (sex == 'man') 'feet': .2},
    'shape': {for (final k in shp) k: v[k], 'abs': hand[who]![0], 'tone': hand[who]![1], 'shoulderHeight': hand[who]![2]}};
  late Map<String, double> m;
  double cost() {
    m = measure(RealisticDesign.fromJson(design()));
    var c = 0.0;
    for (var i = 0; i < keys.length; i++) {
      final e = (m[keys[i]]! - goal[i]) / goal[i];
      c += e * e * (const {'crotch': 6.0, 'deltoids': 2.5, 'chest': 1.5, 'waist': 2.0, 'hips': 2.5, 'thigh': 1.5}[keys[i]] ?? 1.0) * 100;
    }
    for (final k in v.keys) { final d = v[k]! - (props.contains(k) ? 1 : 0); c += d * d * (props.contains(k) ? .5 : (k == 'thighs' || k == 'calves' || k == 'torsoLength' ? .3 : .01)); }
    return c;
  }
  final sw = Stopwatch()..start();
  var best = cost(), n = 1;
  for (final step in [8, 4, 2, 1]) {
    for (var go = true; go && sw.elapsed.inSeconds < 40;) {
      go = false;
      for (final k in v.keys.toList()) {
        final p = props.contains(k), was = v[k]!;
        for (final d in [-step, step]) {
          final t = p ? ((was + d * .01).clamp(.85, 1.15) * 100).round() / 100 : ((was + d * .1).clamp(-1.0, 1.0) * 10).round() / 10;
          if (t == was || (k == 'seat' && t < (sex == 'man' ? -.3 : 0))) continue;
          v[k] = t; n++;
          final c = cost();
          if (c < best - 1e-6) { best = c; go = true; break; }
          v[k] = was;
        }
      }
    }
  }
  cost();
  final hh = RealisticDesign.fromJson(design()).spec.height;
  tall = (((sex == 'man' ? 1.78 : 1.66) / hh).clamp(.85, 1.15) * 100).round() / 100;
  print('$who cost ${best.toStringAsFixed(2)} n $n ${sw.elapsed.inSeconds}s  ${v.entries.where((e) => e.value != (props.contains(e.key) ? 1 : 0)).map((e) => '${e.key} ${e.value}').join(', ')}');
  print('  ' + [for (var i = 0; i < keys.length; i++) '${keys[i]} ${m[keys[i]]!.toStringAsFixed(1)}/${goal[i]}'].join('  '));
  File('/tmp/claude-0/s/458543304456/scratchpad/body4/${who}_bare.json').writeAsStringSync(jsonEncode(design()));
}, timeout: Timeout.none);
