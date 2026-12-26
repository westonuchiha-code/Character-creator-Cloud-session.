// The racing "game" half of the test drive: a car, its driver, its
// effects and its HUD read from a game pack's files, as EXPORTS.md says
// (nothing of the creators; game.dart is the loader).
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:engine3d/engine3d.dart';

import 'game.dart';

/// A car from its .glb (EXPORTS.md, Cars).
class Car {
  Car(this.glb) {
    root.add(glb.node);
    final nodes = glb.nodes;
    // (By place in the file, so a name used twice would show.)
    final names = <String>{};
    for (final n in nodes) {
      if (!names.add(n['name']! as String)) {
        throw StateError('two nodes are called ${n['name']}');
      }
    }
  }
  final Glb glb;
  final root = Node(name: 'car');
  double yaw = 0;

  static Future<Car> load(String file) async => Car(await Glb.load(file));

  Json get x => glb.extras;
  String get body => x['body']! as String;
  Node node(String n) =>
      glb.byName[n] ?? (throw StateError('$body has no node "$n"'));
  Json extrasOf(String n) => glb.nodeExtras[n]!;
  Json get game => asJson(x['gameData']);

  void place(Vector3 p, double degrees, {double pitch = 0, double roll = 0}) {
    root.position = p.clone();
    yaw = degrees;
    root.rotation =
        yawOf(degrees) *
        Quaternion.axisAngle(Vector3(1, 0, 0), pitch) *
        Quaternion.axisAngle(Vector3(0, 0, 1), roll);
  }

  Vector3 get ahead => turned(Vector3(0, 0, 1), yaw);

  /// A point of the car (file axes) in the world.
  Vector3 world(Vector3 p) => root.local.transform3(p.clone());
  Vector3 way(Vector3 d) =>
      root.local.transform3(d.clone()) - root.local.getTranslation();

  // ---- wheels
  Iterable<String> get wheels => asJson(asJson(x['tyres'])['wheels']).keys;
  final _built = <String, Quaternion>{};

  /// Turns the wheels: [roll] radians about their axles, the front ones
  /// [steer] radians to the left.
  void drive({double roll = 0, double steer = 0}) {
    for (final n in glb.nodes) {
      final name = n['name']! as String, e = asJson(n['extras']);
      final wheel = e['wheel'] == true;
      if (!wheel && e['tyreWheel'] == null && e['steer'] != true) continue;
      final steers =
          e['steer'] == true ||
          (e['tyreWheel'] as String? ?? '').startsWith('front');
      final at = node(name);
      final was = _built[name] ??= at.rotation.clone();
      at.rotation =
          Quaternion.axisAngle(Vector3(0, 1, 0), steers ? steer : 0) *
          (wheel ? Quaternion.axisAngle(Vector3(1, 0, 0), roll) : was);
    }
  }

  void tyre(String wheel, String state) {
    final w = asJson(asJson(asJson(x['tyres'])['wheels'])[wheel]);
    for (final e in asJson(w['nodes']).entries) {
      for (final n in e.value! as List) {
        node(n as String).visible = e.key == state;
      }
    }
  }

  // ---- parts that open
  List<String> get opens => [
    for (final n in glb.nodes)
      if (asJson(n['extras'])['opens'] == true) n['name']! as String,
  ];

  void open(String part, double amount) {
    final e = extrasOf(part), n = node(part);
    if (e['slide'] != null) {
      final from = _at[part] ??= n.position.clone();
      n.position = from + vec(e['slide']) * amount;
    }
    if (e['openAngle'] != null) {
      n.rotation = Quaternion.axisAngle(
        vec(e['axis']),
        num_(e['openAngle']) * amount,
      );
    }
    final bay = asJson(x['bay']);
    if (bay['shownWhenOpen'] == part) {
      node(bay['node']! as String).visible = amount > 0;
    }
    for (final o in opens) {
      if (extrasOf(o)['opensWith'] == part) open(o, amount);
    }
  }

  final _at = <String, Vector3>{};

  // ---- damage and lamps
  final stage = <String, String>{};
  Iterable<String> get damageParts => asJson(asJson(x['damage'])['parts']).keys;

