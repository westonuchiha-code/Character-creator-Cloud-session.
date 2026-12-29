/// Weapons for the base set's people, in the bold shapes of a late-90s
/// console RPG: swords held in the right fist (build the figure with
/// `FacetModel.holding(right: true)`) and shields strapped to the left
/// fore arm. Each is one small flat-shaded mesh on a little page: its
/// colourway's colours in columns, its finishes (weapons_finish.dart:
/// polished and brushed steel, leather and cord wraps, planks, grain from
/// the owner's photo textures) in those colours, and a painted face (a
/// shield's field, a paddle's carving) laid over it, its light baked into
/// the facets like the figures'.
///
/// Every weapon is made of parts (weapons_parts.dart): a sword of a
/// blade, a guard, a grip and a pommel; a shield of a shape, a face, a
/// rim, a boss and extras. Any part fits with any other of its kind, and
/// each has options (a blade's length, a paddle's teeth, a material).
///
/// The registry: [weaponTypes] holds every design (a [WeaponKind], an id,
/// its colourways and the parts it is made of); a [WeaponDesign] names
/// one by id and colourway, and the parts and options changed from it.
/// The first four ids (shortSword, longSword, roundShield, kiteShield)
/// are those of the first saves and stay valid; a save without parts is
/// the design as it was made.
library;

import 'dart:convert' show base64Decode;
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:engine3d/engine3d.dart';

import 'body.dart'
    show HandShape, cupInside, facetBindJoints, fistGrip, swordSlant;
import 'character.dart';
import 'clear.dart';
import 'paint_marks.dart';
import 'painter.dart' show mixColor;
import 'presets.dart' show juno;
import 'spec.dart';
import 'weapon_tiles.g.dart';

part 'weapons_brush.dart';
part 'weapons_stick.dart';
part 'weapons_colours.dart';
part 'weapons_finish.dart';
part 'weapons_gun.dart';
part 'weapons_gun_shot.dart';
part 'weapons_hilts.dart';
part 'weapons_mesh.dart';
part 'weapons_parts.dart';
part 'weapons_shields.dart';
part 'weapons_shields_more.dart';
part 'weapons_swords.dart';
part 'weapons_vape.dart';
part 'weapons_zones.dart';

/// Where a weapon goes on the figure.
enum WeaponCarry { rightHand, leftForearm }

/// What a weapon is: a sword (held in the fist) or a shield (on the fore
/// arm), or a vape wand (held in the fist like a sword: weapons_vape.dart).
/// (A club like the glass paddle is held as a sword.) A paintbrush is
/// held in the fist too, from a hand brush to a staff (weapons_brush.dart);
/// a gun by its grip (weapons_gun.dart).
enum WeaponKind { sword, shield, vape, brush, stick, gun }

/// One colourway: [main] and [second] are the blade's edge and core, or
/// a shield's two fields; [metal] the guard, pommel, rim and boss; [wrap]
/// the grip or the arm strap; [gem] the jewel.
class WeaponColors {
  const WeaponColors(
    this.id,
    this.label, {
    required this.main,
    required this.second,
    required this.metal,
    required this.wrap,
    required this.gem,
    this.custom = const [],
  });
  final String id, label;
  final int main, second, metal, wrap, gem;

  /// A design's own colours (its zones'), drawn in the page slots from
  /// [_customBase].
  final List<int> custom;
}

/// One design: its id (saved in files: never change one), name, where it
/// is carried and its colourways. [settles]: a tall shield, which hangs
/// point down and turns less out to the side (it would lean).
class WeaponType {
  const WeaponType(
    this.id,
    this.label,
    this.carry,
    this.colourways, {
    this.settles = false,
    this.vape = false,
    this.brush = false,
    this.stick = false,
    this.gun = false,
  });
  final String id, label;
  final WeaponCarry carry;
  final bool settles;

  /// A vape wand (held like a sword, made of its own parts).
  final bool vape;

  /// A paintbrush (held like a sword, made of its own parts).
  final bool brush;

  /// A walking stick (held by its handle, made of its own parts).
  final bool stick;

  /// A gun (held by its grip, made of its own parts).
  final bool gun;

  /// The first is the default.
  final List<WeaponColors> colourways;

