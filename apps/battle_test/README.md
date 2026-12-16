# Battle Test

Windows, Android, Linux. A small turn-based fight for trying out the
characters, their battle moves and a PS1-era JRPG battle camera: Juno,
Kei and Bo against a crowd grunt, a big spider and a bat.

- The party as the battle party export carries them (Juno: sword and
  shield, Kei: sword, Bo: a vape wand), playing the Character Creator's
  own battle moves for what they carry (`gearMove` + `buildClip`, read
  from `apps/character_creator/lib/src/moves`, never changed here). The
  grunt is the export's crowd shuffle; the spider (Neon Brute, drawn 1.7
  times its size) and the bat (Flying Fox, 1.25 times) come from
  monster_kit with their own moves.
- Commands: Attack, Skill (Juno: Power Strike, Kei: Thunder, Bo: Heal),
  Defend (half the hurt until its next turn), Item (a Potion, three
  shared). Turn order by speed each round, a simple enemy turn, a win or
  a loss, Fight again. Rules: `lib/src/battle.dart`.
- The camera (`lib/src/director.dart`): every moment of a turn gets a
  shot picked for it (close-ups of whoever acts and whoever is hit, wide
  views, pans across the field, circles round it, over the shoulder for
  the menu), eased moves, cuts or blends, never the same kind twice in a
  row, never still; a shot turns to its other side when a fighter stands
  in the way.
- The screen: party panel (portraits, HP and MP), command menu, target
  marker and target panel, turn order, round, the action's name, bouncing
  damage numbers, vfx_kit effects. Pixel fonts from font_kit (Dialog,
  Arcade). Clean look (full resolution).
- Ground: plain grass for now.
- Controls: keyboard (arrows or WASD, Enter / Space / Z to choose, Esc /
  Backspace / X to go back), controller (d-pad, A, B; pad_input), touch
  (tap a command twice, tap a target twice, or OK / Back).
- Renderer: engine3d's GPU renderer (Impeller + Flutter GPU on in this
  app's Windows runner, Android manifest and Linux runner); it draws with
  the Classic renderer where the GPU one can't start.

Review pictures: `flutter test tool/shot_test.dart --dart-define=OUT=<folder>
--enable-impeller --enable-flutter-gpu` (sheets of shots across a fight,
the ending, a phone-sized and a Retroid-sized screen).
