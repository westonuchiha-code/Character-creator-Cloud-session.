/// Battle damage: the car's outer parts (bumpers, bonnet, boot, doors,
/// wings, windows, lamps, a fitted exhaust) each in four stages, good, beat up, damaged and
/// wrecked, set one by one (`CarDesign.damage`). Every stage of every part
/// is made from the undamaged car's own pieces, on every body and with
/// whatever kit it wears: the pieces cut finer where they bend, dented,
/// creased, crumpled, a bumper hanging off, a bonnet buckled up; glass
/// cracked or gone but for teeth in its frame; lamps cracked, then dark.
/// Scrapes and bare metal are painted on each stage's own page
/// (damage_paint.dart). The .glb carries every stage of every part, each
/// switched on its own (EXPORTS.md, Cars: Damage). Pure: no Flutter.
library;

import 'dart:math' as math;
import 'dart:typed_data';

import 'package:engine3d/engine3d.dart' show Mesh, Vector3;

import '../bodies/bodies.dart';
import '../design.dart';
import '../model.dart';
import '../paint/page.dart' show Atlas, pageTexels;
import '../parts/engine.dart' show EngineSpec;
import '../parts/aero.dart' show RoofRack;
import '../parts/wipers.dart' show ScreenPane;
import '../parts/armour.dart'
    show
        armourPartOf,
        armourPartsFor,
        armourRamPart,
        armourRearPart,
        armourScreenPart,
        armourSidePart,
        isArmour,
        isWholeArmour;
import '../parts/bed_gear.dart' show hasBedTop;
import '../parts/extras.dart' show hasRoofGear;
import '../parts/kit.dart' show KitSpec;
import '../parts/shell_cuts.dart'
    show
        BubblePlace,
        CarTop,
        bubblePlaceOf,
        hasRoofWindows,
        hasShellTop,
        roofWindowsPart,
        shellTopPart;
import '../parts/shell_cuts_build.dart' show isShellTopGear;
import '../parts/service.dart' show RoofSign;
import '../parts/theatre.dart' show Decor, SignTopper;
import '../parts/shop_box.dart' show hasShopBox, isShopBoxPiece, shopBoxPart;
import '../parts/derby.dart' show NumberBoard, isDerby;
import '../parts/weapons.dart' show isWeapon, weaponDamageParts, weaponPartOf;
import 'damage_shape.dart';

/// How damaged a part is.
enum DamageStage {
  good('Good'),
  beatUp('Beat up'),
  damaged('Damaged'),
  wrecked('Wrecked');

  const DamageStage(this.label);
  final String label;

  /// The stage called [name] (good if none is).
  static DamageStage of(String? name) =>
      values.firstWhere((s) => s.name == name, orElse: () => good);
}

/// What a part is, for how it takes damage.
enum DamageKind {
  bumperFront,
  bumperRear,
  bonnet,
  boot,
  door,
  wingFront,
  wingRear,
  glass,
  headlight,
  taillight,
  exhaust,

  /// What stands on the roof for show (parts/extras.dart).
  roofGear,

  /// What stands on the bed, or a car's back (parts/bed_gear.dart).
  bedGear,

  /// A weapon (parts/weapons.dart).
  weapon,

  /// The roof's own skin, its scoop and what is let into the pillars.
  roof,

  /// The body's sides and pillars (what is not a door, a wing or a lid).
  shell,

  /// The sill under a door, with its skirt.
  sill,

  /// The panels behind the bumpers.
  panelFront,
  panelRear,

  /// A pickup's bed floor, its guard and the lid in it.
  bed,

  /// Armour not on a door or the bonnet: a guard before a window, the
  /// front ram (parts/armour.dart).
  armour,
}

/// A part that takes damage: its id (the .glb's and the design's), its
/// name, what it is and the creator's camera view for it.
class DamagePart {
  const DamagePart(this.id, this.label, this.kind, this.view);
  final String id, label;
  final DamageKind kind;
  final String view;

  /// The part with the id [id] (null: no such part on any body).
  static DamagePart? of(String id) {
    final p = id.split('.');
    String side(String s) => s == 'right' ? 'right' : 'left';
    String sideView(String s) => s == 'right' ? 'side' : 'sideLeft';
    switch (p.first) {
      case 'bumper' when p.length == 2:
        return p[1] == 'front'
            ? DamagePart(id, 'Front bumper', DamageKind.bumperFront, 'front')
            : DamagePart(id, 'Rear bumper', DamageKind.bumperRear, 'back');
      case 'bonnet' when p.length == 1:
        return DamagePart(
          id,
          'Bonnet or front panel',
          DamageKind.bonnet,
          'full',
        );
      case 'boot' when p.length == 1:
        return DamagePart(
          id,
          'Boot, hatch or tailgate',
          DamageKind.boot,
          'back',
        );
      case 'door':
        final s = p.last;
        final where = p.length == 3 ? '${_cap(p[1])} ${side(s)}' : _cap(s);
        return DamagePart(id, '$where door', DamageKind.door, sideView(s));
      case 'wing' when p.length == 3:
        final front = p[1] == 'front';
        return DamagePart(
          id,
          '${_cap(p[1])} ${side(p[2])} wing',
          front ? DamageKind.wingFront : DamageKind.wingRear,
          sideView(p[2]),
        );
      case 'windscreen':
        return DamagePart(id, 'Windscreen', DamageKind.glass, 'front');
      case 'window':
        if (p.length == 2 && p[1] == 'rear') {
          return DamagePart(id, 'Rear window', DamageKind.glass, 'back');
        }
        if (id == roofWindowsPart) {
          return DamagePart(id, 'Roof windows', DamageKind.glass, 'full');
        }
        if (p.length >= 3 && p[1] == 'door') {
          final s = p.last;
          final where = p.length == 4 ? '${_cap(p[2])} ${side(s)}' : _cap(s);
          return DamagePart(
            id,
            '$where door window',
            DamageKind.glass,
            sideView(s),
          );
        }
        if (p.length == 3 && p[1] == 'quarter') {
          return DamagePart(
            id,
            '${_cap(p[2])} side window',
            DamageKind.glass,
            sideView(p[2]),
          );
        }
      case 'roof' when p.length == 1:
        return DamagePart(id, 'Roof', DamageKind.roof, 'full');
      case 'shell' when p.length == 1:
        return DamagePart(
          id,
          'Body sides and pillars',
          DamageKind.shell,
          'full',
        );
      case 'sill' when p.length == 2:
        return DamagePart(
          id,
          '${_cap(p[1])} sill and skirt',
          DamageKind.sill,
          sideView(p[1]),
        );
      case 'panel' when p.length == 2:
        return p[1] == 'front'
            ? DamagePart(id, 'Front panel', DamageKind.panelFront, 'front')
            : DamagePart(id, 'Rear panel', DamageKind.panelRear, 'back');
      case 'bed' when p.length == 1:
        return DamagePart(id, 'Truck bed', DamageKind.bed, 'back');
      case 'exhaust' when p.length == 1:
        return DamagePart(id, 'Exhaust', DamageKind.exhaust, 'back');
      case 'roofGear' when p.length == 1:
        return DamagePart(id, 'Roof parts', DamageKind.roofGear, 'full');
      case 'bedTop' when p.length == 1:
        return DamagePart(id, 'Bed parts', DamageKind.bedGear, 'back');
      case shopBoxPart when p.length == 1:
        return DamagePart(id, 'Shop box', DamageKind.bedGear, 'back');
      case shellTopPart when p.length == 1:
        return DamagePart(id, 'Top', DamageKind.bedGear, 'full');
      case 'weapon' when p.length == 2:
        return p[1] == 'roof'
            ? DamagePart(id, 'Roof weapon', DamageKind.weapon, 'full')
            : DamagePart(id, 'Bonnet weapon', DamageKind.weapon, 'front');
      case 'weapon' when p.length == 3:
        return DamagePart(
          id,
          '${_cap(p[2])} side weapon',
          DamageKind.weapon,
          sideView(p[2]),
        );
      case armourRamPart when p.length == 1:
        return DamagePart(id, 'Front ram', DamageKind.armour, 'front');
      case 'guard':
        if (id == armourScreenPart) {
          return DamagePart(
            id,
            'Windscreen armour',
            DamageKind.armour,
            'front',
          );
        }
        if (id == armourRearPart) {
          return DamagePart(
            id,
            'Rear window armour',
            DamageKind.armour,
            'back',
          );
        }
        if (p.length == 3 && id.startsWith('$armourSidePart.')) {
          return DamagePart(
            id,
            '${_cap(p[2])} side window armour',
            DamageKind.armour,
            sideView(p[2]),
          );
        }
      case 'headlight' when p.length == 2:
        return DamagePart(
          id,
          '${_cap(p[1])} headlight',
          DamageKind.headlight,
          'front',
        );
      case 'taillight' when p.length == 2:
        return DamagePart(
          id,
          '${_cap(p[1])} tail light',
          DamageKind.taillight,
          'back',
        );
    }
    return null;
  }
}

String _cap(String s) => s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);

/// The order the parts are listed in (the creator's rows, the file's
/// list).
int _rank(String id) {
  const order = [
    'bumper.front',
    'panel.front',
    'bonnet',
    'wing.front',
    'door',
    'sill',
    'wing.rear',
    'shell',
    'roof',
    'bed',
    'boot',
    'panel.rear',
    'bumper.rear',
    'exhaust',
    'roofGear',
    'bedTop',
    shopBoxPart,
    shellTopPart,
    'weapon.roof',
    'weapon.bonnet',
    'weapon.side',
    'windscreen',
    'window.door',
    'window.quarter',
    'window.rear',
    roofWindowsPart,
    'headlight',
    'taillight',
    armourRamPart,
    'guard',
  ];
  for (final (i, o) in order.indexed) {
    if (id == o || id.startsWith('$o.')) return i;
  }
  return order.length;
}

int _byRank(String a, String b) {
  final r = _rank(a).compareTo(_rank(b));
  if (r != 0) return r;
  // (Front before rear, right before left.)
  int k(String s) =>
      (s.contains('.rear.') ? 2 : 0) + (s.endsWith('.left') ? 1 : 0);
  final s = k(a).compareTo(k(b));
  return s != 0 ? s : a.compareTo(b);
}

/// The bodies whose cab sits over the front wheels (no bonnet).
const _cabOvers = {'keiTruck', 'keiVan'};

