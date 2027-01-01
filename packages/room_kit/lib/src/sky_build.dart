part of 'build.dart';

// What is in the sky of an outdoor area (master list 10j9, skies): clouds
// round the horizon and a few higher, the sun, the moon and stars, on a
// dome round the area (`area_sky`), in the model and the file at every
// time of day with the same meshes: only their colours change (a game
// blends two times' files' colours as it does the rest), and where the
// sun and the moon stand (their nodes' turns). Clouds are flat low-poly
// cut-outs, pale on top and shaded under (material `sky`: unlit, no fog,
// its colours as they are); the sun, the moon and the stars are added
// over the sky (material `skyglow`: black adds nothing, so stars are in
// a day's file too, unseen). A game keeps the dome round its camera and
// draws it first; it hides what its weather does not want
// (`sky_clouds`, `sky_sun`, `sky_moon`, `sky_stars`).

/// The clouds' material: unlit, not fogged, its colours as they are.
const skyMaterial = 'sky';

/// The sun's, the moon's and the stars': their colours added to the sky.
const skyGlowMaterial = 'skyglow';

/// How engine3d draws [skyGlowMaterial]: its own colour added, nothing
/// filtered.
const skyGlowClear = Clear(tint: 0, cover: 1, edge: 0, shine: 0, glow: true);

/// The sky's parts are drawn under everything (layer -4) but stand at
/// their own distance: engine3d sets a ground layer back by 1% of its
/// distance a layer, which this takes away again.
const _skyDepth = {'depthBias': 0.04};

/// The sky dome's node.
const skyNode = 'area_sky';

/// How far out an area's sky stands from its middle (metres): past its
/// backdrop. (A game moves it with its camera: [RoomView.skyAt].)
double skyRadius(RoomDesign d) =>
    math.max(areaBackdropRadii(d).$2 + 40, areaSeaRadius(d) * 1.2);

/// How far out a view keeps the sky's dome, of how far it draws: the
/// stars, the sun and the moon stand a little past it (behind the
/// clouds), their glow's rim farthest (1.053 of the dome), all still
/// inside the view. As far out as that allows, so the sky stands
/// behind everything the view draws.
const skyDomeFar = 0.9;

/// The sun's and the moon's size (degrees across, half), and how far
/// their glow reaches.
const sunHalf = 2.4, sunGlowHalf = 9.0, moonHalf = 2.1, moonGlowHalf = 6.0;

/// How many stars.
const skyStars = 240;

/// The sky's things at one time: the clouds' colours (their tops, their
/// undersides), how bright the stars, and the sun and the moon: where
/// (degrees round from the back of the area clockwise from above, and
/// over the horizon) and their colour (black: not there).
class SkyLook {
  const SkyLook({
    required this.cloudTop,
    required this.cloudBase,
    required this.stars,
    required this.sunTurn,
    required this.sunHeight,
    required this.sun,
    required this.moonTurn,
    required this.moonHeight,
    required this.moon,
  });
  final int cloudTop, cloudBase;
  final double stars;
  final double sunTurn, sunHeight;
  final int sun;
  final double moonTurn, moonHeight;
  final int moon;

  /// The look at time [t].
  static SkyLook at(DayTime t) => switch (t) {
    DayTime.dawn => const SkyLook(
      cloudTop: 0xFFFFD2C0,
      cloudBase: 0xFF9484B8,
      stars: 0.1,
      sunTurn: 90,
      sunHeight: skyGlowHeight,
      sun: 0xFFFFD8A0,
      moonTurn: 262,
      moonHeight: 13,
      moon: 0xFF50505C,
    ),
    DayTime.day => const SkyLook(
      cloudTop: 0xFFFFFFFF,
      cloudBase: 0xFFC4D2E8,
      stars: 0,
      sunTurn: 149,
      sunHeight: 60,
      sun: 0xFFFFF8D8,
      moonTurn: 30,
      moonHeight: 34,
      moon: 0xFF000000,
    ),
    DayTime.dusk => const SkyLook(
      cloudTop: 0xFFFFAC78,
      cloudBase: 0xFF865898,
      stars: 0.16,
      sunTurn: 270,
      sunHeight: skyGlowHeight,
      sun: 0xFFFFB070,
      moonTurn: 98,
      moonHeight: 15,
      moon: 0xFF5C5850,
    ),
    DayTime.night => const SkyLook(
      cloudTop: 0xFF3C4674,
      cloudBase: 0xFF222848,
      stars: 1,
      sunTurn: 270,
      sunHeight: -25,
      sun: 0xFF000000,
      moonTurn: 30,
      moonHeight: 34,
      moon: 0xFFF4F0DC,
    ),
  };

