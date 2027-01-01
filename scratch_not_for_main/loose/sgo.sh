# sgo.sh OUT id,id,.. : renders them in up to 4 parts side by side, makes strips
cd /home/user/Character-creator-Cloud-session./apps/character_creator; export PATH=/opt/flutter/bin:$PATH; S=/tmp/claude-0/s/657987531631/scratchpad; O=$1; mkdir -p $O
IFS=, read -ra I <<< "$2"; n=${#I[@]}; p=()
dart analyze test/zz_goofy_test.dart 2>&1 | grep -E '^ *error' && exit 1
for k in 0 1 2; do l=""; for ((i=k;i<n;i+=3)); do l="$l${l:+,}${I[$i]}"; rm -f $O/${I[$i]}_*; done
[ -n "$l" ] && { (flutter test test/zz_goofy_test.dart --dart-define=OUT=$O --dart-define=EVERY=${EVERY:-1} --dart-define=ONLY=$l 2>&1 | grep -E "^short|^cheer|^fall|^off|^kick|^box|^gest|^box|^gest|^sky|^swag|^walk|^stand|^drama|^party|^bench|rror|tests failed" | cut -c1-400) & sleep 3; }; done; wait
python3 $S/strip2.py $O "${I[@]}"
