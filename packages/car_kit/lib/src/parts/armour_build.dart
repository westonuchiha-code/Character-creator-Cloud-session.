/// Builds the armour (armour.dart) on a car as it stands: every piece is
/// measured from the body's own panels and panes and from what is fitted
/// on them, so it lies just off each of the nine bodies whatever kit
/// they wear.
library;

import 'dart:math' as math;
import 'dart:typed_data';

import 'package:engine3d/engine3d.dart' show Mesh, Vector3;
import 'package:room_kit/room_kit.dart' show RoomTexture, roomTextures;

import '../bodies/shell_lines.dart';
import '../damage/damage_shape.dart' show damageHash, damageNoise;
import '../geometry.dart';
import '../lights.dart';
import '../model.dart';
import '../paint/finish.dart' show Coat;
import '../paint/page.dart' show Atlas, Page, pageTexels;
import '../paint/tiles.dart';
import 'armour.dart';
import 'extras_build.dart' show ShellProbe;
import 'wheels.dart' show coverRim, coverTile;

part 'armour_remade.dart';
part 'armour_shields.dart';
part 'armour_whole.dart';

/// The armour's own picture (the .glb's image `room:car_armour_...`), in
/// its finish: 128 x 128, its tiles below.
const _page = 128.0;
const _plateTile = Tex(0, 0, 64, 64), _otherTile = Tex(64, 0, 64, 64);
const _patchTile = Tex(0, 64, 64, 32), _rodTile = Tex(64, 64, 64, 16);
const _studTile = Tex(64, 80, 16, 16), _darkTile = Tex(80, 80, 16, 16);
const _trimTile = Tex(0, 96, 64, 16), _bossTile = Tex(96, 80, 16, 16);
const _trim = Fitted(_trimTile, density: 90);
const _boss = Fitted(_bossTile, density: 120);
const _plate = Fitted(_plateTile), _other = Fitted(_otherTile);
const _patch = Fitted(_patchTile);
const _rod = Fitted(_rodTile, density: 90), _dark = Fitted(_darkTile);
const _stud = Fitted(_studTile, density: 200);

/// Two old shields' faded paint, and the welds between them.
const _paintATile = Tex(64, 96, 32, 32), _paintBTile = Tex(96, 96, 32, 32);
const _weldTile = Tex(0, 112, 64, 16);

/// A few rings of chainmail, one patch of it.
const _mail = Fitted(Tex(112, 80, 16, 16), density: 170);
const _paintA = Fitted(_paintATile, density: 50);
const _paintB = Fitted(_paintBTile, density: 50);
const _weld = Fitted(_weldTile, density: 120);

/// The texture of [m] on a car painted [coat] (made once, kept).
String _textureOf(ArmourMetal m, Coat coat) {
  String hex(int c) => (c & 0xFFFFFF).toRadixString(16).padLeft(6, '0');
  final f = m.finish;
  final id = [
    'car_armour_${f.name}',
    if (f == ArmourFinish.paint) hex(coat.base),
    if (m.colour case final c?) 'dyed_${hex(c)}',
    if (m.trim case final t?) ...[
      t.name,
      if (t == ArmourFinish.paint) hex(coat.base),
    ],
  ].join('_');
  final base = coat.base;
  roomTextures.putIfAbsent(
    id,
    () => RoomTexture.made(id, 128, 128, () => _paintPage(m, base)),
  );
  return id;
}

/// Each finish's colours: the metal or its paint, a second plate's, a
/// third's, the bare or rusted metal where it is worn, how much of it is.
(int, int, int, int, double) _coloursOf(
  ArmourFinish f,
  int paint,
) => switch (f) {
  ArmourFinish.steel => (0xFF8E939A, 0xFF7A7F88, 0xFFA3A39E, 0xFFC9CCD0, 0.6),
  ArmourFinish.rust => (0xFF8A5636, 0xFF6E4230, 0xFF9C6A3C, 0xFF4A2C22, 0.3),
  ArmourFinish.black => (0xFF34363C, 0xFF2B2C31, 0xFF44454A, 0xFF9A9DA2, 0.62),
  ArmourFinish.olive => (0xFF66683C, 0xFF565A36, 0xFF777448, 0xFF9A968A, 0.62),
  ArmourFinish.paint => (
    paint,
    shade(paint, 0.86),
    mix(paint, 0xFFFFFFFF, 0.14),
    0xFFB4B6B8,
    0.68,
  ),
  ArmourFinish.iron => (0xFF55524F, 0xFF45423F, 0xFF67625C, 0xFF7C5A42, 0.6),
  ArmourFinish.bronze => (0xFFB07A3C, 0xFF90602E, 0xFFC8924C, 0xFF5E9A80, 0.66),
  ArmourFinish.lacquer => (
    0xFFA0222A,
    0xFF7C1A24,
    0xFFC23A34,
    0xFF2A1A1E,
    0.78,
  ),
  ArmourFinish.silver => (0xFFC6CCD6, 0xFFAAB2C0, 0xFFDCE0E6, 0xFFF6F8FF, 0.62),
  ArmourFinish.gold => (0xFFE0AC34, 0xFFC48A22, 0xFFF0C850, 0xFFFFECA0, 0.62),
  ArmourFinish.crystal => (
    0xFF58B8D8,
    0xFF5A7CD0,
    0xFF8CE4E4,
    0xFFE8FFFF,
    0.58,
  ),
};

/// What a material's rims and rivets are of when none is picked.
ArmourFinish? _matching(ArmourFinish f) => switch (f) {
  ArmourFinish.black || ArmourFinish.lacquer => ArmourFinish.gold,
  ArmourFinish.bronze => ArmourFinish.iron,
  ArmourFinish.silver => ArmourFinish.gold,
  ArmourFinish.gold => ArmourFinish.silver,
  ArmourFinish.crystal => ArmourFinish.silver,
  _ => null,
};

/// The wheel covers' metals on the car's own page.
void paintWheelArmour(Page page, ArmourMetal m, Coat coat) {
  final from = _paintPage(m, coat.base);
  for (final (to, t) in [(coverTile, _plateTile), (coverRim, _trimTile)]) {
    page.fill(
      to,
      (x, y, u, v) =>
          from[(t.y.toInt() + (y * 2) % t.h.toInt()) * 128 +
              t.x.toInt() +
              x % t.w.toInt()],
    );
  }
}

Uint32List _paintPage(ArmourMetal m, int paint) {
  final f = m.finish;
  final px = Uint32List(128 * 128);
  // (Dyed: as paint of that colour, worn to the material's own metal.)
  final (one, two, three, worn, from) = switch (m.colour) {
    null => _coloursOf(f, paint),
    final c => (
      c,
      shade(c, 0.78),
      mix(c, 0xFFFFFFFF, 0.2),
      f == ArmourFinish.paint ? 0xFFB4B6B8 : _coloursOf(f, paint).$1,
      0.6,
    ),
  };
  final trim = m.trim ?? _matching(f);
  final (rim, _, _, rimWorn, _) = trim == null
      ? (mix(one, worn, 0.45), one, one, mix(worn, 0xFFFFFFFF, 0.2), 0.0)
      : _coloursOf(trim, paint);
  final metal = grain('gunmetal'), bright = grain('chrome');
  final rusty = f == ArmourFinish.rust;
  void fill(Tex t, int Function(int x, int y) c) {
    for (var y = 0; y < t.h; y++) {
      for (var x = 0; x < t.w; x++) {
        px[(t.y.toInt() + y) * 128 + t.x.toInt() + x] = to15(c(x, y));
      }
    }
  }

  void sheet(Tex t, int colour, int seed) => fill(t, (x, y) {
    var c = metal.tint(colour, x + seed * 7, y + seed * 3, 0.1);
    // Where it is worn: small chips and scuffs, scratches along the
    // plate, a few thin runs of dirt down it.
    final n = damageNoise(x * 0.3, y * 0.3, seed * 1.7, 4100 + seed);
    final g = damageNoise(x * 0.9, y * 0.9, seed * 2.3, 4200 + seed);
    if (n + 0.4 * g > from) {
      c = mix(c, bright.tint(worn, x, y, 0.2), rusty ? 0.5 : 0.42);
    }
    final s = damageNoise(x * 0.05, y * 0.9, seed * 3.1, 4300);
    if (s > 0.7) c = mix(c, worn, 0.16);
    final run = damageNoise(x * 1.7, y * 0.07, seed * 0.9, 4400 + seed);
    if (run > 0.66) c = mix(c, rusty ? 0xFFB87440 : 0xFF6A4630, 0.14);
    return c;
  });
  sheet(_plateTile, one, 1);
  sheet(_otherTile, two, 2);
  sheet(_patchTile, three, 3);
  fill(_rodTile, (x, y) {
    final c = metal.tint(mix(one, worn, 0.16), x, y, 0.24);
    return damageNoise(x * 0.3, y * 0.4, 0.5, 4500) > from
        ? mix(c, worn, 0.5)
        : c;
  });
  fill(_studTile, (x, y) => metal.tint(mix(one, worn, 0.75), x, y, 0.1));
  fill(_darkTile, (x, y) => metal.tint(0xFF1C1B1D, x, y, 0.2));
  // (Dyed: a lighter and a darker of the colour.)
  final (red, cream) = switch (m.colour) {
    null => (mix(0xFF2F6F78, one, 0.18), mix(0xFFC4973E, one, 0.18)),
    final c => (mix(c, 0xFFFFFFFF, 0.42), shade(c, 0.55)),
  };
  sheet(_paintATile, red, 4);
  sheet(_paintBTile, cream, 5);
  fill(_weldTile, (x, y) {
    final c = bright.tint(mix(0xFF55504E, one, 0.1), x, y, 0.3);
    final n = damageNoise(x * 0.4, y * 0.4, 1.5, 4650);
    return n > 0.5 ? mix(c, 0xFF241C1C, 0.6) : c;
  });
  // Rims: lit along their upper side, dark along the lower.
  fill(_trimTile, (x, y) {
    final c = metal.tint(rim, x, y, 0.16);
    if (damageNoise(x * 0.35, y * 0.5, 2.5, 4600) > 0.62) {
      return mix(c, rimWorn, 0.5);
    }
    return y < 3 ? mix(c, rimWorn, 0.35) : (y > 12 ? shade(c, 0.74) : c);
  });
  // Chainmail: rings in rows, each row half a ring along, dark between.
  fill(_mail.tex, (x, y) {
    final row = y ~/ 4;
    final dx = (x + (row.isOdd ? 4 : 0)) % 8 - 3.5, dy = y % 4 - 1.5;
    final d = math.sqrt(dx * dx + dy * dy * 3.2);
    if (d < 1.9 || d > 4.1) return metal.tint(shade(two, 0.62), x, y, 0.16);
    return metal.tint(dy < 0 ? three : two, x, y, 0.12);
  });
  fill(_bossTile, (x, y) => bright.tint(mix(rim, rimWorn, 0.3), x, y, 0.16));
  return px;
}