/// The damage part [p] belongs to on the body [body] (null: none: the
/// underside, the wheels, the cabin...).
String? damagePartOf(CarPiece p, String body) {
  // (A piece that says its own: half of one cut in two, a stage's copy.)
  if (p.damagePart case final part?) return part;
  // (Armour, whatever it is drawn from.)
  if (isArmour(p.name)) return armourPartOf(p);
  // (A billboard nose's words: drawn from the cabin's page, moved with
  // the board they are on.)
  if (p.name == 'chin.words') return 'bumper.front';
  // (A weapon, whatever it stands on.)
  if (isWeapon(p.name)) return weaponPartOf(p.name);
  // (A door's wind deflector: with its door.)
  if (p.name.startsWith('visor.') && (p.mover?.startsWith('door.') ?? false)) {
    return p.mover;
  }
  // (What stands on the roof for show, whatever it is drawn from.)
  if (isRoofGear(p.name) || _onRoof(p.name)) return 'roofGear';
  // (What stands on the bed or the back, whatever it is drawn from.)
  if (isBedGear(p.name)) return 'bedTop';
  // (The shop box: its walls, hatch, awning and doors.)
  if (isShopBoxPiece(p.name)) return shopBoxPart;
  // (A pop-up top or a high roof, whatever it is drawn from.)
  if (isShellTopGear(p.name)) return shellTopPart;
  // (Roof windows and their rubber; a panel van's bubbles, with the side
  // they are on.)
  if (p.name == 'glass.roof' || p.name == 'glass.roof.seal') {
    return roofWindowsPart;
  }
  if (p.name.startsWith('bubble.')) {
    final s = p.name.contains('.right') ? 'right' : 'left';
    return switch (bubblePlaceOf(body)) {
      BubblePlace.panel => 'wing.rear.$s',
      BubblePlace.back => 'window.rear',
      BubblePlace.quarter => 'window.quarter.$s',
    };
  }
  // (A painted panel on the side: with the door or the side it hangs on,
  // moved as a board of its own.)
  if (p.name.startsWith('art.')) {
    final mover = p.mover;
    if (mover != null && mover.startsWith('door.')) return mover;
    return 'wing.rear.${_sideOf(p)}';
  }
  if (p.wheel || p.cabin || p.engine || p.bay || p.ground || p.picture) {
    return null;
  }
  // (Any other part drawn from a picture of its own: the load, the top's
  // lining.)
  if (p.room != null) return null;
  final n = p.name;
  for (final s in const ['right', 'left']) {
    if (n == 'light.head.$s' ||
        n.startsWith('light.head.$s.') ||
        n == 'lens.head.$s' ||
        n == 'lamp.head.$s' ||
        n == 'cover.head.$s' ||
        n == 'brow.$s' ||
        n == 'pod.$s' ||
        n == 'lid.head.$s' ||
        n == 'lid.head.$s.under' ||
        n == 'lid.head.$s.box' ||
        n == 'grille.vent.$s' ||
        n == 'eyelid.$s') {
      return 'headlight.$s';
    }
    if (n == 'light.tail.$s' ||
        n.startsWith('light.tail.$s.') ||
        n == 'lens.tail.$s' ||
        n == 'lamp.tail.$s') {
      return 'taillight.$s';
    }
  }
  // (The exhaust: the stock pipe, tips, side pipes, tall pipes.)
  if (n == 'exhaust') return 'exhaust';
  if (n == 'glass.windscreen' ||
      n == 'sticker.banner' ||
      n.startsWith('wiper.')) {
    return 'windscreen';
  }
  // (The washers' nozzles: on the bonnet, or the panel under the glass.)
  if (n.startsWith('washer.')) return 'bonnet';
  if (n == 'glass.hatch' || n == 'glass.back' || n == 'sticker.rear') {
    return 'window.rear';
  }
  if (n.startsWith('glass.door.')) {
    // (A gullwing door's pane in the roof is its window's too.)
    final rest = n.substring('glass.door.'.length);
    return 'window.door.${rest.endsWith('.roof') ? rest.substring(0, rest.length - 5) : rest}';
  }
  if (n.startsWith('glass.quarter.')) {
    final s = n.split('.')[2];
    return 'window.quarter.$s';
  }
  if (n.startsWith('sticker.window.')) {
    final mover = p.mover;
    return mover != null && mover.startsWith('window.door.')
        ? mover
        : mover != null && mover.startsWith('door.')
        ? 'window.$mover'
        : 'window.quarter.${n.split('.').last}';
  }
  // (A twin rear door is the rear lid it was made of.)
  final mover = switch (p.mover) {
    final m? when m.contains('.twin.') => m.substring(0, m.indexOf('.twin.')),
    final m => m,
  };
  if (mover != null && mover.startsWith('door.')) return mover;
  if (mover == 'bonnet') return 'bonnet';
  // (A cab-over has no bonnet: its nose panel, with the grille on it, is
  // the panel a front hit dents.)
  if ((n == 'panel.front' || n == 'grille' || n.startsWith('grille.')) &&
      _cabOvers.contains(body)) {
    return 'bonnet';
  }
  if (mover == 'hatch' || (mover == 'engineCover' && body != 'keiTruck')) {
    return 'boot';
  }
  if (n == 'hatch' || n == 'tailgate' || n == 'bootLid' || n == 'deck') {
    return 'boot';
  }
  // (Louvres over a cab's back window, not on a lid, a guard frame behind
  // the cab, an aerial on its pillar: with the roof over them.)
  if ((n == 'louvres' && mover == null) ||
      n.startsWith('guard.cab') ||
      n == 'aerial') {
    return 'roof';
  }
  if (n == 'roof' ||
      n == 'roof.scoop' ||
      n == 'top.header' ||
      n == 'top.folded' ||
      n.startsWith('top.pillar.') ||
      n.startsWith('top.roof.')) {
    return 'roof';
  }
  if (n == 'body') return 'shell';
  if (n == 'snorkel') return 'wing.front.${_sideOf(p)}';
  if (n.startsWith('louvres.side.')) return 'wing.rear.${_sideOf(p)}';
  if (n == 'bed' || n == 'bed.guard' || n == 'engineCover') return 'bed';
  // (A light bar's or a beacon's lamps on the nose: with the panel they
  // are on.)
  if (n == 'panel.front' ||
      n == 'grille' ||
      n.startsWith('grille.') ||
      ((n.startsWith('light.beacon') || n.startsWith('lamp.beacon')) &&
          n.endsWith('.front'))) {
    return _cabOvers.contains(body) ? 'bonnet' : 'panel.front';
  }
  if (n == 'panel.rear') return 'panel.rear';
  // (A wing on a bed's rails: with the tailgate under it.)
  if (n.startsWith('rearWing.show')) return 'boot';
  if (n.startsWith('rearWing') || n == 'louvres') {
    // (With the tail it stands on or over; a pickup's stands on its cab's
    // roof, and is a part of the tail all the same: a wing has no stages
    // of its own.)
    return 'boot';
  }
  // (Vents in a cab-over's nose panel: with it.)
  if (n == 'bonnet.addon' && _cabOvers.contains(body)) return 'bonnet';
  const front = {
    'bullbar',
    'pushbar',
    'splitter',
    'splitter.rods',
    'lip.front',
    'winch',
    'hook',
    'pods',
    'light.pods',
    'fog.right',
    'fog.left',
    'light.fog.right',
    'light.fog.left',
    'plate.front',
    'lamp.corner.right',
    'lamp.corner.left',
    'light.corner.right',
    'light.corner.left',
    // (What is hung on the nose: with the bumper it hangs from.)
    'chin',
    'chin.rods',
    'chin.dark',
    'chin.tusks',
    'canard.right',
    'canard.left',
    'cooler.oil',
    'cooler.show',
    'spare.nose',
    'spare.nose.post',
  };
  // (Show lamps on the nose: with the bumper under them.)
  if (n.startsWith('light.day.') ||
      n.startsWith('lamp.day.') ||
      n.startsWith('light.strip') ||
      n.startsWith('lamp.strip')) {
    return 'bumper.front';
  }
  if (n.startsWith('light.bar') ||
      n.startsWith('lamp.bar') ||
      n.startsWith('louvre.tail')) {
    return 'bumper.rear';
  }
  if (n == 'bumper.front' ||
      n.startsWith('bumper.front.') ||
      front.contains(n)) {
    return 'bumper.front';
  }
  if (n == 'bumper.rear' ||
      n.startsWith('bumper.rear.') ||
      n == 'diffuser' ||
      n == 'hitch' ||
      n == 'plate.rear') {
    return 'bumper.rear';
  }
  for (final s in const ['right', 'left']) {
    if (n == 'sill.$s' || n == 'skirt.$s' || n.startsWith('skirt.$s.')) {
      return 'sill.$s';
    }
    if (n == 'wing.$s' ||
        // (A mirror standing on the wing, not on a door: with the wing.)
        n == 'mirror.$s' ||
        n == 'flare.front.$s' ||
        n == 'flap.front.$s' ||
        n == 'moulding.front.$s' ||
        n == 'ribs.front.$s' ||
        n == 'apron.$s') {
      return 'wing.front.$s';
    }
    if (n == 'quarter.$s' ||
        n == 'flare.rear.$s' ||
        n == 'flap.rear.$s' ||
        n == 'moulding.rear.$s' ||
        n == 'ribs.rear.$s' ||
        n == 'bed.$s' ||
        // (An open top's ledge along the side's top: the quarter's.)
        n == 'top.ledge.$s') {
      return 'wing.rear.$s';
    }
  }
  return null;
}

/// Whether the piece [name] is one of what stands on the roof for show
/// (parts/roof_mods_build.dart).
bool isRoofGear(String name) =>
    name == 'roof.fins' ||
    name.startsWith('roof.cage') ||
    name.startsWith('roof.crown') ||
    name.startsWith('roof.ball') ||
    name.startsWith('roof.horn') ||
    name.startsWith('roof.poles') ||
    name.startsWith('roof.load') ||
    name.startsWith('visor.') ||
    name == 'light.sign.visor';

/// Whether the piece [name] is anything else that stands on the roof: a
/// rack and its lamps, a ladder, a sign, a light bar, a sign board, the
/// decorations.
bool _onRoof(String name) =>
    name.startsWith('roof.rack') ||
    name.startsWith('roof.ladder') ||
    name.startsWith('roof.sign') ||
    name == 'light.roof' ||
    name == 'light.sign' ||
    name.startsWith('sign.') ||
    name.startsWith('decor.') ||
    ((name.startsWith('light.beacon') || name.startsWith('lamp.beacon')) &&
        !name.endsWith('.front'));

/// Whether [d] has anything standing on its roof to damage.
bool hasRoofParts(CarDesign d) =>
    hasRoofGear(d) ||
    NumberBoard.of(d) != NumberBoard.none ||
    RoofRack.of(d) != RoofRack.none ||
    RoofSign.of(d) != RoofSign.none ||
    SignTopper.of(d) != SignTopper.none ||
    Decor.of(d) != Decor.none;

/// The side a piece is on, by where it is.
String _sideOf(CarPiece p) {
  final b = p.mesh.bounds;
  return b[2] + b[5] + 2 * p.position.z >= 0 ? 'right' : 'left';
}

/// Whether the piece [name] hangs on its part as a thing of its own (a
/// mirror, an aerial, a painted board): it is knocked its own way
/// ([DamagePlan._loose]), not bent with the panel under it.
bool _hangs(String name) =>
    name.startsWith('mirror.') ||
    name.startsWith('art.') ||
    name.startsWith('flap.') ||
    name.startsWith('visor.') ||
    name == 'light.sign.visor' ||
    name.startsWith('rearWing') ||
    name == 'louvres' ||
    name.startsWith('louvres.') ||
    (isArmour(name) && name != 'armour.ram' && !isWholeArmour(name)) ||
    _stem(name);

/// What stands up from its foot.
bool _stem(String name) =>
    name == 'snorkel' || name == 'aerial' || name.startsWith('guard.cab');

/// Whether the piece [name] is one of the bed parts
/// (parts/bed_gear_build.dart).
bool isBedGear(String name) => name.startsWith('bedTop.');

/// [pieces] by the damage part each belongs to, the parts in order.
Map<String, List<CarPiece>> damageGroups(List<CarPiece> pieces, String body) {
  final out = <String, List<CarPiece>>{};
  for (final p in pieces) {
    if (damagePartOf(p, body) case final id?) (out[id] ??= []).add(p);
  }
  final ids = out.keys.toList()..sort(_byRank);
  return {for (final id in ids) id: out[id]!};
}

final _partsOf = <String, List<DamagePart>>{};

/// The parts of the body [body] that take damage, in order (the same
/// whatever kit it wears: kit parts join the part they stand on).
List<DamagePart> damagePartsOf(String body) => _partsOf[body] ??= () {
  final modelled = modelledBodies[body];
  if (modelled == null) return const <DamagePart>[];
  final (pieces, _) = modelled.build(Drive.rhd, KitSpec.of(const CarDesign()));
  final ids = {
    ...damageGroups(pieces, body).keys,
    // (The lamps are the kit's: every body has them.)
    'headlight.right',
    'headlight.left',
    'taillight.right',
    'taillight.left',
  }.toList()..sort(_byRank);
  return [for (final id in ids) DamagePart.of(id)!];
}();

/// Whether [d] has an exhaust to damage: every car with an engine that
/// burns (the stock pipe too); a motor has none.
bool hasExhaustPart(CarDesign d) => !EngineSpec.of(d).engine.isElectric;

/// What a shop box stands in place of, by body, and the bodies it brings
/// a bed floor to.
const _boxTakes = {
  'roadster': {'window.rear'},
  'gullwingCoupe': {'window.rear', 'boot'},
  'microVan': {'window.rear'},
};
const _boxBeds = {'roadster', 'gullwingCoupe'};

/// The parts of [d] that take damage, in order: its body's
/// ([damagePartsOf]) and its exhaust if it has one.
List<DamagePart> damagePartsFor(CarDesign d) {
  final parts = damagePartsOf(d.body);
  if (parts.isEmpty) return parts;
  final box = hasShopBox(d);
  // (What a cut shell has not got: an open top's back and side windows; a
  // car's back window and lid where a box stands, over a bed of its own.)
  final gone = {
    if (CarTop.of(d).roofless) ...const {
      'window.quarter.right',
      'window.quarter.left',
      'window.rear',
    },
    if (box) ...?_boxTakes[d.body],
  };
  final ids = [
    for (final p in parts)
      if (!gone.contains(p.id)) p.id,
    if (box && _boxBeds.contains(d.body)) 'bed',
    if (hasExhaustPart(d)) 'exhaust',
    if (hasRoofParts(d)) 'roofGear',
    if (hasBedTop(d)) 'bedTop',
    if (box) shopBoxPart,
    if (hasShellTop(d)) shellTopPart,
    if (hasRoofWindows(d)) roofWindowsPart,
    ...weaponDamageParts(d),
  ];
  ids
    ..addAll(armourPartsFor(d, ids))
    ..sort(_byRank);
  return [for (final id in ids) DamagePart.of(id)!];
}

/// [d]'s damage made right for its body: parts it has, stages that exist,
/// a part in good condition left out.
Map<String, String> repairDamage(CarDesign d, String body) {
  final ids = {for (final p in damagePartsFor(d.withPart('body', body))) p.id};
  return {
    for (final e in d.damage.entries)
      if (ids.contains(e.key) &&
          DamageStage.of(e.value) != DamageStage.good &&
          DamageStage.of(e.value).name == e.value)
        e.key: e.value,
  };
}

/// What is wrong with [d]'s damage in words (empty: nothing).
List<String> damageProblems(CarDesign d, String body) {
  final ids = {for (final p in damagePartsFor(d.withPart('body', body))) p.id};
  return [
    for (final e in d.damage.entries)
      if (e.key == 'exhaust' && !ids.contains(e.key))
        'An electric car has no exhaust to damage'
      else if (!ids.contains(e.key))
        'The ${carBody(body)?.label ?? body} has no part "${e.key}" to damage'
      else if (DamageStage.values.every((s) => s.name != e.value))
        'No damage stage "${e.value}"',
  ];
}

