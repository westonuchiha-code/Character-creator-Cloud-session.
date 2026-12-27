// Every option of the Weapon Creator is in the exported file: each choice
// of each row of its own pages (weapon_tabs.dart), on every kind of weapon
// and for every part, is made, and the .glb with it is not the .glb
// without it, the design's own JSON left out. A new kind, part or option
// is checked by itself; one that is not exported fails here.
//
// Some 20,000 files: about a quarter of an hour. One kind at a time:
//   flutter test test/every_option_weapon_test.dart --name "^sword/"
// (shield, vape, brush). OPTIONS_LOG=1 prints what was looked for longer.
import 'dart:convert';
import 'dart:typed_data';

import 'package:character_creator/src/game_pack/game_pack.dart'
    show packThingJob;
import 'package:character_creator/src/render.dart' show gearGlbJob;
import 'package:character_creator/src/rows.dart';
import 'package:character_creator/src/weapons/weapon_controller.dart';
import 'package:character_creator/src/weapons/weapon_render.dart';
import 'package:character_creator/src/weapons/weapon_tabs.dart';
import 'package:character_kit/facet.dart';
import 'package:flutter_test/flutter_test.dart';

import 'every_option_walk.dart';

/// What is not in the file, and why (`page | row` or `page | row |
/// choice`).
const _notInTheFile = <String, String>{
  'vape/Body | body.vents @ Light saber': _noVents,
  'vape/Body | body.vents @ Glass dome': _noVents,
  'shield/Rim | rim.material @ Gold, riveted | Gold': _madeSo,
  'shield/Boss | boss.material @ Skull | Bone': _madeSo,
  'shield/Boss | boss.tip @ Flat plate | Metal colour': _madeSo,
  'brush/Ferrule | ferrule.material @ Clear quill | Clear plastic': _madeSo,
  'brush/Handle | handle.material @ Glass | Clear glass': _madeSo,
};
const _noVents =
    'this body is drawn with no vent holes, on the stage as in the file';
const _madeSo =
    'the part is made of this material: the same as its "As made", on the '
    'stage as in the file';

/// The weapon's own .glb, as its Save menu and a game pack write it.
int _print(Shot s) => printOf(gearGlbJob(s)!);

final _thumbs = WeaponThumbs(WeaponFactory(inline: true), enabled: false);

Opened<WeaponDesign> _open(
  List<PageRow> Function(WeaponCtx ctx) rows,
  WeaponDesign d,
) {
  final ctl = WeaponController(d);
  return (
    rows: rows(WeaponCtx(ctl, FacetLook.ps1, _thumbs)),
    after: (change) {
      change();
      final now = ctl.design;
      while (ctl.canUndo) {
        ctl.undo();
      }
      return now;
    },
  );
}

/// The choice of a material [row] that is the colour its zone is made in
/// already.
String? _asMade(WeaponDesign d, PageRow row) {
  for (final z in weaponZones(d)) {
    final part = z.extra == null
        ? d.partAt(z.slot)
        : d.extras.firstWhere((e) => e.id == z.extra);
    final own = weaponMaterialOptions(part!)
        .where((m) => m.$1 == z.channel)
        .map((m) => '${z.slot.name}.${m.$2.id}')
        .firstOrNull;
    if (row.id != (own ?? z.materialKey)) continue;
    for (var i = 1; i < weaponZoneMaterial.labels.length; i++) {
      if (weaponZoneMaterial.slotOf(i) == z.channel.index) {
        return weaponZoneMaterial.labels[i];
      }
    }
  }
  return null;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final bench = Bench(_print);

  /// The first ready-made one of [kind], and the others.
  List<WeaponDesign> ready(WeaponKind kind) => [
    for (final (_, d, _) in readyWeapons(startWeapon, kind))
      repairWeapon(d.copyWith(name: 'Test')),
  ];

  Future<void> check(
    String page,
    WeaponKind kind,
    List<PageRow> Function(WeaponCtx ctx) rows, {
    String? Function(WeaponDesign d, List<PageRow> rows, PageRow row)? context,
    WeaponDesign? Function(WeaponDesign d, String of)? put,
  }) async {
    final all = ready(kind);
    final w = OptionWalk<WeaponDesign>(
      page: page,
      starts: all,
      open: (d) => _open(rows, d),
      json: (d) => d.toJson(),
      bench: bench,
      context: context,
      asMade: _asMade,
      // (Each in all its colourways: two materials can be one colour in one.)
      elsewhere: [
        for (final d in all)
          for (final c in weaponType(d.type)!.colourways)
            d.copyWith(colourway: c.id),
      ],
      put: put,
      looks: [FacetLook.ps1.index],
      exceptions: _notInTheFile,
    );
    await w.walk();
    w.report();
  }

  final pages = <String>{};
  for (final kind in WeaponKind.values) {
    // Every ready-made weapon (Load), in each of its colourways.
    pages.add('${kind.name}/Ready-made');
    test('${kind.name}/Ready-made', () async {
      await check('${kind.name}/Ready-made', kind, (ctx) {
        final d = ctx.d;
        return [
          ChoiceRow('Ready-made', [
            for (final (name, made, on) in readyWeapons(d, kind))
              Choice(name, selected: on, pick: () => ctx.set(made)),
          ]),
          // (The colourway row of its first part's Colour page.)
          for (final c in weaponCategoriesFor(kind))
            for (final p in c.pages)
              ...p.rows(ctx).where((r) => r.id == 'colourway'),
        ];
      }, context: (d, _, row) => row.id == 'colourway' ? d.type : null);
    }, timeout: const Timeout(Duration(minutes: 20)));

    // Each part's pages together: a part chosen in Style, its sizes and
    // colours on the pages beside it, for every part.
    for (final c in weaponCategoriesFor(kind)) {
      final page = '${kind.name}/${c.label}';
      pages.add(page);
      test(page, () async {
        await check(
          page,
          kind,
          (ctx) => [
            for (final p in c.pages)
              for (final r in p.rows(ctx))
                if (r.id != 'colourway') r,
          ],
          context: (d, rows, row) {
            final slot = c.pages.first.slot;
            // (Extras: any number at once, each option's id is its own.)
            return slot == null ||
                    slot == WeaponSlot.extras ||
                    row == rows.first
                ? null
                : d.partAt(slot)?.label;
          },
          put: switch (c.pages.first.slot) {
            null || WeaponSlot.extras => null,
            final slot => (d, of) => repairWeapon(
              d.withPart(weaponPartsOf(slot).firstWhere((p) => p.label == of)),
            ),
          },
        );
      }, timeout: const Timeout(Duration(minutes: 20)));
    }
  }

  test('a game pack writes the same file', () {
    for (final kind in WeaponKind.values) {
      final d = ready(kind).last;
      final pack = packThingJob((
        'weapon',
        Uint8List.fromList(utf8.encode(jsonEncode(d.toJson()))),
        FacetLook.ps1.index,
      ));
      expect(
        pack.glb,
        gearGlbJob((d.toJson(), FacetLook.ps1.index)),
        reason: kind.name,
      );
    }
  });

  test('the name is in the file', () {
    final glb = gearGlbJob((
      startWeapon.copyWith(name: 'Moon cutter').toJson(),
      FacetLook.ps1.index,
    ))!;
    expect((glbHeadOf(glb)['extras']! as Map)['gear'], 'Moon cutter');
  });

  test('the list of what is not in the file is about pages there are', () {
    for (final k in _notInTheFile.keys) {
      expect(pages, contains(k.split(' | ').first), reason: k);
    }
  });
}