  void damage(String part, String to) {
    final nodes = asJson(
      asJson(asJson(asJson(x['damage'])['parts'])[part])['nodes'],
    );
    stage[part] = to;
    for (final e in nodes.entries) {
      for (final n in e.value! as List) {
        node(n as String).visible = e.key == to;
      }
    }
    lamps(_lit);
  }

  Map<String, String> _lit = const {};

  /// Lights the lamps of each kind at a level (`dim`, `low`, `full`).
  void lamps(Map<String, String> on) {
    _lit = on;
    final levels = asJson(x['lampLevels']);
    for (final n in glb.nodes) {
      final e = asJson(n['extras']);
      if (e['lamp'] == null || e['litOf'] != null) continue;
      final name = n['name']! as String;
      final shown =
          e['damagePart'] == null ||
          e['damageStage'] == (stage[e['damagePart']] ?? 'good');
      final level = on[e['lamp']];
      node(name).visible = shown && level == null;
      final lit = node(e['litNode']! as String);
      lit.visible = shown && level != null;
      if (level != null) {
        final v = (num_(levels[level]) * 255).round();
        // (A node's mesh is on it, or on a child of its own.)
        final piece = lit.mesh != null ? lit : lit.children.first;
        final own = _litOwn[e['litNode']! as String] ??= piece.material!;
        piece.material = Surface(
          name: own.name,
          texture: own.texture,
          color: 0xFF000000 | v << 16 | v << 8 | v,
          lit: false,
          crisp: own.crisp,
          doubleSided: own.doubleSided,
        );
      }
    }
  }

  final _litOwn = <String, Surface>{};

  /// The spotlights of the lamps lit now (EXPORTS.md, Cars: Lamp beams):
  /// a headlamp at `full` with its high beam.
  List<SpotLight> beams() => [
    for (final l in (game['lights']! as List).map(asJson))
      if (_lit[l['kind']] case final level?)
        if (node(l['litNode']! as String).visible)
          if ((level == 'full' ? l['highBeam'] : null) ?? l['beam']
              case final Map b)
            SpotLight(
              position: world(vec(l['position'])),
              direction: way(vec(b['direction'])),
              color:
                  0xFF000000 |
                  int.parse((b['colour'] as String).substring(1), radix: 16),
              range: num_(b['range']),
              intensity: num_(b['strength']),
              inner: num_(b['inner']),
              outer: num_(b['cone']),
            ),
  ];

  // ---- people
  /// Sits [a] in [seat] (EXPORTS.md, Car seats). Null if it fits.
  String? seat(Actor a, String seat) {
    final s = asJson(
      (a.glb.extras['carSeats']! as List).firstWhere(
        (s) => (s as Map)['body'] == body && s['seat'] == seat,
      ),
    );
    root.add(a.root);
    a.place(vec(s['root']), 0);
    a.pose(s['clip']! as String, 0);
    if (s['hairMesh'] case final String h) {
      a.glb.byName['mesh_hair']!.visible = false;
      a.glb.byName[h]!.visible = true;
    }
    final e = extrasOf(s['node']! as String), move = vec(s['cushionMove']);
    for (final k in ['cushion', 'back']) {
      final id = e[k];
      if (id is! String) continue;
      final n = node(id);
      n.position = (_at[id] ??= n.position.clone()) + move;
      if (k == 'back') {
        n.rotation = Quaternion.axisAngle(
          vec(e['reclineAxis']),
          num_(s['backTurn']),
        );
      }
    }
    return s['fits'] == true ? null : '${s['why']}';
  }

  String get driverSeat =>
      (glb.nodes.firstWhere(
                (n) => asJson(n['extras'])['driver'] == true,
              )['extras']!
              as Map)['seat']
          as String;

  /// Every surface as it is now, to put back with [restore].
  List<(Node, Surface?, List<(int, int, Surface)>?)> colours() {
    final out = <(Node, Surface?, List<(int, int, Surface)>?)>[];
    void go(Node n) {
      out.add((n, n.material, n.parts));
      n.children.forEach(go);
    }

    go(root);
    return out;
  }

  void restore(List<(Node, Surface?, List<(int, int, Surface)>?)> was) {
    for (final (n, m, p) in was) {
      n
        ..material = m
        ..parts = p;
    }
  }