/// [d] with every part of its body at [stage].
CarDesign damageAll(CarDesign d, DamageStage stage) => d.copyWith(
  damage: stage == DamageStage.good
      ? const {}
      : {for (final p in damagePartsFor(d)) p.id: stage.name},
);

/// [d] with its part [part] at [stage].
CarDesign damagePart(CarDesign d, String part, DamageStage stage) => d.copyWith(
  damage: {
    for (final e in d.damage.entries)
      if (e.key != part) e.key: e.value,
    if (stage != DamageStage.good) part: stage.name,
  },
);

/// The stage [d] gives [part].
DamageStage damageOf(CarDesign d, String part) =>
    DamageStage.of(d.damage[part]);

/// What every part's damage is made from: the car's undamaged pieces and
/// its body.
class DamageSource {
  DamageSource(this.pieces, this.body, {List<CarPiece>? wheels})
    : wheels =
          wheels ??
          [
            for (final p in pieces)
              if (p.wheel) p,
          ];
  final List<CarPiece> pieces;
  final String body;

  /// The wheels the damage keeps clear of: the car's with good tyres
  /// (whatever its tyres' states: every stage of every part is the same
  /// on a flat or a bare rim, and still clears a good tyre).
  final List<CarPiece> wheels;

  late final groups = damageGroups(pieces, body);

  /// What a part's moves keep clear of: glass and lamps not of it, and
  /// the wheels.
  List<Keep> keepsFor(String part) => [
    for (final p in wheels)
      if (p.mesh.vertexCount > 0) _box(p, 0.07),
    for (final p in pieces)
      if (p.mesh.vertexCount > 0 &&
          !p.wheel &&
          (p.glass || p.lamp != null || p.name.startsWith('lens.')) &&
          damagePartOf(p, body) != part &&
          !p.cabin)
        _box(p, 0.05),
    // (A weapon's foot is bolted down: the panel under it holds. Only
    // the car's own panels: what else is on a roof, under a gun's stand,
    // is hit like any other.)
    if (const {
      'bonnet',
      'panel',
      'roof',
      'shell',
      'wing',
      'door',
    }.contains(part.split('.').first))
      for (final p in pieces)
        if (isWeapon(p.name) && p.name.endsWith('.base')) _box(p, 0.14),
  ];

  final _plans = <(String, int), DamagePlan>{};

  /// [part]'s plan at [stage] (1..3).
  DamagePlan plan(String part, int stage) =>
      _plans[(part, stage)] ??= DamagePlan._(this, part, stage);

  /// [part]'s pieces at [stage] (0: its own pieces).
  List<CarPiece> stagePieces(String part, int stage) {
    final group = groups[part] ?? const <CarPiece>[];
    if (stage == 0) return group;
    return plan(part, stage).pieces(group);
  }
}

Keep _box(CarPiece p, double reach) {
  final b = p.mesh.bounds;
  return Keep(
    Vector3(b[0], b[1], b[2]) + p.position,
    Vector3(b[3], b[4], b[5]) + p.position,
    reach,
  );
}

/// One blow a part took: a dent at [centre] (car space), its [radius],
/// [depth] and the way it pushes ([dir]); paint scraped and, from
/// damaged on, bare metal round it.
class DamageHit {
  DamageHit(this.centre, this.radius, this.depth, this.dir, {Vector3? stretch})
    : dent = Dent(centre, radius, depth, dir, stretch: stretch);
  final Vector3 centre, dir;
  final double radius, depth;
  final Dent dent;
}

/// How a part is damaged at a stage: its blows, where it is crumpled,
/// and a move of the whole (a bumper hanging off, a bonnet buckled).
class DamagePlan {
  DamagePlan._(this.source, this.part, this.stage)
    : kind = DamagePart.of(part)!.kind,
      _r = DamageRng(damageHash('${source.body}/$part') ^ 0x5bd1e995) {
    _make();
  }

  final DamageSource source;
  final String part;
  final int stage;
  final DamageKind kind;
  final DamageRng _r;

  /// The blows (also where the paint is scraped).
  final hits = <DamageHit>[];

  /// Crumpled round these points (car space), [crumple] metres at most
  /// within [crumpleReach].
  final crumpleAt = <Vector3>[];
  double crumple = 0, crumpleReach = 0.4;

  /// Whether the crumple only dents in (down), never up: what is caved
  /// in from above (the bed parts).
  bool crumpleDown = false;

  /// Moves that bend the part as a whole before the dents (a buckle, a
  /// corner pushed in): smooth, kept clear of the [keeps] as the dents
  /// are.
  final _shapes = <Vector3 Function(Vector3)>[];

  /// The whole part moved after (a bumper hanging off): rigid, not kept
  /// clear of anything.
  Vector3 Function(Vector3)? _whole;

  late final List<Keep> _keeps = source.keepsFor(part);

  // ---- the part's shape as built.
  late final List<CarPiece> _group = source.groups[part] ?? const [];
  late final _verts = <(Vector3, Vector3)>[
    for (final p in _group)
      // (Not what was added to the part and hangs on it its own way.)
      if (!p.glass &&
          !_stem(p.name) &&
          !(isArmour(p.name) &&
              kind != DamageKind.armour &&
              !isWholeArmour(p.name)) &&
          !p.name.startsWith('art.') &&
          !p.name.startsWith('louvres.side.') &&
          !(kind == DamageKind.roof && p.name == 'louvres'))
        for (var i = 0; i < p.mesh.vertexCount; i++)
          (
            Vector3(
              p.mesh.positions[i * 3],
              p.mesh.positions[i * 3 + 1],
              p.mesh.positions[i * 3 + 2],
            )..add(p.position),
            Vector3(
              p.mesh.normals[i * 3],
              p.mesh.normals[i * 3 + 1],
              p.mesh.normals[i * 3 + 2],
            ),
          ),
  ];
  late final Vector3 lo = () {
    final v = Vector3.all(double.infinity);
    for (final (p, _) in _verts) {
      v.setValues(math.min(v.x, p.x), math.min(v.y, p.y), math.min(v.z, p.z));
    }
    return _verts.isEmpty ? Vector3.zero() : v;
  }();
  late final Vector3 hi = () {
    final v = Vector3.all(-double.infinity);
    for (final (p, _) in _verts) {
      v.setValues(math.max(v.x, p.x), math.max(v.y, p.y), math.max(v.z, p.z));
    }
    return _verts.isEmpty ? Vector3.zero() : v;
  }();

  /// The point of the part's outside nearest [target].
  Vector3 _on(Vector3 target, Vector3 facing) {
    Vector3? best;
    var bd = double.infinity;
    for (final (p, n) in _verts) {
      if (n.dot(facing) < 0.3) continue;
      final d = (p - target).length2;
      if (d < bd) {
        bd = d;
        best = p;
      }
    }
    return (best ?? target).clone();
  }

  /// How far down from [at] (car space) the nearest face not of the
  /// part is (infinity: none).
  double _roomUnder(Vector3 at) {
    var best = double.infinity;
    for (final p in source.pieces) {
      if (p.wheel || p.glass || p.stage != 0 || _group.contains(p)) continue;
      final v = p.mesh.positions, ix = p.mesh.indices;
      final o = p.position;
      for (var t = 0; t + 2 < ix.length; t += 3) {
        final ax = v[ix[t] * 3] + o.x, az = v[ix[t] * 3 + 2] + o.z;
        final bx = v[ix[t + 1] * 3] + o.x, bz = v[ix[t + 1] * 3 + 2] + o.z;
        final cx = v[ix[t + 2] * 3] + o.x, cz = v[ix[t + 2] * 3 + 2] + o.z;
        // (Where the line straight down meets it, by its corners' shares.)
        final d = (bz - cz) * (ax - cx) + (cx - bx) * (az - cz);
        if (d.abs() < 1e-12) continue;
        final u = ((bz - cz) * (at.x - cx) + (cx - bx) * (at.z - cz)) / d;
        final w = ((cz - az) * (at.x - cx) + (ax - cx) * (at.z - cz)) / d;
        if (u < 0 || w < 0 || u + w > 1) continue;
        final y =
            u * (v[ix[t] * 3 + 1] + o.y) +
            w * (v[ix[t + 1] * 3 + 1] + o.y) +
            (1 - u - w) * (v[ix[t + 2] * 3 + 1] + o.y);
        if (y <= at.y && at.y - y < best) best = at.y - y;
      }
    }
    return best;
  }

  /// The point of the part's outside faces nearest [target]: anywhere on
  /// a face, not only at its corners (a big plain panel has no others).
  Vector3 _onFace(Vector3 target, Vector3 facing) {
    Vector3? best;
    var bd = double.infinity;
    for (final p in _group) {
      if (p.glass || p.mesh.vertexCount == 0 || _hangs(p.name)) continue;
      final m = p.mesh;
      Vector3 at(int i) => Vector3(
        m.positions[i * 3],
        m.positions[i * 3 + 1],
        m.positions[i * 3 + 2],
      )..add(p.position);
      for (var t = 0; t + 2 < m.indices.length; t += 3) {
        final i = m.indices[t];
        final n = Vector3(
          m.normals[i * 3],
          m.normals[i * 3 + 1],
          m.normals[i * 3 + 2],
        );
        if (n.dot(facing) < 0.5) continue;
        final q = _nearestOn(
          target,
          at(i),
          at(m.indices[t + 1]),
          at(m.indices[t + 2]),
        );
        final d = (q - target).length2;
        if (d < bd) {
          bd = d;
          best = q;
        }
      }
    }
    return best ?? _on(target, facing);
  }

  /// The point of the triangle [a] [b] [c] nearest [p].
  static Vector3 _nearestOn(Vector3 p, Vector3 a, Vector3 b, Vector3 c) {
    final ab = b - a, ac = c - a, n = ab.cross(ac);
    final l = n.length2;
    if (l > 1e-14) {
      final ap = p - a;
      final v = ap.cross(ac).dot(n) / l, w = ab.cross(ap).dot(n) / l;
      if (v >= 0 && w >= 0 && v + w <= 1) return a + ab * v + ac * w;
    }
    Vector3 onEdge(Vector3 s, Vector3 e) {
      final d = e - s;
      final l2 = d.length2;
      return l2 < 1e-14
          ? s.clone()
          : s + d * ((p - s).dot(d) / l2).clamp(0.0, 1.0);
    }

    final q = [onEdge(a, b), onEdge(b, c), onEdge(c, a)];
    q.sort((x, y) => (x - p).length2.compareTo((y - p).length2));
    return q.first;
  }

  double _side() {
    if (part.endsWith('.right')) return 1;
    if (part.endsWith('.left')) return -1;
    return _r.sign();
  }

  /// How much each stage asks: beat up, damaged, wrecked.
  double get _k => const [0.0, 1.0, 2.0, 3.0][stage];

  void _make() {
    if (_verts.isEmpty) return;
    final s = _side();
    final size = hi - lo;
    final mid = (lo + hi) * 0.5;
    // (A face standing across the car: taller than long. Not by the way
    // its faces look: a panel's skin and its underside cancel out.)
    final standing = size.y > size.x;
    switch (kind) {
      case DamageKind.bumperFront || DamageKind.bumperRear:
        _bumper(s, size, mid, kind == DamageKind.bumperFront ? 1 : -1);
      case DamageKind.bonnet:
        if (standing) {
          // (A cab-over's nose: a standing face, as a hatch.)
          _hatch(s, size, mid, f: 1);
        } else {
          _lid(s, size, mid, bonnet: true);
        }
      case DamageKind.boot:
        if (standing) {
          _hatch(s, size, mid, f: -1);
        } else {
          _lid(s, size, mid, bonnet: false);
        }
      case DamageKind.door:
        _door(size, mid);
      case DamageKind.wingFront || DamageKind.wingRear:
        _wing(s, size, mid, kind == DamageKind.wingFront ? 1 : -1);
      case DamageKind.exhaust:
        _pipes(s, size, mid);
      case DamageKind.roofGear:
        _roofGear(s, size, mid);
      case DamageKind.bedGear:
        _bedGear(s, size, mid);
      case DamageKind.weapon:
        _weapon(s, size);
      case DamageKind.roof:
        _roofSkin(s);
      case DamageKind.shell:
        _shellSides(size, mid);
      case DamageKind.sill:
        _sill(size, mid);
      case DamageKind.panelFront:
        _hatch(s, size, mid, f: 1);
      case DamageKind.panelRear:
        _hatch(s, size, mid, f: -1);
      case DamageKind.bed:
        _bedFloor(s, size, mid);
      case DamageKind.armour:
        if (part == armourRamPart) _ramKnock(s, size, mid);
      case DamageKind.glass || DamageKind.headlight || DamageKind.taillight:
        break;
    }
  }

