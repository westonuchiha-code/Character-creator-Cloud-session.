// Everything the creators can make, printed from their own lists and
// pages: CATALOGUE.md (how to use it, which creator, which exporter) and
// one file a creator in catalogue/. Written by tool/catalogue_test.dart;
// test/catalogue_test.dart says when it is out of date.
import 'package:car_kit/acts.dart' show carActs;
import 'package:car_kit/car_kit.dart';
import 'package:character_creator/src/backdrops/backdrop.dart';
import 'package:character_creator/src/effects_page.dart';
import 'package:character_creator/src/glb_moves.dart' show gameClips;
import 'package:character_creator/src/held_props.dart';
import 'package:character_creator/src/moves/moves.dart' show Move, moves;
import 'package:character_creator/src/moves_picker.dart';
import 'package:character_creator/src/realistic/realistic_face.dart';
import 'package:character_creator/src/realistic/realistic_wear.dart';
import 'package:character_creator/src/realistic/shooters.dart';
import 'package:character_creator/src/rooms/room_tabs.dart';
import 'package:character_kit/facet.dart';
import 'package:character_kit/realistic.dart';
import 'package:font_kit/font_kit.dart';
import 'package:game_ui_kit/game_ui_kit.dart';
import 'package:item_kit/item_kit.dart';
import 'package:lighting_kit/lighting_kit.dart';
import 'package:monster_kit/monster_kit.dart';
import 'package:ride_kit/ride_kit.dart';
import 'package:room_kit/room_kit.dart';
import 'package:sfx_kit/sfx_kit.dart';
import 'package:skid_kit/skid_kit.dart';
import 'package:vehicle_kit/vehicle_kit.dart';
import 'package:vfx_kit/vfx_kit.dart';

import 'pages.dart';
import 'sheet.dart';
import 'walk.dart';

/// How the files are written again.
const rewrite =
    'cd apps/character_creator && flutter test tool/catalogue_test.dart';

/// Which sheets make each file, quickest to tell apart by [Sheet.file].
final Map<String, Sheet Function()> catalogueSheets = {
  'characters.md': _characters,
  'characters_non_anime.md': _nonAnime,
  'moves.md': _moves,
  'weapons.md': _weapons,
  'items.md': _items,
  'rooms.md': _rooms,
  'monsters.md': _monsters,
  'cars.md': _cars,
  'vehicles.md': _vehicles,
  'rides.md': _rides,
  'effects.md': _effects,
  'game_ui.md': _gameUi,
  'sounds.md': _sounds,
  'fonts.md': _fonts,
  'lighting.md': _lighting,
};

String _ways(Iterable<String> names) => Sheet.joined(names);

// ---- people

Names _facetNames(Iterable<FacetPart> Function(PartSlot s) list) {
  final n = Names();
  for (final s in PartSlot.values) {
    for (final p in list(s)) {
      final bodies = [
        for (final b in FacetParts.inSlot(PartSlot.body))
          if (p.fits.contains(b.id)) b.label.toLowerCase(),
      ];
      final note = [
        if (bodies.isNotEmpty) 'fits ${bodies.join(', ')} only',
        if (p.colorways.isNotEmpty) _ways(p.colorways.map((c) => c.name)),
      ].join('; ');
      n.add(s.name, p.label, p.id, note);
      // (A jacket is a top, worn over one.)
      if (s == PartSlot.top) n.add('outer', p.label, p.id, note);
    }
  }
  return n;
}

bool _worn(SeenRow r, Names n) =>
    r.row.label == 'Colourway' && !r.page.startsWith('Hair');

Sheet _characters() {
  final s = Sheet(
    'characters.md',
    'Characters (the anime-style creator)',
    'Bodies, faces, hair, clothes, hats, glasses, jewels, bags, prints, '
        'outfits and ready-made people. After a piece: its colourways; any '
        'piece also takes colours of your own. The design is a '
        '`CharacterDesign` (`packages/character_kit`), its JSON field in '
        'brackets after a row.',
  );
  final n = _facetNames(FacetParts.inSlot);
  final rows = characterRows();
  String? slot(SeenRow r) => switch (r.row.label) {
    'Body' => 'body',
    'Change into' => 'top',
    'Made of' || 'Lenses' || 'Plastic' || 'Finish' => null,
    _ when r.page.startsWith('Face') && r.place?.startsWith('face') != false =>
      null,
    _ when r.page.startsWith('Prints') => null,
    'Hair jewels' => 'locks',
    _ when r.place?.startsWith('colors') ?? false => null,
    _ => r.place?.split('.').last,
  };
  s.pages(
    rows,
    names: n,
    slotOf: slot,
    skip: (r) =>
        _worn(r, n) ||
        r.page.startsWith('Gear') ||
        r.row.label == 'Change into',
    leftovers: false,
  );
  final seen = <String>{
    for (final r in rows)
      for (final c in r.choices.values)
        if (n.find(slot(r), c.label, r.idOf(c)) case final f?)
          '${slot(r) == 'outer' ? 'top' : slot(r)}/${f.$1}',
  };
  final rest = [
    for (final p in PartSlot.values)
      for (final x in FacetParts.inSlot(p))
        // (Eyes are the face's, listed there.)
        if (p != PartSlot.eyes && !seen.contains('${p.name}/${x.id}')) x,
  ];
  if (rest.isNotEmpty) {
    s.head('In the kit, not met on the pages');
    for (final x in rest) {
      s.thing(x.label, x.id, 'slot `${x.slot.name}`');
    }
  }
  s.head('Skin colours');
  s.together('Skin (`skin`)', skinTones.map((t) => (t.label, t.id)));
  s.head('Hair colourways');
  s.together('Hair', hairColorways.map((c) => (c.name, null)));
  s.head('Moods');
  s.say('Every character file carries a face for each.');
  s.together('Mood', Mood.values.map((m) => (m.name, null)));
  s.head('Backdrops of the preview and pictures');
  s.together('Backdrop', Backdrop.values.map((b) => (b.label, b.name)));
  return s;
}

