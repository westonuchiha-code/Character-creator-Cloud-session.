S=/tmp/claude-0/s/657987531631/scratchpad; cd $S/sl/apps/character_creator; export PATH=/opt/flutter/bin:$PATH
: > $S/ph/wide2.done
flutter test --no-pub --dart-define=RUN=a --dart-define=PART=base tool/move_fit_test.dart > $S/ph/v_fitbase.out 2>&1; echo "fitbase exit $?" >> $S/ph/wide2.done
flutter test --no-pub --dart-define=RUN=a tool/catalogue_test.dart > $S/ph/v_cat.out 2>&1; echo "catalogue-write exit $?" >> $S/ph/wide2.done
for t in ground_moves catalogue moves_picker clip_smooth move_fit_export export_clips_match glb_moves planted_moves realistic_bodies_moves; do
flutter test --no-pub --dart-define=RUN=a test/${t}_test.dart > $S/ph/v_$t.out 2>&1; echo "$t exit $?" >> $S/ph/wide2.done; done
cat $S/ph/wide2.done