  // ---- The roof: scraped and dented, then its crown pressed in, then
  // caved in flat and ridged. (Only as far as its own edge: never down
  // through the lining under it; a gutted roof's frame is only dented.)
  void _roofSkin(double s) {
    final up = Vector3(0, 1, 0);
    var a = Vector3.all(double.infinity), b = Vector3.all(-double.infinity);
    for (final g in _group) {
      if (g.name != 'roof' && !g.name.startsWith('top.roof.')) continue;
      final m = g.mesh.bounds;
      if (g.mesh.vertexCount == 0) continue;
      a = Vector3(
        math.min(a.x, m[0] + g.position.x),
        math.min(a.y, m[1] + g.position.y),
        math.min(a.z, m[2] + g.position.z),
      );
      b = Vector3(
        math.max(b.x, m[3] + g.position.x),
        math.max(b.y, m[4] + g.position.y),
        math.max(b.z, m[5] + g.position.z),
      );
    }
    final skin = a.x.isFinite;
    if (!skin) {
      a = lo;
      b = hi;
    }
    final size = b - a, mid = (a + b) * 0.5;
    for (final (i, (fx, fz)) in const [
      (0.22, 0.24),
      (-0.24, -0.2),
      (0.02, 0.3),
      (0.3, -0.3),
    ].indexed) {
      if (i > stage) break;
      hits.add(
        DamageHit(
          _onFace(Vector3(mid.x + fx * size.x, b.y, s * fz * size.z), up),
          0.17 + 0.04 * _k,
          skin ? const [0.0, 0.012, 0.018, 0.024][stage] : 0.012,
          -up,
          stretch: Vector3(1.5, 1, 1),
        ),
      );
    }
    if (!skin) return;
    final press = const [0.0, 0.12, 0.45, 0.85][stage];
    final ridge = const [0.0, 0.0, 0.006, 0.014][stage];
    _shapes.add((p) {
      final h = p.y - a.y;
      if (h <= 0 || h > size.y + 0.02) return Vector3.zero();
      final u = ((p.x - mid.x) / size.x - 0.08) * 2;
      final v = (p.z - s * 0.12 * size.z) / size.z * 2;
      final w = math.max(0.0, 1 - 0.75 * (u * u + v * v));
      final n = damageNoise(p.x * 5, 0, p.z * 5, _seed + 9);
      // (Ridges only where it has room to fold.)
      return Vector3(0, -press * h * w * (0.85 + 0.15 * n) + ridge * n * w, 0);
    });
  }

  // ---- The body's sides: each side struck behind its doors and along
  // it, high and low, wherever it has skin; scraped, dented, then
  // crumpled at the blows.
  void _shellSides(Vector3 size, Vector3 mid) {
    for (final k in const [1.0, -1.0]) {
      final face = Vector3(0, 0, k);
      for (final (i, (fx, fy)) in const [
        (-0.3, 0.66),
        (0.0, 0.8),
        (-0.42, 0.85),
        (0.32, 0.6),
        (-0.14, 0.55),
      ].indexed) {
        if (i > stage + 1) break;
        final at = _onFace(
          Vector3(
            mid.x + (fx + (k < 0 ? 0.05 : 0)) * size.x,
            lo.y + fy * size.y,
            k * size.z,
          ),
          face,
        );
        hits.add(
          DamageHit(
            at,
            0.17 + 0.05 * _k,
            const [0.0, 0.02, 0.045, 0.07][stage] * (i.isEven ? 1 : 0.7),
            -face,
            stretch: i.isOdd ? Vector3(1.8, 0.6, 1) : null,
          ),
        );
        if (stage >= 3) crumpleAt.add(at);
      }
    }
    crumple = stage >= 3 ? 0.02 : 0;
    crumpleReach = 0.3;
  }

  // ---- A sill: scraped and dented along it, its skirt hanging at the
  // front, then torn further down (kept off the ground).
  void _sill(Vector3 size, Vector3 mid) {
    final k = part.endsWith('.left') ? -1.0 : 1.0;
    final face = Vector3(0, 0, k);
    for (final (i, fx) in const [0.2, -0.25, 0.42, -0.02].indexed) {
      if (i > stage) break;
      hits.add(
        DamageHit(
          _onFace(Vector3(mid.x + fx * size.x, mid.y, k * 2), face),
          0.12 + 0.03 * _k,
          const [0.0, 0.012, 0.025, 0.04][stage],
          -face,
          stretch: Vector3(1.8, 1, 1),
        ),
      );
    }
    final drop = math.min(
      const [0.0, 0.015, 0.05, 0.1][stage],
      math.max(0.0, lo.y - 0.04),
    );
    _shapes.add((p) {
      if (!(_now?.name.startsWith('skirt.') ?? false)) return Vector3.zero();
      final t = ((p.x - lo.x) / size.x).clamp(0.0, 1.0);
      return Vector3(0, -drop * t * t, k * 0.35 * drop * t);
    });
  }

  // ---- A pickup's bed: its floor beaten down between its ribs, its
  // guard bent back over it.
  void _bedFloor(double s, Vector3 size, Vector3 mid) {
    final up = Vector3(0, 1, 0);
    var floor = hi.y;
    for (final g in _group) {
      if (g.name == 'bed') {
        floor = math.min(floor, g.mesh.bounds[4] + g.position.y);
      }
    }
    for (final (i, (fx, fz)) in const [
      (-0.2, 0.2),
      (0.15, -0.24),
      (-0.36, -0.1),
      (0.3, 0.28),
    ].indexed) {
      if (i > stage) break;
      hits.add(
        DamageHit(
          _onFace(Vector3(mid.x + fx * size.x, floor, s * fz * size.z), up),
          0.15 + 0.04 * _k,
          const [0.0, 0.012, 0.022, 0.032][stage],
          -up,
        ),
      );
    }
    final lean = const [0.0, 0.03, 0.12, 0.26][stage];
    _shapes.add((p) {
      if (_now?.name != 'bed.guard') return Vector3.zero();
      final h = math.max(0.0, p.y - floor);
      final n = damageNoise(0, p.y * 3, p.z * 3, _seed + 11);
      return Vector3(-lean * h * (0.8 + 0.4 * n), -0.15 * lean * h, 0);
    });
  }

  // ---- The front ram: one end shaken down and forward on its posts,
  // then hanging, its bars and blade buckled (outward: never back into
  // the car behind it).
  void _ramKnock(double s, Vector3 size, Vector3 mid) {
    double end(Vector3 p) =>
        ((p.z * s) / math.max(0.1, size.z / 2) + 1).clamp(0.0, 2.0) / 2;
    final swing = const [0.0, 0.012, 0.045, 0.1][stage];
    final buckle = const [0.0, 0.008, 0.022, 0.045][stage];
    _shapes.add((p) {
      final t = end(p);
      final n = damageNoise(p.x * 4, p.y * 5, p.z * 4, _seed + 70);
      final m = damageNoise(p.x * 5, p.y * 4, p.z * 5, _seed + 71);
      // (Its posts' feet stay where they are fixed.)
      final free = ((p.x - lo.x) / math.max(0.05, size.x)).clamp(0.0, 1.0);
      return Vector3(
        swing * t * t + buckle * (0.5 + 0.5 * n) * free,
        buckle * 0.6 * m * free,
        0,
      );
    });
    final pivot = Vector3(mid.x, hi.y, -s * size.z / 2);
    var angle = const [0.0, 0.008, 0.03, 0.07][stage];
    for (var i = 0; i < 12; i++) {
      if (_lowest(_hang(pivot, s * angle), buckle * 0.6) >= 0.02) break;
      angle *= 0.75;
    }
    _whole = _hang(pivot, s * angle);
  }

  /// Armour bolted on a panel or before a window: its bolts gone at one
  /// corner, it peels away from what it covers, and is buckled; always
  /// outward, clear of the panel or the glass under it.
  Vector3 Function(Vector3) _peeled(CarPiece p, Vector3 a, Vector3 b) {
    final n = Vector3.zero();
    final m = p.mesh;
    // (Out of the plate: the way its bigger faces look, and up and out
    // of the car.)
    final c = (a + b) * 0.5;
    final size = b - a;
    for (var t = 0; t + 2 < m.indices.length; t += 3) {
      Vector3 v(int i) => Vector3(
        m.positions[i * 3],
        m.positions[i * 3 + 1],
        m.positions[i * 3 + 2],
      );
      final q = v(m.indices[t]);
      var x = (v(m.indices[t + 1]) - q).cross(v(m.indices[t + 2]) - q);
      final i = m.indices[t] * 3;
      final way = Vector3(m.normals[i], m.normals[i + 1], m.normals[i + 2]);
      if (x.dot(way) < 0) x = -x;
      n.add(x);
      // (A sheet's two sides cancel: each counted the way out.)
      if (way.dot(_outOf(p, c, size)) < 0) n.sub(x * 2.0);
    }
    final out = n.length < 1e-9 ? _outOf(p, c, size) : n.normalized();
    // Across it and up it.
    var e = Vector3(0, 1, 0).cross(out);
    e = e.length < 0.2 ? Vector3(0, 0, 1) : e.normalized();
    final g = out.cross(e).normalized();
    double along(Vector3 q, Vector3 d) {
      final half =
          (d.x * size.x).abs() + (d.y * size.y).abs() + (d.z * size.z).abs();
      return half < 1e-6 ? 0 : ((q - c).dot(d) / half + 0.5).clamp(0.0, 1.0);
    }

    final flip = damageHash('${p.base ?? p.name}/peel').isEven;
    final lid = p.name == 'armour.bonnet';
    final peel = const [0.0, 0.014, 0.05, 0.11][stage] * (lid ? 0.5 : 1);
    final wave = const [0.0, 0.004, 0.012, 0.022][stage];
    final droop = lid ? 0.0 : const [0.0, 0.004, 0.016, 0.035][stage];
    return (q) {
      final s = flip ? along(q, e) : 1 - along(q, e);
      final t = along(q, g);
      final w = _smooth((s + t) / 2 * 1.5 - 0.35);
      final r = damageNoise(q.x * 5, q.y * 5, q.z * 5, _seed + 80);
      final off = peel * w + wave * (0.5 + 0.5 * r);
      // (On a bonnet, a nose: carried with it as it buckles.)
      final under = lid ? move(q) + out * (0.004 * _k) : q;
      return under + out * off - g * (droop * s * s);
    };
  }

  /// Roughly the way out of the car at the plate [p] round [c].
  static Vector3 _outOf(CarPiece p, Vector3 c, Vector3 size) {
    if (size.z < size.x && size.z < size.y) return Vector3(0, 0, c.z.sign);
    if (size.y < size.x && size.y < size.z) return Vector3(0, 1, 0);
    return Vector3(c.x.sign, 0.3, 0)..normalize();
  }

  // ---- What hangs on a part as a thing of its own.

  /// The piece being bent now ([pieces]).
  CarPiece? _now;

  /// How the hanging piece [p] is knocked at this stage: folded, bent
  /// over or hanging by one end. Not kept clear of the glass it lies on
  /// (it moves along it, or away from it).
  Vector3 Function(Vector3) _loose(CarPiece p) {
    final n = p.name;
    // (A frame and its picture, a wing and its legs: as one.)
    final family = n.startsWith('rearWing')
        ? 'rearWing'
        : n.startsWith('art.')
        ? n.replaceAll('.frame', '')
        : n == 'light.sign.visor'
        ? 'visor.sign'
        : n;
    var a = Vector3.all(double.infinity), b = Vector3.all(-double.infinity);
    for (final g in _group) {
      if (g.mesh.vertexCount == 0) continue;
      if (!(g.name == family || g.name.startsWith('$family.'))) continue;
      final m = g.mesh.bounds, o = g.position;
      a = Vector3(
        math.min(a.x, m[0] + o.x),
        math.min(a.y, m[1] + o.y),
        math.min(a.z, m[2] + o.z),
      );
      b = Vector3(
        math.max(b.x, m[3] + o.x),
        math.max(b.y, m[4] + o.y),
        math.max(b.z, m[5] + o.z),
      );
    }
    if (!a.x.isFinite) return (q) => q;
    final size = b - a, mid = (a + b) * 0.5;
    final k = mid.z.abs() > 0.05 ? mid.z.sign : _hangSide;
    double wave(Vector3 q, int i) =>
        damageNoise(q.x * 6, q.y * 6, q.z * 6, _seed + 40 + i);
    double part(double v, double from, double to) => (to - from).abs() < 1e-6
        ? 0
        : ((v - from) / (to - from)).clamp(0.0, 1.0);
    if (isArmour(n)) return _peeled(p, a, b);
    if (n.startsWith('mirror.')) {
      // Folded back and drooping from its foot, on the car's side.
      final fold = const [0.0, 0.03, 0.07, 0.11][stage];
      return (q) {
        final t = part(q.z, k > 0 ? a.z : b.z, k > 0 ? b.z : a.z);
        return q +
            Vector3(
              -fold * t + 0.01 * _k / 3 * wave(q, 0) * t,
              -fold * 0.8 * t * t,
              -k * fold * 0.45 * t,
            );
      };
    }
    if (_stem(n) || family == 'rearWing') {
      final wing = family == 'rearWing';
      final lean = n.startsWith('guard')
          ? const [0.0, 0.02, 0.06, 0.12][stage]
          : const [0.0, 0.06, 0.16, 0.32][stage];
      // (A wing: down at one end on its bent legs, too.)
      final squash = wing ? const [0.0, 0.06, 0.25, 0.6][stage] : 0.0;
      return (q) {
        final h = math.max(0.0, q.y - a.y);
        final t = math.min(0.72, h);
        final end = part(q.z * k, a.z * k, b.z * k);
        final u = wing ? end : 1.0;
        return q +
            Vector3(
              -lean * t * (0.8 + 0.4 * wave(q, 1)),
              -squash * h * u -
                  (wing ? 0 : 0.2 * lean * t) +
                  (wing ? 0.05 * lean * wave(q, 3) * (h > 0.02 ? 1 : 0) : 0),
              (wing ? 0 : k * 0.12 * lean * t),
            );
      };
    }
    if (n.startsWith('flap.')) {
      // Bent under, more at its foot, a corner torn up.
      final bend = const [0.0, 0.02, 0.06, 0.1][stage];
      return (q) {
        final t = part(q.y, b.y, a.y);
        final c = part(q.z * k, a.z * k, b.z * k);
        return q +
            Vector3(
              -bend * t * (0.5 + 0.7 * c),
              0.45 * bend * t * c,
              -k * 0.25 * bend * t,
            );
      };
    }
    if (n.startsWith('art.')) {
      // The board hangs by its rear top corner, buckled out.
      final turn = const [0.0, 0.012, 0.045, 0.09][stage];
      final out = const [0.0, 0.006, 0.022, 0.045][stage];
      return (q) {
        final x = q.x - a.x, down = b.y - q.y;
        final u = part(q.x, a.x, b.x);
        return q +
            Vector3(
              -turn * down * 0.6,
              -turn * x * (0.75 + 0.25 * u),
              k * out * (0.6 + 0.6 * wave(q, 2)) * math.max(u, down / size.y),
            );
      };
    }
    // A visor, a sign over the screen, louvres: hanging by one end, off
    // the glass.
    final along = size.x > size.z;
    final drop = math.min(
      const [0.0, 0.012, 0.045, 0.09][stage],
      0.8 * math.max(size.x, size.z),
    );
    final ahead = mid.x > 0 ? 1.0 : -1.0;
    return (q) {
      final t = along ? part(q.x, a.x, b.x) : part(q.z * k, a.z * k, b.z * k);
      final off = drop * 0.3 * t * (1 + 0.6 * wave(q, 2));
      return q +
          Vector3(along ? 0 : ahead * off, -drop * t * t, along ? k * off : 0);
    };
  }

