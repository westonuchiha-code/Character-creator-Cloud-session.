// Paint splatter textures (EXPORTS.md, Effects: Paint splatter): the
// sister set of the blood spatters, in any paint colour, wet or dried.
// The recipes are in paint_library.dart, how paint moves in [PaintFlow].
//
// Paint is not blood: it is one even, solid colour, so what shows its
// shape is the light on it. Every mark is painted as a thickness and lit
// from the upper left as the raised, rounded skin it is.
part of 'spatter.dart';

/// The kinds of paint splatter.
enum PaintGroup {
  blob('Heavy blobs and drops'),
  string('Strings and loops'),
  web('Webs'),
  run('Thick runs and drips'),
  burst('Bursts from a barrel'),
  drive('Driven through: sheets and side throws'),
  wheel('Off a wheel, and tyre tracks'),
  wind('Blown back by the wind'),
  pool('Puddles'),
  toon('Cartoon');

  const PaintGroup(this.label);
  final String label;
}

/// A texel's tone in a paint splatter.
abstract final class PaintTone {
  static const clear = 0, thin = 1, light = 2, body = 3, shade = 4;
  static const shine = 5, outline = 6;
  static const names = [
    'clear',
    'thin',
    'light',
    'body',
    'shade',
    'shine',
    'outline',
  ];

  /// Each tone's grey in the tintable picture.
  static const grey = [0, 176, 222, 200, 148, 255, 36];
}

/// A paint colour: its tones wet and dried.
class PaintTones {
  const PaintTones({
    required this.name,
    required this.thin,
    required this.light,
    required this.body,
    required this.shade,
    required this.shine,
    required this.outline,
    required this.driedThin,
    required this.driedLight,
    required this.driedBody,
    required this.driedShade,
  });

  /// Paint of any colour ([rgb]: its body, 0xRRGGBB): the lit, shaded
  /// and shining tones and the dried ones worked out from it.
  factory PaintTones.from(int rgb, {String name = 'custom'}) {
    final c = [(rgb >> 16) & 0xFF, (rgb >> 8) & 0xFF, rgb & 0xFF];
    final lum = (c[0] * 0.3 + c[1] * 0.59 + c[2] * 0.11) / 255;
    // ([k] of its own light, then [white] of the way to white.)
    int mix(double k, double white) {
      var out = 0;
      for (final v in c) {
        final m = (v * k * (1 - white) + 255 * white).round().clamp(0, 255);
        out = (out << 8) | m;
      }
      return out;
    }

    // (Dark paint shows its shape by what it reflects, pale paint by its
    // shade.)
    final lift = 0.1 + 0.12 * (1 - lum);
    return PaintTones(
      name: name,
      thin: mix(0.88, 0.02),
      light: mix(1.04, lift),
      body: mix(1, 0),
      shade: mix(0.7 + 0.06 * lum, 0),
      shine: mix(1, 0.78),
      outline: mix(0.18, 0),
      driedThin: mix(0.82, 0.03),
      driedLight: mix(0.96, 0.05 + 0.06 * (1 - lum)),
      driedBody: mix(0.92, 0.02),
      driedShade: mix(0.7, 0.01),
    );
  }

  final String name;

  /// 0xRRGGBB each.
  final int thin, light, body, shade, shine, outline;
  final int driedThin, driedLight, driedBody, driedShade;

  /// Down in the cracks, where it dries cracked (mud).
  int get driedCrack =>
      ((driedShade >> 16 & 0xFF) * 6 ~/ 10) << 16 |
      ((driedShade >> 8 & 0xFF) * 6 ~/ 10) << 8 |
      (driedShade & 0xFF) * 6 ~/ 10;

  Map<String, Object?> toJson() => {
    'body': _hex(body),
    'fresh': {
      'thin': _hex(thin),
      'light': _hex(light),
      'body': _hex(body),
      'shade': _hex(shade),
      'shine': _hex(shine),
      'outline': _hex(outline),
    },
    'dried': {
      'thin': _hex(driedThin),
      'light': _hex(driedLight),
      'body': _hex(driedBody),
      'shade': _hex(driedShade),
      'shine': _hex(driedLight),
      'outline': _hex(driedCrack),
    },
  };
}