  WeaponKind get kind => vape
      ? WeaponKind.vape
      : brush
      ? WeaponKind.brush
      : stick
      ? WeaponKind.stick
      : gun
      ? WeaponKind.gun
      : carry == WeaponCarry.rightHand
      ? WeaponKind.sword
      : WeaponKind.shield;

  WeaponColors colourway(String? id) =>
      colourways.firstWhere((c) => c.id == id, orElse: () => colourways.first);
}

/// Every design: the swords, then the shields, then the vape wands, then
/// the paintbrushes.
const weaponTypes = <WeaponType>[
  ..._classicSwords,
  ..._swordDesigns,
  ..._classicShields,
  ..._shieldDesigns,
  ..._vapeDesigns,
  ..._brushDesigns,
  ..._stickDesigns,
  ..._gunDesigns,
];

WeaponType? weaponType(String? id) {
  for (final t in weaponTypes) {
    if (t.id == id) return t;
  }
  return null;
}

/// The designs of one kind, in the registry's order.
List<WeaponType> weaponTypesOf(WeaponKind kind) => [
  for (final t in weaponTypes)
    if (t.kind == kind) t,
];

/// A weapon as saved: its type (the design it started from, whose
/// colourways it wears) and colourway ids, the name it was saved under
/// (empty: one of the built-ins), and the parts and options changed from
/// that design's ([parts]: slot name to part id, the extras a list of
/// ids joined by commas; [options]: "slot.option" to its value). A file
/// without parts is the design as it was made. Kind [kind] in the Asset
/// Locker; a character carries its weapons in its own file.
class WeaponDesign {
  const WeaponDesign(
    this.type, [
    this.colourway = '',
    this.name = '',
    this.parts = const {},
    this.options = const {},
  ]);
  final String type, colourway, name;
  final Map<String, String> parts;
  final Map<String, double> options;

  static const kind = 'weapon';

  WeaponType? get weaponTypeOf => weaponType(type);

  /// Where it is carried (null: an unknown type).
  WeaponCarry? get carry => weaponTypeOf?.carry;

  /// Whether a part or an option differs from its type's.
  bool get custom => parts.isNotEmpty || options.isNotEmpty;

  /// Its name, or its type's and colourway's for a built-in.
  String get label {
    if (name.isNotEmpty) return name;
    final t = weaponTypeOf;
    if (t == null) return type;
    final base = '${t.colourway(colourway).label} ${t.label.toLowerCase()}';
    return custom ? '$base (remade)' : base;
  }

  /// The part at [slot] (its type's unless chosen; extras: [extrasOf]).
  /// A saved part that is no longer made reads as the type's own, as
  /// [normalized] builds it.
  WeaponPart? partAt(WeaponSlot slot) =>
      weaponPart(slot, parts[slot.name]) ??
      _deskPart(type, slot, parts[slot.name]) ??
      weaponPart(slot, _preset(type)?.parts[slot.name]);

  /// The extras on a shield, in the registry's order.
  List<WeaponPart> get extras {
    final ids =
        (parts[WeaponSlot.extras.name] ??
                _preset(type)?.parts[WeaponSlot.extras.name] ??
                '')
            .split(',');
    return [
      for (final p in weaponPartsOf(WeaponSlot.extras))
        if (ids.contains(p.id)) p,
    ];
  }

  /// The value of [option] of the part at [slot], as it is built.
  double option(WeaponSlot slot, WeaponOption option) {
    final key = '${slot.name}.${option.id}';
    final v = options[key] ?? _presetOption(slot, option);
    return option.clamp(v ?? option.value);
  }

  /// The type's own value for [option], if the part at [slot] is still
  /// the type's.
  double? _presetOption(WeaponSlot slot, WeaponOption option) {
    final pre = _preset(type);
    if (pre == null) return null;
    final key = '${slot.name}.${option.id}';
    if (slot == WeaponSlot.extras) {
      // (An extra the type has keeps the type's values.)
      final ids = (pre.parts[slot.name] ?? '').split(',');
      final owns = weaponPartsOf(slot)
          .any((p) => ids.contains(p.id) && p.options.contains(option));
      return owns ? pre.options[key] : null;
    }
    final mine = parts[slot.name];
    if (mine != null && mine != pre.parts[slot.name]) return null;
    return pre.options[key];
  }