  /// The end what lies across the car hangs down at.
  late final double _hangSide = damageHash(part).isEven ? 1 : -1;

  // ---- What stands on the roof: knocked askew, then bent over and
  // battered, then crushed down on the roof.
  void _roofGear(double s, Vector3 size, Vector3 mid) {
    final lean = const [0.0, 0.07, 0.2, 0.42][stage];
    final squash = const [0.0, 0.0, 0.12, 0.5][stage];
    // (From the roof up: a stay that runs on down a pillar, a piece
    // named `.stays`, is not what stands on the roof, and stays put
    // below it.)
    var floor = double.infinity;
    for (final g in _group) {
      if (g.glass || g.name.endsWith('.stays') || _hangs(g.name)) continue;
      for (var i = 0; i < g.mesh.vertexCount; i++) {
        floor = math.min(floor, g.mesh.positions[i * 3 + 1] + g.position.y);
      }
    }
    if (floor == double.infinity) floor = lo.y;
    _shapes.add((p) {
      final h = math.max(0.0, p.y - floor);
      // (Each a little its own way: what stands apart does not lean as
      // one sheet.)
      final n = damageNoise(p.x * 2.3, 0, p.z * 2.3, _seed + 3);
      // (A tall pole kinks part-way up: its top is carried over with
      // the kink, not flung further.)
      final t = math.min(0.72, h * (1 + 0.5 * n));
      return Vector3(
        -lean * t * (0.7 + 0.3 * n),
        -squash * h * (1 + 0.35 * n),
        s * lean * 0.6 * t,
      );
    });
    if (stage >= 2) {
      crumpleAt
        ..add(Vector3(mid.x, hi.y, s * size.z * 0.25))
        ..add(Vector3(hi.x, mid.y, -s * size.z * 0.25))
        ..add(Vector3(lo.x, hi.y, 0));
      crumple = stage == 2 ? 0.014 : 0.034;
      crumpleReach = 0.5;
    }
  }

  // ---- A weapon: knocked askew, then leaning with its barrel bent, then
  // crushed down on its mount, the barrel drooped as far as the car under
  // it lets it. (Its foot stays where it is bolted.)
  void _weapon(double s, Vector3 size) {
    final lean = const [0.0, 0.05, 0.14, 0.26][stage];
    final squash = const [0.0, 0.0, 0.1, 0.34][stage];
    final side = part.startsWith('weapon.side');
    final k = part.endsWith('.left') ? -1.0 : 1.0;
    final foot = side ? (k > 0 ? lo.z : -hi.z) : lo.y;
    final tip = hi.x, from = lo.x + 0.45 * size.x;
    final reach = math.max(0.05, tip - from);
    // (The room under the barrel, all along it.)
    var room = 1.0;
    for (var i = 0; i <= 8; i++) {
      final at = Vector3(from + reach * i / 8, hi.y, 0);
      for (final z in [lo.z, (lo.z + hi.z) / 2, hi.z]) {
        room = math.min(room, _roomUnder(Vector3(at.x, at.y, z)));
      }
    }
    final droop = side
        ? const [0.0, 0.01, 0.04, 0.09][stage]
        : math.min(
            const [0.0, 0.012, 0.05, 0.12][stage],
            0.3 * math.max(0.0, room - 0.08),
          );
    _shapes.add((p) {
      final h = side ? p.z * k - foot : p.y - foot;
      final n = damageNoise(p.x * 2.3, 0, p.z * 2.3, _seed + 3);
      final t = math.max(0.0, (p.x - from) / reach);
      final bend = t * t;
      if (side) {
        return Vector3(
          -0.4 * lean * h,
          -1.1 * lean * h - droop * bend,
          k * (0.35 * droop * bend),
        );
      }
      return Vector3(
        -lean * h * (0.6 + 0.3 * n),
        -squash * h * (0.8 + 0.3 * n) - droop * bend * math.min(1, h / 0.1),
        s * (lean * 0.7 * h + 0.6 * droop * bend),
      );
    });
    crumpleAt
      ..add(Vector3(lo.x + size.x * 0.25, hi.y, hi.z))
      ..add(Vector3(lo.x + size.x * 0.45, hi.y, lo.z));
    crumple = const [0.0, 0.004, 0.01, 0.022][stage];
    crumpleReach = 0.35;
  }

  // ---- What stands on the bed or the back: knocked askew and dented,
  // then battered and sagging, then caved in and skewed on what it
  // stands on (its foot stays where it is).
  void _bedGear(double s, Vector3 size, Vector3 mid) {
    final lean = const [0.0, 0.03, 0.08, 0.16][stage];
    final squash = const [0.0, 0.05, 0.16, 0.38][stage];
    final floor = lo.y;
    final height = math.max(0.05, hi.y - floor);
    // (Over a hollow, a bed, its middle caves in down into it, its
    // edges resting where they were; over a roof or a boot it has only
    // the room to the skin under it.)
    final room = _roomUnder(Vector3(mid.x, floor + 0.005, 0));
    final dip = math.min(
      const [0.0, 0.01, 0.035, 0.07][stage],
      math.max(0.0, room - 0.02),
    );
    _shapes.add((p) {
      final h = math.max(0.0, p.y - floor);
      final n = damageNoise(p.x * 3.1, 0, p.z * 3.1, _seed + 5);
      // (Sagging most in the middle of its length, as a lid caved in.)
      final along = size.x < 1e-6 ? 0.0 : (p.x - mid.x) / size.x;
      final sag = 1 - 4 * along * along;
      final across = size.z < 1e-6 ? 0.0 : 2 * p.z / size.z;
      final middle = math.max(0.0, sag) * math.max(0.0, 1 - across * across);
      return Vector3(
        -lean * h * (0.6 + 0.4 * n),
        -squash * h * math.max(0.2, sag) * (0.8 + 0.4 * n) * (h / height) -
            dip * middle * (0.8 + 0.4 * n),
        s * lean * 0.5 * h,
      );
    });
    crumpleAt
      ..add(Vector3(mid.x, hi.y, s * size.z * 0.3))
      ..add(Vector3(hi.x, mid.y, -s * size.z * 0.3))
      ..add(Vector3(lo.x, hi.y, 0));
    crumple = const [0.0, 0.006, 0.016, 0.03][stage];
    crumpleReach = 0.45;
    crumpleDown = true;
  }

  // ---- A fitted exhaust: by its shape, tall pipes (kinked, then
  // snapped and hanging), pipes over the roof (their front ends bent
  // up), pipes along the sills (hanging at one end) or tips (drooped).

  /// Where the pipes fold: [turn] radians about [axis] through [pivot]
  /// for what lies beyond it along [along] (taken up over [band]), by
  /// [share] of it (each side its own).
  final _folds =
      <
        ({
          Vector3 pivot,
          Vector3 axis,
          Vector3 along,
          double turn,
          double band,
          double Function(Vector3 p) share,
        })
      >[];

  /// Where the pipes are broken off (wrecked): what lies beyond [pivot]
  /// along [along] is gone from the car (a loose piece: [loosePieces]).
  final _breaks =
      <({Vector3 pivot, Vector3 along, double Function(Vector3 p) share})>[];

  /// Where each broken-off pipe broke (car space).
  List<Vector3> get breakPoints => [for (final b in _breaks) b.pivot.clone()];

  /// Whether [p] is on what broke off (a ragged edge).
  bool _brokenOff(Vector3 p) {
    for (final b in _breaks) {
      if (b.share(p) == 0) continue;
      final d =
          (p - b.pivot).dot(b.along) +
          0.03 * damageNoise(p.x * 40, p.y * 40, p.z * 40, _seed + 31);
      if (d > 0) return true;
    }
    return false;
  }

  /// What broke off the part at this stage (a wrecked exhaust's pipes),
  /// each a whole object of its own in its most damaged shape (kinked,
  /// sooty, its finish worn, its broken end ragged; closed all round),
  /// where it was on the car, its place its middle: not drawn on the
  /// car; in the file, hidden, for a game to fling off. One for each side
  /// that breaks apart from the other. Empty: nothing broke off.
  List<CarPiece> loosePieces(List<CarPiece> group) {
    if (kind != DamageKind.exhaust || _breaks.isEmpty) return const [];
    final out = <CarPiece>[];
    final sides = _breaks.length > 1;
    for (final b in _breaks) {
      final name = !sides
          ? 'loose'
          : b.pivot.z >= 0
          ? 'loose.right'
          : 'loose.left';
      _exhaust(group, out, (n) => '$n.$name', loose: b);
    }
    return out;
  }

  /// The pipes' middle where they pass [at] along [along], on the side
  /// [k] (0: both): between their nearest points before and after it.
  Vector3 _pipeAt(Vector3 along, double at, double k, double midZ) {
    Vector3? mean(bool after) {
      var near = double.infinity;
      for (final (p, _) in _verts) {
        if (k != 0 && (p.z - midZ) * k < 0) continue;
        final d = p.dot(along) - at;
        if ((d >= 0) == after) near = math.min(near, d.abs());
      }
      if (!near.isFinite) return null;
      final sum = Vector3.zero();
      var n = 0;
      for (final (p, _) in _verts) {
        if (k != 0 && (p.z - midZ) * k < 0) continue;
        final d = p.dot(along) - at;
        if ((d >= 0) == after && d.abs() <= near + 0.04) {
          sum.add(p);
          n++;
        }
      }
      return sum / n.toDouble();
    }

    final a = mean(false), b = mean(true);
    if (a == null || b == null) return a ?? b ?? (lo + hi) * 0.5;
    final da = a.dot(along), db = b.dot(along);
    final t = (db - da).abs() < 1e-9 ? 0.5 : (at - da) / (db - da);
    return a + (b - a) * t.clamp(0.0, 1.0);
  }

