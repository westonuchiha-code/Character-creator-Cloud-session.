cd "/home/user/Character-creator-Cloud-session."; . /tmp/claude-0/s/106461917821/scratchpad/env.sh; R=/tmp/claude-0/s/106461917821/scratchpad/rows
while pgrep -f scratchpad/merge.sh >/dev/null; do sleep 5; done
run(){ (cd $1; s=$(date +%s); n=$(basename $2 .dart); rm -f $R/n_$n.txt; ROWS_OUT=$R/n_$n.txt timeout 900 flutter test --no-pub $2 > $R/n_$n.log 2>&1; echo "$n exit $? $(( $(date +%s)-s ))s"; head -5 $R/n_$n.txt 2>/dev/null | cut -c1-200); }
cd apps/character_creator; A=$PWD; cd ../..
for t in room_every_row_3 room_every_row_6 $(cd $A/test; ls monster*_test.dart font_export_test.dart game_pack_test.dart new_dungeon_test.dart pack_*_test.dart place_export_test.dart suite_tools_menu_test.dart random_export_test.dart *home*_test.dart *save*_test.dart 2>/dev/null | sort -u | sed 's/_test.dart//'); do run $A test/${t}_test.dart; done
for t in packages/car_kit:room_car packages/monster_kit:junk_ape packages/monster_kit:shadow packages/monster_kit:damaged packages/game_ui_kit:game_ui_kit; do k=${t%%:*}; n=${t##*:}; [ -f $k/test/${n}_test.dart ] && run $PWD/$k test/${n}_test.dart; done
echo DONE
