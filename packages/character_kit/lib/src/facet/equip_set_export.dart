part of 'gltf_export.dart';

// The equip set (EXPORTS.md, "Equip set"): a player character as its bare
// body, and every garment of the outfits picked (its own always first)
// fitted to it as a piece of its own (equip_pieces.dart), each its own
// .glb, with one list file, `equip.json`, saying what each piece is: its
// slot, how it goes on, its layer, the bare body's zones it hides, its
// hem ends and what it clashes with. A game puts pieces on and takes them
// off one at a time: an equip screen.

/// The list file at the top of every equip set.
const equipSetFile = 'equip.json';

/// Garments with a hood (`TopPart.hood`). Under a jacket a hood lies
/// over the jacket's collar (owner, 2026-12-17: [equipHoodOver], their
/// `hood` in `equip.json`): the top's own hood (its piece's `hood` node)
/// is hidden and its hood piece for that jacket (`hoodOver`) is worn in
/// its place; a jacket's own hood is hidden too.
const equipHoodParts = {
  'hoodie_two_tone',
  'hoodie_pullover_kangaroo',
  'top_crop_hoodie',
  'jacket_windbreaker_colourblock',
};

/// A hood's `hood` in `equip.json`: under a jacket it lies over the
/// jacket's collar.
const equipHoodOver = 'over';

/// The node of a piece's .glb that is its hood ([equipHoodParts]): hidden
/// while it is under a jacket (or, a jacket's, over a top with a hood).
const equipHoodNode = 'hood';

/// What each layer (`EquipPiece.layer`) holds, by its number.
const equipLayerNames = [
  'socks',
  'bottoms and shoes',
  'tops, greaves (over the bottoms)',
  'jackets',
  'over everything (chains, belts, bags, jewellery, glasses, hats)',
];

/// The slots of an equip set, in the order its items are listed.
final List<String> equipSetSlots = [
  pieceTop,
  pieceOuter,
  pieceBottoms,
  pieceSocks,
  pieceFeet,
  ...pieceAccessorySlots.map((s) => s.name),
];

/// The colours that are the body's (skin, hair, eyes, make-up, what is
/// worn in the hair), not a garment's: a player keeps its own.
const _bodyChannels = {
  ColorChannel.skin,
  ColorChannel.skinShade,
  ColorChannel.hair,
  ColorChannel.hairShade,
  ColorChannel.hairLight,
  ColorChannel.hairRoots,
  ColorChannel.jewel,
  ColorChannel.jewel2,
  ColorChannel.jewel3,
  ColorChannel.eye,
  ColorChannel.blush,
  ColorChannel.line,
};

/// [exportEquipSet] with each outfit's hanging cloth solved ahead on
/// several isolates ([solveClothKeys]): the same files, sooner (a long
/// coat's or a skirt's pieces spend most of the set's time solving their
/// cloth through every clip).
Future<EquipSetExport> exportEquipSetSolved(
  CharacterDesign player, {
  List<CharacterDesign> outfits = const [],
  Underclothes? under,
  FacetLook look = FacetLook.ps1,
  List<FacetClip> Function(FacetModel body)? clips,
  Map<String, Object?> Function(FacetModel body)? extras,
  FaceSets faceSets = FaceSets.standard,
  void Function(int done, int of)? onProgress,
  int? workers,
  Map<String, Quaternion> stand = const {},
}) async {
  final wear = under ?? Underclothes.worn(player) ?? Underclothes.boxerShorts;
  final model = FacetModel.build(bareBodyDesign(player, wear).toSpec(), look);
  final bodyClips = clips?.call(model) ?? const <FacetClip>[];
  final keys = <ClothKeys?>[];
  for (final (n, o) in [player, ...outfits].indexed) {
    final fitted = n == 0 ? player : equipFitted(player, o);
    final dressed = FacetModel.build(fitted.toSpec(), look);
    keys.add(
      ClothRig.of(dressed).grids.isEmpty || bodyClips.isEmpty
          ? null
          : await solveClothKeys(dressed, bodyClips, workers: workers),
    );
  }
  return exportEquipSet(
    player,
    outfits: outfits,
    under: under,
    look: look,
    // (the clips the keys were solved for: the same, made once)
    clips: (_) => bodyClips,
    extras: extras,
    faceSets: faceSets,
    onProgress: onProgress,
    clothKeys: keys,
    stand: stand,
  );
}

/// What to wear instead of a garment cut for one build only: the closest
/// one every build has, by the slot's key in a design ([wear]), painted
/// in the outfit's own colours ([colors]: the stand-in's channel from the
/// garment's).
typedef EquipStandIn = ({Map<String, String> wear, Map<String, String> colors});

/// The stand-ins ([EquipStandIn]) by the garment's id: the first three
/// characters' own clothes, each measured on one build.
const equipStandIns = <String, EquipStandIn>{
  'cropJacket': (
    wear: {'top': 'tee_boxy_oversized', 'outer': 'jacket_crop_track'},
    colors: {
      ColorChannel.outer: ColorChannel.top,
      ColorChannel.trim: ColorChannel.accent,
      ColorChannel.top: ColorChannel.under,
    },
  ),
  'layeredTee': (
    wear: {'top': 'sweat_crewneck_raglan'},
    colors: {
      ColorChannel.top: ColorChannel.top,
      ColorChannel.accent: ColorChannel.accent,
    },
  ),
  'pufferVest': (
    wear: {'top': 'tee_long_pocket', 'outer': 'jacket_crop_puffer'},
    colors: {
      ColorChannel.outer: ColorChannel.top,
      ColorChannel.trim: ColorChannel.accent,
      ColorChannel.top: ColorChannel.under,
    },
  ),
  'shortsAndSlouchSocks': (
    wear: {'bottom': 'shorts_skater_baggy'},
    colors: {ColorChannel.bottomTrim: ColorChannel.bottom},
  ),
  'baggyPants': (
    wear: {'bottom': 'pants_cargo_baggy'},
    colors: {ColorChannel.bottomTrim: ColorChannel.bottom},
  ),
  'longShorts': (
    wear: {'bottom': 'shorts_skater_baggy'},
    colors: {ColorChannel.bottomTrim: ColorChannel.accent},
  ),
  'platform': (
    wear: {'shoes': 'shoe_platform_hi_quilted'},
    colors: {
      ColorChannel.shoePanel: ColorChannel.shoe,
      ColorChannel.shoeHeel: ColorChannel.accent,
      ColorChannel.lace: ColorChannel.accent,
    },
  ),
  'skate': (
    wear: {'shoes': 'shoe_skate_suede_low'},
    colors: {
      ColorChannel.shoePanel: ColorChannel.shoe,
      ColorChannel.shoeHeel: ColorChannel.shoe,
      ColorChannel.lace: ColorChannel.sole,
    },
  ),
  'highTop': (
    wear: {'shoes': 'shoe_skate_mid'},
    colors: {
      ColorChannel.shoePanel: ColorChannel.shoe,
      ColorChannel.shoeHeel: ColorChannel.top,
      ColorChannel.lace: ColorChannel.shoe,
    },
  ),
};

