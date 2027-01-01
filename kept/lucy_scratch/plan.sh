# plan both kinds, join
A=attackPound,attackThrow,attackSweep,guard,attack,attackSwipe,attackCharge
B=staggered,stagger,staggerUp,idle,battleIdle,idleWeak,idleBuffed,attackBite,hit,powerUp,knockback,walk,entrance,castMagic,victory,phase2
for K in wheels bumper; do for P in A B; do
 flutter test tool/junk_ape_doors_test.dart --dart-define=KNUCKLES=$K --dart-define=MOVES=${!P} --dart-define=PART=$S/p_${K}_$P.json > $S/p_${K}_$P.log 2>&1 &
done; done; wait
grep -h "rror\|\[E\]" $S/p_*.log
flutter test tool/junk_ape_doors_test.dart --dart-define=JOIN=$S/p_wheels_A.json,$S/p_wheels_B.json,$S/p_bumper_A.json,$S/p_bumper_B.json 2>&1 | tail -1
ls -l lib/src/junk_ape/doors.g.dart; date -u +%H:%M