/// The armour [a] on the car made of [shell] (its panels and panes) and
/// [kit] (what is fitted on them); [parts]: the damage parts it has (no
/// guard where there is no window), [ride]: how far the body is raised.
/// Its pieces, the number plates moved onto the ram or the girders, and
/// the panels a whole door, bonnet or bumper replaces ([_Armour.replaced]).
(List<CarPiece>, List<CarPiece>, Map<CarPiece, CarPiece?>) buildArmour(
  ArmourSpec a, {
  required String body,
  required List<CarPiece> shell,
  required List<CarPiece> kit,
  required Set<String> parts,
  required Coat coat,
  double ride = 0,
}) {
  final lines = ShellLines.of(body);
  if (!a.plated || lines == null) return (const [], const [], const {});
  return _Armour(a, lines, shell, kit, parts, ride, coat).build();
}

/// How far the armour's own faces stand off what is under them.
const _off = 0.004, _thick = 0.012;

typedef _P2 = (double, double);

class _Armour {
  _Armour(
    this.a,
    this.lines,
    this.shell,
    this.kit,
    this.parts,
    this.ride,
    Coat c,
  ) : _rooms = {
        for (final MapEntry(:key, :value) in a.metals.entries)
          key: 'tex:${_textureOf(value, c)}',
      };
  final ArmourSpec a;
  final ShellLines lines;
  final List<CarPiece> shell, kit;
  final Set<String> parts;
  final double ride;
  final Map<String, String> _rooms;

  /// The group (a slot of [armourMetalSlots]) of the pieces being built.
  String _of = armourMetalSlots.keys.first;

  /// What of the shell and the kit the whole doors, bonnet and bumpers
  /// take the place of: each piece without it (null: nothing is left).
  final replaced = <CarPiece, CarPiece?>{};
  final out = <CarPiece>[];

  late final all = [
    for (final p in [...shell, ...kit])
      if (p.mesh.vertexCount > 0 &&
          !(p.wheel || p.cabin || p.engine || p.bay || p.ground || p.picture))
        p,
  ];

  /// What a plate may have to go over or round: the parts fitted, and
  /// the lamps, badges and trim of the shell itself (not its panels: they
  /// lie beside the one plated).
  late final _fittings = [
    for (final p in all)
      if (kit.contains(p) ||
          p.lamp != null ||
          const [
            'light.',
            'lens.',
            'lid.',
            'cover.',
            'mirror.',
            'plate.',
            'grille',
            'sticker.',
          ].any(p.name.startsWith))
        p,
  ];

  /// Where the piece being built has its rivets (never two in one place),
  /// and from which triangle on its faces sort by an offset of their own.
  final _heads = <Vector3>[];
  final _sorts = <(int, Vector3)>[];

  /// [mesh] with its faces' own sort offsets where [_sorts] gives them.
  Mesh _sorted(Mesh mesh) {
    if (mesh.sortOffsets case final o?) {
      for (final (i, (from, by)) in _sorts.indexed) {
        final to = i + 1 < _sorts.length ? _sorts[i + 1].$1 : o.length ~/ 3;
        for (var t = from; t < to; t++) {
          o.setAll(t * 3, [by.x, by.y, by.z]);
        }
      }
    }
    _sorts.clear();
    return mesh;
  }

  void add(String name, Mesh mesh, String? mover) {
    _heads.clear();
    _sorted(mesh);
    if (mesh.vertexCount == 0) return;
    out.add(CarPiece(name, mesh, mover: mover, extra: true, room: _rooms[_of]));
  }

  (List<CarPiece>, List<CarPiece>, Map<CarPiece, CarPiece?>) build() {
    final plates = <CarPiece>[];
    if (a.doors != DoorArmour.none) {
      _of = 'armourDoorsMetal';
      for (final p in shell) {
        final door = p.mover;
        if (door == null || p.name != door || !door.startsWith('door.')) {
          continue;
        }
        switch (a.doors) {
          case DoorArmour.riveted:
            _wholeDoor(p);
          case DoorArmour.shields:
            _shieldDoor(p);
          case DoorArmour.none ||
              DoorArmour.bolted ||
              DoorArmour.scrap ||
              DoorArmour.spiked:
            _door(p);
          default:
            _remadeDoor(p);
        }
      }
    }
    _of = 'armourBonnetMetal';
    if (a.bonnet == BonnetArmour.riveted) {
      _wholeBonnet();
    } else if (a.bonnet == BonnetArmour.shields) {
      _shieldBonnet();
    } else if (a.bonnet.whole) {
      _remadeBonnet();
    } else if (a.bonnet != BonnetArmour.none) {
      _bonnet();
    }
    _of = 'armourWindowsMetal';
    if (a.screen != WindowArmour.none && parts.contains('windscreen')) {
      _guard('armour.windscreen', a.screen, ['glass.windscreen'], null);
    }
    if (a.rear != WindowArmour.none && parts.contains('window.rear')) {
      for (final n in const ['glass.hatch', 'glass.back']) {
        final g = shell.where((p) => p.name == n).firstOrNull;
        if (g != null) _guard('armour.rear', a.rear, [n], g.mover);
      }
    }
    if (a.sides != WindowArmour.none) {
      for (final p in shell) {
        final n = p.name;
        if (!n.startsWith('glass.door.') || n.endsWith('.roof')) continue;
        final door = n.substring('glass.'.length);
        _guard('armour.window.$door', a.sides, [n], door);
      }
      for (final s in const ['right', 'left']) {
        if (!parts.contains('window.quarter.$s')) continue;
        _guard('armour.side.$s', a.sides, [
          for (final p in shell)
            if (p.name == 'glass.quarter.$s' ||
                p.name.startsWith('glass.quarter.$s.'))
              p.name,
        ], null);
      }
    }
    if (a.bumpers != BumperArmour.none) {
      _of = 'armourBumpersMetal';
      for (final way in [1.0, -1.0]) {
        if (_wholeBumper(way) case final p?) plates.add(p);
      }
    }
    if (a.ram != RamArmour.none) {
      _of = 'armourRamMetal';
      if (_ram() case final p?) {
        plates
          ..removeWhere((q) => q.name == p.name)
          ..add(p);
      }
    }
    return (out, plates, replaced);
  }

  // ---- Small pieces.

  /// A rivet's head at [c], standing out along [n]: a low pyramid.
  void rivet(
    Facets f,
    Vector3 c,
    Vector3 n, [
    double r = 0.014,
    Fitted cover = _stud,
  ]) {
    if (_heads.any((h) => (h - c).length < r * 2.2)) return;
    _heads.add(c);
    final s = (n.y.abs() > 0.8 ? Vector3(1, 0, 0) : Vector3(0, 1, 0))
        .cross(n)
        .normalized();
    final t = n.cross(s).normalized();
    final tip = c + n * (r * 0.8);
    final q = [c + s * r, c + t * r, c - s * r, c - t * r];
    for (var i = 0; i < 4; i++) {
      final m = (q[i] + q[(i + 1) % 4]) / 2.0 - c;
      f.face([q[i], q[(i + 1) % 4], tip], cover, toward: m + n * r);
    }
  }

  /// A spike from [c] out along [n], [l] long.
  void spike(Facets f, Vector3 c, Vector3 n, double l, double r) {
    final s = (n.y.abs() > 0.8 ? Vector3(1, 0, 0) : Vector3(0, 1, 0))
        .cross(n)
        .normalized();
    final t = n.cross(s).normalized();
    final tip = c + n * l;
    final q = [
      for (var i = 0; i < 5; i++)
        c +
            s * (r * math.cos(i * 2 * math.pi / 5)) +
            t * (r * math.sin(i * 2 * math.pi / 5)),
    ];
    for (var i = 0; i < 5; i++) {
      final m = (q[i] + q[(i + 1) % 5]) / 2.0 - c;
      f.face([q[i], q[(i + 1) % 5], tip], _stud, toward: m);
    }
  }

  /// A round tube (six sides) along [path].
  void tube(Facets f, List<Vector3> path, double r) {
    final rings = <List<Vector3>>[];
    for (var i = 0; i < path.length; i++) {
      final d =
          (path[math.min(i + 1, path.length - 1)] - path[math.max(0, i - 1)])
              .normalized();
      var s = d.cross(Vector3(0, 1, 0));
      if (s.length < 0.2) s = d.cross(Vector3(1, 0, 0));
      s.normalize();
      final t = s.cross(d).normalized();
      // (Mitred at a bend: as thick through it as along it.)
      var k = 1.0;
      if (i > 0 && i + 1 < path.length) {
        final c = d.dot((path[i + 1] - path[i]).normalized());
        k = math.min(1.35, 1 / math.max(0.5, c));
      }
      rings.add([
        for (var j = 0; j < 6; j++)
          path[i] +
              s * (r * k * math.cos((j + 0.5) * math.pi / 3)) +
              t * (r * k * math.sin((j + 0.5) * math.pi / 3)),
      ]);
    }
    f.loft(rings, _rod);
  }

  // ---- Plates laid on a panel.

  /// The door's panel seen from its side [k], up to its top (under the
  /// windows' foot and the mirror's), and its handle's height (painted on
  /// the skin under the belt, at the back of a hinged door).
  (_Panel, double, double) _doorPanel(CarPiece door, double k) {
    final b = door.mesh.bounds;
    final x0 = b[0] + door.position.x, x1 = b[3] + door.position.x;
    var top = double.infinity;
    for (var i = 1; i < 10; i++) {
      top = math.min(top, lines.beltY(x0 + (x1 - x0) * i / 10));
    }
    top -= 0.03;
    final panel = _Panel(
      [door],
      _fittings,
      axis: 2,
      sign: k,
      u0: x0,
      u1: x1,
      v0: b[1] + door.position.y,
      v1: top,
      tall: 0.05,
      only: door.mover,
    );
    return (panel, top, lines.beltY(x0) - 0.105);
  }

  void _door(CarPiece door) {
    final b = door.mesh.bounds;
    final k = b[2] + b[5] + 2 * door.position.z >= 0 ? 1.0 : -1.0;
    final (panel, top, handleY) = _doorPanel(door, k);
    final f = Facets(page: _page)..sortBy = Vector3(0, 0, k * 0.03);
    final mid = math.min(top - 0.1, handleY - 0.02);
    final low = panel.v0 + 0.04;
    if (a.doors == DoorArmour.scrap) {
      _scrap(f, panel, low, mid, top, door.name);
    } else {
      final main = panel.sheet(low, mid, inset: 0.05);
      main.build(f, _plate);
      _rivets(f, main);
      // The strip over it, before the handle.
      final hx = panel.u0 + 0.19;
      if (top - (mid + 0.014) > 0.05 && panel.u1 - 0.05 - hx > 0.15) {
        final strip = panel.sheet(mid + 0.014, top, inset: 0.05, from: hx);
        strip.build(f, _other);
        _rivets(f, strip);
      }
      if (a.doors == DoorArmour.spiked) {
        const n = 6;
        final v = low + 0.07;
        for (var i = 0; i < n; i++) {
          final (u0, u1) = main.spanAt(v);
          final u = u0 + (u1 - u0) * (i + 0.5) / n;
          if (main.topAt(u, v) case final h?) {
            spike(
              f,
              panel.at(u, v, h),
              Vector3(0, 0.12, k)..normalize(),
              0.1,
              0.026,
            );
          }
        }
      }
    }
    add('armour.${door.name}', f.build(), door.mover);
  }