  /// With [part] at its slot (an extra: switched on or off). The slot's
  /// options go back to the part's own.
  WeaponDesign withPart(WeaponPart part) {
    final slot = part.slot;
    final String id;
    if (slot == WeaponSlot.extras) {
      final on = {for (final e in extras) e.id};
      if (!on.remove(part.id)) on.add(part.id);
      id = [
        for (final p in weaponPartsOf(slot))
          if (on.contains(p.id)) p.id,
      ].join(',');
    } else {
      id = part.id;
    }
    return copyWith(
      parts: {...parts, slot.name: id},
      options: {
        for (final e in options.entries)
          if (slot == WeaponSlot.extras || !e.key.startsWith('${slot.name}.'))
            e.key: e.value,
      },
    ).normalized;
  }

  /// With [option] of the part at [slot] set to [value] (clamped).
  WeaponDesign withOption(WeaponSlot slot, WeaponOption option, double value) =>
      copyWith(options: {...options, '${slot.name}.${option.id}': value})
          .normalized;

  /// The design in its plain form: parts and options that are the
  /// type's dropped, unknown ones too, values clamped.
  WeaponDesign get normalized {
    final t = weaponTypeOf;
    final pre = _preset(type);
    if (t == null || pre == null) return this;
    final p = <String, String>{};
    for (final slot in weaponSlotsOf(t.kind)) {
      final id = parts[slot.name];
      if (id == null) continue;
      if (slot == WeaponSlot.extras) {
        final ids = id.split(',');
        final clean = [
          for (final e in weaponPartsOf(slot))
            if (ids.contains(e.id)) e.id,
        ].join(',');
        if (clean != (pre.parts[slot.name] ?? '')) p[slot.name] = clean;
      } else if (weaponPart(slot, id) != null && id != pre.parts[slot.name]) {
        p[slot.name] = id;
      }
    }
    final base = WeaponDesign(type, colourway, name, p);
    final opts = _upgraded(options);
    final o = <String, double>{};
    for (final slot in weaponSlotsOf(t.kind)) {
      final owners = slot == WeaponSlot.extras
          ? base.extras
          : [?base.partAt(slot)];
      for (final part in owners) {
        for (final opt in part.options) {
          final key = '${slot.name}.${opt.id}';
          final v = opts[key];
          if (v == null || !v.isFinite) continue;
          final c = (opt.clamp(v) * 1e4).round() / 1e4;
          final was = opt.clamp(base._presetOption(slot, opt) ?? opt.value);
          if ((c - was).abs() > 1e-6) o[key] = c;
        }
      }
    }
    // (The zones' materials and colours: weapons_zones.dart.)
    for (final e in opts.entries) {
      final z = _zoneValue(base, t.kind, e.key, e.value);
      if (z != null) o[e.key] = z;
    }
    return WeaponDesign(type, colourway, name, p, o);
  }

  WeaponDesign copyWith({
    String? type,
    String? colourway,
    String? name,
    Map<String, String>? parts,
    Map<String, double>? options,
  }) => WeaponDesign(
    type ?? this.type,
    colourway ?? this.colourway,
    name ?? this.name,
    parts ?? this.parts,
    options ?? this.options,
  );

  /// The design it started from, as it was made (its colourway and name
  /// kept).
  WeaponDesign get plain => WeaponDesign(type, colourway, name);

  Map<String, Object?> toJson() => {
    'kind': kind,
    'type': type,
    'colourway': colourway,
    if (name.isNotEmpty) 'name': name,
    if (parts.isNotEmpty) 'parts': {...parts},
    if (options.isNotEmpty) 'options': {...options},
  };

  /// Reads [toJson]'s map (null: not a weapon this kit knows).
  static WeaponDesign? fromJson(Object? j) {
    if (j is! Map) return null;
    if (j['kind'] != null && j['kind'] != kind) return null;
    final t = j['type'];
    if (t is! String || weaponType(t) == null) return null;
    final c = j['colourway'], n = j['name'];
    final p = j['parts'], o = j['options'];
    return WeaponDesign(
      t,
      c is String ? c : '',
      n is String ? n : '',
      {
        if (p is Map)
          for (final e in p.entries)
            if (e.key is String && e.value is String)
              e.key as String: e.value as String,
      },
      {
        if (o is Map)
          for (final e in o.entries)
            if (e.key is String && e.value is num)
              e.key as String: (e.value as num).toDouble(),
      },
    ).normalized;
  }

