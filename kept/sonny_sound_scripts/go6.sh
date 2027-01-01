S=SCRATCH; export PATH=$S/dart-sdk/bin:$PATH; mkdir -p $S/w6
python3 $S/build6.py $S/batch6.txt || exit 1
ids="$@"; [ -z "$ids" ] && ids=$(python3 -c "import json;print(*json.load(open('$S/ids6.json')))")
dart --packages=.dart_tool/package_config.json $S/level.dart $S/w6 level $(for i in $ids; do echo sounds/$i.synth.json; done) > $S/new.json
python3 - <<EOP
import json
f='$S/vol.json'; v=json.load(open(f))
for r in json.load(open('$S/new.json')):
    if 'error' in r: print('ERR',r['id'],r['error'][:220]); continue
    v[r['id']]=r['vol']
    print(f"{r['kind'][:9]:9} {r['id']:20} v{r['vol']:6} {r['seconds']:5.1f}s L{r['loudness_db']:6} pk{r['peak_db']:6} br{r['brightness_hz']} b{r['share_under_200hz']} w{r['stereo_width']}")
json.dump(v,open(f,'w'))
EOP
python3 $S/build6.py $S/batch6.txt
