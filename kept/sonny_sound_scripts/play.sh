cd "/home/user/Character-creator-Cloud-session./packages/synth_engine/music"
play(){ dart run synth_engine:score tunes/$1.tune.json --out $S/$O/$1.wav --parts $S/$O/$1 2>&1 | cut -c1-330 | sed 's/.*seconds/seconds/'; }
mkdir -p $S/$O; for t in ${T:-haul_away_joe queen_of_sheba beethoven_quartet_4}; do play $t & done; wait
cd $S; python3 mixlook.py $O ${T:-haul_away_joe queen_of_sheba beethoven_quartet_4}