/// The built-in paint colours, by name. (Any other: [PaintTones.from].)
final paintColours = [
  PaintTones.from(0xF2EFE6, name: 'white'),
  PaintTones.from(0x22222A, name: 'black'),
  PaintTones.from(0xE0202C, name: 'red'),
  PaintTones.from(0xFF7A14, name: 'orange'),
  PaintTones.from(0xFFD014, name: 'yellow'),
  PaintTones.from(0x22B84A, name: 'green'),
  PaintTones.from(0x1C6CF0, name: 'blue'),
  PaintTones.from(0xFF3C9C, name: 'pink'),
];

/// The paint colour named [name] (white if there is none).
PaintTones paintColour(String name) => paintColours.firstWhere(
  (c) => c.name == name,
  orElse: () => paintColours.first,
);

/// One paint splatter texture, or one of mud (mud_splat.dart).
class PaintSplat {
  PaintSplat._(
    this.id,
    this.group,
    this.label,
    this.surfaces,
    this._paint, {
    required this.width,
    required this.height,
    required this.across,
    required this.lay,
    this.mud = false,
  });

  /// Its number in the library (1 up), for sheets and talk.
  int get number => (mud ? mudLibrary : paintLibrary).indexOf(this) + 1;

  /// Whether it is mud.
  final bool mud;

  /// `paint_blob_fat`, `paint_run_long`...
  final String id;
  final PaintGroup group;
  final String label;

  /// What it is made for: `floor`, `wall`, `object`, `vehicle`,
  /// `character`.
  final List<String> surfaces;
  final int width, height;

  /// How wide the whole picture is in the world, in metres, for paint as
  /// it falls and flies in life ([metres]: width and height).
  final double across;
  List<double> get metres => [
    across,
    double.parse((across * height / width).toStringAsFixed(3)),
  ];

  /// Of the cartoon set (outlined, flat colour).
  bool get toon => group == PaintGroup.toon;

  /// How it is laid: `anywhere`, `upright` (its top is up), `along x`
  /// (the way it was thrown, driven or blown is left to right).
  final String lay;

  final void Function(_Pad p) _paint;
  Uint8List? _map;

  /// Its tones ([PaintTone]), [width] x [height], row by row.
  Uint8List get tones => _map ??= _paintTonesOf(this);

  Uint8List? _dry;

  /// Its tones dried: mud cracks where it is thick, paint keeps its own.
  Uint8List get driedTones =>
      mud && !toon ? _dry ??= _cracked(this, tones) : tones;

  /// How much of it is paint, 0..1.
  double get cover {
    var n = 0;
    for (final t in tones) {
      if (t != 0) n++;
    }
    return n / tones.length;
  }

  /// The sides of the picture its paint runs off (`left`, `right`, `top`,
  /// `bottom`): lay it with that side against an edge, or over paint, as
  /// it is cut straight there.
  List<String> get runsOff {
    bool off(int n, int Function(int i) at) {
      var wet = 0;
      for (var i = 0; i < n; i++) {
        if (tones[at(i)] != 0) wet++;
      }
      return wet > n * 0.08;
    }

    return [
      if (off(height, (i) => i * width)) 'left',
      if (off(height, (i) => i * width + width - 1)) 'right',
      if (off(width, (i) => i)) 'top',
      if (off(width, (i) => (height - 1) * width + i)) 'bottom',
    ];
  }

  Map<String, Object?> toJson() => {
    'number': number,
    'id': id,
    'group': group.name,
    'label': label,
    'surfaces': surfaces,
    'size': [width, height],
    'metres': metres,
    'style': toon
        ? 'cartoon'
        : mud
        ? 'mud'
        : 'paint',
    'lay': lay,
    'runsOff': runsOff,
    'cover': double.parse(cover.toStringAsFixed(3)),
  };
}

/// The splatter with the id [id].
PaintSplat paintSplatNamed(String id) =>
    paintLibrary.firstWhere((s) => s.id == id);

