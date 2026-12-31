// The game pack: one of each kind the creators save to the Locker,
// packed into a folder; the list file matches the files, every file is
// what its creator's Export menu writes, and engine3d reads every .glb
// back.
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:lighting_kit/lighting_kit.dart';
import 'package:app_shell/app_shell.dart';
import 'package:car_kit/src/acts/acts.dart' show carActs;
import 'package:car_kit/car_kit.dart';
import 'package:character_creator/src/cars/car_controller.dart';
import 'package:character_creator/src/cars/car_render.dart';
import 'package:character_creator/src/game_pack/equip_set.dart';
import 'package:character_creator/src/game_pack/game_pack.dart';
import 'package:character_creator/src/game_pack/game_pack_page.dart';
import 'package:character_creator/src/game_pack/pack_extras.dart';
import 'package:character_creator/src/monsters/monster_controller.dart';
import 'package:character_creator/src/items/item_controller.dart';
import 'package:character_creator/src/items/item_render.dart';
import 'package:character_creator/src/library.dart';
import 'package:character_creator/src/monsters/monster_pictures.dart'
    show monsterPictures;
import 'package:character_creator/src/monsters/monster_render.dart';
import 'package:character_creator/src/render.dart';
import 'package:character_creator/src/rides/ride_controller.dart';
import 'package:character_creator/src/rides/ride_render.dart';
import 'package:character_creator/src/rooms/room_controller.dart';
import 'package:character_creator/src/theme.dart';
import 'package:character_creator/src/vehicles/vehicle_controller.dart';
import 'package:character_creator/src/vehicles/vehicle_render.dart';
import 'package:character_creator/src/weapons/weapon_controller.dart';
import 'package:character_kit/facet.dart';
import 'package:engine3d/engine3d.dart';
import 'package:flutter/foundation.dart' show mergeSort;
import 'package:flutter_test/flutter_test.dart';
import 'package:game_ui_kit/game_ui_kit.dart'
    show allUiPieces, racingStyles, uiThemes;
import 'package:item_kit/item_kit.dart';
import 'package:material_ui/material_ui.dart';
import 'package:monster_kit/monster_kit.dart';
import 'package:pixel_kit/pixel_kit.dart' show Sprite;
import 'package:ride_kit/ride_kit.dart';
import 'package:vfx_kit/vfx_kit.dart'
    show
        mudLibrary,
        fireRigs,
        RacingRig,
        emoteGlyphs,
        encodePng,
        energyFiles,
        energyPieces,
        racingRigEffects,
        racingRigs,
        spatterDataFile,
        paintDataFile,
        paintLibrary,
        spatterFiles,
        spatterLibrary,
        vfxLibrary;
import 'package:room_kit/room_kit.dart' hide glbJson;
import 'package:vehicle_kit/vehicle_kit.dart';

/// One of each kind, as the creators save them to the Locker (two
/// characters of one name, to check the second gets a number).
Future<AssetLocker> _locker(Directory dir) async {
  final locker = AssetLocker.atDirectory('character_creator', dir);
  final sword = weaponTypesOf(WeaponKind.sword).first;
  for (final (name, kind, bytes) in [
    ('Juno', 'character', characterBytes(junoDesign)),
    ('Juno', 'character', characterBytes(junoDesign)),
    ('Sword', 'weapon', weaponBytes(WeaponDesign(sword.id))),
    ('Board', 'ride', rideBytes(skateboardPresets.first)),
    ('Room', 'room', roomBytes(startRoom)),
    ('Potion', 'item', itemBytes(gameItemPresets.first)),
    ('Kart', 'vehicle', vehicleBytes(vehiclePresets.first)),
    ('Car', 'car', carBytes(CarKit.presets.first)),
  ]) {
    await locker.save(
      type: AssetType.preset,
      name: name,
      bytes: bytes,
      extension: 'json',
      tags: [kind, 'character creator'],
      extra: {'kind': kind},
    );
  }
  // (Not a design a pack takes.)
  await locker.save(
    type: AssetType.picture,
    name: 'Poster',
    bytes: [1, 2, 3],
    extension: 'png',
    tags: const ['poster', 'character creator'],
  );
  return locker;
}

