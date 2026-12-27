// The creators' real lists: every id they make that could have a sound,
// read from the creators themselves (not from their source text), with
// the moments their exports already mark.
import 'package:car_kit/car_kit.dart';
import 'package:character_creator/src/glb_moves.dart';
import 'package:character_creator/src/render.dart';
import 'package:character_creator/src/moves/moves.dart';
import 'package:character_creator/src/moves/moves_more.dart' show jumpTimings;
import 'package:character_kit/facet.dart';
import 'package:item_kit/item_kit.dart';
import 'package:lighting_kit/lighting_kit.dart' show lightingLooks;
import 'package:monster_kit/monster_kit.dart';
import 'package:ride_kit/ride_kit.dart';
import 'package:room_kit/room_kit.dart';
import 'package:vehicle_kit/vehicle_kit.dart';
import 'package:vfx_kit/vfx_kit.dart';

typedef Lists = Map<String, List<Map<String, Object?>>>;

num _r(num x) => (x * 1000).round() / 1000;

Map<String, Object?> _entry(
  String id,
  String label, {
  Map<String, Object?> more = const {},
  List<Map<String, Object?>> cues = const [],
}) => {'id': id, ...more, if (cues.isNotEmpty) 'cues': cues};

/// The moments a move's own clip marks, on the standard figure.
List<Map<String, Object?>> _moveCues(Map<String, Object?> x) => [
  for (final e in (x['events'] as List? ?? const []).cast<Map>())
    if (e['t'] != null)
      {
        't': _r(e['t'] as num),
        'cue': '${e['event'] ?? 'effect'}',
        if (e['effect'] != null) 'effect': e['effect'],
      },
  if (x['handoffAt'] != null)
    {'t': _r(x['handoffAt']! as num), 'cue': 'handoff'},
];

List<Map<String, Object?>> moveList() {
  final model = buildModelJob((
    facetBaseDesigns.first.toJson(),
    FacetLook.ps1.index,
  ));
  final cues = <String, List<Map<String, Object?>>>{};
  final groups = <String, Object?>{};
  for (final l in [Loadout.unarmed, Loadout.vape]) {
    for (final c in glbClips(model, all: true, loadout: l)) {
      final id = c.extras['moveId']! as String;
      cues.putIfAbsent(id, () => _moveCues(c.extras));
      groups[id] = '${c.extras['scene']}/${c.extras['group']}';
    }
  }
  return [
    for (final m in moves)
      _entry(
        m.id,
        m.label,
        more: {
          'seconds': _r(m.duration),
          'loop': m.loop,
          'group': groups[m.id] ?? 'brush',
        },
        cues: [
          if (jumpTimings[m.id] case final j?) ...[
            {'t': j.takeOff, 'cue': 'takeOff'},
            {'t': j.land, 'cue': 'land'},
          ],
          ...?cues[m.id],
        ],
      ),
  ];
}

Lists realLists() => {
  'move': moveList(),
  for (final t in MonsterKit.types.values)
    'monster:${t.id}': [
      for (final c in buildMonsterModel(t.start).clips)
        _entry(
          c.id,
          c.label,
          more: {'seconds': _r(c.duration), 'loop': c.loop, 'group': c.group},
          cues: [
            for (final (at, what, _) in c.events) {'t': _r(at), 'cue': what},
          ],
        ),
    ],
  'effect': [
    for (final e in vfxLibrary)
      _entry(
        e.name,
        e.name,
        more: {'seconds': _r(e.frames / e.fps), 'loop': e.loop},
      ),
  ],
  'energy': [for (final a in energyAttacks) _entry(a.id, a.label)],
  'weapon': [
    for (final t in weaponTypes)
      _entry(t.id, t.label, more: {'group': t.kind.name}),
  ],
  'itemFamily': [for (final f in itemFamilies) _entry(f.id, f.label)],
  'itemType': [
    for (final (i, f) in itemFamilies.indexed)
      // Accessories, food and bags name the potion's shapes as their
      // main slot: the family's own entry covers them.
      if (!itemFamilies.take(i).any((g) => g.main == f.main))
        if (slotOf(f) case final s?)
          for (final o in s.options)
            _entry('${f.id}:${o.id}', o.label, more: {'group': f.id}),
  ],
  'roomObject': [
    for (final o in roomObjects)
      _entry(
        o.id,
        o.label,
        more: {
          'group': o.group,
          if (o.tags.sound != null) 'sound': o.tags.sound,
          if (o.tags.trigger != null) 'trigger': o.tags.trigger,
          if (o.tags.breaks != null) 'breaks': o.tags.breaks!.kind,
          if (o.tags.water != null) 'water': true,
          if (o.tags.ride != null) 'ride': o.tags.ride!.kind,
          if (o.tags.states.isNotEmpty) 'states': o.tags.states,
          if (o.tags.seats.isNotEmpty) 'seat': true,
          if (o.tags.readable != null) 'readable': o.tags.readable,
        },
      ),
  ],
  'opening': [
    _entry('door', 'Plain door', more: {'group': 'door'}),
    _entry('window', 'Plain window', more: {'group': 'window'}),
    for (final s in openingStyles)
      _entry(s.id, s.label, more: {'group': s.kind.name, 'leaf': s.leaf}),
  ],
  'ground': [
    for (final f in roomFinishes)
      if (f.uses.contains(FinishUse.floor)) _entry(f.id, f.label),
  ],
  'dungeon': [for (final k in dungeonKinds) _entry(k, k)],
  // A room's own id is its name: that is what its export carries.
  'room': [
    for (final d in roomSamples)
      _entry(d.name, d.name, more: {if (d.outdoor) 'outdoor': true}),
    for (final r in apartmentBuilding.rooms)
      _entry(r.design.name, r.design.name, more: {'group': 'apartments'}),
  ],
  'backdrop': [
    for (final b in AreaBackdrop.values)
      if (b != AreaBackdrop.none) _entry(b.name, b.label),
  ],
  'battleBackdrop': [
    for (final b in BattleBackdrop.values)
      if (b != BattleBackdrop.none) _entry(b.name, b.label),
  ],
  'timeOfDay': [for (final t in DayTime.values) _entry(t.name, t.name)],
  'look': [
    for (final l in lightingLooks)
      _entry(
        l.id,
        l.label,
        more: {
          if (l.weather != null) 'weather': l.weather,
          if (l.wet) 'wet': true,
        },
      ),
  ],
  'weather': [
    for (final w in {for (final l in lightingLooks) ?l.weather}) _entry(w, w),
  ],
  'ride': [for (final t in RideKit.types.values) _entry(t.id, t.label)],
  'carBody': [for (final b in carBodies) _entry(b.id, b.label)],
  'carPart': [
    for (final s in CarKit.slots)
      if (s.id != 'body')
        for (final o in s.options)
          _entry(
            '${s.id}:${o.id}',
            '${s.label}: ${o.label}',
            more: {'group': s.id},
          ),
  ],
  'vehicle': [for (final c in chassisIds) _entry(c, c)],
};

ItemSlot? slotOf(ItemFamily f) {
  for (final s in itemSlots) {
    if (s.id == f.main) return s;
  }
  return null;
}