  Json get racing => asJson(asJson(x['racing'])['seats']);
}

/// What to multiply the colours of a thing added to [area] by (a car, a
/// person, an item: EXPORTS.md, Light on added things).
int nightTint(Json area) {
  final on = asJson(asJson(area['light'])['onThings']);
  return 0xFF000000 |
      int.parse((on['multiply']! as String).substring(1), radix: 16);
}

/// Multiplies [root]'s own colours by [tint]; what shines (lit lamps, a
/// glow) keeps its own.
void shade(Node root, int tint) {
  int mul(int c) {
    var out = c >>> 24;
    for (final s in [16, 8, 0]) {
      out = out << 8 | (c >> s & 255) * (tint >> s & 255) ~/ 255;
    }
    return out;
  }

  final dim = (tint >> 8 & 255) / 255;
  Surface of(Surface s) => shines(s)
      ? s
      : Surface(
          name: s.name,
          // (Glass filters what is behind it, which is dark already: only
          // its own film and glints dim.)
          color: s.clear == null ? mul(s.color) : s.color,
          texture: s.texture,
          lit: s.lit,
          doubleSided: s.doubleSided,
          fogged: s.fogged,
          clear: s.clear == null
              ? null
              : Clear(
                  tint: s.clear!.tint,
                  cover: s.clear!.cover * dim,
                  edge: s.clear!.edge * dim,
                  shine: s.clear!.shine * dim,
                  glow: s.clear!.glow,
                ),
          crisp: s.crisp,
        );
  void go(Node n) {
    if (n.material case final m?) n.material = of(m);
    if (n.parts case final p?) {
      n.parts = [for (final (a, b, s) in p) (a, b, of(s))];
    }
    n.children.forEach(go);
  }

  go(root);
}

/// A tyre mark laid from [from] along [way] on [room]'s ground
/// (EXPORTS.md, Skid marks): the set its `materials` gives [ground].
Future<Node?> skidMark(
  Glb room,
  String ground,
  String tread,
  String type,
  double width,
  Vector3 from,
  Vector3 way,
  int pieces,
) async {
  final skid = asJson(room.extras['skidMarks']);
  final set = asJson(skid['materials'])[ground];
  if (set == null) return null;
  final s = asJson(asJson(skid['sets'])[set]);
  final base = room.path.replaceAll(
    RegExp(r'(\.(dawn|day|dusk|night)(\.lightsoff)?)?\.glb$'),
    '',
  );
  final sheet = await imageFromBytes(
    File('$base${s['suffix']}').readAsBytesSync(),
  );
  final rects = asJson(asJson(asJson(s['rects'])[tread])[type]);
  final size = (s['size']! as List).cast<num>();
  final long = num_(skid['lengthPerTyreWidth']) * width;
  final half = num_(s['widthPerTyreWidth']) * width / 2;
  final right = way.cross(Vector3(0, 1, 0))..normalize();
  final pos = <double>[], uv = <double>[], idx = <int>[];
  for (var i = 0; i < pieces; i++) {
    final r =
        (rects[i == 0
                    ? 'start'
                    : i == pieces - 1
                    ? 'end'
                    : 'middle']!
                as List)
            .cast<num>();
    for (final (u, v) in [(0, 0), (1, 0), (1, 1), (0, 1)]) {
      final p =
          from +
          way * (long * (i + u)) +
          right * (half * (2 * v - 1)) +
          Vector3(0, 0.006, 0);
      pos.addAll([p.x, p.y, p.z]);
      uv.addAll([(r[0] + r[2] * u) / size[0], (r[1] + r[3] * v) / size[1]]);
    }
    idx.addAll([
      for (final k in [0, 2, 1, 0, 3, 2]) i * 4 + k,
    ]);
  }
  return Node(
    name: 'skid',
    layer: -1,
    depthBias: 0.05,
    mesh: Mesh(
      positions: Float32List.fromList(pos),
      normals: Float32List.fromList([
        for (var i = 0; i < pieces * 4; i++) ...[0, 1, 0],
      ]),
      uvs: Float32List.fromList(uv),
      indices: Uint32List.fromList(idx),
    ),
    material: Surface(
      texture: sheet,
      lit: false,
      crisp: true,
      doubleSided: true,
    ),
  );
}