Sheet _nonAnime() {
  final s = Sheet(
    'characters_non_anime.md',
    'Characters (the non-anime creator)',
    'Low-poly people as consoles of the early 2000s drew them. The design '
        'is a `RealisticDesign` (`packages/character_kit`, '
        '`realistic.dart`). They use the same moves (moves.md) and weapons '
        '(weapons.md) as the others.',
  );
  s.head('Body');
  s.together('Body', RealisticSex.values.map((x) => (x.label, x.name)));
  s.line(
    '**Sliders**: Height, Head, Legs, Shoulders, Build, '
    '${[...BodyTweaks.labels.values, ...RBodyShape.labels.values].join(', ')}',
  );
  s.head('Face');
  s.line(
    '**Face**: ${RFaceArt.women} women\'s and '
    '${RFaceArt.heads - RFaceArt.women} men\'s whole faces (`face.head` '
    '0 to ${RFaceArt.heads - 1}, the women first), on either body',
  );
  s.line('**Skin tone**: ${RFaceArt.tones}, or the face\'s own');
  for (final p in RFacePart.values) {
    s.line('**${p.label}**: ${RFaceArt.parts}, or the face\'s own');
  }
  s.together('Beard', RBeard.values.map((x) => (x.label, x.name)));
  s.line('**Moustache**: on or off');
  s.together('Creature eyes', RIris.values.map((x) => (x.label, x.name)));
  s.together('Teeth', RTeeth.values.map((x) => (x.label, x.name)));
  final n = _facetNames(FacetParts.lowIn);
  s.pages(
    realisticRows(),
    names: n,
    slotOf: (r) {
      if (!r.page.startsWith('Clothes')) return null;
      for (final p in realisticWearPages) {
        if (r.page.endsWith('> ${p.label}') && r.row.label == p.label) {
          return p.slot?.name;
        }
      }
      return null;
    },
    skip: (r) => r.row.label == 'Colourway',
  );
  s.head('Skin colours');
  s.together('Skin', skinTones.map((t) => (t.label, t.id)));
  s.head('Ready-made people with guns (`shooters`)');
  for (final x in shooters) {
    s.thing(x.label, x.id);
  }
  return s;
}

Sheet _moves() {
  final s = Sheet(
    'moves.md',
    'Moves and poses',
    'Every move any character can play (both creators), as the Moves page '
        'groups them. A move marked `*` is in every character file; the '
        'others go in with "all moves" or when a game pack picks them. '
        '(loop): it goes round.',
  );
  final met = <String>{};
  void list(String name, Iterable<Move> all) {
    s.head(name);
    for (final m in all) {
      final first = met.add(m.id);
      final star = gameClips.containsKey(m.id) ? '*' : '';
      final text =
          '${m.label} `${m.id}`$star'
          '${m.loop ? ' (loop)' : ' (${m.duration.toStringAsFixed(1)} s)'}';
      if (first) s.things++;
      s.line(first ? text : '$text, also above');
    }
  }

  for (final (name, all) in moveGroups) {
    list(name, all);
  }
  final rest = moves.where((m) => !met.contains(m.id)).toList();
  if (rest.isNotEmpty) list('More moves, in no group of the page', rest);
  s.head('Poses for portraits');
  for (final p in portraitPoses) {
    s.thing(p.label, p.id);
  }
  s.head('Things held in some moves');
  for (final p in heldProps) {
    s.thing(p.label, p.id, 'in ${p.moves.join(', ')}');
  }
  return s;
}