Uint8List _paintTonesOf(PaintSplat s) {
  final p = _Pad(
    s.width,
    s.height,
    _seedOf(s.id),
    false,
    even: true,
    mud: s.mud,
    flat: s.toon,
  );
  s._paint(p);
  if (s.mud) p.muddy();
  return s.toon ? p.toonTones() : _lit(p);
}

/// The paint on [p] as a raised, rounded skin lit from the upper left:
/// lit and shaded shoulders, a shine on the shoulders toward the light,
/// flat where it is only a film.
Uint8List _lit(_Pad p) {
  const round = 5.0;
  final w = p.w, h = p.h, n = w * h;
  final out = Uint8List(n);
  // How far each texel is from the edge of the paint, up to [round]
  // (nothing past the picture's side counts as an edge).
  final d = Float32List(n);
  for (var i = 0; i < n; i++) {
    d[i] = p.t[i] >= 0.14 ? round : 0;
  }
  void near(int i, int x, int y, double by) {
    if (x < 0 || y < 0 || x >= w || y >= h) return;
    final v = d[y * w + x] + by;
    if (v < d[i]) d[i] = v;
  }

  for (var y = 0; y < h; y++) {
    for (var x = 0; x < w; x++) {
      final i = y * w + x;
      near(i, x - 1, y, 1);
      near(i, x, y - 1, 1);
      near(i, x - 1, y - 1, 1.41);
      near(i, x + 1, y - 1, 1.41);
    }
  }
  for (var y = h - 1; y >= 0; y--) {
    for (var x = w - 1; x >= 0; x--) {
      final i = y * w + x;
      near(i, x + 1, y, 1);
      near(i, x, y + 1, 1);
      near(i, x + 1, y + 1, 1.41);
      near(i, x - 1, y + 1, 1.41);
    }
  }
  // How deep it lies, levelled out: wet paint keeps no sharp steps.
  var deep = Float32List.fromList(p.t);
  for (var pass = 0; pass < 3; pass++) {
    final next = Float32List(n);
    for (var y = 0; y < h; y++) {
      for (var x = 0; x < w; x++) {
        final i = y * w + x;
        if (d[i] <= 0) continue;
        var sum = 0.0, by = 0;
        for (var oy = -1; oy <= 1; oy++) {
          for (var ox = -1; ox <= 1; ox++) {
            final xx = x + ox, yy = y + oy;
            if (xx < 0 || yy < 0 || xx >= w || yy >= h) continue;
            if (d[yy * w + xx] <= 0) continue;
            sum += deep[yy * w + xx];
            by++;
          }
        }
        next[i] = sum / by;
      }
    }
    deep = next;
  }
  // Its height: a rounded shoulder, higher where paint lies on paint.
  final z = Float32List(n);
  for (var i = 0; i < n; i++) {
    if (d[i] <= 0) continue;
    final e = 1 - d[i] / round;
    z[i] = p.t[i] < 0.5
        ? 0.25
        : round * 0.75 * math.sqrt(1 - e * e) + 1.4 * (deep[i] - 1);
    // (Mud is lumps and grit all through.)
    if (p.mud) {
      final x = i % w, y = i ~/ w;
      z[i] +=
          3.6 * _noise(x / 6.5, y / 4.6, p.seed + 51) +
          1.5 * _noise(x / 2.9, y / 2.3, p.seed + 52);
    }
  }
  double at(int x, int y) =>
      z[y.clamp(0, h - 1) * w + x.clamp(0, w - 1)].toDouble();
  double smooth(int x, int y) =>
      (at(x, y) * 2 +
          at(x - 1, y) +
          at(x + 1, y) +
          at(x, y - 1) +
          at(x, y + 1)) /
      6;
  for (var y = 0; y < h; y++) {
    for (var x = 0; x < w; x++) {
      final i = y * w + x;
      if (d[i] <= 0) continue;
      if (p.t[i] < 0.5) {
        out[i] = PaintTone.thin;
        continue;
      }
      final lit =
          (smooth(x + 1, y) -
              smooth(x - 1, y) +
              smooth(x, y + 1) -
              smooth(x, y - 1)) *
          0.36;
      final wet = _noise(x / 6, y / 6, p.seed + 31);
      out[i] = lit > 0.5
          ? (d[i] >= 2 && (p.mud ? wet > 0.68 : d[i] < 3.9 && wet > 0.52)
                ? PaintTone.shine
                : PaintTone.light)
          : lit < -0.5
          ? PaintTone.shade
          : PaintTone.body;
    }
  }
  return out;
}

