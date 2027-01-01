// Every option of the Character Creator is in the exported file: each
// choice of each row of its own pages (tabs.dart's categories) is made,
// and the .glb with it is not the .glb without it, the design's own JSON
// left out. A new page, row or part is checked by itself; one that is not
// exported fails here.
//
// Some minutes a category, one at a time:
//   flutter test test/every_option_character_test.dart --name "^clothes/"
// (the names are <category>/<page>; "^the real" checks the pack's whole
// export). OPTIONS_LOG=1 prints what was looked for longer.
import 'dart:convert';
import 'dart:typed_data';

import 'package:character_creator/src/blood_layer.dart';
import 'package:character_creator/src/catalog.dart' show partsFor, withField;
import 'package:character_creator/src/catalog_wear.dart'
    show takesHairJewels, withWord;
import 'package:character_creator/src/controller.dart';
import 'package:character_creator/src/game_pack/game_pack.dart'
    show packThingJob;
import 'package:character_creator/src/game_pack/pack_extras.dart'
    show characterCompanions;
import 'package:character_creator/src/glb_moves.dart'
    show bakeGlbClip, carriedBigness, facetRig, glbStand, rightHandGear;
import 'package:character_creator/src/moves/gear_moves.dart' show designLoadout;
import 'package:character_creator/src/moves/moves_emotion.dart'
    show emotionMoveOf;
import 'package:character_creator/src/moves_picker.dart'
    show StagePlay, stagePlay;
import 'package:character_creator/src/paint/paint_print.dart';
import 'package:character_creator/src/render.dart';
import 'package:character_creator/src/rows.dart';
import 'package:character_creator/src/tabs.dart';
import 'package:character_creator/src/tabs_gear.dart' show builtInWeapons;
import 'package:character_creator/src/tabs_wear.dart' show necklaceAt;
import 'package:character_kit/facet.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pixel_kit/pixel_kit.dart' show PaintedArt;

import 'every_option_walk.dart';

/// What is not in the file, and why (`page | row` or `page | row |
/// choice`).
const _notInTheFile = <String, String>{
  'jewels/Own chains | necklace-which':
      'which of the necklaces worn the page works on: nothing of the '
      'character changes, and all of them are in the file',
};

/// The pages about how the character is shown: checked on their own below.
const _shownOnly = {'face/Mood', 'moves/Moves', 'moves/Pose'};

/// The character's own .glb without its clips and its other faces (each
/// option is in the rest or is told by name below): the writer the real
/// export uses, on the model it uses.
Uint8List _bare(Shot s) =>
    exportFacetGlb(buildModelJob(s), design: s.$1, faces: false);

/// [_bare] with the idle, baked as the real export bakes it: the shadow on
/// the ground lies as the idle stands, so without that clip it is another
/// one (ground_shadow.dart, withPersonShadow).
Uint8List _standing(Shot s) {
  final d = CharacterDesign.fromJson(s.$1);
  final model = buildModelJob(s);
  final big = carriedBigness(d), right = rightHandGear(d);
  return exportFacetGlb(
    model,
    design: s.$1,
    faces: false,
    stand: glbStand(model, right),
    clips: [
      bakeGlbClip(
        'idle',
        facetRig(model, skinned: true, rightHand: right),
        sword: d.rightHand != null,
        shield: d.leftArm != null,
        loadout: designLoadout(d),
        bigRight: big.right,
        bigLeft: big.left,
      ),
    ],
  );
}

int _print(Shot s) => printOf(_bare(s));

/// With what a game pack puts beside it: the weapons carried.
int _printWithGear(Shot s) {
  final bytes = Uint8List.fromList(utf8.encode(jsonEncode(s.$1)));
  return Object.hashAll([
    _print(s),
    for (final c in characterCompanions(bytes, s.$2))
      if (c.role == 'weapon') ...[c.slot.hashCode, printOf(c.bytes)],
  ]);
}

/// The categories whose pages colour the part they put on: checked for
/// every part.
const _perPart = {'clothes', 'extras', 'jewels'};

