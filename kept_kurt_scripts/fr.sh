B=/tmp/claude-0/s/954265419635/scratchpad
bash $B/hq.sh $B/w1 ${1:-low_hair_choppy_mullet,low_hair_shag_braids,low_hair_shaggy_mullet,low_hair_split_shag,low_hair_kid_mullet,low_hair_flick_mullet} false | tail -1
python3 -c "
from PIL import Image
a=Image.open('$B/w1/hair_1.png').convert('RGB');a.save('$B/beard/z9.png')"
