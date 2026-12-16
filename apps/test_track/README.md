# Test Track

Windows, Android, Linux. A small racing game for trying out the cars
(`packages/car_kit`): pick one of the nine stock bodies, or a car saved by
the Car Creator in the Asset Locker (Presets, kind `car`), and drive it
round one flat circuit.

- The circuit: about 800 m, a straight, a fast sweep, an S, a hairpin and
  a long bend; the Room Creator's asphalt, the owner's meadow grass,
  white edge lines, red and white kerbs on the bends, a chequered start
  line. PS1 look, fog.
- Arcade driving: the front wheels steer (less at speed), the wheels
  roll, the grass is slow. Camera behind the car.
- Lap timer: the current lap, the best and the last. The clock starts at
  the first crossing of the line; a lap counts only all the way round.
- Controls: keyboard (W/S or arrows, A/D or arrows), controller (left
  stick or d-pad, A/right trigger throttle, B/X/left trigger brake;
  pad_input), touch (steer buttons left, brake and throttle right).
- Renderer: engine3d's GPU renderer (Impeller + Flutter GPU on in this
  app's Windows runner, Android manifest and Linux runner); it draws with
  the Classic renderer where the GPU one can't start. The corner of the
  screen says which.

Review pictures: `flutter test tool/shot_test.dart --dart-define=OUT=<folder>`
(add `--enable-impeller --enable-flutter-gpu` for the GPU renderer).