  /// Rivets round the edge of [s], and down its folds.
  void _rivets(Facets f, _Sheet s) {
    const inset = 0.024;
    void at(double u, double v) {
      if (s.pointAt(u, v) case (final p, final n)?) rivet(f, p, n);
    }

    final v0 = s.vs.first + inset, v1 = s.vs.last - inset;
    for (final v in [v0, v1]) {
      final (a, b) = s.spanAt(v);
      final n = math.max(2, ((b - a) / 0.13).round());
      for (var i = 0; i <= n; i++) {
        at(a + inset + (b - a - 2 * inset) * i / n, v);
      }
    }
    final m = ((v1 - v0) / 0.13).round();
    for (var i = 1; i < m; i++) {
      final v = v0 + (v1 - v0) * i / m;
      final (a, b) = s.spanAt(v);
      at(a + inset, v);
      at(b - inset, v);
    }
  }

  /// Odd plates over a door, one lapped over the other, each its own
  /// way: (middle and size as shares of the door's panel, turn, layer).
  void _scrap(
    Facets f,
    _Panel panel,
    double low,
    double mid,
    double top,
    String name,
  ) {
    const plates = [
      (0.30, 0.34, 0.52, 0.56, -0.05, 0),
      (0.76, 0.40, 0.42, 0.62, 0.04, 1),
      (0.50, 0.66, 0.44, 0.34, 0.09, 2),
      (0.34, 0.20, 0.36, 0.26, -0.12, 1),
      (0.80, 0.22, 0.26, 0.28, 0.14, 0),
      (0.70, 0.88, 0.40, 0.20, -0.03, 0),
    ];
    final r = damageHash(name) % 2 == 0 ? 1.0 : -1.0;
    final v0 = low, h = top - low;
    final laid = <(List<_P2>, List<double>)>[];
    for (final (i, (cu, cv, su, sv, turn, tile)) in plates.indexed) {
      final v = v0 + cv * h;
      final (a, b) = panel.span(v, 0.045);
      final w = b - a;
      final u = a + cu * w;
      final c = math.cos(turn * r), s = math.sin(turn * r);
      final hu = su * w / 2, hv = sv * h / 2;
      final q = <_P2>[];
      for (final (x, y) in const [(-1, -1), (1, -1), (1, 1), (-1, 1)]) {
        final pu = u + x * hu * c - y * hv * s;
        final pv = (v + x * hu * s + y * hv * c).clamp(low, top).toDouble();
        final (l, rr) = panel.span(pv, 0.03);
        q.add((
          pu.clamp(l, rr).toDouble(),
          // (Clear of the handle, at the door's back.)
          pu.clamp(l, rr) < panel.u0 + 0.19 ? math.min(pv, mid) : pv,
        ));
      }
      final flat = panel.flat(q, _off + _thick);
      if (flat == null) continue;
      // (Each laid clear over those before it, and drawn after them.)
      var up = 0.0;
      for (var a = 0; a <= 12; a++) {
        for (var b = 0; b <= 12; b++) {
          final s = a / 12, t = b / 12;
          double mix(double p, double q, double r, double o) =>
              (p + (q - p) * s) * (1 - t) + (o + (r - o) * s) * t;
          final at = (
            mix(q[0].$1, q[1].$1, q[2].$1, q[3].$1),
            mix(q[0].$2, q[1].$2, q[2].$2, q[3].$2),
          );
          final mine = mix(flat[0], flat[1], flat[2], flat[3]);
          for (final (under, h) in laid) {
            final o = _onPlate(under, h, at);
            if (o != null) up = math.max(up, o + 0.009 - mine);
          }
        }
      }
      for (var k = 0; k < 4; k++) {
        flat[k] += up;
      }
      laid.add((q, flat));
      _sorts.add((f.triangleCount, panel.out * (0.03 + i * 0.06)));
      final cover = const [_plate, _other, _patch][tile];
      final pts = [
        for (final (i, (x, y)) in q.indexed) panel.at(x, y, flat[i]),
      ];
      f.quad(
        pts[0],
        pts[1],
        pts[2],
        pts[3],
        cover,
        toward: panel.out,
        slab: 0.13,
      );
      final foot = [
        for (final (i, (x, y)) in q.indexed) panel.at(x, y, flat[i] - 0.006),
      ];
      final m = (pts[0] + pts[1] + pts[2] + pts[3]) / 4.0;
      for (var i = 0; i < 4; i++) {
        final j = (i + 1) % 4;
        f.face(
          [pts[i], pts[j], foot[j], foot[i]],
          _dark,
          toward: (pts[i] + pts[j]) / 2.0 - m,
        );
      }
      for (final p in pts) {
        rivet(f, p + (m - p).normalized() * 0.034, panel.out);
      }
    }
  }

  /// How high the flat plate [q], its corners [h] high, stands at [p]
  /// (null: beside it, by more than a rivet's head).
  static double? _onPlate(List<_P2> q, List<double> h, _P2 p) {
    double side(_P2 a, _P2 b, _P2 c) =>
        (b.$1 - a.$1) * (c.$2 - a.$2) - (b.$2 - a.$2) * (c.$1 - a.$1);
    for (final (a, b, c) in const [(0, 1, 2), (0, 2, 3)]) {
      final all = side(q[a], q[b], q[c]);
      if (all.abs() < 1e-5) continue;
      final x = side(q[b], q[c], p) / all;
      final y = side(q[c], q[a], p) / all;
      final z = 1 - x - y;
      if (x < -0.05 || y < -0.05 || z < -0.05) continue;
      return x * h[a] + y * h[b] + z * h[c];
    }
    return null;
  }

  /// The bonnet, or a cab-over's nose, as a panel ([tall]: what stands
  /// lower on it is plated over), and its faces' builder.
  ({CarPiece? under, _Panel? panel, bool lid, Facets f}) _bonnetPanel(
    double tall,
  ) {
    final lid = shell.where((p) => p.name == 'bonnet').firstOrNull;
    final under =
        lid ?? shell.where((p) => p.name == 'panel.front').firstOrNull;
    final f = Facets(page: _page);
    if (under == null) return (under: null, panel: null, lid: false, f: f);
    final b = under.mesh.bounds, o = under.position;
    final up = lid != null;
    f.sortBy = up ? Vector3(0, 0.03, 0) : Vector3(0.08, 0, 0);
    return (
      under: under,
      panel: _Panel(
        [under],
        _fittings,
        axis: up ? 1 : 0,
        sign: 1,
        u0: b[2] + o.z,
        u1: b[5] + o.z,
        v0: up ? b[0] + o.x : b[1] + o.y,
        v1: up ? b[3] + o.x : b[4] + o.y,
        tall: tall,
      ),
      lid: up,
      f: f,
    );
  }

  void _bonnet() {
    final (:under, :panel, :lid, :f) = _bonnetPanel(0.03);
    if (under == null || panel == null) return;
    final size = panel.v1 - panel.v0;
    final sheet = panel.sheet(
      panel.v0 + 0.045,
      panel.v1 - (lid ? math.min(0.07, size * 0.14) : 0.04),
      inset: 0.05,
      cols: const [0.3, 0.7],
    );
    sheet.build(f, _plate);
    _rivets(f, sheet);
    if (a.bonnet == BonnetArmour.slotted) _hood(f, panel, sheet, !lid);
    add('armour.bonnet', f.build(), lid ? under.mover : null);
  }

  /// A raised hood on [s]: open at its front (a nose's: its foot), dark
  /// inside, two bars across its mouth.
  void _hood(Facets f, _Panel panel, _Sheet s, bool nose) {
    final v0 = s.vs.first, h = s.vs.last - v0;
    for (final w in const [0.24, 0.17, 0.11]) {
      for (final u in const [0.0, 0.3, -0.3]) {
        for (final t in const [0.42, 0.56, 0.3, 0.7, 0.16]) {
          final long = math.min(0.2, h * 0.4);
          final v = v0 + t * h - long / 2;
          final (a, b) = s.spanAt(v);
          final (c, d) = s.spanAt(v + long);
          if (u - w < math.max(a, c) + 0.04 ||
              u + w > math.min(b, d) - 0.04 ||
              v < v0 + 0.03 ||
              v + long > v0 + h - 0.03 ||
              !s.clear(u - w, u + w, v, v + long) ||
              !s.covers(u - w, u + w, v, v + long)) {
            continue;
          }
          // (Its foot: on the plate, over any fold of it under it.)
          double base(double x, double y) => s.topAt(x, y)! + 0.002;
          var up = 0.0;
          final mouth = nose ? v : v + long, back = nose ? v + long : v;
          for (final x in [-1.0, 0.0, 1.0]) {
            for (var i = 1; i < 6; i++) {
              final y = back + (mouth - back) * i / 6;
              final line =
                  base(u + x * w, back) +
                  (base(u + x * w, mouth) - base(u + x * w, back)) * i / 6;
              up = math.max(up, base(u + x * w, y) - line);
            }
          }
          if (nose) {
            _slotBox(f, panel, base, u, w, v, long, up);
            return;
          }
          const tall = 0.05;
          Vector3 p(double x, double y, double z) =>
              panel.at(u + x * w, y, base(u + x * w, y) + z);
          final top = [
            p(-1, back, up + 0.004),
            p(1, back, up + 0.004),
            p(0.9, mouth, up + tall),
            p(-0.9, mouth, up + tall),
          ];
          f.quad(top[0], top[1], top[2], top[3], _other, toward: panel.out);
          for (final x in [-1.0, 1.0]) {
            f.face(
              [
                p(x, back, 0),
                p(x, mouth, 0),
                p(x * 0.9, mouth, up + tall),
                p(x, back, up + 0.004),
              ],
              _other,
              toward: panel.at(x, 0, 0) - panel.at(0, 0, 0),
            );
          }
          final way = panel.at(0, mouth, 0) - panel.at(0, back, 0);
          final inn = mouth + (back - mouth) * 0.12;
          f.face(
            [
              p(-0.97, inn, 0.001),
              p(0.97, inn, 0.001),
              p(0.88, inn, up + tall * 0.86),
              p(-0.88, inn, up + tall * 0.86),
            ],
            _dark,
            toward: way,
          );
          for (var i = 1; i < 6; i++) {
            final x = -0.9 + 1.8 * i / 6;
            f.bar(
              p(x, mouth + (inn - mouth) * 0.4, 0.002),
              p(x, mouth + (inn - mouth) * 0.4, up + tall * 0.8),
              0.009,
              _rod,
            );
          }
          for (final x in [-0.75, -0.25, 0.25, 0.75]) {
            rivet(
              f,
              p(x, back + (mouth - back) * 0.18, up + 0.004 + tall * 0.18),
              panel.out,
            );
          }
          return;
        }
      }
    }
  }

