import 'package:flutter_test/flutter_test.dart';
import '../test/support/files.dart';
import '../test/support/street_player.dart';
void main(){ test('try', () async {
  final (s,_) = await loadStreetFromDisk();
  final p = StreetPlayer(s); var t=0;
  p.heard=(a){ t++; };
  s.play=(n){ if(n!='body_gear_rattle'&&n!='creature_dog_bark'&&n!='creature_dog_bark_small') print('${(t/120).toStringAsFixed(2)} $n at ${p.at.$1.toStringAsFixed(1)},${p.at.$2.toStringAsFixed(1)} hp ${s.run.health}'); };
  print('tumble ${s.hero.tumbles.back} ${s.hero.tumbles.up} man ${s.man.moves.back}; cat ${s.cat.homeY} goal ${s.goal.y} start ${p.at} ${s.hero.y} cam ${s.camera.distance}');
  p.wait(1);
  final ok = p.straightOn(dogs: const bool.fromEnvironment('DOGS', defaultValue: true));
  print('$ok at ${p.at} ${t/120}s left ${s.run.left} hp ${s.run.health} toast ${s.run.toast} coins ${s.coins.worth} ${s.run.points} ${s.run.grade}');
}); }
