# Glance

A close-up of a dark-haired woman glancing back over her shoulder, a burning cigarette in her lips.

Everything is in one 3D scene; nothing is added to the picture afterwards.

- Character: cast "Lima" base, hair `himeCut` (long, with a fringe), lips `full` in coral, red tee, gold hoop
  (hidden behind the hair).
- Cigarette: the Room Creator's burning cigarette (`tbCigLit`), lifted out of a bare room and set in her lips.
- Smoke: the Effects library's 2D thin rising trail (`car_steam_light`) on a card standing in the scene at the
  cigarette's burning tip, facing the camera.
- The turn over her shoulder is shared between hips, chest, neck and head; the camera is level with her face.
- Run `pictures_test.dart` (creators from main at 08dbbd9 or later) with:
  `YAW=120 HEADYAW=78 PITCH=0.0 HEAD=1 NECK=0 CIGDROOP=-6 DIST=1.0 TY=0.28 TX=0.06 CIGSCALE=1.5 FRAME=10`
- `polaroid.py` makes `glance_polaroid.png`, the same picture in an instant-photo card.