  @override
  bool operator ==(Object other) =>
      other is WeaponDesign &&
      other.type == type &&
      other.colourway == colourway &&
      other.name == name &&
      _sameMap(other.parts, parts) &&
      _sameMap(other.options, options);

  @override
  int get hashCode => Object.hash(
    type,
    colourway,
    name,
    Object.hashAllUnordered([
      for (final e in parts.entries) Object.hash(e.key, e.value),
    ]),
    Object.hashAllUnordered([
      for (final e in options.entries) Object.hash(e.key, e.value),
    ]),
  );
}

/// [o] with the options of older files in their new form: a rim's
/// "width" was how far in its inner edge lay (more was narrower); it is
/// now "band", how far in it reaches (more is wider).
Map<String, double> _upgraded(Map<String, double> o) {
  final old = o['rim.width'];
  if (old == null) return o;
  return {
    for (final e in o.entries)
      if (e.key != 'rim.width') e.key: e.value,
    'rim.band': o['rim.band'] ?? 1 - old,
  };
}

bool _sameMap<K, V>(Map<K, V> a, Map<K, V> b) {
  if (a.length != b.length) return false;
  for (final e in a.entries) {
    if (!b.containsKey(e.key) || b[e.key] != e.value) return false;
  }
  return true;
}

/// A built weapon: plain data (make it off the UI thread), drawn through
/// [instantiateWeapon]. Sizes are for a figure with Juno's hands;
/// [attachWeapon] scales it to the figure that carries it.
class WeaponModel {
  WeaponModel._(
    this.type,
    this.colors,
    this.mesh,
    this.page, {
    required this.settles,
    this.clear = const [],
    this.pieces = const [],
    this.slid = 0,
    Uint16List? trianglePieces,
  }) : trianglePieces = trianglePieces ?? Uint16List(0);
  final WeaponType type;
  final WeaponColors colors;
  final Mesh mesh;

  /// A tall shield: it hangs point down and turns less out to the side.
  final bool settles;

  /// Its see-through triangles (clear plastic, glass): ranges of
  /// [mesh]'s triangles (start, count) and their kind, after the solid
  /// ones.
  final List<(int, int, ClearKind)> clear;

  /// The page ([pageW] x [pageH], ARGB): the colours in columns and the
  /// finishes' swatches on the left half, the painted face on the right.
  final Uint32List page;
  static const pageW = 512, pageH = 512;

  int get triangleCount => mesh.indices.length ~/ 3;

  /// What it is made of, piece by piece (each prism, rod, jewel or stud,
  /// and each part's loose faces), and the piece of each of [mesh]'s
  /// triangles: what the fit checks measure.
  final List<WeaponPiece> pieces;
  final Uint16List trianglePieces;

  /// How much further up its body a very long vape wand is held (metres):
  /// its mouthpiece is that much nearer the hand than the wand is long.
  final double slid;
}

/// One piece of a built weapon ([WeaponModel.pieces]): the slot of the
/// part it belongs to (null: a shield's strap), what of that part
/// ('band', 'studs', an extra's id; empty: the part itself) and what
/// it was built as ('prism', 'rod', 'jewel', 'stud', 'faces').
class WeaponPiece {
  const WeaponPiece._(this.slot, this.role, this.kind);
  final WeaponSlot? slot;
  final String role, kind;

  @override
  String toString() =>
      '${slot?.name ?? 'strap'}${role.isEmpty ? '' : '.$role'}:$kind';
}

/// Null for a type that does not exist.
WeaponModel? buildWeaponModel(WeaponDesign d) {
  final type = weaponType(d.type);
  if (type == null) return null;
  return _buildModel(type, d.normalized);
}