Sheet _weapons() {
  final s = Sheet(
    'weapons.md',
    'Weapons, shields, guns, vape wands, brushes and sticks',
    'Ready-made ones first, then the parts to build your own. The design is '
        'a `WeaponDesign` (`packages/character_kit`).',
  );
  for (final k in WeaponKind.values) {
    s.head('Ready-made: ${k.name}');
    for (final t in weaponTypesOf(k)) {
      s.thing(
        t.label,
        t.id,
        _ways(t.colourways.map((c) => '${c.label} `${c.id}`')),
      );
    }
  }
  for (final k in WeaponKind.values) {
    final n = Names();
    for (final slot in WeaponSlot.values) {
      for (final p in weaponPartsOf(slot)) {
        n.add(
          slot.name,
          p.label,
          p.id,
          p.options.isEmpty
              ? ''
              : 'options ${p.options.map((o) => o.label).join(', ')}',
        );
      }
    }
    s.pages(
      [
        for (final r in weaponRows(k))
          SeenRow('${_cap(k.name)}: ${r.page}', r.row, r.shownWith)
            ..choices.addAll(r.choices),
      ],
      names: n,
      slotOf: (r) {
        final p = r.place;
        return p != null && p.startsWith('parts.') ? p.substring(6) : null;
      },
      // (The ready-made ones and their colours are listed above.)
      skip: (r) =>
          r.row.id == 'weaponKind' ||
          r.place == 'type' ||
          r.row.label == 'Colourway',
      leftovers: false,
    );
  }
  return s;
}

String _cap(String s) => '${s[0].toUpperCase()}${s.substring(1)}';

// ---- things

Sheet _items() {
  final s = Sheet(
    'items.md',
    'Items',
    'Everything to pick up, use, sell or collect: ready-made ones, then '
        'each family\'s parts to build your own. The design is a '
        '`GameItemDesign` (`packages/item_kit`); a part is '
        '`parts.<slot>: <id>`.',
  );
  for (final f in itemFamilies.where((f) => f.ready)) {
    s.head('Ready-made: ${f.label} (`${f.id}`)');
    s.together('By name', [
      for (final d in gameItemPresets)
        if (d.family == f.id) (d.name, null),
    ]);
  }
  for (final (fam, label, _) in plainFamilies) {
    s.head('Kinds of ${label.toLowerCase()} (`${fam}Kind`)');
    s.say('After each: its colourways (`${fam}Way`: `<kind>.<way>`).');
    for (final k in plainKindsOf(fam)) {
      s.thing(
        k.label,
        k.id,
        [
          _ways(k.ways.map((w) => '${w.label} `${w.id}`')),
          if (k.note.isNotEmpty) k.note,
        ].join('; '),
      );
    }
  }
  final n = Names();
  for (final slot in ItemKit.slots) {
    for (final o in slot.options) {
      n.add(slot.id, o.label, o.id, o.note);
    }
  }
  final plain = {for (final (f, _, _) in plainFamilies) f};
  for (final f in itemFamilies.where((f) => f.ready)) {
    s.pages(
      [
        for (final r in itemRows(f.id))
          if (r.row.id != 'family' && r.row.label != 'What it is')
            SeenRow('${f.label}: ${r.page}', r.row, r.shownWith)
              ..choices.addAll(r.choices),
      ],
      names: n,
      skip: (r) =>
          r.choices.length >= 20 &&
              r.choices.keys.toSet().containsAll(
                itemFamilies.where((f) => f.ready).map((f) => f.label),
              ) ||
          plain.contains(f.id) &&
              const {'Kind', 'Colourway'}.contains(r.row.label),
      leftovers: false,
    );
  }
  return s;
}