/// What the creators' own Export menus write for [kind] (render.dart
/// and each creator's `*_render.dart`).
Map<String, Uint8List> _exported(String kind, Uint8List design, int look) {
  switch (kind) {
    case 'character':
      final glb = facetGlbJob((characterFromBytes(design).toJson(), look));
      return {'.glb': glb, clipsSidecarSuffix: glbClipsSidecarBytes(glb)!};
    case 'weapon':
      return {'.glb': gearGlbJob((weaponFromBytes(design).toJson(), look))!};
    case 'ride':
      return {'.glb': rideGlbJob((rideFromBytes(design).toJson(), look, null))};
    case 'room':
      return {'.glb': roomGlbJob((roomFromBytes(design).toJson(), look))};
    case 'item':
      final job = (itemFromBytes(design).toJson(), look);
      return {
        '.glb': itemGlbJob(job),
        '.item.json': utf8.encode(itemSidecarJob(job)),
      };
    case 'vehicle':
      final job = (vehicleFromBytes(design).toJson(), look);
      return {
        '.glb': vehicleGlbJob(job),
        '.vehicle.json': utf8.encode(vehicleSidecarJob(job)),
      };
    case 'car':
      return {'.glb': carGlbJob((carFromBytes(design).toJson(), look))};
  }
  throw StateError(kind);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('one of each kind packed: the list file matches the files', () async {
    final tmp = await Directory.systemTemp.createTemp('game_pack');
    addTearDown(() => tmp.delete(recursive: true));
    final locker = await _locker(Directory('${tmp.path}/locker'));
    final sources = <PackSource>[];
    for (final a in await locker.list()) {
      final kind = packKindOf(a);
      if (kind == null) {
        expect(a.type, AssetType.picture);
        continue;
      }
      sources.add((name: a.name, kind: kind, design: (await locker.read(a))!));
    }
    expect(sources, hasLength(8));
    // (In the kinds' order, as the pack lists them.)
    final kinds = [for (final k in packKinds) k.$1];
    mergeSort(
      sources,
      compare: (a, b) => kinds.indexOf(a.kind) - kinds.indexOf(b.kind),
    );

    final out = Directory('${tmp.path}/out');
    const look = FacetLook.ps1;
    final steps = <int>[];
    final r = await writeGamePack(
      IoLockerFs(out),
      parent: '',
      name: 'Test pack',
      things: sources,
      look: look,
      build: (j) async => packThingJob(j),
      onProgress: (d, _) => steps.add(d),
    );
    expect(r.failed, isEmpty);
    expect(r.folder, 'Test pack');
    // (Each thing, then each effect the car names, a step.)
    expect(steps, [for (var i = 0; i <= r.packed; i++) i]);

    final root = Directory('${out.path}/Test pack');
    final list = jsonDecode(
      File('${root.path}/$packListFile').readAsStringSync(),
    ) as Map;
    expect(list['kind'], 'game_pack');
    expect(list['version'], 1);
    expect(list['name'], 'Test pack');
    expect(list['look'], 'ps1');
    expect(list['units'], 'metres');
    expect(list['up'], '+Y');
    final things = (list['things'] as List).cast<Map>();
    expect(r.packed, things.length);
    final fx = [
      for (final t in things)
        if (t['kind'] == 'effect') t['name'] as String,
    ];
    final car = things.singleWhere((t) => t['kind'] == 'car');
    expect(
      fx.toSet(),
      carEffects(
        glbJson(File('${root.path}/${car['file']}').readAsBytesSync())!,
      ),
    );
    expect(fx.toSet(), hasLength(fx.length));
    // (In the kinds' order, the effects after them.)
    expect(
      [for (final t in things.take(things.length - fx.length)) t['kind']],
      [
        'character',
        'character',
        'weapon',
        'ride',
        'room',
        'item',
        'vehicle',
        'car',
      ],
    );
    expect(things[0]['file'], 'characters/Juno.glb');
    expect(things[1]['file'], 'characters/Juno 2.glb');

    // Every file in the folder is listed, with its size; nothing else.
    final onDisk = {
      for (final f in root.listSync(recursive: true).whereType<File>())
        f.path.substring(root.path.length + 1).replaceAll('\\', '/'): f
            .lengthSync(),
    };
    final listed = <String, int>{packListFile: onDisk[packListFile]!};
    for (final t in things) {
      listed[t['file'] as String] = t['bytes'] as int;
      for (final s in ((t['sidecars'] as Map?) ?? const {}).values) {
        listed[(s as Map)['file'] as String] = s['bytes'] as int;
      }
      for (final k in ['props', 'carried', 'portraits', 'skidMarks', 'rigs']) {
        for (final s in ((t[k] as List?) ?? const []).cast<Map>()) {
          listed[s['file'] as String] = s['bytes'] as int;
        }
      }
    }
    for (final f in ((list['fitProfiles'] as List?) ?? const []).cast<Map>()) {
      listed[f['file'] as String] = f['bytes'] as int;
    }
    // (The energy attacks' pieces: it holds characters.)
    for (final f in ((list['energy'] as Map)['files'] as Map).entries) {
      listed[f.key as String] = f.value as int;
    }
    // (The lighting set: in every pack.)
    for (final f in ((list['lighting'] as Map)['files'] as Map).entries) {
      listed[f.key as String] = f.value as int;
    }
    expect(onDisk, listed);

    // The racing fit profile (EXPORTS.md, Fit markers): a pack with
    // characters and cars carries it, and their files their markers.
    final fit = (list['fitProfiles'] as List).cast<Map>().single;
    expect(fit['profile'], racingProfile);
    expect(fit['file'], 'fit_profiles/racing.json');
    final profile = jsonDecode(
      File('${root.path}/${fit['file']}').readAsStringSync(),
    ) as Map<String, Object?>;
    expect(
      jsonEncode(profile),
      jsonEncode(jsonDecode(jsonEncode(racingFitProfileJson()))),
    );
    for (final t in things.where(
      (t) => t['kind'] == 'character' || t['kind'] == 'car',
    )) {
      final glb = File('${root.path}/${t['file']}').readAsBytesSync();
      final markers =
          ((glbJson(glb)!['extras']! as Map)['fitMarkers']!
                  as Map)[racingProfile]!
              as Map;
      expect(markers['profile'], racingProfile, reason: '${t['file']}');
      expect(markers['blocks'], isFalse, reason: '${t['file']}');
      expect(
        markers[t['kind'] == 'car' ? 'seats' : 'drives'],
        isNotEmpty,
        reason: '${t['file']}',
      );
    }

    // A room's skid marks: a picture beside it for each set its file
    // names, the same as the Room Creator's export writes.
    final room = things.firstWhere((t) => t['kind'] == 'room');
    final roomGlb = File('${root.path}/${room['file']}').readAsBytesSync();
    final skidFiles = roomSkidCompanions(roomGlb);
    expect(skidFiles, isNotEmpty);
    final skids = (room['skidMarks'] as List).cast<Map>();
    expect(
      {for (final s in skids) s['file']},
      {
        for (final k in skidFiles.keys)
          (room['file'] as String).replaceAll('.glb', k),
      },
    );
    for (final s in skids) {
      final bytes = File('${root.path}/${s['file']}').readAsBytesSync();
      expect(bytes, skidFiles[skidSuffix(s['slot'] as String)]);
    }

    // (The two Junos are one design: exported again once for both.)
    final wanted = <String, Map<String, Uint8List>>{};
    for (final (i, t) in things.take(sources.length).indexed) {
      final kind = t['kind'] as String;
      final why = '${t['name']} ($kind)';
      final glb = File('${root.path}/${t['file']}').readAsBytesSync();
      // The same bytes the creator's Export menu writes.
      final want = wanted['$kind ${base64Encode(sources[i].design)}'] ??=
          _exported(kind, sources[i].design, look.index);
      expect(glb, want['.glb'], reason: why);
      final sidecars = (t['sidecars'] as Map?) ?? const {};
      expect(sidecars.length, want.length - 1, reason: why);
      for (final e in want.entries.where((e) => e.key != '.glb')) {
        final name = e.key.split('.')[1];
        final path = (sidecars[name] as Map)['file'] as String;
        expect(path, (t['file'] as String).replaceAll('.glb', e.key));
        expect(File('${root.path}/$path').readAsBytesSync(), e.value);
      }
      // What a game finds things by, from the file's extras.
      final extras =
          (jsonDecode(
                utf8.decode(
                  glb.sublist(
                    20,
                    20 + ByteData.sublistView(glb).getUint32(12, Endian.little),
                  ),
                ),
              ) as Map)['extras']
              as Map;
      expect(extras['kind'], kind, reason: why);
      for (final k in packedExtras) {
        expect(t[k], extras[k], reason: '$why $k');
      }
      expect(t['forward'], '+Z', reason: why);
      expect((t['size'] as List), hasLength(3), reason: why);
      if (kind == 'character') {
        expect((t['clips'] as List), contains('battleIdle'), reason: why);
        expect(t['capsuleRadius'], isNotNull, reason: why);
      }
      if (kind == 'weapon') expect(t['weaponKind'], 'sword');

      // engine3d reads it back, every triangle there.
      final loaded = await loadGltfModel(Uint8List.fromList(glb), name: why);
      var tris = 0;
      loaded.node.visit(Matrix4.identity(), (n, _) {
        tris += n.mesh?.triangleCount ?? 0;
      });
      expect(tris, greaterThan(0), reason: why);
    }

    // A second pack of the same name goes in a folder of its own.
    final again = await writeGamePack(
      IoLockerFs(out),
      parent: '',
      name: 'Test pack',
      things: [sources.last],
      look: look,
      build: (j) async => packThingJob(j),
    );
    expect(again.folder, 'Test pack 2');
  }, timeout: const Timeout(Duration(minutes: 5)));

  test('an equip set in a pack: listed, every file there', () async {
    final tmp = await Directory.systemTemp.createTemp('game_pack');
    addTearDown(() => tmp.delete(recursive: true));
    final juno = (
      name: 'Juno',
      kind: 'character',
      design: Uint8List.fromList(characterBytes(junoDesign)),
    );
    final kei = (
      name: 'Kei',
      kind: 'character',
      design: Uint8List.fromList(characterBytes(keiDesign)),
    );
    final r = await writeGamePack(
      IoLockerFs(tmp),
      parent: '',
      name: 'Equip pack',
      things: [juno, kei],
      equipSets: [juno],
      look: FacetLook.ps1,
      build: (j) async => packThingJob(j),
      buildEquip: (j) async => equipSetJob(j),
    );
    expect(r.failed, isEmpty);
    expect(r.packed, 3);
    final root = Directory('${tmp.path}/Equip pack');
    final list = jsonDecode(
      File('${root.path}/$packListFile').readAsStringSync(),
    ) as Map;
    final things = (list['things'] as List).cast<Map>();
    final set = things.last;
    expect(set['kind'], 'equip_set');
    expect(set['file'], 'equip/Juno equip/$equipSetFile');
    // Every file in the folder is listed, with its size.
    final onDisk = {
      for (final f in root.listSync(recursive: true).whereType<File>())
        f.path.substring(root.path.length + 1).replaceAll('\\', '/'): f
            .lengthSync(),
    };
    final listed = <String, int>{packListFile: onDisk[packListFile]!};
    for (final t in things) {
      listed[t['file'] as String] = t['bytes'] as int;
      for (final s in ((t['sidecars'] as Map?) ?? const {}).values) {
        listed[(s as Map)['file'] as String] = s['bytes'] as int;
      }
      for (final e in ((t['files'] as Map?) ?? const {}).entries) {
        listed[e.key as String] = e.value as int;
      }
      for (final k in ['props', 'carried', 'portraits']) {
        for (final s in ((t[k] as List?) ?? const []).cast<Map>()) {
          listed[s['file'] as String] = s['bytes'] as int;
        }
      }
    }
    for (final f in ((list['fitProfiles'] as List?) ?? const []).cast<Map>()) {
      listed[f['file'] as String] = f['bytes'] as int;
    }
    // (The energy attacks' pieces: it holds characters.)
    for (final f in ((list['energy'] as Map)['files'] as Map).entries) {
      listed[f.key as String] = f.value as int;
    }
    // (The lighting set: in every pack.)
    for (final f in ((list['lighting'] as Map)['files'] as Map).entries) {
      listed[f.key as String] = f.value as int;
    }
    expect(onDisk, listed);
    // Its outfits: Juno's own, then Kei's; the body has the game's moves.
    final index = jsonDecode(
      File('${root.path}/${set['file']}').readAsStringSync(),
    ) as Map;
    expect(
      [for (final o in index['outfits'] as List) (o as Map)['name']],
      ['Juno', 'Kei'],
    );
    // None is empty: what is cut for Kei's build only has something Juno
    // can wear in its place, and the pack says so, and which slots hold
    // nothing.
    expect(set['outfits'], [
      for (final o in (index['outfits'] as List).cast<Map>())
        {'name': o['name'], 'items': (o['items'] as List).length},
    ]);
    for (final o in (set['outfits'] as List).cast<Map>()) {
      expect(o['items'], greaterThanOrEqualTo(3), reason: '${o['name']}');
    }
    expect((set['slots'] as Map).keys, equipSetSlots);
    expect((set['slots'] as Map)['top'], greaterThan(1));
    expect((set['slots'] as Map)['held'], 0);
    expect(set['skipped'], index['skipped']);
    // (Her skate shoes fit every body: Juno wears them, not a stand-in.)
    expect(
      [for (final k in set['skipped'] as List) (k as Map)['part']],
      ['layeredTee', 'baggyPants'],
    );
    final body = index['body'] as Map;
    expect(body['clips'] as List, contains('battleIdle'));
    expect(set['body'], 'equip/Juno equip/${body['file']}');
    final glb = File('${root.path}/${set['body']}').readAsBytesSync();
    await loadGltfModel(Uint8List.fromList(glb), name: 'body');
  }, timeout: const Timeout(Duration(minutes: 10)));

  test('a pack carries monsters, effects, portraits, props and carried '
      'weapons', () async {
    final tmp = await Directory.systemTemp.createTemp('game_pack');
    addTearDown(() => tmp.delete(recursive: true));
    const look = FacetLook.ps1;
    final sword = WeaponDesign(weaponTypesOf(WeaponKind.sword).first.id);
    final shield = WeaponDesign(weaponTypesOf(WeaponKind.shield).first.id);
    final armed = junoDesign
        .withWeapon(WeaponCarry.rightHand, sword)
        .withWeapon(WeaponCarry.leftForearm, shield);
    final hero = characterBytes(armed);
    final monster = MonsterKit.types.values.first.presets.first;
    final effects = ['emote_${emoteGlyphs.keys.first}', vfxLibrary.first.name];
    final r = await writeGamePack(
      IoLockerFs(tmp),
      parent: '',
      name: 'Extras',
      things: [
        (name: 'Hero', kind: 'character', design: Uint8List.fromList(hero)),
        (
          name: 'Beast',
          kind: 'monster',
          design: Uint8List.fromList(monsterBytes(monster)),
        ),
      ],
      effects: effects,
      portraits: (c) async => {
        'happy': Uint8List.fromList([1, 2, 3]),
      },
      look: look,
      build: (j) async => packThingJob(j),
      buildEffect: (n) async => packEffectJob(n),
    );
    expect(r.failed, isEmpty);
    expect(r.packed, 4);
    final root = '${tmp.path}/Extras';
    final list =
        jsonDecode(File('$root/$packListFile').readAsStringSync()) as Map;
    final things = (list['things'] as List).cast<Map>();
    Uint8List read(String f) => File('$root/$f').readAsBytesSync();

    // The monster: the monster creator's own .glb.
    final beast = things.firstWhere((t) => t['kind'] == 'monster');
    expect(beast['file'], 'monsters/Beast.glb');
    expect(
      read(beast['file'] as String),
      monsterGlbJob((monster.toJson(), look.index)),
    );
    // Its pictures and icons beside it, listed; the files its creator's
    // own export writes.
    final shots = (beast['pictures'] as List).cast<Map>();
    final drawn = await monsterPictures(monster);
    expect(shots.length, drawn.length);
    for (final (i, p) in monsterPictureList().indexed) {
      final s = shots[i];
      expect(s['file'], 'monsters/Beast${p['suffix']}');
      expect(
        (s['kind'], s['look'], s['size']),
        (p['kind'], p['look'], p['size']),
      );
      expect(read(s['file'] as String), drawn[p['suffix']]);
      expect(s['bytes'], drawn[p['suffix']]!.length);
    }
    expect(
      {
        for (final f in Directory('$root/monsters').listSync())
          f.uri.pathSegments.last,
      },
      {'Beast.glb', for (final k in drawn.keys) 'Beast$k'},
    );

    // The character: its props and the weapons it carries, beside it.
    final hero0 = things.firstWhere((t) => t['kind'] == 'character');
    final props = (hero0['props'] as List).cast<Map>();
    final want = facetPropsJob((armed.toJson(), false));
    expect(props, isNotEmpty);
    expect(props.length, want.length);
    for (final (i, (suffix, bytes)) in want.indexed) {
      expect(props[i]['file'], 'characters/Hero$suffix');
      expect(read(props[i]['file'] as String), bytes);
    }
    final carried = (hero0['carried'] as List).cast<Map>();
    expect([for (final c in carried) c['slot']], ['rightHand', 'leftArm']);
    expect(
      read(carried[0]['file'] as String),
      gearGlbJob((sword.toJson(), look.index)),
    );
    expect(
      read(carried[1]['file'] as String),
      gearGlbJob((shield.toJson(), look.index)),
    );
    for (final c in carried) {
      final g = await loadGltfModel(read(c['file'] as String), name: '$c');
      expect(g.node, isNotNull);
    }
    // Its portraits.
    final pics = (hero0['portraits'] as List).cast<Map>();
    expect(pics.single['file'], 'portraits/Hero/happy.png');
    expect(read('portraits/Hero/happy.png'), [1, 2, 3]);

    // The effects: sheet and description each.
    final fx = things.where((t) => t['kind'] == 'effect').toList();
    expect([for (final f in fx) f['name']], effects);
    for (final f in fx) {
      final side = (f['sidecars'] as Map)['vfx'] as Map;
      final json = jsonDecode(utf8.decode(read(side['file'] as String))) as Map;
      expect(json['format'], 'vfx-flipbook/1');
      expect(json['frameCount'], greaterThan(0));
      expect(read(f['file'] as String).sublist(1, 4), [0x50, 0x4E, 0x47]);
      // (An emote's file to edit, as its description names it.)
      if (json['editable'] case final String edit) {
        final own = ((f['sidecars'] as Map)['pixelforge'] as Map)['file'];
        expect(own, '$packEffectsFolder/$edit');
        final sprite = Sprite.fromJson(
          jsonDecode(utf8.decode(read(own as String))) as Map<String, Object?>,
        );
        expect(sprite.frames.length, json['frameCount']);
      }
    }
  }, timeout: const Timeout(Duration(minutes: 5)));

  test('a paintbrush packed, on its own and carried: its .glb reads back '
      'and the paint marks come with it', () async {
    final tmp = await Directory.systemTemp.createTemp('game_pack');
    addTearDown(() => tmp.delete(recursive: true));
    const look = FacetLook.ps1;
    const brush = WeaponDesign('giantBrush', 'arcade');
    const quill = WeaponDesign('glassQuill');
    final painter = junoDesign.withWeapon(WeaponCarry.rightHand, brush);
    // (The carried brush is saved in the character's design.)
    expect(
      characterFromBytes(characterBytes(painter)).rightHand,
      brush.normalized,
    );
    final r = await writeGamePack(
      IoLockerFs(tmp),
      parent: '',
      name: 'Paint',
      things: [
        (
          name: 'Painter',
          kind: 'character',
          design: Uint8List.fromList(characterBytes(painter)),
        ),
        (
          name: 'Quill',
          kind: 'weapon',
          design: Uint8List.fromList(weaponBytes(quill)),
        ),
      ],
      look: look,
      build: (j) async => packThingJob(j),
      buildPaintMarks: () async => packPaintMarksJob(null),
    );
    expect(r.failed, isEmpty);
    final root = '${tmp.path}/Paint';
    final list =
        jsonDecode(File('$root/$packListFile').readAsStringSync()) as Map;
    final things = (list['things'] as List).cast<Map>();
    Uint8List read(String f) => File('$root/$f').readAsBytesSync();
    Map extrasOf(Uint8List glb) {
      final bd = ByteData.sublistView(glb);
      final len = bd.getUint32(12, Endian.little);
      return (jsonDecode(utf8.decode(glb.sublist(20, 20 + len)))
              as Map)['extras']
          as Map;
    }

    // The character's file has the hand's grip; the brush it carries is
    // beside it, the weapon creator's own file, with its design, its
    // paint and where it paints from.
    final hero = things.firstWhere((t) => t['kind'] == 'character');
    final body = await loadGltfModel(read(hero['file'] as String), name: 'p');
    expect(body.node.find('grip_R'), isNotNull);
    final carried = (hero['carried'] as List).cast<Map>().single;
    expect(carried['slot'], 'rightHand');
    final glb = read(carried['file'] as String);
    expect(glb, gearGlbJob((brush.toJson(), look.index)));
    final extras = extrasOf(glb);
    expect(extras['weaponKind'], 'brush');
    expect(
      WeaponDesign.fromJson((extras['design'] as Map).cast()),
      brush.normalized,
    );
    final info = extras['brush'] as Map;
    expect(info['sizeClass'], 'staff');
    expect((info['paint'] as Map)['load'], 'rainbow');
    final held = await loadGltfModel(glb, name: 'brush');
    expect(held.node.find('grip'), isNotNull);
    expect(held.node.find('paint_tip'), isNotNull);
    expect(held.node.find('grip_second'), isNotNull);
    // The brush on its own.
    final own = things.firstWhere((t) => t['kind'] == 'weapon');
    expect(own['weaponKind'], 'brush');
    expect(extrasOf(read(own['file'] as String))['type'], 'glassQuill');

    // The paint marks, once: the manifest and every file it names, and
    // every mark either brush leaves.
    final marks = list['paintMarks'] as Map;
    expect(marks['file'], 'paint_marks/paint_marks.json');
    final files = (marks['files'] as Map).cast<String, int>();
    for (final f in files.entries) {
      expect(read(f.key).length, f.value, reason: f.key);
    }
    final manifest =
        jsonDecode(utf8.decode(read(marks['file'] as String))) as Map;
    final byId = {
      for (final m in (manifest['marks'] as List).cast<Map>()) m['id']: m,
    };
    for (final x in [extras, extrasOf(read(own['file'] as String))]) {
      final leaves = (x['brush'] as Map)['marks'] as Map;
      for (final ids in leaves.values) {
        for (final id in ids as List) {
          final m = byId[id]!;
          expect(files, contains('paint_marks/${m['mask']}'), reason: '$id');
          expect(files, contains('paint_marks/${m['map']}'), reason: '$id');
        }
      }
    }
    for (final ramp in (manifest['ramps'] as Map).values) {
      expect(files, contains('paint_marks/${(ramp as Map)['file']}'));
    }
  }, timeout: const Timeout(Duration(minutes: 5)));

  test('a pack without a paintbrush carries no paint marks', () async {
    final tmp = await Directory.systemTemp.createTemp('game_pack');
    addTearDown(() => tmp.delete(recursive: true));
    final sword = WeaponDesign(weaponTypesOf(WeaponKind.sword).first.id);
    await writeGamePack(
      IoLockerFs(tmp),
      parent: '',
      name: 'Plain',
      things: [
        (
          name: 'Sword',
          kind: 'weapon',
          design: Uint8List.fromList(weaponBytes(sword)),
        ),
      ],
      look: FacetLook.ps1,
      build: (j) async => packThingJob(j),
    );
    final list = jsonDecode(
      File('${tmp.path}/Plain/$packListFile').readAsStringSync(),
    ) as Map;
    expect(list.containsKey('paintMarks'), isFalse);
    expect(Directory('${tmp.path}/Plain/paint_marks').existsSync(), isFalse);
    // (No character and not every effect: no energy pieces either.)
    expect(list.containsKey('energy'), isFalse);
    expect(
      Directory('${tmp.path}/Plain/$packEnergyFolder').existsSync(),
      isFalse,
    );
    // The lighting set: in every pack, listed with its sizes, and read
    // back from the pack's own files (every look, shot set-up and
    // fixture; the shadows' picture a real PNG).
    final lighting = list['lighting'] as Map;
    expect(lighting['file'], 'lighting/lighting.json');
    for (final f in (lighting['files'] as Map).entries) {
      expect(
        File('${tmp.path}/Plain/${f.key}').lengthSync(),
        f.value,
        reason: f.key as String,
      );
    }
    final set = jsonDecode(
      File('${tmp.path}/Plain/${lighting['file']}').readAsStringSync(),
    ) as Map;
    expect(set['kind'], lightingSetKind);
    final (looks, shots, fixtures) = readLightingSet(set);
    expect(looks.map((l) => l.id), lightingLooks.map((l) => l.id));
    expect(shots.map((l) => l.id), lightingShots.map((l) => l.id));
    expect(fixtures.map((f) => f.id), lightFixtures.map((f) => f.id));
    expect(
      jsonEncode(looks.firstWhere((l) => l.id == 'torchlight').toJson()),
      jsonEncode(torchlight.toJson()),
    );
    final png = File(
      '${tmp.path}/Plain/lighting/${(set['shadow'] as Map)['file']}',
    ).readAsBytesSync();
    expect(png.sublist(1, 4), 'PNG'.codeUnits);
  });

  test('a character packed: its energy clips and the energy attacks\' '
      'pieces they are played with, both in the pack, read back', () async {
    final tmp = await Directory.systemTemp.createTemp('game_pack');
    addTearDown(() => tmp.delete(recursive: true));
    final r = await writeGamePack(
      IoLockerFs(tmp),
      parent: '',
      name: 'Energy',
      things: [
        (
          name: 'Juno',
          kind: 'character',
          design: Uint8List.fromList(characterBytes(junoDesign)),
        ),
      ],
      look: FacetLook.ps1,
      build: (j) async => packThingJob(j),
      buildEnergy: () async => packEnergyJob(null),
    );
    expect(r.failed, isEmpty);
    final root = '${tmp.path}/Energy';
    final list =
        jsonDecode(File('$root/$packListFile').readAsStringSync()) as Map;
    Map jsonOf(Uint8List glb) => jsonDecode(
      utf8.decode(
        glb.sublist(
          20,
          20 + ByteData.sublistView(glb).getUint32(12, Endian.little),
        ),
      ),
    ) as Map;

    // The list names the attack table and every file of energy/, with
    // its size; nothing else is in the folder.
    final energy = list['energy'] as Map;
    expect(energy['file'], '$packEnergyFolder/energy_attacks.json');
    final files = (energy['files'] as Map).cast<String, int>();
    expect(files[energy['file']], energy['bytes']);
    for (final f in files.entries) {
      expect(File('$root/${f.key}').lengthSync(), f.value, reason: f.key);
    }
    expect({
      for (final f in Directory('$root/$packEnergyFolder').listSync())
        '$packEnergyFolder/${f.uri.pathSegments.last}',
    }, files.keys.toSet());
    expect(files, contains('$packEnergyFolder/energy_page.png'));
    expect(files, contains('$packEnergyFolder/energy_colourways.json'));

    // The character: every energy clip is in its file, with where the
    // attack starts and its cues.
    final thing = (list['things'] as List).cast<Map>().single;
    final glb = File('$root/${thing['file']}').readAsBytesSync();
    final char = jsonOf(glb);
    final clipSet =
        ((char['extras'] as Map)['clipSet'] as Map)['energy'] as Map;
    final clips = {
      for (final a in (char['animations'] as List).cast<Map>()) a['name']: a,
    };
    final named = {
      for (final byRole in clipSet.values) ...(byRole as Map).values,
    };
    expect(named, hasLength(9));
    for (final id in named) {
      expect(thing['clips'], contains(id));
      final e = (clips[id]!['extras'] as Map)['energy'] as Map;
      expect(e['node'], 'energy_origin', reason: '$id');
    }
    expect(
      (char['nodes'] as List).map((n) => (n as Map)['name']),
      contains('energy_origin'),
    );

    // The attack table: its poses are the character's clips, and every
    // piece an attack names is in the pack, a .glb that loads back with
    // the animations its description lists.
    final attacks =
        jsonDecode(File('$root/${energy['file']}').readAsStringSync()) as Map;
    expect(attacks['format'], 'energy-attacks/1');
    expect(attacks['poses'], clipSet);
    expect(attacks['originNode'], 'energy_origin');
    final pieces = <String>{};
    for (final a in (attacks['attacks'] as List).cast<Map>()) {
      pieces.addAll(((a['pieces'] as Map).values).cast<String>());
    }
    expect(pieces, isNotEmpty);
    for (final name in {...pieces, for (final p in energyPieces()) p.name}) {
      final side = jsonDecode(
        File('$root/$packEnergyFolder/$name.energy.json').readAsStringSync(),
      ) as Map;
      expect(side['format'], 'energy-piece/1', reason: name);
      final bytes = File('$root/$packEnergyFolder/${side['glb']}')
          .readAsBytesSync();
      expect(jsonOf(bytes)['extras'], side, reason: name);
      final loaded = await loadGltfModel(bytes, name: name);
      var tris = 0;
      loaded.node.visit(Matrix4.identity(), (n, _) {
        tris += n.mesh?.triangleCount ?? 0;
      });
      expect(tris, side['triangles'], reason: name);
      expect(
        loaded.animations.keys.toSet(),
        (side['animations'] as Map).keys.toSet(),
        reason: name,
      );
    }
  }, timeout: const Timeout(Duration(minutes: 5)));

  test('the effects a packed character\'s clips name come with it, '
      'unticked', () async {
    final tmp = await Directory.systemTemp.createTemp('game_pack');
    addTearDown(() => tmp.delete(recursive: true));
    final vape = junoDesign.withWeapon(
      WeaponCarry.rightHand,
      WeaponDesign(weaponTypesOf(WeaponKind.vape).first.id),
    );
    final r = await writeGamePack(
      IoLockerFs(tmp),
      parent: '',
      name: 'Smoke',
      things: [
        (
          name: 'Juno',
          kind: 'character',
          design: Uint8List.fromList(characterBytes(vape)),
        ),
      ],
      // (one of them picked too: written once)
      effects: ['smoke_jet'],
      look: FacetLook.ps1,
      build: (j) async => packThingJob(j),
      buildEffect: (n) async => packEffectJob(n),
    );
    expect(r.failed, isEmpty);
    final root = '${tmp.path}/Smoke';
    final list =
        jsonDecode(File('$root/$packListFile').readAsStringSync()) as Map;
    final things = (list['things'] as List).cast<Map>();
    final fx = [
      for (final t in things)
        if (t['kind'] == 'effect') t['name'] as String,
    ];
    expect(fx.toSet().length, fx.length);
    expect(r.packed, things.length);

    // Every cue in the file is a sheet in the pack, or an energy cue.
    final glb = File('$root/characters/Juno.glb').readAsBytesSync();
    final len = ByteData.sublistView(glb).getUint32(12, Endian.little);
    final json = jsonDecode(utf8.decode(glb.sublist(20, 20 + len))) as Map;
    final cues = {
      for (final a in (json['animations'] as List).cast<Map>())
        for (final e
            in (((a['extras'] as Map?)?['events'] as List?) ?? const [])
                .cast<Map>())
          ?e['effect'] as String?,
    };
    expect(cues, containsAll(['smoke_jet', 'smoke_puff', 'summon_fog']));
    for (final c in cues) {
      if (c.startsWith('energy')) continue;
      expect(fx, contains(c));
      expect(File('$root/effects/$c.png').existsSync(), isTrue, reason: c);
      expect(File('$root/effects/$c.vfx.json').existsSync(), isTrue);
    }
    // And what the summoned monster comes out of.
    expect(
      fx,
      containsAll(['summon_rise', 'summon_portal', 'summon_materialise']),
    );
  }, timeout: const Timeout(Duration(minutes: 5)));

  test('a junkyard ape in a pack brings the mist its death plays', () async {
    final tmp = await Directory.systemTemp.createTemp('game_pack');
    addTearDown(() => tmp.delete(recursive: true));
    final r = await writeGamePack(
      IoLockerFs(tmp),
      parent: '',
      look: FacetLook.ps1,
      name: 'Ape',
      things: [
        (
          name: 'Ape',
          kind: 'monster',
          design: Uint8List.fromList(monsterBytes(junkApeType.start)),
        ),
      ],
    );
    expect(r.failed, isEmpty);
    final root = '${tmp.path}/${r.folder}';
    final glb = File('$root/monsters/Ape.glb').readAsBytesSync();
    final ko = ((glbJson(glb)!['extras'] as Map)['clips'] as Map)['ko'] as Map;
    final asked = {
      for (final e in (ko['effects'] as List).cast<Map>()) e['effect'],
    };
    expect(asked, {'shadow_mist'});
    final json = jsonDecode(
      File('$root/effects/shadow_mist.vfx.json').readAsStringSync(),
    ) as Map;
    expect(json['loop'], isFalse);
    expect(json['frameCount'], greaterThan(30));
    expect(File('$root/effects/shadow_mist.png').existsSync(), isTrue);
  }, timeout: const Timeout(Duration(minutes: 5)));

  test('every effect picked: the energy pieces come too, with no '
      'character in the pack', () async {
    final tmp = await Directory.systemTemp.createTemp('game_pack');
    addTearDown(() => tmp.delete(recursive: true));
    final name = vfxLibrary.first.name;
    final r = await writeGamePack(
      IoLockerFs(tmp),
      parent: '',
      name: 'Fx',
      things: const [],
      effects: [name],
      energy: true,
      look: FacetLook.ps1,
      buildEffect: (n) async => packEffectJob(n),
      buildEnergy: () async => packEnergyJob(null),
    );
    expect(r.failed, isEmpty);
    final list = jsonDecode(
      File('${tmp.path}/Fx/$packListFile').readAsStringSync(),
    ) as Map;
    final files = ((list['energy'] as Map)['files'] as Map).cast<String, int>();
    expect(files.keys.toSet(), {
      for (final f in energyFiles().keys) '$packEnergyFolder/$f',
    });
    for (final f in files.entries) {
      expect(File('${tmp.path}/Fx/${f.key}').lengthSync(), f.value);
    }
  });

  test('an effect that partly glows is packed with its glow picture', () async {
    final tmp = await Directory.systemTemp.createTemp('game_pack');
    addTearDown(() => tmp.delete(recursive: true));
    final r = await writeGamePack(
      IoLockerFs(tmp),
      parent: '',
      name: 'Fx',
      things: const [],
      effects: ['wreck_fireball', 'tyre_smoke_heavy'],
      look: FacetLook.ps1,
      buildEffect: (n) async => packEffectJob(n),
    );
    expect(r.failed, isEmpty);
    final list = jsonDecode(
      File('${tmp.path}/Fx/$packListFile').readAsStringSync(),
    ) as Map;
    Map listed(String n) => (list['things'] as List).cast<Map>().firstWhere(
      (e) => e['kind'] == 'effect' && e['name'] == n,
    );
    Map vfxOf(String n) => jsonDecode(
      File('${tmp.path}/Fx/effects/$n.vfx.json').readAsStringSync(),
    ) as Map;
    final fire = vfxOf('wreck_fireball');
    expect(fire['light'], 'mixed');
    final glow = (listed('wreck_fireball')['sidecars'] as Map)['glow'] as Map;
    expect(glow['file'], 'effects/${fire['glowImage']}');
    expect(File('${tmp.path}/Fx/${glow['file']}').lengthSync(), glow['bytes']);
    expect(vfxOf('tyre_smoke_heavy')['light'], 'scene');
    expect(
      (listed('tyre_smoke_heavy')['sidecars'] as Map).containsKey('glow'),
      isFalse,
    );
  });

  test('a bloody effect packed: its flipbook names the spatters it '
      'leaves, and the spatter textures come with it', () async {
    final tmp = await Directory.systemTemp.createTemp('game_pack');
    addTearDown(() => tmp.delete(recursive: true));
    const name = 'blood_slash_green';
    final r = await writeGamePack(
      IoLockerFs(tmp),
      parent: '',
      name: 'Gore',
      things: const [],
      effects: [name],
      look: FacetLook.ps1,
      buildEffect: (n) async => packEffectJob(n),
      buildSpatter: () async => packSpatterJob(null),
    );
    expect(r.failed, isEmpty);
    final list = jsonDecode(
      File('${tmp.path}/Gore/$packListFile').readAsStringSync(),
    ) as Map;
    final spatter = list['bloodSpatter'] as Map;
    expect(spatter['file'], '$packSpatterFolder/$spatterDataFile');
    final data = jsonDecode(
      File('${tmp.path}/Gore/${spatter['file']}').readAsStringSync(),
    ) as Map;
    expect(data['format'], 'blood-spatter/1');
    final spatters = (data['spatters'] as List).cast<Map>();
    expect(spatters, hasLength(spatterLibrary.length));
    expect(spatter['pictures'], spatterFiles(encodePng).length - 1);
    // What the effect leaves is there, in its own colour, wet and dried.
    final side = jsonDecode(
      File('${tmp.path}/Gore/effects/$name.vfx.json').readAsStringSync(),
    ) as Map;
    expect(side['colour'], 'green');
    for (final id in (side['leaves'] as List).cast<String>()) {
      final files =
          (spatters.firstWhere((s) => s['id'] == id)['files'] as Map)['green']
              as Map;
      for (final f in files.values) {
        expect(
          File('${tmp.path}/Gore/$packSpatterFolder/$f').existsSync(),
          isTrue,
          reason: '$id $f',
        );
      }
    }
    // (A pack with no bloody effect carries none of it.)
    final plain = await writeGamePack(
      IoLockerFs(tmp),
      parent: '',
      name: 'Plain',
      things: const [],
      effects: [vfxLibrary.first.name],
      look: FacetLook.ps1,
      buildEffect: (n) async => packEffectJob(n),
    );
    expect(plain.failed, isEmpty);
    final other = jsonDecode(
      File('${tmp.path}/Plain/$packListFile').readAsStringSync(),
    ) as Map;
    expect(other.containsKey('bloodSpatter'), isFalse);
    expect(
      Directory('${tmp.path}/Plain/$packSpatterFolder').existsSync(),
      isFalse,
    );
  });

  test('every effect packed: the paint splatters come with them', () async {
    final tmp = await Directory.systemTemp.createTemp('game_pack');
    addTearDown(() => tmp.delete(recursive: true));
    final r = await writeGamePack(
      IoLockerFs(tmp),
      parent: '',
      name: 'Paint',
      things: const [],
      energy: true,
      look: FacetLook.ps1,
      buildEnergy: () async => packEnergyJob(null),
      buildSpatter: () async => packSpatterJob(null),
      buildPaint: () async => packPaintJob(null),
    );
    expect(r.failed, isEmpty);
    final list = jsonDecode(
      File('${tmp.path}/Paint/$packListFile').readAsStringSync(),
    ) as Map;
    for (final key in ['bodyBlood', 'footprints']) {
      final said = list[key] as Map,
          file = File('${tmp.path}/Paint/${said['file']}');
      expect(file.lengthSync(), said['bytes']);
      expect(file.parent.listSync(), hasLength((said['pictures'] as int) + 1));
    }
    final paint = list['paintSplatter'] as Map;
    expect(paint['file'], '$packPaintFolder/$paintDataFile');
    final data = jsonDecode(
      File('${tmp.path}/Paint/${paint['file']}').readAsStringSync(),
    ) as Map;
    expect(data['format'], 'paint-splatter/1');
    expect(data['splatters'], hasLength(paintLibrary.length));
    expect(
      Directory('${tmp.path}/Paint/$packPaintFolder').listSync(),
      hasLength((paint['pictures'] as int) + 1),
    );
    final mud = list['mudSplatter'] as Map;
    final muds = jsonDecode(
      File('${tmp.path}/Paint/${mud['file']}').readAsStringSync(),
    ) as Map;
    expect(muds['format'], 'mud-splatter/1');
    expect(muds['splatters'], hasLength(mudLibrary.length));
    expect(
      Directory('${tmp.path}/Paint/$packMudFolder').listSync(),
      hasLength((mud['pictures'] as int) + 1),
    );
    final tracks = list['tyreTracks'] as Map;
    expect(File('${tmp.path}/Paint/${tracks['file']}').existsSync(), isTrue);
    expect(
      Directory('${tmp.path}/Paint/$packTracksFolder').listSync(),
      hasLength((tracks['pictures'] as int) + 1),
    );
    // (Never among the flipbooks: they are pictures, not effects.)
    expect(
      allPackEffects().where((e) => e.$2 == 'Paint' || e.$2 == 'Mud'),
      isEmpty,
    );
  });

  test('a car and its racing effects packed: every rig the car names, '
      'beside the flipbooks it draws', () async {
    final tmp = await Directory.systemTemp.createTemp('game_pack');
    addTearDown(() => tmp.delete(recursive: true));
    // The car names its rigs (extras.racing.rigs) and where fires sit on
    // it (extras.fire): the pack writes them all, no effect ticked.
    final car = CarKit.presets.first;
    final glb = carGlbJob((car.toJson(), FacetLook.ps1.index));
    final extras = glbJson(glb)!['extras']! as Map;
    final prefixes = ((extras['racing'] as Map)['rigs'] as Map).values
        .cast<String>();
    final named = {
      for (final r in racingRigs)
        if (prefixes.any(r.name.startsWith)) r.name,
    };
    expect(named.length, racingRigs.length);
    expect(named, isNotEmpty);
    final r = await writeGamePack(
      IoLockerFs(tmp),
      parent: '',
      name: 'Racing',
      things: [
        (name: 'Car', kind: 'car', design: Uint8List.fromList(carBytes(car))),
      ],
      look: FacetLook.ps1,
      build: (j) async => packThingJob(j),
      buildEffect: (n) async => packEffectJob(n),
    );
    expect(r.failed, isEmpty);
    final root = '${tmp.path}/Racing';
    final list =
        jsonDecode(File('$root/$packListFile').readAsStringSync()) as Map;
    final fx = (list['things'] as List).cast<Map>().where(
      (t) => t['kind'] == 'effect',
    );
    final rigFiles = <String, Map>{};
    for (final f in fx) {
      for (final rig in ((f['rigs'] as List?) ?? const []).cast<Map>()) {
        final file = File('$root/${rig['file']}');
        expect(file.lengthSync(), rig['bytes']);
        rigFiles[rig['file'] as String] = rig;
      }
    }
    for (final name in named) {
      final file = '$packEffectsFolder/$name.racingrig.json';
      expect(rigFiles, contains(file), reason: name);
      final json = jsonDecode(
        File('$root/$file').readAsStringSync(),
      ) as Map<String, Object?>;
      expect(json['format'], 'vfx-racing-rig/1');
      final rig = RacingRig.fromJson(json);
      expect(rig.name, name);
      // Every flipbook it draws is in the pack.
      for (final e in racingRigEffects(rig)) {
        expect(
          File('$root/$packEffectsFolder/$e.png').existsSync(),
          isTrue,
          reason: '$name draws $e',
        );
      }
      expect(
        (rigFiles[file]!['effects'] as List).toSet(),
        racingRigEffects(rig),
      );
    }
    for (final rig in fireRigs) {
      expect(
        rigFiles,
        contains('$packEffectsFolder/${rig.name}.firerig.json'),
        reason: rig.name,
      );
      for (final c in rig.cards) {
        expect(
          File('$root/$packEffectsFolder/${c.effect}.png').existsSync(),
          isTrue,
          reason: '${rig.name} draws ${c.effect}',
        );
      }
    }
  }, timeout: const Timeout(Duration(minutes: 5)));

  test('cars packed with their feelings, when asked: the clips, and what '
      'they play', () async {
    final tmp = await Directory.systemTemp.createTemp('game_pack');
    addTearDown(() => tmp.delete(recursive: true));
    final car = Uint8List.fromList(carBytes(CarKit.presets.first));
    final glbs = <String, Uint8List>{};
    for (final acts in [false, true]) {
      final name = acts ? 'Story' : 'Race';
      final r = await writeGamePack(
        IoLockerFs(tmp),
        parent: '',
        name: name,
        things: [(name: 'Car', kind: 'car', design: car)],
        carActs: acts,
        look: FacetLook.ps1,
        build: (j) async => packThingJob(j),
        // (What the effects look like is checked above: here only which.)
        buildEffect: (n) async =>
            packEffectJob(n.startsWith('emote_') ? n : 'smoke_puff'),
      );
      expect(r.failed, isEmpty);
      final root = '${tmp.path}/$name';
      final list =
          jsonDecode(File('$root/$packListFile').readAsStringSync()) as Map;
      final things = (list['things'] as List).cast<Map>();
      final t = things.singleWhere((t) => t['kind'] == 'car');
      glbs[name] = File('$root/${t['file']}').readAsBytesSync();
      final fx = {
        for (final t in things)
          if (t['kind'] == 'effect') t['name'],
      };
      if (acts) {
        expect(t['clips'], [for (final a in carActs) a.name]);
        for (final a in carActs) {
          for (final f in a.fx) {
            expect(fx, contains(f.fx.name), reason: a.name);
          }
        }
        expect(fx, containsAll(['emote_heart', 'washer_jet']));
      } else {
        expect(t['clips'], isNull);
        expect(fx, isNot(contains('emote_heart')));
      }
    }
    // The plain one is the car the Export menu writes without them.
    expect(
      glbs['Race'],
      carGlbJob((CarKit.presets.first.toJson(), FacetLook.ps1.index)),
    );
    // Either way a game finds each wheel at its hub in the wheel's node.
    List<Object?> hubs(Uint8List glb) => [
      for (final n in (glbJson(glb)!['nodes']! as List).cast<Map>())
        if ((n['extras'] as Map?)?['wheel'] == true)
          (n['name'], jsonEncode(n['translation'])),
    ];
    expect(hubs(glbs['Story']!), hubs(glbs['Race']!));
    expect(hubs(glbs['Race']!), isNotEmpty);
  }, timeout: const Timeout(Duration(minutes: 5)));

  test('designs shown in a lighting look: the pack names the look for '
      'each, and its file is in the pack', () async {
    final tmp = await Directory.systemTemp.createTemp('game_pack');
    addTearDown(() => tmp.delete(recursive: true));
    Uint8List bytes(Object? j) =>
        Uint8List.fromList(utf8.encode(jsonEncode(j)));
    final r = await writeGamePack(
      IoLockerFs(tmp),
      parent: '',
      name: 'Lit',
      things: [
        (
          name: 'Juno',
          kind: 'character',
          design: bytes(junoDesign.withLighting('goldenHour').toJson()),
        ),
        (
          name: 'Car',
          kind: 'car',
          design: bytes(CarKit.presets.first.withLighting('showroom').toJson()),
        ),
        (
          name: 'Room',
          kind: 'room',
          design: bytes(
            const RoomDesign(name: 'Room')
                .copyWith(lighting: () => 'torchlight')
                .toJson(),
          ),
        ),
        (
          name: 'Plain',
          kind: 'car',
          design: bytes(CarKit.presets.first.copyWith(name: 'Plain').toJson()),
        ),
      ],
      look: FacetLook.ps1,
      build: (j) async => packThingJob(j),
    );
    expect(r.failed, isEmpty);
    final root = '${tmp.path}/Lit';
    final list =
        jsonDecode(File('$root/$packListFile').readAsStringSync()) as Map;
    final things = (list['things'] as List).cast<Map>();
    final looks = readLightingSet(
      jsonDecode(
        File('$root/${(list['lighting'] as Map)['file']}').readAsStringSync(),
      ) as Map,
    );
    final known = {
      for (final l in [...looks.$1, ...looks.$2]) l.id,
    };
    for (final (name, look) in [
      ('Juno', 'goldenHour'),
      ('Car', 'showroom'),
      ('Room', 'torchlight'),
    ]) {
      final t = things.firstWhere((t) => t['name'] == name);
      expect(t['lighting'], look, reason: name);
      // (The .glb in the pack says so too, and the look is in the pack.)
      final glb = File('$root/${t['file']}').readAsBytesSync();
      expect((glbJson(glb)!['extras'] as Map)['lighting'], look);
      expect(known, contains(look));
    }
    final plain = things.firstWhere((t) => t['name'] == 'Plain');
    expect(plain.containsKey('lighting'), isFalse);
  });

  test('all the Game UI ticked: every piece, the racing HUD\'s index, '
      'all listed; none unless ticked', () async {
    Future<(IoLockerFs, String, Map)> pack({required bool all}) async {
      final tmp = await Directory.systemTemp.createTemp('pack_ui');
      addTearDown(() => tmp.delete(recursive: true));
      final fs = IoLockerFs(tmp);
      final steps = <int>[];
      final r = await writeGamePack(
        fs,
        parent: '',
        name: 'UI',
        things: const [],
        uiThemes: [
          if (all)
            for (final t in uiThemes) t.id,
        ],
        uiStyles: [
          if (all)
            for (final h in racingStyles) h.id,
        ],
        look: FacetLook.ps1,
        onProgress: (d, _) => steps.add(d),
      );
      expect(r.failed, isEmpty);
      expect(r.packed, all ? 1 : 0);
      expect(steps, [0, if (all) 1]);
      final list = jsonDecode(
        utf8.decode((await fs.read('${r.folder}/$packListFile'))!),
      );
      return (fs, r.folder, list as Map);
    }

    final (_, _, none) = await pack(all: false);
    expect(none.containsKey('ui'), isFalse);
    final (fs, folder, list) = await pack(all: true);
    final ui = list['ui'] as Map;
    final files = (ui['files'] as Map).cast<String, int>();
    for (final e in files.entries) {
      expect(e.key, startsWith('$packUiFolder/'));
      expect((await fs.read('$folder/${e.key}'))?.length, e.value);
    }
    Future<Map> json(String path) async =>
        jsonDecode(utf8.decode((await fs.read('$folder/$path'))!)) as Map;
    final kit = await json(ui['file'] as String);
    final pieces = (kit['pieces'] as List).cast<Map>();
    // Every piece there is, each once.
    expect(pieces.map((p) => p['name']).toSet(), {
      for (final p in allUiPieces()) p.name,
    });
    expect(pieces, hasLength(pieces.map((p) => p['name']).toSet().length));
    for (final p in pieces) {
      final car = await json('$packUiFolder/${p['sidecar']}');
      expect(files, contains('$packUiFolder/${car['image']}'));
      expect(car['group'], p['group']);
      expect(car['theme'], p['theme']);
      if (car['palette'] case final String pal) {
        expect(files, contains('$packUiFolder/$pal'));
      }
    }
    // Every piece a racing style's layout places is there.
    final index = await json('$packUiFolder/${kit['racingHud']}');
    final ids = {for (final p in pieces) p['id']};
    for (final style in (index['styles'] as List).cast<Map>()) {
      final own = (style['pieces'] as Map).values.cast<Map>();
      expect(own, isNotEmpty);
      expect(ids, containsAll({for (final p in own) p['id']}));
    }
    // An RPG's screens: windows, bars, cursors, numbers, icons.
    expect(
      {for (final p in pieces) p['group']},
      containsAll(['Windows', 'Bars', 'Cursors', 'Numbers', 'Icons', 'Status']),
    );
  }, timeout: const Timeout.factor(6));

  test('a design that will not build is listed as not made', () async {
    final tmp = await Directory.systemTemp.createTemp('game_pack');
    addTearDown(() => tmp.delete(recursive: true));
    final r = await writeGamePack(
      IoLockerFs(tmp),
      parent: 'Game packs',
      name: 'Bad',
      things: [
        (
          name: 'Not a car',
          kind: 'car',
          design: Uint8List.fromList(utf8.encode('{"kind":"weapon"}')),
        ),
      ],
      look: FacetLook.ps1,
      build: (j) async => packThingJob(j),
    );
    expect(r.packed, 0);
    expect(r.failed, ['Not a car (car)']);
    final list = jsonDecode(
      File('${tmp.path}/Game packs/Bad/$packListFile').readAsStringSync(),
    ) as Map;
    expect((list['things'] as List).single['error'], isNotNull);
  });

  for (final size in const [Size(451, 393), Size(1280, 720)]) {
    testWidgets('the page lists the Locker at $size', (t) async {
      t.view.physicalSize = size;
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      final tmp = await t.runAsync(
        () => Directory.systemTemp.createTemp('game_pack'),
      );
      final locker = (await t.runAsync(() => _locker(tmp!)))!;
      await t.pumpWidget(
        MaterialApp(
          theme: Cc.theme(),
          home: GamePackPage(locker: locker, look: FacetLook.ps1),
        ),
      );
      // (The Locker is read for real: outside the test's fake clock.)
      final state = t.state<GamePackPageState>(find.byType(GamePackPage));
      await t.runAsync(state.reload);
      await t.pump();
      expect(t.takeException(), isNull);
      expect(find.text('Game pack'), findsOneWidget);
      // (Below the tick boxes above the lists: scrolled to on a small
      // screen.)
      await t.scrollUntilVisible(
        find.text('Characters (2)'),
        80,
        scrollable: find.byType(Scrollable).last,
      );
      expect(find.text('Characters (2)'), findsOneWidget);
      await t.ensureVisible(find.text('All').first);
      await t.pump();
      await t.tap(find.text('All').first);
      await t.pump();
      expect(state.picked, hasLength(2));
      // The Game UI's "every" tick boxes: off to start, as the others;
      // each ticks all its themes or styles, and clears them.
      for (final (key, ids) in [
        ('rpg', [for (final u in uiThemes) GamePackPageState.uiThemeId(u.id)]),
        (
          'racing',
          [for (final h in racingStyles) GamePackPageState.uiStyleId(h.id)],
        ),
        (
          'touch',
          [for (final h in racingStyles) GamePackPageState.uiTouchId(h.id)],
        ),
      ]) {
        final box = find.byKey(ValueKey('pack ui $key'));
        await t.scrollUntilVisible(
          box,
          80,
          scrollable: find.byType(Scrollable).last,
        );
        await t.ensureVisible(box);
        await t.pump();
        expect(t.widget<CheckboxListTile>(box).value, isFalse);
        await t.tap(box);
        await t.pump();
        expect(t.widget<CheckboxListTile>(box).value, isTrue);
        expect(state.picked, containsAll(ids));
        await t.tap(box);
        await t.pump();
        expect(state.picked.intersection({...ids}), isEmpty);
      }
      expect(state.picked, hasLength(2));
      await t.runAsync(() => tmp!.delete(recursive: true));
    });
  }
}