/// [n] (normalized) built as a [type].
WeaponModel _buildModel(WeaponType type, WeaponDesign n) {
  final colors = type.colourway(n.colourway);
  final zones = _zoneBuild(n, colors);
  final b = _Builder()
    ..design = n
    ..zones = zones.remap;
  final (paint, settles, built) = _buildKind(type.kind, b, n, colors);
  // (The painted face is the blade's or the shield's face's: their
  // zones' colours are its colours.)
  final paintColors = _withColours(
    built,
    zones.colours[_paintKey(type.kind)],
    zones.custom,
  );
  final mesh = b.build();
  // (A paintbrush: what it paints with, for whoever holds this mesh.)
  if (type.kind == WeaponKind.brush) _brushMeshes[mesh] = brushInfo(n)!;
  // (A gun: how it shoots, for the moves that hold it.)
  if (type.kind == WeaponKind.gun) _gunMeshes[mesh] = gunInfo(n)!;
  // (A walking stick: where its foot is.)
  if (type.kind == WeaponKind.stick) _stickMeshes[mesh] = stickInfo(n)!;
  final pageColors = _withColours(built, null, zones.custom);
  final page = _page(
    pageColors,
    paint,
    type.kind == WeaponKind.shield ? b.body : null,
    paintColors,
    b.glass,
  );
  b.gun.paint(page, pageColors);
  return WeaponModel._(
    type,
    colors,
    mesh,
    page,
    settles: settles,
    clear: b.clearRanges,
    pieces: List.unmodifiable(b.pieces),
    trianglePieces: b.trianglePieces,
    slid: b.slid,
  );
}

/// Builds [d] as its kind of weapon.
(_Paint?, bool, WeaponColors) _buildKind(
  WeaponKind kind,
  _Builder b,
  WeaponDesign d,
  WeaponColors colors,
) => switch (kind) {
  WeaponKind.sword => _buildSword(b, d, colors),
  WeaponKind.shield => _buildShield(b, d, colors),
  WeaponKind.vape => _buildVape(b, d, colors),
  WeaponKind.brush => _buildBrush(b, d, colors),
  WeaponKind.stick => _buildStick(b, d, colors),
  WeaponKind.gun => _buildGun(b, d, colors),
};

/// The part whose zones' colours the painted face is painted in.
String _paintKey(WeaponKind kind) => switch (kind) {
  WeaponKind.sword => 'blade',
  WeaponKind.shield => 'face',
  WeaponKind.vape => 'body',
  WeaponKind.brush => 'paint',
  WeaponKind.stick => 'shaft',
  WeaponKind.gun => 'gunBody',
};

/// A weapon in a scene: [node] goes on a figure with [attachWeapon] (or
/// anywhere, to show it alone).
class Weapon {
  Weapon._(this.model, this.node, this._page);
  final WeaponModel model;
  final Node node;
  final ui.Image _page;
  Node? _host;
  FacetCharacter? _on;
  Vector3 _rest = Vector3.zero();
  double _roll = 0, _turn = 0;

  /// Takes it off the figure it is on.
  void detach() {
    _host?.children.remove(node);
    _host = null;
    _on?.posed.remove(_settle);
    _on = null;
  }

  /// A shield is strapped to the fore arm: its face looks out from the
  /// outside of the fore arm (the back of the hand's side) whatever the
  /// arm does, as a real one does: out at the side with the arm down, to
  /// the front with the fore arm raised across the chest (the guard). It
  /// only turns on its straps (about its face's normal) so it stays the
  /// right way up: a tall one's point hangs down.
  void _settle(Map<Node, Matrix4> worlds) {
    final w = worlds[_host];
    if (w == null) return;
    final r = w.getRotation().transposed();
    // (Round the fore arm, y: the face's normal is (cos a, 0, -sin a);
    // 0 is the fore arm's outside.)
    final roll = Quaternion.axisAngle(Vector3(0, 1, 0), _roll);
    node.position = roll.rotated(_rest);
    // World up in the rolled shield's axes: it turns on its strap to
    // that (a painted face the right way up; a point hanging down).
    final up = roll.asRotationMatrix().transposed().transform(
      r.transform(Vector3(0, 1, 0)),
    );
    if (up.y * up.y + up.z * up.z > 0.04) _turn = math.atan2(up.z, up.y);
    node.rotation = roll * Quaternion.axisAngle(Vector3(1, 0, 0), _turn);
  }

  void dispose() {
    detach();
    releaseImage(_page);
  }
}

