/// The creators' interface files as they are exported (EXPORTS.md, Game
/// UI, Racing HUD and Fonts), typed: a piece and its `.ui.json`, a racing
/// HUD style of `racing_hud.json`, a font's metrics. Pure Dart; nothing
/// the files say is written down here a second time.
library;

import 'dart:convert';

import 'glb.dart' show Json;

/// The folder of the interface files in the exports.
const uiFolder = 'ui';

/// The list of the pieces, the racing HUD's styles, the fonts, and which
/// look they were written for (`UiLook.toJson`).
const uiListFile = 'ui.json',
    uiHudFile = 'racing_hud.json',
    uiFontsFile = 'fonts.json',
    uiLookFile = 'look.json';

double _d(Object? v) => (v! as num).toDouble();
List<double> _ds(Object? v) => [for (final n in v! as List) _d(n)];

/// `#AARRGGBB` or `#RRGGBB` as ARGB.
int uiColour(String text) {
  final v = int.parse(text.substring(1), radix: 16);
  return text.length > 7 ? v : 0xFF000000 | v;
}

/// Left, top, width, height in dots.
typedef UiBox = (double, double, double, double);

UiBox _box(Object? v) {
  final [x, y, w, h] = _ds(v);
  return (x, y, w, h);
}

/// A place on a piece for a game's own writing.
class UiSlot {
  UiSlot(Json j, String? theme)
    : name = j['name']! as String,
      rect = _box(j['rect']),
      font = (j['font'] ?? j['digits']) as String?,
      align = j['align'] as String? ?? 'left',
      colour = j['colour'] is String ? uiColour(j['colour']! as String) : null;

  final String name;
  final UiBox rect;

  /// The glyph set it is written with.
  final String? font;

  /// `left`, `center`, `right`.
  final String align;
  final int? colour;
}

/// How a gauge is read off a value (`hud.form`; Retro Pixel's dials have
/// a needle and no form).
class UiGauge {
  UiGauge._(this._hud);

  /// The gauge in [hud] (null: it is none).
  static UiGauge? of(Json hud) =>
      hud['fill'] is Map || hud['sweep'] is num ? UiGauge._(hud) : null;
  final Json _hud;

  bool get bar => _hud['fill'] is Map;

  /// The needle's piece (a dial), its turning point and the way it points
  /// as drawn.
  String? get needle => _hud['needle'] as String?;

  /// What a dial or an arc turns about.
  (double, double) get centre {
    final [x, y] = _ds(_hud['centre'] ?? _hud['pivot']);
    return (x, y);
  }

  double get zeroAngle => _d(_hud['zeroAngle']);
  double get sweep => _d(_hud['sweep']);

  /// How many parts it lights in (null: smoothly).
  int? get steps =>
      ((_hud['fill'] as Map?)?['cells'] as num? ?? _hud['steps'] as num?)
          ?.toInt();

  /// Where a bar fills, and which way it grows.
  UiBox get fill => _box((_hud['fill']! as Map)['rect']);
  String get grow => (_hud['fill']! as Map)['grow'] as String? ?? 'right';

  /// [value] in [unit] as a share of the gauge, in the gauge's own steps.
  double share(double value, [String? unit]) {
    var u = value;
    final s = (_hud['scales'] as Map?)?[unit];
    if (s is Map) u = (value - _d(s['min'])) / (_d(s['max']) - _d(s['min']));
    u = u.clamp(0.0, 1.0);
    final n = steps;
    return n == null ? u : (u * n).round() / n;
  }
}

/// How a map is filled (`hud.mapArea`, `outline`, `view`).
class UiMap {
  UiMap._(this._hud, this._area);

  static UiMap? of(Json hud, String? frame) {
    final a = hud['mapArea'];
    if (a is! Map) return null;
    // (Retro Pixel's minimap has an area a shape.)
    final area = a['centre'] == null ? a[frame] ?? a.values.first : a;
    return UiMap._(hud, (area as Map).cast());
  }

  final Json _hud, _area;

  (double, double) get centre {
    final [x, y] = _ds(_area['centre']);
    return (x, y);
  }

  (double, double) get radii {
    if (_area['radii'] != null) {
      final [x, y] = _ds(_area['radii']);
      return (x, y);
    }
    final r = _d(_area['radius'] ?? _area['halfSize']);
    return (r, r);
  }

  bool get round => const ['ellipse', 'circle'].contains(_area['shape']);

