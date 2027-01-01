S=SCRATCH; export PATH=$S/dart-sdk/bin:$PATH; mkdir -p $S/w10
python3 $S/build10.py || exit 1
dart --packages=.dart_tool/package_config.json $S/level.dart $S/w10 level $(python3 -c "import json;print(*['sounds/%s.synth.json'%i for i in json.load(open('$S/ids10.json'))])") > $S/new.json || exit 1
python3 - <<EOP
import json,os
f='$S/vol10.json'; v=json.load(open(f)) if os.path.exists(f) else {}
for r in json.load(open('$S/new.json')):
    if 'error' in r: print('ERR',r['id'],r['error'][:220]); continue
    v[r['id']]=r['vol']
    print(f"{r['kind'][:9]:9} {r['id']:20} v{r['vol']:6} {r['seconds']:5.1f}s L{r['loudness_db']:6} pk{r['peak_db']:6} br{r['brightness_hz']} b{r['share_under_200hz']} w{r['stereo_width']} hz{r.get('pitch_hz')} j{r['edge_jump']}")
json.dump(v,open(f,'w'))
EOP
python3 $S/build10.py
