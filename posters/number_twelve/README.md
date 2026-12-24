Pictures were taken twice (with the wide arches and without, so the 2D step can colour them):

    OF=riveted OUTDIR=../out/p2  ONLY=both W=2000 H=2000 LINES=660 FACE=0 UP=3.0 DIST=6.4 YAW=40 TY=0.45 TF=0.1 GAP=-0.08 ACROSS=-0.15 SPINE=32 CHEST=22 ARM=-84 FORE=-24 HIPBACK=-0.25 flutter test --enable-impeller --enable-flutter-gpu pictures_test.dart
    OF=none    OUTDIR=../out/p2n (the same)

then compose.py puts the poster together.