/// A racing or fire rig laid on a seat of a car.
class Rig {
  Rig(this.json, this.books);
  final Json json;
  final Map<String, Flipbook> books;

  static final _books = <String, Flipbook>{};
  static Future<Rig> load(String dir, String name) async {
    final racing = File('$dir/effects/$name.racingrig.json');
    final f = racing.existsSync()
        ? racing
        : File('$dir/effects/$name.firerig.json');
    final j = asJson(jsonDecode(f.readAsStringSync()));
    final books = <String, Flipbook>{};
    for (final c in [...j['cards']! as List, ...?j['trails'] as List?]) {
      final n = (c as Map)['effect'] as String;
      books[n] = _books[n] ??= await Flipbook.load('$dir/effects/$n.png');
    }
    return Rig(j, books);
  }

  /// Its cards at [t] on [seat] (origin, x, y, z) of [car], for [cam].
  List<Node> cards(double t, Json seat, Car car, Camera cam) {
    final o = car.world(vec(seat['origin']));
    final x = car.way(vec(seat['x'])), y = car.way(vec(seat['y']));
    final z = car.way(vec(seat['z']));
    Vector3 dir(Vector3 v) => x * v.x + y * v.y + z * v.z;
    final out = <Node>[];
    for (final c0 in json['cards']! as List) {
      final c = asJson(c0), book = books[c['effect']]!;
      final at = o + dir(vec(c['at']));
      final since = t - num_(c['delay']);
      if (since < 0) continue;
      final fade = num_(c['fadeIn']) > 0
          ? math.min(1, since / num_(c['fadeIn']))
          : 1.0;
      var opacity = num_(c['opacity'], 1) * fade;
      final d = c['dir'] == null ? null : (dir(vec(c['dir']))..normalize());
      final to = Vector3(cam.position.x - at.x, 0, cam.position.z - at.z)
        ..normalize();
      if (c['facing'] == 'end') {
        final f = Vector3(d!.x, 0, d.z)..normalize();
        opacity *= math.pow(f.dot(to), 2);
      }
      if (opacity < 0.02) continue;
      final n = book.standing(
        since + num_(c['frame']) / book.fps,
        at,
        cam,
        facing: c['facing'] as String? ?? 'upright',
        dir: d,
        scale: num_(c['scale'], 1),
        tint: c['tint'] as String?,
        opacity: opacity,
        x: x,
        z: z,
      );
      if (n != null) out.add(n);
    }
    // (Far ones first.)
    double far(Node n) {
      final p = n.mesh!.positions;
      return -(Vector3(p[0], p[1], p[2]) - cam.position).length;
    }

    return out..sort((a, b) => far(a).compareTo(far(b)));
  }
}