  /// The look of [d]'s sky: its time's, or (set by hand) between day's
  /// and night's by how dark its sky is.
  static SkyLook of(RoomDesign d) {
    if (d.time case final t?) return at(t);
    final n = outdoorNight(d);
    final a = at(DayTime.day), b = at(DayTime.night);
    return SkyLook(
      cloudTop: _bdMix(a.cloudTop, b.cloudTop, n),
      cloudBase: _bdMix(a.cloudBase, b.cloudBase, n),
      stars: n * n,
      sunTurn: a.sunTurn,
      sunHeight: a.sunHeight,
      sun: _bdMix(a.sun, 0xFF000000, n),
      moonTurn: b.moonTurn,
      moonHeight: b.moonHeight,
      moon: _bdMix(0xFF000000, b.moon, n * n),
    );
  }

  Map<String, Object?> toJson() => {
    'cloudTop': colourHex(cloudTop),
    'cloudBase': colourHex(cloudBase),
    'stars': round4(stars),
    'sun': {'turn': sunTurn, 'height': sunHeight, 'colour': colourHex(sun)},
    'moon': {'turn': moonTurn, 'height': moonHeight, 'colour': colourHex(moon)},
  };
}

/// Toward [turn] degrees round (from the back of the area, -z, clockwise
/// from above) and [height] degrees over the horizon.
Vector3 skyDirection(double turn, double height) {
  final a = turn * math.pi / 180, e = height * math.pi / 180;
  return Vector3(
    math.sin(a) * math.cos(e),
    math.sin(e),
    -math.cos(a) * math.cos(e),
  );
}

/// The light a game puts on what it adds to [d] (cars, people, items:
/// their files are lit as by day, so as they are they glow at night):
/// worked out from the light the area is drawn and baked with
/// ([outdoorLight]) over the day's.
///
/// `multiply`: what to multiply their colours by; the same split in
/// `tint` (its brightest channel full) and `strength` (0..1). `from`
/// (`sun` or `moon`: whichever is the brighter in the sky then, [SkyLook]),
/// `turn` and `height` (where it stands, degrees), `direction` (the way
/// its light goes, as `light.sunDirection`) and `colour` (the light's
/// own), for a game that lights them itself.
Map<String, Object?> thingLightJson(RoomDesign d) {
  final (ambient, sun) = outdoorLight(d);
  // (A side turned half to the light: between one in the shade and one
  // full in it.)
  double part(int s) {
    double at(int a, int b) => (a >> s & 255) + (b >> s & 255) / 2;
    return (at(ambient, sun) / at(roomAmbient, roomSunColour)).clamp(0.0, 1.0);
  }

  final by = [part(16), part(8), part(0)];
  final strength = by.reduce(math.max);
  int colour(double k) {
    final c = [for (final v in by) (v * k * 255).round().clamp(0, 255)];
    return 0xFF000000 | c[0] << 16 | c[1] << 8 | c[2];
  }

  // (Indoors there is no sky: the room's own light and its way.)
  if (!d.hasSky) {
    return {
      'multiply': colourHex(colour(1)),
      'tint': colourHex(colour(1 / strength)),
      'strength': round4(strength),
      'direction': [
        round4(roomSunDirection.x),
        round4(roomSunDirection.y),
        round4(roomSunDirection.z),
      ],
      'colour': colourHex(sun),
    };
  }
  final sky = SkyLook.of(d);
  int bright(int c) => (c >> 16 & 255) * 3 + (c >> 8 & 255) * 6 + (c & 255);
  final moon = bright(sky.moon) > bright(sky.sun);
  final turn = moon ? sky.moonTurn : sky.sunTurn;
  final height = moon ? sky.moonHeight : sky.sunHeight;
  final way = -skyDirection(turn, height);
  return {
    'multiply': colourHex(colour(1)),
    'tint': colourHex(colour(1 / strength)),
    'strength': round4(strength),
    'from': moon ? 'moon' : 'sun',
    'turn': turn,
    'height': height,
    'direction': [round4(way.x), round4(way.y), round4(way.z)],
    'colour': colourHex(sun),
  };
}

