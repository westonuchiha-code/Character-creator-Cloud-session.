def sub(fn,*prs):
    t=open(fn).read()
    for a,b in prs:
        assert t.count(a)==1,(fn,a,t.count(a)); t=t.replace(a,b)
    open(fn,'w').write(t)
sub('low_parts.dart',("    PartSlot.hair,\n    PartSlot.head,","    PartSlot.hair,\n    PartSlot.beard,\n    PartSlot.head,"),("  ...lowPlainHairs,\n","  ...lowPlainHairs,\n  ...lowBeards,\n"),("import 'low_glasses.dart';","import 'low_beards.dart';\nimport 'low_glasses.dart';"))
t=open('ps2_shape.dart').read(); assert t.count("      ...hairSheets,\n")==2; t=t.replace("      ...hairSheets,\n","      ...hairSheets,\n      ...beardSheets,\n"); open('ps2_shape.dart','w').write(t)
sub('ps2_shape.dart',("part 'ps2_block_hands.dart';","part 'ps2_beard.dart';\npart 'ps2_block_hands.dart';"),
 ("  /// The columns of a block of hair","  /// The beard that is a piece of its own ([BeardAtlas], `ps2_beard.dart`),\n  /// and how long its front is from edge to end (metres).\n  final beardSheets = <PSheet>[];\n  double beardLong = 0;\n\n  /// The columns of a block of hair"),
 ("        gearSheets.clear();\n      }\n    }\n  }","        gearSheets.clear();\n      }\n    }\n    if (beard case final b?) _beard(b);\n  }"),
 ("        glassSheets.isEmpty &&\n        gear.isEmpty","        glassSheets.isEmpty &&\n        beardSheets.isEmpty &&\n        gear.isEmpty"),
 ("        ('hat', PartSlot.head, RPage.hat, hatSheets),","        ('beard', PartSlot.beard, RPage.beard, beardSheets),\n        ('hat', PartSlot.head, RPage.hat, hatSheets),"))
sub('body_shape.dart',("  skirt,\n  hair,","  skirt,\n  hair,\n  beard,"))
sub('ps2_paint.dart',("part 'ps2_bib_paint.dart';","part 'ps2_beard_paint.dart';\npart 'ps2_bib_paint.dart';"),
 ("    // The ear's soft shade on the head behind it.\n","    c = beardRoots(c, deg, h, hx, seen, l);\n    // The ear's soft shade on the head behind it.\n"))
sub('ps2_hair_paint.dart',("  PartSlot get _slot => _gear\n","  PartSlot get _slot => page == RPage.beard\n      ? PartSlot.beard\n      : _gear\n"),
 ("  bool get open => _gear ||","  bool get open =>\n      page == RPage.beard || _gear ||"),
 ("    if (_plain) return _o.plainPicture(size);","    if (_plain) return _o.plainPicture(size);\n    if (page == RPage.beard) return _o.beardPicture(size);"))
t=open('body_glb.dart').read()
assert t.count("            RPage.hair ||\n            RPage.hat")==1
t=t.replace("            RPage.hair ||\n            RPage.hat","            RPage.hair ||\n            RPage.beard ||\n            RPage.hat")
t=t.replace("final size = lowPicture!.size ~/ (glass ? 2 : 1);","final size =\n        lowPicture!.size ~/ (glass || p.page == RPage.beard ? 2 : 1);")
t=t.replace("    // (Glasses: small, a quarter of the figure's picture.)","    // (Glasses and a beard: small, a quarter of the figure's picture.)")
for a in ["        design.face,\n        size: picture","RFacePainter.of(design.face,","          design.face,\n          size: lowPicture","skirt, design.face,","p.page, design.face)"]:
    assert t.count(a)==1,a; t=t.replace(a,a.replace("design.face","look"))
t=t.replace("  final s = body.spec;\n","  final s = body.spec, look = design.paintedFace;\n",1)
open('body_glb.dart','w').write(t)
sub('body_spec.dart',("import '../parts.dart' show FacetParts, PartSlot;","import '../parts.dart' show ColorChannel, FacetParts, PartSlot;"),("  /// The low-poly look: the whole figure dressed","""  /// The face as it is painted: with the roots of a beard that is a piece
  /// of its own round the mouth, and the moustache in the beard's colour.
  RFaceLook get paintedFace {
    final w = wear;
    if (w?.at(PartSlot.beard) == null) return face;
    return face.grown(
      w!.colors[ColorChannel.beard] ??
          w.colors[ColorChannel.hair] ??
          w.hair.own[ColorChannel.hair] ??
          0xFF332016,
    );
  }

  /// The low-poly look: the whole figure dressed"""))