Sheet _rooms() {
  final s = Sheet(
    'rooms.md',
    'Rooms, places, buildings, roads and tracks',
    'Ready-made rooms and areas, objects by page, finishes, buildings, '
        'dungeons, then every row of the Room Creator\'s pages. The design '
        'is a `RoomDesign` (`packages/room_kit`); an object is '
        '`items[].type: <id>`, its colourway `items[].colourway`.',
  );
  s.head('Ready-made rooms and areas (`roomSamples`)');
  for (final d in roomSamples) {
    s.thing(
      d.name,
      null,
      '${d.openSky
          ? 'a walled yard'
          : d.outdoor
          ? 'outdoors'
          : 'indoors'}, '
      '${Sheet.metres(d.width * RoomDesign.cell)} x ${Sheet.metres(d.depth * RoomDesign.cell)} m',
    );
  }
  s.head('Ready-made whole places (`roomBuildings`)');
  for (final b in roomBuildings) {
    s.thing(b.name, null, '${b.rooms.length} rooms');
  }
  s.together('Kinds of dungeon to make from a number', [
    for (final k in dungeonKinds) (k, null),
  ]);

  final groups = {for (final o in roomObjects) o.group};
  final shared = {for (final c in worldColourways) c.id};
  s.head('Object colourways any object may take');
  s.say(
    'An object lists its own below; (world) means its first look and '
    'three or four of these.',
  );
  s.together('Colourway', worldColourways.map((c) => (c.label, c.id)));
  s.head('Object styles');
  s.say(
    'An object is made in the cartoon style (for the anime characters) '
    'unless its line says realistic (for the non-anime ones). An exported '
    "object's `style` says which, and `otherStyles` names the same thing in "
    'another style.',
  );
  s.together('Style', ObjectStyle.values.map((x) => (x.label, x.name)));
  s.together('In the realistic style', [
    for (final o in roomObjects)
      if (o.isRealistic) (o.label, o.id),
  ]);
  for (final g in groups) {
    s.head('Objects: $g');
    for (final o in roomObjects.where((o) => o.group == g)) {
      final ways = colourwaysOf(o).skip(1).toList();
      final own = ways.where((w) => !shared.contains(w.id));
      final t = o.tags;
      s.thing(
        o.label,
        o.id,
        [
          if (o.isRealistic) 'realistic style',
          if (o.versionOf case final v?) 'its cartoon one `$v`',
          '${Sheet.metres(o.w * RoomDesign.cell)} x ${Sheet.metres(o.d * RoomDesign.cell)} '
              'x ${Sheet.metres(o.height)} m',
          if (o.mount != RoomMount.floor) 'on the ${o.mount.name}',
          if (t.stateList case final l? when l.isNotEmpty)
            'states ${l.join(', ')}',
          // (Past the one it has as it comes: the swap, unless it is drawn
          // the same and so not offered, then the more looks.)
          if ([if (!t.swapAlike) ?t.swap, ...?t.looks] case final l
              when l.isNotEmpty)
            'more looks ${l.join(', ')}',
          if (t.breaks != null) 'breaks',
          if (own.isNotEmpty)
            'colours ${_ways(own.map((w) => w.label))}'
          else if (ways.isNotEmpty)
            '(world)',
        ].join('; '),
      );
    }
  }
  s.head('Dungeon workings');
  s.together('Workings', dungeonWorkings.map((o) => (o.label, o.id)));
  s.head('Road signs');
  for (final x in roadSignSets) {
    s.together(
      '${x.label} (`${x.object}`)',
      x.signs.map((r) => (r.label, r.id)),
    );
  }

  final all = <String, RoomFinish>{
    for (final f in [...roomFinishes, ...groundFinishes]) f.id: f,
  };
  s.head('Finishes: floors, walls, ceilings and grounds');
  s.say('After each: where it goes.');
  for (final f in all.values) {
    s.thing(f.label, f.id, f.uses.map((u) => u.name).join(', '));
  }
  for (final u in FinishUse.values) {
    s.known(
      finishesFor(u).map((f) => f.label),
      'any of Finishes, above, that says ${u.name}',
    );
  }
  s.head('Doors, windows and gaps');
  s.together('Opening', openingStyles.map((o) => (o.label, o.id)));
  s.head('Buildings');
  s.together('Kind', BuildingType.values.map((t) => (t.label, t.name)));
  s.together('Style', BuildingStyle.values.map((t) => (t.label, t.name)));
  s.together('Colourway', buildingColourways.map((t) => (t.label, t.id)));
  s.together('Sign picture', shopSigns.map((t) => (t.label, t.id)));
  s.head('Skies');
  s.together('Sky', roomSkies.map((x) => (x.$2, null)));
  s.together('Horizon', roomHorizons.map((x) => (x.$2, null)));
  s.together('Glow', roomGlows.map((x) => (x.$2, null)));

  final n = Names();
  for (final f in all.values) {
    n.add('finish', f.label, f.id);
  }
  s.pages(
    [
      for (final r in roomRows())
        SeenRow('Page ${r.page}', r.row, r.shownWith)
          ..choices.addAll(r.choices),
    ],
    names: n,
    slotOf: (r) => r.row.label == 'Paint with' ? 'finish' : null,
    leftovers: false,
  );
  return s;
}

Sheet _monsters() {
  final s = Sheet(
    'monsters.md',
    'Monsters',
    'Each kind has its own skeleton, parts, colours and moves. The design is '
        'a `MonsterDesign` (`packages/monster_kit`).',
  );
  for (final t in MonsterKit.types.values) {
    s.head('${t.label} (`${t.id}`)');
    s.together('Ready-made', t.presets.map((p) => (p.name, null)));
    s.together('Colourways', t.colorways.map((c) => (c.label, null)));
    s.together('Moves', t.moves.map((m) => (m.label, m.id)));
    final n = Names();
    for (final slot in t.slots) {
      for (final o in slot.options) {
        n.add(slot.id, o.label, o.id, o.note);
      }
    }
    s.pages(
      [
        for (final r in monsterRows(t.id))
          SeenRow('${t.label}: ${r.page}', r.row, r.shownWith)
            ..choices.addAll(r.choices),
      ],
      names: n,
      skip: (r) =>
          r.row.id == 'move' ||
          r.row.label == 'Colourway' ||
          r.choices.keys.toSet().containsAll(
            MonsterKit.types.values.map((t) => t.label),
          ),
      leftovers: false,
    );
  }
  return s;
}