  /// On a standing nose: a raised box with a dark slot in its face, bars
  /// across it ([base]: the plate's face there; [up]: over its folds).
  void _slotBox(
    Facets f,
    _Panel panel,
    double Function(double u, double v) base,
    double u,
    double w,
    double v,
    double long,
    double up,
  ) {
    const tall = 0.034, slope = 0.022;
    final h = [
      for (final (x, y) in [
        (u - w, v),
        (u + w, v),
        (u + w, v + long),
        (u - w, v + long),
      ])
        base(x, y),
    ];
    final face = h.reduce(math.max) + up + tall;
    final low = [
      panel.at(u - w, v, h[0]),
      panel.at(u + w, v, h[1]),
      panel.at(u + w, v + long, h[2]),
      panel.at(u - w, v + long, h[3]),
    ];
    // Its face, a frame round the slot.
    List<Vector3> ring(double e, double z) => [
      panel.at(u - w + e, v + e, z),
      panel.at(u + w - e, v + e, z),
      panel.at(u + w - e, v + long - e, z),
      panel.at(u - w + e, v + long - e, z),
    ];
    final top = ring(slope, face);
    final hole = ring(slope + long * 0.17, face);
    final m = (top[0] + top[2]) / 2.0;
    for (var i = 0; i < 4; i++) {
      final j = (i + 1) % 4;
      f.face(
        [low[i], low[j], top[j], top[i]],
        _other,
        toward: (top[i] + top[j]) / 2.0 - m + panel.out * 0.05,
      );
      f.face([top[i], top[j], hole[j], hole[i]], _other, toward: panel.out);
      rivet(
        f,
        top[i] + (hole[i] - top[i]) * 0.5,
        panel.out,
        math.min(0.0125, long * 0.05),
      );
    }
    f.face(
      [for (final p in hole) p - panel.out * 0.012],
      _dark,
      toward: panel.out,
    );
    for (var i = 1; i < 6; i++) {
      final t = i / 6;
      f.bar(
        hole[0] + (hole[1] - hole[0]) * t - panel.out * 0.005,
        hole[3] + (hole[2] - hole[3]) * t - panel.out * 0.005,
        0.009,
        _rod,
      );
    }
  }

  // ---- Guards before the windows.

  /// A guard of [kind] called [name] before the panes [glass], on what
  /// opens with [mover].
  void _guard(
    String name,
    WindowArmour kind,
    List<String> glass,
    String? mover,
  ) {
    final f = Facets(page: _page);
    for (final n in glass) {
      final p = shell.where((p) => p.name == n).firstOrNull;
      if (p == null) continue;
      final pane = _Pane.of(p, all);
      if (pane == null) continue;
      f.sortBy = pane.n * 0.03;
      _fill(f, pane, kind);
    }
    add(name, f.build(), mover);
  }

  void _fill(Facets f, _Pane g, WindowArmour kind) {
    const rail = 0.026, deep = 0.03;
    final n = g.n, near = g.near, far = near + deep;
    final outer = g.poly, inner = _inset(outer, rail);
    if (inner.length != outer.length) return;
    // Its frame: a flat rail along each side, joined at its corners.
    for (var i = 0; i < outer.length; i++) {
      final j = (i + 1) % outer.length;
      final a = outer[i], b = outer[j], c = inner[j], d = inner[i];
      final side = g.at(_mid(a, b), 0) - g.at(_mid(c, d), 0);
      f.face(
        [g.at(a, far), g.at(b, far), g.at(c, far), g.at(d, far)],
        _rod,
        toward: n,
      );
      f.face(
        [g.at(a, near), g.at(b, near), g.at(c, near), g.at(d, near)],
        _rod,
        toward: -n,
      );
      f.face(
        [g.at(a, near), g.at(b, near), g.at(b, far), g.at(a, far)],
        _rod,
        toward: side,
      );
      f.face(
        [g.at(d, near), g.at(c, near), g.at(c, far), g.at(d, far)],
        _rod,
        toward: -side,
      );
    }
    for (final p in outer) {
      final d = math.sqrt(
        math.pow(g.middle.$1 - p.$1, 2) + math.pow(g.middle.$2 - p.$2, 2),
      );
      final t = 0.021 / math.max(0.05, d);
      rivet(
        f,
        g.at((
          p.$1 + (g.middle.$1 - p.$1) * t,
          p.$2 + (g.middle.$2 - p.$2) * t,
        ), far),
        n,
        0.008,
      );
    }
    var s0 = double.infinity, s1 = -double.infinity;
    var t0 = double.infinity, t1 = -double.infinity;
    for (final (s, t) in inner) {
      s0 = math.min(s0, s);
      s1 = math.max(s1, s);
      t0 = math.min(t0, t);
      t1 = math.max(t1, t);
    }
    switch (kind) {
      case WindowArmour.none:
        break;
      case WindowArmour.mesh:
        // Wire both ways, slantwise: thin flat strips, seen from both
        // sides, one lot over the other.
        const pitch = 0.062, wire = 0.0065;
        for (final (k, h) in [(1.0, near + 0.02), (-1.0, near + 0.015)]) {
          final c0 = [for (final (s, t) in inner) t - k * s];
          final lo = c0.reduce(math.min), hi = c0.reduce(math.max);
          final step = pitch * math.sqrt2;
          final count = ((hi - lo) / step).floor();
          final from = (lo + hi - count * step) / 2;
          for (var i = 0; i <= count; i++) {
            final c = from + i * step;
            final cut = _cut(inner, (p) => p.$2 - k * p.$1 - c);
            if (cut == null) continue;
            final (p, q) = cut;
            if (_far(p, q) < 0.02) continue;
            final w = wire / 2 / math.sqrt2;
            final e = (-k * w, w);
            // (In short lengths: they draw in order with what is near.)
            final cuts = (_far(p, q) / 0.22).ceil();
            _P2 on(int j) => (
              p.$1 + (q.$1 - p.$1) * j / cuts,
              p.$2 + (q.$2 - p.$2) * j / cuts,
            );
            for (var j = 0; j < cuts; j++) {
              final a = on(j), b = on(j + 1);
              final quad = [
                (a.$1 + e.$1, a.$2 + e.$2),
                (b.$1 + e.$1, b.$2 + e.$2),
                (b.$1 - e.$1, b.$2 - e.$2),
                (a.$1 - e.$1, a.$2 - e.$2),
              ];
              for (final way in [1.0, -1.0]) {
                f.face(
                  [for (final v in quad) g.at(v, h)],
                  _rod,
                  toward: n * way,
                );
              }
            }
          }
        }
      case WindowArmour.bars:
        final cols = math.max(2, ((s1 - s0) / 0.125).round());
        for (var i = 1; i < cols; i++) {
          final s = s0 + (s1 - s0) * i / cols;
          final cut = _cut(inner, (p) => p.$1 - s);
          if (cut == null || _far(cut.$1, cut.$2) < 0.05) continue;
          f.bar(
            g.at(cut.$1, near + 0.021),
            g.at(cut.$2, near + 0.021),
            0.015,
            _rod,
          );
        }
        final rows = math.max(2, ((t1 - t0) / 0.24).round());
        for (var i = 1; i < rows; i++) {
          final t = t0 + (t1 - t0) * i / rows;
          final cut = _cut(inner, (p) => p.$2 - t);
          if (cut == null || _far(cut.$1, cut.$2) < 0.05) continue;
          f.bar(
            g.at(cut.$1, near + 0.007),
            g.at(cut.$2, near + 0.007),
            0.012,
            _rod,
          );
        }
      case WindowArmour.slats:
        final count = math.max(3, ((t1 - t0) / 0.085).round());
        final pitch = (t1 - t0) / count;
        for (var i = 0; i < count; i++) {
          // (Each: its top edge back, its foot out, open under it.)
          final top = t0 + (i + 0.94) * pitch, foot = top - pitch * 0.56;
          final a = _cut(inner, (p) => p.$2 - top);
          final b = _cut(inner, (p) => p.$2 - foot);
          if (a == null || b == null) continue;
          double l((_P2, _P2) c) => math.min(c.$1.$1, c.$2.$1);
          double r((_P2, _P2) c) => math.max(c.$1.$1, c.$2.$1);
          final x0 = math.max(l(a), l(b)), x1 = math.min(r(a), r(b));
          if (x1 - x0 < 0.05) continue;
          final q = [
            g.at((x0, top), near + 0.006),
            g.at((x1, top), near + 0.006),
            g.at((x1, foot), near + 0.024),
            g.at((x0, foot), near + 0.024),
          ];
          final up = g.at((x0, top), 0) - g.at((x0, foot), 0);
          f.quad(q[0], q[1], q[2], q[3], _plate, toward: n);
          f.quad(q[0], q[1], q[2], q[3], _dark, toward: -n);
          f.quad(
            q[3],
            q[2],
            g.at((x1, foot), near + 0.03),
            g.at((x0, foot), near + 0.03),
            _rod,
            toward: -up,
          );
          f.quad(
            q[3] + n * 0.006,
            q[2] + n * 0.006,
            q[2] + n * 0.006 + up * 0.18,
            q[3] + n * 0.006 + up * 0.18,
            _rod,
            toward: n,
          );
        }
      case WindowArmour.slit:
        final high = t1 - t0;
        final wide = math.min(0.13, high * 0.26);
        final b0 = t0 + high * 0.56 - wide / 2, b1 = b0 + wide;
        void sheet(List<_P2> poly, Fitted cover) {
          if (poly.length < 3) return;
          final h = near + 0.02;
          final pts = [for (final p in poly) g.at(p, h)];
          final back = [for (final p in poly) g.at(p, h - 0.008)];
          f.face(pts, cover, toward: n);
          f.face(back, _dark, toward: -n);
          final m =
              pts.fold(Vector3.zero(), (a, b) => a + b) / pts.length.toDouble();
          for (var i = 0; i < pts.length; i++) {
            final j = (i + 1) % pts.length;
            f.face(
              [pts[i], pts[j], back[j], back[i]],
              _rod,
              toward: (pts[i] + pts[j]) / 2.0 - m,
            );
          }
        }

        sheet(_clip(inner, (p) => p.$2 - b0), _plate);
        sheet(_clip(inner, (p) => b1 - p.$2), _plate);
        final band = _clip(_clip(inner, (p) => b0 - p.$2), (p) => p.$2 - b1);
        if (band.length >= 3) {
          var l = -double.infinity, r = double.infinity;
          for (final t in [b0, b1]) {
            final c = _cut(
              inner,
              (p) => p.$2 - (t == b0 ? t + 1e-5 : t - 1e-5),
            );
            if (c == null) continue;
            l = math.max(l, math.min(c.$1.$1, c.$2.$1));
            r = math.min(r, math.max(c.$1.$1, c.$2.$1));
          }
          final cheek = math.min(0.09, (r - l) * 0.13);
          sheet(_clip(band, (p) => p.$1 - (l + cheek)), _plate);
          sheet(_clip(band, (p) => (r - cheek) - p.$1), _plate);
          // Its hood: a lip over the slit, and a post or two in it.
          final a = g.at((l + cheek * 0.6, b1 + 0.012), near + 0.02);
          final b = g.at((r - cheek * 0.6, b1 + 0.012), near + 0.02);
          final dn = (g.at((0, 0), 0) - g.at((0, 1), 0)).normalized();
          f.quad(
            a,
            b,
            b + n * 0.03 + dn * 0.016,
            a + n * 0.03 + dn * 0.016,
            _other,
            toward: n - dn,
          );
          f.quad(
            a,
            b,
            b + n * 0.03 + dn * 0.016,
            a + n * 0.03 + dn * 0.016,
            _dark,
            toward: dn - n,
          );
          final posts = ((r - l) / 0.42).floor();
          for (var i = 1; i <= posts; i++) {
            final s = l + (r - l) * i / (posts + 1);
            f.bar(
              g.at((s, b0), near + 0.012),
              g.at((s, b1), near + 0.012),
              0.014,
              _rod,
            );
          }
        }
        // Rivets round it.
        final ring = _inset(inner, 0.03);
        for (var i = 0; i < ring.length; i++) {
          final p = ring[i], q = ring[(i + 1) % ring.length];
          final c = math.max(1, (_far(p, q) / 0.15).round());
          for (var j = 0; j < c; j++) {
            final m = (
              p.$1 + (q.$1 - p.$1) * j / c,
              p.$2 + (q.$2 - p.$2) * j / c,
            );
            if (m.$2 > b0 - 0.012 && m.$2 < b1 + 0.03) continue;
            rivet(f, g.at(m, near + 0.02), n);
          }
        }
    }
  }