/// [outfit]'s clothes on [player]: the outfit's design with the player's
/// name, body, sliders, face, hair (and what is worn in it) and body
/// colours; nothing carried. Its pieces are the outfit's garments fitted
/// to the player.
CharacterDesign equipFitted(CharacterDesign player, CharacterDesign outfit) {
  final p = player.toJson();
  final o = Map<String, Object?>.of(outfit.toJson());
  for (final k in const [
    'name',
    'body',
    'bodyName',
    'proportions',
    'tweaks',
    'face',
    'hair',
  ]) {
    if (p.containsKey(k)) {
      o[k] = p[k];
    } else {
      o.remove(k);
    }
  }
  o['colors'] = {
    for (final e in (o['colors']! as Map).entries)
      if (!_bodyChannels.contains(e.key)) e.key: e.value,
    for (final e in (p['colors']! as Map).entries)
      if (_bodyChannels.contains(e.key)) e.key: e.value,
  };
  final locks = PartSlot.locks.name;
  o['accessories'] = {
    for (final e in (o['accessories']! as Map).entries)
      if (e.key != locks) e.key: e.value,
    locks: ?(p['accessories']! as Map)[locks],
  };
  o.remove('weapons');
  // What is not made for the player's body: the closest garment that is
  // ([equipStandIns]), else the bare body's own in its place (listed as
  // skipped in the set).
  final body = player.body;
  bool fits(FacetPart? part) =>
      part != null &&
      part.fitsBody(body) &&
      switch (part) {
        TopPart t => t.hasShape(body),
        BottomPart b => b.hasShape(body),
        ShoePart s => s.hasShape(body),
        _ => true,
      };
  final own = (o['colors']! as Map).cast<String, Object?>();
  final colors = Map<String, Object?>.of(own);
  o['colors'] = colors;
  for (final slot in const ['top', 'bottom', 'shoes']) {
    final part = switch (slot) {
      'top' => FacetParts.top(o[slot] as String?),
      'bottom' => FacetParts.bottom(o[slot] as String?),
      _ => FacetParts.shoes(o[slot] as String?),
    };
    final standIn = equipStandIns[o[slot]];
    if (fits(part) || standIn == null) continue;
    // (A jacket of the outfit's own stays, over the stand-in's top.)
    final jacket = standIn.wear.containsKey('outer') && o['outer'] != null;
    for (final w in standIn.wear.entries) {
      if (w.key == 'outer') {
        if (jacket) continue;
        o['outerOpen'] = true;
      }
      o[w.key] = w.value;
    }
    for (final c in standIn.colors.entries) {
      if (jacket &&
          const {ColorChannel.outer, ColorChannel.trim}.contains(c.key)) {
        continue;
      }
      if (own[c.value] case final v?) colors[c.key] = v;
      final shade = own['${c.value}Shade'];
      if (shade != null && ColorChannel.all.contains('${c.key}Shade')) {
        colors['${c.key}Shade'] = shade;
      } else {
        colors.remove('${c.key}Shade');
      }
    }
  }
  if (!fits(FacetParts.top(o['top'] as String?))) {
    o['top'] = Underclothes.boxerShorts.top;
  }
  if (o['outer'] case final String id when !fits(FacetParts.top(id))) {
    o.remove('outer');
    o.remove('outerOpen');
  }
  if (!fits(FacetParts.bottom(o['bottom'] as String?))) {
    o['bottom'] = Underclothes.boxerShorts.bottom;
  }
  if (!fits(FacetParts.shoes(o['shoes'] as String?))) o['shoes'] = barefootId;
  if (!fits(FacetParts.find(PartSlot.socks, o['socks'] as String? ?? ''))) {
    o['socks'] = 'plain';
  }
  o['accessories'] = {
    for (final e in (o['accessories']! as Map).entries)
      if (fits(
        FacetParts.find(
          PartSlot.values.byName(e.key as String),
          e.value as String,
        ),
      ))
        e.key: e.value,
  };
  return CharacterDesign.fromJson(o);
}

/// An equip set: its files by path (`/`-separated, relative to the set's
/// folder; [equipSetFile] among them) and the list file's contents.
class EquipSetExport {
  const EquipSetExport(this.files, this.index);
  final Map<String, Uint8List> files;
  final Map<String, Object?> index;
}

/// One thing an outfit wears that could not go into the set.
typedef _Skipped = ({
  String from,
  String slot,
  String part,
  String reason,
  List<String> insteadSlots,
});

