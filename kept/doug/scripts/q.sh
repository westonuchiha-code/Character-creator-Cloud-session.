cd "/home/user/Character-creator-Cloud-session./apps/character_creator"; . /tmp/claude-0/s/106461917821/scratchpad/env.sh; R=/tmp/claude-0/s/106461917821/scratchpad/rows
for i in random_export_1 random_export_2 random_export_3; do s=$(date +%s); flutter test --no-pub test/${i}_test.dart > $R/$i.log 2>&1; echo "$i exit $? $(( $(date +%s)-s ))s"; done