  // ---- The front ram.

  /// Builds the ram; the front plate moved onto it (null: none there).
  CarPiece? _ram() {
    final nose = ShellProbe(all, 0, 1, fitted: true);
    final bumper = shell
        .followedBy(kit)
        .where(
          (p) => p.name == 'bumper.front' || p.name.startsWith('bumper.front.'),
        );
    var w = 0.0, by0 = double.infinity, by1 = -double.infinity;
    for (final p in bumper) {
      final b = p.mesh.bounds;
      w = math.max(w, b[5] + p.position.z);
      by0 = math.min(by0, b[1] + p.position.y);
      by1 = math.max(by1, b[4] + p.position.y);
    }
    if (w == 0) (w, by0, by1) = (lines.w2, 0.2, 0.5);
    // How far forward anything on the car comes between two heights.
    double front(double y0, double y1, double half) {
      var x = -double.infinity;
      for (final p in all) {
        final m = p.mesh.positions, o = p.position;
        for (var i = 0; i + 2 < m.length; i += 3) {
          final y = m[i + 1] + o.y;
          if (y >= y0 && y <= y1 && (m[i + 2] + o.z).abs() <= half) {
            x = math.max(x, m[i] + o.x);
          }
        }
      }
      for (var i = 0; i <= 12; i++) {
        for (var j = 0; j <= 6; j++) {
          final y = y0 + (y1 - y0) * j / 6;
          if (nose.at(y, half * (i / 6 - 1)) case final v?) {
            x = math.max(x, v);
          }
        }
      }
      return x.isFinite ? x : lines.length / 2;
    }

    final plate = shell.where((p) => p.name == 'plate.front').firstOrNull;
    final f = Facets(page: _page)..sortBy = Vector3(0.05, 0, 0);
    // (The road under it, however low the car is set.)
    final road = math.max(0.075, 0.05 - ride);
    final x = a.ram == RamArmour.scoop
        ? _scoop(f, nose, w, road, by0, by1, front)
        : _cage(f, nose, w, road, by0, by1, front);
    add('armour.ram', f.build(), null);
    if (plate == null) return null;
    final b = plate.mesh.bounds, o = plate.position;
    final (px, py) = x;
    return _standing(
      plate,
      1,
      Vector3(px - (b[3] + o.x), py == null ? 0 : py - (b[1] + o.y), 0),
      armourRamPart,
    );
  }

  /// A number plate moved [by] onto what now stands behind it, looking
  /// [way] along the car: it draws after that, wherever their middles are.
  CarPiece _standing(CarPiece plate, double way, Vector3 by, String part) {
    final m = plate.mesh;
    return plate
        .withMesh(
          Mesh(
            positions: m.positions,
            normals: m.normals,
            uvs: m.uvs,
            indices: m.indices,
            colors: m.colors,
            sortOffsets: Float32List.fromList([
              for (var t = 0; t < m.triangleCount; t++) ...[0.09 * way, 0, 0],
            ]),
          ),
        )
        .moved(by)
        .inPart(part);
  }

  /// The foot of the head lamps: the rams' own faces stay under it.
  late final _lampFoot = [
    for (final p in all)
      if (p.lamp?.kind == LampKind.head) p.mesh.bounds[1] + p.position.y,
  ].fold(double.infinity, math.min);

  /// The scoop: a folded blade the width of the bumper, its edge low and
  /// well before the nose, ribs down it, a slotted plate over it. Returns
  /// where the number plate goes: its face, its foot.
  (double, double?) _scoop(
    Facets f,
    ShellProbe nose,
    double w,
    double road,
    double by0,
    double by1,
    double Function(double, double, double) front,
  ) {
    final half = w - 0.01;
    // (Its top under the head lamps, on a low nose.)
    final top = math.max(
      0.42,
      math.min(_lampFoot + 0.01, math.max(0.47, math.min(by1 + 0.04, 0.56))),
    );
    final x = front(road, top + 0.03, half) + 0.05;
    final fold = top - 0.2;
    // Its section, foot to top: how far ahead of [x], how high.
    final cut = [
      (0.21, road),
      (0.145, road + (fold - road) * 0.34),
      (0.085, road + (fold - road) * 0.72),
      (0.045, fold),
      (0.03, top),
    ];
    // (Bowed: its middle further out.)
    double bow(double z) => 0.05 * (1 - (z / half).abs());
    const cols = 8;
    double col(int i) => -half + 2 * half * i / cols;
    Vector3 p(int row, double z, [double out = 0]) =>
        Vector3(x + cut[row].$1 + bow(z) + out, cut[row].$2, z);
    final fwd = Vector3(1, 0.6, 0);
    for (var i = 0; i < cols; i++) {
      final z0 = col(i), z1 = col(i + 1);
      for (var r = 0; r + 1 < cut.length; r++) {
        final q = [p(r, z0), p(r, z1), p(r + 1, z1), p(r + 1, z0)];
        f.bent(q[0], q[1], q[2], q[3], r == 3 ? _other : _plate, toward: fwd);
        final b = [for (final v in q) v - Vector3(0.012, 0.004, 0)];
        f.bent(b[0], b[1], b[2], b[3], _dark, toward: -fwd);
      }
      // Its edges: the lip, the top.
      for (final (r, way) in [
        (0, Vector3(1, -1, 0)),
        (cut.length - 1, Vector3(0, 1, 0)),
      ]) {
        final back = Vector3(0.012, 0.004, 0);
        f.face(
          [p(r, z0), p(r, z1), p(r, z1) - back, p(r, z0) - back],
          _rod,
          toward: way,
        );
      }
      // The slots in the plate over it (its middle two left whole, for
      // the number plate).
      if (i != 0 && i != cols - 1 && (i < 2 || i > 5)) {
        final a = z0 + 0.045, b = z1 - 0.045;
        Vector3 s(double z, double t) =>
            p(3, z) + (p(4, z) - p(3, z)) * t + Vector3(0.0035, 0, 0);
        for (final (t0, t1) in const [(0.18, 0.44), (0.58, 0.84)]) {
          f.face([s(a, t0), s(b, t0), s(b, t1), s(a, t1)], _dark, toward: fwd);
        }
      }
    }
    // Ribs down the blade, each ending in a tooth past its edge.
    for (var i = 0; i <= cols; i++) {
      final z = col(i).clamp(-half + 0.008, half - 0.008).toDouble();
      const t = 0.008;
      final edge = [for (var r = 0; r < 4; r++) p(r, z)];
      final proud = [
        p(0, z, 0.06)..y = math.max(road - 0.015, 0.045 - ride),
        p(1, z, 0.045)..y += 0.03,
        p(2, z, 0.035)..y += 0.025,
        p(3, z, 0.004),
      ];
      for (final k in [-1.0, 1.0]) {
        final s = Vector3(0, 0, k * t);
        for (var r = 0; r < 3; r++) {
          f.face(
            [edge[r] + s, proud[r] + s, proud[r + 1] + s, edge[r + 1] + s],
            _patch,
            toward: Vector3(0, 0, k),
          );
        }
      }
      final s = Vector3(0, 0, t);
      for (var r = 0; r < 3; r++) {
        f.face(
          [proud[r] - s, proud[r] + s, proud[r + 1] + s, proud[r + 1] - s],
          _rod,
          toward: fwd,
        );
      }
      f.face(
        [edge[0] - s, edge[0] + s, proud[0] + s, proud[0] - s],
        _rod,
        toward: Vector3(0, -1, 0),
      );
    }
    // Its posts back to the bumper, a brace under each.
    final hold = (math.max(by0 + 0.05, fold) + by1) / 2;
    for (final z in [-half * 0.62, half * 0.62]) {
      final y = hold.clamp(by0 + 0.03, by1 - 0.03).toDouble();
      final at = nose.at(y, z) ?? lines.length / 2 - 0.1;
      final face = p(3, z).x - 0.014;
      f.bar(
        Vector3(at - 0.01, y, z),
        Vector3(face, math.min(y, top - 0.04), z),
        0.05,
        _rod,
      );
      final low = math.max(by0 + 0.03, road + 0.03);
      final at2 = nose.at(low, z) ?? at;
      f.bar(
        Vector3(at2 - 0.01, low, z),
        Vector3(p(1, z).x - 0.02, cut[1].$2, z),
        0.035,
        _rod,
      );
    }
    // Rivets along the plate's top.
    for (var i = 0; i < cols; i++) {
      final z = (col(i) + col(i + 1)) / 2;
      final a = p(4, z) + (p(3, z) - p(4, z)) * 0.09;
      rivet(f, a + Vector3(0.001, 0, 0), Vector3(1, 0, 0));
    }
    // (The number plate: before the plate's middle, where it is whole.)
    return (x + 0.045 + 0.07 + 0.006, top - 0.185);
  }

