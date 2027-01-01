import re
def sub(p,*prs):
    s=open(p).read()
    for a,b in prs:
        assert s.count(a)==1,(p,a[:80],s.count(a)); s=s.replace(a,b)
    open(p,'w').write(s)
R='packages/room_kit/lib/src/'
s=open(R+'design.dart').read()
s,n=re.subn(r"if \(pane != null &&\s+kind == OpeningKind.window &&\s+styleInfo\?\.tall == null\)\s+'pane'","if (pane != null && kind == OpeningKind.window) 'pane'",s); assert n==1
open(R+'design.dart','w').write(s)
s=open(R+'openings.dart').read()
i=s.index("    if (s.tall case final shape?) {\n      final line = tallOutline"); j=s.index("    extras['window'] = {\n      'width': round4(l),\n      'sill': round4(y0),\n      'top': round4(y1),\n      if (s.tall",i)
e=s.index("    };\n",j)+7
s=s[:i]+"""    extras['window'] = {
      'width': round4(l),
      'sill': round4(y0),
      'top': round4(y1),
      if (s.tall != null) ...{
        'shape': s.tall!.name,
        // (In one of the looks its own glass is not there.)
        if (o.pane == null) ...{'glass': o.glassPattern, 'tint': o.glassTint},
      },
    };
    RoomPart? sheet;
    if (s.tall case final shape?) {
      final line = tallOutline(shape, 0, l, y0, y1);
      // (A yard's thick wall: its outside surround on its outside.)
      _tallFrame(frame, shape, l, y0, y1, line, depth);
      sheet = _tallGlass(o, shape, l, y0, y1, line);
    } else {
      _window(frame, s.id, l, y0, y1, _holeShape(o, 0, l, y0, y1));
    }
    if (o.pane != null) {
      // (Its glass in the look: a tall one's sheet, or every painted
      // pane's faces, wherever its sashes hold them; glass blocks have
      // none and only take cloth.)
      bool glass(ShapePart p) => p.tex?.startsWith('op_pane') ?? false;
      final panes = frame.parts.where(glass).toList();
      final all = frame.parts.toList();
      extras['pane'] = o.pane!.toJson();
      return RoomPart(
        'window_${o.id}',
        position: Vector3(u0, 0, 0),
        extras: extras,
        children: [
          ..._kitParts('opening_${o.id}_frame', [
            for (final p in all)
              if (!glass(p)) p,
          ]),
          ..._insideWindow(
            o,
            sheet?.mesh ??
                (panes.isEmpty ? null : _merge(panes, all: all, cull: all)),
            l,
            y0,
            y1,
          ),
        ],
      );
    }
    if (sheet != null) children.add(sheet);
"""+s[e:]
a="    const z = 0.105, over = 0.09;\n"; assert s.count(a)==1
s=s.replace(a,"""    // (A tall one's stone sill stands farther out.)
    final z = o.styleInfo?.tall == null ? 0.105 : 0.17;
    const over = 0.09;
""")
a="(cloth ? 0.15 : 0.092) +"; assert s.count(a)==1
s=s.replace(a,"(cloth ? (o.styleInfo?.tall == null ? 0.15 : 0.215) : 0.092) +")
open(R+'openings.dart','w').write(s)
sub(R+'window_build.dart',("  final tex = tall == null\n","  // (In one of the looks: plain panes' light, not its own glass's.)\n  final tex = tall == null || o.pane != null\n"))
sub(R+'build.dart',("          for (var y = 0.5 * g; y < h - 1e-3; y += 0.5 * g) y,\n","          // (The same rows as a wall with no openings.)\n          for (var k = 1; k < rowCount; k++) k * h / rowCount,\n"))
T='apps/character_creator/lib/src/rooms/room_tabs.dart'
sub(T,("""      // (A tall window has patterns and colours of glass of its own.)
      if (o.kind == OpeningKind.window && o.styleInfo?.tall == null) ...[""","      if (o.kind == OpeningKind.window) ...["),
 ("    ChoiceRow('Glass', [\n","    // (Its own glass: not in one of the looks.)\n    if (o.pane == null) ...[\n    ChoiceRow('Glass', [\n"),
 ("""          picture: () => GlassPicture(o.glassPattern, id, s.tall!),
        ),
    ], id: 'tint:${o.id}'),
""","""          picture: () => GlassPicture(o.glassPattern, id, s.tall!),
        ),
    ], id: 'tint:${o.id}'),
    ],
"""))
sub('apps/character_creator/MANUAL.md',("""  inside, in every window style and width but the tall ones, which have
  glass of their own: **Looks like**, the cloth's""","""  inside, in every window style and width (a tall window's own **Glass**
  comes back with **Its own glass**): **Looks like**, the cloth's"""))
sub('apps/character_creator/EXPORTS.md',("`shape` (`rect`, `arch`, `pointed`, `round`), `glass` and `tint`.\n","`shape` (`rect`, `arch`, `pointed`, `round`), `glass` and `tint` (these two\nleft out, with the glass itself, in one of a room's window looks: `pane`).\n"))
sub('packages/room_kit/test/opening_sides_test.dart',("""          final inset = style == null ? 0.0 : openingInset;
""","""          final tall = openingStyle(style)?.tall;
          final inset = style == null
              ? 0.0
              : tall != null
              ? tallInset
              : openingInset;
"""),("""          // (A round one's cut closes itself; an arch's from its spring.)
          final want = style == 'round'
""","""          // (A round one's cut closes itself; an arch's from its spring:
          // a tall one's head is as high as half its width, a pointed
          // one's as two arcs of its width, neither over 0.6 of it.)
          double head(double h) => h < (y1 - y0) * 0.6 ? h : (y1 - y0) * 0.6;
          final want = style == 'round' || tall == TallShape.round
"""),("""                    style == 'arch' || style == 'archway' ? y1 - wide / 2 : y1,
""","""                    switch (tall) {
                      TallShape.arch => y1 - head(wide / 2),
                      TallShape.pointed => y1 - head(wide * 0.866),
                      _ =>
                        style == 'arch' || style == 'archway'
                            ? y1 - wide / 2
                            : y1,
                    },
"""))
