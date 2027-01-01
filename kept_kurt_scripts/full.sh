# Full hair + realistic run on more-hair, in small parts. Re-run it after a
# restart: parts with a .ok for this commit are skipped.
B=/tmp/claude-0/s/954265419635/scratchpad
M="/home/user/Character-creator-Cloud-session./.claude/worktrees/more-hair"; WANT=ad5ce91c
while pgrep -f flutter_tester >/dev/null; do sleep 5; done
cd "$M"; [ -z "$(git status --short)" ] || { echo "more-hair not clean"; exit 1; }
case "$(git rev-parse HEAD)" in $WANT*) ;; *) git merge --ff-only $WANT || exit 1;; esac
case "$(git rev-parse HEAD)" in $WANT*) ;; *) echo wrong commit; exit 1;; esac
export O=$B/full_$WANT OUT=$B/full_$WANT; mkdir -p $O; cd packages/character_kit
part() { # name file(s) [test name]
  [ -f "$O/$1.ok" ] && return
  if [ -n "$3" ]; then /opt/flutter/bin/flutter test --no-pub $2 --name "$3" > "$O/$1.log" 2>&1; else /opt/flutter/bin/flutter test --no-pub $2 > "$O/$1.log" 2>&1; fi
  r=$?; if [ $r = 0 ] && tail -n3 "$O/$1.log" | grep -q "All tests passed"; then touch "$O/$1.ok"; echo "ok $1 $(date -u +%T) $(tail -n1 "$O/$1.log")"; else echo "FAIL $1 $(date -u +%T)"; fi
}
export -f part
{
for s in Man Woman; do
  echo "hats_flat_$s|test/realistic_hair_test.dart|^$s: hair is flat under every hat"
  for p in 1 2 3 4; do echo "through_${s}_$p|test/hair_through_test.dart|$s: .*part $p"; done
  echo "file_$s|test/realistic_hair_test.dart|^$s: hair and hats are in the exported file"
  echo "hair_rest_$s|test/realistic_hair_test.dart|^$s: (no clip|a hat open|no way through)"
done
for t in hair_over_clothes realistic_beard hair_pieces earrings_under_hair skin_marks; do echo "$t|test/${t}_test.dart|"; done
for f in test/realistic_*_test.dart; do n=$(basename $f _test.dart); case $n in realistic_hair|realistic_beard) ;; *) echo "$n|$f|";; esac; done
} > $O/parts
wc -l < $O/parts
xargs -P 3 -d '\n' -I{} bash -c 'IFS="|" read -r a b c <<< "$1"; part "$a" "$b" "$c"' _ {} < $O/parts
echo "passed $(ls $O/*.ok | wc -l) of $(wc -l < $O/parts)"