  /// The cage: tubes round the nose, an inch or two before everything
  /// on it, up to over the lamps.
  (double, double?) _cage(
    Facets f,
    ShellProbe nose,
    double w,
    double road,
    double by0,
    double by1,
    double Function(double, double, double) front,
  ) {
    final panel = shell.where((p) => p.name == 'panel.front').firstOrNull;
    final pb = panel?.mesh.bounds;
    final high = pb == null ? 0.7 : pb[4] + panel!.position.y;
    final y1 = math.max(by1 + 0.13, math.min(high + 0.03, 1.02));
    final y0 = math.max(road + 0.05, by0 + 0.06);
    final half = math.min(w - 0.02, 0.69);
    // (Its face leans back with the nose: where it stands at its foot,
    // its middle and its top.)
    const r = 0.021;
    final ym = math.min(by1 + 0.03, _lampFoot - 0.02);
    final x0 = front(y0 - 0.05, ym + 0.02, half + 0.03) + 0.05 + r;
    final xt = front(ym - 0.02, y1 + 0.05, half + 0.03) + 0.05 + r;
    final x1 = math.max(xt, x0 - 0.12);
    double xAt(double y) => y <= ym
        ? x0
        : math.max(x1, x0 + (x1 - x0) * math.min(1, (y - ym) / 0.08));
    // The hoops across: each turned back round the corner onto the
    // car's side.
    void hoop(double y, double rad) {
      final x = xAt(y);
      const c = 0.085;
      Vector3 v(double dx, double z) => Vector3(x + dx, y, z);
      double back(double k) {
        final at = nose.at(y, k * (half - 0.035));
        // (To the panel behind; over the nose: a short return.)
        return at == null ? -0.12 : math.min(-c - 0.01, at + 0.002 - x);
      }

      tube(f, [
        v(back(-1), -half),
        v(-c, -half),
        v(-c * 0.3, -half + c * 0.3),
        for (var i = 0; i <= 9; i++) v(0, (half - c) * (i / 4.5 - 1)),
        v(-c * 0.3, half - c * 0.3),
        v(-c, half),
        v(back(1), half),
      ], rad);
    }

    hoop(y0 + r, r);
    hoop(y1 - r, r);
    hoop(ym, r * 0.8);
    // Uprights, clear of the number plate's middle.
    _sorts.add((f.triangleCount, Vector3(0.09, 0, 0)));
    for (final z in [-0.8, -0.46, 0.46, 0.8]) {
      final path = [
        Vector3(xAt(y0) + 0.037, y0 + r, z * half),
        Vector3(xAt(y0) + 0.037, (y0 + r + ym) / 2, z * half),
        Vector3(xAt(ym) + 0.037, ym, z * half),
        if (x1 < x0 - 0.02)
          Vector3(xAt(ym + 0.08) + 0.037, ym + 0.08, z * half),
        Vector3(xAt(y1) + 0.037, y1 - r, z * half),
      ];
      tube(f, path, r * 0.85);
    }
    // A slatted plate low across its middle, over the bumper.
    final z = half * 0.46 - 0.03;
    final px = xAt(y0);
    _sorts.add((f.triangleCount, Vector3(0.05, 0, 0)));
    for (var i = 0; i < 4; i++) {
      f.box(
        Vector3(px - 0.004, y0 + r * 2 + 0.004, z * (i / 2 - 1)),
        Vector3(px + 0.008, ym - r - 0.004, z * ((i + 1) / 2 - 1)),
        _plate,
      );
    }
    for (final k in [-1.0, 1.0]) {
      for (final y in [y0 + r * 2 + 0.028, ym - r - 0.028]) {
        rivet(f, Vector3(px + 0.009, y, k * (z - 0.026)), Vector3(1, 0, 0));
      }
    }
    // Its arms back into the bumper.
    final ya = (by0 + by1) / 2;
    for (final k in [-1.0, 1.0]) {
      final at = nose.at(ya, k * half * 0.46) ?? lines.length / 2 - 0.1;
      // (Off the bumper by a hair, in two lengths: it draws in order.)
      final long = px - 0.006 - at;
      for (var i = 0; i < 2; i++) {
        f.bar(
          Vector3(at + 0.002 + long * i / 2, ya, k * half * 0.46),
          Vector3(at + 0.002 + long * (i + 1) / 2, ya, k * half * 0.46),
          0.045,
          _rod,
        );
      }
    }
    // (The number plate: on that plate, or over its foot if it is low.)
    final mid = (y0 + r * 2 + ym - r) / 2;
    // (Where it is taller than the room between the hoops it stands
    // before them.)
    final tight = ym - y0 - r * 3 < 0.175;
    return (px + (tight ? r + 0.005 : 0.013), math.max(y0 + r, mid - 0.0825));
  }
}

// ---- A panel to lay plates on.

/// A panel of the car seen along [axis] from its [sign] end: where it
/// is, how far out its skin and what lies on it come, and what stands
/// too tall on it to be plated over.
class _Panel {
  _Panel(
    this.own,
    List<CarPiece> others, {
    required this.axis,
    required this.sign,
    required this.u0,
    required this.u1,
    required this.v0,
    required this.v1,
    required double tall,
    String? only,
  }) : _own = ShellProbe(own, axis, sign, fitted: true) {
    final low = <CarPiece>[];
    for (final p in others) {
      // (What it lies on or near, not what is on another part.)
      if (p.mover != own.first.mover && p.mover != null) continue;
      if (only != null && p.mover != only && _isShell(p.name)) continue;
      final b = p.mesh.bounds, o = p.position;
      final (pu0, pu1, pv0, pv1) = switch (axis) {
        0 => (b[2] + o.z, b[5] + o.z, b[1] + o.y, b[4] + o.y),
        1 => (b[2] + o.z, b[5] + o.z, b[0] + o.x, b[3] + o.x),
        _ => (b[0] + o.x, b[3] + o.x, b[1] + o.y, b[4] + o.y),
      };
      if (pu1 < u0 || pu0 > u1 || pv1 < v0 || pv0 > v1) continue;
      // (A nose's grille is left open, in a hole of its own; one right
      // across the nose is plated over.)
      if (axis == 0 &&
          tall < 0.05 &&
          p.name.startsWith('grille') &&
          pu1 - pu0 < (u1 - u0) * 0.5) {
        tallAt.add((pu0 - 0.01, pu1 + 0.01, pv0 - 0.01, pv1 + 0.01));
        continue;
      }
      final far = sign * (sign > 0 ? b[axis + 3] : b[axis]);
      final face = sign * o[axis] + far;
      // (How tall it stands, over the panel under it.)
      double? under;
      for (final (i, j) in const [
        (0.5, 0.5),
        (0.1, 0.1),
        (0.9, 0.1),
        (0.1, 0.9),
        (0.9, 0.9),
      ]) {
        final s = _skinAt(pu0 + (pu1 - pu0) * i, pv0 + (pv1 - pv0) * j);
        if (s != null) under = under == null ? s : math.min(under, s);
      }
      final lamp =
          p.lamp != null ||
          p.name.startsWith('lens.') ||
          p.name.startsWith('lid.') ||
          p.name.startsWith('cover.head');
      if (lamp && (under == null || face > under - 0.05)) {
        lampsAt.add((pu0, pu1, pv0, pv1));
      }
      if (under == null) continue;
      if (face < under - 0.05) continue;
      if (lamp || face - under > tall) {
        final at = (pu0 - 0.014, pu1 + 0.014, pv0 - 0.014, pv1 + 0.014);
        tallAt.add(at);
        if (lamp) _lampsAt.add(at);
      } else {
        low.add(p);
      }
    }
    _over = ShellProbe(low, axis, sign, fitted: true);
  }

  static bool _isShell(String n) =>
      n.startsWith('wing.') || n.startsWith('quarter.') || n == 'body';

  final List<CarPiece> own;
  final int axis;
  final double sign, u0, u1, v0, v1;
  final ShellProbe _own;
  late final ShellProbe _over;

  /// What stands too tall to plate over: u from, to, v from, to.
  final tallAt = <(double, double, double, double)>[];

  /// Every lamp in it, its own size (one in a hole of its own too).
  final lampsAt = <(double, double, double, double)>[];

  /// The lamps of those too tall to plate over.
  final _lampsAt = <(double, double, double, double)>[];

  Vector3 get out => switch (axis) {
    0 => Vector3(sign, 0, 0),
    1 => Vector3(0, sign, 0),
    _ => Vector3(0, 0, sign),
  };

  /// The point ([u], [v]) standing [h] out.
  Vector3 at(double u, double v, double h) => switch (axis) {
    0 => Vector3(sign * h, v, u),
    1 => Vector3(v, sign * h, u),
    _ => Vector3(u, v, sign * h),
  };

  double? _probe(ShellProbe p, double u, double v) {
    final h = switch (axis) {
      0 => p.at(v, u),
      1 => p.at(v, u),
      _ => p.at(u, v),
    };
    return h == null ? null : h * sign;
  }

  double? _skinAt(double u, double v) => _probe(_own, u, v);

  final _seen = <(int, int), double?>{};

  /// How far out the skin, or what lies on it, comes (null: no panel).
  double? high(double u, double v) =>
      _seen.putIfAbsent(((u * 2e4).round(), (v * 2e4).round()), () {
        final a = _skinAt(u, v);
        if (a == null) return null;
        final b = _probe(_over, u, v);
        return b == null ? a : math.max(a, b);
      });

  /// The same, nearest the panel's middle where it is not there.
  double skin(double u, double v) {
    final m = (u0 + u1) / 2, n = (v0 + v1) / 2;
    for (var i = 0; i < 20; i++) {
      final t = i / 20;
      if (high(u + (m - u) * t, v + (n - v) * t) case final h?) return h;
    }
    // (Its middle is cut out, for a grille say: what is nearest.)
    for (var i = 1; i < 40; i++) {
      final d = i * 0.02;
      for (final (x, y) in const [(1, 0), (-1, 0), (0, 1), (0, -1)]) {
        if (high(u + x * d, v + y * d) case final h?) return h;
      }
    }
    return 0;
  }

  final _spans = <int, (double, double)>{};

  /// The panel's widest run at [v], [inset] in from both its edges.
  (double, double) span(double v, double inset) {
    final (a, b) = _spans.putIfAbsent((v * 1e4).round(), () {
      const n = 60;
      double u(int i) => u0 + (u1 - u0) * i / n;
      var best = (0, -1), from = -1, last = -1;
      for (var i = 0; i <= n + 1; i++) {
        final x = i == 0
            ? u0 + 1e-4
            : i == n
            ? u1 - 1e-4
            : u(i);
        // (Across a hole in it too, a grille's; never across a lamp.)
        if (i > n ||
            _lampsAt.any((l) => x > l.$1 && x < l.$2 && v > l.$3 && v < l.$4)) {
          from = -1;
        } else if (_skinAt(x, v) != null) {
          if (from < 0) from = i;
          last = i;
          if (last - from > best.$2 - best.$1) best = (from, last);
        }
      }
      return best.$2 < best.$1
          ? ((u0 + u1) / 2, (u0 + u1) / 2)
          : (u(best.$1), u(best.$2));
    });
    return (a + inset, b - inset);
  }