  void _pipes(double s, Vector3 size, Vector3 mid) {
    final up = Vector3(0, 1, 0);
    final tall = size.y > 0.45;
    final roof = tall && size.x > 1.0;
    final sills = !tall && size.x > 0.8;
    // Each side's pipes on their own where they stand apart (pipes
    // that cross are bent as one).
    Vector3 along;
    double at;
    if (tall && stage >= 3) {
      // (Wrecked: broken off a little way up.)
      along = up;
      at = lo.y + math.min(0.32, 0.3 * size.y);
    } else if (roof) {
      along = Vector3(1, 0, 0);
      at = hi.x - math.min(0.55, 0.3 * size.x);
    } else if (tall) {
      along = up;
      at = hi.y - math.min(0.6, 0.5 * size.y);
    } else if (sills) {
      along = Vector3(1, 0, 0);
      at = lo.x + 0.04;
    } else {
      along = Vector3(-1, 0, 0);
      at = -(lo.x + math.min(0.1, 0.5 * size.x));
    }
    var apart = size.z > 0.3;
    if (apart) {
      for (final (p, _) in _verts) {
        if ((p.z - mid.z).abs() < 0.03 && p.dot(along) > at) {
          apart = false;
          break;
        }
      }
    }
    // How far each side is turned: the struck side, the other.
    final (double, double) turn = roof
        ? const [(0.0, 0.0), (0.07, 0.03), (0.21, 0.08), (0.0, 0.0)][stage]
        : tall
        ? const [(0.0, 0.0), (0.1, 0.04), (0.42, 0.14), (0.0, 0.0)][stage]
        : sills
        ? const [(0.0, 0.0), (0.012, 0.0), (0.07, 0.02), (0.0, 0.0)][stage]
        : const [(0.0, 0.0), (0.1, 0.03), (0.3, 0.1), (0.0, 0.0)][stage];
    for (final k in apart ? [s, -s] : [0.0]) {
      var a = k == -s ? turn.$2 : turn.$1;
      final pivot = _pipeAt(along, at, k, mid.z);
      double share(Vector3 p) => k == 0 || (p.z - mid.z) * k >= 0 ? 1 : 0;
      if (stage >= 3) {
        // Wrecked: broken off there, a stub left.
        _breaks.add((pivot: pivot, along: along, share: share));
      }
      // (Out to its own side as it goes.)
      final out = k != 0 ? k : (pivot.z >= 0 ? 1.0 : -1.0) * (apart ? 1 : s);
      final Vector3 axis;
      if (roof) {
        // Its front end up and out.
        axis = Vector3(0, -out * 0.4, 1)..normalize();
      } else if (tall) {
        // Its top back and out.
        axis = Vector3(out * 0.33, 0, 1)..normalize();
      } else if (sills) {
        // Its front end down and out, about its tail.
        axis = Vector3(0, out * 0.5, -1)..normalize();
      } else {
        // Its mouth down and out.
        axis = Vector3(0, out * 0.3, 1)..normalize();
      }
      // (Kept off the ground: a sill pipe hangs to it, no further.)
      for (var i = 0; i < 14 && a > 0; i++) {
        final fold = (
          pivot: pivot,
          axis: axis,
          along: along,
          turn: a,
          band: sills ? 0.02 : 0.1,
          share: share,
        );
        var low = double.infinity;
        for (final (p, _) in _verts) {
          low = math.min(low, _folded(p, [fold]).y);
        }
        if (low >= 0.03 || i == 13) {
          _folds.add(fold);
          break;
        }
        a *= 0.8;
      }
      // A dent in its side, below the fold (a sill pipe: along it).
      final dentAt = stage >= 3
          ? pivot - along * 0.07
          : roof || sills
          ? Vector3(mid.x, pivot.y, pivot.z)
          : tall
          ? Vector3(pivot.x, lo.y + (at - lo.y) * 0.55, pivot.z)
          : Vector3(lo.x + 0.03, pivot.y, pivot.z);
      final face = roof && stage < 3 ? up : Vector3(0, 0, out);
      if (k != -s || stage >= 2) {
        hits.add(
          DamageHit(
            _on(dentAt + face * 0.2, face),
            0.09,
            <double>[0, 0.012, 0.02, 0.028][stage] * (k == -s ? 0.6 : 1),
            -face,
            stretch: roof || sills ? Vector3(1.6, 1, 1) : Vector3(1, 1.6, 1),
          ),
        );
      }
      if (stage >= 2) crumpleAt.add(pivot);
    }
    if (stage >= 2) {
      crumple = stage == 2 ? 0.006 : 0.012;
      crumpleReach = 0.22;
    }
    if (_folds.isNotEmpty) _whole = (p) => _folded(p, _folds);
  }

  static Vector3 _folded(
    Vector3 p,
    List<
      ({
        Vector3 pivot,
        Vector3 axis,
        Vector3 along,
        double turn,
        double band,
        double Function(Vector3 p) share,
      })
    >
    folds,
  ) {
    var q = p;
    for (final f in folds) {
      final w = f.share(p);
      if (w == 0) continue;
      final t = _smooth((p - f.pivot).dot(f.along) / f.band + 0.5);
      if (t == 0) continue;
      final a = f.turn * t * w;
      final d = q - f.pivot;
      final c = math.cos(a), sn = math.sin(a);
      q =
          f.pivot +
          d * c +
          f.axis.cross(d) * sn +
          f.axis * (f.axis.dot(d) * (1 - c));
    }
    return q;
  }

  /// Whether the edge from [p] to [q] crosses where a pipe folds, breaks
  /// or is dented (cut fine there).
  bool _pipeBends(Vector3 p, Vector3 q) {
    bool slab(Vector3 pivot, Vector3 along, double w) {
      final a = (p - pivot).dot(along), b = (q - pivot).dot(along);
      return math.min(a, b) < w && math.max(a, b) > -w;
    }

    for (final f in _folds) {
      if (f.share(p) == 0 && f.share(q) == 0) continue;
      if (slab(f.pivot, f.along, f.band / 2 + 0.02)) return true;
    }
    for (final b in _breaks) {
      if (b.share(p) == 0 && b.share(q) == 0) continue;
      if (slab(b.pivot, b.along, 0.04)) return true;
    }
    for (final h in hits) {
      // (The edge's nearest point to the dent's middle.)
      final d = q - p;
      final l2 = d.length2;
      final t = l2 < 1e-12 ? 0.0 : ((h.centre - p).dot(d) / l2).clamp(0.0, 1.0);
      if ((p + d * t - h.centre).length < h.radius) return true;
    }
    return false;
  }

  /// How near [p] is to a fold or a dent: 1 at it, 0 a hand away.
  double _pipeHurt(Vector3 p) {
    var w = 0.0;
    for (final f in _folds) {
      if (f.share(p) == 0) continue;
      final d = ((p - f.pivot).dot(f.along)).abs();
      w = math.max(w, 1 - d / 0.3);
    }
    for (final b in _breaks) {
      if (b.share(p) == 0) continue;
      w = math.max(w, 1 - ((p - b.pivot).dot(b.along)).abs() / 0.25);
    }
    for (final h in hits) {
      w = math.max(w, 1 - (p - h.centre).length / (h.radius * 2));
    }
    return w.clamp(0.0, 1.0);
  }

  /// The pipes at this stage; [loose]: what broke off at that break,
  /// on its own (else what stays on the car).
  void _exhaust(
    List<CarPiece> group,
    List<CarPiece> out,
    String Function(String) named, {
    ({Vector3 pivot, Vector3 along, double Function(Vector3 p) share})? loose,
  }) {
    // The texels a worn patch shows (bare dull steel), soot, and the
    // dark of a pipe's mouth, which stays as it is.
    final steel = (
      (Atlas.heat.x + Atlas.heat.w / 2) / pageTexels,
      (Atlas.heat.y + 6.5) / pageTexels,
    );
    final sootAt = (
      (Atlas.heat.x + Atlas.heat.w / 2) / pageTexels,
      (Atlas.heat.y + 0.5) / pageTexels,
    );
    bool inWell(double u, double v) {
      final x = u * pageTexels, y = v * pageTexels;
      return x >= Atlas.well.x &&
          x <= Atlas.well.x + Atlas.well.w &&
          y >= Atlas.well.y &&
          y <= Atlas.well.y + Atlas.well.h;
    }

    // (What broke off keeps the kinks it had before it broke.)
    final shape = loose == null ? this : source.plan(part, 2);
    final soot = const [1.0, 0.9, 0.78, 0.7][stage];
    final wornFrom = const [9.0, 0.5, 0.22, 0.1][stage];
    for (final p in group) {
      final mesh = bentMesh(
        p.mesh,
        p.position,
        shape.move,
        maxEdge: 0.2,
        bendsEdge: (a, b) =>
            _pipeBends(a, b) || (loose != null && shape._pipeBends(a, b)),
      );
      // Scorched and sooty, more at the fold and the dents; its finish
      // worn to bare steel in patches (each triangle by where its
      // middle is now).
      final cols = Uint32List.fromList(mesh.colors!);
      final uvs = Float32List.fromList(mesh.uvs);
      // (Wrecked: the triangles that stay, or the ones that broke off.)
      final keep = <int>[];
      for (var t = 0; t < mesh.indices.length ~/ 3; t++) {
        final c = p.position.clone();
        for (var k = 0; k < 3; k++) {
          final i = (t * 3 + k) * 3;
          c.add(
            Vector3(
                  mesh.positions[i],
                  mesh.positions[i + 1],
                  mesh.positions[i + 2],
                ) /
                3.0,
          );
        }
        if (_breaks.isNotEmpty) {
          final off = _brokenOff(c);
          if (off != (loose != null)) continue;
          if (loose != null && loose.share(c) == 0) continue;
        }
        keep.add(t);
        final hurt = math.max(
          _pipeHurt(c),
          loose == null ? 0.0 : shape._pipeHurt(c),
        );
        final n1 = damageNoise(c.x * 11, c.y * 11, c.z * 11, _seed + 21);
        final n2 = damageNoise(c.x * 5, c.y * 5, c.z * 5, _seed + 22);
        final dark = (soot * (1 - 0.35 * hurt * (stage / 3)) * (1 + 0.08 * n2))
            .clamp(0.3, 1.0);
        final well = inWell(uvs[t * 6], uvs[t * 6 + 1]);
        final worn = !well && n1 + 0.7 * hurt > wornFrom;
        // (Bare steel is dull already: soot darkens it less.)
        final shade = worn ? math.max(dark, 0.85) : dark;
        for (var k = 0; k < 3; k++) {
          final i = t * 3 + k;
          if (worn) {
            uvs[i * 2] = steel.$1;
            uvs[i * 2 + 1] = steel.$2;
          }
          final was = cols[i];
          int ch(int sh) => (((was >> sh) & 255) * shade).round().clamp(0, 255);
          cols[i] = 0xFF000000 | ch(16) << 16 | ch(8) << 8 | ch(0);
        }
      }
      if (keep.isEmpty) continue;
      final pos = <double>[], nor = <double>[], uv = <double>[];
      final col = <int>[];
      for (final t in keep) {
        for (var k = 0; k < 3; k++) {
          final from = t * 3 + k;
          for (var a = 0; a < 3; a++) {
            pos.add(mesh.positions[from * 3 + a]);
            nor.add(mesh.normals[from * 3 + a]);
          }
          uv
            ..add(uvs[from * 2])
            ..add(uvs[from * 2 + 1]);
          col.add(cols[from]);
        }
      }
      // Closed where it broke (and, a piece on its own, wherever else
      // it was open): each open edge's ring capped, dark with soot.
      if (_breaks.isNotEmpty) {
        final mid = Vector3.zero();
        for (var i = 0; i < pos.length; i += 3) {
          mid.add(Vector3(pos[i], pos[i + 1], pos[i + 2]));
        }
        mid.scale(3 / pos.length);
        for (final ring in _openRings(pos)) {
          final c = Vector3.zero();
          for (final (a, b) in ring) {
            c
              ..add(a)
              ..add(b);
          }
          c.scale(1 / (2 * ring.length));
          // (On the car: only the broken end.)
          if (loose == null &&
              !_breaks.any((b) => (c + p.position - b.pivot).length < 0.2)) {
            continue;
          }
          final facing = c - mid;
          for (final (a, b) in ring) {
            var n = (a - c).cross(b - c);
            final flip = n.dot(facing) < 0;
            n = n.length < 1e-12 ? facing.normalized() : n.normalized();
            if (flip) n = -n;
            for (final q in flip ? [c, b, a] : [c, a, b]) {
              pos.addAll([q.x, q.y, q.z]);
              nor.addAll([n.x, n.y, n.z]);
              uv.addAll([sootAt.$1, sootAt.$2]);
              col.add(0xFF8A8A8A);
            }
          }
        }
      }
      // (A piece on its own: its place its middle.)
      var at = p.position.clone();
      if (loose != null) {
        final lo = Vector3.all(double.infinity);
        final hi = Vector3.all(-double.infinity);
        for (var i = 0; i < pos.length; i += 3) {
          final q = Vector3(pos[i], pos[i + 1], pos[i + 2]);
          lo.setValues(
            math.min(lo.x, q.x),
            math.min(lo.y, q.y),
            math.min(lo.z, q.z),
          );
          hi.setValues(
            math.max(hi.x, q.x),
            math.max(hi.y, q.y),
            math.max(hi.z, q.z),
          );
        }
        final c = (lo + hi) * 0.5;
        for (var i = 0; i < pos.length; i += 3) {
          pos[i] -= c.x;
          pos[i + 1] -= c.y;
          pos[i + 2] -= c.z;
        }
        at = at + c;
      }
      final v = _variant(
        p,
        named(p.name),
        Mesh(
          positions: Float32List.fromList(pos),
          normals: Float32List.fromList(nor),
          uvs: Float32List.fromList(uv),
          indices: Uint32List.fromList([
            for (var i = 0; i < col.length; i++) i,
          ]),
          colors: Uint32List.fromList(col),
        ),
      );
      out.add(loose == null ? v : v.moved(at - p.position));
    }
  }

