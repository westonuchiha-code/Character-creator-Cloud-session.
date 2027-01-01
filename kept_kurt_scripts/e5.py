def edit(p,rs):
    s=open(p).read()
    for a,b in rs:
        assert s.count(a)==1,(p,a[:70],s.count(a))
        s=s.replace(a,b)
    open(p,'w').write(s)
R='../../packages/room_kit/'
edit('lib/src/rooms/room_tabs.dart',[
("""          onChanged: (v) => change(o.copyWith(width: v.round())),
        ),
      if (o.hinged) ...[""","""          onChanged: (v) => change(o.copyWith(width: v.round())),
        ),
      if (o.styleInfo?.tall != null) ..._tallRows(ctx, o, len, change),
      if (o.kind == OpeningKind.window && !d.outdoor) ...[
        ColourRow(
          'Light',
          id: 'light:${o.id}',
          value: o.light,
          palette: windowLightColours,
          onPick: (v) => change(o.copyWith(light: () => v)),
          allowNone: true,
          noneLabel: 'None',
          help: 'The light it throws into the room',
        ),
        if (o.light != null)
          NumberRow(
            'Strength',
            id: 'power:${o.id}',
            value: o.power,
            min: RoomOpening.minPower,
            max: RoomOpening.maxPower,
            steps: 7,
            format: (v) => '${(v * 100).round()}%',
            onChanged: (v) => change(o.copyWith(power: (v * 4).round() / 4)),
          ),
      ],
      if (o.hinged) ...["""),
("""/// A roll-up shutter's height: down, half up or up.""","""/// A tall window's rows: its size, its sill, its glass and the glass's
/// colours ([len]: the cells of its run of wall).
List<PageRow> _tallRows(
  RoomCtx ctx,
  RoomOpening o,
  int len,
  void Function(RoomOpening) change,
) {
  final s = o.styleInfo!;
  final wide = math.min(s.maxCells, len - 2);
  final room = ctx.d.wallHeight - 0.15 - RoomOpening.minSill;
  double most(double v) =>
      (math.min(v, room) / RoomOpening.tallStep + 1e-6).floor() *
      RoomOpening.tallStep;
  NumberRow metres(
    String label,
    String id,
    double value,
    double min,
    double max,
    RoomOpening Function(double v) set,
  ) => NumberRow(
    label,
    id: '$id:${o.id}',
    value: value,
    min: min,
    max: max,
    steps: ((max - min) / RoomOpening.tallStep).round().clamp(1, 60),
    format: _metres,
    onChanged: (v) => change(set((v * 5).round() / 5)),
  );
  final built = openingHole(ctx.d, o.id);
  return [
    if (wide > s.minCells)
      NumberRow(
        s.tall == TallShape.round ? 'Size' : 'Width',
        id: 'width:${o.id}',
        value: o.width.toDouble(),
        min: s.minCells.toDouble(),
        max: wide.toDouble(),
        steps: wide - s.minCells,
        format: (v) => _metres(v * RoomDesign.cell),
        onChanged: (v) => change(o.copyWith(width: v.round())),
      ),
    if (s.tall != TallShape.round)
      metres(
        'Height',
        'tall',
        o.tall ?? s.top - s.bottom,
        RoomOpening.minTall,
        most(RoomOpening.maxTall),
        (v) => o.copyWith(tall: () => v),
      ),
    metres(
      'Sill',
      'sill',
      o.sillAt ?? s.bottom,
      RoomOpening.minSill,
      math.max(
        RoomOpening.minSill + RoomOpening.tallStep,
        most(RoomOpening.maxSill + RoomOpening.minTall) - RoomOpening.minTall,
      ),
      (v) => o.copyWith(sillAt: () => v),
    ),
    if (built != null &&
        ((built.top - o.top).abs() > 0.01 ||
            (built.bottom - o.bottom).abs() > 0.01))
      NoteRow(
        'This wall takes it from ${_metres(built.bottom)} '
        'to ${_metres(built.top)} up.',
      ),
    ChoiceRow('Glass', [
      for (final (id, label) in windowGlass)
        Choice(
          label,
          selected: o.glassPattern == id,
          pick: () => change(o.copyWith(glass: () => id)),
          picture: () => GlassPicture(id, o.glassTint, s.tall!),
        ),
    ], id: 'glass:${o.id}'),
    ChoiceRow('Glass colours', [
      for (final (id, label, _) in windowTints)
        Choice(
          label,
          selected: o.glassTint == id,
          pick: () => change(o.copyWith(tint: () => id)),
          picture: () => GlassPicture(o.glassPattern, id, s.tall!),
        ),
    ], id: 'tint:${o.id}'),
  ];
}

/// A roll-up shutter's height: down, half up or up."""),
])
edit('lib/src/rooms/room_stage.dart',[("""/// A picture of a door or window style ([style]: a style id, or
""","""/// A window's glass ([pattern] in [tint]), in a window of [shape].
class GlassPicture extends StatelessWidget {
  const GlassPicture(this.pattern, this.tint, this.shape, {super.key});
  final String pattern, tint;
  final TallShape shape;

  @override
  Widget build(BuildContext context) => CustomPaint(
    painter: _GlassPainter(
      windowGlassId(
        pattern,
        tint,
        shape,
        1.5,
        shape == TallShape.round ? 1.5 : 2.2,
      ),
    ),
    size: Size.infinite,
  );
}

class _GlassPainter extends CustomPainter {
  _GlassPainter(this.id);
  final String id;

  @override
  void paint(Canvas canvas, Size size) {
    final t = windowGlassTexture(id)!, px = t.pixels;
    final s = math.min(size.width / t.w, size.height / t.h);
    final ox = (size.width - s * t.w) / 2, oy = (size.height - s * t.h) / 2;
    final paint = Paint();
    for (var y = 0; y < t.h; y++) {
      for (var x = 0; x < t.w; x++) {
        paint.color = Color(px[y * t.w + x]);
        canvas.drawRect(
          Rect.fromLTWH(ox + x * s, oy + y * s, s + 0.5, s + 0.5),
          paint,
        );
      }
    }
  }

  @override
  bool shouldRepaint(_GlassPainter old) => old.id != id;
}

/// A picture of a door or window style ([style]: a style id, or
""")])
edit(R+'lib/src/build.dart',[("""    depth: RoomDesign.minSize,
    openings: [RoomOpening.of('p', s, RoomWall.back, 1, kind: kind)],""","""    depth: RoomDesign.minSize,
    // (A tall window in a wall that takes it.)
    height: s?.tall == null ? 2.6 : s!.top + 0.4,
    openings: [RoomOpening.of('p', s, RoomWall.back, 1, kind: kind)],""")])
