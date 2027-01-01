S=/tmp/claude-0/s/657987531631/scratchpad
export TALL=0.75 Y=0.9 PITCH=-0.1 N=4 FPS=3.2258 MOVES=walkPocket
for b in low_jeans_skinny low_jeans_cargo_baggy; do
BOTTOM=$b VIEW=-25 WHO=you,her,man_skinny,man_heavy,woman_skinny,woman_plus TAG=_pk_$b timeout 1500 bash $S/sl_t.sh
done
BOTTOM=low_jeans_straight VIEW=-95 WHO=you,her TAG=_pk_side bash $S/sl_t.sh
