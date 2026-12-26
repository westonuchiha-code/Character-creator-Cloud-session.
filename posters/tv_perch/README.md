# TV perch

A blonde woman in a blue jacket sits on a small TV, one knee drawn up with both hands on it, the other leg
hanging down beside the screen.

One 3D scene, nothing added to the picture afterwards.

- Character: slim body with longer legs and a smaller head, hair `wavyMane`, `jacket_bolero` in blue (the
  closest to an open blazer), `top_tube`, `shorts_short`, `tights_opaque`, `shoe_heel_low`, darker brows
  (blonde brows vanish on her skin).
- TV: the Room Creator's small TV (`ctTv`, cherry and cream), lifted out of a bare room and scaled 1.9 times so
  she can sit on it.
- The script searches the knee and arm angles (raised foot on the TV top, toe on the floor, hands on the knee)
  and prints two checks: `CLIP` (points of her body inside the TV's box: 0) and `GAP` (seat 0.000, raised foot
  0.005, lowest point above the floor 0.001).
- Run `pictures_test.dart` (creators from main at 08dbbd9 or later) with:
  `OUTER=jacket_bolero TVSCALE=1.9 DIST=3.9 TY=0.8 TZ=0.15 TX=0.1 CX=0.1 CZ=0.0 SOLE=0.125 SEATUP=0.131 UPX=-165
  DNX=-90 DNFOOT=23 DNKNEEMAX=85 TVTURN=90 TVZ=0 HANDFWD=-0.02 HANDOUT=0.07 HEADYAW=55 TWIST=15 SMILE=0.9
  EOPEN=0.62 HEADTILT=8 UALX=-35 UALZ=-27 LALX=-83 LALZ=-52 UARX=-35 UARZ=27 LARX=-83 LARZ=52 YAW=65`
- `polaroid.py` makes `tv_perch_polaroid.png` from `tv_perch_square.png` (the same run with `W=1400 H=1400 TY=0.72 DIST=4.1`).