  /// A square map's cut corners, dots.
  double get cornerCut => (_area['cornerCut'] as num?)?.toDouble() ?? 0;

  /// The whole course at once (else a close view round the car).
  bool get whole => _hud['view'] == 'outline';
  bool get tilted => _hud['view'] == 'tilted';
  bool get turns => _hud['turnsWithCar'] == true;

  Map<String, Object?>? get _line => (_hud['outline'] as Map?)?.cast();

  /// The course's line and the darker one under it (width in dots,
  /// ARGB); null: the piece leaves it to the game.
  (double, int)? get line => _line == null
      ? null
      : (_d(_line!['lineWidth']), uiColour(_line!['colour']! as String));
  (double, int)? get casing => _line == null
      ? null
      : (
          _d(_line!['casingWidth']),
          uiColour(_line!['casingColour']! as String),
        );

  /// Drawn as dots on a grid this wide (null: a line).
  double? get dots => (_line?['dots'] as num?)?.toDouble();
}

/// One piece: its `.ui.json`.
class UiPieceFile {
  UiPieceFile(this.json)
    : name = json['name']! as String,
      id = json['id']! as String,
      theme = json['theme'] as String?,
      kind = json['kind']! as String,
      image = json['image']! as String,
      width = (json['frameWidth']! as num).toInt(),
      height = (json['frameHeight']! as num).toInt(),
      count = (json['frameCount']! as num).toInt(),
      frameNames = [...?(json['frameNames'] as List?)?.cast<String>()],
      nearest = json['filter'] == 'nearest',
      hud = (json['hud'] as Map?)?.cast<String, Object?>() ?? const {};

  factory UiPieceFile.parse(String text) =>
      UiPieceFile(jsonDecode(text) as Json);

  /// The whole file.
  final Json json;

  /// Its files' name, and that without the theme.
  final String name, id;
  final String? theme;

  /// `still`, `variants`, `animation`, `glyphs`, `nineSlice`.
  final String kind;
  final String image;
  final int width, height, count;
  final List<String> frameNames;

  /// Pixel art (else drawn smoothed).
  final bool nearest;

  /// The racing HUD's data (empty: another piece).
  final Json hud;

  /// Which frame is called [name] (null: there is none).
  int? frame(String name) {
    final i = frameNames.indexOf(name);
    return i < 0 ? null : i;
  }

  /// What sits on the spot it marks.
  (double, double) get pivot {
    final p = hud['pivot'] ?? json['pivotPx'];
    final [x, y] = _ds(p);
    return (x, y);
  }

  /// What of a 9-slice stays as drawn: left, top, right, bottom.
  UiBox? get slice {
    final s = json['slice'];
    return s is Map
        ? (_d(s['left']), _d(s['top']), _d(s['right']), _d(s['bottom']))
        : null;
  }

  /// An animation's times.
  late final List<int> durations = [
    for (final d in (json['frameDurationsMs'] as List?) ?? const [])
      (d as num).toInt(),
  ];

  late final List<UiSlot> slots = [
    for (final s in (hud['slots'] as List?) ?? const [])
      UiSlot((s as Map).cast(), theme),
  ];
  UiSlot? slot(String name) => slots.where((s) => s.name == name).firstOrNull;

  /// The colour of [slot]'s writing on the frame called [frame].
  int? slotColour(UiSlot slot, String? frame) {
    final own = ((hud['slotColours'] as Map?)?[frame] as Map?)?[slot.name];
    return own is String ? uiColour(own) : slot.colour;
  }

  late final UiGauge? gauge = UiGauge.of(hud);
  late final UiTouch? touch = UiTouch.of(hud);

  // ---- glyph sets

  late final Map<String, int> _glyphs = {
    for (final (i, g) in ((json['glyphs'] as List?) ?? const []).indexed)
      g as String: i,
  };
  int? glyph(String char) => _glyphs[char];

  /// The dot of a glyph's frame that goes on the pen.
  (double, double) get origin {
    if (hud['origin'] == null) return (0, 0);
    final [x, y] = _ds(hud['origin']);
    return (x, y);
  }

  /// How high its letters stand.
  double get capHeight =>
      (hud['capHeight'] as num?)?.toDouble() ?? height.toDouble();