/// [s] in the paint colour [c], wet or [dried].
FxImage renderPaint(PaintSplat s, PaintTones c, {bool dried = false}) {
  final dry = dried && !s.toon;
  final rgb = dry
      ? [
          0,
          c.driedThin,
          c.driedLight,
          c.driedBody,
          c.driedShade,
          c.driedLight,
          c.driedCrack,
        ]
      : [0, c.thin, c.light, c.body, c.shade, c.shine, c.outline];
  final img = FxImage(s.width, s.height);
  final t = dry ? s.driedTones : s.tones;
  for (var i = 0; i < t.length; i++) {
    if (t[i] == 0) continue;
    final v = rgb[t[i]];
    img.rgba
      ..[i * 4] = (v >> 16) & 0xFF
      ..[i * 4 + 1] = (v >> 8) & 0xFF
      ..[i * 4 + 2] = v & 0xFF
      ..[i * 4 + 3] = 255;
  }
  return img;
}

/// [s] as a grey picture to tint: multiply it by a colour, or swap each
/// grey ([PaintTone.grey]) for a tone of the colour.
FxImage paintTint(PaintSplat s, {bool dried = false}) {
  final img = FxImage(s.width, s.height);
  final t = dried ? s.driedTones : s.tones;
  for (var i = 0; i < t.length; i++) {
    if (t[i] == 0) continue;
    final g = PaintTone.grey[t[i]];
    img.rgba
      ..[i * 4] = g
      ..[i * 4 + 1] = g
      ..[i * 4 + 2] = g
      ..[i * 4 + 3] = 255;
  }
  return img;
}

// ------------------------------------------------------- how it moves

/// How thick, liquid paint moves and what it leaves, in millimetres,
/// metres and metres a second: what the splatters are drawn by, and what
/// a layer of paint on a car or a wall can be laid by.
///
/// Worked out for a barrel of ordinary wall paint with the usual film
/// and drop formulas; [layBy] and the shares in it are judged by eye.
/// Good for pictures and games, not measured on real paint.
abstract final class PaintFlow {
  /// kg/m3, N/m, and Pa s when it moves fast (thrown) and when it
  /// creeps (on a wall): paint thins as it is worked.
  static const density = 1300.0, tension = 0.03;
  static const thrown = 0.2, creeping = 10.0;

  /// The stress it holds without moving, in Pa: why a thin coat stays on
  /// a wall and a run stops.
  static const holds = 2.5;

  /// The thickest coat that stays put on a face leaning [slope] degrees
  /// (90: upright), in mm. Thicker runs.
  static double stays([double slope = 90]) =>
      holds /
      (density * 9.81 * math.max(0.02, math.sin(slope * math.pi / 180))) *
      1000;

  /// How many times wider than the drop its mark is: a drop [mm] across
  /// landing at [speed] m/s. (About half as far as blood spreads.)
  static double spreads(double mm, double speed) => math
      .pow(density * speed * mm / 1000 / thrown, 0.2)
      .toDouble()
      .clamp(1.2, 6.0);

  /// How thick that mark lies, in mm, before it runs.
  static double liesThick(double mm, double speed) {
    final b = spreads(mm, speed);
    return 2 / 3 * mm / (b * b);
  }

  /// How far a mark [across] mm wide lying [thick] mm deep runs down a
  /// face leaning [slope] degrees, in mm: what is above [stays] drains
  /// into one run [runWide] across leaving its own trail; 0 if it stays.
  static double runs(double across, double thick, [double slope = 90]) {
    final stay = stays(slope), over = thick - stay;
    if (over <= 0) return 0;
    final volume = 0.5 * over * math.pi / 4 * across * across;
    return math.min(400, volume / (runWide(across) * 2 * stay));
  }