  /// How high a flat plate through the corners [q] stands at each of
  /// them, [lift] clear of everything under it (null: off the panel).
  List<double>? flat(List<_P2> q, double lift) {
    // (The plane through the corners' heights, raised over the rest.)
    final h = [for (final (u, v) in q) skin(u, v)];
    final mu = q.fold(0.0, (a, p) => a + p.$1) / 4;
    final mv = q.fold(0.0, (a, p) => a + p.$2) / 4;
    final mh = h.fold(0.0, (a, b) => a + b) / 4;
    var uu = 0.0, vv = 0.0, uv = 0.0, uh = 0.0, vh = 0.0;
    for (var i = 0; i < 4; i++) {
      final du = q[i].$1 - mu, dv = q[i].$2 - mv, dh = h[i] - mh;
      uu += du * du;
      vv += dv * dv;
      uv += du * dv;
      uh += du * dh;
      vh += dv * dh;
    }
    final det = uu * vv - uv * uv;
    if (det < 1e-9) return null;
    final gu = (uh * vv - vh * uv) / det, gv = (vh * uu - uh * uv) / det;
    double plane(double u, double v) => mh + gu * (u - mu) + gv * (v - mv);
    var up = 0.0;
    for (var i = 0; i <= 8; i++) {
      for (var j = 0; j <= 8; j++) {
        final s = i / 8, t = j / 8;
        final u =
            (q[0].$1 * (1 - s) + q[1].$1 * s) * (1 - t) +
            (q[3].$1 * (1 - s) + q[2].$1 * s) * t;
        final v =
            (q[0].$2 * (1 - s) + q[1].$2 * s) * (1 - t) +
            (q[3].$2 * (1 - s) + q[2].$2 * s) * t;
        if (high(u, v) case final x?) up = math.max(up, x - plane(u, v));
      }
    }
    return [for (final (u, v) in q) plane(u, v) + up + lift];
  }

  /// A plate over the panel from [from0] to [to] up it, [inset] in from
  /// its edges ([from]: its low side starts there), folded where the
  /// panel turns, its corners' columns at [cols] of the way across.
  _Sheet sheet(
    double from0,
    double to, {
    required double inset,
    double? from,
    double? till,
    (double, double) Function(double a, double b)? within,
    double thick = _thick,
    List<double> cols = const [],
  }) {
    const n = 14;
    (double, double) sp(double v) {
      final (a, b) = span(v, inset);
      if (within != null) return within(a, b);
      return (
        from == null ? a : math.max(a, from),
        till == null ? b : math.min(b, till),
      );
    }

    // The rows it may fold at; at each, its columns.
    final vs = <double>{
      for (var i = 0; i <= n; i++) from0 + (to - from0) * i / n,
      for (final (_, _, a, b) in tallAt)
        for (final v in [a, b])
          if (v > from0 + 0.01 && v < to - 0.01) v,
    }.toList()..sort();
    final must = {
      for (final (_, _, a, b) in tallAt) ...[a, b],
    };
    final (m0, m1) = sp((from0 + to) / 2);
    final us = <double>[
      for (final c in cols) m0 + (m1 - m0) * c,
      for (final (a, b, _, _) in tallAt)
        for (final u in [a, b])
          if (u > m0 + 0.01 && u < m1 - 0.01) u,
    ]..sort();
    List<double> row(double v) {
      final (a, b) = sp(v);
      return [a, for (final u in us) u.clamp(a, math.max(a, b)).toDouble(), b];
    }

    // Each row's height at its columns: over everything between them.
    List<double> tops(double v) {
      final c = row(v);
      final h = [for (final u in c) skin(u, v)];
      for (var i = 0; i + 1 < c.length; i++) {
        var up = 0.0;
        for (var j = 1; j < 8; j++) {
          final t = j / 8, u = c[i] + (c[i + 1] - c[i]) * t;
          if (_holed(u, v)) continue;
          if (high(u, v) ?? _probe(_over, u, v) case final x?) {
            up = math.max(up, x - (h[i] + (h[i + 1] - h[i]) * t));
          }
        }
        h[i] += up;
        h[i + 1] += up;
      }
      return h;
    }

    final rows = [for (final v in vs) (v, row(v), tops(v))];
    // Folded only where it must be: each run as long as it stays over
    // the panel, not far off it, and inside its edges.
    final keep = <int>[0];
    while (keep.last < rows.length - 1) {
      final i = keep.last;
      var best = i + 1;
      for (var j = i + 2; j < rows.length; j++) {
        if (must.contains(rows[j - 1].$1)) break;
        var ok = true;
        for (var k = i + 1; k < j && ok; k++) {
          final t = (rows[k].$1 - rows[i].$1) / (rows[j].$1 - rows[i].$1);
          for (var c = 0; c < rows[k].$2.length && ok; c++) {
            double at(List<double> a, List<double> b) =>
                a[c] + (b[c] - a[c]) * t;
            final h = at(rows[i].$3, rows[j].$3) - rows[k].$3[c];
            final u = at(rows[i].$2, rows[j].$2) - rows[k].$2[c];
            if (h < -0.0015 || h > 0.03) ok = false;
            if (c == 0 && u < -0.02 || c == rows[k].$2.length - 1 && u > 0.02) {
              ok = false;
            }
          }
        }
        if (ok) best = j;
      }
      keep.add(best);
    }
    return _Sheet(
      this,
      [for (final i in keep) rows[i].$1],
      [for (final i in keep) rows[i].$2],
      [
        for (final i in keep) [for (final h in rows[i].$3) h + _off + thick],
      ],
    );
  }

  bool _holed(double u, double v) => tallAt.any(
    (b) =>
        u > b.$1 - 1e-6 &&
        u < b.$2 + 1e-6 &&
        v > b.$3 - 1e-6 &&
        v < b.$4 + 1e-6,
  );
}

/// A plate: its rows ([vs]), at each its columns ([us]) and how far out
/// they stand ([hs]).
class _Sheet {
  _Sheet(this.p, this.vs, this.us, this.hs);
  final _Panel p;
  final List<double> vs;
  final List<List<double>> us, hs;

  int _row(double v) {
    for (var i = 0; i + 2 < vs.length; i++) {
      if (v <= vs[i + 1]) return i;
    }
    return vs.length - 2;
  }

  (List<double>, List<double>) _at(double v) {
    final i = _row(v), t = (v - vs[i]) / (vs[i + 1] - vs[i]);
    List<double> mix(List<double> a, List<double> b) => [
      for (var k = 0; k < a.length; k++) a[k] + (b[k] - a[k]) * t,
    ];
    return (mix(us[i], us[i + 1]), mix(hs[i], hs[i + 1]));
  }

  (double, double) spanAt(double v) {
    final (u, _) = _at(v);
    return (u.first, u.last);
  }

  /// How far out its face is at ([u], [v]) (null: a hole, or off it).
  double? topAt(double u, double v) {
    if (v < vs.first - 1e-6 || v > vs.last + 1e-6 || p._holed(u, v)) {
      return null;
    }
    final (c, h) = _at(v);
    if (u < c.first - 1e-6 || u > c.last + 1e-6) return null;
    for (var i = 0; i + 1 < c.length; i++) {
      if (u <= c[i + 1] + 1e-9) {
        final w = c[i + 1] - c[i];
        return w < 1e-9 ? h[i] : h[i] + (h[i + 1] - h[i]) * (u - c[i]) / w;
      }
    }
    return h.last;
  }

  /// The point of its face there and the way it faces.
  (Vector3, Vector3)? pointAt(double u, double v) {
    final h = topAt(u, v);
    if (h == null || !clear(u - 0.012, u + 0.012, v - 0.012, v + 0.012)) {
      return null;
    }
    const e = 0.004;
    final a = p.at(u, v, h);
    final hu = topAt(u + e, v), hv = topAt(u, v + e);
    if (hu == null || hv == null) return (a, p.out);
    var n = (p.at(u + e, v, hu) - a).cross(p.at(u, v + e, hv) - a);
    if (n.dot(p.out) < 0) n = -n;
    return (a, n.normalized());
  }

  /// Whether nothing stands through it from [u0] to [u1], [v0] to [v1].
  bool clear(double u0, double u1, double v0, double v1) => ![
    ...p.tallAt,
    ...p.lampsAt,
  ].any((b) => u1 > b.$1 && u0 < b.$2 && v1 > b.$3 && v0 < b.$4);

  /// Whether it lies all the way from [u0] to [u1], [v0] to [v1].
  bool covers(double u0, double u1, double v0, double v1) {
    for (var i = 0; i <= 8; i++) {
      for (var j = 0; j <= 12; j++) {
        final u = u0 + (u1 - u0) * i / 8, v = v0 + (v1 - v0) * j / 12;
        if (topAt(u, v) == null) return false;
      }
    }
    return true;
  }

  void build(Facets f, Fitted cover) {
    final n = us.first.length - 1;
    bool solid(int r, int c) {
      if (r < 0 || c < 0 || r >= vs.length - 1 || c >= n) return false;
      final w = us[r][c + 1] - us[r][c] + us[r + 1][c + 1] - us[r + 1][c];
      if (w < 1e-4) return false;
      final v = (vs[r] + vs[r + 1]) / 2;
      final u = (us[r][c] + us[r][c + 1] + us[r + 1][c] + us[r + 1][c + 1]) / 4;
      return !p._holed(u, v);
    }

    // (A cell of no width: the one past it is next to this one.)
    bool beside(int r, int c, int way) {
      var k = c + way;
      while (k >= 0 &&
          k < n &&
          us[r][k + 1] - us[r][k] + us[r + 1][k + 1] - us[r + 1][k] < 1e-4) {
        k += way;
      }
      return solid(r, k);
    }

    Vector3 top(int r, int c) => p.at(us[r][c], vs[r], hs[r][c]);
    Vector3 foot(int r, int c) => p.at(
      us[r][c],
      vs[r],
      math.min(hs[r][c] - 0.006, p.skin(us[r][c], vs[r]) + _off),
    );
    for (var r = 0; r + 1 < vs.length; r++) {
      for (var c = 0; c < n; c++) {
        if (!solid(r, c)) continue;
        final q = [top(r, c), top(r, c + 1), top(r + 1, c + 1), top(r + 1, c)];
        final flat = (q[1] - q[0])
            .cross(q[3] - q[0])
            .normalized()
            .dot(q[2] - q[0]);
        if (flat.abs() < 0.0005) {
          f.quad(q[0], q[1], q[2], q[3], cover, toward: p.out, slab: 0.9);
        } else {
          f.bent(q[0], q[1], q[2], q[3], cover, toward: p.out);
        }
        void side(int r0, int c0, int r1, int c1, Vector3 way) => f.face(
          [top(r0, c0), top(r1, c1), foot(r1, c1), foot(r0, c0)],
          _dark,
          toward: way,
        );
        final o = p.at(0, 0, 0);
        final du = p.at(1, 0, 0) - o, dv = p.at(0, 1, 0) - o;
        if (!solid(r - 1, c)) side(r, c, r, c + 1, -dv);
        if (!solid(r + 1, c)) side(r + 1, c, r + 1, c + 1, dv);
        if (!beside(r, c, -1)) side(r, c, r + 1, c, -du);
        if (!beside(r, c, 1)) side(r, c + 1, r + 1, c + 1, du);
      }
    }
  }
}

