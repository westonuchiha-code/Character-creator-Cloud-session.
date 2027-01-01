cd /home/user/Character-creator-Cloud-session./packages/monster_kit
for d in "Knuckle Wrecker" "Rust Kong" "Showroom Bruiser" "Grape Crusher"; do
for P in "forearm_door,hand_|fist_" "forearm_door,upper_|shoulder_|frame_chest|pec|jaw|skull|crown"; do
flutter test tool/junk_ape_clip_test.dart --dart-define=TOP=40 --dart-define="DESIGN=$d" --dart-define="PAIR=$P" > $S/one.txt 2>&1
echo "$d | $P | $(grep -c 'CLIP   ' $S/one.txt) pairs, sum $(grep 'CLIP   ' $S/one.txt | awk '{s+=$2} END{print s}') cm, worst $(grep 'CLIP   ' $S/one.txt | sort -k2 -n -r | head -1)"
done; done