String? _of(String category, List<PageRow> rows, PageRow row) {
  final choices = rows.whereType<ChoiceRow>().toList();
  if (category == 'gear') {
    final at = rows.indexOf(row);
    return row.id.endsWith('Colours')
        ? (rows[at - 1] as ChoiceRow).value
        : null;
  }
  if (!_perPart.contains(category) || choices.isEmpty) return null;
  return row == choices.first || row.id.startsWith('necklace')
      ? null
      : choices.first.value;
}

Opened<CharacterDesign> _open(SubTab page, CharacterDesign d) {
  necklaceAt = 0;
  final ctl = CreatorController(d);
  return (
    rows: page.rows(TabCtx(ctl, FacetLook.ps1, onRename: () {})),
    after: (change) {
      change();
      final now = ctl.problem == null ? ctl.design : null;
      while (!identical(ctl.design, d) && ctl.canUndo) {
        ctl.undo();
      }
      ctl.problem = null;
      necklaceAt = 0;
      return now;
    },
  );
}

/// A painting: a square in a corner.
PaintedArt _painting((int, int) size) {
  final a = PaintedArt(size.$1, size.$2);
  for (var y = 2; y < 14; y++) {
    for (var x = 2; x < 14; x++) {
      a.pixels[y * a.width + x] = 0xFF24C8A0;
    }
  }
  return a;
}

/// [d] in a tee, with a chest and a back painting made before and not
/// worn now.
CharacterDesign _painted(CharacterDesign d) {
  var out = d.copyWith(top: 'tee_boxy_oversized');
  for (final back in [false, true]) {
    out = withField(
      withPrintArt(
        out,
        back: back,
        art: _painting(back ? backPrintSize : chestPrintSize),
      ),
      printField(back: back),
      null,
    );
  }
  return out;
}

/// The game pack's files of a character (packThingJob: the real export),
/// piece by piece, checked to hold every piece of the smaller file the
/// options are compared in.
Map<String, int> _packed(Shot s) {
  final bytes = Uint8List.fromList(utf8.encode(jsonEncode(s.$1)));
  final pack = packThingJob(('character', bytes, s.$2));
  final all = piecesOf(pack.glb);
  // (With the blood layer every exported character has: its cuts add
  // corners to a mesh, never move one: body_blood_test.dart.)
  final bare = characterBloodGlb(_standing(s), CharacterDesign.fromJson(s.$1));
  for (final e in piecesOf(bare).entries) {
    if (all[e.key] != e.value) {
      throw StateError(
        '${e.key} is not in the real file as it is in the '
        'one the options are compared in',
      );
    }
  }
  return {
    ...all,
    for (final c in pack.companions)
      if (c.role == 'weapon') 'carried ${c.slot}': printOf(c.bytes),
  };
}

/// The moves that are one move on purpose, on the stage as in the file:
/// the twin, and why.
const _oneMove = <String, (String, String)>{
  'rideStand_s80': ('rideStand_s60', _reach),
  'ridePush_s80': ('ridePush_s60', _reach),
  'rideCruise_s80': ('rideCruise_s60', _reach),
  'vapeCast': ('castMagic', _wand),
  'vapeHeal': ('heal', _wand),
  'vapeSummon': ('summon', _wand),
};
const _reach =
    'Juno stands as wide as she can on both: a figure\'s own stance ends '
    'before the longest decks\' bolts (moves_ride.dart)';
const _wand = 'with a wand the staff move is the vape one (vapeFor)';

/// Every move's file: its extras, each picture's bytes and each clip's
/// keys as numbers, by name.
typedef _AllMoves = ({
  Map<String, Object?> extras,
  Map<String, int> pictures,
  Map<String, int> clips,
});

