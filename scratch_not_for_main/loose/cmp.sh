S=/tmp/claude-0/s/657987531631/scratchpad; export PATH=/opt/flutter/bin:$PATH
for t in go mm sl; do cd $S/$t/apps/character_creator; cp $S/zz_clips_test.dart test/; CLIPS=$S/ph/clips_$t.json flutter test --no-pub --dart-define=RUN=a test/zz_clips_test.dart > $S/ph/clips_$t.out 2>&1; echo "$t $?"; grep -A3 "\[E\]" $S/ph/clips_$t.out | cut -c1-300; done
python3 -I $S/cmp.py
