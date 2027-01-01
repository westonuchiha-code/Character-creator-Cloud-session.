S=/tmp/claude-0/s/954265419635/scratchpad
for z in 340 400; do for c in "800 220 340" "630 340 340"; do set -- $c
bash $S/m.sh z${z}_$1 --dart-define=ZM=$z --dart-define=AS0=$1 --dart-define=AS1=$2 --dart-define=AS2=$3 --dart-define=LM=100 --dart-define=BASES=10,8,1 --dart-define=WAND=axe2.2 > $S/z${z}_$1.sum; done; done; echo done > $S/sweep.done