/// The turn of a node whose own -z points to (0, 0): to [turn], [height].
Quaternion _skyTurn(double turn, double height) =>
    Quaternion.axisAngle(Vector3(0, 1, 0), -turn * math.pi / 180) *
    Quaternion.axisAngle(Vector3(1, 0, 0), height * math.pi / 180);

int _skyScale(int c, double k) {
  int ch(int s) => ((c >> s & 255) * k).round().clamp(0, 255);
  return 0xFF000000 | ch(16) << 16 | ch(8) << 8 | ch(0);
}

/// A sky mesh being put together (its colours its own).
class _SkyMesh {
  final pos = <double>[], nor = <double>[];
  final cols = <int>[], idx = <int>[];
  int get n => cols.length;

  int vert(Vector3 p, int c) {
    pos.addAll([p.x, p.y, p.z]);
    final inward = -p.normalized();
    nor.addAll([inward.x, inward.y, inward.z]);
    cols.add(c);
    return cols.length - 1;
  }

  void tri(int a, int b, int c) => idx.addAll([a, b, c]);

  Mesh build() => Mesh(
    positions: Float32List.fromList(pos),
    normals: Float32List.fromList(nor),
    uvs: Float32List(n * 2),
    indices: Uint32List.fromList(idx),
    colors: Uint32List.fromList(cols),
  );
}

