import re
p='lib/src/design.dart'; s=open(p).read()
def r(a,b,n=1):
    global s
    assert s.count(a)>=1,(a[:60],s.count(a))
    s=s.replace(a,b,n)
r("""    this.roll = false,
    this.leaf = true,
  });
  final String id, label;""","""    this.roll = false,
    this.leaf = true,
    this.tall,
    this.minCells = 0,
    this.maxCells = 0,
    this.glass = 'leaded',
    this.tint = 'honey',
  });
  final String id, label;""")
r("""  /// Whether it has a leaf on hinges.
  bool get hinged => kind == OpeningKind.door && !roll && leaf;
}
""","""  /// Whether it has a leaf on hinges.
  bool get hinged => kind == OpeningKind.door && !roll && leaf;

  /// A tall window's shape (null: not one). Its width ([minCells] to
  /// [maxCells]), its height, its sill and its glass are each window's
  /// own ([cells], [bottom], [top], [glass], [tint]: a new one's).
  final TallShape? tall;
  final int minCells, maxCells;
  final String glass, tint;
}

/// The shapes of the tall windows ([OpeningStyle.tall]; windows.dart).
enum TallShape { rect, arch, pointed, round }
""")
i=s.index("const openingStyles = <OpeningStyle>["); j=s.index("\n];",i)
s=s[:j]+"""
  OpeningStyle(
    'tallLeaded',
    'Tall leaded window',
    OpeningKind.window,
    3,
    0.8,
    3.8,
    tall: TallShape.rect,
    minCells: 1,
    maxCells: 12,
  ),
  OpeningStyle(
    'tallPointed',
    'Tall pointed window',
    OpeningKind.window,
    3,
    0.8,
    4.4,
    tall: TallShape.pointed,
    minCells: 2,
    maxCells: 8,
  ),
  OpeningStyle(
    'tallRound',
    'Big round window',
    OpeningKind.window,
    5,
    1.2,
    3.7,
    tall: TallShape.round,
    minCells: 2,
    maxCells: 12,
  ),
  OpeningStyle(
    'tallColoured',
    'Tall coloured window',
    OpeningKind.window,
    4,
    0.8,
    4.4,
    tall: TallShape.arch,
    minCells: 2,
    maxCells: 8,
    glass: 'shards',
    tint: 'candy',
  ),"""+s[j:]
r("""    this.locked = false,
    this.line,
  });
  final String id;
  final OpeningKind kind;""","""    this.locked = false,
    this.line,
    this.tall,
    this.sillAt,
    this.glass,
    this.tint,
    this.light,
    this.power = 1,
  });
  final String id;
  final OpeningKind kind;""")
r("""  final String? style;
  final double lift;

  /// A new opening""","""  final String? style;
  final double lift;

  /// A tall window's own height and sill (metres; null: its style's),
  /// its glass's pattern and colours ([windowGlass], [windowTints] in
  /// windows.dart; null: its style's). Where the wall is lower than it
  /// is, it is built as tall as fits and keeps its own height.
  final double? tall, sillAt;
  final String? glass, tint;

  /// The colour of the light a window throws into the room (null: none),
  /// and how strong it is (1: as a lamp). It shines on the floor, the
  /// decks and the walls in the window's own shape and glass, and softly
  /// on what stands round (window_build.dart).
  final int? light;
  final double power;

  /// The range of a tall window's height and sill, their step, and the
  /// steps of [power].
  static const minTall = 0.8, maxTall = 6.6, minSill = 0.2, maxSill = 4.0;
  static const tallStep = 0.2;
  static const minPower = 0.25, maxPower = 2.0;

  /// Whether it throws light into the room.
  bool get shines => kind == OpeningKind.window && light != null;

  /// Its glass's pattern and colours (a tall window's).
  String get glassPattern => glass ?? styleInfo?.glass ?? 'leaded';
  String get glassTint => tint ?? styleInfo?.tint ?? 'honey';

  /// A new opening""")
r("""  double get bottom =>
      styleInfo?.bottom ??""","""  double get bottom =>
      (styleInfo?.tall == null ? null : sillAt) ??
      styleInfo?.bottom ??""")
r("""  double get top =>
      styleInfo?.top ??""","""  double get top =>
      _tallTop ??
      styleInfo?.top ??""")
r("""  /// Whether it is a door with a leaf on hinges (the plain door too).""","""  double? get _tallTop {
    final s = styleInfo;
    if (s?.tall == null) return null;
    // (A round one is as high as it is wide.)
    return bottom +
        (s!.tall == TallShape.round
            ? width * RoomDesign.cell - 0.2
            : tall ?? s.top - s.bottom);
  }

  /// Whether it is a door with a leaf on hinges (the plain door too).""")
r("""    bool? locked,
    int? Function()? line,
  }) => RoomOpening(""","""    bool? locked,
    int? Function()? line,
    double? Function()? tall,
    double? Function()? sillAt,
    String? Function()? glass,
    String? Function()? tint,
    int? Function()? light,
    double? power,
  }) => RoomOpening(""")
r("""    locked: locked ?? this.locked,
    line: line == null ? this.line : line(),
  );""","""    locked: locked ?? this.locked,
    line: line == null ? this.line : line(),
    tall: tall == null ? this.tall : tall(),
    sillAt: sillAt == null ? this.sillAt : sillAt(),
    glass: glass == null ? this.glass : glass(),
    tint: tint == null ? this.tint : tint(),
    light: light == null ? this.light : light(),
    power: power ?? this.power,
  );""")
r("""    if (locked && kind == OpeningKind.door) 'locked': true,
  };""","""    if (locked && kind == OpeningKind.door) 'locked': true,
    if (styleInfo?.tall != null) ...{
      'height': ?tall,
      'sill': ?sillAt,
      'glass': ?glass,
      'tint': ?tint,
    },
    if (shines) ...{
      'light': colourHex(light!),
      if (power != 1) 'power': power,
    },
  };""")
r("""      width: s?.cells ?? numOf(j['width'])?.toInt() ?? 2,""","""      width: s != null && s.tall == null
          ? s.cells
          : numOf(j['width'])?.toInt() ?? s?.cells ?? 2,""")
r("""      locked: j['locked'] == true,
      line: numOf(j['line'])?.toInt(),
    );""","""      locked: j['locked'] == true,
      line: numOf(j['line'])?.toInt(),
      tall: s?.tall == null ? null : numOf(j['height'])?.toDouble(),
      sillAt: s?.tall == null ? null : numOf(j['sill'])?.toDouble(),
      glass: s?.tall != null && j['glass'] is String
          ? j['glass'] as String
          : null,
      tint: s?.tall != null && j['tint'] is String ? j['tint'] as String : null,
      light: colourFromHex(j['light']),
      power: (numOf(j['power'])?.toDouble() ?? 1).clamp(minPower, maxPower),
    );""")
open(p,'w').write(s)