_AllMoves _allMoves(Shot s) {
  final glb = facetGlbAllMovesJob(s);
  final j = glbHeadOf(glb), bin = glbBinOf(glb);
  final views = (j['bufferViews']! as List).cast<Map>();
  final accessors = (j['accessors']! as List).cast<Map>();
  int keys(int accessor) {
    final v = views[accessors[accessor]['bufferView']! as int];
    final at = (v['byteOffset'] as int?) ?? 0;
    return hashOf(
      Uint8List.fromList(
        Uint8List.sublistView(bin, at, at + (v['byteLength']! as int)),
      ),
    );
  }

  return (
    extras: {...(j['extras']! as Map).cast<String, Object?>()}
      ..remove('design'),
    pictures: {
      for (final e in piecesOf(glb).entries)
        if (e.key.startsWith('picture ')) e.key.substring(8): e.value,
    },
    clips: {
      for (final a in (j['animations']! as List).cast<Map>())
        a['name']! as String: Object.hashAll([
          for (final c in (a['samplers']! as List).cast<Map>()) ...[
            keys(c['input']! as int),
            keys(c['output']! as int),
          ],
        ]),
    },
  );
}

/// What a character can carry, one of each loadout and brush size.
Map<String, CharacterDesign> _loadouts(CharacterDesign d) {
  final right = builtInWeapons(WeaponCarry.rightHand);
  WeaponDesign of(WeaponKind k) =>
      right.firstWhere((w) => w.weaponTypeOf!.kind == k);
  final sword = of(WeaponKind.sword);
  final shield = builtInWeapons(WeaponCarry.leftForearm).first;
  final armed = d.withWeapon(WeaponCarry.rightHand, sword);
  return {
    'bare hands': d,
    'sword': armed,
    'two swords': armed.withLeftHand(sword),
    'sword and shield': armed.withWeapon(WeaponCarry.leftForearm, shield),
    'wand': d.withWeapon(WeaponCarry.rightHand, of(WeaponKind.vape)),
    for (final size in BrushSize.values)
      if (right.where((w) => brushInfo(w)?.size == size).firstOrNull
          case final w?)
        'brush, ${size.name}': d.withWeapon(WeaponCarry.rightHand, w),
  };
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final plain = Bench(_print), withGear = Bench(_printWithGear);
  final base = junoDesign.copyWith(name: 'Juno');
  final pages = {
    for (final c in categories)
      for (final s in c.subs) '${c.id}/${s.label}': (c, s),
  };

  for (final MapEntry(key: name, value: (c, s)) in pages.entries) {
    if (_shownOnly.contains(name)) continue;
    test(name, () async {
      final w = OptionWalk<CharacterDesign>(
        page: name,
        starts: [
          base,
          keiDesign,
          boDesign,
          if (c.id != 'outfits') ...castDesigns,
          // (Hair jewels are offered on the hair that takes them alone.)
          if (name == 'jewels/Hair')
            for (final h in partsFor(base, PartSlot.hair))
              if (base.copyWith(hair: h.id) case final d
                  when takesHairJewels(d))
                d,
        ],
        open: (d) => _open(s, d),
        json: (d) => d.toJson(),
        bench: c.id == 'gear' ? withGear : plain,
        context: (d, rows, row) => _of(c.id, rows, row),
        put: !_perPart.contains(c.id)
            ? null
            : (d, of) {
                final p = _open(s, d);
                final part = p.rows
                    .whereType<ChoiceRow>()
                    .first
                    .choices
                    .where((c) => c.label == of && c.note == null)
                    .firstOrNull;
                return part == null ? null : p.after(part.pick);
              },
        looks: [FacetLook.ps1.index, FacetLook.clean.index],
        // (Nothing over the bottoms, then what the cast wears.)
        elsewhere: [
          for (final t in const ['under_bare_chest', 'top_crop_tank'])
            base.copyWith(top: t),
          _painted(base),
          ...castDesigns,
        ],
        flat: c.id == 'outfits',
        others: [keiDesign, boDesign],
        typed: {
          'Name': (d) => d.copyWith(name: 'Somebody else'),
          'ownWord': (d) => withWord(d, 'OWN WORD'),
          'backName': (d) => withField(d, 'backName', 'ACE'),
          'number': (d) => withField(d, 'number', '77'),
          'paint': (d) => withPrintArt(
            d,
            back: name == 'prints/Back',
            art: _painting(
              name == 'prints/Back' ? backPrintSize : chestPrintSize,
            ),
          ),
        },
        exceptions: _notInTheFile,
      );
      await w.walk();
      w.report();
    }, timeout: const Timeout(Duration(minutes: 20)));
  }

  // One option a page through the pack's whole export: the files the
  // options are compared in are what it writes.
  test('the real export', () async {
    final names = <String>[], shots = <Shot>[];
    for (final MapEntry(key: name, value: (_, page)) in pages.entries) {
      if (_shownOnly.contains(name)) continue;
      final pair = () {
        for (final d in [base, ...castDesigns]) {
          final p = _open(page, d);
          for (final row in p.rows.whereType<ChoiceRow>()) {
            for (final c in row.choices.reversed) {
              if (c.selected || c.note != null) continue;
              final now = p.after(c.pick);
              if (now != null && !identical(now, d)) return (d, now);
            }
          }
          for (final row in p.rows.whereType<NumberRow>()) {
            return (d, p.after(() => row.onChanged(row.max))!);
          }
          for (final row in p.rows.whereType<ActionRow>()) {
            if (row.id == '+ Add a necklace') {
              return (d, p.after(() => row.run(NoScreen()))!);
            }
          }
          for (final row in p.rows.whereType<ColourRow>()) {
            final to = row.palette.last.$2;
            return (d, p.after(() => row.onPick(to))!);
          }
        }
        return null;
      }();
      if (pair == null) {
        expect(
          _notInTheFile.keys.where((k) => k.startsWith('$name | ')),
          isNotEmpty,
          reason: '$name: nothing to change',
        );
        continue;
      }
      names.add(name);
      shots
        ..add((pair.$1.toJson(), FacetLook.ps1.index))
        ..add((pair.$2.toJson(), FacetLook.ps1.index));
    }
    // (Many pages start from the same design: made once.)
    final once = {for (final s in shots) jsonEncode(s.$1): s};
    final made = await spread(_packed, once.values.toList());
    final file = {for (final (i, k) in once.keys.indexed) k: made[i]};
    for (final (i, name) in names.indexed) {
      final was = file[jsonEncode(shots[i * 2].$1)]!;
      final now = file[jsonEncode(shots[i * 2 + 1].$1)]!;
      expect(now, isNot(was), reason: name);
    }
    // ignore: avoid_print
    print('the real export: ${names.length} pages, ${once.length} files');
  }, timeout: const Timeout(Duration(minutes: 60)));

  // The Mood page: moods are not picked for the file, they are all in it.
  test('face/Mood', () async {
    final file = (await spread(_allMoves, [
      (base.toJson(), FacetLook.ps1.index),
    ])).single;
    final faces = file.extras['faces']! as Map;
    final ctl = CreatorController(base);
    final ctx = TabCtx(ctl, FacetLook.ps1);
    final page = pages['face/Mood']!.$2;
    final wrong = <String>[];
    var options = 0;
    void need(String what, Object? there) {
      options++;
      if (there == null || there == false) wrong.add(what);
    }

    final plain = file.pictures['face_neutral'];
    final met = <int, String>{plain!: 'Neutral'};
    ctl.showMood(null);
    for (final row in page.rows(ctx)) {
      if (!row.selectable) continue;
      switch (row.id) {
        case 'mood':
          for (final c in (row as ChoiceRow).choices) {
            c.pick();
            final m = ctl.mood;
            if (m == null) {
              need('Neutral', faces['default'] == 'face_neutral');
              continue;
            }
            final name = 'mood_${m.name}', picture = file.pictures[name];
            need(
              c.label,
              (faces['moods'] as List).contains(name) && picture != null,
            );
            if (met[picture] case final twin?) {
              wrong.add('${c.label}: the same picture as $twin');
            }
            if (picture != null) met[picture] = c.label;
          }
        case 'mood-strength':
          for (final m in Mood.values) {
            final at = (faces['moodStrengths'] as Map)['mood_${m.name}'] as Map;
            need('${m.name} in full', file.pictures[at['100']]);
            need('${m.name} at half', file.pictures[at['50']]);
          }
        case 'mood-body':
          for (final m in Mood.values) {
            need('${m.name} body pose', file.clips[emotionMoveOf(m)]);
          }
        case 'mood-talk':
          for (final m in Mood.values) {
            final talk = (faces['moodLipSync'] as Map)['mood_${m.name}'];
            need(
              '${m.name} talking',
              talk is Map && talk.values.every(file.pictures.containsKey),
            );
          }
        case 'mood-blink':
          for (final m in Mood.values) {
            final blink = (faces['moodBlink'] as Map)['mood_${m.name}'];
            need(
              '${m.name} blinking',
              blink is List && blink.every(file.pictures.containsKey),
            );
          }
        case 'mouth-shape':
          final shapes = <int>{};
          for (final c in (row as ChoiceRow).choices) {
            c.pick();
            final f = ctl.expression;
            if (f == null) continue;
            final picture = file.pictures['face_${f.name}'];
            need(c.label, picture != null && shapes.add(picture));
          }
        default:
          wrong.add('a new row: say here what a game finds of it: ${row.id}');
      }
    }
    // ignore: avoid_print
    print('face/Mood: $options options');
    expect(wrong, isEmpty, reason: wrong.join('\n'));
  }, timeout: const Timeout(Duration(minutes: 20)));

  // The Moves page: every move it offers for what is carried is a clip in
  // the "all moves" export of that character, no two the same.
  test('moves/Moves and moves/Pose', () async {
    final all = _loadouts(base);
    final files = await spread(_allMoves, [
      for (final d in all.values) (d.toJson(), FacetLook.ps1.index),
    ]);
    final wrong = <String>[], alike = <String>{};
    for (final (i, MapEntry(key: name, value: d)) in all.entries.indexed) {
      final file = files[i];
      final ctx = TabCtx(CreatorController(d), FacetLook.ps1);
      final met = <int, String>{};
      var options = 0;
      for (final row in pages['moves/Moves']!.$2.rows(ctx)) {
        if (!row.selectable) continue;
        for (final c in (row as ChoiceRow).choices) {
          c.pick();
          options++;
          final id = stagePlay.move;
          final keys = file.clips[id];
          if (keys == null) {
            wrong.add('$name: ${row.label}: ${c.label} ($id) is no clip');
          } else if (met[keys] case final twin? when twin != id) {
            if (_oneMove[id]?.$1 == twin) {
              alike.add(id);
              continue;
            }
            wrong.add('$name: $id is the same clip as $twin');
          } else {
            met[keys] = id;
          }
        }
      }
      stagePlay.move = StagePlay.rest;
      final poses = {
        for (final p
            in ((file.extras['clipSet']! as Map)['poses'] as List).cast<Map>())
          p['id']: p,
      };
      var held = 0;
      for (final row in pages['moves/Pose']!.$2.rows(ctx)) {
        for (final c in (row as ChoiceRow).choices) {
          c.pick();
          held++;
          final p = stagePlay.portrait;
          if (p == null) continue; // (As on stage: the move's own clip.)
          final there = poses[p.id];
          if (there == null ||
              there['at'] != p.at ||
              !file.clips.containsKey(there['clip'])) {
            wrong.add('$name: pose ${c.label}');
          }
        }
      }
      stagePlay.pose = null;
      // ignore: avoid_print
      print('moves/Moves, $name: $options options; moves/Pose: $held options');
    }
    expect(wrong, isEmpty, reason: wrong.join('\n'));
    expect(alike, _oneMove.keys.toSet(), reason: '_oneMove is out of date');
  }, timeout: const Timeout(Duration(minutes: 20)));

  test('the list of what is not in the file is about pages there are', () {
    for (final k in _notInTheFile.keys) {
      expect(pages.keys, contains(k.split(' | ').first), reason: k);
    }
  });
}
