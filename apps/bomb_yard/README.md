# Bomb Yard

A small demo made only with the creators' exports. See PLAN.md.

- Exports: `cd tool/export && flutter pub get && flutter test test/export_test.dart` (`--dart-define=ONLY=yard,pieces,enemies,items,effects,ui,touch,fonts,player`).
- Pictures of the levels: `flutter test --enable-impeller --enable-flutter-gpu tool/layout_shot_test.dart --dart-define=SEED=3`.
- A film of the test player: `flutter test --enable-impeller --enable-flutter-gpu tool/film_test.dart --dart-define=SEED=5 --dart-define=FROM=18 --dart-define=FOR=8` (raw 20 a second pictures; `STILL=20.5` a PNG, `TOUCH=true` the touch controls, `W`, `H`, `RATIO100` the screen).

Controls: d-pad, left stick or arrows walk; the bottom button or Space puts a bomb down; Start or Escape pauses.