Sheet _cars() {
  final s = Sheet(
    'cars.md',
    'Cars',
    'Nine bodies; every part goes on every body. The design is a `CarDesign` '
        '(`packages/car_kit`); a part is `parts.<slot>: <id>`.',
  );
  s.head('Ready-made cars');
  s.together('By name', CarKit.presets.map((d) => (d.name, null)));
  s.head('Feelings and moves');
  for (final a in carActs) {
    s.thing(a.label, a.name, a.group);
  }
  final n = Names();
  for (final slot in CarKit.slots) {
    for (final o in slot.options) {
      n.add(slot.id, o.label, o.id, o.note);
    }
  }
  s.pages(carRows(), names: n, skip: (r) => r.row.id.startsWith('act:'));
  return s;
}

Sheet _vehicles() {
  final s = Sheet(
    'vehicles.md',
    'Vehicles (toy-like karts, cars, monster trucks and boats)',
    'The design is a `VehicleDesign` (`packages/vehicle_kit`).',
  );
  s.head('Ready-made');
  s.together('By name', vehiclePresets.map((d) => (d.name, null)));
  final n = Names();
  for (final slot in vehicleSlots) {
    for (final o in slot.options) {
      n.add(slot.id, o.label, o.id, o.note);
    }
  }
  s.pages(vehicleRows(), names: n);
  return s;
}

Sheet _rides() {
  final s = Sheet(
    'rides.md',
    'Rides',
    'Boards to ride. The design is an `ItemDesign` (`packages/ride_kit`).',
  );
  for (final t in RideKit.types.values) {
    s.head('${t.label} (`${t.id}`)');
    s.together('Ready-made', t.presets.map((p) => (p.name, null)));
    final n = Names();
    for (final slot in t.slots) {
      for (final o in slot.options) {
        n.add(slot.id, o.label, o.id, o.note);
      }
    }
    s.pages(rideRows(t.id), names: n, leftovers: false);
  }
  return s;
}

// ---- the lists without a page of rows

Sheet _effects() {
  final s = Sheet(
    'effects.md',
    'Effects, blood, paint, mud, energy and emotes',
    'Made by `packages/vfx_kit`. A flipbook is `<name>.png` with '
        '`<name>.vfx.json` (its `light` says whether it glows by itself '
        'or takes the light of the place). (loop): it goes round; (tints): its colour can '
        'be picked when it is saved; (sizes): a hit that also comes as '
        '`<name>_small` (${HitSize.small.metres} m across), `_medium` '
        '(${HitSize.medium.metres} m) and `_large` (${HitSize.large.metres} m, '
        'about a person tall); (voxel): it also comes as a model of '
        'cubes; (clean look): it also comes at full resolution with smooth '
        'edges, `<name>_clean`.',
  );
  final voxels = {for (final v in voxelEffects) v.name};
  final items = effectItems();
  for (final g in {...effectGroups, for (final i in items) i.group}) {
    s.head('Effects page: $g');
    for (final i in items.where((i) => i.group == g)) {
      s.thing(
        i.name,
        null,
        [
          if (i.fx?.loop ?? false) 'loop',
          if (i.tintable) 'tints',
          if (i.sized) 'sizes',
          if (voxels.contains(i.name)) 'voxel',
          if (cleanLooks.containsKey(i.name)) 'clean look',
        ].join(', '),
      );
    }
  }
  final rest = voxels.difference({for (final i in items) i.name});
  if (rest.isNotEmpty) {
    s.head('Voxel effects only');
    for (final v in rest) {
      s.thing(v, null);
    }
  }
  s.head('Energy attacks');
  s.together('Attack', energyAttacks.map((a) => (a.label, a.id)));
  s.together('Colourway', energyColourways.keys.map((k) => (k, null)));
  final pieces = energyPieces();
  for (final k in {for (final p in pieces) p.kind}) {
    s.together(
      'Pieces: $k',
      pieces.where((p) => p.kind == k).map((p) => (p.name, null)),
    );
  }
  s.head('Fires, by the seat they go on');
  for (final seat in {for (final r in fireRigs) r.seat}) {
    s.together(
      seat,
      fireRigs.where((r) => r.seat == seat).map((r) => (r.name, null)),
    );
  }
  s.head('Racing effects, by the seat they go on');
  for (final seat in {for (final r in racingRigs) r.seat}) {
    s.together(
      seat,
      racingRigs.where((r) => r.seat == seat).map((r) => (r.name, null)),
    );
  }
  for (final g in SpatterGroup.values) {
    s.head('Blood spatter textures: ${g.label}');
    for (final x in spatterLibrary.where((x) => x.group == g)) {
      s.thing(x.label, x.id);
    }
  }
  s.head('Blood on a body');
  for (final b in bodyBloods) {
    s.thing(b.label, b.id, b.note);
  }
  s.head('Paint marks');
  for (final k in {for (final m in paintMarks) m.kind}) {
    s.together(
      '$k',
      paintMarks.where((m) => m.kind == k).map((m) => (m.label, m.id)),
    );
  }
  s.head('Skid marks and tyre tracks');
  for (final t in treadPatterns) {
    s.thing(t.label, t.id, t.note);
  }
  return s;
}