// ---- A window to guard.

/// A pane's plane: its middle, across it ([e]), up it ([g]), out of it
/// ([n]); its outline there; how near a guard may stand to it.
class _Pane {
  _Pane(this.o, this.e, this.g, this.n, this.poly, this.near);
  final Vector3 o, e, g, n;
  final List<_P2> poly;
  final double near;

  Vector3 at(_P2 p, double h) => o + e * p.$1 + g * p.$2 + n * h;

  _P2 get middle => (
    poly.fold(0.0, (a, p) => a + p.$1) / poly.length,
    poly.fold(0.0, (a, p) => a + p.$2) / poly.length,
  );

  static _Pane? of(CarPiece pane, List<CarPiece> all) {
    final m = pane.mesh;
    Vector3 v(CarPiece p, int i) =>
        Vector3(
          p.mesh.positions[i * 3],
          p.mesh.positions[i * 3 + 1],
          p.mesh.positions[i * 3 + 2],
        ) +
        p.position;
    if (m.vertexCount < 3) return null;
    // Which way it faces: by its faces' sizes.
    var n = Vector3.zero();
    final c = Vector3.zero();
    final every = [for (var i = 0; i < m.vertexCount; i++) v(pane, i)];
    final faces = <(int, Vector3)>[];
    for (var t = 0; t + 2 < m.indices.length; t += 3) {
      final a = every[m.indices[t]];
      final x = (every[m.indices[t + 1]] - a).cross(
        every[m.indices[t + 2]] - a,
      );
      final i = m.indices[t] * 3;
      final was = Vector3(m.normals[i], m.normals[i + 1], m.normals[i + 2]);
      faces.add((t, x.dot(was) < 0 ? -x : x));
    }
    if (faces.isEmpty) return null;
    // (A gull-wing door's glass is its window and its roof light in one:
    // the window is the biggest pane of it.)
    final big = faces.reduce((a, b) => a.$2.length >= b.$2.length ? a : b).$2;
    if (pane.name.startsWith('glass.door.')) {
      faces.removeWhere((f) => f.$2.normalized().dot(big.normalized()) < 0.8);
    }
    final used = {
      for (final (t, _) in faces)
        for (var k = 0; k < 3; k++) m.indices[t + k],
    };
    final pts = [for (final i in used) every[i]];
    for (final (_, x) in faces) {
      n += x;
    }
    if (n.length < 1e-9) return null;
    n = n.normalized();
    for (final p in pts) {
      c.add(p / pts.length.toDouble());
    }
    // (Out of the car.)
    final way = switch (pane.name) {
      'glass.windscreen' => Vector3(1, 0.2, 0),
      'glass.hatch' || 'glass.back' => Vector3(-1, 0.2, 0),
      _ => Vector3(0, 0.2, c.z.sign),
    };
    if (n.dot(way) < 0) n = -n;
    var e = Vector3(0, 1, 0).cross(n);
    if (e.length < 0.05) e = Vector3(0, 0, 1);
    e = e.normalized();
    final g = n.cross(e).normalized();
    _P2 flat(Vector3 p) => ((p - c).dot(e), (p - c).dot(g));
    var poly = _hull([for (final p in pts) flat(p)]);
    if (poly.length < 3) return null;
    // (Just inside the pane's edge: off the frame and what is beside it.)
    poly = _inset(poly, 0.008);
    var near = 0.0;
    for (final p in pts) {
      near = math.max(near, (p - c).dot(n));
    }
    // What lies on it (a banner, a wiper, louvres, a dome): the guard
    // stands over it. What stands far off it: over what hangs over it from
    // above (a peak, a wing) or rises before its foot it stops short.
    var t0 = double.infinity, t1 = -double.infinity;
    for (final (_, t) in poly) {
      t0 = math.min(t0, t);
      t1 = math.max(t1, t);
    }
    final high = t1 - t0;
    final s0 = poly.fold(double.infinity, (a, p) => math.min(a, p.$1));
    final s1 = poly.fold(-double.infinity, (a, p) => math.max(a, p.$1));
    var upTo = t1, from = t0;
    final corners = <double Function(_P2 p)>[];
    final low = <(_P2, double)>[];
    for (final p in all) {
      if (identical(p, pane)) continue;
      var most = 0.0, lo = double.infinity, hi = -double.infinity;
      var l = double.infinity, r = -double.infinity;
      void look(Vector3 q) {
        final h = (q - c).dot(n);
        if (h < 0.002 || h > 0.4) return;
        final f = flat(q);
        if (!_inside(poly, f)) return;
        if (h <= 0.045) {
          low.add((f, h));
          return;
        }
        most = math.max(most, h);
        lo = math.min(lo, f.$2);
        hi = math.max(hi, f.$2);
        l = math.min(l, f.$1);
        r = math.max(r, f.$1);
      }

      final ix = p.mesh.indices;
      for (var t = 0; t + 2 < ix.length; t += 3) {
        final a = v(p, ix[t]), b = v(p, ix[t + 1]), d = v(p, ix[t + 2]);
        for (var i = 0; i <= 6; i++) {
          look(a + (b - a) * (i / 6));
          look(b + (d - b) * (i / 6));
          look(d + (a - d) * (i / 6));
        }
      }
      if (most == 0) continue;
      if (lo > t0 + high * 0.45) {
        upTo = math.min(upTo, lo - 0.012);
      } else if (hi < t0 + high * 0.8 &&
          (l > s0 + (s1 - s0) * 0.55 || r < s0 + (s1 - s0) * 0.45)) {
        // (A mirror in one of its lower corners: that corner cut off.)
        final k = l > s0 + (s1 - s0) * 0.55 ? 1.0 : -1.0;
        final s = (k > 0 ? l : r) - k * 0.01, t = hi + 0.01;
        corners.add((p) => k * (p.$1 - s) - (p.$2 - t));
      } else if (hi < t0 + high * 0.4) {
        from = math.max(from, hi + 0.012);
      } else {
        near = math.max(near, math.min(most, 0.2));
      }
    }
    if (upTo < t1) poly = _clip(poly, (p) => p.$2 - upTo);
    if (from > t0) poly = _clip(poly, (p) => from - p.$2);
    for (final c in corners) {
      poly = _clip(poly, c);
    }
    for (final (f, h) in low) {
      if (_inside(poly, f)) near = math.max(near, h);
    }
    poly = _tidy(poly);
    if (poly.length < 3) return null;
    return _Pane(c, e, g, n, poly, near + 0.006);
  }
}

// ---- Flat shapes (the way round: anticlockwise).

_P2 _mid(_P2 a, _P2 b) => ((a.$1 + b.$1) / 2, (a.$2 + b.$2) / 2);
double _far(_P2 a, _P2 b) =>
    math.sqrt(math.pow(a.$1 - b.$1, 2) + math.pow(a.$2 - b.$2, 2));
double _turn(_P2 a, _P2 b, _P2 c) =>
    (b.$1 - a.$1) * (c.$2 - a.$2) - (b.$2 - a.$2) * (c.$1 - a.$1);

/// The outline round [pts], its near straight corners left out.
List<_P2> _hull(List<_P2> pts) {
  final p = [
    ...pts,
  ]..sort((a, b) => a.$1 != b.$1 ? a.$1.compareTo(b.$1) : a.$2.compareTo(b.$2));
  List<_P2> half(Iterable<_P2> list) {
    final h = <_P2>[];
    for (final q in list) {
      while (h.length > 1 && _turn(h[h.length - 2], h.last, q) <= 1e-9) {
        h.removeLast();
      }
      h.add(q);
    }
    return h..removeLast();
  }

  return _tidy([...half(p), ...half(p.reversed)]);
}

/// [poly] without corners given twice or that hardly turn (never cutting
/// outside it).
List<_P2> _tidy(List<_P2> poly) {
  final out = [...poly];
  for (var i = 0; i < out.length && out.length > 3;) {
    final a = out[(i - 1 + out.length) % out.length], b = out[i];
    final c = out[(i + 1) % out.length];
    final l = _far(a, c);
    if (_far(a, b) < 0.012 || l < 1e-6 || _turn(a, b, c).abs() / l < 0.012) {
      out.removeAt(i);
      i = 0;
    } else {
      i++;
    }
  }
  return out;
}

bool _inside(List<_P2> poly, _P2 p) {
  for (var i = 0; i < poly.length; i++) {
    if (_turn(poly[i], poly[(i + 1) % poly.length], p) < 0) return false;
  }
  return true;
}

/// [poly] with each side set [d] in.
List<_P2> _inset(List<_P2> poly, double d) {
  final n = poly.length;
  (_P2, _P2) side(int i) {
    final a = poly[i], b = poly[(i + 1) % n];
    final l = math.max(1e-9, _far(a, b));
    final nx = -(b.$2 - a.$2) / l * d, ny = (b.$1 - a.$1) / l * d;
    return ((a.$1 + nx, a.$2 + ny), (b.$1 + nx, b.$2 + ny));
  }

  return [
    for (var i = 0; i < n; i++)
      () {
        final (a, b) = side((i - 1 + n) % n);
        final (c, e) = side(i);
        final dx = b.$1 - a.$1, dy = b.$2 - a.$2;
        final fx = e.$1 - c.$1, fy = e.$2 - c.$2;
        final det = dx * fy - dy * fx;
        if (det.abs() < 1e-9) return c;
        final t = ((c.$1 - a.$1) * fy - (c.$2 - a.$2) * fx) / det;
        return (a.$1 + dx * t, a.$2 + dy * t);
      }(),
  ];
}

/// The part of [poly] where [f] is 0 or less.
List<_P2> _clip(List<_P2> poly, double Function(_P2 p) f) {
  final out = <_P2>[];
  for (var i = 0; i < poly.length; i++) {
    final a = poly[i], b = poly[(i + 1) % poly.length];
    final fa = f(a), fb = f(b);
    if (fa <= 0) out.add(a);
    if ((fa < 0 && fb > 0) || (fa > 0 && fb < 0)) {
      final t = fa / (fa - fb);
      out.add((a.$1 + (b.$1 - a.$1) * t, a.$2 + (b.$2 - a.$2) * t));
    }
  }
  return out;
}

/// Where the line [f] = 0 crosses [poly]: its two ends (null: it does
/// not).
(_P2, _P2)? _cut(List<_P2> poly, double Function(_P2 p) f) {
  final hits = <_P2>[];
  for (var i = 0; i < poly.length; i++) {
    final a = poly[i], b = poly[(i + 1) % poly.length];
    final fa = f(a), fb = f(b);
    if ((fa < 0) == (fb < 0)) continue;
    final t = fa / (fa - fb);
    hits.add((a.$1 + (b.$1 - a.$1) * t, a.$2 + (b.$2 - a.$2) * t));
  }
  return hits.length < 2 ? null : (hits.first, hits[1]);
}