extension Standing on Flipbook {
  /// One card of a rig, as its `facing` says.
  Node? standing(
    double t,
    Vector3 at,
    Camera cam, {
    required String facing,
    Vector3? dir,
    double scale = 1,
    String? tint,
    double opacity = 1,
    Vector3? x,
    Vector3? z,
  }) {
    var f = (t * fps).floor();
    if (info['loop'] == true) f %= frames;
    if (f < 0 || f >= frames) return null;
    final m = num_(info['billboardMetres']) * scale;
    final p = info['pivot']! as List;
    final up0 = Vector3(0, 1, 0);
    final to = (cam.position - at)..normalize();
    final flat = Vector3(to.x, 0, to.z)..normalize();
    // The frame's right and up in the world.
    Vector3 right, up;
    switch (facing) {
      case 'ground':
        (right, up) = (x!, z!);
      case 'axis' || 'side':
        final a = num_(info['aimDegrees']) * math.pi / 180;
        var side = facing == 'axis'
            ? (to.cross(dir!)..normalize())
            : (up0 - dir! * up0.dot(dir)
                ..normalize());
        // (Standing upright: the frame's top up, whichever way it aims.)
        if (facing == 'side' && math.cos(a) < 0) side = -side;
        // (dir is the frame's aim; side stands a quarter turn past it.)
        right = dir * math.cos(a) - side * math.sin(a);
        up = dir * math.sin(a) + side * math.cos(a);
      default:
        right = up0.cross(flat)..normalize();
        up = up0;
    }
    final px = num_(p[0]), py = num_(p[1]);
    final pos = <double>[], uv = <double>[];
    for (final (u, v) in [(0.0, 0.0), (1.0, 0.0), (1.0, 1.0), (0.0, 1.0)]) {
      final q = at + right * ((u - px) * m) + up * ((py - v) * m);
      pos.addAll([q.x, q.y, q.z]);
      uv.addAll([(f + u) / frames, v]);
    }
    final additive = info['blend'] == 'additive';
    var c = tint == null ? 0xFFFFFFFF : int.parse(tint.substring(1), radix: 16);
    if (additive) {
      int k(int s) => (((c >> s) & 255) * opacity).round() << s;
      c = 0xFF000000 | k(16) | k(8) | k(0);
    } else {
      c = (c & 0xFFFFFF) | ((c >>> 24) * opacity).round() << 24;
    }
    return Node(
      name: 'fx',
      depthBias: 0.02,
      mesh: Mesh(
        positions: Float32List.fromList(pos),
        normals: Float32List.fromList([
          for (var i = 0; i < 4; i++) ...[0, 1, 0],
        ]),
        uvs: Float32List.fromList(uv),
        indices: Uint32List.fromList([0, 2, 1, 0, 3, 2]),
      ),
      material: Surface(
        texture: sheet,
        color: c,
        lit: false,
        doubleSided: true,
        fogged: false,
        crisp: true,
        clear: additive
            ? const Clear(tint: 0, cover: 1, edge: 0, shine: 0, glow: true)
            : null,
      ),
    );
  }
}

/// A racing HUD style from its files (EXPORTS.md, Racing HUD).
class Hud {
  Hud._(this.dir, this.style, this.info, this.art);
  final String dir;
  final Json style;
  final Map<String, Json> info;
  final Map<String, ui.Image> art;

  static Future<Hud> load(String dir, String id) async {
    final j = asJson(
      jsonDecode(File('$dir/racing_hud.json').readAsStringSync()),
    );
    final style = asJson(
      (j['styles']! as List).firstWhere((s) => (s as Map)['id'] == id),
    );
    final info = <String, Json>{}, art = <String, ui.Image>{};
    for (final f in Directory(dir).listSync().whereType<File>()) {
      final n = f.uri.pathSegments.last;
      if (!n.startsWith('${id}_') || !n.endsWith('.ui.json')) continue;
      final name = n.substring(0, n.length - 8);
      info[name] = asJson(jsonDecode(f.readAsStringSync()));
      art[name] = await imageFromBytes(
        File('$dir/$name.png').readAsBytesSync(),
      );
    }
    return Hud._(dir, style, info, art);
  }

  void _frame(ui.Canvas c, String id, int f, double x, double y, [int? tint]) {
    final i = info[id]!;
    final w = num_(i['frameWidth']), h = num_(i['frameHeight']);
    final cols = (i['columns']! as num).toInt();
    c.drawImageRect(
      art[id]!,
      ui.Rect.fromLTWH((f % cols) * w, (f ~/ cols) * h, w, h),
      ui.Rect.fromLTWH(x, y, w, h),
      ui.Paint()
        ..filterQuality = ui.FilterQuality.low
        ..colorFilter = tint == null
            ? null
            : ui.ColorFilter.mode(ui.Color(tint), ui.BlendMode.modulate),
    );
  }

  void _text(ui.Canvas c, Json slot, String text) {
    final font = slot['font']! as String, i = info[font]!;
    final hud = asJson(i['hud']);
    final glyphs = (i['glyphs']! as List).cast<String>();
    final adv = (hud['advances']! as List).cast<num>();
    double step(String ch) => ch == ' '
        ? num_(hud['spaceAdvance'])
        : adv[glyphs.indexOf(ch)].toDouble();
    final width = text.split('').fold(0.0, (w, ch) => w + step(ch));
    final r = (slot['rect']! as List).cast<num>();
    var x = switch (slot['align']) {
      'right' => r[0] + r[2] - width,
      'center' => r[0] + (r[2] - width) / 2,
      _ => r[0].toDouble(),
    };
    final o = (hud['origin']! as List).cast<num>();
    final colour = int.parse(
      (slot['colour']! as String).substring(1),
      radix: 16,
    );
    for (final ch in text.split('')) {
      if (ch != ' ') {
        final g = glyphs.indexOf(ch);
        if (g < 0) throw StateError('$font has no "$ch"');
        _frame(c, font, g, x - o[0], r[1].toDouble() - o[1], colour);
      }
      x += step(ch);
    }
  }

