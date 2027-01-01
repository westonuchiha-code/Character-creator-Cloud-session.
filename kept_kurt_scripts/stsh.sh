S=/tmp/claude-0/s/954265419635/scratchpad; P=$S/hands/wandfix3/parts; n=$1; t=$2; shift 2
$S/ft.sh $t test/zz_wsheet_test.dart $n --enable-impeller --enable-flutter-gpu --dart-define=MODE=stance --dart-define=OUT=$P/$n.png "$@"; grep -a "rror" $S/w3/$n.raw | head