  /// The open edges of the triangles [pos] (three corners each): edges
  /// an odd number of triangles have, in the rings they join into (each
  /// ring's edges, in no order).
  static List<List<(Vector3, Vector3)>> _openRings(List<double> pos) {
    (int, int, int) key(int v) => (
      (pos[v * 3] * 1e4).round(),
      (pos[v * 3 + 1] * 1e4).round(),
      (pos[v * 3 + 2] * 1e4).round(),
    );
    final ids = <(int, int, int), int>{};
    final at = <Vector3>[];
    int id(int v) => ids.putIfAbsent(key(v), () {
      at.add(Vector3(pos[v * 3], pos[v * 3 + 1], pos[v * 3 + 2]));
      return at.length - 1;
    });
    final count = <(int, int), int>{};
    for (var t = 0; t < pos.length ~/ 9; t++) {
      final v = [id(t * 3), id(t * 3 + 1), id(t * 3 + 2)];
      for (var k = 0; k < 3; k++) {
        final a = v[k], b = v[(k + 1) % 3];
        if (a == b) continue;
        final e = a < b ? (a, b) : (b, a);
        count[e] = (count[e] ?? 0) + 1;
      }
    }
    final next = <int, List<int>>{};
    for (final e in count.entries) {
      if (e.value.isEven) continue;
      (next[e.key.$1] ??= []).add(e.key.$2);
      (next[e.key.$2] ??= []).add(e.key.$1);
    }
    final rings = <List<(Vector3, Vector3)>>[];
    final seen = <int>{};
    for (final start in next.keys) {
      if (!seen.add(start)) continue;
      final ring = <(Vector3, Vector3)>[];
      final todo = [start];
      while (todo.isNotEmpty) {
        final a = todo.removeLast();
        for (final b in next[a]!) {
          if (a < b) ring.add((at[a], at[b]));
          if (seen.add(b)) todo.add(b);
        }
      }
      if (ring.length >= 3) rings.add(ring);
    }
    return rings;
  }

  void _bumper(double s, Vector3 size, Vector3 mid, double f) {
    final face = Vector3(f, 0, 0);
    final endX = f > 0 ? hi.x : lo.x;
    final c1 = _on(Vector3(endX, mid.y, s * size.z * 0.33), face);
    final c2 = _on(Vector3(endX, mid.y, -s * size.z * 0.12), face);
    final inward = Vector3(-f, 0, 0);
    hits.add(
      DamageHit(
        c1,
        0.2 + 0.05 * _k,
        <double>[0, 0.03, 0.07, 0.12][stage],
        inward,
      ),
    );
    if (stage >= 2) {
      hits.add(DamageHit(c2, 0.18, <double>[0, 0, 0.04, 0.075][stage], inward));
    }
    if (stage >= 3) {
      crumpleAt.add(c1);
      crumple = 0.04;
      crumpleReach = 0.45;
      // The struck corner shoved back.
      _shapes.add((p) {
        final t = ((p.z * s) / (size.z / 2)).clamp(0.0, 1.0);
        return Vector3(-f * 0.06 * t * t, 0, 0);
      });
    }
    if (stage >= 2) {
      // Hanging off: the struck end dropped, turned about the other end's
      // top, kept clear of the ground.
      final pivot = Vector3(mid.x, hi.y, -s * size.z / 2);
      var angle = stage == 2 ? 0.085 : 0.2;
      for (var i = 0; i < 12; i++) {
        final low = _lowest(_hang(pivot, s * angle), 0);
        if (low >= 0.02) break;
        angle *= 0.8;
      }
      final turn = _hang(pivot, s * angle);
      // (Wrecked: swung out at the loose end too.)
      final swing = stage >= 3 ? 0.06 : 0.0;
      _whole = (p) {
        final q = turn(p);
        final t = ((p.z * s) / (size.z / 2) + 1) / 2;
        return q + Vector3(f * swing * t.clamp(0.0, 1.0), 0, 0);
      };
    }
  }

  /// Turned by [a] about the car's length through [pivot].
  Vector3 Function(Vector3) _hang(Vector3 pivot, double a) {
    final c = math.cos(a), sn = math.sin(a);
    return (p) {
      final y = p.y - pivot.y, z = p.z - pivot.z;
      return Vector3(p.x, pivot.y + y * c - z * sn, pivot.z + y * sn + z * c);
    };
  }

  /// The lowest the part's points go under [move] (with dents of [extra]
  /// more below).
  double _lowest(Vector3 Function(Vector3) move, double extra) {
    var low = double.infinity;
    for (final (p, _) in _verts) {
      low = math.min(low, move(p).y - extra);
    }
    return low;
  }

  void _lid(double s, Vector3 size, Vector3 mid, {required bool bonnet}) {
    final up = Vector3(0, 1, 0);
    // (A bonnet's hinge is at its back, a boot lid's struck end at the
    // back of the car.)
    final front = bonnet ? hi.x : lo.x;
    final f = bonnet ? 1.0 : -1.0;
    final c1 = _on(
      Vector3(mid.x + f * size.x * 0.22, hi.y, s * size.z * 0.18),
      up,
    );
    hits.add(
      DamageHit(
        c1,
        0.17 + 0.04 * _k,
        <double>[0, 0.025, 0.055, 0.08][stage],
        -up,
      ),
    );
    if (stage >= 2) {
      final c2 = _on(Vector3(front - f * 0.06, hi.y, -s * size.z * 0.3), up);
      hits.add(DamageHit(c2, 0.15, <double>[0, 0, 0.02, 0.035][stage], -up));
      // Buckled: a ridge across it, its struck edge pushed in.
      final amp = stage == 2 ? 0.06 : 0.17;
      final push = stage == 2 ? 0.05 : 0.12;
      final twist = stage == 2 ? 0.15 : 0.45;
      _shapes.add((p) {
        // u: 0 at the hinge (or the lid's far end), 1 at the struck edge.
        final u = ((p.x - (front - f * size.x)) * f / size.x).clamp(0.0, 1.0);
        final ridge = math.max(0.0, 1 - (u - 0.55).abs() / 0.42);
        final across = (p.z / (size.z / 2)).clamp(-1.0, 1.0);
        final lift =
            amp *
            ridge *
            (1 - 0.3 * across * across) *
            (1 + twist * s * across);
        return Vector3(-f * push * u, lift, 0);
      });
    }
    if (stage >= 3) {
      crumpleAt.add(_on(Vector3(front, hi.y, s * size.z * 0.25), up));
      crumple = 0.04;
      crumpleReach = 0.4;
    }
  }

  /// A standing face at the car's end [f] (1: the front, -1: the back)
  /// pushed in.
  void _hatch(double s, Vector3 size, Vector3 mid, {required double f}) {
    final back = Vector3(f, 0, 0);
    final endX = f > 0 ? hi.x : lo.x;
    final c1 = _on(Vector3(endX, lo.y + size.y * 0.3, s * size.z * 0.25), back);
    final inward = Vector3(-f, 0, 0);
    hits.add(
      DamageHit(
        c1,
        0.18 + 0.05 * _k,
        <double>[0, 0.03, 0.065, 0.1][stage],
        inward,
      ),
    );
    if (stage >= 2) {
      final c2 = _on(
        Vector3(endX, lo.y + size.y * 0.18, -s * size.z * 0.2),
        back,
      );
      hits.add(
        DamageHit(
          c2,
          0.22,
          <double>[0, 0, 0.035, 0.055][stage],
          inward,
          stretch: Vector3(1, 0.4, 2.2),
        ),
      );
    }
    if (stage >= 3) {
      // The lower half pushed in, more on the struck side (a thin board,
      // a tailgate hinged at its foot over the bed floor: its top).
      final board = size.x < 0.08;
      _shapes.add((p) {
        final h = board ? hi.y - p.y : p.y - lo.y;
        final u = (1 - h / (size.y * 0.5)).clamp(0.0, 1.0);
        final across = (p.z / (size.z / 2)).clamp(-1.0, 1.0);
        return Vector3(-f * 0.1 * u * u * (1 + 0.4 * s * across), 0, 0);
      });
      crumpleAt.add(c1);
      crumple = 0.035;
      crumpleReach = 0.4;
    }
  }

  void _door(Vector3 size, Vector3 mid) {
    // (Its side by its name: a door's inner faces can outweigh its skin.)
    final s = part.endsWith('.left') ? -1.0 : 1.0;
    final skin = s > 0 ? hi.z : lo.z;
    final face = Vector3(0, 0, s);
    final inward = Vector3(0, 0, -s);
    final c1 = _on(
      Vector3(mid.x + size.x * 0.08, lo.y + size.y * 0.33, skin),
      face,
    );
    hits.add(
      DamageHit(
        c1,
        0.2 + 0.07 * _k,
        <double>[0, 0.035, 0.075, 0.12][stage],
        inward,
      ),
    );
    if (stage >= 2) {
      // A crease along it.
      final c2 = _on(
        Vector3(mid.x - size.x * 0.1, lo.y + size.y * 0.5, skin),
        face,
      );
      hits.add(
        DamageHit(
          c2,
          0.2,
          <double>[0, 0, 0.022, 0.035][stage],
          inward,
          stretch: Vector3(2.6, 0.35, 1),
        ),
      );
    }
    if (stage >= 3) {
      final c3 = _on(Vector3(hi.x - 0.08, lo.y + size.y * 0.2, skin), face);
      hits.add(DamageHit(c3, 0.16, 0.045, inward));
      crumpleAt.add(c1);
      crumple = 0.03;
      crumpleReach = 0.4;
    }
  }

  void _wing(double s, Vector3 size, Vector3 mid, double f) {
    final face = Vector3(0, 0, s);
    final skin = s > 0 ? hi.z : lo.z;
    final endX = f > 0 ? hi.x : lo.x;
    final c1 = _on(Vector3(endX - f * 0.1, lo.y + size.y * 0.6, skin), face);
    final inward = Vector3(-f * 0.4, 0, -s)..normalize();
    hits.add(
      DamageHit(
        c1,
        0.17 + 0.05 * _k,
        <double>[0, 0.028, 0.06, 0.09][stage],
        inward,
      ),
    );
    // (A long side, a van's or a truck's: struck along it too.)
    if (size.x > 0.9) {
      for (final (i, (fx, fy)) in const [
        (-0.08, 0.5),
        (-0.32, 0.35),
        (0.18, 0.72),
      ].indexed) {
        if (i > stage - 1) break;
        hits.add(
          DamageHit(
            _onFace(
              Vector3(mid.x + f * fx * size.x, lo.y + fy * size.y, skin),
              face,
            ),
            0.16 + 0.05 * _k,
            const [0.0, 0.022, 0.05, 0.08][stage],
            Vector3(0, 0, -s),
            stretch: i == 1 ? Vector3(2.2, 0.45, 1) : null,
          ),
        );
      }
    }
    if (stage >= 2) {
      // The corner pushed back and in.
      final back = stage == 2 ? 0.04 : 0.1;
      final into = stage == 2 ? 0.025 : 0.06;
      _shapes.add((p) {
        final u = ((p.x - (endX - f * size.x)) * f / size.x).clamp(0.0, 1.0);
        final w = _smooth((u - 0.45) / 0.55);
        return Vector3(-f * back * w, 0, -s * into * w);
      });
    }
    if (stage >= 3) {
      crumpleAt.add(_on(Vector3(endX, mid.y, skin), face));
      crumple = 0.04;
      crumpleReach = 0.45;
    }
  }

  static double _smooth(double t) {
    final c = t.clamp(0.0, 1.0);
    return c * c * (3 - 2 * c);
  }

  late final int _seed = damageHash('${source.body}/$part/$stage');

  /// How far [p]'s own bends move it, before the keeps and the whole
  /// part's move.
  Vector3 _bend(Vector3 p) {
    final d = Vector3.zero();
    for (final s in _shapes) {
      d.add(s(p));
    }
    for (final h in hits) {
      d.add(h.dent.move(p));
    }
    if (crumple > 0) {
      var w = 0.0;
      for (final c in crumpleAt) {
        final t = 1 - (p - c).length / crumpleReach;
        if (t > 0) w = math.max(w, t * t);
      }
      if (w > 0) {
        const fq = 9.0;
        d.add(
          Vector3(
                damageNoise(p.x * fq, p.y * fq, p.z * fq, _seed),
                // (Less up and down: thin rails and edges would spike.)
                crumpleDown
                    ? -0.4 *
                          damageNoise(
                            p.x * fq,
                            p.y * fq,
                            p.z * fq,
                            _seed + 7,
                          ).abs()
                    : 0.4 *
                          damageNoise(p.x * fq, p.y * fq, p.z * fq, _seed + 7),
                damageNoise(p.x * fq, p.y * fq, p.z * fq, _seed + 13),
              ) *
              (crumple * w),
        );
      }
    }
    return d;
  }

  /// Where [p] (car space) goes.
  Vector3 move(Vector3 p) {
    var keep = 1.0;
    final d = _bend(p);
    if (d.length2 > 0) {
      for (final k in _keeps) {
        keep = math.min(keep, k.factor(p));
        if (keep == 0) break;
      }
    }
    var q = p + d * keep;
    if (_whole case final w?) q = w(q);
    // (Never through the ground.)
    if (q.y < 0.015) q.y = math.min(p.y, 0.015);
    return q;
  }

  /// Whether [p] is bent (not only moved with the whole part).
  bool bends(Vector3 p) => _bend(p).length2 > 1e-6;

  /// How the faces are cut where they bend, by stage.
  double get _cutTo => const [0.0, 0.32, 0.24, 0.19][stage];

