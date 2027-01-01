S=/tmp/claude-0/s/657987531631/scratchpad; cd $S/sl/apps/character_creator; export PATH=/opt/flutter/bin:$PATH
SK=$(grep -rhoE "id: 'low_skirt_[a-z_]*'" ../../packages/character_kit/lib | head -1 | cut -d"'" -f2)
export TALL=0.75 Y=0.9 PITCH=-0.1 N=4 FPS=3.2258 VIEW=-20
: > $S/ph/pk2.pics
for b in low_jeans_skinny low_jeans_cargo_baggy; do
MOVES=walkPockets BOTTOM=$b WHO=you,her,woman_skinny,woman_plus TAG=_pk_$b bash $S/sl_t.sh >> $S/ph/pk2.pics
MOVES=walkPockets TOP=low_jacket_denim BOTTOM=$b WHO=man_skinny,man_heavy TAG=_pk_$b bash $S/sl_t.sh >> $S/ph/pk2.pics; done
MOVES=walkPockets WHO=you,her TAG=_pk_before bash $S/go_t.sh >> $S/ph/pk2.pics
MOVES=walkPockets WHO=you,her TAG=_pk_after bash $S/sl_t.sh >> $S/ph/pk2.pics
MOVES=walkPockets VIEW=-95 WHO=you,her TAG=_pk_side bash $S/sl_t.sh >> $S/ph/pk2.pics
export MOVES=walkPocket,walkPockets
BOTTOM=$SK WHO=her TAG=_fb_skirt bash $S/sl_t.sh >> $S/ph/pk2.pics
BOTTOM=low_leggings_print WHO=her TAG=_fb_leg bash $S/sl_t.sh >> $S/ph/pk2.pics
TALL=0.9 Y=0.75 WHO=kei TAG=_fb bash $S/sl_t.sh >> $S/ph/pk2.pics
cut -c1-250 $S/ph/pk2.pics
