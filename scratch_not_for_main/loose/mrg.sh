S=/tmp/claude-0/s/657987531631/scratchpad; cd $S/sl/apps/character_creator; export PATH=/opt/flutter/bin:$PATH
T="flutter test --no-pub --dart-define=RUN=a"
$T --dart-define=PART=base tool/move_fit_test.dart > $S/ph/m_base.out 2>&1; echo "base $?"
$T tool/catalogue_test.dart > $S/ph/m_cat.out 2>&1; echo "cat $?"
git diff --stat 675f37e2 -- lib/src/move_fit_base.dart CATALOGUE.md catalogue
git diff HEAD --stat -- lib/src/move_fit_base.dart CATALOGUE.md catalogue