/// [model] ready to draw: lit by its own painted light unless [lit] asks
/// for the scene's (a preview under a lighting look).
Future<Weapon> instantiateWeapon(WeaponModel model, {bool lit = false}) async {
  final page = await imageFromArgb(
    model.page,
    WeaponModel.pageW,
    WeaponModel.pageH,
  );
  final solid = Surface(texture: page, lit: lit, name: 'weapon');
  final clear = model.clear;
  return Weapon._(
    model,
    Node(
        name: 'weapon ${model.type.id}',
        mesh: model.mesh,
        material: solid,
        // (A shield lies on the arm: it must not sink into it in the sort.)
        depthBias: model.type.carry == WeaponCarry.leftForearm ? 0.03 : 0,
        // (Sorted truly with itself and with the figure that holds it:
        // its layers stand a few mm apart, each gap decides.)
        sortGroup: facetSortGroup,
        sortSlack: weaponSortSlack,
      )
      ..parts = clear.isEmpty
          ? null
          : [
              (0, clear.first.$1, solid),
              for (final (start, count, kind) in clear)
                (
                  start,
                  count,
                  // (Its far side shows through its near one.)
                  Surface(
                    texture: page,
                    lit: false,
                    doubleSided: true,
                    clear: kind.look,
                    name: 'weapon ${kind.name}',
                  ),
                ),
            ],
    page,
  );
}

/// Gaps between a weapon's layers that still decide the draw order (see
/// `Node.sortSlack`; docs/MODEL_RULES.md).
const weaponSortSlack = 0.0005;

/// How much bigger or smaller [s]'s weapons are than Juno's (by hand).
double weaponScale(FacetSpec s) => (s.handW / 0.105).clamp(0.7, 1.2);

/// How much bigger or smaller [s]'s shield is than Juno's: by the fore
/// arm it is strapped to (its length, and its girth for the straps).
double shieldScale(FacetSpec s) =>
    (s.foreArm / juno.foreArm).clamp(0.65, 1.25).toDouble();

/// The fore arm's half thickness out to the side half way down it.
double foreArmRadius(FacetSpec s) {
  final rings = [
    for (final r in s.arm)
      if (r.t >= 1 && r.t <= 2) r,
  ];
  if (rings.isEmpty) return _armR;
  var best = rings.first;
  for (final r in rings) {
    if ((r.t - 1.5).abs() < (best.t - 1.5).abs()) best = r;
  }
  return best.rx;
}

/// The shape a hand takes to hold a [kind] of thing: a fist; a cup round a
/// vape wand (so it shows); a gun with a finger on its trigger.
HandShape handFor(WeaponKind? kind) => switch (kind) {
  null => HandShape.open,
  WeaponKind.vape => HandShape.cup,
  WeaponKind.gun => HandShape.trigger,
  _ => HandShape.fist,
};

/// The size a [kind] of thing is held at in [s]'s fist: as big as the hand
/// ([weaponScale]); a walking stick is cut to its owner's height besides
/// (its length runs along y).
Vector3 heldScale(FacetSpec s, WeaponKind kind) {
  final k = weaponScale(s);
  if (kind != WeaponKind.stick) return Vector3.all(k);
  return Vector3(
    k,
    (s.hipsY / FacetCharacter.liftRef).clamp(k * 0.45, k * 1.4),
    k,
  );
}

/// How far a sword's grip leans in the fist, towards the finger tips
/// (radians, about the hand's x): a real fist closes on a grip across the
/// palm at a slant, so the blade stands forward of square to the fore
/// arm and a move needs less wrist to raise it.
const swordSeat = swordSlant;

/// Where a held sword's grip sits on its hand joint (`handR`, or `handL`
/// when [left]), from the joint, bind pose: the middle of the fist.
Vector3 swordGripOffset(FacetSpec s, {bool left = false}) =>
    fistGrip(s, left ? 1 : -1) - facetBindJoints(s)[left ? 'handL' : 'handR']!;

/// The hands [cupRest] seats a thing for: as long for their width as the
/// slimmest and the broadest figures' (gear is made for a hand 10.5 cm
/// wide, [weaponScale]).
const _cupHands = [1.18 * 0.105, 1.76 * 0.105];