Sheet _gameUi() {
  final s = Sheet(
    'game_ui.md',
    'Game UI and racing HUD',
    'Made by `packages/game_ui_kit`. A piece is `<name>.png` with '
        '`<name>.ui.json`. `<theme>` in a name is any of the themes.',
  );
  s.head('Themes');
  s.together('Theme', uiThemes.map((t) => (t.name, t.id)));
  s.together('More for the racing HUD', [
    for (final t in racingThemes)
      if (!uiThemes.contains(t)) (t.name, t.id),
  ]);
  s.head('Racing HUD styles');
  for (final h in racingStyles) {
    s.thing(h.name, h.id, h.about);
  }
  s.together('What each style has', [
    for (final e in hudKinds.entries) (e.value, e.key),
  ]);
  // (A themed piece once, with the theme left open.)
  final met = <String>{};
  final by = <String, List<(String, UiPiece)>>{};
  for (final p in allUiPieces()) {
    var id = p.id;
    if (p.theme case final t?) {
      id = id.replaceFirst('_$t', '_<theme>').replaceFirst('${t}_', '<theme>_');
    }
    if (met.add(id)) (by[p.group] ??= []).add((id, p));
  }
  for (final e in by.entries) {
    s.head('Pieces: ${e.key}');
    for (final (id, p) in e.value) {
      final f = p.frameNames;
      s.thing(
        id,
        null,
        [
          if (p.about.isNotEmpty) p.about,
          if (f != null && f.isNotEmpty) '(${f.join(', ')})',
        ].join(' '),
      );
    }
  }
  return s;
}

Sheet _sounds() {
  final s = Sheet(
    'sounds.md',
    'Sound effects',
    'Made by `packages/sfx_kit`: `<group>/<name>_<n>.wav` and `sfx.json`. '
        '(loop): it goes round; (x3): that many takes of it.',
  );
  for (final g in {for (final x in allSfx) x.group}) {
    s.head('${groupAbout[g] ?? g} (`$g`)');
    for (final x in allSfx.where((x) => x.group == g)) {
      s.thing(
        x.name,
        null,
        '${x.about}'
        '${x.loop ? ' (loop)' : ''}'
        '${x.variations > 1 ? ' (x${x.variations})' : ''}',
      );
    }
  }
  return s;
}

Sheet _fonts() {
  final s = Sheet(
    'fonts.md',
    'Fonts',
    'Our own pixel fonts (`packages/font_kit`), as `.ttf` and glyph sheets.',
  );
  s.head('Fonts');
  for (final f in allFonts) {
    s.thing(f.name, f.id, f.hasKana ? 'with kana' : '');
  }
  return s;
}

Sheet _lighting() {
  final s = Sheet(
    'lighting.md',
    'Lighting',
    'Looks for a scene\'s light (`packages/lighting_kit`).',
  );
  for (final (name, list) in [
    ('Looks', lightingLooks),
    ('Shots', lightingShots),
  ]) {
    for (final g in {for (final l in list) l.group}) {
      s.head('$name: $g');
      for (final l in list.where((l) => l.group == g)) {
        s.thing(l.label, l.id, l.about);
      }
    }
  }
  s.head('Lamps and fires that light a scene');
  for (final f in lightFixtures) {
    s.thing(f.label, f.id, f.about);
  }
  return s;
}

// ---- the first page

/// A kind of thing: the creator, its list, the parts of EXPORTS.md on its
/// files and what writes them (the function and the file it is in).
typedef MakerRow = ({
  String makes,
  String creator,
  String list,
  List<String> sections,
  List<(String, String)> writers,
});

