# Mountain bend

A yellow coupe sliding round a mountain hairpin, seen from close behind, the scenery streaking past.

- Set: the Room Creator's forest road (room_kit `forestSample`), on its left-hand hairpin.
- Car: Car Creator Gullwing Coupe, yellow, low GT wing, front wheels steered, a driver seated with `seatCharacter`.
  It is tilted to sit on the road's slope (the ground under its four corners sets its tilt and height).
- `pictures_test.dart` takes three pictures from one camera: the whole scene, the scene without the car, the car alone.
- `compose.py` adds the camera effect: speed blur on the scenery, the car kept sharp on top, a slight tilt.

Nothing is drawn by hand.