  /// How far the pen moves after [char]. Digits share one step, so a
  /// changing number does not jiggle.
  double advance(String char) {
    final i = glyph(char);
    if (i == null) return (hud['spaceAdvance'] as num?)?.toDouble() ?? 4;
    if (hud['advances'] case final List a) return _d(a[i]);
    if (hud['advance'] case final num a when '0123456789'.contains(char)) {
      return a.toDouble();
    }
    final w = json['glyphWidths'] as List?;
    return (w == null ? width : _d(w[i])) + 1;
  }

  double textWidth(String text) =>
      [for (final c in text.split('')) advance(c)].fold(0, (a, b) => a + b);
}

/// Where a control for a finger is on its piece (`hud.touch`), dots of the
/// frame.
class UiTouch {
  UiTouch._(this._json);
  static UiTouch? of(Json hud) =>
      hud['touch'] is Map ? UiTouch._((hud['touch']! as Map).cast()) : null;
  final Json _json;

  /// The control itself (glow and shadow go past it).
  UiBox get rect => _box(_json['rect']);

  /// Its middle and how far from there a touch counts (null: a pad).
  ((double, double), double)? get press {
    final p = _json['press'];
    if (p is! Map || p['centre'] == null) return null;
    final [x, y] = _ds(p['centre']);
    return ((x, y), _d(p['radius']));
  }

  /// The line a steering pad's knob goes along (null: it has none).
  ((double, double), (double, double))? get travel {
    final t = _json['travel'];
    if (t is! Map || t['from'] == null) return null;
    final [ax, ay] = _ds(t['from']);
    final [bx, by] = _ds(t['to']);
    return ((ax, ay), (bx, by));
  }
}

/// How the lines of a layout are to be read: as the style means them, or
/// making room for thumbs on a phone held sideways, or on anything narrower
/// (a handheld, a tablet).
enum HudRoom {
  plain,
  touch,
  touchNarrow;

  /// For touch controls on a screen this wide and high: the exports' own
  /// line between the two is 844 wide for 390 high.
  static HudRoom forTouch(double width, double height) =>
      width * 390 < 844 * height - 1 ? touchNarrow : touch;
}

/// One line of a style's `layout`: a piece and where it sits.
class HudLine {
  const HudLine({
    required this.kind,
    required this.id,
    required this.anchor,
    required this.dx,
    required this.dy,
    this.scale = 1,
    this.opacity = 1,
    this.show = true,
    this.frame,
    this.touchSet,
    this.spare = false,
    this._touch,
    this._narrow,
  });

  HudLine.read(Json j)
    : kind = j['kind']! as String,
      id = j['id']! as String,
      anchor = j['anchor']! as String,
      dx = _d((j['offset']! as List)[0]),
      dy = _d((j['offset']! as List)[1]),
      scale = _d(j['scale'] ?? 1),
      opacity = _d(j['opacity'] ?? 1),
      show = j['show'] != false,
      frame = j['frame'] as String?,
      touchSet = (j['touch'] as Map?)?['set'] as String?,
      spare = (j['touch'] as Map?)?['spare'] == true,
      _touch = (j['withTouch'] as Map?)?.cast(),
      _narrow = (j['withTouchNarrow'] as Map?)?.cast();

  final String kind, id;

  /// The piece's point that goes on the screen's same point.
  final String anchor;

  /// From there, in dots of the style's design height.
  final double dx, dy, scale, opacity;
  final bool show;
  final String? frame;

  /// A control for a finger: which games it is for (`racing`, `action`,
  /// `any`), and whether it is one only a game with a use for it shows.
  final String? touchSet;
  final bool spare;
  final Json? _touch, _narrow;

  /// The line with [room] made for the touch controls.
  HudLine on(HudRoom room) {
    final to = switch (room) {
      HudRoom.plain => null,
      HudRoom.touch => _touch,
      HudRoom.touchNarrow => _narrow ?? _touch,
    };
    if (to == null) return this;
    return HudLine(
      kind: kind,
      id: id,
      anchor: to['anchor']! as String,
      dx: _d((to['offset']! as List)[0]),
      dy: _d((to['offset']! as List)[1]),
      scale: _d(to['scale'] ?? scale),
      opacity: opacity,
      show: show,
      frame: frame,
      touchSet: touchSet,
      spare: spare,
    );
  }

  bool get left => anchor == 'left' || anchor.endsWith('Left');
  bool get right => anchor == 'right' || anchor.endsWith('Right');
  bool get top => anchor.startsWith('top');
  bool get bottom => anchor.startsWith('bottom');