  /// Draws the style's own layout: [values] a gauge kind's value, [words]
  /// a kind's slots' text, [map] draws in the map's area.
  void draw(
    ui.Canvas canvas,
    double w,
    double h, {
    Map<String, double> values = const {},
    Map<String, Map<String, String>> words = const {},
    void Function(ui.Canvas c, Json hud, Hud self)? map,
  }) {
    final k = h / num_(style['designHeight']);
    for (final l0 in style['layout']! as List) {
      final l = asJson(l0), id = l['id']! as String, i = info[id];
      if (l['show'] == false) continue;
      if (i == null) throw StateError('no $id in the HUD folder');
      final hud = asJson(i['hud']);
      final fw = num_(i['frameWidth']), fh = num_(i['frameHeight']);
      final s = k * num_(l['scale'], 1), a = l['anchor']! as String;
      final ax = a.toLowerCase().contains('left')
          ? 0.0
          : a.toLowerCase().contains('right')
          ? 1.0
          : 0.5;
      final ay = a.startsWith('top')
          ? 0.0
          : a.startsWith('bottom')
          ? 1.0
          : 0.5;
      final off = (l['offset']! as List).cast<num>();
      canvas.save();
      canvas.translate(
        ax * w + off[0] * k - ax * fw * s,
        ay * h + off[1] * k - ay * fh * s,
      );
      canvas.scale(s);
      final names = (i['frameNames'] as List?)?.cast<String>() ?? const [];
      final f = l['frame'] == null
          ? 0
          : math.max(0, names.indexOf(l['frame']! as String));
      _frame(canvas, id, f, 0, 0);
      final v = values[l['kind']];
      if (v != null && hud['form'] == 'dial') {
        final p = (hud['pivot']! as List).cast<num>();
        final n = info[hud['needle']! as String]!;
        canvas
          ..save()
          ..translate(p[0].toDouble(), p[1].toDouble())
          ..rotate(
            (num_(hud['zeroAngle']) + num_(hud['sweep']) * v) * math.pi / 180,
          );
        _frame(
          canvas,
          hud['needle']! as String,
          0,
          -num_(n['frameWidth']) / 2,
          -num_(n['frameHeight']) / 2,
        );
        canvas.restore();
      } else if (v != null && hud['form'] == 'bar') {
        final fill = asJson(hud['fill']);
        final r = (fill['rect']! as List).cast<num>();
        final grow = '${fill['grow']}';
        canvas
          ..save()
          ..clipRect(
            grow == 'up'
                ? ui.Rect.fromLTWH(
                    r[0].toDouble(),
                    r[1] + r[3] * (1 - v),
                    r[2].toDouble(),
                    r[3] * v,
                  )
                : ui.Rect.fromLTWH(
                    r[0].toDouble(),
                    r[1].toDouble(),
                    r[2] * v,
                    r[3].toDouble(),
                  ),
          );
        _frame(canvas, id, math.max(1, f + 1), 0, 0);
        canvas.restore();
      }
      if (hud['mapArea'] != null && map != null) {
        map(canvas, hud, this);
        _frame(canvas, id, names.indexOf('ring'), 0, 0);
      }
      final say =
          words[l['frame'] == null ? l['kind'] : '${l['kind']}.${l['frame']}'];
      for (final sl in (hud['slots'] as List?) ?? const []) {
        final slot = asJson(sl), t = say?[slot['name']];
        if (t != null) _text(canvas, slot, t);
      }
      canvas.restore();
    }
  }

  /// A marker piece with its middle on (x, y), turned by [degrees].
  void marker(ui.Canvas c, String id, double x, double y, [double deg = 0]) {
    final i = info[id]!;
    c
      ..save()
      ..translate(x, y)
      ..rotate(deg * math.pi / 180);
    _frame(c, id, 0, -num_(i['frameWidth']) / 2, -num_(i['frameHeight']) / 2);
    c.restore();
  }
}