/// The equip set of [player]: its bare body in [under] (the set it wears,
/// if it wears one; boxer shorts if not) and every garment worn by
/// [player] and by [outfits] (their names: where an item came from),
/// fitted to [player] and made in [look]. Items that come out the same
/// (the same garment in the same colours) are one item. [clips] gives
/// the bare body's animations, [extras] more of its file extras (the
/// clip set), both from the bare body's model. [faceSets]: which face
/// pictures the bare body carries, as a character's export
/// ([exportFacetGlb]). [onProgress] hears each outfit as it starts (done,
/// of all). [clothKeys]: each outfit's hanging cloth's keys solved ahead
/// for [clips] (the player's first; [exportEquipSetSolved]), else solved
/// here. [stand]: how the bare body's joints are turned when no clip plays
/// ([exportFacetGlbInfo]).
EquipSetExport exportEquipSet(
  CharacterDesign player, {
  List<CharacterDesign> outfits = const [],
  Underclothes? under,
  FacetLook look = FacetLook.ps1,
  List<FacetClip> Function(FacetModel body)? clips,
  Map<String, Object?> Function(FacetModel body)? extras,
  FaceSets faceSets = FaceSets.standard,
  void Function(int done, int of)? onProgress,
  List<ClothKeys?>? clothKeys,
  Map<String, Quaternion> stand = const {},
}) {
  final wear = under ?? Underclothes.worn(player) ?? Underclothes.boxerShorts;
  final files = <String, Uint8List>{};
  final name = player.name;
  final stem = _fileStem(name, 'Character');

  // ---- the bare body.
  final bare = bareBodyDesign(player, wear);
  final model = FacetModel.build(bare.toSpec(), look);
  final bodyClips = clips?.call(model) ?? const <FacetClip>[];
  final body = exportFacetGlbInfo(
    model,
    clips: bodyClips,
    design: bare.toJson(),
    bareZones: true,
    faceSets: faceSets,
    stand: stand,
    extras: {...?extras?.call(model), 'equipSet': equipSetFile},
  );
  final bodyFile = '$stem.glb';
  files[bodyFile] = body.bytes;
  // (Its clips' sidecar, as a character's export has beside it.)
  final sidecar = bodyClips.isEmpty ? null : glbClipsSidecarBytes(body.bytes);
  final sidecarFile = '$stem$clipsSidecarSuffix';
  if (sidecar != null) files[sidecarFile] = sidecar;
  final at = model.bindJoints;
  final chains = _swayChains(
    {'hair': ?model.parts['hair']},
    at,
    coatFor: model.spec,
    // (after the leg bends: the bare body has no other extra joints)
    start: facetJoints.length + ClothRig.of(model).extraCount,
  );

  // ---- the items, outfit by outfit (the player's own first).
  final wearers = [player, ...outfits];
  final items = <Map<String, Object?>>[];
  final byDigest = <String, Map<String, Object?>>{};
  final usedIds = <String>{};
  final outfitList = <Map<String, Object?>>[];
  final skippedList = <Map<String, Object?>>[];
  // (Each item's design as it is made, for the hoods over jackets.)
  final fittedOf = <String, CharacterDesign>{};
  for (final (n, o) in wearers.indexed) {
    onProgress?.call(n, wearers.length);
    final fitted = n == 0 ? player : equipFitted(player, o);
    final from = o.name;
    final spec = fitted.toSpec();
    FacetModel? dressed;
    FacetModel dressedModel() => dressed ??= FacetModel.build(spec, look);
    // (Its hanging cloth as the creator has it on this outfit: one rig,
    // each clip solved once for all its pieces.)
    _PieceCloth? cloth;
    _PieceCloth? clothOf(EquipPiece p) {
      if (p.mount != 'skin' || p.mesh.cloth == null || bodyClips.isEmpty) {
        return null;
      }
      if (!const {pieceTop, pieceOuter, pieceBottoms}.contains(p.slot)) {
        return null;
      }
      final c = cloth ??= _PieceCloth(
        ClothRig.of(dressedModel()),
        bodyClips,
        clothKeys == null || n >= clothKeys.length ? null : clothKeys[n],
      );
      return c.rig.grids.isEmpty ? null : c;
    }

    final worn = <String>[];
    final wornIn = <String, String>{};
    final skipped = <_Skipped>[];
    for (final slot in equipSetSlots) {
      final partId = _wornIn(fitted, slot);
      if (_wornIn(o, slot) case final want? when want != partId) {
        skipped.add((
          from: from,
          slot: slot,
          part: want,
          reason: 'not made for this body',
          insteadSlots: [
            for (final key
                in equipStandIns[want]?.wear.keys ?? const <String>[])
              // (a jacket of the outfit's own is not the stand-in's)
              if (key != 'outer' || o.outer == null) _designSlot[key]!,
          ],
        ));
      }
      if (partId == null) continue;
      final ends = <String, EquipPiece>{};
      EquipPiece? piece;
      if (slot == pieceBottoms) {
        for (final e in pieceHemEnds) {
          if (equipPiece(fitted, slot, look: look, hem: e) case final p?) {
            ends[e] = p;
          }
        }
        piece = ends[hemOver] ?? ends.values.firstOrNull;
      } else {
        piece = equipPiece(fitted, slot, look: look, model: dressedModel);
      }
      if (piece == null) continue;
      final digest = [
        slot,
        piece.part.id,
        for (final p in ends.isEmpty ? [piece] : ends.values) _digest(p),
      ].join(' ');
      if (byDigest[digest] case final same?) {
        (same['from']! as List<String>).add(from);
        worn.add(wornIn[slot] = same['id']! as String);
        continue;
      }
      final folder = slot;
      final label = piece.part.label;
      final base = _fileStem(label, slot);
      var itemStem = base;
      for (
        var k = 2;
        usedIds.contains('$folder/$itemStem'.toLowerCase());
        k++
      ) {
        itemStem = '$base $k';
      }
      final id = '$folder/$itemStem';
      usedIds.add(id.toLowerCase());
      Map<String, Object?> pieceExtras(EquipPiece p, {String? hem}) => {
        'id': id,
        'label': label,
        'sizedFor': name,
        'hem': ?(hem ?? p.hem),
        'design': {
          'slot': slot,
          'part': p.part.id,
          'hem': ?hem,
          'character': fitted.toJson(),
        },
      };
      final entry = <String, Object?>{
        'id': id,
        'label': label,
        'part': piece.part.id,
        'slot': slot,
        'mount': piece.mount,
        'layer': piece.layer,
        'hides': piece.hides,
        'covers': piece.covers,
        'clashes': piece.clashes,
        'colourway': ?_colourway(fitted, slot, piece.part),
        'iconView': ?switch (piece.part) {
          AccessoryPart(:final iconView?) => {
            'yaw': iconView.yaw,
            'pitch': iconView.pitch,
          },
          _ => null,
        },
        if (piece.part case AccessoryPart(iconBothSides: true))
          'iconBothSides': true,
        'from': <String>[from],
      };
      if (slot == pieceBottoms) {
        final written = <String, String>{};
        final hemFiles = <String, Object?>{};
        for (final e in ends.entries) {
          final key = _digest(e.value);
          var file = written[key];
          if (file == null) {
            file = '$id - ${e.key}.glb';
            final glb = _equipPieceGlb(
              e.value,
              label: label,
              look: look,
              spec: model.spec,
              at: at,
              chains: chains,
              extras: pieceExtras(e.value, hem: e.key),
              cloth: clothOf(e.value),
            );
            files[file] = glb.bytes;
            written[key] = file;
            if (e.key == hemOver || !entry.containsKey('size')) {
              _sizeInto(entry, glb);
              _clothBonesInto(entry, glb);
            }
          }
          hemFiles[e.key] = {'file': file, 'bytes': files[file]!.length};
        }
        final first = (hemFiles[hemOver] ?? hemFiles.values.first)! as Map;
        entry['file'] = first['file'];
        entry['bytes'] = first['bytes'];
        entry['hemEnds'] = hemFiles;
      } else {
        final file = '$id.glb';
        final glb = _equipPieceGlb(
          piece,
          label: label,
          look: look,
          spec: model.spec,
          at: at,
          chains: chains,
          extras: pieceExtras(piece),
          cloth: clothOf(piece),
        );
        files[file] = glb.bytes;
        entry['file'] = file;
        entry['bytes'] = glb.bytes.length;
        if (piece.mount == 'attach') {
          entry['attach'] = (glb.json['extras']! as Map)['attach'];
        }
        if (piece.hem != null) entry['hem'] = piece.hem;
        _sizeInto(entry, glb);
        _clothBonesInto(entry, glb);
        if (piece.hair case final hair?) {
          final hairFile = '$id hair.glb';
          final h = _equipPieceGlb(
            hair,
            label: '$label (hair)',
            look: look,
            spec: model.spec,
            at: at,
            chains: chains,
            extras: {
              ...pieceExtras(hair),
              'hairFor': id,
              'replaces': 'mesh_hair',
            },
          );
          files[hairFile] = h.bytes;
          entry['hair'] = {
            'file': hairFile,
            'bytes': h.bytes.length,
            'replaces': 'mesh_hair',
          };
        }
      }
      if (piece.hoodTriangles > 0) {
        entry['hood'] = equipHoodOver;
        entry['hoodNode'] = equipHoodNode;
      }
      fittedOf[id] = fitted;
      // (Zipped, a jacket is worn as the top: the top comes off.)
      if (piece.replacesTop) entry['replacesTop'] = true;
      if (piece.clearTriangles > 0) entry['clear'] = true;
      entry['doubleSided'] = piece.doubleSided;
      if (piece.depthBias > 0) entry['depthBias'] = _round(piece.depthBias);
      byDigest[digest] = entry;
      items.add(entry);
      worn.add(wornIn[slot] = id);
    }
    outfitList.add({'name': from, 'items': worn});
    for (final s in skipped) {
      skippedList.add({
        'from': s.from,
        'slot': s.slot,
        'part': s.part,
        'reason': s.reason,
        'instead': [for (final i in s.insteadSlots) ?wornIn[i]],
      });
    }
  }
  onProgress?.call(wearers.length, wearers.length);

  // ---- each top with a hood under each jacket: its hood over the
  // jacket's collar, a piece of its own to wear in place of its own.
  for (final top in items) {
    if (top['slot'] != pieceTop || top['hood'] == null) continue;
    final topId = top['id']! as String;
    final over = <String, Object?>{};
    for (final j in items) {
      if (j['slot'] != pieceOuter || j['clear'] == true) continue;
      if (j['part'] == top['part']) continue;
      final jacket = fittedOf[j['id']]!;
      final d = fittedOf[topId]!.copyWith(
        outer: jacket.outer,
        outerOpen: jacket.outerOpen,
      );
      final hood = equipPiece(d, pieceHood, look: look);
      if (hood == null) continue;
      final jacketId = j['id']! as String;
      final file = '$topId - hood over ${jacketId.split('/').last}.glb';
      final glb = _equipPieceGlb(
        hood,
        label: '${top['label']} (hood over ${j['label']})',
        look: look,
        spec: model.spec,
        at: at,
        chains: chains,
        extras: {
          'id': '$topId hood over $jacketId',
          'label': '${top['label']} (hood over ${j['label']})',
          'sizedFor': name,
          'hoodFor': topId,
          'over': jacketId,
          'design': {
            'slot': pieceHood,
            'part': hood.part.id,
            'character': d.toJson(),
          },
        },
      );
      files[file] = glb.bytes;
      over[jacketId] = {'file': file, 'bytes': glb.bytes.length};
    }
    if (over.isNotEmpty) top['hoodOver'] = over;
  }

  // ---- what clashes with what, by item in this set.
  for (final e in items) {
    final with_ = (e['clashes']! as List).cast<String>().toSet();
    e['clashesWith'] = [
      if (with_.contains(clashBody)) clashBody,
      for (final o in items)
        if (!identical(o, e) && with_.contains(o['part'])) o['id'],
    ];
  }

  final bodyExtras = body.json['extras']! as Map;
  final index = <String, Object?>{
    'kind': 'equip_set',
    'version': 1,
    'character': name,
    'look': look.name,
    'units': 'metres',
    'up': '+Y',
    'forward': '+Z',
    'body': {
      'file': bodyFile,
      'bytes': body.bytes.length,
      'underclothes': wear.name,
      'zones': bodyExtras['bodyZones'],
      'zonePrefix': bareZonePrefix,
      'hair': 'mesh_hair',
      'joints': bodyExtras['joints'],
      if (bodyExtras['swayChains'] case final s?)
        'swayChains': [for (final c in s as List) (c as Map)['name']],
      if (body.json['animations'] case final List a)
        'clips': [for (final c in a) (c as Map)['name']],
      if (sidecar != null)
        'sidecars': {
          'clips': {'file': sidecarFile, 'bytes': sidecar.length},
        },
    },
    'slots': equipSetSlots,
    'layers': equipLayerNames,
    'hemEnds': pieceHemEnds,
    'clashBody': clashBody,
    'items': items,
    'outfits': outfitList,
    if (skippedList.isNotEmpty) 'skipped': skippedList,
  };
  files[equipSetFile] = utf8.encode(
    const JsonEncoder.withIndent('  ').convert(index),
  );
  return EquipSetExport(files, index);
}