const _src = 'lib/src';
const makerTable = <MakerRow>[
  (
    makes: 'a person, dressed, with moves',
    creator: 'Character Creator',
    list: 'characters.md',
    sections: ['Character: `<name>.glb`', 'Portraits'],
    writers: [
      ('facetGlbJob', '$_src/render.dart'),
      ('facetGlbAllMovesJob', '$_src/render.dart'),
    ],
  ),
  (
    makes: 'clothes, hats and gear to change in a game',
    creator: 'Character Creator',
    list: 'characters.md',
    sections: ['Equip set: `<name> equip/equip.json`'],
    writers: [('writeEquipSet', '$_src/game_pack/equip_set.dart')],
  ),
  (
    makes: 'a low-poly person of the early 2000s',
    creator: 'Character Creator (non-anime)',
    list: 'characters_non_anime.md',
    sections: ['Character (non-anime): `<name>.glb` + `<name>.clips.json`'],
    writers: [
      ('realisticGlbJob', '$_src/realistic/realistic_jobs.dart'),
      ('realisticExportJob', '$_src/realistic/realistic_jobs.dart'),
    ],
  ),
  (
    makes: 'arms with a gun, seen through the player\'s eyes',
    creator: 'Character Creator (non-anime)',
    list: 'characters_non_anime.md',
    sections: ['First person'],
    writers: [('realisticFirstPersonJob', '$_src/first_person.dart')],
  ),
  (
    makes: 'a move or a pose',
    creator: 'Character Creators, Moves page',
    list: 'moves.md',
    sections: ['Animations', 'Props: `<name> - prop - <id>.glb`'],
    writers: [
      ('facetGlbAllMovesJob', '$_src/render.dart'),
      ('facetPropsJob', '$_src/render.dart'),
    ],
  ),
  (
    makes: 'a sword, shield, gun, vape wand, brush or stick',
    creator: 'Weapon Creator',
    list: 'weapons.md',
    sections: [
      'Weapon / shield: `<name>.glb`',
      'Gun: `<name>.glb`, `extras.gun`',
      'Paintbrush: `<name>.glb`, `extras.brush`',
    ],
    writers: [('gearGlbJob', '$_src/render.dart')],
  ),
  (
    makes: 'a coin, key, gem, potion, chest, food, ammo, any item',
    creator: 'Item Creator',
    list: 'items.md',
    sections: [
      'Items: potions: `<name>.glb` + `<name>.item.json`',
      'Items: keys, coins, gems: `<name>.glb` + `<name>.item.json`',
      'Items: chests: `<name>.glb` + `<name>.item.json`',
      'Items: plain items: `<name>.glb` + `<name>.item.json`',
      'Items: books, boxes, spike balls and bombs, orbs, mushrooms, '
          'desk toys: `<name>.glb` + `<name>.item.json`',
    ],
    writers: [
      ('itemGlbJob', '$_src/items/item_render.dart'),
      ('itemSidecarJob', '$_src/items/item_render.dart'),
    ],
  ),
  (
    makes: 'a room, a street, land, a race track, a building, furniture',
    creator: 'Room Creator',
    list: 'rooms.md',
    sections: ['Room: `<name>.glb`', 'Room: `<name>.room.json`'],
    writers: [
      ('roomGlbJob', '$_src/rooms/room_controller.dart'),
      ('roomTimesJob', '$_src/rooms/room_controller.dart'),
    ],
  ),
  (
    makes: 'a dungeon or a place of many rooms',
    creator: 'Room Creator',
    list: 'rooms.md',
    sections: [
      'Dungeons: `<name>.building.json` + `<key>.room.json`',
      'Whole places: `<place>/<name>.building.json` + every room\'s files',
    ],
    writers: [('writePlace', '$_src/game_pack/place_export.dart')],
  ),
  (
    makes: 'an outdoor world too big for one file',
    creator: 'Room Creator',
    list: 'rooms.md',
    sections: ['Big worlds: `<name>.world.json` + `tiles/` + `pictures/`'],
    writers: [
      ('exportRoomWorld', '../../packages/room_kit/lib/src/world_export.dart'),
    ],
  ),
  (
    makes: 'a monster with its moves',
    creator: 'Monster Creator',
    list: 'monsters.md',
    sections: ['Monsters: `<name>.glb`'],
    writers: [
      ('monsterGlbJob', '$_src/monsters/monster_render.dart'),
      ('monsterGlbVariantsJob', '$_src/monsters/monster_render.dart'),
    ],
  ),
  (
    makes: 'a road car',
    creator: 'Car Creator',
    list: 'cars.md',
    sections: ['Cars: `<name>.glb`'],
    writers: [
      ('carGlbJob', '$_src/cars/car_render.dart'),
      ('carGlbDamageJob', '$_src/cars/car_render.dart'),
      ('carGlbActsJob', '$_src/cars/car_render.dart'),
    ],
  ),
  (
    makes: 'a kart, toy car, monster truck or boat',
    creator: 'Vehicle Creator',
    list: 'vehicles.md',
    sections: ['Vehicles: `<name>.glb` + `<name>.vehicle.json`'],
    writers: [
      ('vehicleGlbJob', '$_src/vehicles/vehicle_render.dart'),
      ('vehicleSidecarJob', '$_src/vehicles/vehicle_render.dart'),
    ],
  ),
  (
    makes: 'a board to ride',
    creator: 'Ride Creator',
    list: 'rides.md',
    sections: ['Ride: `<name>.glb`'],
    writers: [('rideGlbJob', '$_src/rides/ride_render.dart')],
  ),
  (
    makes: 'a hit, spell, smoke, fire or emote',
    creator: 'Effects',
    list: 'effects.md',
    sections: ['Effects: `<name>.png` + `<name>.vfx.json`'],
    writers: [('packEffectJob', '$_src/game_pack/pack_extras.dart')],
  ),
  (
    makes: 'an energy ball or beam',
    creator: 'Effects',
    list: 'effects.md',
    sections: ['Energy attacks'],
    writers: [('energyFilesJob', '$_src/effects_page.dart')],
  ),
  (
    makes: 'blood, paint, mud, footprints, tyre tracks',
    creator: 'Effects',
    list: 'effects.md',
    sections: [
      'Blood: battle effects and spatter textures',
      'Paint splatter',
      'Mud splatter',
      'Tyre tracks in paint, mud and snow',
      'Shoe prints: `extras.footprints`, `footprints/`',
    ],
    writers: [
      ('spatterFilesJob', '$_src/effects_page.dart'),
      ('paintFilesJob', '$_src/effects_page.dart'),
      ('mudFilesJob', '$_src/effects_page.dart'),
      ('tyreTrackFilesJob', '$_src/tyre_tracks.dart'),
      ('bodyBloodFilesJob', '$_src/blood_files.dart'),
      ('footprintFilesJob', '$_src/blood_files.dart'),
    ],
  ),
  (
    makes: 'a menu, button, icon, bar, cursor or racing HUD',
    creator: 'Game UI',
    list: 'game_ui.md',
    sections: [
      'Game UI: `<name>.png` + `<name>.ui.json` + `<name>.pixelforge.json`',
      'Racing HUD: ten styles (`racing_hud.json`)',
    ],
    writers: [('packUiJob', '$_src/game_pack/game_pack.dart')],
  ),
  (
    makes: 'a sound',
    creator: 'Sound effects',
    list: 'sounds.md',
    sections: ['Game pack: `<pack>/pack.json`'],
    writers: [
      ('soundBatchJob', '$_src/sounds/sound_export.dart'),
      ('soundDataJob', '$_src/sounds/sound_export.dart'),
    ],
  ),
  (
    makes: 'letters for a game\'s words',
    creator: 'Fonts',
    list: 'fonts.md',
    sections: [
      'Fonts: `<id>.ttf` + `<id>.png` + `<id>.fnt` + `<id>.bmfont.json`, '
          '`fonts.json`',
    ],
    writers: [('fontFilesJob', '$_src/fonts/font_export.dart')],
  ),
  (
    makes: 'the light of a scene',
    creator: 'Lighting',
    list: 'lighting.md',
    sections: ['Game pack: `<pack>/pack.json`'],
    writers: [('packLightingFiles', '$_src/game_pack/game_pack.dart')],
  ),
  (
    makes: 'a whole game\'s folder of all of these',
    creator: 'Game pack',
    list: '',
    sections: ['Game pack: `<pack>/pack.json`'],
    writers: [('writeGamePack', '$_src/game_pack/game_pack.dart')],
  ),
];

