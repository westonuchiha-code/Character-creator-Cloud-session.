S=/tmp/claude-0/s/657987531631/scratchpad; cd $S/go/apps/character_creator; export PATH=/opt/flutter/bin:$PATH
for n in walker_moves emotion_moves moves_picker catalogue clip_smooth everyday_moves planted_moves goofy_walks move_fit_export export_clips_match glb_moves glb_hands_loadouts realistic_bodies_moves; do
  grep -q "^$n exit 0" $S/ph/wide.done && continue
  timeout 3000 flutter test --no-pub --dart-define=RUN=a -j 1 test/${n}_test.dart > $S/ph/w_$n.out 2>&1; echo "$n exit $?" >> $S/ph/wide.done
done