  HudLine copyWith({
    String? kind,
    String? id,
    double? dx,
    double? dy,
    double? scale,
    String? frame,
  }) => HudLine(
    kind: kind ?? this.kind,
    id: id ?? this.id,
    anchor: anchor,
    dx: dx ?? this.dx,
    dy: dy ?? this.dy,
    scale: scale ?? this.scale,
    opacity: opacity,
    show: show,
    frame: frame ?? this.frame,
  );
}

/// One style of `racing_hud.json`.
class HudStyleFile {
  HudStyleFile._(Json j)
    : id = j['id']! as String,
      name = j['name']! as String,
      designHeight = _d(j['designHeight']),
      _pieces = (j['pieces']! as Map).cast(),
      layout = [
        for (final l in j['layout']! as List) HudLine.read((l as Map).cast()),
      ];

  /// The style [id] in the file's [text].
  factory HudStyleFile.parse(String text, String id) => HudStyleFile._(
    ((jsonDecode(text) as Json)['styles']! as List).cast<Json>().firstWhere(
      (s) => s['id'] == id,
    ),
  );

  final String id, name;

  /// The height of the screen its dots are for.
  final double designHeight;
  final Map<String, Object?> _pieces;
  final List<HudLine> layout;

  /// The piece of [kind], and the ones that go with it.
  String pieceId(String kind) => (_pieces[kind]! as Map)['id']! as String;
  List<String> also(String kind) => [
    ...?((_pieces[kind]! as Map)['also'] as List?)?.cast<String>(),
  ];
}

/// One character of a font's sheet.
class FontGlyph {
  FontGlyph(Json j)
    : x = _d(j['x']),
      y = _d(j['y']),
      width = _d(j['width']),
      height = _d(j['height']),
      xOffset = _d(j['xoffset']),
      yOffset = _d(j['yoffset']),
      advance = _d(j['xadvance']);
  final double x, y, width, height, xOffset, yOffset, advance;
}

/// A font's `.bmfont.json`.
class UiFontFile {
  UiFontFile(Json j)
    : lineHeight = _d((j['common']! as Map)['lineHeight']),
      base = _d((j['common']! as Map)['base']),
      _glyphs = {
        for (final c in (j['chars']! as List).cast<Json>())
          (c['id']! as num).toInt(): FontGlyph(c),
      },
      _kernings = {
        for (final k in ((j['kernings'] as List?) ?? const []).cast<Json>())
          ((k['first']! as num).toInt(), (k['second']! as num).toInt()): _d(
            k['amount'],
          ),
      };

  factory UiFontFile.parse(String text) => UiFontFile(jsonDecode(text) as Json);

  /// From one line to the next, and from a line's top to its foot.
  final double lineHeight, base;
  final Map<int, FontGlyph> _glyphs;
  final Map<(int, int), double> _kernings;

  /// [rune]'s glyph (one the font has not: its question mark).
  FontGlyph? glyph(int rune) => _glyphs[rune] ?? _glyphs[0x3F];

  double kerning(int first, int second) => _kernings[(first, second)] ?? 0;

  double width(String text) {
    var pen = 0.0;
    int? was;
    for (final r in text.runes) {
      if (was != null) pen += kerning(was, r);
      pen += glyph(r)?.advance ?? 0;
      was = r;
    }
    return pen;
  }

  /// [text] in lines at most [most] dots wide, [lines] of them: broken
  /// between words, the last one cut short with dots when it is too
  /// long.
  List<String> fit(String text, double most, {int lines = 1}) {
    if (width(text) <= most) return [text];
    String cut(String s) {
      if (width(s) <= most) return s;
      var end = s.length;
      while (end > 0 && width('${s.substring(0, end).trimRight()}..') > most) {
        end--;
      }
      return '${s.substring(0, end).trimRight()}..';
    }

    final out = <String>[];
    var line = '';
    final words = text.split(' ');
    for (final (i, w) in words.indexed) {
      if (out.length == lines - 1) {
        out.add(cut([if (line.isNotEmpty) line, ...words.skip(i)].join(' ')));
        return out;
      }
      final next = line.isEmpty ? w : '$line $w';
      if (line.isEmpty || width(next) <= most) {
        line = next;
      } else {
        out.add(line);
        line = w;
        if (out.length == lines - 1) {
          out.add(cut([line, ...words.skip(i + 1)].join(' ')));
          return out;
        }
      }
    }
    out.add(cut(line));
    return out;
  }
}