/// CATALOGUE.md, from the [sheets] made.
String catalogueIndex(List<Sheet> sheets) {
  final b = StringBuffer()
    ..write('''
# Everything the creators can make

**A game never draws or models an asset of its own.** Every character,
hat, coin, item, prop, room, building, car, monster, effect, menu piece,
sound and font comes from a creator. If something is not in this list, or
you are not sure, ask the main session: it adds the thing to a creator,
and every game can use it. Whoever makes any part of a game reads this
page first.

## How to use it

1. Search the folder `catalogue/` for a plain word: coin, hat, broom,
   cauldron, lamp, jump, explosion.
   `grep -rin "wizard" apps/character_creator/catalogue/`
   Nothing found: try another word for it (bin / trash can, lorry /
   truck), then look through the headings of the list it belongs in
   (`grep -n "^##" apps/character_creator/catalogue/rooms.md`).
2. A line is the thing's name, then its `id` in code, then what it comes
   in (colourways, states, sizes). A thing with no id goes by its name.
   Behind a row's name, in brackets, is where the choice is kept in the
   design's JSON (`accessories.head`); [with X] means the row is there
   once X is chosen.
3. Find the kind of thing in the table below: which creator, which part
   of EXPORTS.md says what its files hold, and the function that writes
   them. The functions are the app's own, so a script that calls them runs
   under `flutter test`; `tool/test_drive/export_pack_test.dart` is one
   that makes a whole game's folder.

**Ready-made people exist: use them.** Start > Origins in
[characters.md](catalogue/characters.md) has the Origins and the Cast,
each a whole dressed character. The owner asks for these to be used in
the games.

Most things also take colours of your own, so the colourways listed are
where to start, not all there is.

## Which creator, which file, what writes it

| To get | Creator | List | In EXPORTS.md | Written by |
|---|---|---|---|---|
''');
  for (final m in makerTable) {
    final list = m.list.isEmpty ? 'all' : '[${m.list}](catalogue/${m.list})';
    final by = m.writers.map((w) => '`${w.$1}` (${_short(w.$2)})');
    b.writeln(
      '| ${m.makes} | ${m.creator} | $list | ${m.sections.join('; ')} '
      '| ${by.join(', ')} |',
    );
  }
  b.write('''

The files named are in `apps/character_creator/lib/src/` unless a package
is named.

## The lists

| List | Holds | Choices |
|---|---|---|
''');
  for (final s in sheets) {
    b.writeln(
      '| [${s.file}](catalogue/${s.file}) | ${s.title} | ${s.things} |',
    );
  }
  b.write('''

These files are printed from the creators' own lists and pages: never edit
them by hand. After adding anything to a creator, write them again:
`$rewrite`
''');
  return b.toString();
}

String _short(String file) => file.startsWith('lib/src/')
    ? file.substring(8)
    : file.replaceFirst('../../', '');
