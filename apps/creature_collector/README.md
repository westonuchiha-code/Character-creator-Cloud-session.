# Creature Collector (working name)

A demo: a creature collector with a dark, foggy feel, made only of what the
creators export. Android only; `.ci-skip` keeps it out of the builds for now.

## The first town
`tool/export/lib/town.dart` is its plan: six buildings round a cobbled square,
a lake, the lab, woods all round, and a track north through the tall grass.
`townWays` is every way people walk; nothing may stand on one.

    cd tool/export && flutter pub get
    flutter test test/town_test.dart
    flutter test --enable-impeller --enable-flutter-gpu \
      test/town_view_test.dart --dart-define=OUT=<folder>

The second writes `assets/exports/town.glb` (not in git) and its pictures.
`test/pieces_view_test.dart` pictures every building shape, plant and ground
there is to choose from.
