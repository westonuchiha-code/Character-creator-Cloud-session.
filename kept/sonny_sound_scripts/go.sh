# go.sh ids... : builds, levels and measures
S=SCRATCH; export PATH=$S/dart-sdk/bin:$PATH
python3 $S/build.py $S/batch?.txt >/dev/null
ids="$@"; [ -z "$ids" ] && ids=$(python3 -c "import json;print(*[i for i in json.load(open('$S/ids.json')) if i!='four_piece_kit'])")
dart run tool/_level.dart - level $(for i in $ids; do echo sounds/$i.synth.json; done) > $S/new.json
python3 - <<EOP
import json,os
f='$S/vol.json'; v=json.load(open(f)) if os.path.exists(f) else {}
for r in json.load(open('$S/new.json')):
    if 'error' in r: print('ERR',r['id'],r['error'][:200]); continue
    v[r['id']]=r['vol']
    print(f"{r['kind'][:9]:9} {r['id']:18} v{r['vol']:6}{'!!%.0f'%r['want'] if r['want']>12 else ''} {r['seconds']:5.1f}s L{r['loudness_db']:6} pk{r['peak_db']:6} cl{r['clipped_samples']} br{r['brightness_hz']} b{r['share_under_200hz']}")
json.dump(v,open(f,'w'))
EOP
python3 $S/build.py $S/batch?.txt