  /// How wide a run off a mark [across] mm wide is, in mm (the same from
  /// top to bottom), and the bead it stops in.
  static double runWide(double across) => (across * 0.16).clamp(3, 12);
  static double beadWide(double across) => runWide(across) * 1.6;

  /// How long the strings between thrown blobs hold before they part, as
  /// times the blob: far longer than blood's, as paint is too thick to
  /// pinch.
  static const stringTimes = (3.0, 12.0);

  /// How wide a string is, as a share of the blob it hangs from.
  static const stringWide = (0.08, 0.25);

  /// The biggest drops off a tyre turning at [speed] m/s, in mm.
  static double offTyre(double speed) =>
      (60 / math.max(1, speed)).clamp(2, 25).toDouble();

  /// Wet paint streaks back over a car from about this speed (m/s).
  static const windFrom = 15.0;

  /// How far the wind at [speed] m/s draws a wet blob [across] mm wide
  /// back, in mm.
  static double blownBack(double across, double speed) => speed <= windFrom
      ? 0
      : math.min(
          across * 8,
          across * 1.5 * (speed * speed / (windFrom * windFrom) - 1),
        );

  /// What lies at each distance (`metres`) from a burst 200 litre barrel:
  /// `cover` (the share of the surface painted), `thick` (mm), `blob`
  /// (mm across, smallest and biggest) and `string` (mm long).
  static const layBy = [
    (metres: 0.0, cover: 1.0, thick: 2.5, blob: (80, 300), string: (0, 0)),
    (metres: 0.5, cover: 0.9, thick: 1.8, blob: (50, 200), string: (100, 400)),
    (metres: 1.0, cover: 0.6, thick: 1.2, blob: (30, 120), string: (150, 600)),
    (metres: 2.0, cover: 0.28, thick: 0.8, blob: (15, 70), string: (100, 500)),
    (metres: 3.0, cover: 0.12, thick: 0.5, blob: (8, 40), string: (50, 250)),
    (metres: 5.0, cover: 0.03, thick: 0.3, blob: (4, 20), string: (0, 80)),
    (metres: 8.0, cover: 0.0, thick: 0.15, blob: (2, 8), string: (0, 0)),
  ];

  /// The cover (0..1) and thickness (mm) [metres] from the burst.
  static ({double cover, double thick}) layAt(double metres) {
    for (var i = 0; i + 1 < layBy.length; i++) {
      final a = layBy[i], b = layBy[i + 1];
      if (metres > b.metres) continue;
      final f = ((metres - a.metres) / (b.metres - a.metres)).clamp(0.0, 1.0);
      return (
        cover: a.cover + (b.cover - a.cover) * f,
        thick: a.thick + (b.thick - a.thick) * f,
      );
    }
    return (cover: 0, thick: 0);
  }

  static double _r(double v) => double.parse(v.toStringAsFixed(2));

  static Map<String, Object?> toJson() => {
    'about':
        'worked out for ordinary wall paint from a 200 litre barrel, and '
        'judged by eye; lengths in mm unless they say metres',
    'staysThick': {
      for (final d in [90, 60, 30, 10]) '$d': _r(stays(d.toDouble())),
    },
    'marks': [
      for (final (mm, v) in [
        (5.0, 5.0),
        (10.0, 5.0),
        (20.0, 5.0),
        (40.0, 5.0),
        (10.0, 15.0),
        (20.0, 15.0),
        (40.0, 15.0),
      ])
        {
          'drop': mm,
          'speed': v,
          'across': _r(mm * spreads(mm, v)),
          'thick': _r(liesThick(mm, v)),
          'runWide': _r(runWide(mm * spreads(mm, v))),
          'bead': _r(beadWide(mm * spreads(mm, v))),
          'runsUpright': _r(runs(mm * spreads(mm, v), liesThick(mm, v))),
        },
    ],
    'strings': {
      'longTimesBlob': [stringTimes.$1, stringTimes.$2],
      'wideOfBlob': [stringWide.$1, stringWide.$2],
    },
    'offTyre': [
      for (final v in [5.0, 10.0, 20.0, 30.0])
        {'speed': v, 'drop': _r(offTyre(v))},
    ],
    'wind': {
      'from': windFrom,
      'drawnTimesBlob': [
        for (final v in [20.0, 30.0, 40.0])
          {'speed': v, 'times': _r(blownBack(10, v) / 10)},
      ],
    },
    'fromBurst': [
      for (final l in layBy)
        {
          'metres': l.metres,
          'cover': l.cover,
          'thick': l.thick,
          'blob': [l.blob.$1, l.blob.$2],
          'string': [l.string.$1, l.string.$2],
        },
    ],
  };
}