/// [name] cleaned up to be a file name, as the creator's exports do
/// ([fallback] if nothing is left).
String _fileStem(String name, String fallback) {
  final f = name.replaceAll(RegExp(r'[^A-Za-z0-9 _-]'), '').trim();
  return f.isEmpty ? fallback : f;
}

/// The set's slot of a stand-in's key ([EquipStandIn.wear]).
const _designSlot = {
  'top': pieceTop,
  'outer': pieceOuter,
  'bottom': pieceBottoms,
  'shoes': pieceFeet,
};

/// The part [d] wears in [slot] (null: nothing a piece is made of).
String? _wornIn(CharacterDesign d, String slot) => switch (slot) {
  pieceTop => d.top,
  pieceOuter => d.outer,
  pieceBottoms => d.bottom,
  pieceSocks => d.socks,
  pieceFeet => d.shoes,
  _ => d.accessories[PartSlot.values.byName(slot)],
};

/// The name of [part]'s colourway [d] wears it in, if it is one of its
/// own (its colours all as the colourway has them).
String? _colourway(CharacterDesign d, String slot, FacetPart part) {
  final scope = switch (slot) {
    pieceTop => ColorScope.top,
    pieceOuter => ColorScope.outer,
    pieceBottoms => ColorScope.bottom,
    pieceSocks => ColorScope.socks,
    pieceFeet => ColorScope.shoes,
    _ => null,
  };
  int? colour(String channel) =>
      (scope == null ? null : d.colors[ColorScope.key(scope, channel)]) ??
      (slot == pieceOuter
          ? d.colors[ColorScope.key(ColorScope.top, channel)]
          : null) ??
      d.colors[channel];
  // (Colours the design leaves out are worked out from the ones it has,
  // as the colourway's are: only those it has are compared.)
  for (final c in part.colorways) {
    var same = 0;
    var differs = false;
    for (final e in c.colors.entries) {
      final have = colour(e.key);
      if (have == null) continue;
      if (have == e.value) {
        same++;
      } else {
        differs = true;
        break;
      }
    }
    if (!differs && same > 0) return c.name;
  }
  return null;
}

/// A short fingerprint of [p]'s shape and picture: pieces that match are
/// the same item.
String _digest(EquipPiece p) {
  var h = 0x811c9dc5;
  void add(Uint8List bytes) {
    for (final b in bytes) {
      h = ((h ^ b) * 0x01000193) & 0xFFFFFFFF;
    }
  }

  final pos = Float32List.fromList(p.mesh.mesh.positions);
  add(pos.buffer.asUint8List());
  add(
    p.texture.buffer.asUint8List(
      p.texture.offsetInBytes,
      p.texture.lengthInBytes,
    ),
  );
  return '${p.mesh.mesh.triangleCount}:${p.textureWidth}x${p.textureHeight}:'
      '${h.toRadixString(16)}';
}

/// [glb]'s triangles and box into [entry].
void _sizeInto(Map<String, Object?> entry, FacetGlbInfo glb) {
  final x = glb.json['extras']! as Map;
  entry['triangles'] = x['triangles'];
  entry['size'] = x['size'];
  entry['bounds'] = x['bounds'];
}

/// [glb]'s cloth bones (its `extras.clothBones`) into [entry], if it has
/// any (none: none written).
void _clothBonesInto(Map<String, Object?> entry, FacetGlbInfo glb) {
  final bones = (glb.json['extras']! as Map)['clothBones'];
  if (bones is List && bones.isNotEmpty) {
    entry['clothBones'] = bones;
  } else {
    entry.remove('clothBones');
  }
}

