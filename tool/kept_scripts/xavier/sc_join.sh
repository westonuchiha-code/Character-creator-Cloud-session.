#!/bin/bash
# join.sh branch... : merge each in order; stop at the first clash in real code.
cd SCRATCH/wt_next || exit 1
for b in "$@"; do
  git merge --no-ff --no-commit origin/$b >SCRATCH/sc/merge_$b.txt 2>&1
  left=""
  while IFS= read -r f; do
    [ -z "$f" ] && continue
    case "$f" in
      LOG.md)
        git show :1:"$f" > $TMPDIR/b 2>/dev/null; git show :2:"$f" > $TMPDIR/o; git show :3:"$f" > $TMPDIR/t
        git merge-file -p --union $TMPDIR/o $TMPDIR/b $TMPDIR/t > "$f"; git add "$f"; echo "$b: LOG.md both kept";;
      apps/character_creator/CATALOGUE.md|apps/character_creator/catalogue/*)
        git checkout --ours -- "$f" && git add "$f"; echo "$b: $f to reprint";;
      *) left="$left $f";;
    esac
  done < <(git diff --name-only --diff-filter=U)
  if [ -n "$left" ]; then echo "$b: CLASH$left"; exit 2; fi
  git commit -q -m "Join $b into main's next version" && echo "$b: joined $(git log -1 --format=%h)"
done