/// [d]'s sky (`area_sky`): its clouds, sun, moon and stars.
RoomPart _skyPart(RoomDesign d) {
  final look = SkyLook.of(d);
  final r = skyRadius(d);
  final horizon = d.skyFade?.horizon ?? d.sky;
  // (The same sky over an area at every time: by its name only.)
  final seed = d.name.codeUnits.fold(7, (a, c) => (a * 31 + c) & 0xFFFFFF);

  // ---- The clouds: each a flat cut-out standing on the dome, its foot
  // level, its top a few heaps; pale on top, shaded under, the low far
  // ones part of the way to the horizon's colour.
  final clouds = _SkyMesh();
  final rnd = math.Random(seed);
  void cloud(double turn, double foot, double wide, double tall, double rr) {
    final heaps = 3 + rnd.nextInt(3);
    final at = [
      for (var i = 0; i < heaps; i++)
        (
          (i + 0.5 + (rnd.nextDouble() - 0.5) * 0.5) / heaps,
          (0.5 + 0.5 * rnd.nextDouble()) *
              (1 - 0.5 * ((i + 0.5) / heaps * 2 - 1).abs()),
          (0.75 + 0.5 * rnd.nextDouble()) / heaps,
        ),
    ];
    // (Its top over [u] along it, 0..1: the highest heap there.)
    double top(double u) {
      var h = 0.0;
      for (final (c, k, w) in at) {
        final x = (u - c) / w;
        if (x.abs() < 1) h = math.max(h, k * math.sqrt(1 - x * x));
      }
      // (Thin to nothing at its ends.)
      return h * math.min(1.0, math.min(u, 1 - u) * 7 + 0.12);
    }

    final haze = (0.5 - foot / 60).clamp(0.08, 0.45);
    final hi = _bdMix(look.cloudTop, horizon, haze);
    final lo = _bdMix(look.cloudBase, horizon, haze);
    final cols = math.max(8, (wide / 1.5).round());
    final first = clouds.n;
    for (var i = 0; i <= cols; i++) {
      final u = i / cols;
      final a = turn + (u - 0.5) * wide;
      // (Never quite nothing: no face without area.)
      final h = math.max(top(u), 0.05) * tall;
      // (Its underside a little bellied.)
      final f = foot - 0.35 * math.sin(u * math.pi);
      clouds
        ..vert(skyDirection(a, f) * rr, lo)
        ..vert(skyDirection(a, f + h * 0.42) * rr, _bdMix(lo, hi, 0.55))
        ..vert(skyDirection(a, f + h) * rr, hi);
    }
    for (var i = 0; i < cols; i++) {
      final a = first + i * 3, b = a + 3;
      clouds
        ..tri(a, b, a + 1)
        ..tri(b, b + 1, a + 1)
        ..tri(a + 1, b + 1, a + 2)
        ..tri(b + 1, b + 2, a + 2);
    }
  }

  // (A far row low round the horizon, a nearer bigger row over it, a
  // few high ones; gaps of clear sky between.)
  var turn = rnd.nextDouble() * 40;
  while (turn < 350) {
    final wide = 12 + rnd.nextDouble() * 16;
    cloud(
      turn + wide / 2,
      5.5 + rnd.nextDouble() * 4,
      wide,
      2.2 + rnd.nextDouble() * 2,
      r,
    );
    turn += wide + 8 + rnd.nextDouble() * 34;
  }
  turn = 20 + rnd.nextDouble() * 50;
  while (turn < 340) {
    final wide = 20 + rnd.nextDouble() * 20;
    cloud(
      turn + wide / 2,
      14 + rnd.nextDouble() * 9,
      wide,
      4.5 + rnd.nextDouble() * 4,
      r * 0.95,
    );
    turn += wide + 30 + rnd.nextDouble() * 60;
  }
  for (var i = 0; i < 4; i++) {
    // (A quarter of the way round each, so none lies over another.)
    cloud(
      i * 90 + rnd.nextDouble() * 40,
      32 + rnd.nextDouble() * 22,
      26 + rnd.nextDouble() * 18,
      5 + rnd.nextDouble() * 4,
      r * 0.9,
    );
  }

  // ---- The stars: small diamonds, a few of them four-pointed and
  // bigger, most of them faint; none low in the haze.
  final stars = _SkyMesh();
  final srnd = math.Random(seed ^ 0x51A7);
  const tints = [0xFFFFFFFF, 0xFFD8E4FF, 0xFFFFF0D0, 0xFFC8D8FF, 0xFFFFE0E0];
  for (var i = 0; i < skyStars; i++) {
    // (Evenly over the dome's area, from 5 degrees up.)
    final y = 0.087 + srnd.nextDouble() * 0.9;
    final height = math.asin(y) * 180 / math.pi;
    final turn = srnd.nextDouble() * 360;
    final big = i % 16 == 0;
    final bright = big ? 1.0 : 0.3 + 0.7 * math.pow(srnd.nextDouble(), 2.2);
    final c = _skyScale(
      tints[srnd.nextInt(tints.length)],
      bright * look.stars * (height < 12 ? height / 12 : 1),
    );
    final half =
        (big ? 0.42 : 0.13 + 0.12 * srnd.nextDouble()) * math.pi / 180 * r;
    final mid = skyDirection(turn, height) * (r * 1.05);
    final side = Vector3(0, 1, 0).cross(mid).normalized();
    final up = mid.cross(side).normalized();
    final v = big ? stars.vert(mid, c) : -1;
    final black = big ? 0xFF000000 : c;
    final k = big ? 0.28 : 1.0;
    final a = stars.vert(mid + up * half, black);
    final b = stars.vert(mid + side * half, black);
    final cc = stars.vert(mid - up * half, black);
    final e = stars.vert(mid - side * half, black);
    if (big) {
      // (Four points: thin between them.)
      final d0 = stars.vert(mid + (up + side) * (half * k / 2), c);
      final d1 = stars.vert(mid + (side - up) * (half * k / 2), c);
      final d2 = stars.vert(mid - (up + side) * (half * k / 2), c);
      final d3 = stars.vert(mid + (up - side) * (half * k / 2), c);
      stars
        ..tri(v, d3, a)
        ..tri(v, a, d0)
        ..tri(v, d0, b)
        ..tri(v, b, d1)
        ..tri(v, d1, cc)
        ..tri(v, cc, d2)
        ..tri(v, d2, e)
        ..tri(v, e, d3);
    } else {
      stars
        ..tri(a, b, cc)
        ..tri(a, cc, e);
    }
  }

  // ---- The sun and the moon, each made toward its own -z and turned
  // to its place: a disc (the moon: a crescent, the rest of its disc
  // faint) and a soft glow round it fading to nothing.
  RoomPart orb(
    String name,
    int colour,
    double half,
    double glowHalf,
    double turn,
    double height, {
    bool crescent = false,
  }) {
    final m = _SkyMesh();
    final rr = r * 1.04;
    const sides = 16;
    Vector3 at(double a, double deg) {
      final k = math.tan(deg * math.pi / 180) * rr;
      return Vector3(math.cos(a) * k, math.sin(a) * k, -rr);
    }

    // (Every piece in one flat face and none over another: each adds
    // its colour once.)
    final glow = _skyScale(colour, crescent ? 0.2 : 0.34);
    if (!crescent) {
      final mid = m.vert(Vector3(0, 0, -rr), colour);
      for (var i = 0; i < sides; i++) {
        m.vert(at(i * 2 * math.pi / sides, half), colour);
      }
      for (var i = 0; i < sides; i++) {
        m.tri(mid, mid + 1 + i, mid + 1 + (i + 1) % sides);
      }
    } else {
      // (The moon's lit edge: between its rim and a second arc drawn in
      // toward its dark side; the dark of it, faintly, from that arc to
      // the rim behind.)
      final faint = _skyScale(colour, 0.1);
      const tilt = -0.5, bite = 0.62;
      const arc = sides ~/ 2;
      final k = math.tan(half * math.pi / 180) * rr;
      Vector3 turned(double x, double y) => Vector3(
        (x * math.cos(tilt) - y * math.sin(tilt)) * k,
        (x * math.sin(tilt) + y * math.cos(tilt)) * k,
        -rr,
      );
      final first = m.n;
      for (var i = 0; i <= arc; i++) {
        final t = -math.pi / 2 + i * math.pi / arc;
        final x = math.cos(t), y = math.sin(t);
        m
          ..vert(turned(x, y), colour)
          ..vert(turned(x * (1 - 2 * bite), y), colour)
          ..vert(turned(x * (1 - 2 * bite), y), faint)
          ..vert(turned(-x, y), faint);
      }
      for (var i = 0; i < arc; i++) {
        final a = first + i * 4;
        // (Its two arcs meet at its points: one triangle there, not
        // two.)
        if (i > 0) {
          m
            ..tri(a, a + 4, a + 1)
            ..tri(a + 2, a + 6, a + 3);
        }
        if (i < arc - 1) {
          m
            ..tri(a + 1, a + 4, a + 5)
            ..tri(a + 3, a + 6, a + 7);
        }
      }
    }
    // (The glow: from its disc's edge out. The moon's rim: the same
    // corners as its two arcs', turned as they are.)
    final ring = m.n;
    for (var i = 0; i < sides; i++) {
      final a = -math.pi / 2 + i * 2 * math.pi / sides + (crescent ? -0.5 : 0);
      m
        ..vert(at(a, half), glow)
        ..vert(at(a, glowHalf), 0xFF000000);
    }
    for (var i = 0; i < sides; i++) {
      final a = ring + i * 2, b = ring + (i + 1) % sides * 2;
      m
        ..tri(a, a + 1, b)
        ..tri(b, a + 1, b + 1);
    }
    return RoomPart(
      name,
      mesh: m.build(),
      material: skyGlowMaterial,
      rotation: _skyTurn(turn, height),
      layer: -4,
      extras: {
        'sky': name.substring(4),
        ..._skyDepth,
        'turn': turn,
        'height': height,
        'colour': colourHex(colour),
        'half': half,
      },
    );
  }

  return RoomPart(
    skyNode,
    layer: -4,
    extras: {
      'area': 'sky',
      'radius': round4(r),
      // (A game keeps it round its camera, and draws it first.)
      'follow': 'camera',
    },
    children: [
      RoomPart(
        'sky_stars',
        mesh: stars.build(),
        material: skyGlowMaterial,
        layer: -4,
        extras: {'sky': 'stars', 'strength': round4(look.stars), ..._skyDepth},
      ),
      orb(
        'sky_sun',
        look.sun,
        sunHalf,
        sunGlowHalf,
        look.sunTurn,
        look.sunHeight,
      ),
      orb(
        'sky_moon',
        look.moon,
        moonHalf,
        moonGlowHalf,
        look.moonTurn,
        look.moonHeight,
        crescent: true,
      ),
      RoomPart(
        'sky_clouds',
        mesh: clouds.build(),
        material: skyMaterial,
        layer: -4,
        extras: {
          'sky': 'clouds',
          ..._skyDepth,
          'top': colourHex(look.cloudTop),
          'base': colourHex(look.cloudBase),
        },
      ),
    ],
  );
}