/// Piece [p] as a .glb of its own, made for the body whose bind joints
/// are [at] ([spec]: its attach points) and whose swaying bones are
/// [chains]. Bending pieces (`mount: skin`) are skinned to the same
/// skeleton as the body (the same joint names, the same bind pose: bind
/// it to the body's skeleton); attached ones (`mount: attach`) are in
/// the frame of the attach points they go on, as equipment is.
FacetGlbInfo _equipPieceGlb(
  EquipPiece p, {
  required String label,
  required FacetLook look,
  required FacetSpec spec,
  required Map<String, Vector3> at,
  required List<_SwayChain> chains,
  required Map<String, Object?> extras,
  _PieceCloth? cloth,
}) {
  final b = _Buffers();
  final m = p.mesh.mesh;
  final nearest = look.nearest;
  final image = b.view(_png(p.texture, p.textureWidth, p.textureHeight));
  final materials = <Map<String, Object?>>[
    {
      'name': 'piece',
      'pbrMetallicRoughness': {
        'baseColorTexture': {'index': 0},
        'metallicFactor': 0,
        'roughnessFactor': 1,
      },
      if (p.doubleSided) 'doubleSided': true,
      if (_hasTransparency(p.texture)) ...{
        'alphaMode': 'MASK',
        'alphaCutoff': 0.5,
      },
      'extensions': {'KHR_materials_unlit': <String, Object?>{}},
    },
  ];
  if (p.clearTriangles > 0 || p.movers.any((o) => o.clear)) {
    final t = p.clearColor;
    double ch(int s) => linearChannel((t >> s) & 255);
    final tint = p.clearTint;
    materials.add({
      'name': 'clear',
      'pbrMetallicRoughness': {
        // (Its picture through the tint where the creator shows it.)
        if (p.clearTextured) 'baseColorTexture': {'index': 0},
        'baseColorFactor': [ch(16), ch(8), ch(0), 0.4],
        'metallicFactor': 0,
        'roughnessFactor': 0.2,
      },
      'doubleSided': true,
      'alphaMode': 'BLEND',
      'extensions': {'KHR_materials_unlit': <String, Object?>{}},
      if (tint != null)
        'extras': {
          'clear': _clearJson(
            p.clearLook ?? tint.kind.look,
            tint,
            p.clearTextured ? 'piece' : null,
          ),
        },
    });
  }
  // Its moving parts' triangles: on nodes of their own (below).
  final moving = <int>{
    for (final o in p.movers)
      for (var t = o.first; t < o.first + o.count; t++) t,
  };
  final jointNode = <String, int>{};

  final nodes = <Map<String, Object?>>[
    {'name': label, 'children': <int>[]},
  ];
  final meshes = <Map<String, Object?>>[];
  final skins = <Map<String, Object?>>[];
  final box = ExportBox();
  var vertices = 0, triangles = 0;
  final attachNodes = <String>[];
  final skinned = p.mount != 'attach';

  /// One primitive of [count] triangle corners: their positions (moved by
  /// [origin]), normals, texture places, light, and skin.
  Map<String, Object?> primitive(
    List<int> corners, {
    Vector3? origin,
    Uint8List? joints,
    Float32List? weights,
    required int material,
    Vector3? boxFrom,
  }) {
    final n = corners.length;
    vertices += n;
    triangles += n ~/ 3;
    final pos = Float32List(n * 3);
    final nor = Float32List(n * 3);
    final uv = Float32List(n * 2);
    final col = Uint16List(n * 4);
    final jo = joints == null ? null : Uint8List(n * 4);
    final we = weights == null ? null : Float32List(n * 4);
    final lo = [double.infinity, double.infinity, double.infinity];
    final hi = [-double.infinity, -double.infinity, -double.infinity];
    for (final (k, v) in corners.indexed) {
      for (var a = 0; a < 3; a++) {
        final o = origin == null
            ? 0.0
            : (a == 0
                  ? origin.x
                  : a == 1
                  ? origin.y
                  : origin.z);
        final x = m.positions[v * 3 + a] - o;
        pos[k * 3 + a] = x;
        nor[k * 3 + a] = m.normals[v * 3 + a];
        lo[a] = math.min(lo[a], pos[k * 3 + a]);
        hi[a] = math.max(hi[a], pos[k * 3 + a]);
      }
      uv[k * 2] = m.uvs[v * 2];
      uv[k * 2 + 1] = m.uvs[v * 2 + 1];
      final c = m.colors?[v] ?? 0xFFFFFFFF;
      col[k * 4] = _linear[(c >> 16) & 0xFF];
      col[k * 4 + 1] = _linear[(c >> 8) & 0xFF];
      col[k * 4 + 2] = _linear[c & 0xFF];
      col[k * 4 + 3] = 0xFFFF;
      if (jo != null) {
        for (var q = 0; q < 4; q++) {
          jo[k * 4 + q] = joints![v * 4 + q];
          we![k * 4 + q] = weights![v * 4 + q];
        }
      }
    }
    // (The bounds in the piece's own frame: [boxFrom] is where a moving
    // part's frame is in it.)
    if (boxFrom == null) {
      box.addPositions(pos);
    } else {
      final shifted = Float32List.fromList(pos);
      for (var i = 0; i < shifted.length; i++) {
        shifted[i] += boxFrom[i % 3];
      }
      box.addPositions(shifted);
    }
    final big = n > 65535;
    final ind = big
        ? Uint32List.fromList([for (var i = 0; i < n; i++) i]).buffer
              .asUint8List()
        : Uint16List.fromList([for (var i = 0; i < n; i++) i]).buffer
              .asUint8List();
    return {
      'attributes': {
        'POSITION': b.accessor(
          b.view(pos.buffer.asUint8List(), target: _arrayBuffer),
          _float,
          n,
          'VEC3',
          min: lo,
          max: hi,
        ),
        'NORMAL': b.accessor(
          b.view(nor.buffer.asUint8List(), target: _arrayBuffer),
          _float,
          n,
          'VEC3',
        ),
        'TEXCOORD_0': b.accessor(
          b.view(uv.buffer.asUint8List(), target: _arrayBuffer),
          _float,
          n,
          'VEC2',
        ),
        'COLOR_0': b.accessor(
          b.view(col.buffer.asUint8List(), target: _arrayBuffer),
          _ushort,
          n,
          'VEC4',
          normalized: true,
        ),
        if (jo != null) ...{
          'JOINTS_0': b.accessor(
            b.view(jo, target: _arrayBuffer),
            _ubyte,
            n,
            'VEC4',
          ),
          'WEIGHTS_0': b.accessor(
            b.view(we!.buffer.asUint8List(), target: _arrayBuffer),
            _float,
            n,
            'VEC4',
          ),
        },
      },
      'indices': b.accessor(
        b.view(ind, target: _elementBuffer),
        big ? _uint : _ushort,
        n,
        'SCALAR',
      ),
      'material': material,
      'mode': 4,
    };
  }

  final idx = m.indices;
  List<String>? skinNames;
  if (skinned) {
    // ---- the body's skeleton: its 17 joints, then its swaying bones.
    const parents = {
      'spine': 'hips',
      'chest': 'spine',
      'neck': 'chest',
      'head': 'neck',
      'upperArmL': 'chest',
      'lowerArmL': 'upperArmL',
      'handL': 'lowerArmL',
      'upperArmR': 'chest',
      'lowerArmR': 'upperArmR',
      'handR': 'lowerArmR',
      'upperLegL': 'hips',
      'lowerLegL': 'upperLegL',
      'footL': 'lowerLegL',
      'upperLegR': 'hips',
      'lowerLegR': 'upperLegR',
      'footR': 'lowerLegR',
    };
    final nodeOf = <String, int>{};
    for (final j in facetJoints) {
      final up = parents[j];
      final q = up == null ? at[j]! : at[j]! - at[up]!;
      nodes.add({
        'name': j,
        'translation': _f32([q.x, q.y, q.z]),
      });
      nodeOf[j] = nodes.length - 1;
      jointNode[j] = nodes.length - 1;
      final parent = up == null ? nodes[0] : nodes[nodeOf[up]!];
      ((parent['children'] ??= <int>[]) as List<int>).add(nodes.length - 1);
    }
    final skinJoints = [for (final j in facetJoints) nodeOf[j]!];
    final skinAt = [for (final j in facetJoints) at[j]!];
    // The leg bends (cloth.dart), as the body has them: the same names,
    // keyed by the body's clips.
    for (final l in legBends) {
      final q = at[facetJoints[l.child]]! - at[facetJoints[l.parent]]!;
      nodes.add({
        'name': l.name,
        'translation': _f32([q.x, q.y, q.z]),
        'extras': {'legBend': true},
      });
      final kid = nodes.length - 1;
      final up = nodes[nodeOf[facetJoints[l.parent]]!];
      ((up['children'] ??= <int>[]) as List<int>).add(kid);
      skinJoints.add(kid);
      skinAt.add(at[facetJoints[l.child]]!);
    }
    for (final c in chains) {
      var up = nodeOf[c.rule.parent]!;
      var from = at[c.rule.parent]!;
      for (final (k, j) in c.joints.indexed) {
        final q = c.at[k] - from;
        nodes.add({
          'name': j,
          'translation': _f32([q.x, q.y, q.z]),
          'extras': {'sway': true, 'swayChain': c.name},
        });
        final kid = nodes.length - 1;
        ((nodes[up]['children'] ??= <int>[]) as List<int>).add(kid);
        skinJoints.add(kid);
        skinAt.add(c.at[k]);
        up = kid;
        from = c.at[k];
      }
    }
    // Its hanging cloth's bones (cloth.dart), as the creator has them on
    // the outfit it came from: under the hips, after the rest, named for
    // its slot so no two pieces' bones share a name ([equipClothBone]).
    final clothFirst = skinJoints.length;
    final clothNames = <String>[];
    final grids = cloth?.gridsOf(p) ?? const <ClothGrid>[];
    for (final g in grids) {
      for (var c = 0; c < g.chains; c++) {
        for (var k = 0; k < g.rows; k++) {
          final name = equipClothBone(p.slot, g.boneName(c, k));
          final up = k == 0
              ? nodeOf['hips']!
              : jointNode[equipClothBone(p.slot, g.boneName(c, k - 1))]!;
          final q = g.bind[c][k + 1] - (k == 0 ? at['hips']! : g.bind[c][k]);
          nodes.add({
            'name': name,
            'translation': _f32([q.x, q.y, q.z]),
            'extras': {'cloth': true},
          });
          final kid = nodes.length - 1;
          jointNode[name] = kid;
          ((nodes[up]['children'] ??= <int>[]) as List<int>).add(kid);
          skinJoints.add(kid);
          skinAt.add(g.bind[c][k + 1]);
          clothNames.add(name);
        }
      }
    }
    if (skinJoints.length > 255) {
      throw StateError('$label: ${skinJoints.length} joints (most 255)');
    }
    skinNames = [
      ...facetJoints,
      for (final l in legBends) l.name,
      for (final c in chains) ...c.joints,
      ...clothNames,
    ];
    final ibm = Float32List(skinAt.length * 16);
    for (final (k, q) in skinAt.indexed) {
      final o = k * 16;
      ibm[o] = 1;
      ibm[o + 5] = 1;
      ibm[o + 10] = 1;
      ibm[o + 15] = 1;
      ibm[o + 12] = -q.x;
      ibm[o + 13] = -q.y;
      ibm[o + 14] = -q.z;
    }
    skins.add({
      'name': '${label}_skin',
      'joints': skinJoints,
      'skeleton': nodeOf['hips']!,
      'inverseBindMatrices': b.accessor(
        b.view(ibm.buffer.asUint8List()),
        _float,
        skinAt.length,
        'MAT4',
      ),
    });

    // ---- its skin: the piece's own weights, adding up to one; what
    // hangs below the hips (a long top, a coat) and a hat's hair on the
    // body's swaying bones, as the character's own export has them.
    final n = m.vertexCount;
    final joints = Uint8List(n * 4);
    final weights = Float32List(n * 4);
    for (var i = 0; i < n; i++) {
      // (Points between a leg joint and its parent on the leg bends.)
      final w = legBendWeights([
        for (var k = 0; k < 4; k++)
          if (p.mesh.weights[i * 4 + k] > 0)
            (
              p.mesh.joints[i * 4 + k] < facetJoints.length
                  ? p.mesh.joints[i * 4 + k]
                  : FJ.hips,
              p.mesh.weights[i * 4 + k].toDouble(),
            ),
      ])..sort((a, b) => b.$2.compareTo(a.$2));
      for (final (k, (j, v)) in w.take(4).indexed) {
        joints[i * 4 + k] = j;
        weights[i * 4 + k] = v;
      }
    }
    for (var i = 0; i < n; i++) {
      var sum = 0.0;
      for (var k = 0; k < 4; k++) {
        sum += weights[i * 4 + k];
      }
      if (sum > 0 && (sum - 1).abs() > 1e-6) {
        for (var k = 0; k < 4; k++) {
          weights[i * 4 + k] /= sum;
        }
      }
    }
    // (Its cloth on its cloth bones, as the character's own export has
    // it: each corner on a grid point's chains, by where it is on the
    // grid.)
    if (grids.isNotEmpty) {
      final rig = cloth!.rig;
      final (wj, ww) = rig.weightsFor(p.slot, p.mesh);
      final cl = p.mesh.cloth!;
      final boneAt = <int, int>{};
      var next = clothFirst;
      for (final g in grids) {
        for (var i = 0; i < g.chains * g.rows; i++) {
          boneAt[facetJoints.length + g.first + i] = next++;
        }
      }
      for (var i = 0; i < n; i++) {
        if (cl[i * 4] < 0 || cl[i * 4 + 2] <= 0) continue;
        if (!grids.any((g) => g.panel.index == cl[i * 4])) continue;
        for (var k = 0; k < 4; k++) {
          final j = wj[i * 4 + k];
          joints[i * 4 + k] = j < facetJoints.length ? j : boneAt[j]!;
          weights[i * 4 + k] = ww[i * 4 + k];
        }
      }
    }
    // (What hangs on cloth bones is not on the swaying ones.)
    final swayKey = switch (p.slot) {
      'hair' => 'hair',
      pieceTop || pieceOuter when grids.isEmpty && _hangs(p, at) => 'outer',
      _ => null,
    };
    if (swayKey != null && chains.isNotEmpty) {
      _swayWeights(
        swayKey,
        Float32List.fromList(m.positions),
        joints,
        weights,
        chains,
      );
    }
    final clear = [
      for (var i = 0; i < p.clearTriangles * 3; i++)
        if (!moving.contains(i ~/ 3)) idx[i],
    ];
    // (Its hood, a node of its own: hidden under a jacket.)
    final (h0, h1) = p.hoodRange;
    final solid = [
      for (var i = p.clearTriangles * 3; i < idx.length; i++)
        if ((i < h0 * 3 || i >= h1 * 3) && !moving.contains(i ~/ 3)) idx[i],
    ];
    final hood = [for (var i = h0 * 3; i < h1 * 3; i++) idx[i]];
    meshes.add({
      'name': 'piece',
      'primitives': [
        if (solid.isNotEmpty)
          primitive(solid, joints: joints, weights: weights, material: 0),
        if (clear.isNotEmpty)
          primitive(clear, joints: joints, weights: weights, material: 1),
      ],
      'extras': {'part': p.part.id, 'slot': p.slot},
    });
    nodes.add({'name': 'piece', 'mesh': 0, 'skin': 0});
    (nodes[0]['children']! as List<int>).add(nodes.length - 1);
    if (hood.isNotEmpty) {
      meshes.add({
        'name': equipHoodNode,
        'primitives': [
          primitive(hood, joints: joints, weights: weights, material: 0),
        ],
        'extras': {'part': p.part.id, 'slot': p.slot, 'hood': equipHoodOver},
      });
      nodes.add({'name': equipHoodNode, 'mesh': meshes.length - 1, 'skin': 0});
      (nodes[0]['children']! as List<int>).add(nodes.length - 1);
    }
  } else {
    // ---- on attach points: per side for a pair, else all on the one
    // of the joint it follows most (the spine's share half the chest's,
    // half the hips'), as equipment is.
    final slot = PartSlot.values.byName(p.slot);
    final w = p.mesh.weights, jj = p.mesh.joints;
    int? whole;
    if (!_pairedSlots.contains(slot)) {
      final t = List.filled(facetJoints.length, 0.0);
      for (var i = 0; i < w.length; i++) {
        final j = jj[i] < facetJoints.length ? jj[i] : FJ.hips;
        t[j] += w[i];
      }
      t[FJ.chest] += t[FJ.spine] / 2;
      t[FJ.hips] += t[FJ.spine] / 2;
      t[FJ.spine] = 0;
      var best = 0;
      for (var j = 1; j < t.length; j++) {
        if (t[j] > t[best]) best = j;
      }
      whole = best;
    }
    final points = {for (final a in facetAttachPoints(spec)) a.name: a};
    // (The see-through triangles, the first [clearTriangles], in the
    // clear material, as on the bending pieces.)
    final corners = <String, List<int>>{}, clearCorners = <String, List<int>>{};
    for (var t = 0; t < m.triangleCount; t++) {
      if (moving.contains(t)) continue;
      final c = [idx[t * 3], idx[t * 3 + 1], idx[t * 3 + 2]];
      var joint = whole;
      if (joint == null) {
        final s = List.filled(facetJoints.length, 0.0);
        for (final v in c) {
          for (var k = 0; k < 4; k++) {
            final j = jj[v * 4 + k];
            s[j < facetJoints.length ? j : FJ.hips] += w[v * 4 + k];
          }
        }
        joint = 0;
        for (var j = 1; j < s.length; j++) {
          if (s[j] > s[joint!]) joint = j;
        }
      }
      var x = 0.0;
      for (final v in c) {
        x += m.positions[v * 3] / 3;
      }
      final node = equipmentNode(slot, joint!, x);
      if (node == null) continue;
      ((t < p.clearTriangles ? clearCorners : corners)[node] ??= []).addAll(c);
    }
    for (final node in facetAttachNames) {
      final c = corners[node], see = clearCorners[node];
      if (c == null && see == null) continue;
      final a = points[node]!;
      meshes.add({
        'name': 'mesh_$node',
        'primitives': [
          if (c != null)
            primitive(c, origin: at[a.joint]! + a.offset, material: 0),
          if (see != null)
            primitive(see, origin: at[a.joint]! + a.offset, material: 1),
        ],
      });
      nodes.add({
        'name': 'piece_$node',
        'mesh': meshes.length - 1,
        'extras': {'attach': node},
      });
      (nodes[0]['children']! as List<int>).add(nodes.length - 1);
      attachNodes.add(node);
    }
  }

  // ---- its moving parts (a propeller, dangling earrings): each a node
  // of its own at its pivot, under its joint (bending pieces) or its
  // attach node's piece (attached ones), its triangles in its own frame;
  // a looping animation for each that spins or bobs, as equipment .glbs
  // have them (mover_export.dart).
  final outs = <_MoverOut>[];
  final moverNode = <String, int>{};
  final restOf = <String, Vector3>{};
  final usedNames = <String>{};
  final points = {for (final a in facetAttachPoints(spec)) a.name: a};
  for (final o in p.movers) {
    final mv = o.mover;
    final out = _MoverOut(
      mv,
      p.mesh,
      _uniqueName('mover_${mv.name}', usedNames),
      p.slot,
    );
    outs.add(out);
    int parent;
    Vector3 origin;
    if (skinned) {
      final j = facetJoints[mv.joint];
      parent = jointNode[j]!;
      origin = at[j]!;
    } else {
      final node = equipmentNode(
        PartSlot.values.byName(p.slot),
        mv.joint,
        mv.pivot.x,
      )!;
      final a = points[node]!;
      origin = at[a.joint]! + a.offset;
      var i = nodes.indexWhere((x) => x['name'] == 'piece_$node');
      if (i < 0) {
        // (All it has there moves: its attach node, empty.)
        nodes.add({
          'name': 'piece_$node',
          'extras': {'attach': node},
        });
        i = nodes.length - 1;
        (nodes[0]['children']! as List<int>).add(i);
        attachNodes.add(node);
      }
      parent = i;
    }
    final c = [
      for (var t = o.first; t < o.first + o.count; t++)
        for (var k = 0; k < 3; k++) idx[t * 3 + k],
    ];
    meshes.add({
      'name': 'mesh_${out.node}',
      'primitives': [
        primitive(
          c,
          origin: mv.pivot,
          material: o.clear ? 1 : 0,
          boxFrom: skinned ? mv.pivot : mv.pivot - origin,
        ),
      ],
      'extras': {'part': 'mover', ..._moverExtras(out)},
    });
    final rest = mv.pivot - origin;
    restOf[out.node] = rest;
    nodes.add({
      'name': out.node,
      'mesh': meshes.length - 1,
      'translation': _f32([rest.x, rest.y, rest.z]),
      'extras': {
        ..._moverExtras(out),
        if (p.depthBias > 0) 'depthBias': _round(p.depthBias),
      },
    });
    moverNode[out.node] = nodes.length - 1;
    ((nodes[parent]['children'] ??= <int>[]) as List<int>).add(
      nodes.length - 1,
    );
  }
  final animations = <Map<String, Object?>>[];
  // Its cloth's own clips: one per clip of the body, of the same name,
  // keying only its cloth bones (solved from that clip's pose as the
  // creator solves them). Played with the body's clip of that name.
  final clothBones = <Map<String, Object?>>[];
  if (cloth != null && skinned) {
    final grids = cloth.gridsOf(p);
    final names = {
      for (final g in grids)
        for (var c = 0; c < g.chains; c++)
          for (var k = 0; k < g.rows; k++) g.boneName(c, k),
    };
    for (final g in grids) {
      for (var c = 0; c < g.chains; c++) {
        for (var k = 0; k < g.rows; k++) {
          final q = g.bind[c][k + 1] - (k == 0 ? at['hips']! : g.bind[c][k]);
          clothBones.add({
            'name': equipClothBone(p.slot, g.boneName(c, k)),
            'parent': k == 0
                ? 'hips'
                : equipClothBone(p.slot, g.boneName(c, k - 1)),
            'translation': _f32([q.x, q.y, q.z]),
          });
        }
      }
    }
    if (names.isNotEmpty) {
      for (final c in cloth.clips) {
        final a = _animation(
          b,
          c,
          jointNode,
          cloth.rig,
          cloth.rig.bindJoints,
          const [],
          null,
          true,
          (n) => names.contains(n) ? equipClothBone(p.slot, n) : '',
          cloth.keysOf(c),
        );
        if ((a['channels']! as List).isNotEmpty) animations.add(a);
      }
    }
  }
  for (final o in outs) {
    if (!o.keyed) continue;
    final samplers = <Map<String, Object?>>[];
    final channels = <Map<String, Object?>>[];
    _keyMovers([o], moverNode, (_) => restOf[o.node]!, 1 / o.mover.rate, true, (
      nd,
      path,
      times,
      v,
      w,
      type,
    ) {
      samplers.add({
        'input': b.accessor(
          b.view(times.buffer.asUint8List()),
          _float,
          times.length,
          'SCALAR',
          min: [times.first.toDouble()],
          max: [times.last.toDouble()],
        ),
        'output': b.accessor(
          b.view(v.buffer.asUint8List()),
          _float,
          v.length ~/ w,
          type,
        ),
        'interpolation': 'LINEAR',
      });
      channels.add({
        'sampler': samplers.length - 1,
        'target': {'node': nd, 'path': path},
      });
    });
    animations.add({
      'name': o.node,
      'samplers': samplers,
      'channels': channels,
      'extras': {'loop': true, 'mover': o.node},
    });
  }

  final json = <String, Object?>{
    'asset': {
      'version': '2.0',
      'generator': 'Flutter-apps character_kit (equip piece glTF export)',
    },
    'extras': {
      'kind': 'equip_piece',
      'look': look.name,
      'slot': p.slot,
      // (Its cloth bones, for a game to add to the body's skeleton: each
      // under its parent, at its place there in the bind pose.)
      if (clothBones.isNotEmpty) 'clothBones': clothBones,
      'part': p.part.id,
      'mount': p.mount,
      'layer': p.layer,
      'hides': p.hides,
      'covers': p.covers,
      'clashes': p.clashes,
      if (!skinned) 'attach': attachNodes,
      'joints': ?skinNames,
      'units': 'metres',
      'up': '+Y',
      'forward': '+Z',
      'frame': skinned
          ? 'the body, bind pose: bind to its skeleton'
          : 'each piece in the frame of its attach node, bind pose',
      'doubleSided': p.doubleSided,
      if (p.depthBias > 0) 'depthBias': _round(p.depthBias),
      if (p.clearTriangles > 0) 'clearTriangles': p.clearTriangles,
      if (p.shadeTriangles > 0) 'shadeTriangles': p.shadeTriangles,
      'triangles': triangles,
      'vertices': vertices,
      'textureSize': math.max(p.textureWidth, p.textureHeight),
      'textureSizes': {
        'piece': [p.textureWidth, p.textureHeight],
      },
      'textureFilter': nearest ? 'nearest' : 'linear',
      'render': renderLookJson(nearest: nearest),
      'vertexColors': 'COLOR_0 = baked light, sRGB shade decoded to linear',
      if (outs.isNotEmpty) ...{
        'movers': _moversFileExtras(outs, equipment: true),
        if (outs.any((o) => !o.keyed))
          'swayChains': [
            for (final o in outs)
              if (!o.keyed) _moverChain(o),
          ],
        if (animations.isNotEmpty)
          'clips': {
            for (final a in animations) a['name']! as String: a['extras'],
          },
      },
      ...box.toJson(),
      ...extras,
    },
    'extensionsUsed': ['KHR_materials_unlit'],
    'scene': 0,
    'scenes': [
      {
        'name': label,
        'nodes': [0],
      },
    ],
    'nodes': nodes,
    if (skins.isNotEmpty) 'skins': skins,
    'meshes': meshes,
    'materials': materials,
    'textures': [
      {'sampler': 0, 'source': 0, 'name': 'piece'},
    ],
    'images': [
      {'name': 'piece', 'mimeType': 'image/png', 'bufferView': image},
    ],
    'samplers': [
      {
        'magFilter': nearest ? 9728 : 9729,
        'minFilter': nearest ? 9728 : 9987,
        'wrapS': 33071,
        'wrapT': 33071,
      },
    ],
    if (animations.isNotEmpty) 'animations': animations,
    'accessors': b.accessors,
    'bufferViews': b.views,
    'buffers': [
      {'byteLength': b.length},
    ],
  };
  return FacetGlbInfo(_glb(json, b.bytes()), json);
}

