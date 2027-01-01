S=/tmp/claude-0/s/954265419635/scratchpad; $S/ft.sh wt test/zz_tr2_test.dart tr2 "$@"; grep -a "^Q\|rror" $S/w3/tr2.raw | awk -F'|' '/bare most/{next}{split($5,a," ");if(a[2]>10||/rror/)print}'
