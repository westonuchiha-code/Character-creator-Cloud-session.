S=/tmp/claude-0/s/954265419635/scratchpad; $S/ft.sh wt test/zz_tr_test.dart gt --dart-define=B=${1:-10}; grep -a "^T|\|rror" $S/w3/gt.raw