/// Where a thing held in the cup hand (`HandShape.cup`), running straight
/// along its C, comes to rest: [section] is its outline seen along the C
/// (x out of the palm, y up to the wrist, metres for a hand 10.5 cm wide),
/// and what is given back is how far it goes from the point a fist closes
/// round (`fistGrip`; the `grip_R` node): down and in until it lies on two
/// of the C's faces (the palm, the fingers, the tips: `cupInside`) and
/// stands through none of them, on any figure's hand.
(double, double) cupRest(Iterable<(double, double)> section) {
  if (section.isEmpty) return (0, 0);
  // Each face of the C: how far the thing must go off it.
  final off = [
    for (final len in _cupHands)
      for (final (nx, ny, c) in cupInside(len, 0.105))
        (
          nx,
          ny,
          c - section.map((p) => nx * p.$1 + ny * p.$2).reduce(math.min),
        ),
  ];
  // (the lowest and furthest in of the places where it lies on two)
  var least = double.infinity;
  var at = (0.0, 0.0);
  for (final (i, (ax, ay, ac)) in off.indexed) {
    for (final (bx, by, bc) in off.skip(i + 1)) {
      final det = ax * by - ay * bx;
      if (det.abs() < 1e-3) continue;
      final x = (ac * by - ay * bc) / det, y = (ax * bc - ac * bx) / det;
      if (off.any((o) => o.$1 * x + o.$2 * y < o.$3 - 1e-6)) continue;
      final cost = 0.8 * x + 0.6 * y;
      if (cost < least) (least, at) = (cost, (x, y));
    }
  }
  return at;
}

/// [cupRest] for a thing that may stand up beside the wrist ([beside]: its
/// outline there): [armSide] is how far out of the palm the arm reaches at
/// a height. Given back with how much further out than at rest it goes to
/// stay off the arm (0: it does not reach it): out over the finger tips,
/// still down on them.
(double, double, double) cupRestOff(
  List<(double, double)> section,
  List<(double, double)> beside,
  double Function(double y) armSide,
) {
  final (x0, y0) = cupRest(section);
  if (section.isEmpty) return (0, 0, 0);
  final faces = [
    for (final len in _cupHands)
      for (final (nx, ny, c) in cupInside(len, 0.105))
        (
          nx,
          ny,
          c - section.map((p) => nx * p.$1 + ny * p.$2).reduce(math.min),
        ),
  ];
  for (var out = 0.0; ; out += 0.0005) {
    final x = x0 + out;
    var y = double.negativeInfinity;
    for (final (nx, ny, c) in faces) {
      if (ny > 1e-3) y = math.max(y, (c - nx * x) / ny);
    }
    if (out == 0) y = y0;
    if (out > 0.12 || beside.every((p) => p.$1 + x >= armSide(p.$2 + y))) {
      return (x, y, out);
    }
  }
}

/// Where a shield's strap sits on `lowerArmL`, from the joint, bind pose:
/// half way down the fore arm, its back on the arm's outside (the arm
/// runs through (-_armR, 0, 0) of its mesh).
Vector3 shieldStrapOffset(FacetSpec s) {
  final out =
      math.max(foreArmRadius(s), _armR * 0.7) + _armR * 0.25 * shieldScale(s);
  return Vector3(out, -s.foreArm * 0.52, 0);
}

/// Puts [w] on [c]: a sword in the right fist (the figure built with
/// `FacetModel.holding(right: true)`), a shield on the left fore arm,
/// turned to each pose as [c] animates. With [left], a sword goes in the
/// left fist instead (dual wield: `holding(left: true)`), at `grip_L`.
void attachWeapon(FacetCharacter c, Weapon w, {bool left = false}) {
  w.detach();
  final s = c.model.spec;
  final String joint;
  switch (w.model.type.carry) {
    case WeaponCarry.rightHand:
      joint = left ? 'handL' : 'handR';
      w.node.position = swordGripOffset(s, left: left);
    case WeaponCarry.leftForearm:
      joint = 'lowerArmL';
  }
  final host = c.joints[joint]!;
  host.children.add(w.node);
  w._host = host;
  if (w.model.type.carry == WeaponCarry.rightHand) {
    w.node.scale = heldScale(s, w.model.type.kind);
    w.node.rotation = Quaternion.axisAngle(Vector3(1, 0, 0), swordSeat);
  } else {
    // Strapped half way down the fore arm, sized to it.
    w.node.scale = Vector3.all(shieldScale(s));
    w.node.position = shieldStrapOffset(s);
    w.node.rotation = Quaternion.identity();
    w._rest = w.node.position.clone();
    w._roll = 0;
    w._turn = 0;
    w._on = c;
    c.posed.add(w._settle);
  }
}