sub('face_look.dart',("    this.glasses = false,\n  });\n","    this.glasses = false,\n    this.roots,\n  });\n"),
 ("  final bool moustache, glasses;\n","""  final bool moustache, glasses;

  /// The colour (ARGB) of the beard worn over it as a piece of its own
  /// (`low_beards.dart`), or null: its roots are painted round the mouth
  /// and the moustache is in its colour. Not the face's own: it comes from
  /// what is worn, and is not saved with it.
  final int? roots;

  /// This face under a beard of its own in the colour [color].
  RFaceLook grown(int color) => RFaceLook(
    head: head,
    face: face,
    shape: shape,
    age: age,
    tone: tone,
    nose: nose,
    eyes: eyes,
    ears: ears,
    lips: lips,
    brows: brows,
    iris: iris,
    teeth: teeth,
    beard: beard,
    moustache: moustache,
    glasses: glasses,
    roots: color,
  );
"""),
 ("${iris?.name},${teeth?.name}';","${iris?.name},${teeth?.name}'\n      '${roots == null ? '' : ',$roots'}';"))
sub('face_paint.dart',("    _beard = _beardLayer(look.beard);\n    if (look.moustache) _moustache = RFaceArt.of(RFaceSheet.moustache, 0);\n",
"""    _beard = _beardLayer(look.beard);
    if (look.moustache) _moustache = RFaceArt.of(RFaceSheet.moustache, 0);
    if (look.roots case final c?) {
      _beard = _rooted(_beard, c);
      if (_moustache case final t?) _moustache = _inColour(t, c);
    }
"""),
("  // The beard on [on] (a face with its mouth already on it): not over","""  // [t]'s hair in the colour [c], its own light and dark kept.
  static RTile _inColour(RTile t, int c) {
    final out = t.copy();
    double of(int o) =>
        0.3 * t.px[o] + 0.59 * t.px[o + 1] + 0.11 * t.px[o + 2];
    var sum = 0.0, w = 0.0;
    for (var i = 0; i < t.w * t.h * 4; i += 4) {
      sum += of(i) * t.px[i + 3];
      w += t.px[i + 3];
    }
    final mean = math.max(0.01, sum / math.max(0.01, w));
    for (var i = 0; i < t.w * t.h * 4; i += 4) {
      // (A pale one is not blown out: its light is drawn in.)
      final k = 0.9 * math.pow(of(i) / mean, 0.7);
      for (var ch = 0; ch < 3; ch++) {
        out.px[i + ch] = ((c >> (16 - 8 * ch) & 255) / 255 * k).clamp(0.0, 1.0);
      }
    }
    return out;
  }

  // The roots, in the colour [c], of a beard that is a piece of its own,
  // where the mouth moves: under the lip and beside it, up to where a
  // moustache ends (round that the head's own picture has them). [on]: a
  // painted beard under them.
  static RTile _rooted(RTile? on, int c) {
    final t = on == null ? RTile(_n, _n) : _inColour(on, c);
    for (var y = 108; y < _n; y++) {
      for (var x = 48; x < 112; x++) {
        final px = x + 0.5, py = y + 0.5;
        final hx = (px - RFaceMap.midX).abs() / RFaceMap.scale;
        final h = (RFaceMap.chinY - py) / RFaceMap.scale;
        final hairs = _vnoise(px * 1.7, py * 0.55);
        final top = rTab(const [
          0, 0.13, 0.03, 0.125, 0.06, 0.105, 0.11, 0.115, 0.14, 0.15, //
          0.165, 0.235, 0.2, 0.25,
        ], hx);
        final a =
            rSmooth(top + 0.02, top - 0.02, h + 0.025 * (hairs - 0.5)) *
            rSmooth(0.195, 0.17, hx) *
            0.92;
        final o = (y * _n + x) * 4;
        if (a <= math.max(0.01, t.px[o + 3])) continue;
        final k = 0.62 + 0.45 * _vnoise(px * 2.3 + 40, py * 0.7 + 9);
        for (var ch = 0; ch < 3; ch++) {
          t.px[o + ch] = (c >> (16 - 8 * ch) & 255) / 255 * k;
        }
        t.px[o + 3] = a;
      }
    }
    return t;
  }

  // The beard on [on] (a face with its mouth already on it): not over"""))
