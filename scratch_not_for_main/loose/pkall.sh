S=/tmp/claude-0/s/657987531631/scratchpad; cd $S/sl/apps/character_creator; export PATH=/opt/flutter/bin:$PATH
: > $S/ph/pk.done
export TALL=0.75 Y=0.9 PITCH=-0.1 N=4 FPS=3.2258 MOVES=walkPocket VIEW=-35
for b in low_jeans_skinny low_jeans_cargo_baggy; do
BOTTOM=$b WHO=you,her,woman_skinny,woman_plus TAG=_pk_$b bash $S/sl_t.sh >> $S/ph/pk.pics
TOP=low_jacket_denim BOTTOM=$b WHO=man_skinny,man_heavy TAG=_pk_$b bash $S/sl_t.sh >> $S/ph/pk.pics; done
WHO=you,her TAG=_pk_after bash $S/sl_t.sh >> $S/ph/pk.pics
echo pics >> $S/ph/pk.done
for t in walker_moves moves_picker planted_moves clip_smooth catalogue move_fit_export glb_moves realistic_bodies_moves export_clips_match; do
flutter test --no-pub --dart-define=RUN=a test/${t}_test.dart > $S/ph/p_$t.out 2>&1; echo "$t $?" >> $S/ph/pk.done; done
cat $S/ph/pk.done