/// Whether [p] hangs below the hips far enough to sway (as the coat's
/// chains do on a character's own export).
bool _hangs(EquipPiece p, Map<String, Vector3> at) {
  final hips = at['hips']!.y;
  final rule = _swayRules.firstWhere((r) => r.part == 'coat');
  final pos = p.mesh.mesh.positions;
  var low = double.infinity;
  for (var i = 0; i < p.mesh.mesh.vertexCount; i++) {
    var on = false;
    for (var k = 0; k < 4; k++) {
      if (p.mesh.weights[i * 4 + k] > 0 &&
          p.mesh.joints[i * 4 + k] == FJ.hips) {
        on = true;
      }
    }
    if (on) low = math.min(low, pos[i * 3 + 1]);
  }
  return hips - low >= rule.minHang;
}

/// The name in an equip piece's file of cloth bone [bone]
/// (`cloth_<panel>_<chain>_<row>`, cloth.dart) of the piece in [slot]:
/// `cloth_<slot>_<panel>_<chain>_<row>`, so the bones of two pieces worn
/// at once never share a name on the body's skeleton.
String equipClothBone(String slot, String bone) =>
    'cloth_${slot}_${bone.substring('cloth_'.length)}';

/// The hanging cloth of an outfit's pieces, as the creator has it on the
/// outfit (its own figure's rig), and the body's clips it is solved for:
/// each clip once, for every piece of the outfit.
class _PieceCloth {
  _PieceCloth(this.rig, this.clips, this.solved);
  final ClothRig rig;
  final List<FacetClip> clips;

  /// The keys solved ahead ([exportEquipSetSolved]), if they were.
  final ClothKeys? solved;
  final _keys = <FacetClip, (List<Float32List>, List<Float32List>)>{};

  /// Clip [c]'s keys of every extra joint of [rig] (`_clothKeysOf`).
  (List<Float32List>, List<Float32List>) keysOf(FacetClip c) =>
      _keys[c] ??= solved?.forClip(c) ?? _clothKeysOf(rig, rig.bindJoints, c);

  /// The grids of [rig] that piece [p] has cloth on (below its top row).
  List<ClothGrid> gridsOf(EquipPiece p) {
    final cl = p.mesh.cloth;
    if (cl == null) return const [];
    final panels = <int>{};
    for (var i = 0; i < cl.length; i += 4) {
      if (cl[i] >= 0 && cl[i + 2] > 0) panels.add(cl[i]);
    }
    return [
      for (final g in rig.grids)
        if (panels.contains(g.panel.index)) g,
    ];
  }
}