// ------------------------------------------------------------- export

/// The data file's name in a folder of paint splatters.
const paintDataFile = 'paint_splatter.json';

/// A splatter's picture file: `<id>_<colour>.png`, `<id>_<colour>_dried.png`
/// or, to tint, `<id>_tint.png` (and mud's cracked `<id>_tint_dried.png`).
String paintFile(PaintSplat s, {PaintTones? colour, bool dried = false}) =>
    colour == null
    ? '${s.id}_tint${dried && s.mud && !s.toon ? '_dried' : ''}.png'
    : '${s.id}_${colour.name}${dried && !s.toon ? '_dried' : ''}.png';

/// What the data file says (EXPORTS.md, Effects: Paint splatter).
Map<String, Object?> paintJson({List<PaintTones>? colours}) => _splatJson(
  'paint-splatter/1',
  paintLibrary,
  colours ?? paintColours,
  (g) => g.label,
  PaintFlow.toJson(),
);

Map<String, Object?> _splatJson(
  String format,
  List<PaintSplat> library,
  List<PaintTones> cs,
  String Function(PaintGroup g) label,
  Map<String, Object?> flow,
) => {
  'format': format,
  'count': library.length,
  'filter': 'nearest',
  'fade': 'opacity',
  // (Marks on a thing are lit as it is: EXPORTS.md, Effects: Light.)
  'light': 'scene',
  'premultipliedAlpha': false,
  'groups': {
    for (final g in PaintGroup.values)
      g.name: {
        'label': label(g),
        'splatters': [
          for (final s in library)
            if (s.group == g) s.id,
        ],
      },
  },
  'colours': {for (final c in cs) c.name: c.toJson()},
  'tint': {
    'how':
        'multiply <id>_tint.png by any colour, or swap each grey for a '
        'tone of the colour (colours.<name>.fresh / dried)',
    'greys': {
      for (var i = 1; i < PaintTone.names.length; i++)
        PaintTone.names[i]: PaintTone.grey[i],
    },
  },
  'flow': flow,
  'splatters': [
    for (final s in library)
      {
        ...s.toJson(),
        'files': {
          'tint': paintFile(s),
          if (s.mud && !s.toon) 'tintDried': paintFile(s, dried: true),
          for (final c in cs)
            c.name: {
              'fresh': paintFile(s, colour: c),
              if (!s.toon) 'dried': paintFile(s, colour: c, dried: true),
            },
        },
      },
  ],
};

Map<String, List<int>> _splatFiles(
  List<PaintSplat> library,
  List<PaintTones> colours,
  List<int> Function(FxImage) png,
) => {
  for (final s in library) ...{
    paintFile(s): png(paintTint(s)),
    if (s.mud && !s.toon)
      paintFile(s, dried: true): png(paintTint(s, dried: true)),
    for (final c in colours) ...{
      paintFile(s, colour: c): png(renderPaint(s, c)),
      if (!s.toon)
        paintFile(s, colour: c, dried: true): png(
          renderPaint(s, c, dried: true),
        ),
    },
  },
};

/// Every file of the paint set, by name: each splatter's pictures (to
/// tint, and in every colour of [colours] wet and dried) and the data
/// file. [png] turns a picture into a file's bytes.
Map<String, List<int>> paintFiles(
  List<int> Function(FxImage) png, {
  List<PaintTones>? colours,
  List<int> Function(String json)? text,
}) => {
  ..._splatFiles(paintLibrary, colours ?? paintColours, png),
  paintDataFile: (text ?? (String j) => j.codeUnits)(
    _encode(paintJson(colours: colours)),
  ),
};