  /// [group] (the part's own pieces) at this stage.
  List<CarPiece> pieces(List<CarPiece> group) {
    final st = DamageStage.values[stage];
    String named(String n) => '$n.${st.name}';
    final out = <CarPiece>[];
    final r = DamageRng(_seed ^ 0x27d4eb2d);
    switch (kind) {
      case DamageKind.glass:
        _glass(group, out, r, named);
      case DamageKind.headlight || DamageKind.taillight:
        _lamp(group, out, r, named);
      case DamageKind.exhaust:
        _exhaust(group, out, named);
      default:
        for (final p in group) {
          final lamp = p.lamp != null || p.name.startsWith('lens.');
          final hangs = _hangs(p.name);
          _now = p;
          final mesh = bentMesh(
            p.mesh,
            p.position,
            hangs
                ? _loose(p)
                : p.name.startsWith('washer.')
                ? _nozzle(p)
                : move,
            // (What hangs is small, or leans whole: cut only where it is
            // long.)
            maxEdge:
                p.glass || lamp || p.plastic || p.name.startsWith('washer.')
                ? null
                : p.name == 'armour.bonnet'
                ? 0.12
                : isWholeArmour(p.name)
                ? _cutTo
                : isArmour(p.name)
                ? 0.4
                : _grimes(p.name)
                ? 0.16
                : hangs
                ? 0.5
                : _cutTo,
            bends: hangs ? (_) => true : bends,
            darken: stage >= 3 && p.lamp != null ? 0.35 : 1,
          );
          if (_grimes(p.name) && !lamp) _grime(mesh, p.position);
          out.add(_variant(p, named(p.name), mesh, dark: stage >= 3));
        }
        _now = null;
    }
    return out;
  }

  /// What is drawn from a picture of its own (the scrapes of the body's
  /// pages do not show on it): painted boards, signs, decorations.
  static bool _grimes(String n) =>
      n.startsWith('art.') ||
      n.startsWith('sign.') ||
      n.startsWith('decor.') ||
      isWeapon(n) ||
      isArmour(n) ||
      isDerby(n);

  /// Dirt and scorch in patches over [m]'s colours, more at each stage.
  void _grime(Mesh m, Vector3 at) {
    // (A weapon is dark as it is: burnt less, or its shape is lost.)
    final burnt = kind == DamageKind.weapon
        ? const [1.0, 0.85, 0.74, 0.62][stage]
        : const [1.0, 0.78, 0.6, 0.42][stage];
    final cols = m.colors!, from = const [9.0, 0.45, 0.15, -0.15][stage];
    for (var t = 0; t + 2 < m.vertexCount; t += 3) {
      final c = at.clone();
      for (var k = 0; k < 3; k++) {
        final i = (t + k) * 3;
        c.add(
          Vector3(m.positions[i], m.positions[i + 1], m.positions[i + 2]) / 3.0,
        );
      }
      final n = damageNoise(c.x * 4.5, c.y * 4.5, c.z * 4.5, _seed + 60);
      final f = damageNoise(c.x * 17, c.y * 17, c.z * 17, _seed + 61);
      final dark = n + 0.35 * f > from ? burnt * (1 + 0.15 * f) : 1 - 0.05 * _k;
      for (var k = 0; k < 3; k++) {
        final was = cols[t + k];
        int ch(int sh) => (((was >> sh) & 255) * dark).round().clamp(0, 255);
        cols[t + k] = (was & 0xFF000000) | ch(16) << 16 | ch(8) << 8 | ch(0);
      }
    }
  }

  CarPiece _variant(
    CarPiece p,
    String name,
    Mesh mesh, {
    bool dark = false,
    bool? glass,
    int? tint,
    bool keepTint = true,
  }) => CarPiece(
    name,
    mesh,
    position: p.position.clone(),
    glass: glass ?? p.glass,
    mover: p.mover,
    extra: p.extra,
    tint: keepTint ? p.tint : tint,
    paint: p.paint,
    plastic: glass == false ? false : p.plastic,
    engine: p.engine,
    // (Drawn from the cabin's page, as its good self is: the shop box.)
    cabin: p.cabin,
    room: p.room,
    damagePart: part,
    stage: stage,
    base: p.base ?? p.name,
    // (Only a lamp goes dark.)
    dark: dark && p.lamp != null,
  );

  /// How a wiper is bent: up off the glass, more towards its blade's end,
  /// and buckled along it; never into the glass.
  Vector3 Function(Vector3) _wiper(CarPiece p) {
    final pane = ScreenPane.of(source.pieces)!;
    final m = p.mesh;
    final pts = [
      for (var i = 0; i < m.vertexCount; i++)
        Vector3(
          m.positions[i * 3],
          m.positions[i * 3 + 1],
          m.positions[i * 3 + 2],
        )..add(p.position),
    ];
    final foot = pane.at(0, 0);
    double off(Vector3 v) => (v - foot).dot(pane.out);
    // Its two ends: the hinge's stands higher off the glass.
    final a = pts.reduce(
      (x, y) => (y - pts.first).length2 > (x - pts.first).length2 ? y : x,
    );
    final b = pts.reduce((x, y) => (y - a).length2 > (x - a).length2 ? y : x);
    double top(Vector3 end) => [
      for (final v in pts)
        if ((v - end).length < 0.05) off(v),
    ].reduce(math.max);
    final (hinge, end) = top(a) > top(b) ? (a, b) : (b, a);
    final way = end - hinge, long = way.length;
    way.normalize();
    // (Under a guard over the glass there is hardly room to bend.)
    final guarded = source.pieces.any(
      (p) => isArmour(p.name) && armourPartOf(p) == armourScreenPart,
    );
    final lift = guarded
        ? 0.002 * stage
        : const [0.0, 0.012, 0.035, 0.08][stage];
    final wave = guarded ? 0.0 : const [0.0, 0.0, 0.006, 0.014][stage];
    return (q) {
      final t = ((q - hinge).dot(way) / long).clamp(0.0, 1.0);
      return q +
          pane.out *
              (lift * t * t + wave * t * (1 + math.sin(t * 11 + _seed % 7)));
    };
  }

  /// A washer's nozzle: its foot with the panel, its tip knocked over.
  Vector3 Function(Vector3) _nozzle(CarPiece p) {
    final m = p.mesh;
    Vector3 at(int i) => Vector3(
      m.positions[i * 3],
      m.positions[i * 3 + 1],
      m.positions[i * 3 + 2],
    )..add(p.position);
    // (Its four faces all meet at its tip.)
    Vector3? tip;
    for (var i = 0; i < m.vertexCount && tip == null; i++) {
      var n = 0;
      for (var j = 0; j < m.vertexCount; j++) {
        if ((at(j) - at(i)).length2 < 1e-12) n++;
      }
      if (n >= 4) tip = at(i);
    }
    final over = Vector3(0, 0, const [0.0, 0.004, 0.008, 0.012][stage]);
    return (q) =>
        tip != null && (q - tip).length2 < 1e-10 ? move(q) + over : move(q);
  }

  void _glass(
    List<CarPiece> group,
    List<CarPiece> out,
    DamageRng r,
    String Function(String) named,
  ) {
    final glass = [
      for (final p in group)
        if (p.glass) p,
    ];
    for (final p in group) {
      if (p.name.startsWith('wiper.')) {
        // (Bent off the glass; still there when the glass is gone.)
        final mesh = bentMesh(
          p.mesh,
          p.position,
          _wiper(p),
          maxEdge: 0.09,
          bends: (_) => true,
        );
        out.add(_variant(p, named(p.name), mesh));
      } else if (stage < 3) {
        out.add(_variant(p, named(p.name), p.mesh));
      }
    }
    // Cracks over each pane, or teeth left in its frame.
    for (final p in glass) {
      final flat = FlatGlass.of([(p.mesh, p.position)]);
      if (flat.isEmpty) continue;
      final (x0, y0, x1, y1) = flat.box;
      final w = x1 - x0, h = y1 - y0;
      final marks = GlassMarks(flat, _crackTexel, 0xFFE9EEF0);
      if (stage == 3) {
        glassTeeth(marks, r, deepest: math.min(0.1, 0.3 * math.min(w, h)));
      } else {
        final c = (
          r.range(x0 + w * 0.3, x1 - w * 0.3),
          r.range(y0 + h * 0.3, y1 - h * 0.25),
        );
        final small = math.min(w, h);
        if (stage == 1) {
          crackStar(
            marks,
            c,
            r,
            arms: 4,
            reach: math.min(0.09, small * 0.3),
            width: 0.01,
          );
        } else {
          crackStar(
            marks,
            c,
            r,
            arms: 7,
            reach: math.min(0.55, small * 0.75),
            rings: 1,
            width: 0.013,
          );
          if (w * h > 0.35) {
            final c2 = (
              r.range(x0 + w * 0.15, x1 - w * 0.15),
              r.range(y0 + h * 0.2, y1 - h * 0.2),
            );
            crackStar(marks, c2, r, arms: 4, reach: small * 0.3);
          }
        }
      }
      if (marks.isEmpty) continue;
      // (Teeth are glass; cracks are drawn over it, in the page's
      // silver.)
      final teeth = stage == 3;
      out.add(
        CarPiece(
          named('${p.name}.${teeth ? 'shards' : 'cracks'}'),
          marks.mesh(),
          mover: p.mover,
          glass: teeth,
          tint: teeth ? p.tint : null,
          damagePart: part,
          stage: stage,
          base: '${p.name}.${teeth ? 'shards' : 'cracks'}',
        ),
      );
    }
  }

  void _lamp(
    List<CarPiece> group,
    List<CarPiece> out,
    DamageRng r,
    String Function(String) named,
  ) {
    final f = kind == DamageKind.headlight ? 1.0 : -1.0;
    final push = [0.0, 0.0, 0.008, 0.02][stage];
    Vector3 shove(Vector3 p) => p + Vector3(-f * push, 0, 0);
    for (final p in group) {
      final clear = p.glass || p.plastic;
      if (clear && stage == 3) continue;
      final mesh = push == 0 && stage < 3
          ? p.mesh
          : bentMesh(
              p.mesh,
              p.position,
              stage < 3 || p.lamp != null || clear
                  ? shove
                  : (q) =>
                        shove(q) +
                        Vector3(
                              damageNoise(q.x * 30, q.y * 30, q.z * 30, _seed),
                              damageNoise(
                                q.x * 30,
                                q.y * 30,
                                q.z * 30,
                                _seed + 3,
                              ),
                              damageNoise(
                                q.x * 30,
                                q.y * 30,
                                q.z * 30,
                                _seed + 5,
                              ),
                            ) *
                            0.008,
              darken: stage >= 3 && p.lamp != null ? 0.3 : 1,
            );
      out.add(_variant(p, named(p.name), mesh, dark: stage >= 3));
    }
    // The lens (and a clear cover) cracked, or gone but for teeth.
    for (final p in group) {
      if (!(p.glass || p.plastic) || p.name.startsWith('cover.')) continue;
      final flat = FlatGlass.of([
        (p.mesh, p.position + Vector3(-f * push, 0, 0)),
      ]);
      if (flat.isEmpty) continue;
      final (x0, y0, x1, y1) = flat.box;
      final w = x1 - x0, h = y1 - y0;
      final marks = GlassMarks(flat, _crackTexel, 0xFFE9EEF0);
      if (stage == 3) {
        glassTeeth(marks, r, deepest: math.min(0.04, 0.35 * math.min(w, h)));
      } else {
        final c = (
          r.range(x0 + w * 0.25, x1 - w * 0.25),
          r.range(y0 + h * 0.25, y1 - h * 0.25),
        );
        crackStar(
          marks,
          c,
          r,
          arms: stage == 1 ? 3 : 6,
          reach: math.min(w, h) * (stage == 1 ? 0.35 : 0.9),
          rings: stage == 1 ? 0 : 1,
          width: 0.008,
        );
      }
      if (marks.isEmpty) continue;
      final teeth = stage == 3;
      out.add(
        CarPiece(
          named('${p.name}.${teeth ? 'shards' : 'cracks'}'),
          marks.mesh(),
          mover: p.mover,
          glass: teeth,
          plastic: teeth && p.plastic,
          tint: teeth ? p.tint : null,
          damagePart: part,
          stage: stage,
          base: '${p.name}.${teeth ? 'shards' : 'cracks'}',
        ),
      );
    }
  }
}

/// The texel cracks show: the middle of the chrome swatch (a pale
/// silver), 0..1.
final (double, double) _crackTexel = (
  Atlas.chrome.mid.$1 / pageTexels,
  Atlas.chrome.mid.$2 / pageTexels,
);

/// [pieces] (a car with nothing damaged, on [body]) with each part
/// [damage] names at its stage: the part's pieces swapped for that
/// stage's, in their place in the list.
List<CarPiece> damagedPieces(
  List<CarPiece> pieces,
  String body,
  Map<String, String> damage, {
  DamageSource? source,
}) {
  if (damage.isEmpty) return pieces;
  final src = source ?? DamageSource(pieces, body);
  final out = <CarPiece>[];
  final done = <String>{};
  for (final p in pieces) {
    final part = damagePartOf(p, body);
    final stage = part == null ? 0 : DamageStage.of(damage[part]).index;
    if (part == null || stage == 0) {
      out.add(p);
      continue;
    }
    if (done.add(part)) out.addAll(src.stagePieces(part, stage));
  }
  return out;
}
